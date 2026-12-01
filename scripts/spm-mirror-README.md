# CYLTabBarController for Swift Package Manager (source mirror)

This repository is a **source mirror** of [ChenYilong/CYLTabBarController](https://github.com/ChenYilong/CYLTabBarController), made for
Swift Package Manager (SwiftPM). It holds only `Package.swift`, the library sources in `CYLTabBarController/` and the `LICENSE`, so adding it
to a project downloads a few megabytes, not the whole repository (see [issue 826](https://github.com/ChenYilong/CYLTabBarController/issues/826)).
Do not edit it: every file is replaced when the mirror is synced (`scripts/sync-spm-mirror.sh` in the source repository).
Issues and pull requests belong to the source repository.

This copy: branch `@BRANCH@`, source commit `@SHA@`.

```swift
dependencies: [
    // The tab bar with the Lottie animation player (the default):
    .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", branch: "master"),
    // No animation library at all (lottie-spm is neither downloaded nor linked):
    // .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", branch: "master", traits: []),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
        // Or only a component: CYLAnimatedItem (import CYLAnimatedItemViews), CYLBadge, CYLUtilsKit.
    ]),
]
```

Products, traits and what each one downloads: see
[Swift package: on-demand engines](https://github.com/ChenYilong/CYLTabBarController/blob/master/docs/Swift-Package-On-Demand-Engines.md)
in the source repository. iOS 15 or later is required.
