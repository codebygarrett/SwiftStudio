import Foundation
import SwiftStudioCore
import SwiftMCP

@main
struct SwiftStudioApp {
    static func main() async throws {
        let server = SwiftStudioServer()
        try await server.run()
    }
}
