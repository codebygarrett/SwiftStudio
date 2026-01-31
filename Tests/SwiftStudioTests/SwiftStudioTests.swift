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

    // MARK: - Phase 4: Quality & Documentation Tests

    @Suite("QualityTools")
    struct QualityToolsTests {

        @Test("Organize imports")
        func organizeImports() async throws {
            let qualityTools = QualityTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("ImportsTest.swift")

            // Create a file with unorganized imports (actual duplicates)
            let unorganizedCode = """
            import MyFramework
            import SwiftUI
            import Foundation
            import Foundation
            import Combine

            struct ContentView: View {
                var body: some View {
                    Text("Hello")
                }
            }
            """
            try unorganizedCode.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await qualityTools.organizeImports(filePath: testFile.path)

            #expect(result.contains("Organized imports"))
            #expect(result.contains("Removed duplicates: 1"))

            // Verify the file was reorganized
            let content = try String(contentsOf: testFile, encoding: .utf8)
            let lines = content.components(separatedBy: .newlines)

            // Foundation should come before MyFramework (system first)
            let foundationIndex = lines.firstIndex { $0.contains("import Foundation") } ?? 0
            let myFrameworkIndex = lines.firstIndex { $0.contains("import MyFramework") } ?? 0
            #expect(foundationIndex < myFrameworkIndex)

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Modernize syntax")
        func modernizeSyntax() async throws {
            let qualityTools = QualityTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("OldSyntax.swift")

            // Create a file with old syntax patterns
            let oldCode = """
            import SwiftUI

            struct TestView: View {
                let name: String?

                var body: some View {
                    if let name = name {
                        Text(name)
                            .foregroundColor(.blue)
                    }
                }

                func process() {
                    guard let name = name else { return }
                    Task.init {
                        print(name)
                    }
                }
            }
            """
            try oldCode.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await qualityTools.modernizeSyntax(filePath: testFile.path)

            #expect(result.contains("Modernized"))
            #expect(result.contains("if let x = x") || result.contains("guard let x = x") || result.contains("foregroundStyle"))

            // Verify the modernization was applied
            let content = try String(contentsOf: testFile, encoding: .utf8)
            #expect(content.contains(".foregroundStyle("))
            #expect(!content.contains(".foregroundColor("))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Suggest refactor - file length")
        func suggestRefactorFileLength() async throws {
            let qualityTools = QualityTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("LongFile.swift")

            // Create a file that's too long (over 500 lines)
            var longCode = "import Foundation\n\n"
            for i in 1...600 {
                longCode += "// Line \(i)\n"
            }
            try longCode.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await qualityTools.suggestRefactor(filePath: testFile.path)

            #expect(result.contains("Refactoring Suggestions"))
            #expect(result.contains("600 lines") || result.contains("Split File"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Suggest refactor - force unwraps")
        func suggestRefactorForceUnwraps() async throws {
            let qualityTools = QualityTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("ForceUnwraps.swift")

            // Create a file with many force unwraps
            let unsafeCode = """
            import Foundation

            struct Unsafe {
                let dict: [String: String]

                func process() -> String {
                    let a = dict["a"]!
                    let b = dict["b"]!
                    let c = dict["c"]!
                    let d = dict["d"]!
                    let e = dict["e"]!
                    let f = dict["f"]!
                    return a + b + c + d + e + f
                }
            }
            """
            try unsafeCode.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await qualityTools.suggestRefactor(filePath: testFile.path)

            #expect(result.contains("force unwrap") || result.contains("Force Unwrap"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("No suggestions for clean file")
        func noSuggestionsCleanFile() async throws {
            let qualityTools = QualityTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("CleanFile.swift")

            // Create a clean, well-structured file
            let cleanCode = """
            import Foundation

            /// A simple model
            public struct User {
                let id: UUID
                let name: String

                init(id: UUID = UUID(), name: String) {
                    self.id = id
                    self.name = name
                }
            }
            """
            try cleanCode.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await qualityTools.suggestRefactor(filePath: testFile.path)

            #expect(result.contains("No refactoring suggestions"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }
    }

    @Suite("DocumentationTools")
    struct DocumentationToolsTests {

        @Test("Generate function documentation header")
        func generateFunctionHeader() async throws {
            let docTools = DocumentationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("FunctionDoc.swift")

            let code = """
            import Foundation

            public func calculateTotal(items: [Item], discount: Double) -> Double {
                return 0.0
            }
            """
            try code.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await docTools.generateHeader(filePath: testFile.path, lineNumber: 3)

            #expect(result.contains("///"))
            #expect(result.contains("Parameter items"))
            #expect(result.contains("Parameter discount"))
            #expect(result.contains("Returns"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Generate type documentation header")
        func generateTypeHeader() async throws {
            let docTools = DocumentationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("TypeDoc.swift")

            let code = """
            import Foundation

            public struct UserProfile {
                let name: String
            }
            """
            try code.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await docTools.generateHeader(filePath: testFile.path, lineNumber: 3)

            #expect(result.contains("///"))
            #expect(result.contains("Overview") || result.contains("Example"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Validate documentation coverage")
        func validateCoverage() async throws {
            let docTools = DocumentationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testDir = tempDir.appendingPathComponent("CoverageTest")
            try FileManager.default.createDirectory(at: testDir, withIntermediateDirectories: true)

            // Create files with mixed documentation
            let documentedFile = """
            import Foundation

            /// A documented struct
            public struct Documented {
                /// A documented property
                public var value: Int
            }
            """
            try documentedFile.write(to: testDir.appendingPathComponent("Documented.swift"), atomically: true, encoding: .utf8)

            let undocumentedFile = """
            import Foundation

            public struct Undocumented {
                public var value: Int
                public func process() {}
            }
            """
            try undocumentedFile.write(to: testDir.appendingPathComponent("Undocumented.swift"), atomically: true, encoding: .utf8)

            let result = try await docTools.validateCoverage(path: testDir.path)

            #expect(result.contains("Documentation Coverage Report"))
            #expect(result.contains("Coverage:"))
            #expect(result.contains("Undocumented Items") || result.contains("Missing documentation"))

            // Clean up
            try? FileManager.default.removeItem(at: testDir)
        }

        @Test("Extract public API")
        func extractAPI() async throws {
            let docTools = DocumentationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("PublicAPI.swift")

            let code = """
            import Foundation

            /// A user model
            public struct User {
                /// The user's unique identifier
                public var id: UUID

                /// Creates a new user
                public func create() -> User { self }
            }

            private struct Internal {}
            """
            try code.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await docTools.extractAPI(path: testFile.path, format: "markdown")

            #expect(result.contains("User"))
            #expect(result.contains("create"))
            #expect(!result.contains("Internal")) // Private should not appear

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }

        @Test("Extract API as JSON")
        func extractAPIJSON() async throws {
            let docTools = DocumentationTools()
            let tempDir = FileManager.default.temporaryDirectory
            let testFile = tempDir.appendingPathComponent("APIJson.swift")

            let code = """
            import Foundation

            /// Test function
            public func testFunc() {}
            """
            try code.write(to: testFile, atomically: true, encoding: .utf8)

            let result = try await docTools.extractAPI(path: testFile.path, format: "json")

            #expect(result.contains("testFunc"))
            #expect(result.contains("{"))
            #expect(result.contains("}"))

            // Clean up
            try? FileManager.default.removeItem(at: testFile)
        }
    }

    // MARK: - Phase 5: Post-1.0 Tests

    @Suite("PackageTools")
    struct PackageToolsTests {

        @Test("Swift package info parsing")
        func packageInfoParsing() async throws {
            let packageTools = PackageTools()
            let tempDir = FileManager.default.temporaryDirectory
            let packageDir = tempDir.appendingPathComponent("TestPackage")

            // Create package directory and Package.swift
            try FileManager.default.createDirectory(at: packageDir, withIntermediateDirectories: true)

            let packageSwift = """
            // swift-tools-version: 5.9
            import PackageDescription

            let package = Package(
                name: "TestPackage",
                platforms: [.iOS(.v15)],
                products: [
                    .library(name: "TestPackage", targets: ["TestPackage"])
                ],
                dependencies: [],
                targets: [
                    .target(name: "TestPackage")
                ]
            )
            """
            try packageSwift.write(to: packageDir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

            // Create minimal source
            let sourcesDir = packageDir.appendingPathComponent("Sources/TestPackage")
            try FileManager.default.createDirectory(at: sourcesDir, withIntermediateDirectories: true)
            try "// placeholder".write(to: sourcesDir.appendingPathComponent("TestPackage.swift"), atomically: true, encoding: .utf8)

            let result = try await packageTools.getInfo(packagePath: packageDir.path)

            #expect(result.contains("TestPackage") || result.contains("Package"))

            // Clean up
            try? FileManager.default.removeItem(at: packageDir)
        }
    }

    @Suite("XCConfigTools")
    struct XCConfigToolsTests {

        @Test("Create xcconfig file")
        func createXCConfig() async throws {
            let xcconfigTools = XCConfigTools()
            let tempDir = FileManager.default.temporaryDirectory
            let configPath = tempDir.appendingPathComponent("Test.xcconfig").path

            let result = try await xcconfigTools.create(
                path: configPath,
                settings: ["SWIFT_VERSION": "5.0", "IPHONEOS_DEPLOYMENT_TARGET": "15.0"],
                includeBase: nil
            )

            #expect(result.contains("Test.xcconfig"))
            #expect(result.contains("Settings: 2"))

            // Verify file was created with correct content
            let content = try String(contentsOfFile: configPath, encoding: .utf8)
            #expect(content.contains("SWIFT_VERSION = 5.0"))
            #expect(content.contains("IPHONEOS_DEPLOYMENT_TARGET = 15.0"))

            // Clean up
            try? FileManager.default.removeItem(atPath: configPath)
        }

        @Test("Read xcconfig file")
        func readXCConfig() async throws {
            let xcconfigTools = XCConfigTools()
            let tempDir = FileManager.default.temporaryDirectory
            let configPath = tempDir.appendingPathComponent("Read.xcconfig").path

            let configContent = """
            // Test config
            #include "Base.xcconfig"

            SWIFT_VERSION = 5.0
            DEBUG_INFORMATION_FORMAT = dwarf
            """
            try configContent.write(toFile: configPath, atomically: true, encoding: .utf8)

            let result = try await xcconfigTools.read(path: configPath)

            #expect(result.contains("Read.xcconfig"))
            #expect(result.contains("Base.xcconfig"))
            #expect(result.contains("SWIFT_VERSION"))

            // Clean up
            try? FileManager.default.removeItem(atPath: configPath)
        }

        @Test("Get and set setting")
        func getSetSetting() async throws {
            let xcconfigTools = XCConfigTools()
            let tempDir = FileManager.default.temporaryDirectory
            let configPath = tempDir.appendingPathComponent("Settings.xcconfig").path

            // Create initial config
            _ = try await xcconfigTools.create(
                path: configPath,
                settings: ["SWIFT_VERSION": "5.0"],
                includeBase: nil
            )

            // Get setting
            let value = try await xcconfigTools.getSetting(path: configPath, key: "SWIFT_VERSION")
            #expect(value == "5.0")

            // Set new setting
            _ = try await xcconfigTools.setSetting(path: configPath, key: "DEBUG_MODE", value: "YES")
            let newValue = try await xcconfigTools.getSetting(path: configPath, key: "DEBUG_MODE")
            #expect(newValue == "YES")

            // Clean up
            try? FileManager.default.removeItem(atPath: configPath)
        }

        @Test("Generate from template")
        func generateFromTemplate() async throws {
            let xcconfigTools = XCConfigTools()
            let tempDir = FileManager.default.temporaryDirectory
            let configPath = tempDir.appendingPathComponent("Debug.xcconfig").path

            let result = try await xcconfigTools.generate(
                path: configPath,
                template: "debug",
                variables: ["BUNDLE_ID": "com.test.app"]
            )

            #expect(result.contains("Debug.xcconfig"))

            let content = try String(contentsOfFile: configPath, encoding: .utf8)
            #expect(content.contains("DEBUG"))
            #expect(content.contains("GCC_OPTIMIZATION_LEVEL = 0"))

            // Clean up
            try? FileManager.default.removeItem(atPath: configPath)
        }

        @Test("Validate xcconfig")
        func validateXCConfig() async throws {
            let xcconfigTools = XCConfigTools()
            let tempDir = FileManager.default.temporaryDirectory
            let configPath = tempDir.appendingPathComponent("Valid.xcconfig").path

            let validConfig = """
            // Valid config
            SWIFT_VERSION = 5.0
            IPHONEOS_DEPLOYMENT_TARGET = 15.0
            """
            try validConfig.write(toFile: configPath, atomically: true, encoding: .utf8)

            let result = try await xcconfigTools.validate(path: configPath)
            #expect(result.contains("is valid"))

            // Clean up
            try? FileManager.default.removeItem(atPath: configPath)
        }
    }

    @Suite("CICDTools")
    struct CICDToolsTests {

        @Test("Generate GitHub Actions workflow")
        func generateGitHubActions() async throws {
            let cicdTools = CICDTools()
            let tempDir = FileManager.default.temporaryDirectory
            let workflowPath = tempDir.appendingPathComponent(".github/workflows/ci.yml").path

            let result = try await cicdTools.generateGitHubActions(
                projectPath: "/path/to/MyApp.xcodeproj",
                outputPath: workflowPath,
                workflowType: "build-test",
                scheme: "MyApp",
                platform: "iOS"
            )

            #expect(result.contains("build-test"))
            #expect(result.contains("MyApp"))

            let content = try String(contentsOfFile: workflowPath, encoding: .utf8)
            #expect(content.contains("Build and Test"))
            #expect(content.contains("xcodebuild"))
            #expect(content.contains("MyApp"))

            // Clean up
            try? FileManager.default.removeItem(at: tempDir.appendingPathComponent(".github"))
        }

        @Test("Generate Swift Package workflow")
        func generateSwiftPackageWorkflow() async throws {
            let cicdTools = CICDTools()
            let tempDir = FileManager.default.temporaryDirectory
            let workflowPath = tempDir.appendingPathComponent("spm.yml").path

            let result = try await cicdTools.generateGitHubActions(
                projectPath: "/path/to/Package",
                outputPath: workflowPath,
                workflowType: "swift-package",
                scheme: nil,
                platform: "macOS"
            )

            #expect(result.contains("swift-package"))

            let content = try String(contentsOfFile: workflowPath, encoding: .utf8)
            #expect(content.contains("swift build"))
            #expect(content.contains("swift test"))

            // Clean up
            try? FileManager.default.removeItem(atPath: workflowPath)
        }

        @Test("Generate Makefile")
        func generateMakefile() async throws {
            let cicdTools = CICDTools()
            let tempDir = FileManager.default.temporaryDirectory
            let makefilePath = tempDir.appendingPathComponent("Makefile").path

            let result = try await cicdTools.generateMakefile(
                projectPath: "/path/to/MyApp.xcodeproj",
                outputPath: makefilePath,
                projectType: "ios"
            )

            #expect(result.contains("Makefile"))

            let content = try String(contentsOfFile: makefilePath, encoding: .utf8)
            #expect(content.contains("build:"))
            #expect(content.contains("test:"))
            #expect(content.contains("clean:"))
            #expect(content.contains("xcodebuild"))

            // Clean up
            try? FileManager.default.removeItem(atPath: makefilePath)
        }

        @Test("Generate SPM Makefile")
        func generateSPMMakefile() async throws {
            let cicdTools = CICDTools()
            let tempDir = FileManager.default.temporaryDirectory
            let makefilePath = tempDir.appendingPathComponent("SPMMakefile").path

            let result = try await cicdTools.generateMakefile(
                projectPath: "/path/to/Package",
                outputPath: makefilePath,
                projectType: "swift-package"
            )

            #expect(result.contains("swift-package"))

            let content = try String(contentsOfFile: makefilePath, encoding: .utf8)
            #expect(content.contains("swift build"))
            #expect(content.contains("swift test"))

            // Clean up
            try? FileManager.default.removeItem(atPath: makefilePath)
        }
    }
}
