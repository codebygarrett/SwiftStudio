import Foundation
import SwiftStudioCore
import SwiftMCP

/// Log to stderr to avoid interfering with JSON-RPC on stdout
func logToStderr(_ message: String) {
    guard let data = (message + "\n").data(using: .utf8) else { return }
    try? FileHandle.standardError.write(contentsOf: data)
}

@main
struct SwiftStudioApp {
    static func main() async throws {
        let server = SwiftStudioServer()

        logToStderr("SwiftStudio \(server.serverVersion) starting with stdio transport...")

        do {
            let transport = StdioTransport(server: server)
            try await transport.run()
        } catch {
            logToStderr("Error: \(error)")
            throw error
        }
    }
}
