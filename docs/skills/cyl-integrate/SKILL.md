---
name: cyl-integrate
description: "Integrate CYLTabBarController (tab bar, animated tab icons, badges, plus button) into an app or package with Swift Package Manager or CocoaPods: pick the product and traits, avoid the known resolve and link pitfalls, and verify the result. Use when a third-party app, or a sibling library such as CollectionViewClassifyMenu, CYLTableViewPlaceHolder or CYLSearchViewController, adds this library."
---

# Integrate CYLTabBarController (for third-party apps and AI tools)

| 中文 | English |
|:---|:---|
| 本 skill 供第三方 App 与 AI 编程工具把 CYLTabBarController 集成进自己的工程。内容来自本仓库的代码、文档与实测，以及同系列三个库（CollectionViewClassifyMenu、CYLTableViewPlaceHolder、CYLSearchViewController）的集成经验；二手信息已标注。没有实测过的写成「未验证」，请不要当作事实转述。 | For third-party apps and AI coding tools that add CYLTabBarController to their own project. It rests on this repository's code, docs and measurements, and on how the three sibling libraries (CollectionViewClassifyMenu, CYLTableViewPlaceHolder, CYLSearchViewController) integrate it; second-hand facts are marked. Anything not measured is marked UNVERIFIED: do not repeat it as fact. |

Source of truth: this repository's code, then its `docs/`, then `README.md`. Read `docs/Usage-Guide.md` and `Example-Swift-04` for the tab bar code itself; this skill covers only getting the library into your build.

## 1. Rules before you write anything

1. Never hard-code a version from this file. Read the newest tag first: `git ls-remote --tags https://github.com/ChenYilong/CYLTabBarController-Swift.git` (the SwiftPM mirror), and depend with `from:` that tag.
2. Minimum iOS is 15.0. Lottie 2.x (Objective-C `lottie-ios`) and the `LottieObjectiveC` subspec are no longer supported: use Lottie-Swift (lottie-ios 4.x).
3. Use ONE library URL in the whole app: the mirror `https://github.com/ChenYilong/CYLTabBarController-Swift.git`. Declaring this repository's URL as well fails to resolve (same target names). If you also use CYLTableViewPlaceHolder or CYLSearchViewController through SwiftPM, use the URL they use (the mirror).
4. CocoaPods trunk is read-only since 2026-12-02 and this library's pods are not on it: with CocoaPods use `:git` plus `:tag` or `:commit`. SwiftPM is the default path; use CocoaPods only for what SwiftPM lacks (`PAGEnterprise`, a Podfile-only project).
5. Say what you did not verify. Do not write "builds" or "works" without a command and its output.

## 2. SwiftPM: products and traits

```swift
// swift-tools-version:6.1   (traits need tools 6.1 or newer)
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
| `CYLTabBarController` | the tab bar, badges, plus button, themes | `import CYLTabBarController`; Objective-C: `@import CYLTabBarController;` |
| `CYLAnimatedItem` | the animated icon plus title view and its engine, without the tab bar | `import CYLAnimatedItemViews` |
| `CYLBadge` | the badge only | `import CYLBadge` |
| `CYLUtilsKit` | themes, localization, the library bundle | `import CYLUtilsKit` |

| Trait | Engine (package) | Default |
|:---|:---|:---|
| `Lottie` | Lottie 4 (lottie-spm) | on |
| `Rive` | Rive (rive-ios, a binary download of about 500 MB) | off |
| `PAG` | PAG (pag-ios, a binary download of about 200 MB) | off |
| `SVGA` | SVGA (SVGAPlayer-Lite) | off |
| none needed | GIF, built in | always |

- Naming a trait replaces the default: `traits: ["Lottie", "Rive"]` keeps Lottie; `traits: []` turns every engine off (the tab bar then shows static images).
- The library also needs CYLDeallocBlockExecutor-Swift; SwiftPM resolves it for you.
- Whether a product alone registers the engines (for example `CYLAnimatedItem` without the tab bar product) depends on the release: read `docs/Swift-Package-On-Demand-Engines.md`, "Status", for your tag, and test it (section 5).

## 3. Toolchain decides what `traits: []` downloads (RAN on Linux, `swift package resolve` only, nothing built)

| Swift | `traits: []` on mirror 1.100.2 fetched |
|:---|:---|
| 6.1.x | lottie-spm, rive-ios and both binaries (about 713 MB of artifacts) |
| 6.2.3 | the lottie-spm repository (about 93 MB), no binary |
| 6.2.4, 6.3.1 | only the mirror and CYLDeallocBlockExecutor-Swift (about 3 MB) |
| Xcode 27.2 (Swift 6.4.2) | clean (a Mac run) |

Xcode 26.x was never measured by this repository. Do not promise a small download on an old toolchain; measure with `scripts/spm-trait-resolve.sh` (see section 5).

## 4. Known pitfalls (read before debugging)

| Symptom | What is known | What to do |
|:---|:---|:---|
| "binary target 'Lottie' could not be mapped to an artifact with expected name 'Lottie'" on Xcode 26.x | Second-hand, from CYLSearchViewController's CI: appears on the first cold resolve when both `Lottie` and `Rive` traits are on; a second try passes. Cause not found; not reproduced here. | Retry the resolve (up to three times) in CI; report the Swift version, `du -sk repositories artifacts` and the verbose log. |
| "Undefined symbols ... Lottie.LottieAnimationView" in an Xcode app that gets Lottie only through this library | Second-hand, from CollectionViewClassifyMenu's CI; cause not found. | One derived data folder per app; or add `lottie-spm` as a direct dependency of the app. UNVERIFIED. |
| "exhausted attempts to resolve the dependencies graph ... 'rive-ios'" in an Xcode workspace | Second-hand, from CollectionViewClassifyMenu's CI. | Declare `lottie-spm` and `rive-ios` directly in your package as a workaround; remove them when the library fixes it. UNVERIFIED. |
| "Multiple commands produce" in an Xcode project | An app target has the same name as a target of a package it depends on. | Name the app target `<Name>-App`. |
| `#import <CYLTabBarController/CYLTabBarController.h>` fails | Works only from the release after 1.100.2 and needs Clang modules. | Use `@import CYLTabBarController;`. |
| Animations do not play, only the static image | The engine for the file type is off (trait missing) or not linked. | Turn the trait on; check the registry as in section 5. |

Apps often keep their dependencies in a small local package (for example `Packages/ExampleDependencies/Package.swift`) that declares the mirror with its traits, and the app links that package; this is how CollectionViewClassifyMenu's and CYLSearchViewController's examples do it (second-hand), and it keeps trait spelling out of the Xcode project.

## 5. Verify, and say what you ran

1. Resolve cold, with your Swift version printed: `swift --version`, then `swift package resolve` in a fresh scratch path. Report `du -sk .build/repositories .build/artifacts` (or the Xcode clone folder) and which packages were fetched.
2. Build for the simulator: `xcodebuild build -scheme <YourScheme> -destination 'generic/platform=iOS Simulator'`.
3. For animations, run a test or a launch that reads `CYLTabBarItemAnimatorRegistry.animators()` and checks that the engines you enabled are registered and the ones you did not are absent. This repository's `scripts/ci-spm-runtime.sh` (tab bar product) and `scripts/ci-spm-item-only.sh` (component product, UNVERIFIED) show how.
4. Accessibility and localization are part of the library's rules: give controls labels and test by label; do not put Chinese string literals in code.

## 6. How the sibling libraries use it (second-hand unless marked)

| Library | How it depends on this library | Notes |
|:---|:---|:---|
| CollectionViewClassifyMenu (tag list for demo menus) | the mirror, `traits: []` in the library, engines on in its example | This repository's examples pin it by commit in a Podfile (READ `docs/instructions/examples.md`). It has no SwiftPM product that this repository relies on yet. |
| CYLTableViewPlaceHolder (placeholders, pull to refresh) | the mirror, `from:` an early 1.100 tag, `traits: []`, forwarding PAG and SVGA on demand | Two of its examples link the local package; its animation example stays on CocoaPods. |
| CYLSearchViewController | the mirror through an example dependency package with `traits: ["Lottie", "Rive"]` | Resolves up to three times in CI because of the first-cold-resolve error above. |
| CYLDeallocBlockExecutor | this library depends on its Swift mirror (CYLDeallocBlockExecutor-Swift, `from: "1.4.0"`) | An integrator does not add it. |

## 7. Report a problem

Open an issue in this repository with: the Swift and Xcode versions (`xcrun swift --version`), your `Package.swift` dependency line with traits, `du -sk repositories artifacts` after a cold resolve, the first error text, and whether a second try passes. Mark every statement as ran, read or recalled.
