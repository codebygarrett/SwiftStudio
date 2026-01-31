import Foundation
import PathKit
import XcodeProj

/// Tools for managing Xcode workspaces (.xcworkspace)
public actor WorkspaceTools {

    public init() {}

    // MARK: - Workspace Management

    /// List all projects in a workspace
    public func listProjects(
        workspacePath: String
    ) async throws -> String {
        let path = Path(workspacePath)

        guard path.exists else {
            throw SwiftStudioError.fileNotFound(workspacePath)
        }

        let workspace = try XCWorkspace(path: path)
        var projects: [String] = []

        for element in workspace.data.children {
            extractProjects(from: element, into: &projects)
        }

        if projects.isEmpty {
            return "Workspace contains no projects"
        }

        var result = "Projects in \(path.lastComponent):\n\n"
        for (index, project) in projects.enumerated() {
            result += "\(index + 1). \(project)\n"
        }

        return result
    }

    /// Add a project to a workspace
    public func addProject(
        workspacePath: String,
        projectPath: String,
        groupName: String? = nil
    ) async throws -> String {
        let wsPath = Path(workspacePath)
        let projPath = Path(projectPath)

        // Create workspace if it doesn't exist
        let workspace: XCWorkspace
        if wsPath.exists {
            workspace = try XCWorkspace(path: wsPath)
        } else {
            workspace = XCWorkspace()
        }

        // Calculate relative path from workspace to project
        let relativePath = try calculateRelativePath(from: wsPath, to: projPath)

        let fileRef = XCWorkspaceDataFileRef(location: .group(relativePath))
        let element = XCWorkspaceDataElement.file(fileRef)

        if let group = groupName {
            // Find or create group
            if findGroup(named: group, in: workspace.data.children) != nil {
                // Add to existing group
                var updatedChildren = workspace.data.children
                addToGroup(named: group, element: element, in: &updatedChildren)
                workspace.data.children = updatedChildren
            } else {
                // Create new group
                let groupElement = XCWorkspaceDataElement.group(XCWorkspaceDataGroup(
                    location: .group(group),
                    name: group,
                    children: [element]
                ))
                workspace.data.children.append(groupElement)
            }
        } else {
            workspace.data.children.append(element)
        }

        try workspace.write(path: wsPath)

        return """
        Added project to workspace:
        - Workspace: \(wsPath.lastComponent)
        - Project: \(projPath.lastComponent)
        \(groupName != nil ? "- Group: \(groupName!)" : "")
        """
    }

    /// Remove a project from a workspace
    public func removeProject(
        workspacePath: String,
        projectPath: String
    ) async throws -> String {
        let wsPath = Path(workspacePath)

        guard wsPath.exists else {
            throw SwiftStudioError.fileNotFound(workspacePath)
        }

        let workspace = try XCWorkspace(path: wsPath)
        let projectName = Path(projectPath).lastComponent

        var removed = false
        workspace.data.children = workspace.data.children.compactMap { element in
            if case .file(let fileRef) = element {
                if fileRef.location.path.contains(projectName) {
                    removed = true
                    return nil
                }
            }
            return element
        }

        guard removed else {
            throw SwiftStudioError.fileNotFound("Project '\(projectName)' not found in workspace")
        }

        try workspace.write(path: wsPath)

        return """
        Removed project from workspace:
        - Workspace: \(wsPath.lastComponent)
        - Project: \(projectName)
        """
    }

    /// Create a new workspace
    public func createWorkspace(
        workspacePath: String,
        projectPaths: [String]
    ) async throws -> String {
        let wsPath = Path(workspacePath)

        if wsPath.exists {
            throw SwiftStudioError.invalidArgument("Workspace already exists at \(workspacePath)")
        }

        let workspace = XCWorkspace()

        for projectPath in projectPaths {
            let projPath = Path(projectPath)
            let relativePath = try calculateRelativePath(from: wsPath, to: projPath)
            let fileRef = XCWorkspaceDataFileRef(location: .group(relativePath))
            workspace.data.children.append(.file(fileRef))
        }

        try workspace.write(path: wsPath)

        return """
        Created workspace: \(wsPath.lastComponent)
        - Projects: \(projectPaths.count)
        \(projectPaths.map { "  - \(Path($0).lastComponent)" }.joined(separator: "\n"))
        """
    }

    /// Get workspace structure
    public func getStructure(
        workspacePath: String
    ) async throws -> String {
        let path = Path(workspacePath)

        guard path.exists else {
            throw SwiftStudioError.fileNotFound(workspacePath)
        }

        let workspace = try XCWorkspace(path: path)

        var result = "Workspace: \(path.lastComponent)\n"
        result += formatWorkspaceChildren(workspace.data.children, indent: 0)

        return result
    }

    // MARK: - Private Helpers

    private func extractProjects(from element: XCWorkspaceDataElement, into projects: inout [String]) {
        switch element {
        case .file(let fileRef):
            if fileRef.location.path.hasSuffix(".xcodeproj") {
                projects.append(fileRef.location.path)
            }
        case .group(let group):
            for child in group.children {
                extractProjects(from: child, into: &projects)
            }
        }
    }

    private func calculateRelativePath(from workspace: Path, to project: Path) throws -> String {
        let wsDir = workspace.parent()
        let projAbsolute = project.isAbsolute ? project : (Path.current + project)

        // Simple relative path calculation
        let wsComponents = wsDir.components
        let projComponents = projAbsolute.components

        var commonCount = 0
        for (ws, proj) in zip(wsComponents, projComponents) {
            if ws == proj {
                commonCount += 1
            } else {
                break
            }
        }

        let upCount = wsComponents.count - commonCount
        let downPath = projComponents.dropFirst(commonCount)

        var relativePath = String(repeating: "../", count: upCount)
        relativePath += downPath.joined(separator: "/")

        return relativePath
    }

    private func findGroup(named name: String, in elements: [XCWorkspaceDataElement]) -> XCWorkspaceDataGroup? {
        for element in elements {
            if case .group(let group) = element {
                if group.name == name {
                    return group
                }
                if let found = findGroup(named: name, in: group.children) {
                    return found
                }
            }
        }
        return nil
    }

    private func addToGroup(named name: String, element: XCWorkspaceDataElement, in elements: inout [XCWorkspaceDataElement]) {
        for (index, existing) in elements.enumerated() {
            if case .group(let group) = existing {
                if group.name == name {
                    var newChildren = group.children
                    newChildren.append(element)
                    let newGroup = XCWorkspaceDataGroup(
                        location: group.location,
                        name: group.name,
                        children: newChildren
                    )
                    elements[index] = .group(newGroup)
                    return
                }
                var mutableChildren = group.children
                addToGroup(named: name, element: element, in: &mutableChildren)
                let newGroup = XCWorkspaceDataGroup(
                    location: group.location,
                    name: group.name,
                    children: mutableChildren
                )
                elements[index] = .group(newGroup)
            }
        }
    }

    private func formatWorkspaceChildren(_ children: [XCWorkspaceDataElement], indent: Int) -> String {
        var result = ""
        let prefix = String(repeating: "  ", count: indent)

        for element in children {
            switch element {
            case .file(let fileRef):
                let icon = fileRef.location.path.hasSuffix(".xcodeproj") ? "📦" : "📄"
                result += "\(prefix)\(icon) \(fileRef.location.path)\n"
            case .group(let group):
                result += "\(prefix)📁 \(group.name ?? group.location.path)\n"
                result += formatWorkspaceChildren(group.children, indent: indent + 1)
            }
        }

        return result
    }
}
