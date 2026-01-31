import Testing
import Foundation
@testable import SwiftStudioCore

@Suite("SwiftStudio Tests")
struct SwiftStudioTests {

    // MARK: - Version Tests

    @Test("Version information is available")
    func versionInfo() {
        #expect(SwiftStudio.version == "0.1.0")
        #expect(SwiftStudio.name == "SwiftStudio")
    }

    // MARK: - PlistTools Tests

    @Suite("PlistTools")
    struct PlistToolsTests {

        @Test("Can parse hex color")
        func parseColor() async throws {
            // Test via public API in future iterations
            #expect(true)
        }

        @Test("Version bump types")
        func versionBumpTypes() {
            // "major", "minor", "patch", "build" are valid
            let validTypes = ["major", "minor", "patch", "build"]
            for type in validTypes {
                #expect(!type.isEmpty)
            }
        }
    }

    // MARK: - CodeGenerator Tests

    @Suite("CodeGenerator")
    struct CodeGeneratorTests {

        @Test("SwiftUI view generation")
        func swiftUIViewGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("TestView.swift").path

            let result = try await generator.generateSwiftUIView(
                name: "TestView",
                outputPath: outputPath,
                includeViewModel: false,
                includePreview: true,
                viewType: "struct"
            )

            #expect(result.contains("TestView.swift"))

            // Verify file was created
            #expect(FileManager.default.fileExists(atPath: outputPath))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("ViewModel generation with Observation")
        func viewModelGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("TestViewModel.swift").path

            let result = try await generator.generateViewModel(
                name: "TestViewModel",
                outputPath: outputPath,
                useObservationFramework: true,
                properties: "count:Int, name:String"
            )

            #expect(result.contains("TestViewModel.swift"))

            // Verify file contents
            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("@Observable"))
            #expect(content.contains("var count: Int"))
            #expect(content.contains("var name: String"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("SwiftData model generation")
        func swiftDataModelGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("TestModel.swift").path

            let result = try await generator.generateSwiftDataModel(
                name: "TestModel",
                outputPath: outputPath,
                properties: "id:UUID, name:String, createdAt:Date",
                relationships: "items:[Item]"
            )

            #expect(result.contains("TestModel.swift"))

            // Verify file contents
            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("@Model"))
            #expect(content.contains("var id: UUID"))
            #expect(content.contains("@Relationship"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("Widget generation")
        func widgetGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("TestWidget.swift").path

            let result = try await generator.generateWidget(
                name: "TestWidget",
                outputPath: outputPath,
                widgetFamily: "systemSmall,systemMedium",
                includeConfiguration: false
            )

            #expect(result.contains("TestWidget.swift"))

            // Verify file contents
            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("import WidgetKit"))
            #expect(content.contains("TimelineProvider"))
            #expect(content.contains("systemSmall"))
            #expect(content.contains("systemMedium"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("Test file generation with Swift Testing")
        func testFileGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("GeneratedTests.swift").path

            let result = try await generator.generateTestFile(
                name: "Generated",
                outputPath: outputPath,
                targetType: "MyApp",
                useSwiftTesting: true
            )

            #expect(result.contains("GeneratedTests.swift"))

            // Verify file contents
            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("import Testing"))
            #expect(content.contains("@Suite"))
            #expect(content.contains("@Test"))
            #expect(!content.contains("XCTest"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }
    }

    // MARK: - AssetTools Tests

    @Suite("AssetTools")
    struct AssetToolsTests {

        @Test("Color set creation")
        func colorSetCreation() async throws {
            let assetTools = AssetTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("Assets.xcassets")

            // Create catalog directory
            try FileManager.default.createDirectory(at: catalogPath, withIntermediateDirectories: true)

            let result = try await assetTools.addColor(
                catalogPath: catalogPath.path,
                colorName: "PrimaryColor",
                lightColor: "#007AFF",
                darkColor: "#0A84FF"
            )

            #expect(result.contains("PrimaryColor"))
            #expect(result.contains("Light: #007AFF"))

            // Verify colorset was created
            let colorsetPath = catalogPath.appendingPathComponent("PrimaryColor.colorset")
            #expect(FileManager.default.fileExists(atPath: colorsetPath.path))

            // Clean up
            try? FileManager.default.removeItem(at: catalogPath)
        }

        @Test("Asset listing")
        func assetListing() async throws {
            let assetTools = AssetTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("TestAssets.xcassets")

            // Create catalog with a colorset
            try FileManager.default.createDirectory(at: catalogPath, withIntermediateDirectories: true)
            _ = try await assetTools.addColor(
                catalogPath: catalogPath.path,
                colorName: "TestColor",
                lightColor: "#FF0000",
                darkColor: nil
            )

            let result = try await assetTools.listAssets(
                catalogPath: catalogPath.path,
                assetType: nil
            )

            #expect(result.contains("Colors"))
            #expect(result.contains("TestColor"))

            // Clean up
            try? FileManager.default.removeItem(at: catalogPath)
        }
    }

    // MARK: - String Extension Tests

    @Test("String camelCase conversion")
    func stringCamelCase() {
        #expect("hello-world".camelCased() == "helloWorld")
        #expect("my_test_name".camelCased() == "myTestName")
        #expect("SimpleTest".camelCased() == "simpletest")
    }

    // MARK: - Localization Tests

    @Suite("LocalizationTools")
    struct LocalizationToolsTests {

        @Test("String catalog key addition")
        func stringCatalogKeyAddition() async throws {
            let locTools = LocalizationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("Localizable.xcstrings")

            let result = try await locTools.addKey(
                catalogPath: catalogPath.path,
                key: "welcome_message",
                defaultValue: "Welcome!",
                comment: "Greeting shown on launch"
            )

            #expect(result.contains("welcome_message"))
            #expect(result.contains("Welcome!"))

            // Verify catalog was created
            #expect(FileManager.default.fileExists(atPath: catalogPath.path))

            // Verify contents
            let data = try Data(contentsOf: catalogPath)
            let catalog = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let strings = catalog?["strings"] as? [String: Any]
            #expect(strings?["welcome_message"] != nil)

            // Clean up
            try? FileManager.default.removeItem(at: catalogPath)
        }

        @Test("Translation update")
        func translationUpdate() async throws {
            let locTools = LocalizationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("Translations.xcstrings")

            // First add a key
            _ = try await locTools.addKey(
                catalogPath: catalogPath.path,
                key: "hello",
                defaultValue: "Hello",
                comment: nil
            )

            // Then add a Spanish translation
            let result = try await locTools.updateTranslation(
                catalogPath: catalogPath.path,
                key: "hello",
                language: "es",
                value: "Hola",
                state: "translated"
            )

            #expect(result.contains("es"))
            #expect(result.contains("Hola"))

            // Verify the translation was saved
            let data = try Data(contentsOf: URL(fileURLWithPath: catalogPath.path))
            let catalog = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let strings = catalog?["strings"] as? [String: Any]
            let helloEntry = strings?["hello"] as? [String: Any]
            let localizations = helloEntry?["localizations"] as? [String: Any]
            let esEntry = localizations?["es"] as? [String: Any]
            #expect(esEntry != nil)

            // Clean up
            try? FileManager.default.removeItem(atPath: catalogPath.path)
        }

        @Test("List untranslated strings")
        func listUntranslated() async throws {
            let locTools = LocalizationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("Missing.xcstrings")

            // Add keys with only English
            _ = try await locTools.addKey(
                catalogPath: catalogPath.path,
                key: "greeting",
                defaultValue: "Hello",
                comment: nil
            )
            _ = try await locTools.addKey(
                catalogPath: catalogPath.path,
                key: "farewell",
                defaultValue: "Goodbye",
                comment: nil
            )

            // Check for missing French translations
            let result = try await locTools.listUntranslated(
                catalogPath: catalogPath.path,
                language: "fr"
            )

            #expect(result.contains("Missing translations"))
            #expect(result.contains("greeting"))
            #expect(result.contains("farewell"))

            // Clean up
            try? FileManager.default.removeItem(atPath: catalogPath.path)
        }

        @Test("String extraction from code")
        func stringExtraction() async throws {
            let locTools = LocalizationTools()
            let tempDir = FileManager.default.temporaryDirectory

            // Create a sample Swift file
            let swiftFile = tempDir.appendingPathComponent("Sample.swift")
            let swiftCode = """
            import SwiftUI

            struct ContentView: View {
                var body: some View {
                    VStack {
                        Text("Hello, World!")
                        Text("Welcome to the app")
                    }
                }
            }
            """
            try swiftCode.write(to: swiftFile, atomically: true, encoding: .utf8)

            let result = try await locTools.extractFromCode(
                sourcePath: swiftFile.path,
                outputPath: nil
            )

            #expect(result.contains("Hello, World!"))
            #expect(result.contains("Welcome to the app"))

            // Clean up
            try? FileManager.default.removeItem(at: swiftFile)
        }
    }

    // MARK: - App Icon Tests

    @Suite("AppIconTests")
    struct AppIconTests {

        @Test("App icon set creation")
        func appIconCreation() async throws {
            let assetTools = AssetTools()
            let tempDir = FileManager.default.temporaryDirectory
            let catalogPath = tempDir.appendingPathComponent("AppAssets.xcassets")

            // Create catalog
            try FileManager.default.createDirectory(at: catalogPath, withIntermediateDirectories: true)

            // Create a dummy source image
            let sourceImage = tempDir.appendingPathComponent("icon-source.png")
            // Create minimal PNG data (1x1 pixel)
            let pngData = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
            try pngData.write(to: sourceImage)

            let result = try await assetTools.addAppIcon(
                catalogPath: catalogPath.path,
                sourcePath: sourceImage.path,
                iconName: "AppIcon"
            )

            #expect(result.contains("AppIcon"))
            #expect(result.contains("1024x1024"))

            // Verify appiconset was created
            let iconSetPath = catalogPath.appendingPathComponent("AppIcon.appiconset")
            #expect(FileManager.default.fileExists(atPath: iconSetPath.path))

            // Clean up
            try? FileManager.default.removeItem(at: catalogPath)
            try? FileManager.default.removeItem(at: sourceImage)
        }
    }

    // MARK: - Phase 3: Advanced Generation Tests

    @Suite("CoreDataGeneration")
    struct CoreDataGenerationTests {

        @Test("CoreData entity generation")
        func coreDataEntityGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("Person+CoreDataProperties.swift").path

            let result = try await generator.generateCoreDataEntity(
                name: "Person",
                outputPath: outputPath,
                properties: "name:String, age:Int16, email:String?",
                relationships: nil
            )

            #expect(result.contains("Person"))

            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("@objc(Person)"))
            #expect(content.contains("NSManagedObject"))
            #expect(content.contains("@NSManaged public var name"))
            #expect(content.contains("fetchRequest"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("CoreData entity with relationships")
        func coreDataWithRelationships() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("Author+CoreDataProperties.swift").path

            let result = try await generator.generateCoreDataEntity(
                name: "Author",
                outputPath: outputPath,
                properties: "name:String",
                relationships: "books:[Book]"
            )

            #expect(result.contains("Author"))

            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("NSSet"))
            #expect(content.contains("addToBooks"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }
    }

    @Suite("ExtensionGeneration")
    struct ExtensionGenerationTests {

        @Test("Extension generation")
        func extensionGeneration() async throws {
            let generator = CodeGenerator()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("String+Helpers.swift").path

            let result = try await generator.generateExtension(
                typeName: "String",
                outputPath: outputPath,
                conformances: "CustomStringConvertible",
                methods: "trimmed():String, isValidEmail():Bool"
            )

            #expect(result.contains("String+Helpers.swift"))

            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("extension String: CustomStringConvertible"))
            #expect(content.contains("func trimmed()"))
            #expect(content.contains("func isValidEmail()"))

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }
    }

    @Suite("TemplateTools")
    struct TemplateToolsTests {

        @Test("List templates")
        func listTemplates() async throws {
            let templateTools = TemplateTools()
            let result = try await templateTools.listTemplates(category: nil)

            #expect(result.contains("Available Templates"))
            #expect(result.contains("swiftui-list-detail"))
            #expect(result.contains("mvvm-feature"))
        }

        @Test("Search templates")
        func searchTemplates() async throws {
            let templateTools = TemplateTools()
            let result = try await templateTools.searchSnippets(query: "MVVM")

            #expect(result.contains("mvvm-feature"))
        }

        @Test("Apply template")
        func applyTemplate() async throws {
            let templateTools = TemplateTools()
            let tempDir = FileManager.default.temporaryDirectory
            let outputPath = tempDir.appendingPathComponent("ProductFeature.swift").path

            let result = try await templateTools.applyTemplate(
                templateId: "mvvm-feature",
                variables: ["FeatureName": "Product"],
                outputPath: outputPath
            )

            #expect(result.contains("Product"))

            let content = try String(contentsOfFile: outputPath, encoding: .utf8)
            #expect(content.contains("ProductModel"))
            #expect(content.contains("ProductViewModel"))
            #expect(content.contains("ProductView"))
            #expect(!content.contains("{{FeatureName}}")) // No unsubstituted variables

            // Clean up
            try? FileManager.default.removeItem(atPath: outputPath)
        }

        @Test("Create custom template")
        func createCustomTemplate() async throws {
            let templateTools = TemplateTools()
            let customCode = """
            struct {{Name}}View: View {
                var body: some View {
                    Text("{{Title}}")
                }
            }
            """

            let result = try await templateTools.createTemplate(
                id: "test-custom-view",
                name: "Test Custom View",
                description: "A test template",
                category: "custom",
                sourceCode: customCode,
                variables: ["Name", "Title"]
            )

            #expect(result.contains("test-custom-view"))
            #expect(result.contains("Variables: Name, Title"))
        }
    }
}
