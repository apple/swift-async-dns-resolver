// swift-tools-version:6.2

import PackageDescription

import class Foundation.FileManager

var caresExclude = [
    "./c-ares/src/lib/cares.rc",
    "./c-ares/src/lib/CMakeLists.txt",
    "./c-ares/src/lib/ares_config.h.cmake",
    "./c-ares/src/lib/Makefile.am",
    "./c-ares/src/lib/Makefile.inc",
    "./c-ares/src/lib/include/README.md",
    "./c-ares/src/lib/thirdparty/apple/README.md",
]

do {
    if try !(FileManager.default.contentsOfDirectory(atPath: "./Sources/CAsyncDNSResolver/c-ares/CMakeFiles").isEmpty) {
        caresExclude.append("./c-ares/CMakeFiles/")
    }
} catch {
    // Assume CMakeFiles does not exist so no need to exclude it
}

let package = Package(
    name: "swift-async-dns-resolver",
    products: [
        .library(name: "AsyncDNSResolver", targets: ["AsyncDNSResolver"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "CAsyncDNSResolver",
            dependencies: [],
            exclude: caresExclude,
            sources: ["./c-ares/src/lib"],
            cSettings: [
                .headerSearchPath("./c-ares/include"),
                .headerSearchPath("./c-ares/src/lib"),
                .headerSearchPath("./c-ares/src/lib/include"),
                .define("HAVE_CONFIG_H", to: "1"),
                // c-ares is built into the module as a static library, so its
                // public symbols must not carry __declspec(dllimport/dllexport).
                .define("CARES_STATICLIB", .when(platforms: [.windows])),
            ],
            linkerSettings: [
                .linkedLibrary("ws2_32", .when(platforms: [.windows])),
                .linkedLibrary("iphlpapi", .when(platforms: [.windows])),
                .linkedLibrary("advapi32", .when(platforms: [.windows])),
            ]
        ),

        .target(
            name: "AsyncDNSResolver",
            dependencies: [
                "CAsyncDNSResolver"
            ]
        ),

        .testTarget(name: "AsyncDNSResolverTests", dependencies: ["AsyncDNSResolver"]),
    ],
    cLanguageStandard: .gnu11
)

for target in package.targets {
    var settings = target.swiftSettings ?? []
    settings.append(.enableExperimentalFeature("StrictConcurrency=complete"))
    target.swiftSettings = settings
}

// ---    STANDARD CROSS-REPO SETTINGS DO NOT EDIT   --- //
for target in package.targets {
    switch target.type {
    case .regular, .test, .executable:
        var settings = target.swiftSettings ?? []
        // https://github.com/swiftlang/swift-evolution/blob/main/proposals/0444-member-import-visibility.md
        settings.append(.enableUpcomingFeature("MemberImportVisibility"))
        target.swiftSettings = settings
    case .macro, .plugin, .system, .binary:
        ()  // not applicable
    @unknown default:
        ()  // we don't know what to do here, do nothing
    }
}
// --- END: STANDARD CROSS-REPO SETTINGS DO NOT EDIT --- //
