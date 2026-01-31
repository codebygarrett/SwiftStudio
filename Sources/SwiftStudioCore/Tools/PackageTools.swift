import Foundation

/// Tools for manipulating Swift Package Manager packages
public actor PackageTools {

    public init() {}

    // MARK: - Package Analysis

    /// Get package information
    public func getInfo(
        packagePath: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: packagePath)
        let packageSwiftURL = url.appendingPathComponent("Package.swift")

        guard FileManager.default.fileExists(atPath: packageSwiftURL.path) else {
            throw SwiftStudioError.fileNotFound("Package.swift not found at \(packagePath)")
        }

        // Use swift package describe for accurate info
        let result = try await runSwiftPackage(at: packagePath, arguments: ["describe", "--type", "json"])

        if let data = result.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return formatPackageInfo(json)
        }

        // Fallback to parsing Package.swift directly
        let content = try String(contentsOf: packageSwiftURL, encoding: .utf8)
        return parsePackageSwift(content)
    }

    /// List package dependencies
    public func listDependencies(
        packagePath: String
    ) async throws -> String {
        let result = try await runSwiftPackage(at: packagePath, arguments: ["show-dependencies", "--format", "json"])

        if let data = result.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return formatDependencies(json)
        }

        return "Unable to parse dependencies. Raw output:\n\(result)"
    }

    // MARK: - Package Modification

    /// Add a dependency to Package.swift
    public func addDependency(
        packagePath: String,
        url: String,
        version: String,
        targetName: String? = nil
    ) async throws -> String {
        let packageSwiftPath = URL(fileURLWithPath: packagePath).appendingPathComponent("Package.swift")

        guard FileManager.default.fileExists(atPath: packageSwiftPath.path) else {
            throw SwiftStudioError.fileNotFound("Package.swift not found at \(packagePath)")
        }

        var content = try String(contentsOf: packageSwiftPath, encoding: .utf8)

        // Extract package name from URL
        let packageName = extractPackageName(from: url)

        // Build dependency string
        let dependencyString: String
        if version.hasPrefix("branch:") {
            let branch = version.replacingOccurrences(of: "branch:", with: "")
            dependencyString = ".package(url: \"\(url)\", branch: \"\(branch)\")"
        } else if version.contains("...") || version.contains("..<") {
            dependencyString = ".package(url: \"\(url)\", \(version))"
        } else {
            dependencyString = ".package(url: \"\(url)\", from: \"\(version)\")"
        }

        // Find dependencies array and add
        if let dependenciesRange = findDependenciesArray(in: content) {
            let insertPosition = content.index(before: dependenciesRange.upperBound)
            let needsComma = !content[dependenciesRange].trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("[")

            var insertion = ""
            if needsComma {
                insertion = ",\n        "
            } else {
                insertion = "\n        "
            }
            insertion += dependencyString

            content.insert(contentsOf: insertion, at: insertPosition)
        } else {
            throw SwiftStudioError.invalidArgument("Could not find dependencies array in Package.swift")
        }

        // Optionally add to target dependencies
        if let target = targetName {
            content = try addToTargetDependencies(content: content, targetName: target, packageName: packageName)
        }

        try content.write(to: packageSwiftPath, atomically: true, encoding: .utf8)

        return """
        Added dependency to Package.swift:
        - Package: \(packageName)
        - URL: \(url)
        - Version: \(version)
        \(targetName != nil ? "- Added to target: \(targetName!)" : "")
        """
    }

    /// Remove a dependency from Package.swift
    public func removeDependency(
        packagePath: String,
        packageName: String
    ) async throws -> String {
        let packageSwiftPath = URL(fileURLWithPath: packagePath).appendingPathComponent("Package.swift")

        guard FileManager.default.fileExists(atPath: packageSwiftPath.path) else {
            throw SwiftStudioError.fileNotFound("Package.swift not found at \(packagePath)")
        }

        var content = try String(contentsOf: packageSwiftPath, encoding: .utf8)

        // Find and remove the dependency line
        let patterns = [
            #"\.package\([^)]*\b\#(packageName)\b[^)]*\),?\s*\n?"#,
            #"\.package\(url:\s*"[^"]*\#(packageName)[^"]*"[^)]*\),?\s*\n?"#
        ]

        var removed = false
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let range = NSRange(content.startIndex..., in: content)
                if regex.firstMatch(in: content, range: range) != nil {
                    content = regex.stringByReplacingMatches(in: content, range: range, withTemplate: "")
                    removed = true
                    break
                }
            }
        }

        guard removed else {
            throw SwiftStudioError.invalidArgument("Dependency '\(packageName)' not found in Package.swift")
        }

        // Also remove from target dependencies
        let targetPattern = #"\.product\(name:\s*"[^"]*",\s*package:\s*"\#(packageName)"\),?\s*"#
        if let regex = try? NSRegularExpression(pattern: targetPattern, options: .caseInsensitive) {
            let range = NSRange(content.startIndex..., in: content)
            content = regex.stringByReplacingMatches(in: content, range: range, withTemplate: "")
        }

        try content.write(to: packageSwiftPath, atomically: true, encoding: .utf8)

        return """
        Removed dependency from Package.swift:
        - Package: \(packageName)
        """
    }

    /// Add a new target to Package.swift
    public func addTarget(
        packagePath: String,
        name: String,
        type: String = "regular",
        dependencies: [String] = [],
        path: String? = nil
    ) async throws -> String {
        let packageSwiftPath = URL(fileURLWithPath: packagePath).appendingPathComponent("Package.swift")

        guard FileManager.default.fileExists(atPath: packageSwiftPath.path) else {
            throw SwiftStudioError.fileNotFound("Package.swift not found at \(packagePath)")
        }

        var content = try String(contentsOf: packageSwiftPath, encoding: .utf8)

        // Build target string
        let targetType: String
        switch type.lowercased() {
        case "executable":
            targetType = ".executableTarget"
        case "test":
            targetType = ".testTarget"
        case "plugin":
            targetType = ".plugin"
        default:
            targetType = ".target"
        }

        var targetString = "\(targetType)(\n            name: \"\(name)\""

        if !dependencies.isEmpty {
            let depsString = dependencies.map { "\"\($0)\"" }.joined(separator: ", ")
            targetString += ",\n            dependencies: [\(depsString)]"
        }

        if let p = path {
            targetString += ",\n            path: \"\(p)\""
        }

        targetString += "\n        )"

        // Find targets array and add
        if let targetsRange = findTargetsArray(in: content) {
            let insertPosition = content.index(before: targetsRange.upperBound)
            let needsComma = !content[targetsRange].trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("[")

            var insertion = ""
            if needsComma {
                insertion = ",\n        "
            } else {
                insertion = "\n        "
            }
            insertion += targetString

            content.insert(contentsOf: insertion, at: insertPosition)
        } else {
            throw SwiftStudioError.invalidArgument("Could not find targets array in Package.swift")
        }

        // Create source directory
        let sourcePath = path ?? "Sources/\(name)"
        let sourceDir = URL(fileURLWithPath: packagePath).appendingPathComponent(sourcePath)
        try FileManager.default.createDirectory(at: sourceDir, withIntermediateDirectories: true)

        // Create placeholder file
        let placeholderFile = sourceDir.appendingPathComponent("\(name).swift")
        let placeholderContent = """
        // \(name).swift
        // Created by SwiftStudio

        import Foundation

        """
        try placeholderContent.write(to: placeholderFile, atomically: true, encoding: .utf8)

        try content.write(to: packageSwiftPath, atomically: true, encoding: .utf8)

        return """
        Added target to Package.swift:
        - Name: \(name)
        - Type: \(type)
        - Dependencies: \(dependencies.isEmpty ? "none" : dependencies.joined(separator: ", "))
        - Source path: \(sourcePath)
        """
    }

    /// Update Swift tools version
    public func updateToolsVersion(
        packagePath: String,
        version: String
    ) async throws -> String {
        let packageSwiftPath = URL(fileURLWithPath: packagePath).appendingPathComponent("Package.swift")

        guard FileManager.default.fileExists(atPath: packageSwiftPath.path) else {
            throw SwiftStudioError.fileNotFound("Package.swift not found at \(packagePath)")
        }

        var content = try String(contentsOf: packageSwiftPath, encoding: .utf8)

        let pattern = #"// swift-tools-version:\s*[\d.]+"#
        if let regex = try? NSRegularExpression(pattern: pattern) {
            let range = NSRange(content.startIndex..., in: content)
            content = regex.stringByReplacingMatches(
                in: content,
                range: range,
                withTemplate: "// swift-tools-version: \(version)"
            )
        }

        try content.write(to: packageSwiftPath, atomically: true, encoding: .utf8)

        return "Updated swift-tools-version to \(version)"
    }

    /// Resolve and update dependencies
    public func resolveDependencies(
        packagePath: String,
        update: Bool = false
    ) async throws -> String {
        let arguments = update ? ["update"] : ["resolve"]
        let result = try await runSwiftPackage(at: packagePath, arguments: arguments)

        return """
        \(update ? "Updated" : "Resolved") dependencies for package at \(packagePath)
        \(result.isEmpty ? "✅ Complete" : result)
        """
    }

    // MARK: - Private Helpers

    private func runSwiftPackage(at path: String, arguments: [String]) async throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/swift")
        process.arguments = ["package"] + arguments
        process.currentDirectoryURL = URL(fileURLWithPath: path)

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        let output = String(data: outputData, encoding: .utf8) ?? ""
        let error = String(data: errorData, encoding: .utf8) ?? ""

        if process.terminationStatus != 0 && !error.isEmpty {
            return output + "\n" + error
        }

        return output
    }

    private func extractPackageName(from url: String) -> String {
        // Extract name from URL like "https://github.com/user/PackageName.git"
        let components = url.components(separatedBy: "/")
        guard let last = components.last else { return url }
        return last.replacingOccurrences(of: ".git", with: "")
    }

    private func findDependenciesArray(in content: String) -> Range<String.Index>? {
        // Find "dependencies: [" and its closing "]"
        guard let startMatch = content.range(of: "dependencies:\\s*\\[", options: .regularExpression) else {
            return nil
        }

        var bracketCount = 1
        var index = startMatch.upperBound

        while index < content.endIndex && bracketCount > 0 {
            let char = content[index]
            if char == "[" { bracketCount += 1 }
            if char == "]" { bracketCount -= 1 }
            index = content.index(after: index)
        }

        return startMatch.lowerBound..<index
    }

    private func findTargetsArray(in content: String) -> Range<String.Index>? {
        guard let startMatch = content.range(of: "targets:\\s*\\[", options: .regularExpression) else {
            return nil
        }

        var bracketCount = 1
        var index = startMatch.upperBound

        while index < content.endIndex && bracketCount > 0 {
            let char = content[index]
            if char == "[" { bracketCount += 1 }
            if char == "]" { bracketCount -= 1 }
            index = content.index(after: index)
        }

        return startMatch.lowerBound..<index
    }

    private func addToTargetDependencies(content: String, targetName: String, packageName: String) throws -> String {
        var result = content

        // Find the target by name
        let targetPattern = #"\.(?:target|executableTarget|testTarget)\(\s*name:\s*"\#(targetName)""#
        guard let regex = try? NSRegularExpression(pattern: targetPattern),
              let match = regex.firstMatch(in: content, range: NSRange(content.startIndex..., in: content)) else {
            return content // Target not found, just return unchanged
        }

        // Find dependencies array within this target
        let targetStart = Range(match.range, in: content)!.lowerBound
        let searchContent = String(content[targetStart...])

        // Find closing parenthesis of target
        var parenCount = 0
        var targetEnd = searchContent.startIndex
        for (index, char) in searchContent.enumerated() {
            if char == "(" { parenCount += 1 }
            if char == ")" { parenCount -= 1 }
            if parenCount == 0 && index > 0 {
                targetEnd = searchContent.index(searchContent.startIndex, offsetBy: index)
                break
            }
        }

        let targetContent = String(searchContent[..<targetEnd])

        if targetContent.contains("dependencies:") {
            // Add to existing dependencies
            if let depsMatch = targetContent.range(of: "dependencies:\\s*\\[", options: .regularExpression) {
                let insertOffset = content.distance(from: content.startIndex, to: targetStart) +
                                   targetContent.distance(from: targetContent.startIndex, to: depsMatch.upperBound)
                let insertIndex = content.index(content.startIndex, offsetBy: insertOffset)

                let productRef = ".product(name: \"\(packageName)\", package: \"\(packageName)\")"
                result.insert(contentsOf: productRef + ", ", at: insertIndex)
            }
        } else {
            // Add dependencies array before closing paren
            let insertOffset = content.distance(from: content.startIndex, to: targetStart) +
                               targetContent.distance(from: targetContent.startIndex, to: targetEnd)
            let insertIndex = content.index(content.startIndex, offsetBy: insertOffset)

            let depsArray = ",\n            dependencies: [.product(name: \"\(packageName)\", package: \"\(packageName)\")]"
            result.insert(contentsOf: depsArray, at: insertIndex)
        }

        return result
    }

    private func formatPackageInfo(_ json: [String: Any]) -> String {
        var result = "Package Information:\n\n"

        if let name = json["name"] as? String {
            result += "Name: \(name)\n"
        }

        if let toolsVersion = json["tools_version"] as? String {
            result += "Swift Tools Version: \(toolsVersion)\n"
        }

        if let platforms = json["platforms"] as? [[String: Any]] {
            result += "\nPlatforms:\n"
            for platform in platforms {
                if let name = platform["name"] as? String,
                   let version = platform["version"] as? String {
                    result += "  - \(name) \(version)\n"
                }
            }
        }

        if let targets = json["targets"] as? [[String: Any]] {
            result += "\nTargets (\(targets.count)):\n"
            for target in targets {
                if let name = target["name"] as? String,
                   let type = target["type"] as? String {
                    result += "  - \(name) (\(type))\n"
                }
            }
        }

        if let dependencies = json["dependencies"] as? [[String: Any]] {
            result += "\nDependencies (\(dependencies.count)):\n"
            for dep in dependencies {
                if let url = dep["url"] as? String {
                    result += "  - \(url)\n"
                }
            }
        }

        return result
    }

    private func formatDependencies(_ json: [String: Any]) -> String {
        var result = "Package Dependencies:\n\n"

        func formatDep(_ dep: [String: Any], indent: Int) {
            let prefix = String(repeating: "  ", count: indent)
            if let name = dep["name"] as? String {
                result += "\(prefix)📦 \(name)\n"
                if let url = dep["url"] as? String {
                    result += "\(prefix)   URL: \(url)\n"
                }
                if let version = dep["version"] as? String {
                    result += "\(prefix)   Version: \(version)\n"
                }
                if let dependencies = dep["dependencies"] as? [[String: Any]], !dependencies.isEmpty {
                    result += "\(prefix)   Dependencies:\n"
                    for subDep in dependencies {
                        formatDep(subDep, indent: indent + 2)
                    }
                }
            }
        }

        if let name = json["name"] as? String {
            result += "📦 \(name) (root)\n"
        }

        if let dependencies = json["dependencies"] as? [[String: Any]] {
            for dep in dependencies {
                formatDep(dep, indent: 1)
            }
        }

        return result
    }

    private func parsePackageSwift(_ content: String) -> String {
        var result = "Package.swift Analysis:\n\n"

        // Extract package name
        if let nameMatch = content.range(of: #"name:\s*"([^"]+)""#, options: .regularExpression) {
            let name = content[nameMatch].replacingOccurrences(of: "name:", with: "")
                .trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: "\"", with: "")
            result += "Name: \(name)\n"
        }

        // Extract swift-tools-version
        if let versionMatch = content.range(of: #"swift-tools-version:\s*[\d.]+"#, options: .regularExpression) {
            let version = content[versionMatch].replacingOccurrences(of: "swift-tools-version:", with: "")
                .trimmingCharacters(in: .whitespaces)
            result += "Swift Tools Version: \(version)\n"
        }

        return result
    }
}
