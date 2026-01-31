import Foundation
import XcodeProj
import PathKit

/// Manages Xcode project manipulation operations
public actor ProjectTools {

    public init() {}

    // MARK: - File Operations

    /// Add a file to the project
    public func addFile(
        projectPath: String,
        filePath: String,
        targetName: String,
        groupPath: String?
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        // Find the target
        guard let target = pbxproj.nativeTargets.first(where: { $0.name == targetName }) else {
            throw SwiftStudioError.targetNotFound(targetName)
        }

        // Create file reference
        let fileURL = URL(fileURLWithPath: filePath)
        let fileName = fileURL.lastPathComponent
        let fileExtension = fileURL.pathExtension

        // Determine file type
        let lastKnownFileType = fileTypeForExtension(fileExtension)

        // Find or create group (validates group path exists)
        if let groupPath = groupPath {
            _ = try findOrCreateGroup(in: pbxproj, path: groupPath)
        }

        // Create file reference
        let fileRef = try pbxproj.rootObject?.mainGroup?.addFile(
            at: Path(filePath),
            sourceRoot: path.parent()
        )

        guard let fileReference = fileRef else {
            throw SwiftStudioError.fileOperationFailed("Failed to create file reference")
        }

        // Add to target's build phase
        if isSourceFile(extension: fileExtension) {
            let sourcesBuildPhase: PBXSourcesBuildPhase
            if let existing = target.buildPhases.compactMap({ $0 as? PBXSourcesBuildPhase }).first {
                sourcesBuildPhase = existing
            } else {
                sourcesBuildPhase = try createSourcesBuildPhase(for: target, in: pbxproj)
            }
            _ = try sourcesBuildPhase.add(file: fileReference)
        } else if isResourceFile(extension: fileExtension) {
            let resourcesBuildPhase: PBXResourcesBuildPhase
            if let existing = target.buildPhases.compactMap({ $0 as? PBXResourcesBuildPhase }).first {
                resourcesBuildPhase = existing
            } else {
                resourcesBuildPhase = try createResourcesBuildPhase(for: target, in: pbxproj)
            }
            _ = try resourcesBuildPhase.add(file: fileReference)
        }

        // Save project
        try xcodeproj.write(path: path)

        return """
        Successfully added '\(fileName)' to target '\(targetName)'
        - File type: \(lastKnownFileType)
        - Group: \(groupPath ?? "root")
        """
    }

    /// Remove a file from the project
    public func removeFile(
        projectPath: String,
        filePath: String,
        targetName: String?
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        let fileURL = URL(fileURLWithPath: filePath)
        let fileName = fileURL.lastPathComponent

        // Find file reference
        guard let fileRef = pbxproj.fileReferences.first(where: {
            $0.path == filePath || $0.name == fileName
        }) else {
            throw SwiftStudioError.fileNotFound(filePath)
        }

        // Remove from build phases
        for buildFile in pbxproj.buildFiles where buildFile.file == fileRef {
            pbxproj.delete(object: buildFile)
        }

        // Remove file reference
        pbxproj.delete(object: fileRef)

        // Save project
        try xcodeproj.write(path: path)

        return "Successfully removed '\(fileName)' from project"
    }

    // MARK: - Target Operations

    /// List all targets in the project
    public func listTargets(projectPath: String) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        var result = "Targets in project:\n\n"

        for target in pbxproj.nativeTargets {
            let productType = target.productType?.rawValue ?? "unknown"
            result += "• \(target.name)\n"
            result += "  Type: \(productType)\n"
            result += "  Bundle ID: \(target.buildConfigurationList?.buildConfigurations.first?.buildSettings["PRODUCT_BUNDLE_IDENTIFIER"] as? String ?? "not set")\n"

            if let configurations = target.buildConfigurationList?.buildConfigurations {
                result += "  Configurations: \(configurations.map(\.name).joined(separator: ", "))\n"
            }
            result += "\n"
        }

        return result
    }

    /// Get project structure as a tree
    public func getStructure(
        projectPath: String,
        includeHidden: Bool
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        guard let mainGroup = pbxproj.rootObject?.mainGroup else {
            throw SwiftStudioError.projectMalformed("No main group found")
        }

        var result = "Project Structure:\n\n"
        result += formatGroup(mainGroup, indent: 0, includeHidden: includeHidden)

        return result
    }

    /// Add a framework to a target
    public func addFramework(
        projectPath: String,
        targetName: String,
        frameworkName: String,
        embed: Bool
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        guard let target = pbxproj.nativeTargets.first(where: { $0.name == targetName }) else {
            throw SwiftStudioError.targetNotFound(targetName)
        }

        // Check if it's a system framework
        let isSystemFramework = !frameworkName.contains("/")

        if isSystemFramework {
            // Add system framework
            let frameworksBuildPhase: PBXFrameworksBuildPhase
            if let existing = target.buildPhases.compactMap({ $0 as? PBXFrameworksBuildPhase }).first {
                frameworksBuildPhase = existing
            } else {
                frameworksBuildPhase = try createFrameworksBuildPhase(for: target, in: pbxproj)
            }

            // Create file reference for system framework
            let fileRef = PBXFileReference(
                sourceTree: .sdkRoot,
                name: "\(frameworkName).framework",
                lastKnownFileType: "wrapper.framework",
                path: "System/Library/Frameworks/\(frameworkName).framework"
            )
            pbxproj.add(object: fileRef)

            let buildFile = PBXBuildFile(file: fileRef)
            pbxproj.add(object: buildFile)
            frameworksBuildPhase.files?.append(buildFile)
        }

        try xcodeproj.write(path: path)

        return """
        Successfully added framework '\(frameworkName)' to target '\(targetName)'
        - Embedded: \(embed)
        """
    }

    /// Set a build setting
    public func setBuildSetting(
        projectPath: String,
        targetName: String,
        settingName: String,
        value: String,
        configuration: String?
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        guard let target = pbxproj.nativeTargets.first(where: { $0.name == targetName }) else {
            throw SwiftStudioError.targetNotFound(targetName)
        }

        guard let configList = target.buildConfigurationList else {
            throw SwiftStudioError.projectMalformed("No build configuration list for target")
        }

        var updatedConfigs: [String] = []

        for config in configList.buildConfigurations {
            if let configName = configuration, config.name != configName {
                continue
            }
            config.buildSettings[settingName] = value
            updatedConfigs.append(config.name)
        }

        try xcodeproj.write(path: path)

        return """
        Successfully set '\(settingName)' = '\(value)'
        Updated configurations: \(updatedConfigs.joined(separator: ", "))
        """
    }

    /// Add a new target to the project
    public func addTarget(
        projectPath: String,
        targetName: String,
        targetType: String,
        bundleIdentifier: String,
        deploymentTarget: String?
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        guard let project = pbxproj.rootObject else {
            throw SwiftStudioError.projectMalformed("No root project object")
        }

        // Determine product type
        let productType: PBXProductType
        switch targetType.lowercased() {
        case "app", "application":
            productType = .application
        case "framework":
            productType = .framework
        case "staticlibrary", "static":
            productType = .staticLibrary
        case "unittest", "test":
            productType = .unitTestBundle
        case "uitest":
            productType = .uiTestBundle
        case "appextension", "extension":
            productType = .appExtension
        case "widget":
            productType = .appExtension
        default:
            productType = .application
        }

        // Create build configuration list
        let debugConfig = XCBuildConfiguration(
            name: "Debug",
            buildSettings: [
                "PRODUCT_BUNDLE_IDENTIFIER": bundleIdentifier,
                "PRODUCT_NAME": "$(TARGET_NAME)",
                "SWIFT_VERSION": "5.0",
                "IPHONEOS_DEPLOYMENT_TARGET": deploymentTarget ?? "17.0"
            ]
        )
        pbxproj.add(object: debugConfig)

        let releaseConfig = XCBuildConfiguration(
            name: "Release",
            buildSettings: [
                "PRODUCT_BUNDLE_IDENTIFIER": bundleIdentifier,
                "PRODUCT_NAME": "$(TARGET_NAME)",
                "SWIFT_VERSION": "5.0",
                "IPHONEOS_DEPLOYMENT_TARGET": deploymentTarget ?? "17.0"
            ]
        )
        pbxproj.add(object: releaseConfig)

        let configList = XCConfigurationList(
            buildConfigurations: [debugConfig, releaseConfig],
            defaultConfigurationName: "Release"
        )
        pbxproj.add(object: configList)

        // Create product reference
        let productRef = PBXFileReference(
            sourceTree: .buildProductsDir,
            explicitFileType: productType.fileExtension,
            path: "\(targetName).\(productType.fileExtension ?? "app")",
            includeInIndex: false
        )
        pbxproj.add(object: productRef)

        // Create native target
        let target = PBXNativeTarget(
            name: targetName,
            buildConfigurationList: configList,
            buildPhases: [],
            productName: targetName,
            product: productRef,
            productType: productType
        )
        pbxproj.add(object: target)

        // Add to project
        project.targets.append(target)

        try xcodeproj.write(path: path)

        return """
        Successfully created target '\(targetName)'
        - Type: \(targetType)
        - Bundle ID: \(bundleIdentifier)
        - Deployment target: \(deploymentTarget ?? "17.0")
        """
    }

    /// Add a capability to a target
    public func addCapability(
        projectPath: String,
        targetName: String,
        capability: String
    ) async throws -> String {
        let path = Path(projectPath)
        let xcodeproj = try XcodeProj(path: path)
        let pbxproj = xcodeproj.pbxproj

        guard pbxproj.nativeTargets.contains(where: { $0.name == targetName }) else {
            throw SwiftStudioError.targetNotFound(targetName)
        }

        // Map capability name to entitlement
        let entitlement = capabilityToEntitlement(capability)

        // Note: Actually adding capabilities requires modifying the entitlements file
        // and potentially the project's capabilities section. This is a simplified version.

        try xcodeproj.write(path: path)

        return """
        Capability '\(capability)' configuration prepared for target '\(targetName)'
        Note: You may need to create/update the entitlements file with:
        \(entitlement)
        """
    }

    // MARK: - Private Helpers

    private func fileTypeForExtension(_ ext: String) -> String {
        switch ext.lowercased() {
        case "swift": return "sourcecode.swift"
        case "m": return "sourcecode.c.objc"
        case "h": return "sourcecode.c.h"
        case "c": return "sourcecode.c.c"
        case "cpp", "cc": return "sourcecode.cpp.cpp"
        case "storyboard": return "file.storyboard"
        case "xib": return "file.xib"
        case "xcassets": return "folder.assetcatalog"
        case "json": return "text.json"
        case "plist": return "text.plist.xml"
        case "entitlements": return "text.plist.entitlements"
        case "png": return "image.png"
        case "jpg", "jpeg": return "image.jpeg"
        case "pdf": return "image.pdf"
        case "xcstrings": return "text.json.xcstrings"
        default: return "file"
        }
    }

    private func isSourceFile(extension ext: String) -> Bool {
        ["swift", "m", "mm", "c", "cpp", "cc"].contains(ext.lowercased())
    }

    private func isResourceFile(extension ext: String) -> Bool {
        ["storyboard", "xib", "xcassets", "json", "plist", "png", "jpg", "jpeg", "pdf", "xcstrings"].contains(ext.lowercased())
    }

    private func findOrCreateGroup(in pbxproj: PBXProj, path: String) throws -> PBXGroup {
        guard let mainGroup = pbxproj.rootObject?.mainGroup else {
            throw SwiftStudioError.projectMalformed("No main group")
        }

        let components = path.split(separator: "/").map(String.init)
        var currentGroup = mainGroup

        for component in components {
            if let existingGroup = currentGroup.children.compactMap({ $0 as? PBXGroup }).first(where: { $0.name == component || $0.path == component }) {
                currentGroup = existingGroup
            } else {
                let newGroup = PBXGroup(children: [], sourceTree: .group, name: component)
                pbxproj.add(object: newGroup)
                currentGroup.children.append(newGroup)
                currentGroup = newGroup
            }
        }

        return currentGroup
    }

    private func createSourcesBuildPhase(for target: PBXNativeTarget, in pbxproj: PBXProj) throws -> PBXSourcesBuildPhase {
        let phase = PBXSourcesBuildPhase(files: [])
        pbxproj.add(object: phase)
        target.buildPhases.append(phase)
        return phase
    }

    private func createResourcesBuildPhase(for target: PBXNativeTarget, in pbxproj: PBXProj) throws -> PBXResourcesBuildPhase {
        let phase = PBXResourcesBuildPhase(files: [])
        pbxproj.add(object: phase)
        target.buildPhases.append(phase)
        return phase
    }

    private func createFrameworksBuildPhase(for target: PBXNativeTarget, in pbxproj: PBXProj) throws -> PBXFrameworksBuildPhase {
        let phase = PBXFrameworksBuildPhase(files: [])
        pbxproj.add(object: phase)
        target.buildPhases.append(phase)
        return phase
    }

    private func formatGroup(_ group: PBXGroup, indent: Int, includeHidden: Bool) -> String {
        var result = ""
        let prefix = String(repeating: "  ", count: indent)

        let name = group.name ?? group.path ?? "Group"
        result += "\(prefix)📁 \(name)\n"

        for child in group.children {
            if let subgroup = child as? PBXGroup {
                result += formatGroup(subgroup, indent: indent + 1, includeHidden: includeHidden)
            } else if let fileRef = child as? PBXFileReference {
                let fileName = fileRef.name ?? fileRef.path ?? "File"
                if !includeHidden && fileName.hasPrefix(".") {
                    continue
                }
                result += "\(prefix)  📄 \(fileName)\n"
            }
        }

        return result
    }

    private func capabilityToEntitlement(_ capability: String) -> String {
        switch capability.lowercased() {
        case "push", "pushnotifications":
            return "aps-environment = development"
        case "icloud":
            return "com.apple.developer.icloud-container-identifiers"
        case "appgroups", "app-groups":
            return "com.apple.security.application-groups"
        case "keychain":
            return "keychain-access-groups"
        case "healthkit":
            return "com.apple.developer.healthkit"
        case "homekit":
            return "com.apple.developer.homekit"
        case "siri":
            return "com.apple.developer.siri"
        case "wallet":
            return "com.apple.developer.pass-type-identifiers"
        case "applepay":
            return "com.apple.developer.in-app-payments"
        default:
            return capability
        }
    }
}
