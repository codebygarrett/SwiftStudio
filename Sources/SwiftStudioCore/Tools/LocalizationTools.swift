import Foundation

/// Manages String Catalog (.xcstrings) and XLIFF localization operations
public actor LocalizationTools {

    public init() {}

    // MARK: - String Catalog Operations

    /// Add a localization key to a string catalog
    public func addKey(
        catalogPath: String,
        key: String,
        defaultValue: String,
        comment: String? = nil
    ) async throws -> String {
        let url = URL(fileURLWithPath: catalogPath)
        var catalog = try loadStringCatalog(from: url)

        // Add or update the string
        var stringEntry: [String: Any] = [:]

        if let comment = comment {
            stringEntry["comment"] = comment
        }

        // Add default localization
        stringEntry["localizations"] = [
            "en": [
                "stringUnit": [
                    "state": "translated",
                    "value": defaultValue
                ]
            ]
        ]

        // Update the strings dictionary
        var strings = catalog["strings"] as? [String: Any] ?? [:]
        strings[key] = stringEntry
        catalog["strings"] = strings

        try saveStringCatalog(catalog, to: url)

        return """
        Added key '\(key)' to \(catalogPath)
        - Default value: \(defaultValue)
        - Comment: \(comment ?? "none")
        """
    }

    /// Update a translation for a specific language
    public func updateTranslation(
        catalogPath: String,
        key: String,
        language: String,
        value: String,
        state: String = "translated"
    ) async throws -> String {
        let url = URL(fileURLWithPath: catalogPath)
        var catalog = try loadStringCatalog(from: url)

        guard var strings = catalog["strings"] as? [String: Any] else {
            throw SwiftStudioError.keyNotFound("No strings found in catalog")
        }

        guard var stringEntry = strings[key] as? [String: Any] else {
            throw SwiftStudioError.keyNotFound(key)
        }

        var localizations = stringEntry["localizations"] as? [String: Any] ?? [:]

        localizations[language] = [
            "stringUnit": [
                "state": state,
                "value": value
            ]
        ]

        stringEntry["localizations"] = localizations
        strings[key] = stringEntry
        catalog["strings"] = strings

        try saveStringCatalog(catalog, to: url)

        return """
        Updated translation for '\(key)'
        - Language: \(language)
        - Value: \(value)
        - State: \(state)
        """
    }

    /// List untranslated strings for a specific language
    public func listUntranslated(
        catalogPath: String,
        language: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: catalogPath)
        let catalog = try loadStringCatalog(from: url)

        guard let strings = catalog["strings"] as? [String: Any] else {
            return "No strings found in catalog"
        }

        var untranslated: [(key: String, defaultValue: String)] = []
        var needsReview: [(key: String, state: String)] = []

        for (key, value) in strings {
            guard let stringEntry = value as? [String: Any],
                  let localizations = stringEntry["localizations"] as? [String: Any] else {
                untranslated.append((key: key, defaultValue: ""))
                continue
            }

            if let langEntry = localizations[language] as? [String: Any],
               let stringUnit = langEntry["stringUnit"] as? [String: Any],
               let state = stringUnit["state"] as? String {
                if state == "needs_review" || state == "new" {
                    needsReview.append((key: key, state: state))
                }
            } else {
                // Get English default if available
                var defaultValue = ""
                if let enEntry = localizations["en"] as? [String: Any],
                   let stringUnit = enEntry["stringUnit"] as? [String: Any],
                   let value = stringUnit["value"] as? String {
                    defaultValue = value
                }
                untranslated.append((key: key, defaultValue: defaultValue))
            }
        }

        var result = "Localization Status for '\(language)' in \(catalogPath):\n\n"

        if untranslated.isEmpty && needsReview.isEmpty {
            result += "✅ All strings are translated!"
        } else {
            if !untranslated.isEmpty {
                result += "❌ Missing translations (\(untranslated.count)):\n"
                for item in untranslated.sorted(by: { $0.key < $1.key }) {
                    result += "  • \(item.key)"
                    if !item.defaultValue.isEmpty {
                        result += " → \"\(item.defaultValue)\""
                    }
                    result += "\n"
                }
            }

            if !needsReview.isEmpty {
                result += "\n⚠️ Needs review (\(needsReview.count)):\n"
                for item in needsReview.sorted(by: { $0.key < $1.key }) {
                    result += "  • \(item.key) [\(item.state)]\n"
                }
            }
        }

        return result
    }

    /// Extract localizable strings from Swift source files
    public func extractFromCode(
        sourcePath: String,
        outputPath: String? = nil
    ) async throws -> String {
        let sourceURL = URL(fileURLWithPath: sourcePath)
        var allStrings: Set<ExtractedString> = []

        // Get all Swift files
        let swiftFiles = try findSwiftFiles(in: sourceURL)

        for file in swiftFiles {
            let content = try String(contentsOf: file, encoding: .utf8)
            let extracted = extractLocalizedStrings(from: content, file: file.lastPathComponent)
            allStrings.formUnion(extracted)
        }

        var result = "Extracted \(allStrings.count) localizable strings from \(swiftFiles.count) files:\n\n"

        let sortedStrings = allStrings.sorted { $0.key < $1.key }
        for str in sortedStrings {
            result += "• \"\(str.key)\""
            if let comment = str.comment {
                result += " // \(comment)"
            }
            result += " [\(str.source)]\n"
        }

        // Optionally create a string catalog
        if let outputPath = outputPath {
            let outputURL = URL(fileURLWithPath: outputPath)
            var catalog = createEmptyStringCatalog()

            var strings: [String: Any] = [:]
            for str in sortedStrings {
                var entry: [String: Any] = [
                    "localizations": [
                        "en": [
                            "stringUnit": [
                                "state": "translated",
                                "value": str.key
                            ]
                        ]
                    ]
                ]
                if let comment = str.comment {
                    entry["comment"] = comment
                }
                strings[str.key] = entry
            }
            catalog["strings"] = strings

            try saveStringCatalog(catalog, to: outputURL)
            result += "\n\nSaved to: \(outputPath)"
        }

        return result
    }

    // MARK: - XLIFF Import/Export

    /// Export string catalog to XLIFF format
    public func exportXLIFF(
        catalogPath: String,
        outputPath: String,
        sourceLanguage: String = "en",
        targetLanguage: String
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let catalog = try loadStringCatalog(from: catalogURL)

        guard let strings = catalog["strings"] as? [String: Any] else {
            throw SwiftStudioError.invalidArgument("No strings found in catalog")
        }

        var xliff = """
        <?xml version="1.0" encoding="UTF-8"?>
        <xliff xmlns="urn:oasis:names:tc:xliff:document:1.2" version="1.2">
          <file original="\(catalogURL.lastPathComponent)" source-language="\(sourceLanguage)" target-language="\(targetLanguage)" datatype="plaintext">
            <header>
              <tool tool-id="SwiftStudio" tool-name="SwiftStudio" tool-version="0.1.0"/>
            </header>
            <body>

        """

        for (key, value) in strings.sorted(by: { $0.key < $1.key }) {
            guard let stringEntry = value as? [String: Any],
                  let localizations = stringEntry["localizations"] as? [String: Any] else {
                continue
            }

            // Get source value
            var sourceValue = key
            if let sourceEntry = localizations[sourceLanguage] as? [String: Any],
               let stringUnit = sourceEntry["stringUnit"] as? [String: Any],
               let value = stringUnit["value"] as? String {
                sourceValue = value
            }

            // Get target value and state
            var targetValue = ""
            var state = "new"
            if let targetEntry = localizations[targetLanguage] as? [String: Any],
               let stringUnit = targetEntry["stringUnit"] as? [String: Any] {
                targetValue = stringUnit["value"] as? String ?? ""
                state = stringUnit["state"] as? String ?? "new"
            }

            let xliffState = state == "translated" ? "translated" : "needs-translation"
            let note = (stringEntry["comment"] as? String) ?? ""

            xliff += """
                  <trans-unit id="\(escapeXML(key))" xml:space="preserve">
                    <source>\(escapeXML(sourceValue))</source>
                    <target state="\(xliffState)">\(escapeXML(targetValue))</target>
            """
            if !note.isEmpty {
                xliff += "\n            <note>\(escapeXML(note))</note>"
            }
            xliff += """

                  </trans-unit>

            """
        }

        xliff += """
            </body>
          </file>
        </xliff>
        """

        let outputURL = URL(fileURLWithPath: outputPath)
        try xliff.write(to: outputURL, atomically: true, encoding: .utf8)

        let count = strings.count
        return """
        Exported \(count) strings to XLIFF
        - Source language: \(sourceLanguage)
        - Target language: \(targetLanguage)
        - Output: \(outputPath)
        """
    }

    /// Import translations from XLIFF back into string catalog
    public func importXLIFF(
        xliffPath: String,
        catalogPath: String
    ) async throws -> String {
        let xliffURL = URL(fileURLWithPath: xliffPath)
        let xliffData = try Data(contentsOf: xliffURL)

        // Parse XLIFF
        let parser = XLIFFParser(data: xliffData)
        let translations = try parser.parse()

        let catalogURL = URL(fileURLWithPath: catalogPath)
        var catalog = try loadStringCatalog(from: catalogURL)

        var strings = catalog["strings"] as? [String: Any] ?? [:]
        var updatedCount = 0
        var addedCount = 0

        for translation in translations {
            var stringEntry = strings[translation.id] as? [String: Any] ?? [:]
            var localizations = stringEntry["localizations"] as? [String: Any] ?? [:]

            let wasNew = localizations[translation.targetLanguage] == nil

            localizations[translation.targetLanguage] = [
                "stringUnit": [
                    "state": translation.state == "translated" ? "translated" : "needs_review",
                    "value": translation.targetValue
                ]
            ]

            stringEntry["localizations"] = localizations
            strings[translation.id] = stringEntry

            if wasNew {
                addedCount += 1
            } else {
                updatedCount += 1
            }
        }

        catalog["strings"] = strings
        try saveStringCatalog(catalog, to: catalogURL)

        return """
        Imported XLIFF translations
        - Added: \(addedCount) new translations
        - Updated: \(updatedCount) existing translations
        - Target: \(catalogPath)
        """
    }

    // MARK: - Private Helpers

    private func loadStringCatalog(from url: URL) throws -> [String: Any] {
        guard FileManager.default.fileExists(atPath: url.path) else {
            // Return empty catalog structure
            return createEmptyStringCatalog()
        }

        let data = try Data(contentsOf: url)
        guard let catalog = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SwiftStudioError.invalidArgument("Invalid string catalog format")
        }
        return catalog
    }

    private func saveStringCatalog(_ catalog: [String: Any], to url: URL) throws {
        let data = try JSONSerialization.data(withJSONObject: catalog, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url)
    }

    private func createEmptyStringCatalog() -> [String: Any] {
        return [
            "sourceLanguage": "en",
            "strings": [:] as [String: Any],
            "version": "1.0"
        ]
    }

    private func findSwiftFiles(in url: URL) throws -> [URL] {
        var files: [URL] = []
        let fm = FileManager.default

        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return []
        }

        if isDirectory.boolValue {
            let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                if fileURL.pathExtension == "swift" {
                    files.append(fileURL)
                }
            }
        } else if url.pathExtension == "swift" {
            files.append(url)
        }

        return files
    }

    private func extractLocalizedStrings(from content: String, file: String) -> Set<ExtractedString> {
        var strings: Set<ExtractedString> = []

        // Pattern for String(localized: "key") or LocalizedStringKey("key")
        let patterns = [
            #"String\s*\(\s*localized:\s*"([^"]+)""#,
            #"LocalizedStringKey\s*\(\s*"([^"]+)""#,
            #"Text\s*\(\s*"([^"]+)"\s*\)"#,
            #"NSLocalizedString\s*\(\s*"([^"]+)""#,
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(content.startIndex..., in: content)
                let matches = regex.matches(in: content, range: range)

                for match in matches {
                    if let keyRange = Range(match.range(at: 1), in: content) {
                        let key = String(content[keyRange])
                        strings.insert(ExtractedString(key: key, source: file, comment: nil))
                    }
                }
            }
        }

        return strings
    }

    private func escapeXML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

// MARK: - Supporting Types

private struct ExtractedString: Hashable {
    let key: String
    let source: String
    let comment: String?

    func hash(into hasher: inout Hasher) {
        hasher.combine(key)
    }

    static func == (lhs: ExtractedString, rhs: ExtractedString) -> Bool {
        lhs.key == rhs.key
    }
}

// MARK: - XLIFF Parser

private struct XLIFFTranslation {
    let id: String
    let sourceValue: String
    let targetValue: String
    let targetLanguage: String
    let state: String
}

private class XLIFFParser: NSObject, XMLParserDelegate {
    private let data: Data
    private var translations: [XLIFFTranslation] = []
    private var currentTransUnit: (id: String, source: String, target: String, state: String)?
    private var currentElement: String = ""
    private var currentText: String = ""
    private var targetLanguage: String = ""

    init(data: Data) {
        self.data = data
    }

    func parse() throws -> [XLIFFTranslation] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        if !parser.parse() {
            throw SwiftStudioError.invalidArgument("Failed to parse XLIFF")
        }
        return translations
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        currentText = ""

        switch elementName {
        case "file":
            targetLanguage = attributeDict["target-language"] ?? "en"
        case "trans-unit":
            let id = attributeDict["id"] ?? ""
            currentTransUnit = (id: id, source: "", target: "", state: "new")
        case "target":
            if currentTransUnit != nil {
                currentTransUnit?.state = attributeDict["state"] ?? "new"
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        switch elementName {
        case "source":
            currentTransUnit?.source = trimmed
        case "target":
            currentTransUnit?.target = trimmed
        case "trans-unit":
            if let unit = currentTransUnit {
                translations.append(XLIFFTranslation(
                    id: unit.id,
                    sourceValue: unit.source,
                    targetValue: unit.target,
                    targetLanguage: targetLanguage,
                    state: unit.state
                ))
            }
            currentTransUnit = nil
        default:
            break
        }

        currentText = ""
    }
}
