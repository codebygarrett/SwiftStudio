# SwiftStudio MCP

Native Apple development MCP server focused on **code generation, project manipulation, and developer intelligence** for macOS and iOS development.

## Overview

SwiftStudio complements [XcodeBuildMCP](https://github.com/nickcranium/xcodebuildmcp) (build/run/debug) by providing the studio tooling AI agents need to write quality native code.

| MCP Server | Focus |
|------------|-------|
| **XcodeBuildMCP** | Build, test, debug, simulator control |
| **SwiftStudio** | Code generation, project manipulation, assets, metadata |

## Installation

### Claude Code

```bash
claude mcp add swift-studio -- /path/to/SwiftStudio
```

### Manual Configuration

Add to your MCP settings:

```json
{
  "mcpServers": {
    "swift-studio": {
      "command": "/path/to/SwiftStudio",
      "args": []
    }
  }
}
```

## Building

```bash
swift build -c release
```

The executable will be at `.build/release/SwiftStudio`.

## Tools

### Project Manipulation (8 tools)

| Tool | Description |
|------|-------------|
| `project_add_file` | Add Swift/resource file to target |
| `project_remove_file` | Remove file from project |
| `project_add_target` | Add app extension, widget, test target |
| `project_list_targets` | List targets with configurations |
| `project_get_structure` | Return project file tree |
| `project_add_framework` | Link framework to target |
| `project_set_build_setting` | Modify build settings |
| `project_add_capability` | Enable entitlements (push, iCloud, etc.) |

### Code Generation (12 tools)

| Tool | Description |
|------|-------------|
| `generate_swiftui_view` | SwiftUI view with optional ViewModel |
| `generate_viewmodel` | Observable/ObservableObject class |
| `generate_swiftdata_model` | @Model class with relationships |
| `generate_coredata_entity` | NSManagedObject subclass |
| `generate_api_client` | Async/await network client |
| `generate_protocol` | Protocol with default extension |
| `generate_extension` | Swift extension with methods |
| `generate_test_file` | XCTest or Swift Testing scaffold |
| `generate_widget` | WidgetKit timeline + views |
| `generate_app_intent` | AppIntent for Shortcuts/Siri |
| `generate_accessibility` | SwiftUI accessibility helpers |

### Templates (4 tools)

| Tool | Description |
|------|-------------|
| `template_list` | List available code templates |
| `template_apply` | Generate from template with variables |
| `template_create` | Save code as reusable template |
| `snippet_search` | Search templates by functionality |

**Built-in Templates:**
- `swiftui-list-detail` - Master-detail navigation pattern
- `mvvm-feature` - Complete MVVM module (View, ViewModel, Model, Service)
- `async-repository` - Repository with caching and error handling
- `coordinator-pattern` - Type-safe navigation coordinator
- `form-validation` - SwiftUI form with field validation

### Plist & Metadata (6 tools)

| Tool | Description |
|------|-------------|
| `plist_get` | Read plist value |
| `plist_set` | Write plist value |
| `plist_add_url_scheme` | Register URL scheme |
| `plist_add_usage_description` | Add privacy string |
| `version_get` | Read current versions |
| `version_bump` | Increment version/build |

### Asset Management (7 tools)

| Tool | Description |
|------|-------------|
| `assets_add_image` | Add image with 1x/2x/3x variants |
| `assets_add_color` | Add color set (light/dark) |
| `assets_add_app_icon` | Generate app icon set from 1024x1024 source |
| `assets_add_symbol` | Add SF Symbol configuration |
| `assets_list` | List catalog contents |
| `assets_validate` | Check for missing variants |
| `assets_export_constants` | Generate Swift constants |

### Localization (6 tools)

| Tool | Description |
|------|-------------|
| `strings_add_key` | Add localization key to .xcstrings |
| `strings_update_translation` | Update translation for a language |
| `strings_list_untranslated` | Find missing translations |
| `strings_extract_from_code` | Scan Swift files for localizable strings |
| `strings_export_xliff` | Export to XLIFF for translation |
| `strings_import_xliff` | Import translations from XLIFF |

### Code Quality (6 tools)

| Tool | Description |
|------|-------------|
| `lint_check` | Run SwiftLint on source files |
| `format_code` | Format code using swift-format |
| `organize_imports` | Sort and deduplicate imports |
| `modernize_syntax` | Update to modern Swift patterns |
| `check_concurrency` | Validate Swift 6 concurrency safety |
| `suggest_refactor` | Suggest refactoring opportunities |

### Documentation (5 tools)

| Tool | Description |
|------|-------------|
| `docs_generate_header` | Generate doc comment for function/type |
| `docs_validate` | Check documentation coverage |
| `docs_generate_readme` | Create README from public API |
| `docs_extract_api` | Extract public API documentation |
| `docs_generate_changelog` | Generate changelog from git history |

### Workspace Management (5 tools)

| Tool | Description |
|------|-------------|
| `workspace_list_projects` | List all projects in a workspace |
| `workspace_add_project` | Add a project to a workspace |
| `workspace_remove_project` | Remove a project from workspace |
| `workspace_create` | Create a new workspace with projects |
| `workspace_get_structure` | Get workspace structure |

### Swift Package (7 tools)

| Tool | Description |
|------|-------------|
| `package_info` | Get Swift package information |
| `package_list_dependencies` | List package dependencies |
| `package_add_dependency` | Add dependency to Package.swift |
| `package_remove_dependency` | Remove dependency from Package.swift |
| `package_add_target` | Add target to Package.swift |
| `package_update_tools_version` | Update swift-tools-version |
| `package_resolve` | Resolve or update dependencies |

### XCConfig (6 tools)

| Tool | Description |
|------|-------------|
| `xcconfig_create` | Create new xcconfig file |
| `xcconfig_read` | Read and parse xcconfig |
| `xcconfig_get_setting` | Get specific build setting |
| `xcconfig_set_setting` | Set build setting value |
| `xcconfig_generate` | Generate from template (debug/release/shared) |
| `xcconfig_validate` | Validate xcconfig syntax |

### CI/CD (5 tools)

| Tool | Description |
|------|-------------|
| `cicd_github_actions` | Generate GitHub Actions workflow |
| `cicd_xcode_cloud` | Generate Xcode Cloud configuration |
| `cicd_fastlane` | Generate Fastlane configuration |
| `cicd_makefile` | Generate Makefile for dev tasks |
| `cicd_gitlab` | Generate GitLab CI configuration |

## Example Workflow

```
User: "Add a profile widget to my app"

Claude orchestrates:
1. SwiftStudio: generate_widget(name: "ProfileWidget", ...)
2. SwiftStudio: project_add_file(filePath: "ProfileWidget.swift", ...)
3. SwiftStudio: project_add_target(targetType: "widget", ...)
4. SwiftStudio: assets_add_image(name: "widget-background", ...)
5. XcodeBuildMCP: build_sim(scheme: "ProfileWidgetExtension")
6. XcodeBuildMCP: build_run_sim() → verify in simulator
```

## Technology Stack

- **Foundation**: [SwiftMCP](https://github.com/Cocoanetics/SwiftMCP) (Cocoanetics)
- **Project Manipulation**: [XcodeProj](https://github.com/tuist/xcodeproj) (Tuist)
- **Code Generation**: [swift-syntax](https://github.com/swiftlang/swift-syntax)
- **Platform**: macOS 14+, Swift 6.0+

## Development

### Running Tests

```bash
swift test
```

### Project Structure

```
SwiftStudio/
├── Package.swift
├── Sources/
│   ├── SwiftStudio/              # Main executable
│   │   └── main.swift
│   └── SwiftStudioCore/          # Core library
│       ├── SwiftStudioServer.swift
│       ├── Tools/
│       │   ├── ProjectTools.swift
│       │   ├── CodeGenerator.swift
│       │   ├── PlistTools.swift
│       │   ├── AssetTools.swift
│       │   ├── LocalizationTools.swift
│       │   ├── TemplateTools.swift
│       │   ├── QualityTools.swift
│       │   ├── DocumentationTools.swift
│       │   ├── WorkspaceTools.swift
│       │   ├── PackageTools.swift
│       │   ├── XCConfigTools.swift
│       │   └── CICDTools.swift
│       └── Models/
│           └── SwiftStudioError.swift
└── Tests/
    └── SwiftStudioTests/
```

## License

MIT

## Contributing

PRs welcome. Please follow Swift API Design Guidelines.
