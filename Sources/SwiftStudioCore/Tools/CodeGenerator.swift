import Foundation
import SwiftSyntax
import SwiftSyntaxBuilder

/// Generates idiomatic Swift code using SwiftSyntax
public actor CodeGenerator {

    public init() {}

    // MARK: - SwiftUI View Generation

    /// Generate a SwiftUI view
    public func generateSwiftUIView(
        name: String,
        outputPath: String,
        includeViewModel: Bool,
        includePreview: Bool,
        viewType: String
    ) async throws -> String {
        var code = """
        import SwiftUI

        """

        if includeViewModel {
            code += """
            struct \(name): View {
                @State private var viewModel = \(name)ViewModel()

                var body: some View {
                    VStack {
                        Text("Hello, \\(viewModel.title)")
                    }
                    .padding()
                }
            }

            """
        } else {
            code += """
            struct \(name): View {
                var body: some View {
                    VStack {
                        Text("Hello, World!")
                    }
                    .padding()
                }
            }

            """
        }

        if includePreview {
            code += """

            #Preview {
                \(name)()
            }
            """
        }

        // Write to file
        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        var result = "Generated SwiftUI view at: \(outputPath)"
        if includeViewModel {
            result += "\nNote: Remember to create \(name)ViewModel"
        }

        return result
    }

    // MARK: - ViewModel Generation

    /// Generate a ViewModel
    public func generateViewModel(
        name: String,
        outputPath: String,
        useObservationFramework: Bool,
        properties: String?
    ) async throws -> String {
        var code: String

        if useObservationFramework {
            code = """
            import Foundation
            import Observation

            @Observable
            final class \(name) {
                var title: String = ""
                var isLoading: Bool = false
                var error: Error?

            """
        } else {
            code = """
            import Foundation
            import Combine

            final class \(name): ObservableObject {
                @Published var title: String = ""
                @Published var isLoading: Bool = false
                @Published var error: Error?

                private var cancellables = Set<AnyCancellable>()

            """
        }

        // Parse and add custom properties if provided
        if let props = properties {
            let propLines = props.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            for prop in propLines {
                let parts = prop.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count == 2 {
                    let propName = parts[0]
                    let propType = parts[1]
                    if useObservationFramework {
                        code += "    var \(propName): \(propType)\n"
                    } else {
                        code += "    @Published var \(propName): \(propType)\n"
                    }
                }
            }
        }

        code += """

            init() {
                // Initialize
            }

            // MARK: - Actions

            func load() async {
                isLoading = true
                defer { isLoading = false }

                // TODO: Implement loading logic
            }
        }
        """

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated ViewModel at: \(outputPath)"
    }

    // MARK: - SwiftData Model Generation

    /// Generate a SwiftData model
    public func generateSwiftDataModel(
        name: String,
        outputPath: String,
        properties: String,
        relationships: String?
    ) async throws -> String {
        var code = """
        import Foundation
        import SwiftData

        @Model
        final class \(name) {

        """

        // Parse properties (format: "name:Type, age:Int, email:String?")
        let propLines = properties.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for prop in propLines {
            let parts = prop.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 {
                let propName = parts[0]
                let propType = parts[1]
                code += "    var \(propName): \(propType)\n"
            }
        }

        // Parse relationships if provided
        if let rels = relationships {
            code += "\n    // MARK: - Relationships\n\n"
            let relLines = rels.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            for rel in relLines {
                // Format: "posts:[Post], author:User?"
                let parts = rel.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count == 2 {
                    let relName = parts[0]
                    let relType = parts[1]

                    if relType.hasPrefix("[") {
                        // To-many relationship
                        code += "    @Relationship(deleteRule: .cascade)\n"
                        code += "    var \(relName): \(relType) = []\n"
                    } else {
                        // To-one relationship
                        code += "    var \(relName): \(relType)\n"
                    }
                }
            }
        }

        // Generate initializer
        code += "\n    init("
        var initParams: [String] = []
        for prop in propLines {
            let parts = prop.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 {
                initParams.append("\(parts[0]): \(parts[1])")
            }
        }
        code += initParams.joined(separator: ", ")
        code += ") {\n"

        for prop in propLines {
            let parts = prop.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 {
                code += "        self.\(parts[0]) = \(parts[0])\n"
            }
        }
        code += "    }\n"
        code += "}\n"

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated SwiftData model at: \(outputPath)"
    }

    // MARK: - API Client Generation

    /// Generate an API client
    public func generateAPIClient(
        name: String,
        outputPath: String,
        baseURL: String,
        endpoints: String
    ) async throws -> String {
        var code = """
        import Foundation

        /// API client for \(name)
        actor \(name) {
            private let baseURL: URL
            private let session: URLSession

            init(
                baseURL: URL = URL(string: "\(baseURL)")!,
                session: URLSession = .shared
            ) {
                self.baseURL = baseURL
                self.session = session
            }

            // MARK: - Network Layer

            private func request<T: Decodable>(
                endpoint: String,
                method: String = "GET",
                body: Encodable? = nil
            ) async throws -> T {
                var url = baseURL.appendingPathComponent(endpoint)
                var request = URLRequest(url: url)
                request.httpMethod = method
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                if let body = body {
                    request.httpBody = try JSONEncoder().encode(body)
                }

                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw APIError.invalidResponse
                }

                guard (200...299).contains(httpResponse.statusCode) else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }

                return try JSONDecoder().decode(T.self, from: data)
            }

            // MARK: - Endpoints

        """

        // Parse endpoints (format: "getUsers:GET:/users, createUser:POST:/users")
        let endpointLines = endpoints.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for endpoint in endpointLines {
            let parts = endpoint.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 3 {
                let funcName = parts[0]
                let method = parts[1]
                let path = parts[2]

                code += """

                    func \(funcName)() async throws -> [String: Any] {
                        try await request(endpoint: "\(path)", method: "\(method)")
                    }

                """
            }
        }

        code += """
        }

        // MARK: - Errors

        enum APIError: LocalizedError {
            case invalidResponse
            case httpError(statusCode: Int)
            case decodingError(Error)

            var errorDescription: String? {
                switch self {
                case .invalidResponse:
                    return "Invalid response from server"
                case .httpError(let statusCode):
                    return "HTTP error: \\(statusCode)"
                case .decodingError(let error):
                    return "Decoding error: \\(error.localizedDescription)"
                }
            }
        }
        """

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated API client at: \(outputPath)"
    }

    // MARK: - Protocol Generation

    /// Generate a protocol with default implementation
    public func generateProtocol(
        name: String,
        outputPath: String,
        methods: String,
        includeDefaultImplementation: Bool
    ) async throws -> String {
        var code = """
        import Foundation

        protocol \(name) {

        """

        // Parse methods (format: "load():async throws, save(data:Data):void")
        let methodLines = methods.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for method in methodLines {
            let parts = method.split(separator: ":").map { String($0).trimmingCharacters(in: .whitespaces) }
            if parts.count >= 1 {
                let methodSig = parts[0]
                let returnType = parts.count > 1 ? parts[1] : "Void"
                let asyncThrows = parts.contains("async") || parts.contains("throws")

                if asyncThrows {
                    code += "    func \(methodSig) async throws -> \(returnType)\n"
                } else {
                    code += "    func \(methodSig) -> \(returnType)\n"
                }
            }
        }

        code += "}\n"

        if includeDefaultImplementation {
            code += """

            // MARK: - Default Implementation

            extension \(name) {

            """

            for method in methodLines {
                let parts = method.split(separator: ":").map { String($0).trimmingCharacters(in: .whitespaces) }
                if parts.count >= 1 {
                    let methodSig = parts[0]
                    let returnType = parts.count > 1 ? parts[1] : "Void"

                    code += """

                        func \(methodSig) -> \(returnType) {
                            // Default implementation
                            fatalError("Not implemented")
                        }

                    """
                }
            }

            code += "}\n"
        }

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated protocol at: \(outputPath)"
    }

    // MARK: - Test File Generation

    /// Generate a test file
    public func generateTestFile(
        name: String,
        outputPath: String,
        targetType: String,
        useSwiftTesting: Bool
    ) async throws -> String {
        var code: String

        if useSwiftTesting {
            code = """
            import Testing
            @testable import \(targetType)

            @Suite("\(name) Tests")
            struct \(name)Tests {

                @Test("Example test")
                func exampleTest() async throws {
                    // Arrange
                    let sut = /* System under test */

                    // Act
                    let result = /* Perform action */

                    // Assert
                    #expect(result != nil)
                }

                @Test("Another test", arguments: [1, 2, 3])
                func parameterizedTest(value: Int) {
                    #expect(value > 0)
                }
            }
            """
        } else {
            code = """
            import XCTest
            @testable import \(targetType)

            final class \(name)Tests: XCTestCase {

                override func setUpWithError() throws {
                    // Setup code
                }

                override func tearDownWithError() throws {
                    // Teardown code
                }

                func testExample() throws {
                    // Arrange
                    let sut = /* System under test */

                    // Act
                    let result = /* Perform action */

                    // Assert
                    XCTAssertNotNil(result)
                }

                func testPerformance() throws {
                    measure {
                        // Performance test code
                    }
                }
            }
            """
        }

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated test file at: \(outputPath)"
    }

    // MARK: - Widget Generation

    /// Generate a WidgetKit widget
    public func generateWidget(
        name: String,
        outputPath: String,
        widgetFamily: String,
        includeConfiguration: Bool
    ) async throws -> String {
        let families = widgetFamily.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }

        var code = """
        import WidgetKit
        import SwiftUI

        // MARK: - Timeline Entry

        struct \(name)Entry: TimelineEntry {
            let date: Date
            let title: String
            let value: String
        }

        // MARK: - Timeline Provider

        struct \(name)Provider: TimelineProvider {
            func placeholder(in context: Context) -> \(name)Entry {
                \(name)Entry(date: .now, title: "Placeholder", value: "--")
            }

            func getSnapshot(in context: Context, completion: @escaping (\(name)Entry) -> Void) {
                let entry = \(name)Entry(date: .now, title: "Snapshot", value: "123")
                completion(entry)
            }

            func getTimeline(in context: Context, completion: @escaping (Timeline<\(name)Entry>) -> Void) {
                var entries: [\(name)Entry] = []

                let currentDate = Date()
                for hourOffset in 0..<5 {
                    let entryDate = Calendar.current.date(byAdding: .hour, value: hourOffset, to: currentDate)!
                    let entry = \(name)Entry(date: entryDate, title: "Title", value: "\\(hourOffset)")
                    entries.append(entry)
                }

                let timeline = Timeline(entries: entries, policy: .atEnd)
                completion(timeline)
            }
        }

        // MARK: - Widget View

        struct \(name)View: View {
            var entry: \(name)Provider.Entry

            @Environment(\\.widgetFamily) var family

            var body: some View {
                switch family {
        """

        for family in families {
            let caseName = family.replacingOccurrences(of: "system", with: "").lowercased()
            code += """

                case .\(family):
                    \(caseName.capitalized)View(entry: entry)
        """
        }

        code += """

                default:
                    Text(entry.title)
                }
            }
        }

        // MARK: - Size-Specific Views

        """

        for family in families {
            let viewName = family.replacingOccurrences(of: "system", with: "").capitalized
            code += """

        struct \(viewName)View: View {
            let entry: \(name)Entry

            var body: some View {
                VStack(alignment: .leading) {
                    Text(entry.title)
                        .font(.headline)
                    Text(entry.value)
                        .font(.largeTitle)
                        .bold()
                }
                .padding()
            }
        }

        """
        }

        code += """

        // MARK: - Widget Definition

        struct \(name): Widget {
            let kind: String = "\(name)"

            var body: some WidgetConfiguration {
                StaticConfiguration(kind: kind, provider: \(name)Provider()) { entry in
                    \(name)View(entry: entry)
                        .containerBackground(.fill.tertiary, for: .widget)
                }
                .configurationDisplayName("\(name)")
                .description("A helpful widget.")
                .supportedFamilies([\(families.map { ".\($0)" }.joined(separator: ", "))])
            }
        }

        // MARK: - Preview

        #Preview(as: .systemSmall) {
            \(name)()
        } timeline: {
            \(name)Entry(date: .now, title: "Preview", value: "42")
        }
        """

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated widget at: \(outputPath)"
    }

    // MARK: - AppIntent Generation

    /// Generate an AppIntent
    public func generateAppIntent(
        name: String,
        outputPath: String,
        intentDescription: String,
        parameters: String?
    ) async throws -> String {
        var code = """
        import AppIntents

        struct \(name): AppIntent {
            static var title: LocalizedStringResource = "\(name)"
            static var description = IntentDescription("\(intentDescription)")

            // For Siri invocation
            static var openAppWhenRun: Bool = false

        """

        // Parse parameters if provided
        if let params = parameters {
            code += "\n    // MARK: - Parameters\n\n"
            let paramLines = params.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            for param in paramLines {
                let parts = param.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count == 2 {
                    let paramName = parts[0]
                    let paramType = parts[1]
                    code += """
                        @Parameter(title: "\(paramName.capitalized)")
                        var \(paramName): \(paramType)

                    """
                }
            }
        }

        code += """

            // MARK: - Perform

            @MainActor
            func perform() async throws -> some IntentResult {
                // TODO: Implement intent logic

                return .result()
            }
        }

        // MARK: - Shortcuts Provider

        struct \(name)ShortcutsProvider: AppShortcutsProvider {
            static var appShortcuts: [AppShortcut] {
                AppShortcut(
                    intent: \(name)(),
                    phrases: [
                        "\\(.applicationName) \(intentDescription.lowercased())"
                    ],
                    shortTitle: "\(name)",
                    systemImageName: "star"
                )
            }
        }
        """

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return "Generated AppIntent at: \(outputPath)"
    }
}
