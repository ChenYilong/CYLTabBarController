# Task log: rename the Flutter package `flutter_cyltabbar` to `cyl_tab_bar_controller`

Started 2026-12-08 (Windows session, non-iOS platforms; iOS builds and the simulator run go to the Mac session). English only, on purpose.
Folder name rule: year + month + week of month; 8 December 2026 is week 2, so `20261202`.

## Order (owner, 2026-12-08)

Naming uniformity ranks above compatibility. pub.dev cannot rename a package: publish a NEW package `cyl_tab_bar_controller` and mark `flutter_cyltabbar` discontinued with "Suggested replacement" `cyl_tab_bar_controller`.
Naming rule for every ChenYilong Flutter package: package name = snake_case of the repository's CocoaPods pod name, with `cyl_` prepended when the pod name does not start with CYL.

| Repository (pod) | Flutter package |
|:---|:---|
| CYLTabBarController (this repository, first) | `cyl_tab_bar_controller` |
| CYLTableViewPlaceHolder | `cyl_table_view_place_holder` |
| CYLSearchViewController | `cyl_search_view_controller` |
| CollectionViewClassifyMenu | `cyl_collection_view_classify_menu` |
| CYLDeallocBlockExecutor | `cyl_dealloc_block_executor` (unchanged) |

## Scope correction (owner, later on 2026-12-08)

"Naming uniformity, this time only the package name, no code change." So the folder, the pubspec name, `lib/cyl_tab_bar_controller.dart`, the Dart imports, the iOS SwiftPM folder and package (the Flutter tool looks for `ios/<package>/Package.swift`), the example package names, the HarmonyOS package, docs, scripts and CI paths carry the new name; the Android package, namespace, plugin classes, channel and view type names, example application ids and bundle ids keep their old values (`com.cyl.tabbar.flutter_cyltabbar`, `FlutterCyltabbarPlugin`, `flutter_cyltabbar/CYLTabBar`).

## Plan and checks

1. Branch `refactor/flutter-cyl-tab-bar-controller`, on top of `fix/flutter-cyltabbar-jitpack` (PR 839: JitPack fix, bump to 1.101.1; the pub.dev version equals the tag, so the first version of the new package is 1.101.1). PR target: that branch (git.md).
2. Generate the plugin shape with `flutter create --template=plugin --org com.cyl --platforms=android,ios cyl_tab_bar_controller` in a temporary folder and copy every name from it.
3. Rename every Flutter identifier that carries the old name (folder, pubspec, Dart library and imports, Android package, namespace, plugin class, iOS podspec and Package.swift, channel names, platform view types, example app ids, workflows, publish scripts, sonar config, README, docs, AGENTS.md); CHANGELOG gets a migration note. The native core classes (`CYLTabBarController`, `CYLBadge`, ...) are not renamed.
4. The JitPack repository goes into `rootProject.allprojects {}` (already done in PR 839).
5. Acceptance (owner): (1) `git grep -niE 'flutter_?cyl|flutter_cyltabbar'` finds only CHANGELOG history and the migration note; (2) a fresh app on a copy of only the package folder builds: `flutter build apk --debug` (Windows) and `flutter build ios --simulator --no-codesign` (Mac); (3) the fresh app runs on a simulator / emulator of this session: the native view renders and one channel call answers, with a screenshot; (4) `flutter pub deps` has no `flutter_cyl*` package, `flutter pub publish --dry-run` has 0 warnings, local cheap CI checks pass before every push.
6. Publish (the owner approves each outward step): after the merge, publish the first version by hand (`dart pub publish`), the owner turns on automated publishing (repository `ChenYilong/CYLTabBarController`, tag pattern `{{version}}`, "require environment" off), tag the same version with `scripts/release.sh tag` (the publish job skips a version that is already live), the owner marks `flutter_cyltabbar` discontinued. When `https://pub.dev/api/packages/cyl_tab_bar_controller` answers 200, message the sessions of CYLTableViewPlaceHolder and CYLSearchViewController with the version and the commit.

## Status

| Item | State |
|:---|:---|
| Log written | 2026-12-08 |
| Rename | DONE in the repository (2 commits: moves, then contents). Checked on Windows: `flutter analyze` 9 infos as before the rename, `flutter test` 21 passed, `flutter pub publish --dry-run` 0 warnings, `flutter pub deps` has no `flutter_cyl*`; a fresh app on a copy of only the package folder builds an apk, runs on emulator-5556, the native bar renders and a tap reaches Dart as `onTabSelect(2, three)` (no MissingPluginException; the app needs `FlutterFragmentActivity`, as before). `scripts/check-badge-keys.py`, `check-license-notices.py`, `sync-example-shared.py --check` pass; `check-public-api-comments.py` fails with 109 comments before and after (not caused by the rename) |
| iOS | TODO (Mac session): `flutter build ios --simulator --no-codesign` on the copied folder and a simulator run; the plugin has no podspec (SwiftPM only), unlike the owner's shape list |
| Publish | TODO (owner approves each step): after the merge, `dart pub publish` by hand, automated publishing on pub.dev, tag, discontinue `flutter_cyltabbar` |
| Open pull requests at the start | 838 (duplicate Flutter JitPack fix and bump by another session), 839, 836, 813; the owner ordered this new branch and pull request, so the "more than two" ask is answered |
