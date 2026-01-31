import Foundation
import SwiftMCP

/// SwiftStudio MCP Server - Native Apple Development Tools
///
/// Provides code generation, project manipulation, and developer intelligence
/// for macOS and iOS development. Designed to complement XcodeBuildMCP.
@MCPServer
public final class SwiftStudioServer: @unchecked Sendable {

    // MARK: - Tool Instances

    private let projectTools: ProjectTools
    private let codeGenerator: CodeGenerator
    private let plistTools: PlistTools
    private let assetTools: AssetTools

    public init() {
        self.projectTools = ProjectTools()
        self.codeGenerator = CodeGenerator()
        self.plistTools = PlistTools()
        self.assetTools = AssetTools()
    }

    /// Run the server using stdio transport
    public func run() async throws {
        let transport = StdioTransport(server: self)
        try await transport.start()
    }

    // MARK: - Project Manipulation Tools

    /// Add a file to an Xcode project target
    @MCPTool(description: "Add a Swift or resource file to an Xcode project target")
    public func project_add_file(
        projectPath: String,
        filePath: String,
        targetName: String,
        groupPath: String? = nil
    ) async throws -> String {
        try await projectTools.addFile(
            projectPath: projectPath,
            filePath: filePath,
            targetName: targetName,
            groupPath: groupPath
        )
    }

    /// Remove a file from an Xcode project
    @MCPTool(description: "Remove a file from an Xcode project")
    public func project_remove_file(
        projectPath: String,
        filePath: String,
        targetName: String? = nil
    ) async throws -> String {
        try await projectTools.removeFile(
            projectPath: projectPath,
            filePath: filePath,
            targetName: targetName
        )
    }

    /// List all targets in an Xcode project
    @MCPTool(description: "List all targets in an Xcode project with their configurations")
    public func project_list_targets(
        projectPath: String
    ) async throws -> String {
        try await projectTools.listTargets(projectPath: projectPath)
    }

    /// Get the project file structure
    @MCPTool(description: "Return the project file tree structure")
    public func project_get_structure(
        projectPath: String,
        includeHidden: Bool = false
    ) async throws -> String {
        try await projectTools.getStructure(
            projectPath: projectPath,
            includeHidden: includeHidden
        )
    }

    /// Add a framework to a target
    @MCPTool(description: "Link a framework to a project target")
    public func project_add_framework(
        projectPath: String,
        targetName: String,
        frameworkName: String,
        embed: Bool = false
    ) async throws -> String {
        try await projectTools.addFramework(
            projectPath: projectPath,
            targetName: targetName,
            frameworkName: frameworkName,
            embed: embed
        )
    }

    /// Modify a build setting
    @MCPTool(description: "Modify a build setting for a target")
    public func project_set_build_setting(
        projectPath: String,
        targetName: String,
        settingName: String,
        value: String,
        configuration: String? = nil
    ) async throws -> String {
        try await projectTools.setBuildSetting(
            projectPath: projectPath,
            targetName: targetName,
            settingName: settingName,
            value: value,
            configuration: configuration
        )
    }

    /// Add a target to the project
    @MCPTool(description: "Add an app extension, widget, or test target to the project")
    public func project_add_target(
        projectPath: String,
        targetName: String,
        targetType: String,
        bundleIdentifier: String,
        deploymentTarget: String? = nil
    ) async throws -> String {
        try await projectTools.addTarget(
            projectPath: projectPath,
            targetName: targetName,
            targetType: targetType,
            bundleIdentifier: bundleIdentifier,
            deploymentTarget: deploymentTarget
        )
    }

    /// Add a capability/entitlement
    @MCPTool(description: "Enable an entitlement capability (push notifications, iCloud, etc.)")
    public func project_add_capability(
        projectPath: String,
        targetName: String,
        capability: String
    ) async throws -> String {
        try await projectTools.addCapability(
            projectPath: projectPath,
            targetName: targetName,
            capability: capability
        )
    }

    // MARK: - Code Generation Tools

    /// Generate a SwiftUI view
    @MCPTool(description: "Generate a SwiftUI view with optional ViewModel")
    public func generate_swiftui_view(
        name: String,
        outputPath: String,
        includeViewModel: Bool = false,
        includePreview: Bool = true,
        viewType: String = "struct"
    ) async throws -> String {
        try await codeGenerator.generateSwiftUIView(
            name: name,
            outputPath: outputPath,
            includeViewModel: includeViewModel,
            includePreview: includePreview,
            viewType: viewType
        )
    }

    /// Generate a ViewModel
    @MCPTool(description: "Generate an Observable or ObservableObject ViewModel class")
    public func generate_viewmodel(
        name: String,
        outputPath: String,
        useObservationFramework: Bool = true,
        properties: String? = nil
    ) async throws -> String {
        try await codeGenerator.generateViewModel(
            name: name,
            outputPath: outputPath,
            useObservationFramework: useObservationFramework,
            properties: properties
        )
    }

    /// Generate a SwiftData model
    @MCPTool(description: "Generate a SwiftData @Model class with relationships")
    public func generate_swiftdata_model(
        name: String,
        outputPath: String,
        properties: String,
        relationships: String? = nil
    ) async throws -> String {
        try await codeGenerator.generateSwiftDataModel(
            name: name,
            outputPath: outputPath,
            properties: properties,
            relationships: relationships
        )
    }

    /// Generate an API client
    @MCPTool(description: "Generate an async/await network client")
    public func generate_api_client(
        name: String,
        outputPath: String,
        baseURL: String,
        endpoints: String
    ) async throws -> String {
        try await codeGenerator.generateAPIClient(
            name: name,
            outputPath: outputPath,
            baseURL: baseURL,
            endpoints: endpoints
        )
    }

    /// Generate a protocol with default implementation
    @MCPTool(description: "Generate a protocol with default extension implementation")
    public func generate_protocol(
        name: String,
        outputPath: String,
        methods: String,
        includeDefaultImplementation: Bool = true
    ) async throws -> String {
        try await codeGenerator.generateProtocol(
            name: name,
            outputPath: outputPath,
            methods: methods,
            includeDefaultImplementation: includeDefaultImplementation
        )
    }

    /// Generate a test file
    @MCPTool(description: "Generate an XCTest or Swift Testing test file scaffold")
    public func generate_test_file(
        name: String,
        outputPath: String,
        targetType: String,
        useSwiftTesting: Bool = true
    ) async throws -> String {
        try await codeGenerator.generateTestFile(
            name: name,
            outputPath: outputPath,
            targetType: targetType,
            useSwiftTesting: useSwiftTesting
        )
    }

    /// Generate a Widget
    @MCPTool(description: "Generate a WidgetKit timeline provider and views")
    public func generate_widget(
        name: String,
        outputPath: String,
        widgetFamily: String = "systemSmall,systemMedium",
        includeConfiguration: Bool = false
    ) async throws -> String {
        try await codeGenerator.generateWidget(
            name: name,
            outputPath: outputPath,
            widgetFamily: widgetFamily,
            includeConfiguration: includeConfiguration
        )
    }

    /// Generate an AppIntent
    @MCPTool(description: "Generate an AppIntent for Shortcuts and Siri")
    public func generate_app_intent(
        name: String,
        outputPath: String,
        intentDescription: String,
        parameters: String? = nil
    ) async throws -> String {
        try await codeGenerator.generateAppIntent(
            name: name,
            outputPath: outputPath,
            intentDescription: intentDescription,
            parameters: parameters
        )
    }

    // MARK: - Plist Tools

    /// Get a value from a plist file
    @MCPTool(description: "Read a value from a plist file")
    public func plist_get(
        plistPath: String,
        key: String
    ) async throws -> String {
        try await plistTools.getValue(plistPath: plistPath, key: key)
    }

    /// Set a value in a plist file
    @MCPTool(description: "Write a value to a plist file")
    public func plist_set(
        plistPath: String,
        key: String,
        value: String,
        valueType: String = "string"
    ) async throws -> String {
        try await plistTools.setValue(
            plistPath: plistPath,
            key: key,
            value: value,
            valueType: valueType
        )
    }

    /// Add a URL scheme to Info.plist
    @MCPTool(description: "Register a URL scheme in Info.plist")
    public func plist_add_url_scheme(
        plistPath: String,
        scheme: String,
        identifier: String? = nil
    ) async throws -> String {
        try await plistTools.addURLScheme(
            plistPath: plistPath,
            scheme: scheme,
            identifier: identifier
        )
    }

    /// Add a privacy usage description
    @MCPTool(description: "Add a privacy usage description string to Info.plist")
    public func plist_add_usage_description(
        plistPath: String,
        usageType: String,
        description: String
    ) async throws -> String {
        try await plistTools.addUsageDescription(
            plistPath: plistPath,
            usageType: usageType,
            description: description
        )
    }

    /// Get version information
    @MCPTool(description: "Read current version and build number from Info.plist")
    public func version_get(
        plistPath: String
    ) async throws -> String {
        try await plistTools.getVersion(plistPath: plistPath)
    }

    /// Bump version number
    @MCPTool(description: "Increment version or build number in Info.plist")
    public func version_bump(
        plistPath: String,
        bumpType: String = "build"
    ) async throws -> String {
        try await plistTools.bumpVersion(plistPath: plistPath, bumpType: bumpType)
    }

    // MARK: - Asset Tools

    /// Add an image to asset catalog
    @MCPTool(description: "Add an image with 1x/2x/3x variants to asset catalog")
    public func assets_add_image(
        catalogPath: String,
        imageName: String,
        sourcePath: String,
        generateVariants: Bool = true
    ) async throws -> String {
        try await assetTools.addImage(
            catalogPath: catalogPath,
            imageName: imageName,
            sourcePath: sourcePath,
            generateVariants: generateVariants
        )
    }

    /// Add a color set to asset catalog
    @MCPTool(description: "Add a color set with light/dark variants to asset catalog")
    public func assets_add_color(
        catalogPath: String,
        colorName: String,
        lightColor: String,
        darkColor: String? = nil
    ) async throws -> String {
        try await assetTools.addColor(
            catalogPath: catalogPath,
            colorName: colorName,
            lightColor: lightColor,
            darkColor: darkColor
        )
    }

    /// List asset catalog contents
    @MCPTool(description: "List all assets in an asset catalog")
    public func assets_list(
        catalogPath: String,
        assetType: String? = nil
    ) async throws -> String {
        try await assetTools.listAssets(
            catalogPath: catalogPath,
            assetType: assetType
        )
    }

    /// Validate asset catalog
    @MCPTool(description: "Check asset catalog for missing variants or issues")
    public func assets_validate(
        catalogPath: String
    ) async throws -> String {
        try await assetTools.validateAssets(catalogPath: catalogPath)
    }

    /// Generate Swift constants for assets
    @MCPTool(description: "Generate Swift constants for asset catalog contents")
    public func assets_export_constants(
        catalogPath: String,
        outputPath: String
    ) async throws -> String {
        try await assetTools.exportConstants(
            catalogPath: catalogPath,
            outputPath: outputPath
        )
    }
}
