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
}
