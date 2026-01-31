import Foundation

/// Code quality tools for linting, formatting, and modernization
public actor QualityTools {

    public init() {}

    // MARK: - Linting

    /// Run SwiftLint on source files
    public func lintCheck(
        path: String,
        configPath: String? = nil,
        fix: Bool = false
    ) async throws -> String {
        // Check if SwiftLint is available
        let swiftlintPath = try await findExecutable("swiftlint")

        var arguments = [fix ? "lint" : "lint"]
        arguments.append("--path")
        arguments.append(path)

        if let config = configPath {
            arguments.append("--config")
            arguments.append(config)
        }

        if fix {
            arguments.append("--fix")
        }

        arguments.append("--reporter")
        arguments.append("json")

        let result = try await runProcess(swiftlintPath, arguments: arguments)

        // Parse JSON output
        if let data = result.output.data(using: .utf8),
           let violations = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {

            if violations.isEmpty {
                return "✅ No SwiftLint violations found in \(path)"
            }

            var report = "SwiftLint Report for \(path):\n\n"

            let grouped = Dictionary(grouping: violations) { $0["severity"] as? String ?? "warning" }

            let errorCount = grouped["error"]?.count ?? 0
            let warningCount = grouped["warning"]?.count ?? 0

            report += "Summary: \(errorCount) errors, \(warningCount) warnings\n\n"

            for violation in violations.prefix(20) {
                let file = (violation["file"] as? String)?.components(separatedBy: "/").last ?? "unknown"
                let line = violation["line"] as? Int ?? 0
                let severity = violation["severity"] as? String ?? "warning"
                let rule = violation["rule_id"] as? String ?? "unknown"
                let reason = violation["reason"] as? String ?? ""

                let icon = severity == "error" ? "❌" : "⚠️"
                report += "\(icon) \(file):\(line) [\(rule)]\n   \(reason)\n\n"
            }

            if violations.count > 20 {
                report += "... and \(violations.count - 20) more violations\n"
            }

            return report
        }

        return result.output.isEmpty ? "SwiftLint completed with no output" : result.output
    }

    /// Format code using swift-format
    public func formatCode(
        path: String,
        configPath: String? = nil,
        inPlace: Bool = false
    ) async throws -> String {
        let swiftFormatPath = try await findExecutable("swift-format")

        var arguments: [String] = []

        if inPlace {
            arguments.append("format")
            arguments.append("--in-place")
        } else {
            arguments.append("lint")
        }

        if let config = configPath {
            arguments.append("--configuration")
            arguments.append(config)
        }

        arguments.append("--recursive")
        arguments.append(path)

        let result = try await runProcess(swiftFormatPath, arguments: arguments)

        if inPlace {
            return "✅ Formatted code in \(path)"
        } else {
            if result.output.isEmpty {
                return "✅ No formatting issues found in \(path)"
            }
            return "Formatting issues:\n\n\(result.output)"
        }
    }

    /// Organize imports in a Swift file
    public func organizeImports(
        filePath: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: filePath)
        let content = try String(contentsOf: url, encoding: .utf8)

        let lines = content.components(separatedBy: .newlines)
        var allImportLines: [String] = []  // Keep all imports for counting duplicates
        var otherLines: [String] = []
        var inImportSection = false
        var importSectionEnded = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("import ") {
                inImportSection = true
                allImportLines.append(line)
            } else if inImportSection && trimmed.isEmpty && !importSectionEnded {
                // Skip empty lines in import section
                continue
            } else {
                if inImportSection {
                    importSectionEnded = true
                }
                otherLines.append(line)
            }
        }

        // Deduplicate imports while preserving order
        var seenImports = Set<String>()
        var uniqueImports: [String] = []
        for line in allImportLines {
            if !seenImports.contains(line) {
                seenImports.insert(line)
                uniqueImports.append(line)
            }
        }

        let removedDupes = allImportLines.count - uniqueImports.count

        // Sort imports
        let sortedImports = uniqueImports.sorted { lhs, rhs in
            // System frameworks first, then third-party, then local
            let lhsModule = lhs.replacingOccurrences(of: "import ", with: "")
                .replacingOccurrences(of: "@testable ", with: "")
            let rhsModule = rhs.replacingOccurrences(of: "import ", with: "")
                .replacingOccurrences(of: "@testable ", with: "")

            let systemFrameworks = ["Foundation", "UIKit", "SwiftUI", "Combine", "CoreData", "CoreGraphics"]

            let lhsIsSystem = systemFrameworks.contains(lhsModule)
            let rhsIsSystem = systemFrameworks.contains(rhsModule)

            if lhsIsSystem && !rhsIsSystem { return true }
            if !lhsIsSystem && rhsIsSystem { return false }

            return lhsModule < rhsModule
        }

        // Rebuild file
        var newContent = sortedImports.joined(separator: "\n")
        if !sortedImports.isEmpty {
            newContent += "\n\n"
        }
        newContent += otherLines.joined(separator: "\n")

        // Write back
        try newContent.write(to: url, atomically: true, encoding: .utf8)

        return """
        Organized imports in \(filePath)
        - Total imports: \(sortedImports.count)
        - Removed duplicates: \(removedDupes)
        - Sorted: system frameworks first, then alphabetically
        """
    }

    /// Modernize Swift syntax to latest patterns
    public func modernizeSyntax(
        filePath: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: filePath)
        var content = try String(contentsOf: url, encoding: .utf8)
        var changes: [String] = []

        // Pattern 1: Replace `guard let x = x` with `guard let x`
        let guardLetPattern = #"guard let (\w+) = \1\b"#
        if let regex = try? NSRegularExpression(pattern: guardLetPattern) {
            let range = NSRange(content.startIndex..., in: content)
            let matches = regex.matches(in: content, range: range)
            if !matches.isEmpty {
                content = regex.stringByReplacingMatches(in: content, range: range, withTemplate: "guard let $1")
                changes.append("Updated \(matches.count) 'guard let x = x' to 'guard let x'")
            }
        }

        // Pattern 2: Replace `if let x = x` with `if let x`
        let ifLetPattern = #"if let (\w+) = \1\b"#
        if let regex = try? NSRegularExpression(pattern: ifLetPattern) {
            let range = NSRange(content.startIndex..., in: content)
            let matches = regex.matches(in: content, range: range)
            if !matches.isEmpty {
                content = regex.stringByReplacingMatches(in: content, range: range, withTemplate: "if let $1")
                changes.append("Updated \(matches.count) 'if let x = x' to 'if let x'")
            }
        }

        // Pattern 3: Replace `.foregroundColor(` with `.foregroundStyle(`
        if content.contains(".foregroundColor(") {
            let count = content.components(separatedBy: ".foregroundColor(").count - 1
            content = content.replacingOccurrences(of: ".foregroundColor(", with: ".foregroundStyle(")
            changes.append("Updated \(count) '.foregroundColor' to '.foregroundStyle'")
        }

        // Pattern 4: Replace `@ObservedObject` with `@Bindable` where appropriate (iOS 17+)
        // This is a suggestion only, not auto-applied due to complexity

        // Pattern 5: Replace `Task.init {` with `Task {`
        if content.contains("Task.init {") {
            let count = content.components(separatedBy: "Task.init {").count - 1
            content = content.replacingOccurrences(of: "Task.init {", with: "Task {")
            changes.append("Updated \(count) 'Task.init' to 'Task'")
        }

        // Pattern 6: Replace `.onAppear { Task {` with `.task {`
        // Complex pattern, add as suggestion
        if content.contains(".onAppear {") && content.contains("Task {") {
            changes.append("Consider: Replace '.onAppear { Task {' blocks with '.task {' modifier")
        }

        if changes.isEmpty {
            return "No modernization changes needed for \(filePath)"
        }

        try content.write(to: url, atomically: true, encoding: .utf8)

        return """
        Modernized \(filePath):
        \(changes.map { "• \($0)" }.joined(separator: "\n"))
        """
    }

    /// Check Swift 6 concurrency safety
    public func checkConcurrency(
        path: String
    ) async throws -> String {
        // Use swift build with strict concurrency checking
        let result = try await runProcess("/usr/bin/swift", arguments: [
            "build",
            "--path", path,
            "-Xswiftc", "-strict-concurrency=complete",
            "-Xswiftc", "-warn-concurrency",
            "2>&1"
        ])

        var issues: [ConcurrencyIssue] = []

        // Parse output for concurrency warnings
        let lines = result.output.components(separatedBy: .newlines)
        for line in lines {
            if line.contains("concurrency") || line.contains("Sendable") || line.contains("actor-isolated") {
                if line.contains("warning:") {
                    issues.append(ConcurrencyIssue(severity: .warning, message: line))
                } else if line.contains("error:") {
                    issues.append(ConcurrencyIssue(severity: .error, message: line))
                }
            }
        }

        if issues.isEmpty {
            return "✅ No concurrency issues found in \(path)"
        }

        var report = "Swift 6 Concurrency Check for \(path):\n\n"

        let errors = issues.filter { $0.severity == .error }
        let warnings = issues.filter { $0.severity == .warning }

        report += "Summary: \(errors.count) errors, \(warnings.count) warnings\n\n"

        if !errors.isEmpty {
            report += "❌ Errors:\n"
            for issue in errors.prefix(10) {
                report += "  \(issue.message)\n"
            }
            report += "\n"
        }

        if !warnings.isEmpty {
            report += "⚠️ Warnings:\n"
            for issue in warnings.prefix(10) {
                report += "  \(issue.message)\n"
            }
        }

        report += """

        Common fixes:
        • Add @Sendable to closure parameters
        • Mark classes as final class and add Sendable conformance
        • Use actors for shared mutable state
        • Add @MainActor to UI-related code
        • Use nonisolated for computed properties that don't access actor state
        """

        return report
    }

    /// Suggest refactoring opportunities
    public func suggestRefactor(
        filePath: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: filePath)
        let content = try String(contentsOf: url, encoding: .utf8)
        let lines = content.components(separatedBy: .newlines)

        var suggestions: [RefactoringSuggestion] = []

        // Check file length
        if lines.count > 500 {
            suggestions.append(RefactoringSuggestion(
                type: .splitFile,
                message: "File has \(lines.count) lines. Consider splitting into smaller files.",
                priority: .medium
            ))
        }

        // Check for long functions
        var currentFunctionStart = 0
        var braceCount = 0
        var inFunction = false

        for (index, line) in lines.enumerated() {
            if line.contains("func ") && line.contains("{") {
                currentFunctionStart = index
                inFunction = true
                braceCount = 1
            } else if inFunction {
                braceCount += line.filter { $0 == "{" }.count
                braceCount -= line.filter { $0 == "}" }.count

                if braceCount == 0 {
                    let functionLength = index - currentFunctionStart
                    if functionLength > 50 {
                        suggestions.append(RefactoringSuggestion(
                            type: .longFunction,
                            message: "Function starting at line \(currentFunctionStart + 1) is \(functionLength) lines. Consider breaking into smaller functions.",
                            priority: .medium
                        ))
                    }
                    inFunction = false
                }
            }
        }

        // Check for force unwraps (count ! minus != and <!-- occurrences)
        let exclamationCount = content.components(separatedBy: "!").count - 1
        let notEqualCount = content.components(separatedBy: "!=").count - 1
        let htmlCommentCount = content.components(separatedBy: "<!--").count - 1
        let forceUnwrapCount = exclamationCount - notEqualCount - htmlCommentCount
        if forceUnwrapCount > 5 {
            suggestions.append(RefactoringSuggestion(
                type: .forceUnwrap,
                message: "Found approximately \(forceUnwrapCount) force unwraps. Consider using optional binding or nil-coalescing.",
                priority: .high
            ))
        }

        // Check for deeply nested code
        var maxIndent = 0
        for line in lines {
            let indent = line.prefix(while: { $0 == " " || $0 == "\t" }).count
            maxIndent = max(maxIndent, indent / 4)
        }
        if maxIndent > 5 {
            suggestions.append(RefactoringSuggestion(
                type: .deepNesting,
                message: "Code is nested \(maxIndent) levels deep. Consider using guard statements or extracting methods.",
                priority: .medium
            ))
        }

        // Check for repeated code patterns (simple check)
        let codeBlocks = content.components(separatedBy: "\n\n")
        var seenBlocks: [String: Int] = [:]
        for block in codeBlocks where block.count > 50 {
            let normalized = block.trimmingCharacters(in: .whitespacesAndNewlines)
            seenBlocks[normalized, default: 0] += 1
        }
        let duplicates = seenBlocks.filter { $0.value > 1 }
        if !duplicates.isEmpty {
            suggestions.append(RefactoringSuggestion(
                type: .duplicateCode,
                message: "Found \(duplicates.count) potential duplicate code blocks. Consider extracting to shared functions.",
                priority: .low
            ))
        }

        // Check for missing documentation on public APIs
        var publicWithoutDocs = 0
        for (index, line) in lines.enumerated() {
            if line.contains("public ") && (line.contains("func ") || line.contains("var ") || line.contains("class ") || line.contains("struct ")) {
                let previousLine = index > 0 ? lines[index - 1] : ""
                if !previousLine.contains("///") && !previousLine.contains("/**") {
                    publicWithoutDocs += 1
                }
            }
        }
        if publicWithoutDocs > 3 {
            suggestions.append(RefactoringSuggestion(
                type: .missingDocs,
                message: "Found \(publicWithoutDocs) public APIs without documentation. Consider adding doc comments.",
                priority: .low
            ))
        }

        if suggestions.isEmpty {
            return "✅ No refactoring suggestions for \(filePath)"
        }

        var report = "Refactoring Suggestions for \(filePath):\n\n"

        let byPriority = Dictionary(grouping: suggestions) { $0.priority }
        for priority in [RefactoringPriority.high, .medium, .low] {
            guard let items = byPriority[priority], !items.isEmpty else { continue }

            let icon = priority == .high ? "🔴" : (priority == .medium ? "🟡" : "🟢")
            report += "\(icon) \(priority.rawValue.capitalized) Priority:\n"
            for item in items {
                report += "  • [\(item.type.rawValue)] \(item.message)\n"
            }
            report += "\n"
        }

        return report
    }

    // MARK: - Private Helpers

    private func findExecutable(_ name: String) async throws -> String {
        // Check common locations
        let paths = [
            "/opt/homebrew/bin/\(name)",
            "/usr/local/bin/\(name)",
            "/usr/bin/\(name)",
            "\(FileManager.default.homeDirectoryForCurrentUser.path)/.mint/bin/\(name)"
        ]

        for path in paths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }

        // Try which command
        let result = try await runProcess("/usr/bin/which", arguments: [name])
        let path = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        if !path.isEmpty && FileManager.default.fileExists(atPath: path) {
            return path
        }

        throw SwiftStudioError.fileNotFound("\(name) not found. Install with: brew install \(name)")
    }

    private func runProcess(_ path: String, arguments: [String]) async throws -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments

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

        return ProcessResult(
            exitCode: process.terminationStatus,
            output: output,
            error: error
        )
    }
}

// MARK: - Supporting Types

private struct ProcessResult {
    let exitCode: Int32
    let output: String
    let error: String
}

private struct ConcurrencyIssue {
    enum Severity { case warning, error }
    let severity: Severity
    let message: String
}

private struct RefactoringSuggestion {
    let type: RefactoringType
    let message: String
    let priority: RefactoringPriority
}

private enum RefactoringType: String {
    case splitFile = "Split File"
    case longFunction = "Long Function"
    case forceUnwrap = "Force Unwrap"
    case deepNesting = "Deep Nesting"
    case duplicateCode = "Duplicate Code"
    case missingDocs = "Missing Docs"
}

private enum RefactoringPriority: String {
    case high, medium, low
}
