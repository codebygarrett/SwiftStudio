import Foundation

/// Manages asset catalog operations
public actor AssetTools {

    public init() {}

    // MARK: - Image Assets

    /// Add an image to asset catalog
    public func addImage(
        catalogPath: String,
        imageName: String,
        sourcePath: String,
        generateVariants: Bool
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let imageSetURL = catalogURL.appendingPathComponent("\(imageName).imageset")

        // Create imageset directory
        try FileManager.default.createDirectory(at: imageSetURL, withIntermediateDirectories: true)

        // Copy source image
        let sourceURL = URL(fileURLWithPath: sourcePath)
        let fileName = sourceURL.lastPathComponent
        let destURL = imageSetURL.appendingPathComponent(fileName)

        try FileManager.default.copyItem(at: sourceURL, to: destURL)

        // Create Contents.json
        var images: [[String: Any]] = []

        if generateVariants {
            // Assume source is 3x, generate entries for 1x, 2x, 3x
            images = [
                ["idiom": "universal", "scale": "1x"],
                ["idiom": "universal", "scale": "2x"],
                ["idiom": "universal", "filename": fileName, "scale": "3x"]
            ]
        } else {
            images = [
                ["idiom": "universal", "filename": fileName, "scale": "1x"]
            ]
        }

        let contents: [String: Any] = [
            "images": images,
            "info": ["author": "xcode", "version": 1]
        ]

        let contentsURL = imageSetURL.appendingPathComponent("Contents.json")
        let data = try JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
        try data.write(to: contentsURL)

        return """
        Added image '\(imageName)' to asset catalog
        - Location: \(imageSetURL.path)
        - Variants: \(generateVariants ? "1x, 2x, 3x (2x needs filling)" : "1x only")
        """
    }

    // MARK: - Color Assets

    /// Add a color set to asset catalog
    public func addColor(
        catalogPath: String,
        colorName: String,
        lightColor: String,
        darkColor: String?
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let colorSetURL = catalogURL.appendingPathComponent("\(colorName).colorset")

        // Create colorset directory
        try FileManager.default.createDirectory(at: colorSetURL, withIntermediateDirectories: true)

        // Parse colors
        let lightComponents = try parseColor(lightColor)
        let darkComponents = darkColor != nil ? try parseColor(darkColor!) : nil

        var colors: [[String: Any]] = []

        // Light color (or universal if no dark)
        var lightEntry: [String: Any] = [
            "idiom": "universal",
            "color": [
                "color-space": "srgb",
                "components": lightComponents
            ]
        ]
        if darkColor != nil {
            lightEntry["appearances"] = [["appearance": "luminosity", "value": "light"]]
        }
        colors.append(lightEntry)

        // Dark color if provided
        if let darkComps = darkComponents {
            colors.append([
                "idiom": "universal",
                "appearances": [["appearance": "luminosity", "value": "dark"]],
                "color": [
                    "color-space": "srgb",
                    "components": darkComps
                ]
            ])
        }

        let contents: [String: Any] = [
            "colors": colors,
            "info": ["author": "xcode", "version": 1]
        ]

        let contentsURL = colorSetURL.appendingPathComponent("Contents.json")
        let data = try JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
        try data.write(to: contentsURL)

        return """
        Added color '\(colorName)' to asset catalog
        - Light: \(lightColor)
        - Dark: \(darkColor ?? "same as light")
        """
    }

    // MARK: - Listing & Validation

    /// List assets in catalog
    public func listAssets(
        catalogPath: String,
        assetType: String?
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let contents = try FileManager.default.contentsOfDirectory(
            at: catalogURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        var result = "Assets in \(catalogPath):\n\n"

        var imagesets: [String] = []
        var colorsets: [String] = []
        var datasets: [String] = []
        var appiconsets: [String] = []

        for item in contents {
            let name = item.deletingPathExtension().lastPathComponent
            let ext = item.pathExtension

            switch ext {
            case "imageset":
                imagesets.append(name)
            case "colorset":
                colorsets.append(name)
            case "dataset":
                datasets.append(name)
            case "appiconset":
                appiconsets.append(name)
            default:
                break
            }
        }

        let shouldShow: (String) -> Bool = { type in
            assetType == nil || assetType?.lowercased() == type
        }

        if shouldShow("image") && !imagesets.isEmpty {
            result += "📷 Images (\(imagesets.count)):\n"
            for name in imagesets.sorted() {
                result += "  • \(name)\n"
            }
            result += "\n"
        }

        if shouldShow("color") && !colorsets.isEmpty {
            result += "🎨 Colors (\(colorsets.count)):\n"
            for name in colorsets.sorted() {
                result += "  • \(name)\n"
            }
            result += "\n"
        }

        if shouldShow("data") && !datasets.isEmpty {
            result += "📦 Data (\(datasets.count)):\n"
            for name in datasets.sorted() {
                result += "  • \(name)\n"
            }
            result += "\n"
        }

        if shouldShow("appicon") && !appiconsets.isEmpty {
            result += "🎯 App Icons (\(appiconsets.count)):\n"
            for name in appiconsets.sorted() {
                result += "  • \(name)\n"
            }
            result += "\n"
        }

        return result
    }

    /// Validate asset catalog
    public func validateAssets(catalogPath: String) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let contents = try FileManager.default.contentsOfDirectory(
            at: catalogURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        var issues: [String] = []
        var validCount = 0

        for item in contents {
            let ext = item.pathExtension
            guard ["imageset", "colorset", "appiconset"].contains(ext) else { continue }

            let contentsFile = item.appendingPathComponent("Contents.json")

            // Check Contents.json exists
            guard FileManager.default.fileExists(atPath: contentsFile.path) else {
                issues.append("❌ \(item.lastPathComponent): Missing Contents.json")
                continue
            }

            // Parse Contents.json
            guard let data = try? Data(contentsOf: contentsFile),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                issues.append("❌ \(item.lastPathComponent): Invalid Contents.json")
                continue
            }

            // Check for missing files in imagesets
            if ext == "imageset" {
                if let images = json["images"] as? [[String: Any]] {
                    for image in images {
                        if let filename = image["filename"] as? String {
                            let filePath = item.appendingPathComponent(filename)
                            if !FileManager.default.fileExists(atPath: filePath.path) {
                                let scale = image["scale"] as? String ?? "unknown"
                                issues.append("⚠️ \(item.lastPathComponent): Missing \(scale) image '\(filename)'")
                            }
                        }
                    }

                    // Check for missing scale variants
                    let scales = images.compactMap { $0["scale"] as? String }
                    let filledScales = images.filter { $0["filename"] != nil }.compactMap { $0["scale"] as? String }

                    if scales.contains("1x") && !filledScales.contains("1x") {
                        issues.append("⚠️ \(item.lastPathComponent): Missing 1x variant")
                    }
                    if scales.contains("2x") && !filledScales.contains("2x") {
                        issues.append("⚠️ \(item.lastPathComponent): Missing 2x variant")
                    }
                    if scales.contains("3x") && !filledScales.contains("3x") {
                        issues.append("⚠️ \(item.lastPathComponent): Missing 3x variant")
                    }
                }
            }

            validCount += 1
        }

        var result = "Asset Catalog Validation: \(catalogPath)\n\n"
        result += "✅ Valid assets: \(validCount)\n"

        if issues.isEmpty {
            result += "\nNo issues found!"
        } else {
            result += "⚠️ Issues found: \(issues.count)\n\n"
            for issue in issues {
                result += "\(issue)\n"
            }
        }

        return result
    }

    /// Export asset names as Swift constants
    public func exportConstants(
        catalogPath: String,
        outputPath: String
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let catalogName = catalogURL.deletingPathExtension().lastPathComponent
        let contents = try FileManager.default.contentsOfDirectory(
            at: catalogURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )

        var imageNames: [String] = []
        var colorNames: [String] = []

        for item in contents {
            let name = item.deletingPathExtension().lastPathComponent
            let ext = item.pathExtension

            switch ext {
            case "imageset":
                imageNames.append(name)
            case "colorset":
                colorNames.append(name)
            default:
                break
            }
        }

        var code = """
        import SwiftUI

        // MARK: - \(catalogName) Asset Constants
        // Auto-generated by SwiftStudio

        """

        if !imageNames.isEmpty {
            code += """

            extension Image {
                enum \(catalogName) {

            """
            for name in imageNames.sorted() {
                let propertyName = name.camelCased()
                code += "        static let \(propertyName) = Image(\"\(name)\")\n"
            }
            code += "    }\n}\n"
        }

        if !colorNames.isEmpty {
            code += """

            extension Color {
                enum \(catalogName) {

            """
            for name in colorNames.sorted() {
                let propertyName = name.camelCased()
                code += "        static let \(propertyName) = Color(\"\(name)\")\n"
            }
            code += "    }\n}\n"
        }

        let url = URL(fileURLWithPath: outputPath)
        try code.write(to: url, atomically: true, encoding: .utf8)

        return """
        Generated asset constants at: \(outputPath)
        - Images: \(imageNames.count)
        - Colors: \(colorNames.count)
        """
    }

    // MARK: - App Icon Generation

    /// Generate app icon set from a source image
    public func addAppIcon(
        catalogPath: String,
        sourcePath: String,
        iconName: String = "AppIcon"
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let iconSetURL = catalogURL.appendingPathComponent("\(iconName).appiconset")

        // Create appiconset directory
        try FileManager.default.createDirectory(at: iconSetURL, withIntermediateDirectories: true)

        // Copy source image
        let sourceURL = URL(fileURLWithPath: sourcePath)
        let sourceFileName = sourceURL.lastPathComponent
        let destURL = iconSetURL.appendingPathComponent(sourceFileName)

        if !FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.copyItem(at: sourceURL, to: destURL)
        }

        // Modern iOS app icon sizes (iOS 12+, single 1024x1024 source)
        let images: [[String: Any]] = [
            // iPhone
            ["filename": sourceFileName, "idiom": "iphone", "scale": "2x", "size": "20x20"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "3x", "size": "20x20"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "2x", "size": "29x29"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "3x", "size": "29x29"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "2x", "size": "40x40"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "3x", "size": "40x40"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "2x", "size": "60x60"],
            ["filename": sourceFileName, "idiom": "iphone", "scale": "3x", "size": "60x60"],
            // iPad
            ["filename": sourceFileName, "idiom": "ipad", "scale": "1x", "size": "20x20"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "2x", "size": "20x20"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "1x", "size": "29x29"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "2x", "size": "29x29"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "1x", "size": "40x40"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "2x", "size": "40x40"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "1x", "size": "76x76"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "2x", "size": "76x76"],
            ["filename": sourceFileName, "idiom": "ipad", "scale": "2x", "size": "83.5x83.5"],
            // App Store
            ["filename": sourceFileName, "idiom": "ios-marketing", "scale": "1x", "size": "1024x1024"],
            // Mac
            ["filename": sourceFileName, "idiom": "mac", "scale": "1x", "size": "16x16"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "2x", "size": "16x16"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "1x", "size": "32x32"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "2x", "size": "32x32"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "1x", "size": "128x128"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "2x", "size": "128x128"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "1x", "size": "256x256"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "2x", "size": "256x256"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "1x", "size": "512x512"],
            ["filename": sourceFileName, "idiom": "mac", "scale": "2x", "size": "512x512"],
        ]

        let contents: [String: Any] = [
            "images": images,
            "info": ["author": "xcode", "version": 1]
        ]

        let contentsURL = iconSetURL.appendingPathComponent("Contents.json")
        let data = try JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
        try data.write(to: contentsURL)

        return """
        Generated app icon set at: \(iconSetURL.path)
        - Source: \(sourceFileName)
        - Sizes: iPhone, iPad, Mac, App Store (1024x1024)
        Note: Using single asset mode. Xcode will resize as needed.
        For best results, provide a 1024x1024 PNG source image.
        """
    }

    /// Add an SF Symbol configuration to asset catalog
    public func addSymbol(
        catalogPath: String,
        symbolName: String,
        systemName: String,
        renderingMode: String = "template",
        colors: [String]? = nil
    ) async throws -> String {
        let catalogURL = URL(fileURLWithPath: catalogPath)
        let symbolSetURL = catalogURL.appendingPathComponent("\(symbolName).symbolset")

        // Create symbolset directory
        try FileManager.default.createDirectory(at: symbolSetURL, withIntermediateDirectories: true)

        var symbolConfig: [String: Any] = [
            "rendering-intent": renderingMode
        ]

        if let colors = colors, !colors.isEmpty {
            // For multicolor or hierarchical rendering
            symbolConfig["color-configuration"] = colors.map { ["color": $0] }
        }

        let contents: [String: Any] = [
            "info": ["author": "xcode", "version": 1],
            "symbols": [
                [
                    "idiom": "universal",
                    "symbol": systemName
                ]
            ]
        ]

        let contentsURL = symbolSetURL.appendingPathComponent("Contents.json")
        let data = try JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
        try data.write(to: contentsURL)

        return """
        Added symbol '\(symbolName)' to asset catalog
        - System name: \(systemName)
        - Rendering mode: \(renderingMode)
        """
    }

    // MARK: - Private Helpers

    private func parseColor(_ hex: String) throws -> [String: Any] {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)

        let r, g, b, a: Double

        switch hexSanitized.count {
        case 6: // RGB
            r = Double((rgb & 0xFF0000) >> 16) / 255.0
            g = Double((rgb & 0x00FF00) >> 8) / 255.0
            b = Double(rgb & 0x0000FF) / 255.0
            a = 1.0
        case 8: // RGBA
            r = Double((rgb & 0xFF000000) >> 24) / 255.0
            g = Double((rgb & 0x00FF0000) >> 16) / 255.0
            b = Double((rgb & 0x0000FF00) >> 8) / 255.0
            a = Double(rgb & 0x000000FF) / 255.0
        default:
            throw SwiftStudioError.invalidArgument("Invalid color format. Use #RRGGBB or #RRGGBBAA")
        }

        return [
            "red": String(format: "%.3f", r),
            "green": String(format: "%.3f", g),
            "blue": String(format: "%.3f", b),
            "alpha": String(format: "%.3f", a)
        ]
    }
}

// MARK: - String Extension

extension String {
    func camelCased() -> String {
        let parts = self.components(separatedBy: CharacterSet.alphanumerics.inverted)
        guard let first = parts.first?.lowercased() else { return self }

        let rest = parts.dropFirst().map { $0.capitalized }
        return ([first] + rest).joined()
    }
}
