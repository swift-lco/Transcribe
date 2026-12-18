// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "Transcribe",
    platforms: [
        .macOS(.v26),
    ],
    products: [
        .library(
            name: "Transcribe",
            targets: [
                "Transcribe",
            ]
        ),
        .library(
            name: "TranscribeApple",
            targets: [
                "TranscribeApple",
            ]
        ),
        .library(
            name: "Diarization",
            targets: [
                "Diarization",
            ]
        ),
        .library(
            name: "EmbeddingProviderFluidAudio",
            targets: [
                "EmbeddingProviderFluidAudio",
            ]
        ),
        .library(
            name: "DiarizationFluidAudio",
            targets: [
                "DiarizationFluidAudio",
            ]
        ),
        .library(
            name: "SpeechAnalysis",
            targets: [
                "SpeechAnalysis",
            ]
        ),
        .library(
            name: "SpeechAnalysisContext",
            targets: [
                "SpeechAnalysisContext",
            ]
        ),
        .executable(
            name: "transcribe",
            targets: [
                "TranscribeCLI",
            ]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/swift-lco/Arguments.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/FluidInference/FluidAudio.git",
            exact: "0.17.7"
        ),
        .package(
            url: "https://github.com/swift-lco/Media.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Schema.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Macros.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Terminal.git",
            branch: "master"
        ),
        .package(
            url: "https://github.com/swift-lco/Writers.git",
            branch: "master"
        ),
    ],
    targets: [
        .target(
            name: "Transcribe",
            dependencies: [
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
            ]
        ),
        .target(
            name: "Diarization",
            dependencies: [
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
                .product(
                    name: "MediaAudio",
                    package: "Media"
                ),
            ]
        ),
        .target(
            name: "EmbeddingProviderFluidAudio",
            dependencies: [
                "Diarization",
                .product(
                    name: "FluidAudio",
                    package: "FluidAudio"
                ),
                .product(
                    name: "MediaAudio",
                    package: "Media"
                ),
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
            ]
        ),
        .target(
            name: "DiarizationFluidAudio",
            dependencies: [
                "Diarization",
                .product(
                    name: "FluidAudio",
                    package: "FluidAudio"
                ),
                .product(
                    name: "MediaAudio",
                    package: "Media"
                ),
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
            ]
        ),
        .target(
            name: "SpeechAnalysis",
            dependencies: [
                "Transcribe",
                "Diarization",
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
            ]
        ),
        .target(
            name: "SpeechAnalysisContext",
            dependencies: [
                "Transcribe",
                "Diarization",
                "SpeechAnalysis",
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
                .product(
                    name: "Schema",
                    package: "Schema"
                ),
                .product(
                    name: "Macros",
                    package: "Macros"
                ),
            ]
        ),
        .target(
            name: "TranscribeApple",
            dependencies: [
                "Transcribe",
                "Diarization",
                "SpeechAnalysis",
                .product(
                    name: "MediaCore",
                    package: "Media"
                ),
                .product(
                    name: "MediaAudio",
                    package: "Media"
                ),
                .product(
                    name: "MediaAV",
                    package: "Media"
                ),
            ]
        ),
        .executableTarget(
            name: "TranscribeCLI",
            dependencies: [
                "TranscribeApple",
                "Diarization",
                "DiarizationFluidAudio",
                "EmbeddingProviderFluidAudio",
                "SpeechAnalysis",
                "SpeechAnalysisContext",
                .product(
                    name: "Arguments",
                    package: "Arguments"
                ),
                .product(
                    name: "Terminal",
                    package: "Terminal"
                ),
                .product(
                    name: "Writers",
                    package: "Writers"
                ),
            ]
        ),
    ],
    swiftLanguageModes: [
        .v6,
    ]
)

for target in package.targets {
    switch target.type {
    case .regular, .executable, .test, .macro:
        var settings = target.swiftSettings ?? []

        settings.append(
            .treatAllWarnings(as: .error)
        )

        target.swiftSettings = settings

    case .plugin, .system, .binary:
        break

    @unknown default:
        break
    }
}
