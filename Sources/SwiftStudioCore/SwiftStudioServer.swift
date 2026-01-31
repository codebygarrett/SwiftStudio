import Foundation
import SwiftMCP

/// SwiftStudio MCP Server - Native Apple Development Tools
///
/// Provides code generation, project manipulation, and developer intelligence
/// for macOS and iOS development. Designed to complement XcodeBuildMCP.
@MCPServer(name: "SwiftStudio", version: "1.0.0")
public actor SwiftStudioServer {

    // MARK: - Tool Instances

    private let projectTools: ProjectTools
    private let codeGenerator: CodeGenerator
    private let plistTools: PlistTools
    private let assetTools: AssetTools
    private let localizationTools: LocalizationTools
    private let templateTools: TemplateTools
    private let qualityTools: QualityTools
    private let documentationTools: DocumentationTools
    private let workspaceTools: WorkspaceTools
    private let packageTools: PackageTools
    private let xcconfigTools: XCConfigTools
    private let cicdTools: CICDTools

    public init() {
        self.projectTools = ProjectTools()
        self.codeGenerator = CodeGenerator()
        self.plistTools = PlistTools()
        self.assetTools = AssetTools()
        self.localizationTools = LocalizationTools()
        self.templateTools = TemplateTools()
        self.qualityTools = QualityTools()
        self.documentationTools = DocumentationTools()
        self.workspaceTools = WorkspaceTools()
        self.packageTools = PackageTools()
        self.xcconfigTools = XCConfigTools()
        self.cicdTools = CICDTools()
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

    /// Generate a CoreData entity
    @MCPTool(description: "Generate a CoreData NSManagedObject subclass")
    public func generate_coredata_entity(
        name: String,
        outputPath: String,
        properties: String,
        relationships: String? = nil
    ) async throws -> String {
        try await codeGenerator.generateCoreDataEntity(
            name: name,
            outputPath: outputPath,
            properties: properties,
            relationships: relationships
        )
    }

    /// Generate a Swift extension
    @MCPTool(description: "Generate a Swift extension with methods")
    public func generate_extension(
        typeName: String,
        outputPath: String,
        conformances: String? = nil,
        methods: String
    ) async throws -> String {
        try await codeGenerator.generateExtension(
            typeName: typeName,
            outputPath: outputPath,
            conformances: conformances,
            methods: methods
        )
    }

    /// Generate accessibility helpers
    @MCPTool(description: "Generate SwiftUI accessibility modifier helpers")
    public func generate_accessibility(
        viewCode: String,
        outputPath: String
    ) async throws -> String {
        try await codeGenerator.generateAccessibility(
            viewCode: viewCode,
            outputPath: outputPath
        )
    }

    // MARK: - Template Tools

    /// List available code templates
    @MCPTool(description: "List all available code templates")
    public func template_list(
        category: String? = nil
    ) async throws -> String {
        try await templateTools.listTemplates(category: category)
    }

    /// Apply a template with variable substitution
    @MCPTool(description: "Generate code from a template with variable substitution")
    public func template_apply(
        templateId: String,
        variables: String,
        outputPath: String
    ) async throws -> String {
        // Parse variables from "key1:value1,key2:value2" format
        var variablesDict: [String: String] = [:]
        let pairs = variables.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for pair in pairs {
            let parts = pair.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 {
                variablesDict[parts[0]] = parts[1]
            }
        }

        return try await templateTools.applyTemplate(
            templateId: templateId,
            variables: variablesDict,
            outputPath: outputPath
        )
    }

    /// Create a new reusable template
    @MCPTool(description: "Save code as a reusable template")
    public func template_create(
        id: String,
        name: String,
        description: String,
        category: String,
        sourceCode: String,
        variables: String
    ) async throws -> String {
        let variablesList = variables.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return try await templateTools.createTemplate(
            id: id,
            name: name,
            description: description,
            category: category,
            sourceCode: sourceCode,
            variables: variablesList
        )
    }

    /// Search templates by functionality
    @MCPTool(description: "Search for code templates by functionality or keyword")
    public func snippet_search(
        query: String
    ) async throws -> String {
        try await templateTools.searchSnippets(query: query)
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

    /// Generate app icon set from source image
    @MCPTool(description: "Generate an app icon set from a 1024x1024 source image")
    public func assets_add_app_icon(
        catalogPath: String,
        sourcePath: String,
        iconName: String = "AppIcon"
    ) async throws -> String {
        try await assetTools.addAppIcon(
            catalogPath: catalogPath,
            sourcePath: sourcePath,
            iconName: iconName
        )
    }

    /// Add SF Symbol configuration to asset catalog
    @MCPTool(description: "Add an SF Symbol configuration to asset catalog")
    public func assets_add_symbol(
        catalogPath: String,
        symbolName: String,
        systemName: String,
        renderingMode: String = "template"
    ) async throws -> String {
        try await assetTools.addSymbol(
            catalogPath: catalogPath,
            symbolName: symbolName,
            systemName: systemName,
            renderingMode: renderingMode,
            colors: nil
        )
    }

    // MARK: - Localization Tools

    /// Add a localization key to a string catalog
    @MCPTool(description: "Add a localization key to a .xcstrings string catalog")
    public func strings_add_key(
        catalogPath: String,
        key: String,
        defaultValue: String,
        comment: String? = nil
    ) async throws -> String {
        try await localizationTools.addKey(
            catalogPath: catalogPath,
            key: key,
            defaultValue: defaultValue,
            comment: comment
        )
    }

    /// Update a translation for a specific language
    @MCPTool(description: "Update a translation for a specific language in string catalog")
    public func strings_update_translation(
        catalogPath: String,
        key: String,
        language: String,
        value: String,
        state: String = "translated"
    ) async throws -> String {
        try await localizationTools.updateTranslation(
            catalogPath: catalogPath,
            key: key,
            language: language,
            value: value,
            state: state
        )
    }

    /// List untranslated strings for a language
    @MCPTool(description: "Find missing translations for a specific language")
    public func strings_list_untranslated(
        catalogPath: String,
        language: String
    ) async throws -> String {
        try await localizationTools.listUntranslated(
            catalogPath: catalogPath,
            language: language
        )
    }

    /// Extract localizable strings from source code
    @MCPTool(description: "Scan Swift source files for localizable strings")
    public func strings_extract_from_code(
        sourcePath: String,
        outputPath: String? = nil
    ) async throws -> String {
        try await localizationTools.extractFromCode(
            sourcePath: sourcePath,
            outputPath: outputPath
        )
    }

    /// Export string catalog to XLIFF format
    @MCPTool(description: "Export string catalog to XLIFF for translation")
    public func strings_export_xliff(
        catalogPath: String,
        outputPath: String,
        sourceLanguage: String = "en",
        targetLanguage: String
    ) async throws -> String {
        try await localizationTools.exportXLIFF(
            catalogPath: catalogPath,
            outputPath: outputPath,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }

    /// Import translations from XLIFF
    @MCPTool(description: "Import translations from XLIFF back into string catalog")
    public func strings_import_xliff(
        xliffPath: String,
        catalogPath: String
    ) async throws -> String {
        try await localizationTools.importXLIFF(
            xliffPath: xliffPath,
            catalogPath: catalogPath
        )
    }

    // MARK: - Quality Tools

    /// Run SwiftLint on source files
    @MCPTool(description: "Run SwiftLint on Swift source files")
    public func lint_check(
        path: String,
        configPath: String? = nil,
        fix: Bool = false
    ) async throws -> String {
        try await qualityTools.lintCheck(
            path: path,
            configPath: configPath,
            fix: fix
        )
    }

    /// Format code using swift-format
    @MCPTool(description: "Format Swift code using swift-format")
    public func format_code(
        path: String,
        configPath: String? = nil,
        inPlace: Bool = false
    ) async throws -> String {
        try await qualityTools.formatCode(
            path: path,
            configPath: configPath,
            inPlace: inPlace
        )
    }

    /// Organize imports in a Swift file
    @MCPTool(description: "Sort and deduplicate imports in a Swift file")
    public func organize_imports(
        filePath: String
    ) async throws -> String {
        try await qualityTools.organizeImports(filePath: filePath)
    }

    /// Modernize Swift syntax
    @MCPTool(description: "Update code to modern Swift syntax patterns")
    public func modernize_syntax(
        filePath: String
    ) async throws -> String {
        try await qualityTools.modernizeSyntax(filePath: filePath)
    }

    /// Check Swift 6 concurrency safety
    @MCPTool(description: "Validate Swift 6 concurrency safety")
    public func check_concurrency(
        path: String
    ) async throws -> String {
        try await qualityTools.checkConcurrency(path: path)
    }

    /// Suggest refactoring opportunities
    @MCPTool(description: "Analyze code and suggest refactoring opportunities")
    public func suggest_refactor(
        filePath: String
    ) async throws -> String {
        try await qualityTools.suggestRefactor(filePath: filePath)
    }

    // MARK: - Documentation Tools

    /// Generate documentation header
    @MCPTool(description: "Generate a documentation comment for a function or type")
    public func docs_generate_header(
        filePath: String,
        lineNumber: Int
    ) async throws -> String {
        try await documentationTools.generateHeader(
            filePath: filePath,
            lineNumber: lineNumber
        )
    }

    /// Validate documentation coverage
    @MCPTool(description: "Check documentation coverage for public APIs")
    public func docs_validate(
        path: String
    ) async throws -> String {
        try await documentationTools.validateCoverage(path: path)
    }

    /// Generate README from public API
    @MCPTool(description: "Create a README file from public API documentation")
    public func docs_generate_readme(
        path: String,
        outputPath: String,
        title: String,
        description: String
    ) async throws -> String {
        try await documentationTools.generateReadme(
            path: path,
            outputPath: outputPath,
            title: title,
            description: description
        )
    }

    /// Extract public API documentation
    @MCPTool(description: "Extract public API from Swift source files")
    public func docs_extract_api(
        path: String,
        format: String = "markdown"
    ) async throws -> String {
        try await documentationTools.extractAPI(
            path: path,
            format: format
        )
    }

    /// Generate changelog from git history
    @MCPTool(description: "Generate a changelog from git commit history")
    public func docs_generate_changelog(
        repoPath: String,
        outputPath: String,
        fromTag: String? = nil,
        toTag: String? = nil
    ) async throws -> String {
        try await documentationTools.generateChangelog(
            repoPath: repoPath,
            outputPath: outputPath,
            fromTag: fromTag,
            toTag: toTag
        )
    }

    // MARK: - Workspace Tools

    /// List all projects in a workspace
    @MCPTool(description: "List all projects in an Xcode workspace")
    public func workspace_list_projects(
        workspacePath: String
    ) async throws -> String {
        try await workspaceTools.listProjects(workspacePath: workspacePath)
    }

    /// Add a project to a workspace
    @MCPTool(description: "Add an Xcode project to a workspace")
    public func workspace_add_project(
        workspacePath: String,
        projectPath: String,
        groupName: String? = nil
    ) async throws -> String {
        try await workspaceTools.addProject(
            workspacePath: workspacePath,
            projectPath: projectPath,
            groupName: groupName
        )
    }

    /// Remove a project from a workspace
    @MCPTool(description: "Remove a project from an Xcode workspace")
    public func workspace_remove_project(
        workspacePath: String,
        projectPath: String
    ) async throws -> String {
        try await workspaceTools.removeProject(
            workspacePath: workspacePath,
            projectPath: projectPath
        )
    }

    /// Create a new workspace
    @MCPTool(description: "Create a new Xcode workspace with projects")
    public func workspace_create(
        workspacePath: String,
        projectPaths: String
    ) async throws -> String {
        let paths = projectPaths.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return try await workspaceTools.createWorkspace(
            workspacePath: workspacePath,
            projectPaths: paths
        )
    }

    /// Get workspace structure
    @MCPTool(description: "Get the structure of an Xcode workspace")
    public func workspace_get_structure(
        workspacePath: String
    ) async throws -> String {
        try await workspaceTools.getStructure(workspacePath: workspacePath)
    }

    // MARK: - Package Tools

    /// Get Swift package information
    @MCPTool(description: "Get information about a Swift package")
    public func package_info(
        packagePath: String
    ) async throws -> String {
        try await packageTools.getInfo(packagePath: packagePath)
    }

    /// List package dependencies
    @MCPTool(description: "List Swift package dependencies")
    public func package_list_dependencies(
        packagePath: String
    ) async throws -> String {
        try await packageTools.listDependencies(packagePath: packagePath)
    }

    /// Add a dependency to a Swift package
    @MCPTool(description: "Add a dependency to Package.swift")
    public func package_add_dependency(
        packagePath: String,
        url: String,
        version: String,
        targetName: String? = nil
    ) async throws -> String {
        try await packageTools.addDependency(
            packagePath: packagePath,
            url: url,
            version: version,
            targetName: targetName
        )
    }

    /// Remove a dependency from a Swift package
    @MCPTool(description: "Remove a dependency from Package.swift")
    public func package_remove_dependency(
        packagePath: String,
        packageName: String
    ) async throws -> String {
        try await packageTools.removeDependency(
            packagePath: packagePath,
            packageName: packageName
        )
    }

    /// Add a target to a Swift package
    @MCPTool(description: "Add a target to Package.swift")
    public func package_add_target(
        packagePath: String,
        name: String,
        type: String = "regular",
        dependencies: String = "",
        path: String? = nil
    ) async throws -> String {
        let deps = dependencies.isEmpty ? [] : dependencies.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return try await packageTools.addTarget(
            packagePath: packagePath,
            name: name,
            type: type,
            dependencies: deps,
            path: path
        )
    }

    /// Update Swift tools version
    @MCPTool(description: "Update swift-tools-version in Package.swift")
    public func package_update_tools_version(
        packagePath: String,
        version: String
    ) async throws -> String {
        try await packageTools.updateToolsVersion(
            packagePath: packagePath,
            version: version
        )
    }

    /// Resolve package dependencies
    @MCPTool(description: "Resolve or update Swift package dependencies")
    public func package_resolve(
        packagePath: String,
        update: Bool = false
    ) async throws -> String {
        try await packageTools.resolveDependencies(
            packagePath: packagePath,
            update: update
        )
    }

    // MARK: - XCConfig Tools

    /// Create an xcconfig file
    @MCPTool(description: "Create a new xcconfig build configuration file")
    public func xcconfig_create(
        path: String,
        settings: String,
        includeBase: String? = nil
    ) async throws -> String {
        // Parse settings from "KEY1=value1,KEY2=value2" format
        var settingsDict: [String: String] = [:]
        let pairs = settings.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for pair in pairs {
            let parts = pair.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 {
                settingsDict[parts[0]] = parts[1]
            }
        }
        return try await xcconfigTools.create(
            path: path,
            settings: settingsDict,
            includeBase: includeBase
        )
    }

    /// Read an xcconfig file
    @MCPTool(description: "Read and parse an xcconfig file")
    public func xcconfig_read(
        path: String
    ) async throws -> String {
        try await xcconfigTools.read(path: path)
    }

    /// Get a setting from xcconfig
    @MCPTool(description: "Get a specific setting from an xcconfig file")
    public func xcconfig_get_setting(
        path: String,
        key: String
    ) async throws -> String {
        try await xcconfigTools.getSetting(path: path, key: key)
    }

    /// Set a setting in xcconfig
    @MCPTool(description: "Set a build setting in an xcconfig file")
    public func xcconfig_set_setting(
        path: String,
        key: String,
        value: String,
        condition: String? = nil
    ) async throws -> String {
        try await xcconfigTools.setSetting(
            path: path,
            key: key,
            value: value,
            condition: condition
        )
    }

    /// Generate xcconfig from template
    @MCPTool(description: "Generate xcconfig from a template (debug, release, shared)")
    public func xcconfig_generate(
        path: String,
        template: String,
        variables: String = ""
    ) async throws -> String {
        var vars: [String: String] = [:]
        if !variables.isEmpty {
            let pairs = variables.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            for pair in pairs {
                let parts = pair.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count == 2 {
                    vars[parts[0]] = parts[1]
                }
            }
        }
        return try await xcconfigTools.generate(
            path: path,
            template: template,
            variables: vars
        )
    }

    /// Validate xcconfig syntax
    @MCPTool(description: "Validate xcconfig file syntax")
    public func xcconfig_validate(
        path: String
    ) async throws -> String {
        try await xcconfigTools.validate(path: path)
    }

    // MARK: - CI/CD Tools

    /// Generate GitHub Actions workflow
    @MCPTool(description: "Generate GitHub Actions workflow for Xcode project")
    public func cicd_github_actions(
        projectPath: String,
        outputPath: String,
        workflowType: String = "build-test",
        scheme: String? = nil,
        platform: String = "iOS"
    ) async throws -> String {
        try await cicdTools.generateGitHubActions(
            projectPath: projectPath,
            outputPath: outputPath,
            workflowType: workflowType,
            scheme: scheme,
            platform: platform
        )
    }

    /// Generate Xcode Cloud configuration
    @MCPTool(description: "Generate Xcode Cloud workflow configuration")
    public func cicd_xcode_cloud(
        projectPath: String,
        outputPath: String,
        workflowName: String = "CI",
        actions: String = "build,test"
    ) async throws -> String {
        let actionsList = actions.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return try await cicdTools.generateXcodeCloud(
            projectPath: projectPath,
            outputPath: outputPath,
            workflowName: workflowName,
            actions: actionsList
        )
    }

    /// Generate Fastlane configuration
    @MCPTool(description: "Generate Fastlane configuration files")
    public func cicd_fastlane(
        projectPath: String,
        outputDir: String,
        lanes: String = "test,beta,release"
    ) async throws -> String {
        let lanesList = lanes.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return try await cicdTools.generateFastlane(
            projectPath: projectPath,
            outputDir: outputDir,
            lanes: lanesList
        )
    }

    /// Generate Makefile
    @MCPTool(description: "Generate Makefile for common development tasks")
    public func cicd_makefile(
        projectPath: String,
        outputPath: String,
        projectType: String = "ios"
    ) async throws -> String {
        try await cicdTools.generateMakefile(
            projectPath: projectPath,
            outputPath: outputPath,
            projectType: projectType
        )
    }

    /// Generate GitLab CI configuration
    @MCPTool(description: "Generate GitLab CI configuration")
    public func cicd_gitlab(
        projectPath: String,
        outputPath: String,
        projectType: String = "ios"
    ) async throws -> String {
        try await cicdTools.generateGitLabCI(
            projectPath: projectPath,
            outputPath: outputPath,
            projectType: projectType
        )
    }
}
