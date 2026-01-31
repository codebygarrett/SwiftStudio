import Foundation

/// Documentation generation and validation tools
public actor DocumentationTools {

    public init() {}

    // MARK: - Documentation Generation

    /// Generate documentation header for a function or type
    public func generateHeader(
        filePath: String,
        lineNumber: Int
    ) async throws -> String {
        let url = URL(fileURLWithPath: filePath)
        let content = try String(contentsOf: url, encoding: .utf8)
        let lines = content.components(separatedBy: .newlines)

        guard lineNumber > 0 && lineNumber <= lines.count else {
            throw SwiftStudioError.invalidArgument("Line number \(lineNumber) is out of range")
        }

        let targetLine = lines[lineNumber - 1]

        // Parse the declaration
        if let funcMatch = parseFunction(targetLine) {
            return generateFunctionDoc(funcMatch)
        } else if let typeMatch = parseType(targetLine) {
            return generateTypeDoc(typeMatch)
        } else if let propertyMatch = parseProperty(targetLine) {
            return generatePropertyDoc(propertyMatch)
        }

        return "/// <#Description#>"
    }

    /// Validate documentation coverage
    public func validateCoverage(
        path: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: path)
        var isDirectory: ObjCBool = false

        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
            throw SwiftStudioError.fileNotFound(path)
        }

        var allFiles: [URL] = []

        if isDirectory.boolValue {
            let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                if fileURL.pathExtension == "swift" {
                    allFiles.append(fileURL)
                }
            }
        } else {
            allFiles.append(url)
        }

        var stats = DocumentationStats()

        for fileURL in allFiles {
            let fileStats = try analyzeFile(fileURL)
            stats.merge(fileStats)
        }

        let coverage = stats.totalPublic > 0
            ? Double(stats.documented) / Double(stats.totalPublic) * 100
            : 100

        var report = """
        Documentation Coverage Report for \(path)

        Coverage: \(String(format: "%.1f", coverage))%

        Summary:
        • Public declarations: \(stats.totalPublic)
        • Documented: \(stats.documented)
        • Missing documentation: \(stats.undocumented)

        By Type:
        • Functions: \(stats.documentedFunctions)/\(stats.totalFunctions)
        • Types: \(stats.documentedTypes)/\(stats.totalTypes)
        • Properties: \(stats.documentedProperties)/\(stats.totalProperties)

        """

        if !stats.undocumentedItems.isEmpty {
            report += "\nUndocumented Items:\n"
            for item in stats.undocumentedItems.prefix(20) {
                report += "  ❌ \(item.file):\(item.line) - \(item.name)\n"
            }
            if stats.undocumentedItems.count > 20 {
                report += "  ... and \(stats.undocumentedItems.count - 20) more\n"
            }
        }

        return report
    }

    /// Generate README from public API
    public func generateReadme(
        path: String,
        outputPath: String,
        title: String,
        description: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: path)
        var isDirectory: ObjCBool = false

        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
            throw SwiftStudioError.fileNotFound(path)
        }

        var allFiles: [URL] = []

        if isDirectory.boolValue {
            let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                if fileURL.pathExtension == "swift" {
                    allFiles.append(fileURL)
                }
            }
        } else {
            allFiles.append(url)
        }

        var publicAPI: [APIEntry] = []

        for fileURL in allFiles {
            let entries = try extractPublicAPI(from: fileURL)
            publicAPI.append(contentsOf: entries)
        }

        // Group by type
        let types = publicAPI.filter { $0.kind == .type }
        let functions = publicAPI.filter { $0.kind == .function }
        let properties = publicAPI.filter { $0.kind == .property }

        var readme = """
        # \(title)

        \(description)

        ## Installation

        ```swift
        dependencies: [
            .package(url: "<repository-url>", from: "1.0.0")
        ]
        ```

        ## Usage

        ```swift
        import \(title.replacingOccurrences(of: " ", with: ""))
        ```

        ## API Reference

        """

        if !types.isEmpty {
            readme += "\n### Types\n\n"
            for entry in types.sorted(by: { $0.name < $1.name }) {
                readme += "#### `\(entry.name)`\n\n"
                if !entry.documentation.isEmpty {
                    readme += "\(entry.documentation)\n\n"
                }
                readme += "```swift\n\(entry.declaration)\n```\n\n"
            }
        }

        if !functions.isEmpty {
            readme += "\n### Functions\n\n"
            for entry in functions.sorted(by: { $0.name < $1.name }) {
                readme += "#### `\(entry.name)`\n\n"
                if !entry.documentation.isEmpty {
                    readme += "\(entry.documentation)\n\n"
                }
                readme += "```swift\n\(entry.declaration)\n```\n\n"
            }
        }

        if !properties.isEmpty {
            readme += "\n### Properties\n\n"
            for entry in properties.sorted(by: { $0.name < $1.name }) {
                readme += "- `\(entry.name)`: \(entry.documentation.isEmpty ? entry.declaration : entry.documentation)\n"
            }
        }

        readme += """

        ## License

        MIT License

        """

        let outputURL = URL(fileURLWithPath: outputPath)
        try readme.write(to: outputURL, atomically: true, encoding: .utf8)

        return """
        Generated README at: \(outputPath)
        - Types documented: \(types.count)
        - Functions documented: \(functions.count)
        - Properties documented: \(properties.count)
        """
    }

    /// Extract public API from source
    public func extractAPI(
        path: String,
        format: String = "markdown"
    ) async throws -> String {
        let url = URL(fileURLWithPath: path)
        var isDirectory: ObjCBool = false

        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
            throw SwiftStudioError.fileNotFound(path)
        }

        var allFiles: [URL] = []

        if isDirectory.boolValue {
            let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                if fileURL.pathExtension == "swift" {
                    allFiles.append(fileURL)
                }
            }
        } else {
            allFiles.append(url)
        }

        var publicAPI: [APIEntry] = []

        for fileURL in allFiles {
            let entries = try extractPublicAPI(from: fileURL)
            publicAPI.append(contentsOf: entries)
        }

        switch format.lowercased() {
        case "json":
            return try formatAsJSON(publicAPI)
        case "markdown", "md":
            return formatAsMarkdown(publicAPI)
        default:
            return formatAsPlainText(publicAPI)
        }
    }

    /// Generate changelog from git history
    public func generateChangelog(
        repoPath: String,
        outputPath: String,
        fromTag: String? = nil,
        toTag: String? = nil
    ) async throws -> String {
        // Get git log
        var arguments = ["log", "--pretty=format:%H|%s|%an|%ad", "--date=short"]

        if let from = fromTag, let to = toTag {
            arguments.append("\(from)..\(to)")
        } else if let from = fromTag {
            arguments.append("\(from)..HEAD")
        } else {
            arguments.append("-50") // Last 50 commits
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = arguments
        process.currentDirectoryURL = URL(fileURLWithPath: repoPath)

        let outputPipe = Pipe()
        process.standardOutput = outputPipe

        try process.run()
        process.waitUntilExit()

        let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""

        // Parse commits
        var commits: [GitCommit] = []
        for line in output.components(separatedBy: .newlines) where !line.isEmpty {
            let parts = line.components(separatedBy: "|")
            if parts.count >= 4 {
                commits.append(GitCommit(
                    hash: String(parts[0].prefix(7)),
                    message: parts[1],
                    author: parts[2],
                    date: parts[3]
                ))
            }
        }

        // Categorize by conventional commit types
        var features: [GitCommit] = []
        var fixes: [GitCommit] = []
        var breaking: [GitCommit] = []
        var other: [GitCommit] = []

        for commit in commits {
            let msg = commit.message.lowercased()
            if msg.hasPrefix("feat") || msg.contains("add") || msg.contains("new") {
                features.append(commit)
            } else if msg.hasPrefix("fix") || msg.contains("bug") || msg.contains("patch") {
                fixes.append(commit)
            } else if msg.contains("breaking") || msg.contains("!:") {
                breaking.append(commit)
            } else {
                other.append(commit)
            }
        }

        // Generate changelog
        var changelog = """
        # Changelog

        """

        let version = toTag ?? "Unreleased"
        let date = commits.first?.date ?? Date().formatted(date: .numeric, time: .omitted)

        changelog += "## [\(version)] - \(date)\n\n"

        if !breaking.isEmpty {
            changelog += "### ⚠️ Breaking Changes\n\n"
            for commit in breaking {
                changelog += "- \(commit.message) (\(commit.hash))\n"
            }
            changelog += "\n"
        }

        if !features.isEmpty {
            changelog += "### ✨ Features\n\n"
            for commit in features {
                changelog += "- \(commit.message) (\(commit.hash))\n"
            }
            changelog += "\n"
        }

        if !fixes.isEmpty {
            changelog += "### 🐛 Bug Fixes\n\n"
            for commit in fixes {
                changelog += "- \(commit.message) (\(commit.hash))\n"
            }
            changelog += "\n"
        }

        if !other.isEmpty && (features.isEmpty && fixes.isEmpty) {
            changelog += "### Other Changes\n\n"
            for commit in other.prefix(10) {
                changelog += "- \(commit.message) (\(commit.hash))\n"
            }
            changelog += "\n"
        }

        let outputURL = URL(fileURLWithPath: outputPath)
        try changelog.write(to: outputURL, atomically: true, encoding: .utf8)

        return """
        Generated changelog at: \(outputPath)
        - Total commits: \(commits.count)
        - Features: \(features.count)
        - Bug fixes: \(fixes.count)
        - Breaking changes: \(breaking.count)
        """
    }

    // MARK: - Private Helpers

    private func parseFunction(_ line: String) -> FunctionMatch? {
        let pattern = #"(?:public\s+)?(?:static\s+)?func\s+(\w+)\s*(?:<[^>]+>)?\s*\(([^)]*)\)\s*(?:async\s+)?(?:throws\s+)?(?:->\s*(.+))?"#

        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }

        let name = Range(match.range(at: 1), in: line).map { String(line[$0]) } ?? ""
        let params = Range(match.range(at: 2), in: line).map { String(line[$0]) } ?? ""
        let returnType = Range(match.range(at: 3), in: line).map { String(line[$0]) }

        return FunctionMatch(name: name, parameters: params, returnType: returnType)
    }

    private func parseType(_ line: String) -> TypeMatch? {
        let pattern = #"(?:public\s+)?(?:final\s+)?(class|struct|enum|actor|protocol)\s+(\w+)"#

        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }

        let kind = Range(match.range(at: 1), in: line).map { String(line[$0]) } ?? ""
        let name = Range(match.range(at: 2), in: line).map { String(line[$0]) } ?? ""

        return TypeMatch(kind: kind, name: name)
    }

    private func parseProperty(_ line: String) -> PropertyMatch? {
        let pattern = #"(?:public\s+)?(?:static\s+)?(?:let|var)\s+(\w+)\s*:\s*([^=]+)"#

        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }

        let name = Range(match.range(at: 1), in: line).map { String(line[$0]) } ?? ""
        let type = Range(match.range(at: 2), in: line).map { String(line[$0]).trimmingCharacters(in: .whitespaces) } ?? ""

        return PropertyMatch(name: name, type: type)
    }

    private func generateFunctionDoc(_ match: FunctionMatch) -> String {
        var doc = "/// <#Description#>\n"

        // Parse parameters
        let params = match.parameters.components(separatedBy: ",")
        for param in params {
            let trimmed = param.trimmingCharacters(in: .whitespaces)
            if let colonIndex = trimmed.firstIndex(of: ":") {
                var paramName = String(trimmed[..<colonIndex]).trimmingCharacters(in: .whitespaces)
                // Handle external/internal names
                let parts = paramName.components(separatedBy: " ")
                paramName = parts.last ?? paramName
                if !paramName.isEmpty && paramName != "_" {
                    doc += "/// - Parameter \(paramName): <#Description#>\n"
                }
            }
        }

        if let returnType = match.returnType, !returnType.isEmpty && returnType != "Void" {
            doc += "/// - Returns: <#Description#>\n"
        }

        return doc
    }

    private func generateTypeDoc(_ match: TypeMatch) -> String {
        return """
        /// <#Description#>
        ///
        /// ## Overview
        ///
        /// <#Detailed description#>
        ///
        /// ## Example
        ///
        /// ```swift
        /// let \(match.name.lowercased()) = \(match.name)()
        /// ```

        """
    }

    private func generatePropertyDoc(_ match: PropertyMatch) -> String {
        return "/// <#Description#>"
    }

    private func analyzeFile(_ url: URL) throws -> DocumentationStats {
        let content = try String(contentsOf: url, encoding: .utf8)
        let lines = content.components(separatedBy: .newlines)

        var stats = DocumentationStats()
        let fileName = url.lastPathComponent

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            guard trimmed.hasPrefix("public ") else { continue }

            let previousLine = index > 0 ? lines[index - 1].trimmingCharacters(in: .whitespaces) : ""
            let hasDoc = previousLine.hasPrefix("///") || previousLine.hasPrefix("/**")

            if trimmed.contains("func ") {
                stats.totalFunctions += 1
                stats.totalPublic += 1
                if hasDoc {
                    stats.documentedFunctions += 1
                    stats.documented += 1
                } else {
                    let name = extractName(from: trimmed, type: "func")
                    stats.undocumentedItems.append(UndocumentedItem(file: fileName, line: index + 1, name: name))
                    stats.undocumented += 1
                }
            } else if trimmed.contains("class ") || trimmed.contains("struct ") ||
                      trimmed.contains("enum ") || trimmed.contains("protocol ") ||
                      trimmed.contains("actor ") {
                stats.totalTypes += 1
                stats.totalPublic += 1
                if hasDoc {
                    stats.documentedTypes += 1
                    stats.documented += 1
                } else {
                    let name = extractName(from: trimmed, type: "type")
                    stats.undocumentedItems.append(UndocumentedItem(file: fileName, line: index + 1, name: name))
                    stats.undocumented += 1
                }
            } else if trimmed.contains("var ") || trimmed.contains("let ") {
                stats.totalProperties += 1
                stats.totalPublic += 1
                if hasDoc {
                    stats.documentedProperties += 1
                    stats.documented += 1
                } else {
                    let name = extractName(from: trimmed, type: "property")
                    stats.undocumentedItems.append(UndocumentedItem(file: fileName, line: index + 1, name: name))
                    stats.undocumented += 1
                }
            }
        }

        return stats
    }

    private func extractName(from line: String, type: String) -> String {
        let keywords = ["public", "private", "internal", "fileprivate", "static", "final", "class", "struct", "enum", "protocol", "actor", "func", "var", "let", "async", "throws"]

        let words = line.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && !keywords.contains($0) }

        return words.first ?? "unknown"
    }

    private func extractPublicAPI(from url: URL) throws -> [APIEntry] {
        let content = try String(contentsOf: url, encoding: .utf8)
        let lines = content.components(separatedBy: .newlines)

        var entries: [APIEntry] = []
        var currentDoc = ""

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("///") {
                currentDoc += trimmed.dropFirst(3).trimmingCharacters(in: .whitespaces) + "\n"
            } else if trimmed.hasPrefix("/**") {
                // Multi-line doc comment start
                currentDoc = ""
            } else if trimmed.hasPrefix("public ") {
                let kind: APIKind
                if trimmed.contains("func ") {
                    kind = .function
                } else if trimmed.contains("class ") || trimmed.contains("struct ") ||
                          trimmed.contains("enum ") || trimmed.contains("protocol ") ||
                          trimmed.contains("actor ") {
                    kind = .type
                } else if trimmed.contains("var ") || trimmed.contains("let ") {
                    kind = .property
                } else {
                    currentDoc = ""
                    continue
                }

                let name = extractName(from: trimmed, type: "")

                entries.append(APIEntry(
                    name: name,
                    kind: kind,
                    declaration: trimmed,
                    documentation: currentDoc.trimmingCharacters(in: .whitespacesAndNewlines),
                    file: url.lastPathComponent,
                    line: index + 1
                ))

                currentDoc = ""
            } else {
                currentDoc = ""
            }
        }

        return entries
    }

    private func formatAsJSON(_ entries: [APIEntry]) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(entries)
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    private func formatAsMarkdown(_ entries: [APIEntry]) -> String {
        var md = "# Public API\n\n"

        let types = entries.filter { $0.kind == .type }
        let functions = entries.filter { $0.kind == .function }
        let properties = entries.filter { $0.kind == .property }

        if !types.isEmpty {
            md += "## Types\n\n"
            for entry in types {
                md += "### \(entry.name)\n\n"
                if !entry.documentation.isEmpty {
                    md += "\(entry.documentation)\n\n"
                }
                md += "```swift\n\(entry.declaration)\n```\n\n"
            }
        }

        if !functions.isEmpty {
            md += "## Functions\n\n"
            for entry in functions {
                md += "### \(entry.name)\n\n"
                if !entry.documentation.isEmpty {
                    md += "\(entry.documentation)\n\n"
                }
                md += "```swift\n\(entry.declaration)\n```\n\n"
            }
        }

        if !properties.isEmpty {
            md += "## Properties\n\n"
            for entry in properties {
                md += "- **\(entry.name)**: \(entry.documentation.isEmpty ? entry.declaration : entry.documentation)\n"
            }
        }

        return md
    }

    private func formatAsPlainText(_ entries: [APIEntry]) -> String {
        var text = "Public API\n\n"

        for entry in entries {
            text += "[\(entry.kind.rawValue)] \(entry.name)\n"
            text += "  \(entry.declaration)\n"
            if !entry.documentation.isEmpty {
                text += "  Doc: \(entry.documentation.prefix(100))...\n"
            }
            text += "\n"
        }

        return text
    }
}

// MARK: - Supporting Types

private struct FunctionMatch {
    let name: String
    let parameters: String
    let returnType: String?
}

private struct TypeMatch {
    let kind: String
    let name: String
}

private struct PropertyMatch {
    let name: String
    let type: String
}

private struct DocumentationStats {
    var totalPublic = 0
    var documented = 0
    var undocumented = 0
    var totalFunctions = 0
    var documentedFunctions = 0
    var totalTypes = 0
    var documentedTypes = 0
    var totalProperties = 0
    var documentedProperties = 0
    var undocumentedItems: [UndocumentedItem] = []

    mutating func merge(_ other: DocumentationStats) {
        totalPublic += other.totalPublic
        documented += other.documented
        undocumented += other.undocumented
        totalFunctions += other.totalFunctions
        documentedFunctions += other.documentedFunctions
        totalTypes += other.totalTypes
        documentedTypes += other.documentedTypes
        totalProperties += other.totalProperties
        documentedProperties += other.documentedProperties
        undocumentedItems.append(contentsOf: other.undocumentedItems)
    }
}

private struct UndocumentedItem {
    let file: String
    let line: Int
    let name: String
}

private struct APIEntry: Codable {
    let name: String
    let kind: APIKind
    let declaration: String
    let documentation: String
    let file: String
    let line: Int
}

private enum APIKind: String, Codable {
    case type, function, property
}

private struct GitCommit {
    let hash: String
    let message: String
    let author: String
    let date: String
}
