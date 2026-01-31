import Foundation

/// Errors that can occur during SwiftStudio operations
public enum SwiftStudioError: LocalizedError {

    // MARK: - Project Errors

    case projectNotFound(String)
    case targetNotFound(String)
    case fileNotFound(String)
    case fileOperationFailed(String)
    case projectMalformed(String)

    // MARK: - Plist Errors

    case plistMalformed
    case keyNotFound(String)

    // MARK: - Asset Errors

    case assetCatalogNotFound(String)
    case assetNotFound(String)
    case invalidAssetFormat(String)

    // MARK: - Code Generation Errors

    case templateNotFound(String)
    case codeGenerationFailed(String)
    case invalidSyntax(String)

    // MARK: - General Errors

    case invalidArgument(String)
    case operationCancelled
    case unknown(Error)

    // MARK: - LocalizedError

    public var errorDescription: String? {
        switch self {
        case .projectNotFound(let path):
            return "Project not found at path: \(path)"
        case .targetNotFound(let name):
            return "Target not found: \(name)"
        case .fileNotFound(let path):
            return "File not found: \(path)"
        case .fileOperationFailed(let message):
            return "File operation failed: \(message)"
        case .projectMalformed(let message):
            return "Project file is malformed: \(message)"
        case .plistMalformed:
            return "Plist file is malformed or not a dictionary"
        case .keyNotFound(let key):
            return "Key not found in plist: \(key)"
        case .assetCatalogNotFound(let path):
            return "Asset catalog not found at: \(path)"
        case .assetNotFound(let name):
            return "Asset not found: \(name)"
        case .invalidAssetFormat(let message):
            return "Invalid asset format: \(message)"
        case .templateNotFound(let name):
            return "Template not found: \(name)"
        case .codeGenerationFailed(let message):
            return "Code generation failed: \(message)"
        case .invalidSyntax(let message):
            return "Invalid syntax: \(message)"
        case .invalidArgument(let message):
            return "Invalid argument: \(message)"
        case .operationCancelled:
            return "Operation was cancelled"
        case .unknown(let error):
            return "Unknown error: \(error.localizedDescription)"
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .projectNotFound:
            return "Verify the project path exists and ends with .xcodeproj"
        case .targetNotFound:
            return "Use project_list_targets to see available targets"
        case .fileNotFound:
            return "Check the file path is correct and the file exists"
        case .plistMalformed:
            return "Ensure the plist file is valid XML or binary plist format"
        case .keyNotFound:
            return "Use dot notation for nested keys (e.g., 'UIApplicationSceneManifest.UISceneConfigurations')"
        case .assetCatalogNotFound:
            return "The path should end with .xcassets"
        case .invalidAssetFormat:
            return "Colors should be in #RRGGBB or #RRGGBBAA format"
        default:
            return nil
        }
    }
}
