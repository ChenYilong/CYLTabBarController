## 1.101.1

* **Renamed: this package replaces `flutter_cyltabbar` (owner's naming rule: package name = snake_case of the pod name).** pub.dev cannot rename a package,
  so this is a new package; `flutter_cyltabbar` is discontinued. Migration: depend on `cyl_tab_bar_controller` instead of `flutter_cyltabbar`, and
  import `package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart` instead of `package:flutter_cyltabbar/flutter_cyltabbar.dart`. The widgets and
  their API are unchanged. Only the package name changed (owner: no code change): the Android package, the plugin classes, the platform channel and view type names stay as they were.
* Android: the JitPack repository is added to every project of the build and matches the executor's group by regex,
  so an app that depends only on this plugin resolves com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core:1.4.0
  (a dependency of cyltabbarcontroller-utils 1.101.0). `flutter_cyltabbar` 1.101.0 failed with "Could not find ...:1.4.0" in :app:debugRuntimeClasspath.

## 1.101.0

* First pub.dev release, with the same version as CYLTabBarController 1.101.0
  (https://github.com/ChenYilong/CYLTabBarController/releases/tag/1.101.0).

## 0.0.1

* TODO: Describe initial release.
