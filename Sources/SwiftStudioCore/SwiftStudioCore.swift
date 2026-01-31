/// SwiftStudio Core Library
///
/// Provides native Apple development tools for MCP servers including:
/// - Project manipulation (Xcode project files)
/// - Code generation (SwiftUI, SwiftData, etc.)
/// - Asset management (xcassets)
/// - Plist and metadata tools
///
/// This library is designed to complement XcodeBuildMCP by providing
/// the studio tooling that AI agents need to write quality native code.

// Re-export all public types
@_exported import struct Foundation.URL
@_exported import struct Foundation.Data

// Version information
public enum SwiftStudio {
    public static let version = "0.1.0"
    public static let name = "SwiftStudio"
}
