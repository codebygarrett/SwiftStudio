import Foundation

/// Manages code templates and snippets
public actor TemplateTools {

    /// Default templates directory
    private let templatesDirectory: URL

    /// Built-in templates
    private let builtInTemplates: [CodeTemplate] = [
        CodeTemplate(
            id: "swiftui-list-detail",
            name: "SwiftUI List-Detail",
            description: "Master-detail navigation pattern with list and detail views",
            category: .swiftui,
            variables: ["ModelName", "ItemName"],
            template: """
            import SwiftUI

            // MARK: - List View

            struct {{ModelName}}ListView: View {
                @State private var items: [{{ItemName}}] = []
                @State private var selectedItem: {{ItemName}}?

                var body: some View {
                    NavigationSplitView {
                        List(items, selection: $selectedItem) { item in
                            NavigationLink(value: item) {
                                {{ItemName}}Row(item: item)
                            }
                        }
                        .navigationTitle("{{ModelName}}s")
                        .toolbar {
                            ToolbarItem(placement: .primaryAction) {
                                Button(action: addItem) {
                                    Label("Add", systemImage: "plus")
                                }
                            }
                        }
                    } detail: {
                        if let item = selectedItem {
                            {{ItemName}}DetailView(item: item)
                        } else {
                            ContentUnavailableView("Select an item", systemImage: "doc")
                        }
                    }
                }

                private func addItem() {
                    // TODO: Add new item
                }
            }

            // MARK: - Row View

            struct {{ItemName}}Row: View {
                let item: {{ItemName}}

                var body: some View {
                    VStack(alignment: .leading) {
                        Text(item.title)
                            .font(.headline)
                        Text(item.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // MARK: - Detail View

            struct {{ItemName}}DetailView: View {
                let item: {{ItemName}}

                var body: some View {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(item.title)
                                .font(.largeTitle)
                            Text(item.description)
                        }
                        .padding()
                    }
                    .navigationTitle(item.title)
                }
            }

            // MARK: - Preview

            #Preview {
                {{ModelName}}ListView()
            }
            """
        ),
        CodeTemplate(
            id: "mvvm-feature",
            name: "MVVM Feature Module",
            description: "Complete MVVM feature with View, ViewModel, and Model",
            category: .architecture,
            variables: ["FeatureName"],
            template: """
            import SwiftUI
            import Observation

            // MARK: - Model

            struct {{FeatureName}}Model: Identifiable, Codable {
                let id: UUID
                var title: String
                var createdAt: Date

                init(id: UUID = UUID(), title: String, createdAt: Date = .now) {
                    self.id = id
                    self.title = title
                    self.createdAt = createdAt
                }
            }

            // MARK: - ViewModel

            @Observable
            final class {{FeatureName}}ViewModel {
                var items: [{{FeatureName}}Model] = []
                var isLoading = false
                var error: Error?

                private let service: {{FeatureName}}Service

                init(service: {{FeatureName}}Service = .shared) {
                    self.service = service
                }

                func load() async {
                    isLoading = true
                    defer { isLoading = false }

                    do {
                        items = try await service.fetchItems()
                    } catch {
                        self.error = error
                    }
                }

                func add(_ item: {{FeatureName}}Model) async throws {
                    try await service.save(item)
                    items.append(item)
                }

                func delete(_ item: {{FeatureName}}Model) async throws {
                    try await service.delete(item)
                    items.removeAll { $0.id == item.id }
                }
            }

            // MARK: - Service

            actor {{FeatureName}}Service {
                static let shared = {{FeatureName}}Service()

                func fetchItems() async throws -> [{{FeatureName}}Model] {
                    // TODO: Implement
                    return []
                }

                func save(_ item: {{FeatureName}}Model) async throws {
                    // TODO: Implement
                }

                func delete(_ item: {{FeatureName}}Model) async throws {
                    // TODO: Implement
                }
            }

            // MARK: - View

            struct {{FeatureName}}View: View {
                @State private var viewModel = {{FeatureName}}ViewModel()

                var body: some View {
                    Group {
                        if viewModel.isLoading {
                            ProgressView()
                        } else if let error = viewModel.error {
                            ContentUnavailableView {
                                Label("Error", systemImage: "exclamationmark.triangle")
                            } description: {
                                Text(error.localizedDescription)
                            } actions: {
                                Button("Retry") {
                                    Task { await viewModel.load() }
                                }
                            }
                        } else {
                            List(viewModel.items) { item in
                                Text(item.title)
                            }
                        }
                    }
                    .navigationTitle("{{FeatureName}}")
                    .task {
                        await viewModel.load()
                    }
                }
            }

            #Preview {
                NavigationStack {
                    {{FeatureName}}View()
                }
            }
            """
        ),
        CodeTemplate(
            id: "async-repository",
            name: "Async Repository Pattern",
            description: "Repository with async/await, caching, and error handling",
            category: .architecture,
            variables: ["EntityName", "APIEndpoint"],
            template: """
            import Foundation

            // MARK: - Repository Protocol

            protocol {{EntityName}}RepositoryProtocol: Sendable {
                func fetch(id: String) async throws -> {{EntityName}}
                func fetchAll() async throws -> [{{EntityName}}]
                func save(_ entity: {{EntityName}}) async throws
                func delete(id: String) async throws
            }

            // MARK: - Repository Implementation

            actor {{EntityName}}Repository: {{EntityName}}RepositoryProtocol {
                private let apiClient: APIClient
                private var cache: [String: {{EntityName}}] = [:]

                init(apiClient: APIClient = .shared) {
                    self.apiClient = apiClient
                }

                func fetch(id: String) async throws -> {{EntityName}} {
                    if let cached = cache[id] {
                        return cached
                    }

                    let entity: {{EntityName}} = try await apiClient.get("{{APIEndpoint}}/\\(id)")
                    cache[id] = entity
                    return entity
                }

                func fetchAll() async throws -> [{{EntityName}}] {
                    let entities: [{{EntityName}}] = try await apiClient.get("{{APIEndpoint}}")
                    for entity in entities {
                        cache[entity.id] = entity
                    }
                    return entities
                }

                func save(_ entity: {{EntityName}}) async throws {
                    try await apiClient.post("{{APIEndpoint}}", body: entity)
                    cache[entity.id] = entity
                }

                func delete(id: String) async throws {
                    try await apiClient.delete("{{APIEndpoint}}/\\(id)")
                    cache.removeValue(forKey: id)
                }

                func clearCache() {
                    cache.removeAll()
                }
            }

            // MARK: - Mock Repository for Testing

            actor Mock{{EntityName}}Repository: {{EntityName}}RepositoryProtocol {
                var entities: [{{EntityName}}] = []
                var shouldFail = false
                var delay: Duration = .zero

                func fetch(id: String) async throws -> {{EntityName}} {
                    try await Task.sleep(for: delay)
                    if shouldFail { throw RepositoryError.notFound }
                    guard let entity = entities.first(where: { $0.id == id }) else {
                        throw RepositoryError.notFound
                    }
                    return entity
                }

                func fetchAll() async throws -> [{{EntityName}}] {
                    try await Task.sleep(for: delay)
                    if shouldFail { throw RepositoryError.networkError }
                    return entities
                }

                func save(_ entity: {{EntityName}}) async throws {
                    try await Task.sleep(for: delay)
                    if shouldFail { throw RepositoryError.saveFailed }
                    entities.append(entity)
                }

                func delete(id: String) async throws {
                    try await Task.sleep(for: delay)
                    if shouldFail { throw RepositoryError.deleteFailed }
                    entities.removeAll { $0.id == id }
                }
            }

            enum RepositoryError: LocalizedError {
                case notFound
                case networkError
                case saveFailed
                case deleteFailed

                var errorDescription: String? {
                    switch self {
                    case .notFound: return "Entity not found"
                    case .networkError: return "Network error occurred"
                    case .saveFailed: return "Failed to save entity"
                    case .deleteFailed: return "Failed to delete entity"
                    }
                }
            }
            """
        ),
        CodeTemplate(
            id: "coordinator-pattern",
            name: "Navigation Coordinator",
            description: "Type-safe navigation coordinator for SwiftUI",
            category: .architecture,
            variables: ["FlowName"],
            template: """
            import SwiftUI
            import Observation

            // MARK: - Route

            enum {{FlowName}}Route: Hashable {
                case list
                case detail(id: String)
                case create
                case settings
            }

            // MARK: - Coordinator

            @Observable
            final class {{FlowName}}Coordinator {
                var path = NavigationPath()

                func navigate(to route: {{FlowName}}Route) {
                    path.append(route)
                }

                func pop() {
                    guard !path.isEmpty else { return }
                    path.removeLast()
                }

                func popToRoot() {
                    path.removeLast(path.count)
                }
            }

            // MARK: - Coordinator View

            struct {{FlowName}}CoordinatorView: View {
                @State private var coordinator = {{FlowName}}Coordinator()

                var body: some View {
                    NavigationStack(path: $coordinator.path) {
                        {{FlowName}}RootView()
                            .navigationDestination(for: {{FlowName}}Route.self) { route in
                                destinationView(for: route)
                            }
                    }
                    .environment(coordinator)
                }

                @ViewBuilder
                private func destinationView(for route: {{FlowName}}Route) -> some View {
                    switch route {
                    case .list:
                        Text("List View")
                    case .detail(let id):
                        Text("Detail View: \\(id)")
                    case .create:
                        Text("Create View")
                    case .settings:
                        Text("Settings View")
                    }
                }
            }

            // MARK: - Root View

            struct {{FlowName}}RootView: View {
                @Environment({{FlowName}}Coordinator.self) private var coordinator

                var body: some View {
                    List {
                        Button("Go to Detail") {
                            coordinator.navigate(to: .detail(id: "123"))
                        }
                        Button("Go to Create") {
                            coordinator.navigate(to: .create)
                        }
                        Button("Go to Settings") {
                            coordinator.navigate(to: .settings)
                        }
                    }
                    .navigationTitle("{{FlowName}}")
                }
            }

            #Preview {
                {{FlowName}}CoordinatorView()
            }
            """
        ),
        CodeTemplate(
            id: "form-validation",
            name: "Form with Validation",
            description: "SwiftUI form with field validation",
            category: .swiftui,
            variables: ["FormName"],
            template: """
            import SwiftUI

            // MARK: - Form Data

            @Observable
            final class {{FormName}}FormData {
                var email = ""
                var password = ""
                var confirmPassword = ""

                var emailError: String? {
                    guard !email.isEmpty else { return nil }
                    let emailRegex = /^[\\w.-]+@[\\w.-]+\\.[a-zA-Z]{2,}$/
                    return email.wholeMatch(of: emailRegex) != nil ? nil : "Invalid email format"
                }

                var passwordError: String? {
                    guard !password.isEmpty else { return nil }
                    if password.count < 8 { return "Password must be at least 8 characters" }
                    return nil
                }

                var confirmPasswordError: String? {
                    guard !confirmPassword.isEmpty else { return nil }
                    return password == confirmPassword ? nil : "Passwords don't match"
                }

                var isValid: Bool {
                    !email.isEmpty && !password.isEmpty && !confirmPassword.isEmpty &&
                    emailError == nil && passwordError == nil && confirmPasswordError == nil
                }
            }

            // MARK: - Form View

            struct {{FormName}}FormView: View {
                @State private var formData = {{FormName}}FormData()
                @State private var isSubmitting = false

                var body: some View {
                    Form {
                        Section {
                            ValidatedField(
                                title: "Email",
                                text: $formData.email,
                                error: formData.emailError,
                                keyboardType: .emailAddress
                            )

                            ValidatedSecureField(
                                title: "Password",
                                text: $formData.password,
                                error: formData.passwordError
                            )

                            ValidatedSecureField(
                                title: "Confirm Password",
                                text: $formData.confirmPassword,
                                error: formData.confirmPasswordError
                            )
                        }

                        Section {
                            Button(action: submit) {
                                if isSubmitting {
                                    ProgressView()
                                } else {
                                    Text("Submit")
                                }
                            }
                            .disabled(!formData.isValid || isSubmitting)
                        }
                    }
                    .navigationTitle("{{FormName}}")
                }

                private func submit() {
                    isSubmitting = true
                    Task {
                        // TODO: Submit form
                        try? await Task.sleep(for: .seconds(1))
                        isSubmitting = false
                    }
                }
            }

            // MARK: - Validated Field Components

            struct ValidatedField: View {
                let title: String
                @Binding var text: String
                let error: String?
                var keyboardType: UIKeyboardType = .default

                var body: some View {
                    VStack(alignment: .leading, spacing: 4) {
                        TextField(title, text: $text)
                            .keyboardType(keyboardType)
                            .textContentType(keyboardType == .emailAddress ? .emailAddress : nil)
                            .autocapitalization(.none)
                        if let error {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }
            }

            struct ValidatedSecureField: View {
                let title: String
                @Binding var text: String
                let error: String?

                var body: some View {
                    VStack(alignment: .leading, spacing: 4) {
                        SecureField(title, text: $text)
                        if let error {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }
            }

            #Preview {
                NavigationStack {
                    {{FormName}}FormView()
                }
            }
            """
        ),
    ]

    public init() {
        // Use app support directory for custom templates
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.templatesDirectory = appSupport.appendingPathComponent("SwiftStudio/Templates")
    }

    // MARK: - Template Operations

    /// List all available templates
    public func listTemplates(
        category: String? = nil
    ) async throws -> String {
        var templates = builtInTemplates

        // Load custom templates
        if FileManager.default.fileExists(atPath: templatesDirectory.path) {
            let customTemplates = try loadCustomTemplates()
            templates.append(contentsOf: customTemplates)
        }

        // Filter by category if specified
        if let category = category, let cat = TemplateCategory(rawValue: category) {
            templates = templates.filter { $0.category == cat }
        }

        var result = "Available Templates:\n\n"

        let grouped = Dictionary(grouping: templates, by: { $0.category })
        for category in TemplateCategory.allCases {
            guard let categoryTemplates = grouped[category], !categoryTemplates.isEmpty else { continue }

            result += "## \(category.rawValue.capitalized)\n\n"
            for template in categoryTemplates {
                result += "• **\(template.id)**: \(template.name)\n"
                result += "  \(template.description)\n"
                result += "  Variables: \(template.variables.joined(separator: ", "))\n\n"
            }
        }

        return result
    }

    /// Apply a template with variable substitution
    public func applyTemplate(
        templateId: String,
        variables: [String: String],
        outputPath: String
    ) async throws -> String {
        // Find template
        var template = builtInTemplates.first { $0.id == templateId }

        if template == nil {
            let customTemplates = try loadCustomTemplates()
            template = customTemplates.first { $0.id == templateId }
        }

        guard let foundTemplate = template else {
            throw SwiftStudioError.templateNotFound(templateId)
        }

        // Substitute variables
        var code = foundTemplate.template
        for (key, value) in variables {
            code = code.replacingOccurrences(of: "{{\(key)}}", with: value)
        }

        // Check for unsubstituted variables
        let remainingVars = foundTemplate.variables.filter { !variables.keys.contains($0) }
        if !remainingVars.isEmpty {
            throw SwiftStudioError.invalidArgument("Missing variables: \(remainingVars.joined(separator: ", "))")
        }

        // Write output
        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return """
        Applied template '\(foundTemplate.name)' to: \(outputPath)
        Variables: \(variables.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))
        """
    }

    /// Save code as a reusable template
    public func createTemplate(
        id: String,
        name: String,
        description: String,
        category: String,
        sourceCode: String,
        variables: [String]
    ) async throws -> String {
        // Create templates directory if needed
        try FileManager.default.createDirectory(at: templatesDirectory, withIntermediateDirectories: true)

        let template = CodeTemplate(
            id: id,
            name: name,
            description: description,
            category: TemplateCategory(rawValue: category) ?? .custom,
            variables: variables,
            template: sourceCode
        )

        let templateURL = templatesDirectory.appendingPathComponent("\(id).json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(template)
        try data.write(to: templateURL)

        return """
        Created template '\(name)' at: \(templateURL.path)
        - ID: \(id)
        - Variables: \(variables.joined(separator: ", "))
        """
    }

    /// Search for snippets by functionality
    public func searchSnippets(
        query: String
    ) async throws -> String {
        let lowercaseQuery = query.lowercased()

        var matches: [(template: CodeTemplate, relevance: Int)] = []

        for template in builtInTemplates {
            var relevance = 0

            if template.name.lowercased().contains(lowercaseQuery) {
                relevance += 3
            }
            if template.description.lowercased().contains(lowercaseQuery) {
                relevance += 2
            }
            if template.template.lowercased().contains(lowercaseQuery) {
                relevance += 1
            }
            if template.id.lowercased().contains(lowercaseQuery) {
                relevance += 2
            }

            if relevance > 0 {
                matches.append((template, relevance))
            }
        }

        // Load and search custom templates
        if FileManager.default.fileExists(atPath: templatesDirectory.path) {
            let customTemplates = try loadCustomTemplates()
            for template in customTemplates {
                var relevance = 0
                if template.name.lowercased().contains(lowercaseQuery) { relevance += 3 }
                if template.description.lowercased().contains(lowercaseQuery) { relevance += 2 }
                if template.template.lowercased().contains(lowercaseQuery) { relevance += 1 }
                if relevance > 0 {
                    matches.append((template, relevance))
                }
            }
        }

        // Sort by relevance
        matches.sort { $0.relevance > $1.relevance }

        if matches.isEmpty {
            return "No templates found matching '\(query)'"
        }

        var result = "Search results for '\(query)':\n\n"
        for (template, _) in matches.prefix(10) {
            result += "• **\(template.id)**: \(template.name)\n"
            result += "  \(template.description)\n"
            result += "  Category: \(template.category.rawValue)\n\n"
        }

        return result
    }

    // MARK: - Private Helpers

    private func loadCustomTemplates() throws -> [CodeTemplate] {
        let contents = try FileManager.default.contentsOfDirectory(
            at: templatesDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )

        var templates: [CodeTemplate] = []
        let decoder = JSONDecoder()

        for file in contents where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let template = try? decoder.decode(CodeTemplate.self, from: data) {
                templates.append(template)
            }
        }

        return templates
    }
}

// MARK: - Supporting Types

struct CodeTemplate: Codable, Identifiable {
    let id: String
    let name: String
    let description: String
    let category: TemplateCategory
    let variables: [String]
    let template: String
}

enum TemplateCategory: String, Codable, CaseIterable {
    case swiftui = "swiftui"
    case architecture = "architecture"
    case networking = "networking"
    case data = "data"
    case testing = "testing"
    case custom = "custom"
}
