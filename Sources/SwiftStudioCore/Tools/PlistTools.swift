import Foundation

/// Manages plist file operations
public actor PlistTools {

    public init() {}

    // MARK: - Read Operations

    /// Get a value from a plist
    public func getValue(plistPath: String, key: String) async throws -> String {
        let url = URL(fileURLWithPath: plistPath)
        let data = try Data(contentsOf: url)

        guard let plist = try PropertyListSerialization.propertyList(
            from: data,
            options: [],
            format: nil
        ) as? [String: Any] else {
            throw SwiftStudioError.plistMalformed
        }

        // Support nested keys with dot notation
        let keys = key.split(separator: ".").map(String.init)
        var current: Any = plist

        for k in keys {
            if let dict = current as? [String: Any], let value = dict[k] {
                current = value
            } else {
                throw SwiftStudioError.keyNotFound(key)
            }
        }

        return formatValue(current)
    }

    /// Get version information
    public func getVersion(plistPath: String) async throws -> String {
        let url = URL(fileURLWithPath: plistPath)
        let data = try Data(contentsOf: url)

        guard let plist = try PropertyListSerialization.propertyList(
            from: data,
            options: [],
            format: nil
        ) as? [String: Any] else {
            throw SwiftStudioError.plistMalformed
        }

        let version = plist["CFBundleShortVersionString"] as? String ?? "not set"
        let build = plist["CFBundleVersion"] as? String ?? "not set"

        return """
        Version: \(version)
        Build: \(build)
        """
    }

    // MARK: - Write Operations

    /// Set a value in a plist
    public func setValue(
        plistPath: String,
        key: String,
        value: String,
        valueType: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: plistPath)
        let data = try Data(contentsOf: url)

        var format: PropertyListSerialization.PropertyListFormat = .xml
        guard var plist = try PropertyListSerialization.propertyList(
            from: data,
            options: .mutableContainersAndLeaves,
            format: &format
        ) as? [String: Any] else {
            throw SwiftStudioError.plistMalformed
        }

        // Convert value to appropriate type
        let typedValue: Any
        switch valueType.lowercased() {
        case "int", "integer":
            typedValue = Int(value) ?? 0
        case "bool", "boolean":
            typedValue = value.lowercased() == "true"
        case "float", "double":
            typedValue = Double(value) ?? 0.0
        case "array":
            typedValue = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        case "dict", "dictionary":
            // Parse simple key=value,key=value format
            var dict: [String: String] = [:]
            for pair in value.split(separator: ",") {
                let parts = pair.split(separator: "=")
                if parts.count == 2 {
                    dict[String(parts[0]).trimmingCharacters(in: .whitespaces)] =
                        String(parts[1]).trimmingCharacters(in: .whitespaces)
                }
            }
            typedValue = dict
        default:
            typedValue = value
        }

        // Handle nested keys
        let keys = key.split(separator: ".").map(String.init)
        if keys.count == 1 {
            plist[key] = typedValue
        } else {
            setNestedValue(&plist, keys: keys, value: typedValue)
        }

        // Write back
        let newData = try PropertyListSerialization.data(
            fromPropertyList: plist,
            format: format,
            options: 0
        )
        try newData.write(to: url)

        return "Set '\(key)' = '\(value)' in \(plistPath)"
    }

    /// Add a URL scheme
    public func addURLScheme(
        plistPath: String,
        scheme: String,
        identifier: String?
    ) async throws -> String {
        let url = URL(fileURLWithPath: plistPath)
        let data = try Data(contentsOf: url)

        var format: PropertyListSerialization.PropertyListFormat = .xml
        guard var plist = try PropertyListSerialization.propertyList(
            from: data,
            options: .mutableContainersAndLeaves,
            format: &format
        ) as? [String: Any] else {
            throw SwiftStudioError.plistMalformed
        }

        var urlTypes = plist["CFBundleURLTypes"] as? [[String: Any]] ?? []

        let newScheme: [String: Any] = [
            "CFBundleURLName": identifier ?? scheme,
            "CFBundleURLSchemes": [scheme]
        ]
        urlTypes.append(newScheme)

        plist["CFBundleURLTypes"] = urlTypes

        let newData = try PropertyListSerialization.data(
            fromPropertyList: plist,
            format: format,
            options: 0
        )
        try newData.write(to: url)

        return "Added URL scheme '\(scheme)' to \(plistPath)"
    }

    /// Add a privacy usage description
    public func addUsageDescription(
        plistPath: String,
        usageType: String,
        description: String
    ) async throws -> String {
        let key = usageTypeToKey(usageType)

        return try await setValue(
            plistPath: plistPath,
            key: key,
            value: description,
            valueType: "string"
        )
    }

    /// Bump version or build number
    public func bumpVersion(
        plistPath: String,
        bumpType: String
    ) async throws -> String {
        let url = URL(fileURLWithPath: plistPath)
        let data = try Data(contentsOf: url)

        var format: PropertyListSerialization.PropertyListFormat = .xml
        guard var plist = try PropertyListSerialization.propertyList(
            from: data,
            options: .mutableContainersAndLeaves,
            format: &format
        ) as? [String: Any] else {
            throw SwiftStudioError.plistMalformed
        }

        let oldVersion = plist["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let oldBuild = plist["CFBundleVersion"] as? String ?? "1"

        var newVersion = oldVersion
        var newBuild = oldBuild

        switch bumpType.lowercased() {
        case "major":
            newVersion = bumpSemVer(oldVersion, component: .major)
        case "minor":
            newVersion = bumpSemVer(oldVersion, component: .minor)
        case "patch":
            newVersion = bumpSemVer(oldVersion, component: .patch)
        case "build":
            if let buildNum = Int(oldBuild) {
                newBuild = String(buildNum + 1)
            }
        default:
            throw SwiftStudioError.invalidArgument("bumpType must be major, minor, patch, or build")
        }

        plist["CFBundleShortVersionString"] = newVersion
        plist["CFBundleVersion"] = newBuild

        let newData = try PropertyListSerialization.data(
            fromPropertyList: plist,
            format: format,
            options: 0
        )
        try newData.write(to: url)

        return """
        Version bumped (\(bumpType)):
        - Version: \(oldVersion) → \(newVersion)
        - Build: \(oldBuild) → \(newBuild)
        """
    }

    // MARK: - Private Helpers

    private func formatValue(_ value: Any) -> String {
        switch value {
        case let string as String:
            return string
        case let number as NSNumber:
            return number.stringValue
        case let array as [Any]:
            return "[\(array.map { formatValue($0) }.joined(separator: ", "))]"
        case let dict as [String: Any]:
            let pairs = dict.map { "\($0.key): \(formatValue($0.value))" }
            return "{\(pairs.joined(separator: ", "))}"
        case let bool as Bool:
            return bool ? "true" : "false"
        default:
            return String(describing: value)
        }
    }

    private func setNestedValue(_ dict: inout [String: Any], keys: [String], value: Any) {
        guard !keys.isEmpty else { return }

        if keys.count == 1 {
            dict[keys[0]] = value
        } else {
            let firstKey = keys[0]
            var nested = dict[firstKey] as? [String: Any] ?? [:]
            setNestedValue(&nested, keys: Array(keys.dropFirst()), value: value)
            dict[firstKey] = nested
        }
    }

    private func usageTypeToKey(_ usageType: String) -> String {
        switch usageType.lowercased() {
        case "camera":
            return "NSCameraUsageDescription"
        case "microphone":
            return "NSMicrophoneUsageDescription"
        case "photos", "photolibrary":
            return "NSPhotoLibraryUsageDescription"
        case "location":
            return "NSLocationWhenInUseUsageDescription"
        case "locationalways":
            return "NSLocationAlwaysUsageDescription"
        case "contacts":
            return "NSContactsUsageDescription"
        case "calendar":
            return "NSCalendarsUsageDescription"
        case "reminders":
            return "NSRemindersUsageDescription"
        case "bluetooth":
            return "NSBluetoothAlwaysUsageDescription"
        case "faceid":
            return "NSFaceIDUsageDescription"
        case "healthkit":
            return "NSHealthShareUsageDescription"
        case "siri":
            return "NSSiriUsageDescription"
        case "speech":
            return "NSSpeechRecognitionUsageDescription"
        case "motion":
            return "NSMotionUsageDescription"
        case "tracking":
            return "NSUserTrackingUsageDescription"
        default:
            return usageType
        }
    }

    private enum SemVerComponent {
        case major, minor, patch
    }

    private func bumpSemVer(_ version: String, component: SemVerComponent) -> String {
        let parts = version.split(separator: ".").compactMap { Int($0) }
        guard parts.count >= 3 else {
            return version
        }

        var major = parts[0]
        var minor = parts[1]
        var patch = parts[2]

        switch component {
        case .major:
            major += 1
            minor = 0
            patch = 0
        case .minor:
            minor += 1
            patch = 0
        case .patch:
            patch += 1
        }

        return "\(major).\(minor).\(patch)"
    }
}
