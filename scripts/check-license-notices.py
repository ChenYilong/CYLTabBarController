#!/usr/bin/env python3
"""
Checks that every package this repository publishes ships its license notice inside the package.

Rule (AGENTS.md, "License notice in every published package"): code published to an outside registry (CocoaPods,
Swift Package Manager, Carthage, Maven / Gradle, npm, pub.dev, ohpm, the WeChat Mini Program npm package) carries
the license. When the package has a built-in resource folder (an iOS .bundle, Android Java resources, a mini program
component folder), the license goes into it; otherwise the package root holds it. Exits 1 and names each missing file.
Details: docs/License-Notices.md.
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# [EN] Registry names used several times. [CN] 多次使用的发布平台名称。
APPLE = "CocoaPods / SwiftPM / Carthage"
MAVEN = "Maven / Gradle"
OHPM = "ohpm (HarmonyOS)"
NPM_WECHAT = "npm (WeChat Mini Program)"

# (registry, package, license file that must exist, file the package publishes it through)
REQUIRED = [
    (APPLE, "CYLTabBarController", "CYLTabBarController/Resources/CYLTabBarController.bundle/LICENSE", "CYLTabBarController.podspec"),
    (APPLE, "CYLAnimatedItem", "CYLTabBarController/CYLAnimatedItem/Resources/CYLAnimatedItem.bundle/LICENSE", "CYLAnimatedItem.podspec"),
    (APPLE, "CYLBadge", "CYLTabBarController/CYLBadgeView/Resources/CYLBadge.bundle/LICENSE", "CYLBadge.podspec"),
    (APPLE, "CYLUtils", "CYLTabBarController/Resources/CYLTabBarController.bundle/LICENSE", "CYLUtils.podspec"),
    (MAVEN, "cyl-tab-bar-controller", "Example-Android/cyltabbar/src/main/resources/META-INF/cyltabbar/LICENSE", "Example-Android/cyltabbar/build.gradle.kts"),
    (MAVEN, "cyl-animated-item", "Example-Android/cylanimateditem/src/main/resources/META-INF/cylanimateditem/LICENSE", "Example-Android/cylanimateditem/build.gradle.kts"),
    # [EN] Notices of the code ported into a package (the glass button's press motion). [CN] 移植进包内的代码的协议声明（玻璃按钮按压动效）。
    (MAVEN, "cyl-animated-item (ported code)", "Example-Android/cylanimateditem/src/main/resources/META-INF/cylanimateditem/UPSTREAM-LICENSE", "Example-Android/cylanimateditem/build.gradle.kts"),
    (OHPM, "cyl-animated-item (ported code)", "CrossPlatform/harmonyos-cyltabbar/cylanimateditem/UPSTREAM-LICENSE", "CrossPlatform/harmonyos-cyltabbar/cylanimateditem/oh-package.json5"),
    (MAVEN, "cyl-badge", "Example-Android/cylbadge/src/main/resources/META-INF/cylbadge/LICENSE", "Example-Android/cylbadge/build.gradle.kts"),
    (MAVEN, "cyl-utils", "Example-Android/cylutils/src/main/resources/META-INF/cylutils/LICENSE", "Example-Android/cylutils/build.gradle.kts"),
    ("npm (React Native)", "cyl-tab-bar-controller-react-native", "CrossPlatform/react-native-cyltabbar/LICENSE", "CrossPlatform/react-native-cyltabbar/package.json"),
    ("pub.dev (Flutter)", "cyl_tab_bar_controller", "CrossPlatform/flutter_cyltabbar/LICENSE", "CrossPlatform/flutter_cyltabbar/pubspec.yaml"),
    (OHPM, "cyl-tab-bar-controller", "CrossPlatform/harmonyos-cyltabbar/cyltabbar/LICENSE", "CrossPlatform/harmonyos-cyltabbar/cyltabbar/oh-package.json5"),
    (OHPM, "cyl-animated-item", "CrossPlatform/harmonyos-cyltabbar/cylanimateditem/LICENSE", "CrossPlatform/harmonyos-cyltabbar/cylanimateditem/oh-package.json5"),
    (OHPM, "cyl-badge", "CrossPlatform/harmonyos-cyltabbar/cylbadge/LICENSE", "CrossPlatform/harmonyos-cyltabbar/cylbadge/oh-package.json5"),
    (OHPM, "cyl-utils", "CrossPlatform/harmonyos-cyltabbar/cylutils/LICENSE", "CrossPlatform/harmonyos-cyltabbar/cylutils/oh-package.json5"),
    (NPM_WECHAT, "wechat-miniprogram-cyltabbar", "CrossPlatform/wechat-miniprogram-cyltabbar/LICENSE", "CrossPlatform/wechat-miniprogram-cyltabbar/package.json"),
    (NPM_WECHAT, "wechat-miniprogram-cyltabbar (component folder)", "CrossPlatform/wechat-miniprogram-cyltabbar/src/LICENSE", "CrossPlatform/wechat-miniprogram-cyltabbar/package.json"),
    (MAVEN, "cyl-tab-bar-controller-pages", "Example-Android/tabpages/src/main/resources/META-INF/tabpages/LICENSE", "Example-Android/tabpages/build.gradle.kts"),
    (NPM_WECHAT, "gif-miniprogram", "CrossPlatform/gif-miniprogram/LICENSE", "CrossPlatform/gif-miniprogram/package.json"),
    (NPM_WECHAT, "gif-miniprogram (component folder)", "CrossPlatform/gif-miniprogram/miniprogram_dist/LICENSE", "CrossPlatform/gif-miniprogram/package.json"),
    (NPM_WECHAT, "lottie-miniprogram", "CrossPlatform/lottie-miniprogram/LICENSE", "CrossPlatform/lottie-miniprogram/package.json"),
    (NPM_WECHAT, "lottie-miniprogram (component folder)", "CrossPlatform/lottie-miniprogram/miniprogram_dist/LICENSE", "CrossPlatform/lottie-miniprogram/package.json"),
    (NPM_WECHAT, "pag-miniprogram", "CrossPlatform/pag-miniprogram/LICENSE", "CrossPlatform/pag-miniprogram/package.json"),
    (NPM_WECHAT, "pag-miniprogram (component folder)", "CrossPlatform/pag-miniprogram/miniprogram_dist/LICENSE", "CrossPlatform/pag-miniprogram/package.json"),
    (NPM_WECHAT, "rive-miniprogram", "CrossPlatform/rive-miniprogram/LICENSE", "CrossPlatform/rive-miniprogram/package.json"),
    (NPM_WECHAT, "rive-miniprogram (component folder)", "CrossPlatform/rive-miniprogram/miniprogram_dist/LICENSE", "CrossPlatform/rive-miniprogram/package.json"),
    (NPM_WECHAT, "svga-miniprogram", "CrossPlatform/svga-miniprogram/LICENSE", "CrossPlatform/svga-miniprogram/package.json"),
    (NPM_WECHAT, "svga-miniprogram (component folder)", "CrossPlatform/svga-miniprogram/miniprogram_dist/LICENSE", "CrossPlatform/svga-miniprogram/package.json"),
]


def main() -> int:
    failures = []
    for registry, package, license_path, manifest in REQUIRED:
        if not (ROOT / manifest).exists():
            continue  # The package is not in this checkout.
        path = ROOT / license_path
        if not path.is_file() or path.stat().st_size == 0:
            failures.append(f"{registry}: {package} has no license notice at {license_path}")
    for line in failures:
        print(f"error: {line}", file=sys.stderr)
    if not failures:
        print(f"License notices OK ({len(REQUIRED)} packages checked)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
