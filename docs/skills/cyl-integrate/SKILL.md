---
name: cyl-integrate
description: "Integrate CYLTabBarController (tab bar, animated tab icons, badges, plus button) into an app or Swift package: iOS through Swift Package Manager (the CYLTabBarController-Swift mirror) or CocoaPods, plus where to start for Android, Flutter, React Native and HarmonyOS. Covers which product and traits to pick, the known resolve and link pitfalls, and how to verify. Use when a third-party app, or a sibling library such as CollectionViewClassifyMenu, CYLTableViewPlaceHolder or CYLSearchViewController, adds this library."
---

# Integrate CYLTabBarController (for third-party apps and AI tools)

| 中文 | English |
|:---|:---|
| 本 skill 供第三方 App 与 AI 编程工具把 CYLTabBarController 集成进自己的工程，可单独复制使用，不依赖本仓库的文件。事实来自本仓库的代码与文档、三个同系列库（CollectionViewClassifyMenu、CYLTableViewPlaceHolder、CYLSearchViewController）的 Package.swift 与文档，以及镜像 CYLTabBarController-Swift 的清单；每条事实标注 READ（读到，附文件和行）、RAN（运行过）或 UNVERIFIED（没验证，不要当事实转述）。iOS 为主，其他平台只写本仓库 README 给出的入口。 | For third-party apps and AI coding tools that add CYLTabBarController to their own project. It works when copied out alone: it does not need this repository's files. Its facts come from this repository's code and docs, from the Package.swift files and docs of the three sibling libraries (CollectionViewClassifyMenu, CYLTableViewPlaceHolder, CYLSearchViewController), and from the manifest of the mirror CYLTabBarController-Swift. Each fact is marked READ (read, with file and line), RAN (executed) or UNVERIFIED (do not repeat it as fact). iOS first; other platforms get only the entry points this repository's READMEs give. |

Repository (links below use branch `master`): https://github.com/ChenYilong/CYLTabBarController

## 1. Rules before you write anything

1. Never hard-code a version from this file. Read the newest tag of the SwiftPM mirror first: `git ls-remote --tags https://github.com/ChenYilong/CYLTabBarController-Swift.git`. On 2026-12-12 it listed 1.100.0 to 1.101.2 (RAN). Depend with `from:` that tag.
2. Minimum iOS is 15.0. Lottie 2.x (Objective-C `lottie-ios`) and the `LottieObjectiveC` subspec are no longer supported: use Lottie-Swift (lottie-ios 4.x).
3. Use ONE URL for this library in the whole app: the mirror `https://github.com/ChenYilong/CYLTabBarController-Swift.git` (a few MB; the main repository is about 291 MB). Both URLs together fail to resolve (same target names). The three sibling libraries all use the mirror (READ: CollectionViewClassifyMenu `Package.swift:44-46`, CYLSearchViewController `Package.swift:24`, CYLTableViewPlaceHolder `Package.swift:23-26`).
4. CocoaPods trunk is read-only since 2026-12-02 and this library's pods (`CYLUtils`, `CYLBadge`, `CYLAnimatedItem`) are not on it (READ: CYLTableViewPlaceHolder `docs/Swift-Package-Support.md`, "Still commit references"): with CocoaPods use `:git` plus `:tag` or `:commit`. SwiftPM is the default path; use CocoaPods only for what SwiftPM lacks (`PAGEnterprise`, a Podfile-only project).
5. Say what you did not verify. Do not write "builds" or "works" without a command and its output.

## 2. SwiftPM: products and traits (READ: mirror tag 1.101.2, `Package.swift:18-47`)

```swift
// swift-tools-version:6.1   (package traits need tools 6.1, so Xcode 16.3 / Swift 6.1 at least)
dependencies: [
    .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "<newest tag>", traits: [/* see table */]),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
    ]),
]
```

| Product | You get | Import |
|:---|:---|:---|
| `CYLTabBarController` | the tab bar, badges, plus button, themes, and the engines | `import CYLTabBarController`; Objective-C: `@import CYLTabBarController;` |
| `CYLAnimatedItem` | the animated icon plus title view and the engine animators, without the tab bar (the animators are in this product from 1.100.4: READ the manifest comment at `Package.swift:226`; target `CYLAnimatedItemEngines`) | `import CYLAnimatedItemViews` |
| `CYLBadge` | the badge only | `import CYLBadge` |
| `CYLUtilsKit` | themes, localization, the library bundle | `import CYLUtilsKit` |

| Trait | Engine (package) | Default |
|:---|:---|:---|
| `Lottie` | Lottie 4 (lottie-spm) | on |
| `Rive` | Rive (rive-ios, a binary of about 500 MB) | off |
| `PAG` | PAG (pag-ios; the repository is about 374 MB plus a binary of about 196 MB, RAN) | off |
| `SVGA` | SVGA (SVGAPlayer-Lite) | off |
| none needed | GIF, built in | always |

- Naming a trait replaces the default: `traits: ["Lottie", "Rive"]` keeps Lottie; `traits: []` turns every engine off (the tab bar then shows static images). READ: CVCM `Example/CYLMenuExampleDependencies/Package.swift`.
- SwiftPM unions the traits that all requirements of the same package name (READ: CollectionViewClassifyMenu `Package.swift:41-43`). One dependent that asks for the default trait turns Lottie on for the whole graph.
- Forwarding your own traits to the mirror, as a library: declare the same trait names in your package and map them with `.trait(name:, condition: .when(traits:))` (READ: CYLTableViewPlaceHolder `Package.swift:15-31`; its default is `.default(enabledTraits: [])`).
- The mirror declares `lottie-spm` and `rive-ios` unconditionally in its top-level `dependencies:` at 1.100.6, 1.101.0 and 1.101.2 (READ: `Package.swift:52,54`); only target dependencies are gated by traits. So an engine-off consumer is only small on a toolchain that prunes (section 3).
- Whether `CYLAnimatedItem` alone registers the engines: the manifest says its animators are in the product (READ). The manifest comment at `Package.swift:226` says it was checked on 2026-12-06 with `scripts/ci-spm-item-only.sh`; I did not run that script. Your own check is in section 5.
- A library that wants the image and the animation without the tab bar: CYLTableViewPlaceHolder links `CYLAnimatedItem`, `CYLBadge` and `CYLUtilsKit` and not the `CYLTabBarController` product, because that product's Lottie engine hid both its image and its animation on 2026-12-02 (READ: its `Package.swift:74-76`), and it sets the Swift define `CYL_ANIMATION_ENGINE_AVAILABLE` itself (READ: `Package.swift:106-110`).

## 3. Which toolchain downloads what for `traits: []` (RAN on Linux, `swift package resolve` only, mirror 1.100.2, nothing built)

| Swift | Fetched |
|:---|:---|
| 6.1.x | lottie-spm, rive-ios and both binaries (about 713 MB of artifacts) |
| 6.2.3 | the lottie-spm repository (about 93 MB), no binary |
| 6.2.4, 6.3.1 | only the mirror and CYLDeallocBlockExecutor-Swift (about 3 MB) |
| Xcode 27.2 (Swift 6.4.2) | clean (a Mac run) |

This table was measured on mirror 1.100.2; the 1.101.x manifests keep the same top-level dependencies (READ), so expect the same. Xcode 26.x was never measured by this repository: do not promise a small download there; measure it (section 5).

## 4. Known pitfalls

| Symptom | What is known | What to do |
|:---|:---|:---|
| An Xcode project's package reference cannot name traits | READ: CollectionViewClassifyMenu `Example-SPM/CYLSPMExampleDependencies/Package.swift:3-7`; CYLSearchViewController `CYLSearchExample/Packages/ExampleDependencies/Package.swift:2-3`. A direct reference turns on the default trait `Lottie`. | Put the dependency in a small local package that names the traits, and link that package from the project. |
| "binary target 'Lottie' could not be mapped to an artifact with expected name 'Lottie'" on Xcode 26.x | Reported by CYLSearchViewController's CI (READ: its `scripts/spm-cold-resolve.sh:1-6` and `docs/Swift-Package-Manager.md:241`); not reproduced by this repository, cause unknown. | Retry the resolve (CYLSearchViewController resolves up to three times in CI, second-hand); report the Swift version, `du -sk repositories artifacts` and the verbose log. |
| "exhausted attempts to resolve the dependencies graph ... 'rive-ios'" | READ: CVCM `Example/CYLMenuExampleDependencies/Package.swift:38-42`: with mirror 1.100.2 a package reached only through a trait-conditioned product stayed unresolved (CI, Swift 6.2.1). | CVCM also declares `lottie-spm` and `rive-ios` directly with the same requirements as the mirror; remove them if your resolve works without them. UNVERIFIED for newer mirror tags. |
| Swift 6.1 downloads engines although `traits: []` | READ: CVCM `docs/swift-package-manager.md:243`; matches section 3. | Use Swift 6.2.4 or newer to resolve. |
| "Multiple commands produce" in an Xcode project | An app target has the same name as a target of a package it depends on. | Name the app target `<Name>-App`. |
| `#import <CYLTabBarController/CYLTabBarController.h>` fails | Works from the release after 1.100.2 and needs Clang modules (READ: the repository README, Step 1). | Use `@import CYLTabBarController;`. |
| Animations do not play, only the static image | The engine for the file type is off (trait missing) or not linked. | Turn the trait on and check the registry as in section 5. |
| `CYLAnimatedItemView` hides image and animation | READ in CYLTableViewPlaceHolder (above): a compile flag was missing. | Define `CYL_ANIMATION_ENGINE_AVAILABLE` in your own target if it compiles the library's Objective-C or Swift sources. |

## 5. Verify, and say what you ran

1. Cold resolve with your Swift version printed: `swift --version`, then `swift package resolve` in a fresh scratch path (or the repository's script: https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/scripts/spm-trait-resolve.sh). Report `du -sk` of the repositories and artifacts folders and which packages were fetched.
2. Build for the simulator: `xcodebuild build -scheme <YourScheme> -destination 'generic/platform=iOS Simulator'`.
3. For animations, run a test or a launch that reads `CYLTabBarItemAnimatorRegistry.animators()` and checks that the engines you enabled are registered and the ones you did not are absent. The repository's scripts show how: https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/scripts/ci-spm-runtime.sh (tab bar product) and https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/scripts/ci-spm-item-only.sh (component product).
4. The library requires accessible controls (labels, roles) and no Chinese string literals in code; give controls labels and test by label.

For the tab bar code itself read https://github.com/ChenYilong/CYLTabBarController/blob/master/docs/Usage-Guide.md and the demo https://github.com/ChenYilong/CYLTabBarController/blob/master/Example-Swift-04 (a CocoaPods demo; its code is what the README's Quick start shows).

## 6. Other platforms (only what this repository's READMEs give)

| Platform | Entry point | Status |
|:---|:---|:---|
| Android | Gradle: `implementation("io.github.chenyilong:cyltabbarcontroller:<version>")` from https://github.com/ChenYilong/CYLTabBarController/blob/master/docs/Android-Library.md ("once published"); otherwise include the modules of the repository's `Example-Android` build | UNVERIFIED that the artifact is on Maven Central: check before using it |
| Flutter | the plugin `CrossPlatform/flutter_cyltabbar`, not on pub.dev: reference it by path or git in `pubspec.yaml` (https://github.com/ChenYilong/CYLTabBarController/blob/master/docs/Flutter-Component.md); its iOS side depends on the SwiftPM mirror (READ: its `Package.swift`) | iOS SwiftPM build UNVERIFIED |
| React Native | `npm install react-native-cyltabbar` (https://github.com/ChenYilong/CYLTabBarController/blob/master/CrossPlatform/react-native-cyltabbar/README.md) | UNVERIFIED that the package is published |
| HarmonyOS | the vendored component `CrossPlatform/harmonyos-cyltabbar` (https://github.com/ChenYilong/CYLTabBarController/blob/master/CrossPlatform/harmonyos-cyltabbar/README.md) | build from an ASCII path; see its README |

## 7. How the sibling libraries use it (READ, 2026-12-12)

| Library | How it depends on this library |
|:---|:---|
| CollectionViewClassifyMenu | `Package.swift:44-52`: the mirror, `from: "1.100.2"`, `traits: []`, product `CYLAnimatedItem` (its tag buttons subclass `CYLAnimatedItemView`). Examples: `Example-SPM` (a local dependency package with `traits: []`), `Example/CYLMenuExampleDependencies` (`traits: ["Lottie","Rive"]` plus direct engine packages). |
| CYLTableViewPlaceHolder | `Package.swift:15-31`: the mirror `from: "1.100.6"` with the four traits forwarded and all off by default; products `CYLAnimatedItem`, `CYLBadge`, `CYLUtilsKit`. Its `Examples/Example-Scenarios/Podfile` still pins this repository by `:commit` with CocoaPods. |
| CYLSearchViewController | `Package.swift:24,33-34`: the mirror `from: "1.100.2"`, `traits: []`, products `CYLAnimatedItem`, `CYLBadge`. Its example package `CYLSearchExample/Packages/ExampleDependencies/Package.swift:11` turns on `["Lottie","Rive","SVGA"]` from 1.100.6. |
| This repository's own examples | the README consumer block (Step 1) and `Example-Swift-04` (CocoaPods). |

## 8. Report a problem

Open an issue in https://github.com/ChenYilong/CYLTabBarController with: the Swift and Xcode versions (`xcrun swift --version`), your `Package.swift` dependency line with traits, `du -sk repositories artifacts` after a cold resolve, the first error text, and whether a second try passes. Mark every statement as ran, read or recalled.
