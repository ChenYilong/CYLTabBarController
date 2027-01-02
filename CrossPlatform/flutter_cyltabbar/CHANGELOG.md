## Unreleased

* New: `answeredTapNumber` and `onTapNumber`: tab taps are numbered, `onTapNumber` reports the number of each tap, and an answer to an older tap is not applied, so quick taps do not move the selection back (Android and iOS). Leave `answeredTapNumber` at 0 when the app chooses the tab itself.
* Requires a CYLTabBarController release with `tapNumber` and `answeredTapNumber`: 1.110.0 and master's 1.130.0 do not have them. With an older core, `onTapNumber` is not called on iOS and a late answer applies as before.
* New: `keepsItemsSymmetric` on the plus button, default true; while it is true the plus button's `index` is ignored. Set it to false to restore the previous layout.
* Changed: with a plus button and `keepsItemsSymmetric` true, an odd number of tabs, three or more, now folds into "More".
* Release: raise the native pins by hand: iOS `Package.swift` takes `CYLTabBarController-Swift` from 1.100.4, and Android `cylAndroidVersion` is 1.101.1.

## 1.110.0

* A configuration change made before the native view is created is now applied once the view exists.
* Released with CYLTabBarController 1.110.0.

## 1.101.2

* No Flutter change. Released with the HarmonyOS fix: `cyltabbar` imports the GIF timing file from the renamed `cyl-animated-item` package
  (the deep import `cylanimateditem/src/...` was missed by the 1.101.1 rename and failed the HAP build with 10505001).

## 1.101.1

* **Renamed: this package replaces `flutter_cyltabbar` (owner's naming rule: package name = snake_case of the pod name).** pub.dev cannot rename a package,
  so this is a new package and `flutter_cyltabbar` is discontinued. Only the package name changed, no code: depend on `cyl_tab_bar_controller` instead of
  `flutter_cyltabbar` and import `package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart` instead of `package:flutter_cyltabbar/flutter_cyltabbar.dart`.
  The widgets, their API, the Android package and the platform channel names are unchanged.
* **Maven Central artifactIds renamed (owner's naming rule; Central cannot rename, the old ids get no new versions):** `cyltabbarcontroller` -> `cyl-tab-bar-controller`, `cyltabbarcontroller-utils` -> `cyl-utils`, `cyltabbarcontroller-badge` -> `cyl-badge`, `cyltabbarcontroller-animateditem` -> `cyl-animated-item`, `cyltabbarcontroller-pages` -> `cyl-tab-bar-controller-pages` (group `io.github.chenyilong`). This plugin depends on the new ids at 1.101.1; no code changed.
* **Other registries renamed too (owner's naming rule):** npm `cyl-tabbar-miniprogram` -> `cyl-tab-bar-controller-miniprogram`, `cyl-gif|lottie|pag|rive|svga-miniprogram` -> `cyl-animated-item-gif|lottie|pag|rive|svga-miniprogram`, `react-native-cyltabbar` -> `cyl-tab-bar-controller-react-native`; the HarmonyOS federated package `flutter_cyltabbar_ohos` -> `cyl_tab_bar_controller_ohos`. See docs/todo/20261202/Rename-Package-Names-All-Registries.md.
* Android: the JitPack repository is added to every project of the build and matches the executor's group by regex,
  so an app that depends only on this plugin resolves com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core:1.4.0
  (a dependency of cyltabbarcontroller-utils 1.101.0). `flutter_cyltabbar` 1.101.0 failed with "Could not find ...:1.4.0" in :app:debugRuntimeClasspath.

## 1.101.0

* First pub.dev release, with the same version as CYLTabBarController 1.101.0
  (https://github.com/ChenYilong/CYLTabBarController/releases/tag/1.101.0).

## 0.0.1

* TODO: Describe initial release.
