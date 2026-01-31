import Foundation

/// Tools for generating CI/CD configurations
public actor CICDTools {

    public init() {}

    // MARK: - GitHub Actions

    /// Generate GitHub Actions workflow
    public func generateGitHubActions(
        projectPath: String,
        outputPath: String,
        workflowType: String = "build-test",
        scheme: String? = nil,
        platform: String = "iOS"
    ) async throws -> String {
        let projectName = URL(fileURLWithPath: projectPath).deletingPathExtension().lastPathComponent
        let schemeName = scheme ?? projectName

        let content: String
        switch workflowType.lowercased() {
        case "build-test":
            content = generateBuildTestWorkflow(
                projectName: projectName,
                scheme: schemeName,
                platform: platform
            )
        case "release":
            content = generateReleaseWorkflow(
                projectName: projectName,
                scheme: schemeName,
                platform: platform
            )
        case "pr":
            content = generatePRWorkflow(
                projectName: projectName,
                scheme: schemeName,
                platform: platform
            )
        case "swift-package":
            content = generateSwiftPackageWorkflow()
        default:
            throw SwiftStudioError.invalidArgument("Unknown workflow type: \(workflowType). Available: build-test, release, pr, swift-package")
        }

        // Create .github/workflows directory if needed
        let workflowDir = URL(fileURLWithPath: outputPath).deletingLastPathComponent()
        try FileManager.default.createDirectory(at: workflowDir, withIntermediateDirectories: true)

        try content.write(toFile: outputPath, atomically: true, encoding: .utf8)

        return """
        Generated GitHub Actions workflow:
        - Type: \(workflowType)
        - Path: \(outputPath)
        - Scheme: \(schemeName)
        - Platform: \(platform)
        """
    }

    // MARK: - Xcode Cloud

    /// Generate Xcode Cloud workflow configuration
    public func generateXcodeCloud(
        projectPath: String,
        outputPath: String,
        workflowName: String = "CI",
        actions: [String] = ["build", "test"]
    ) async throws -> String {
        let projectName = URL(fileURLWithPath: projectPath).deletingPathExtension().lastPathComponent

        let content = generateXcodeCloudConfig(
            projectName: projectName,
            workflowName: workflowName,
            actions: actions
        )

        try content.write(toFile: outputPath, atomically: true, encoding: .utf8)

        return """
        Generated Xcode Cloud configuration:
        - Workflow: \(workflowName)
        - Actions: \(actions.joined(separator: ", "))
        - Path: \(outputPath)

        Note: Configure this workflow in Xcode > Product > Xcode Cloud > Create Workflow
        """
    }

    // MARK: - Fastlane

    /// Generate Fastlane configuration
    public func generateFastlane(
        projectPath: String,
        outputDir: String,
        lanes: [String] = ["test", "beta", "release"]
    ) async throws -> String {
        let projectName = URL(fileURLWithPath: projectPath).deletingPathExtension().lastPathComponent

        // Create fastlane directory
        let fastlaneDir = URL(fileURLWithPath: outputDir)
        try FileManager.default.createDirectory(at: fastlaneDir, withIntermediateDirectories: true)

        // Generate Fastfile
        let fastfile = generateFastfile(projectName: projectName, lanes: lanes)
        let fastfilePath = fastlaneDir.appendingPathComponent("Fastfile")
        try fastfile.write(to: fastfilePath, atomically: true, encoding: .utf8)

        // Generate Appfile
        let appfile = generateAppfile()
        let appfilePath = fastlaneDir.appendingPathComponent("Appfile")
        try appfile.write(to: appfilePath, atomically: true, encoding: .utf8)

        // Generate Matchfile if release lane included
        if lanes.contains("release") || lanes.contains("beta") {
            let matchfile = generateMatchfile()
            let matchfilePath = fastlaneDir.appendingPathComponent("Matchfile")
            try matchfile.write(to: matchfilePath, atomically: true, encoding: .utf8)
        }

        return """
        Generated Fastlane configuration:
        - Directory: \(outputDir)
        - Files created:
          - Fastfile (lanes: \(lanes.joined(separator: ", ")))
          - Appfile
        \(lanes.contains("release") || lanes.contains("beta") ? "  - Matchfile" : "")

        Next steps:
        1. Update Appfile with your Apple ID and team info
        2. Run 'fastlane init' to complete setup
        3. Configure match for code signing (if using beta/release lanes)
        """
    }

    // MARK: - Makefile

    /// Generate Makefile for common development tasks
    public func generateMakefile(
        projectPath: String,
        outputPath: String,
        projectType: String = "ios"
    ) async throws -> String {
        let projectName = URL(fileURLWithPath: projectPath).deletingPathExtension().lastPathComponent

        let content: String
        switch projectType.lowercased() {
        case "ios", "macos":
            content = generateXcodeMakefile(projectName: projectName, projectType: projectType)
        case "swift-package", "spm":
            content = generateSPMMakefile()
        default:
            throw SwiftStudioError.invalidArgument("Unknown project type: \(projectType). Available: ios, macos, swift-package")
        }

        try content.write(toFile: outputPath, atomically: true, encoding: .utf8)

        return """
        Generated Makefile:
        - Type: \(projectType)
        - Path: \(outputPath)

        Available targets: make help
        """
    }

    // MARK: - GitLab CI

    /// Generate GitLab CI configuration
    public func generateGitLabCI(
        projectPath: String,
        outputPath: String,
        projectType: String = "ios"
    ) async throws -> String {
        let projectName = URL(fileURLWithPath: projectPath).deletingPathExtension().lastPathComponent

        let content = generateGitLabCIConfig(projectName: projectName, projectType: projectType)

        try content.write(toFile: outputPath, atomically: true, encoding: .utf8)

        return """
        Generated GitLab CI configuration:
        - Path: \(outputPath)
        - Project: \(projectName)

        Note: Requires macOS runner with Xcode installed
        """
    }

    // MARK: - Private Generators

    private func generateBuildTestWorkflow(projectName: String, scheme: String, platform: String) -> String {
        let destination = platform.lowercased() == "macos"
            ? "platform=macOS"
            : "platform=iOS Simulator,name=iPhone 15 Pro"

        return """
        name: Build and Test

        on:
          push:
            branches: [ main, develop ]
          pull_request:
            branches: [ main ]

        jobs:
          build:
            runs-on: macos-14

            steps:
            - uses: actions/checkout@v4

            - name: Select Xcode
              run: sudo xcode-select -s /Applications/Xcode_15.2.app

            - name: Show Xcode version
              run: xcodebuild -version

            - name: Build
              run: |
                xcodebuild build \\
                  -scheme "\(scheme)" \\
                  -destination "\(destination)" \\
                  -configuration Debug \\
                  CODE_SIGNING_ALLOWED=NO

            - name: Test
              run: |
                xcodebuild test \\
                  -scheme "\(scheme)" \\
                  -destination "\(destination)" \\
                  -configuration Debug \\
                  CODE_SIGNING_ALLOWED=NO \\
                  -resultBundlePath TestResults.xcresult

            - name: Upload Test Results
              uses: actions/upload-artifact@v4
              if: always()
              with:
                name: test-results
                path: TestResults.xcresult

        """
    }

    private func generateReleaseWorkflow(projectName: String, scheme: String, platform: String) -> String {
        return """
        name: Release

        on:
          push:
            tags:
              - 'v*'

        jobs:
          release:
            runs-on: macos-14

            steps:
            - uses: actions/checkout@v4

            - name: Select Xcode
              run: sudo xcode-select -s /Applications/Xcode_15.2.app

            - name: Install certificates
              env:
                BUILD_CERTIFICATE_BASE64: ${{ secrets.BUILD_CERTIFICATE_BASE64 }}
                P12_PASSWORD: ${{ secrets.P12_PASSWORD }}
                BUILD_PROVISION_PROFILE_BASE64: ${{ secrets.BUILD_PROVISION_PROFILE_BASE64 }}
                KEYCHAIN_PASSWORD: ${{ secrets.KEYCHAIN_PASSWORD }}
              run: |
                CERTIFICATE_PATH=$RUNNER_TEMP/build_certificate.p12
                PP_PATH=$RUNNER_TEMP/build_pp.mobileprovision
                KEYCHAIN_PATH=$RUNNER_TEMP/app-signing.keychain-db

                echo -n "$BUILD_CERTIFICATE_BASE64" | base64 --decode -o $CERTIFICATE_PATH
                echo -n "$BUILD_PROVISION_PROFILE_BASE64" | base64 --decode -o $PP_PATH

                security create-keychain -p "$KEYCHAIN_PASSWORD" $KEYCHAIN_PATH
                security set-keychain-settings -lut 21600 $KEYCHAIN_PATH
                security unlock-keychain -p "$KEYCHAIN_PASSWORD" $KEYCHAIN_PATH

                security import $CERTIFICATE_PATH -P "$P12_PASSWORD" -A -t cert -f pkcs12 -k $KEYCHAIN_PATH
                security list-keychain -d user -s $KEYCHAIN_PATH

                mkdir -p ~/Library/MobileDevice/Provisioning\\ Profiles
                cp $PP_PATH ~/Library/MobileDevice/Provisioning\\ Profiles

            - name: Build Archive
              run: |
                xcodebuild archive \\
                  -scheme "\(scheme)" \\
                  -archivePath $RUNNER_TEMP/\(projectName).xcarchive \\
                  -configuration Release

            - name: Export IPA
              run: |
                xcodebuild -exportArchive \\
                  -archivePath $RUNNER_TEMP/\(projectName).xcarchive \\
                  -exportOptionsPlist ExportOptions.plist \\
                  -exportPath $RUNNER_TEMP/export

            - name: Upload to App Store Connect
              env:
                APP_STORE_CONNECT_API_KEY: ${{ secrets.APP_STORE_CONNECT_API_KEY }}
              run: |
                xcrun altool --upload-app \\
                  -f $RUNNER_TEMP/export/*.ipa \\
                  --type ios \\
                  --apiKey $APP_STORE_CONNECT_API_KEY

        """
    }

    private func generatePRWorkflow(projectName: String, scheme: String, platform: String) -> String {
        let destination = platform.lowercased() == "macos"
            ? "platform=macOS"
            : "platform=iOS Simulator,name=iPhone 15 Pro"

        return """
        name: Pull Request

        on:
          pull_request:
            branches: [ main, develop ]

        jobs:
          lint:
            runs-on: macos-14
            steps:
            - uses: actions/checkout@v4

            - name: Run SwiftLint
              run: |
                brew install swiftlint
                swiftlint lint --reporter github-actions-logging

          build-test:
            runs-on: macos-14
            needs: lint

            steps:
            - uses: actions/checkout@v4

            - name: Select Xcode
              run: sudo xcode-select -s /Applications/Xcode_15.2.app

            - name: Build and Test
              run: |
                xcodebuild test \\
                  -scheme "\(scheme)" \\
                  -destination "\(destination)" \\
                  -configuration Debug \\
                  CODE_SIGNING_ALLOWED=NO \\
                  -enableCodeCoverage YES \\
                  -resultBundlePath TestResults.xcresult

            - name: Generate Coverage Report
              run: |
                xcrun xccov view --report TestResults.xcresult > coverage.txt
                cat coverage.txt

            - name: Upload Coverage
              uses: actions/upload-artifact@v4
              with:
                name: coverage
                path: coverage.txt

        """
    }

    private func generateSwiftPackageWorkflow() -> String {
        return """
        name: Swift Package

        on:
          push:
            branches: [ main ]
          pull_request:
            branches: [ main ]

        jobs:
          build:
            strategy:
              matrix:
                os: [macos-14, ubuntu-latest]
            runs-on: ${{ matrix.os }}

            steps:
            - uses: actions/checkout@v4

            - name: Setup Swift (Linux)
              if: runner.os == 'Linux'
              uses: swift-actions/setup-swift@v1
              with:
                swift-version: '5.9'

            - name: Build
              run: swift build -v

            - name: Run Tests
              run: swift test -v --parallel

          lint:
            runs-on: macos-14
            steps:
            - uses: actions/checkout@v4

            - name: Run SwiftLint
              run: |
                brew install swiftlint
                swiftlint lint --strict

        """
    }

    private func generateXcodeCloudConfig(projectName: String, workflowName: String, actions: [String]) -> String {
        var actionConfigs = ""
        for action in actions {
            switch action.lowercased() {
            case "build":
                actionConfigs += """

                  - action: build
                    platform: iOS
                    scheme: \(projectName)

                """
            case "test":
                actionConfigs += """

                  - action: test
                    platform: iOS Simulator
                    scheme: \(projectName)
                    destination: iPhone 15 Pro

                """
            case "archive":
                actionConfigs += """

                  - action: archive
                    platform: iOS
                    scheme: \(projectName)

                """
            case "analyze":
                actionConfigs += """

                  - action: analyze
                    platform: iOS
                    scheme: \(projectName)

                """
            default:
                break
            }
        }

        return """
        # Xcode Cloud Workflow Configuration
        # Note: This is a reference - actual configuration is done in Xcode

        workflow:
          name: \(workflowName)

          triggers:
            - branch:
                name: main
                action: push
            - pullRequest:
                target: main

          environment:
            xcode: latest
            macOS: latest

          actions:\(actionConfigs)

          postActions:
            - notify:
                on: failure
                channel: slack

        # Configure in Xcode:
        # 1. Product > Xcode Cloud > Create Workflow
        # 2. Select repository and branch
        # 3. Configure actions and environment
        # 4. Set up notifications
        """
    }

    private func generateFastfile(projectName: String, lanes: [String]) -> String {
        var lanesContent = ""

        if lanes.contains("test") {
            lanesContent += """

              desc "Run all tests"
              lane :test do
                scan(
                  scheme: "\(projectName)",
                  devices: ["iPhone 15 Pro"],
                  clean: true
                )
              end

            """
        }

        if lanes.contains("beta") {
            lanesContent += """

              desc "Build and upload to TestFlight"
              lane :beta do
                match(type: "appstore")

                increment_build_number(
                  build_number: latest_testflight_build_number + 1
                )

                gym(
                  scheme: "\(projectName)",
                  export_method: "app-store"
                )

                pilot(
                  skip_waiting_for_build_processing: true
                )
              end

            """
        }

        if lanes.contains("release") {
            lanesContent += """

              desc "Build and submit to App Store"
              lane :release do
                match(type: "appstore")

                gym(
                  scheme: "\(projectName)",
                  export_method: "app-store"
                )

                deliver(
                  submit_for_review: true,
                  automatic_release: false,
                  force: true
                )
              end

            """
        }

        return """
        # Fastfile
        # Generated by SwiftStudio

        default_platform(:ios)

        platform :ios do
          before_all do
            setup_ci if ENV['CI']
          end
        \(lanesContent)
          error do |lane, exception|
            # Handle errors
          end
        end

        """
    }

    private func generateAppfile() -> String {
        return """
        # Appfile
        # Generated by SwiftStudio

        # Apple ID email address
        # apple_id("your-email@example.com")

        # App Bundle Identifier
        # app_identifier("com.example.app")

        # Apple Developer Portal Team ID
        # team_id("XXXXXXXXXX")

        # App Store Connect Team ID (if different)
        # itc_team_id("XXXXXXXXXX")

        """
    }

    private func generateMatchfile() -> String {
        return """
        # Matchfile
        # Generated by SwiftStudio

        # Git repository to store certificates
        # git_url("https://github.com/your-org/certificates")

        # Storage mode (git, s3, google_cloud)
        storage_mode("git")

        # Type of provisioning profile
        type("appstore")

        # App identifier(s)
        # app_identifier(["com.example.app"])

        # Username (Apple ID)
        # username("your-email@example.com")

        """
    }

    private func generateXcodeMakefile(projectName: String, projectType: String) -> String {
        let platform = projectType.lowercased() == "macos" ? "macOS" : "iOS Simulator"
        let device = projectType.lowercased() == "macos" ? "" : ",name=iPhone 15 Pro"

        return """
        # Makefile for \(projectName)
        # Generated by SwiftStudio

        SCHEME = \(projectName)
        DESTINATION = platform=\(platform)\(device)
        CONFIGURATION = Debug

        .PHONY: help build test clean lint format

        help:
        \t@echo "Available targets:"
        \t@echo "  build   - Build the project"
        \t@echo "  test    - Run all tests"
        \t@echo "  clean   - Clean build artifacts"
        \t@echo "  lint    - Run SwiftLint"
        \t@echo "  format  - Format code with swift-format"

        build:
        \txcodebuild build \\
        \t\t-scheme "$(SCHEME)" \\
        \t\t-destination "$(DESTINATION)" \\
        \t\t-configuration $(CONFIGURATION) \\
        \t\tCODE_SIGNING_ALLOWED=NO

        test:
        \txcodebuild test \\
        \t\t-scheme "$(SCHEME)" \\
        \t\t-destination "$(DESTINATION)" \\
        \t\t-configuration $(CONFIGURATION) \\
        \t\tCODE_SIGNING_ALLOWED=NO

        clean:
        \txcodebuild clean \\
        \t\t-scheme "$(SCHEME)" \\
        \t\t-configuration $(CONFIGURATION)
        \trm -rf DerivedData

        lint:
        \tswiftlint lint --strict

        format:
        \tswift-format format -i -r Sources Tests

        """
    }

    private func generateSPMMakefile() -> String {
        return """
        # Makefile for Swift Package
        # Generated by SwiftStudio

        .PHONY: help build test clean lint format release

        help:
        \t@echo "Available targets:"
        \t@echo "  build   - Build the package"
        \t@echo "  test    - Run all tests"
        \t@echo "  clean   - Clean build artifacts"
        \t@echo "  lint    - Run SwiftLint"
        \t@echo "  format  - Format code with swift-format"
        \t@echo "  release - Build release version"

        build:
        \tswift build

        test:
        \tswift test --parallel

        clean:
        \tswift package clean
        \trm -rf .build

        lint:
        \tswiftlint lint --strict

        format:
        \tswift-format format -i -r Sources Tests

        release:
        \tswift build -c release

        """
    }

    private func generateGitLabCIConfig(projectName: String, projectType: String) -> String {
        let isPackage = projectType.lowercased() == "swift-package" || projectType.lowercased() == "spm"

        if isPackage {
            return """
            # GitLab CI for Swift Package
            # Generated by SwiftStudio

            stages:
              - lint
              - build
              - test

            variables:
              SWIFT_VERSION: "5.9"

            lint:
              stage: lint
              tags:
                - macos
              script:
                - swiftlint lint --strict
              allow_failure: true

            build:
              stage: build
              tags:
                - macos
              script:
                - swift build -v

            test:
              stage: test
              tags:
                - macos
              script:
                - swift test -v --parallel
              artifacts:
                reports:
                  junit: .build/test-results.xml

            """
        }

        return """
        # GitLab CI for \(projectName)
        # Generated by SwiftStudio

        stages:
          - lint
          - build
          - test

        variables:
          SCHEME: \(projectName)
          DESTINATION: "platform=iOS Simulator,name=iPhone 15 Pro"

        lint:
          stage: lint
          tags:
            - macos
          script:
            - swiftlint lint --strict
          allow_failure: true

        build:
          stage: build
          tags:
            - macos
          script:
            - xcodebuild build
                -scheme "$SCHEME"
                -destination "$DESTINATION"
                CODE_SIGNING_ALLOWED=NO

        test:
          stage: test
          tags:
            - macos
          script:
            - xcodebuild test
                -scheme "$SCHEME"
                -destination "$DESTINATION"
                CODE_SIGNING_ALLOWED=NO
                -resultBundlePath TestResults.xcresult
          artifacts:
            paths:
              - TestResults.xcresult
            expire_in: 1 week

        """
    }
}
