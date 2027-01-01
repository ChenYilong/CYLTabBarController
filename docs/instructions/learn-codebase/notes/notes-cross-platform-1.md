# Cross-platform components: React Native, Flutter, Flutter HarmonyOS (area note 1)

- commit read: e63965aa3 (branch master; diff base 05448162) · update of 2026-12-31 read at c83110378 (section at the end)
- date: 2026-12-16
- status: unverified (static reading only; nothing was built, run or tested)
- area: CrossPlatform/react-native-cyltabbar, CrossPlatform/flutter_cyltabbar, CrossPlatform/flutter_cyltabbar_ohos
- previous content of this file: it held the observation dump about Android contrast lifting, the WeChat mini program and HarmonyOS contrast rounding (not part of this area). It was replaced; git history keeps it. Those topics belong to the Android, HarmonyOS and mini program notes.
- scope of this reading: every file of the area that changed since 05448162 and is project-owned source. The core libraries and their tests were read in full; the large example apps were NOT read (see the coverage table, "lines read 0"). Rows updated after e63965aa3: the two replaced test files (now `.swift`), the shortened `CYLFirebaseRemoteConfig.m`, and the new rows for `CYLFirebaseRemoteConfig.swift`, `CyltabbarAnimationViewTestSupport.{h,mm}` and `CYLBridgeTestSupport.swift`.

## 1. What the area is and how it is built

Three thin wrappers around the native host view of CYLTabBarController (iOS `CYLTabBarHostView`, Android `com.cyl.tabbar.CYLTabBarHostView`) and around `CYLAnimatedItemView` (the cross-platform engine, docs/Animated-Item.md "Engine API across platforms"). No tab bar or animation logic lives in Dart or TypeScript: JS/Dart build a configuration (JSON with the same keys as the native configuration file) and forward props; the native side owns everything.

### 1.1 React Native (`CrossPlatform/react-native-cyltabbar`)

- npm name `cyl-tab-bar-controller-react-native` 1.101.2 (package.json). Fabric (new architecture only) components, codegen name `CyltabbarViewSpec`, two components: `CyltabbarView` (the tab bar) and `CyltabbarAnimationView` (one animated item). React Native 0.88.0, React 19.3.0 (devDependencies; peer deps "*"). Build tool: react-native-builder-bob, yarn 4.18.1 workspace with three examples (`example`, `example-pag`, `example-rive`).
- JS (src/): `CyltabbarView.native.tsx` exports `CYLTabBar` (+ types), `CYLAnimationView.native.tsx` exports `CYLAnimationView`, `animationURLWithOptions`, `cylBadgeNativeProps`, `CYLBadgeAttributeKey`, the constants `cylAnimatedItemCornerRadiusCapsule` (1000) and `cylAnimatedItemLiquidGlassContentInset` (14). `CYLAnimationView.tsx` (non-native) throws "only supported on iOS and Android". `index.tsx` re-exports. The `CyltabbarView.tsx` non-native twin was not in the diff (unchanged).
- `buildConfiguration(props)` (exported from CyltabbarView.native.tsx) maps props to configuration keys with a 'truthy' / 'defined' rule table (CONTROLLER_KEYS, ITEM_KEYS, PLUS_BUTTON_KEYS); images given as `require()` become Metro URIs via `Image.resolveAssetSource`; the free-form `configuration` prop wins over all other props. The result is `JSON.stringify`ed into the native prop `configuration` (memoised on 13 props only: items, styleType, plusButton, configuration, configurationRoute, manifestRoute, userInterfaceStyle, tapAnimation, swipeToSwitchTab, animationSpeed, iconRenderingMode, iconColor, selectedIconColor).
- iOS (ios/): Objective-C++ `CyltabbarView.mm` and `CyltabbarAnimationView.mm` are compiled WITHOUT Clang modules (they clash with React's headers), so they only see the plain-Objective-C protocols of `CyltabbarSwiftBridge.h` (`CYLRNHostView`, `CYLRNAnimatedItem`, `CYLRNAnimationPlayer`). Only `CyltabbarSwiftBridge.m` (modules on) imports the Swift modules and creates the Swift views (`CYLRNMakeHostView`, `CYLRNMakeAnimatedItem`), casting by selector (no compiler check). Two build paths: CocoaPods podspec `Cyltabbar.podspec` (depends on pod `CYLTabBarController`; HEADER_SEARCH_PATHS lists the four "Swift Compatibility Header" folders: CYLTabBarController, CYLAnimatedItem, CYLBadge, CYLUtils) and Swift Package Manager `Package.swift` (swift-tools 6.1, iOS 15.1, depends on CYLTabBarController-Swift from 1.100.6: products CYLTabBarController, CYLAnimatedItem, CYLBadge, CYLUtilsKit; the target path is "." with an exclude list, sources are six files; unsafeFlags prefix header `react-native-spm-prefix.h`). `spm-cli-config.js` + `spm-run-ios.sh` exist because the examples have no Podfile (CLI finds ios folder by Podfile).
- Android (android/): Kotlin; `CyltabbarViewManager`/`CyltabbarView` (a `CYLTabBarHostView` subclass with `ReactPointerEventsView` BOX_NONE) and `CyltabbarAnimationViewManager`/`CyltabbarAnimationView` (FrameLayout around `CYLAnimatedItemView`). `build.gradle`: inside this repository (when ../../../Example-Android/cyltabbar/src/main/kotlin exists) it COMPILES the local library sources (cyltabbar, tabpages, and cylanimateditem + cylutils + cylbadge unless :cylanimateditem is provided by the app/included build, or `cylAnimatedItemProvided=true`) and adds consumer ProGuard rules; elsewhere it uses `io.github.chenyilong:cyl-tab-bar-controller:${cylAndroidVersion}` (default 1.101.1). Property switches: `cylAndroidRoot`, `cylAndroidVersion`, `cylAnimatedItemProvided`, `cylBadgeAnimationDisabled` (sets bool resource cyl_badge_animation_disabled). JitPack is needed for com.github.ChenYilong.CYLDeallocBlockExecutor (core 1.4.0).
- Tests: Jest `src/__tests__/animationView.test.tsx` (reads shared fixture `CrossPlatform/animated-item-fixtures/source-options.json` via `../../../animated-item-fixtures`, and greps the codegen spec text for frozen names/defaults); example demo tests (RemoteConfigDemo/Firebase/Skin); XCTest `example-rive/ios/CyltabbarExampleTests/CyltabbarAnimationViewTests.swift` (with the C++ plumbing in `CyltabbarAnimationViewTestSupport.{h,mm}` and the fake player and factory shared with Flutter in `CrossPlatform/ios-test-support/CYLBridgeTestSupport.swift`).

### 1.2 Flutter (`CrossPlatform/flutter_cyltabbar`, pub package `cyl_tab_bar_controller` 1.101.2)

- The folder keeps the old name; since 1.101.1 the package is `cyl_tab_bar_controller` (import `package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart`; the old package `flutter_cyltabbar` is discontinued, CHANGELOG 1.101.1). The Android plugin package (`com.cyl.tabbar.flutter_cyltabbar`), plugin class `FlutterCyltabbarPlugin` and channel names (`flutter_cyltabbar/...`) were NOT renamed.
- Dart (lib/src): `cyl_tab_bar.dart` (`CYLTabBar`, `CYLTabBarItem`, `CYLTabBarPlusButton`, `CYLTabBarBadge`, `CYLTabBarImage`, `CYLTabBarBadgeAnimation`, `cylParseLifecycleEvent`), `cyl_animation_view.dart` (`CYLAnimationView`, `CYLAnimationController`, `animationURLWithOptions`, constants, enums `CYLAnimatedItemBackgroundStyle`, `CYLAnimationRenderingMode`), `cyl_badge_attribute_key.dart`, `cyl_touch_regions.dart` (unchanged, internal). Barrel: lib/cyl_tab_bar_controller.dart exports cyl_tab_bar.dart and cyl_animation_view.dart (the latter re-exports the badge keys). `CYLTouchRegions` is not exported.
- Platform views: iOS `UiKitView`; Android `PlatformViewLink` + `initExpensiveAndroidView` (hybrid composition; the activity must be a `FlutterFragmentActivity`, logged as error otherwise); other platforms: `CYLTabBar.platformViewBuilder` (static hook, set by the OHOS package) or `SizedBox.shrink()`. The animation view returns `SizedBox.shrink()` on every other platform (no OHOS builder for it).
- iOS (ios/cyl_tab_bar_controller): one Objective-C file `FlutterCyltabbarPlugin.m` (679 lines) holding the plugin, two factories and two platform views (`CYLFlutterTabBarView`, `CYLFlutterAnimationView`). SwiftPM manifest `Package.swift` (swift-tools 5.9, iOS 15.0, product `cyl-tab-bar-controller`, depends on CYLTabBarController-Swift from 1.100.4: products CYLTabBarController and CYLAnimatedItem). Guarded by `CYL_FLUTTER_ANIMATION_AVAILABLE` (0 without the CYLAnimatedItem module: the animation view stays empty and every call returns not-implemented).
- Android (android/): Kotlin `CYLFlutterTabBarView` (CYLTabBarHostView), `CYLFlutterAnimationView` (FrameLayout around CYLAnimatedItemView), `CYLFlutterStillImage`, plus `FlutterCyltabbarPlugin.kt` (unchanged, not read). `build.gradle.kts` mirrors the RN gradle logic (local sources vs published artifact, B9 guard, JitPack regex filter); it hard-codes AGP 9.1.1 and Kotlin 2.4.0 in its own buildscript, compileSdk 36, minSdk 24, Java 17; group `com.cyl.tabbar.flutter_cyltabbar` and version `0.1.0` (stale vs pubspec).
- Tests: `test/cyl_tab_bar_test.dart`, `cyl_animation_view_test.dart` (also reads ../animated-item-fixtures/source-options.json), `cyl_touch_regions_test.dart`; example tests for the Remote Config demo; iOS XCTest `example/ios/RunnerTests/FlutterAnimationViewTests.swift` (with `CYLFakeMessenger` and `CYLFakeRegistrar`; the fake factory and player are in `CrossPlatform/ios-test-support/CYLBridgeTestSupport.swift`; reads private ivar `_item` and `animationSource` by KVC; asserts selection/playing/restart-token rules, item background, border, onResourceMissing once per resource).
- Examples: `example` (main demo; Remote Config demo with a fake server and an optional Firebase source; assets from Example/Classes/Other/LottieResources and Example-SwiftUI-Rive/AnimatedApp/RiveAssets), `example_pag` (twin of Example-PAG; needs .pag files fetched with scripts/fetch-animation-resources.py), `example_rive` (Rive + SVGA, a course app). Each iOS example has a local SwiftPM package `CYLTabBarTraits` that asks for traits (Rive, PAG, SVGA) because an Xcode project cannot name package traits; it also names the engine packages directly (workaround for "exhausted attempts to resolve the dependencies graph" on Swift 6.3). Flutter examples keep `objectVersion = 54`; the RN examples 46 (checked in source; matches cyl-xcode-compat).

### 1.3 Flutter HarmonyOS (`CrossPlatform/flutter_cyltabbar_ohos`, package `cyl_tab_bar_controller_ohos` 0.1.0, publish_to none)

- Federated implementation (`implements: cyl_tab_bar_controller`, `dartPluginClass: FlutterCyltabbarOhos`, `pluginClass: FlutterCyltabbarOhosPlugin`). Dart: `FlutterCyltabbarOhos.registerWith()` sets `CYLTabBar.platformViewBuilder` to an `OhosView`; it rewrites the string `"asset:` to `"asset:flutter_assets/` inside the `configuration` creation parameter only.
- ArkTS (`ohos/src/main/ets/components/plugin/FlutterCyltabbarOhosPlugin.ets`, 177 lines, "never compiled"): registers view type `flutter_cyltabbar/CYLTabBar`; the platform view parses the JSON with `CYLTabBarConfigurationParser` and renders the HarmonyOS `CYLTabBarController` (npm-style dependency `cyl-tab-bar-controller` = `file:../../harmonyos-cyltabbar/cyltabbar` in oh-package.json5). Handled methods: `setConfiguration`, `setSelectedIndex`, `setTabBarHidden`; event: `onTabSelect` only. Every other method returns success silently ("Dart does not await these calls"). Not handled: plus button page/badge, badges, covers, language, login, manifest, playback, touch rectangles, layout height (`onTabBarLayout` is never sent, so the Dart widget keeps its default height 83).
- Marked UNVERIFIED in pubspec description, Dart doc and ArkTS header. The folder tracks generated `.dart_tool/` files (see leads).

## 2. Public API and configuration keys

### 2.1 Tab bar view (RN `CYLTabBar` props = Flutter `CYLTabBar` fields, same names unless noted)

Configuration builders: styleType (`CYLTabBarControllerStyleType`: default | system | flatDesign | liquidGlass), userInterfaceStyle (light|dark|system), tapAnimation (`...TabButtonTapAnimation`), swipeToSwitchTab, animationSpeed (`...TabBarItemAnimationSpeed`, read when the bar is built: changing it rebuilds), iconRenderingMode / iconColor / selectedIconColor (issue #787; item values win), items (`CYLTabBarControllerTabBarItemsAttributes`), plusButton (`CYLTabBarControllerPlusButton`: image, selectedImage, backgroundImage, size, imageSize, title, titleColor, selectedTitleColor, titleFont, index, centerYMultiplier, centerYOffset, alignsTitle, keepsTitleVisible, showsSelection, identifier, pageIdentifier), configurationRoute (`CYLTabBarControllerConfigurationRoute`), manifestRoute (`...ManifestRoute`), free-form configuration map (wins over everything). Runtime props: selectedIndex (-1 = leave to the user), badgeValues, plusButtonBadgeValue, badgeAnimation (index of 10 names), badgeStyles, plusButtonBadge (RN prop name; native prop `plusButtonBadgeStyle`), tabCoverImages / tabCoverDarkImages, loggedIn (RN native prop `loginState` -1/0/1), language, tabBarHidden, memoryWarningRequest, playbackSpeed, playbackLoops, playAllRequest, animationsPaused, titlePositionAdjustment [dx, dy], manifestURL. Events: onTabSelect(index, identifier) (plus button page gives -1), onPlusButtonPress, onTabLongPress(index, identifier, title) (plus = -1), onLoginRequest, onLoginStateChange, onMemoryWarning(report), onLifecycleEvent(name, userInfo map), onManifestApply(source: remote|cache|embedded), onManifestFail(message). RN only: onBottomOverlayInsetChange(height, 0 while hidden) (JS-side, from onTabBarLayout; marked UNVERIFIED). Flutter only: static `platformViewBuilder`, `CYLTabBarImage.asset(path)` => value `flutter-asset:<path>` (resolved natively with 2.0x/3.0x variants), `CYLTabBarImage.name` (native name, `system:house.fill` on iOS, drawable on Android).

Native Flutter channel (`flutter_cyltabbar/CYLTabBar/<viewId>`): Dart to native: setConfiguration, setSelectedIndex, setBadgeValues, setPlusButtonBadgeValue, setBadgeAnimation, setBadgeStyles, setPlusButtonBadge, setTabCoverImages, setTabCoverDarkImages, setLoggedIn, setTabBarHidden, setPlaybackSpeed, setPlaybackLoops, playAllAnimations, setAnimationsPaused, setTitlePositionAdjustment, simulateMemoryWarning (returns the report String), setLanguage, setManifestURL. Native to Dart: onTabSelect, onPlusButtonPress, onTabBarLayout (height), onTouchableRects ([[x,y,w,h]...]), onTabLongPress, onLoginRequest, onLoginStateChange, onManifestApply, onManifestFail, onLifecycleEvent. Creation params: configuration (JSON string), selectedIndex, badgeValues, plusButtonBadgeValue, badgeAnimation, badgeStyles, plusButtonBadge, tabCoverImages, tabCoverDarkImages, loggedIn, language, tabBarHidden, playbackSpeed, playbackLoops, titlePositionAdjustment, manifestURL.

### 2.2 Animation view (RN `CYLAnimationView` = Flutter `CYLAnimationView`)

Props: file (+ options map written to the URL fragment, sorted by code unit, percent-encoded, empty values dropped; same output on both platforms and checked against the shared fixture), playing, selected, animationSpeed (1), animationLoops, animationRestartToken (the value at creation is not a restart), drivesAnimationPlayback (default true), showsImageWhenAnimationEnds, image (still image, resolved like the file; without it the library placeholder is shown, "HarmonyOS rule"), iconSize (0/null fills), tintColor (null = built-in, never forced), animationTint ("title" | #RRGGBB[AA]), animationDarkTint, animationRenderingMode (automatic | alwaysTemplate | alwaysOriginal; also written as URL option `renderingMode=` unless automatic or already present), itemBackgroundStyle (flat | liquidGlass), itemBackgroundColor, itemCornerRadius (null/negative = unset; 1000 = capsule), itemContentHorizontalInset (unset: 14 on drawn glass, 0 flat), itemBorderWidth, itemBorderColor, badgeValue (null/undefined none, '' dot, text), badgeAttributes (keys of `CYLBadgeAttributeKey`: value, color, animation, radius, centerOffset, textColor, font, borderColor, borderWidth, maximumNumber, respectsReduceMotion, minimumSize, contentInsets, accessibilityDescription), reservesBadgeSpace. Events: onAnimationLoaded, onAnimationFailed, onAnimationEnd (play-once only), onResourceMissing({resource, reason}: "not found" | "unreadable" | "decode failed" | "engine library missing", once per resource). Commands (RN ref handle / Flutter `CYLAnimationController`): play, stopAtProgress(0..1), restart.
RN codegen detail: a badge travels as three internal props `badgeValue` (default ''), `badgeHidden` (default true), `badgeAttributesJSON` (string); `cylBadgeNativeProps` builds them. Codegen sentinel defaults: itemCornerRadius -1, itemContentHorizontalInset -1.
Flutter channel (`flutter_cyltabbar/CYLAnimationView/<viewId>`) methods: setSource, setSelected, setAnimationSpeed, setAnimationLoops, setAnimationRestartToken, setDrivesAnimationPlayback, setShowsImageWhenAnimationEnds, setImage, setPlaying, setIconSize, setTintColor, setAnimationTint, setAnimationDarkTint, setAnimationRenderingMode, setItemBackgroundStyle, setItemBackgroundColor, setItemCornerRadius, setItemContentHorizontalInset, setItemBorderWidth, setItemBorderColor, setBadge ({value, attributes}), setReservesBadgeSpace, commands play, stopAtProgress, restart; native callbacks onAnimationLoaded, onAnimationFailed, onAnimationEnd, onResourceMissing. Colors are ARGB ints (`Color.toARGB32()`).

### 2.3 Build/config switches

Android Gradle properties (both packages): cylAndroidRoot, cylAndroidVersion (default 1.101.1), cylAnimatedItemProvided, cylBadgeAnimationDisabled. iOS: SwiftPM traits via the app's local CYLTabBarTraits package (Rive, PAG, SVGA); CocoaPods subspecs for the RN pod path. Flutter example enables `enable-swift-package-manager: true`.

## 3. Behaviours and invariants docs/ or skills should state

1. Pages are never drawn by the component: only the bar (plus what rises above it). Flutter/RN host pages and switch them in onTabSelect. The Flutter widget height is reported by the native side (onTabBarLayout, default 83, only changes when the delta is at least 0.5); on Android and Flutter `heightIncludesOverflow = true` so the plus button area is part of the widget; RN Android sets the same.
2. Touch model: Flutter hit-tests via native-reported rects (`onTouchableRects`, `CYLTouchRegions`): outside the rects taps pass to widgets below; before the first report the whole view takes taps. RN: iOS `hitTest` forwards touches outside the bounds to the host view; Android uses pointerEvents BOX_NONE.
3. Config changes: Flutter re-sends `setConfiguration` only when the encoded JSON string differs, and resends after creation if the config changed before the native view reported its id (`_creationConfigurationJSON`). Language is applied BEFORE the configuration, manifestURL AFTER it (manifest keys sit under the app's keys; the other props and configuration win over a manifest).
4. Login: loggedIn null/undefined = use the library-cached state (resetLoggedIn); a bool sets it. RN encodes it as loginState -1/0/1.
5. Request counters: memoryWarningRequest and playAllRequest act only when the value INCREASES (Flutter: compared with the old widget; RN: compared with the last handled value in the native view, starting at 0 - see lead 6).
6. Animation view contract: with drivesAnimationPlayback true, selection plays from the resting frame and deselection stops at resting progress (iOS: bridge implements `followSelection`; a selected item that becomes ready also plays); with false the host plays via commands, but `playing` and restart tokens still act and the end event is still forwarded. `playing` true blocks the selection rule. The restart token is read-only on iOS (core increments it), so the bridges compare and call restartAnimation(); Android assigns the token.
7. Image/source resolution: file name in the app (iOS main bundle, Android assets), absolute path, file:// or URL; http(s) images are downloaded off the main thread and applied only if the value did not change meanwhile (iOS: string compare; Android: request counter). Options in the fragment are preserved when a bundle file name is turned into a file URL.
8. Android Flutter animation view with a badge: the Dart widget enlarges the platform view by 16 logical px on every side (cylAnimationViewBadgeOverflow) and the native container pads by 16 dp, so the badge can draw outside the item; the constants in Dart and Kotlin must stay equal. Badges are drawn by the native item, never by a Flutter widget.
9. Setting the badge only on change (Dart compares value + attributes; RN compares value/JSON natively) so the badge animation does not replay on every build.
10. iOS CocoaPods RN build needs the SVGAPlayer header declared before the generated Swift header when the SVGA subspec is used; import order of generated Swift headers is bottom layer first (CYLUtilsKit, CYLBadge, CYLAnimatedItem, CYLTabBarController).
11. Flutter on Android: the library sources are compiled into the plugin when the repository layout is present; an app that already has :cylanimateditem must use it (the plugin detects module, included build or `cylAnimatedItemProvided`) or the component is packaged twice (docs/Animated-Item.md bug B9).
12. Flutter OHOS is a stub: only configuration, selected index, hidden flag and tab selection work; docs must not promise the rest.
13. Names after the 1.101.1 rename: Flutter package `cyl_tab_bar_controller`, HarmonyOS federated package `cyl_tab_bar_controller_ohos` (folder `flutter_cyltabbar_ohos`), RN `cyl-tab-bar-controller-react-native` (folder `react-native-cyltabbar`, codegen/pod names `Cyltabbar*` unchanged), SwiftPM product `cyl-tab-bar-controller`, Maven `io.github.chenyilong:cyl-tab-bar-controller`. Channel names and the Android package keep `flutter_cyltabbar`.
14. Version floors disagree (see lead 9): Flutter SwiftPM manifest 1.100.4, RN SwiftPM manifest and the example trait packages 1.100.6, Android default artifact 1.101.1, package version 1.101.2.

## 4. Defects and leads

Status key: unverified | checked in source | reproduced (none reproduced; nothing was run).

1. README of the RN package shows `import { CyltabbarView } ...; <CyltabbarView color="#32a852" />` (create-react-native-library boilerplate). `src/index.tsx` exports `CYLTabBar`, not `CyltabbarView`, and there is no `color` prop. The README also links CONTRIBUTING.md and CODE_OF_CONDUCT.md (existence not checked). Status: checked in source.
2. `flutter_cyltabbar/README.md`: title still "flutter_cyltabbar", boilerplate "Getting Started"; `CHANGELOG.md` keeps a "0.0.1 * TODO: Describe initial release." entry; example pubspec and example Dart comments still say "flutter_cyltabbar plugin/package". AGENTS.md asks to check docs for stale TODO notes. Status: checked in source.
3. Stale header comments: `CyltabbarAnimationView.mm` top comment lists only the old prop set (no image, showsImageWhenAnimationEnds, tints, badge, resource-missing event); `FlutterCyltabbarPlugin.m` doc block and the Android Kotlin KDoc list a subset of the methods (missing setAnimationTint, setAnimationDarkTint, setAnimationRenderingMode, setBadge, setReservesBadgeSpace, setItemContentHorizontalInset on some). The code is the truth. Status: checked in source.
4. Invalid configuration handling differs by platform: Flutter Android (`CYLFlutterTabBarView`) and RN Android (`applyConfigurationJSON`) set `configuration = null` when `setConfigurationJSON` returns false (the bar disappears); Flutter iOS and RN iOS ignore the return value (keep the last bar). OHOS keeps the last configuration. Docs should state one rule. Status: checked in source (behaviour of the native setter not run).
5. Flutter `CYLAnimationView` does not re-sync a prop that changed between the first build (creation params) and the platform view's creation callback, whereas `CYLTabBar` does (`_creationConfigurationJSON`). A later widget update only sends diffs against the previous widget, so such a change could be lost. Status: unverified (reasoned from `didUpdateWidget` and `_created`).
6. RN request props fire at mount: in both native views the handled value starts at 0 (iOS `_memoryWarningRequest`/`_playAllRequest`; Android property setters with default 0), so mounting or recycling a view whose prop is already greater than 0 simulates a memory warning / plays all animations once. iOS `prepareForRecycle` resets both to 0 on purpose. Flutter does not (it compares old and new widget). Status: checked in source (effect not run).
7. RN iOS `CyltabbarView.prepareForRecycle` does not reset `language`, `badgeAnimationType` or `animationsPaused` (props set every update, so likely harmless) and `CyltabbarAnimationView.prepareForRecycle` keeps `_badgeValue`/`_badgeAttributesJSON` with the item's badge (consistent). Status: unverified.
8. Android still-image loader (Flutter `CYLFlutterStillImage`, RN `CyltabbarStillImage`, identical code duplicated): `URI.toURL().openStream()` has no connect/read timeout, a new `Thread` per URL, no size down-sampling, no cancel; the request counter only drops stale results. Status: checked in source; impact unverified.
9. Version/name drift: Flutter `android/build.gradle.kts` `version = "0.1.0"` vs package 1.101.2; both Gradle files default `cylAndroidVersion` 1.101.1 vs package 1.101.2 (CHANGELOG 1.101.2 says "No Flutter change"); SwiftPM floors 1.100.4 (Flutter) vs 1.100.6 (RN, trait packages); `flutter_cyltabbar_ohos` pubspec sdk ^3.11.0 vs main ^3.13.7; ohos `oh-package.json5` description still says "flutter_cyltabbar Flutter plugin". Status: checked in source.
10. HarmonyOS asset images: `CYLTabBarImage.asset` produces `flutter-asset:<path>`, but `FlutterCyltabbarOhos` only rewrites `"asset:` (it needs the quote directly before `asset:`, so `"flutter-asset:...` is never matched) and the ArkTS plugin has no `flutter-asset:` handling. Whether the HarmonyOS library resolves that prefix itself was not checked. Status: unverified.
11. Tracked generated files in `flutter_cyltabbar_ohos/.dart_tool/` (package_config.json, package_graph.json, version) were committed; package_config.json contains absolute Windows user-profile pub-cache paths with a personal name (10 matches). Hygiene/privacy lead: remove from git and add to .gitignore (check .gitignore and the secrets/PII scan). Status: checked in source (not reproduced; the path is deliberately not quoted here).
12. Dart casts `arguments['index'] as int` in `onTabSelect`/`onTabLongPress`/`onLoginRequest` without a null check; a malformed native payload throws inside the channel handler. Low risk. Status: unverified.
13. Flutter Android plugin pins AGP 9.1.1 and Kotlin 2.4.0 in its own buildscript classpath; a host app on other versions may conflict. RN uses the root project's ext values. Status: unverified.
14. `CyltabbarView` JS memo omits non-config props on purpose, but note that `animationSpeed` (configuration key) and `playbackSpeed` (live) are different props with different update paths; `example/README.md` still says SPM iOS is UNVERIFIED 2026-12-06 while the pag/rive example READMEs say built (not launched) 2026-12-10/12. Doc consistency. Status: checked in source.
15. `FlutterAnimationViewTests.swift` depends on private names (class `CYLFlutterAnimationView`, ivar `_item`, KVC key `animationSource`); renaming them breaks the tests silently at runtime (NSClassFromString/KVC), not at compile time. Status: checked in source.
16. RN Android `CyltabbarAnimationView.applyAnimationRenderingMode` falls back to `Automatic` when parse returns null, Flutter Android passes the parse result directly (nullability of `CYLAnimationRenderingMode.parse` not checked). Status: unverified.
17. The example iOS Package.swift for RN `example` and `example-pag` name only Rive (+SVGA for rive) traits; not checked against what the example apps actually use. The large example apps were not read. Status: unverified.

## 5. Open questions

- Does docs/Flutter-Component.md or docs/React-Native-Component.md state the version floors, the invalid-configuration rule (lead 4), the request-prop mount behaviour (lead 6) and that `CYLAnimationView` does nothing on HarmonyOS (no platformViewBuilder for it)?
- Does the HarmonyOS library accept the `flutter-asset:` prefix (lead 10)? Is `onTabBarLayout` needed for OHOS so the Dart widget gets the right height?
- Is the Flutter Android plugin class `FlutterCyltabbarPlugin.kt` (unchanged, not read) registering both view factories and passing a `FragmentActivity` correctly for the new animation view?
- Why does the OHOS Dart package depend on the main package by path while its own SDK floor is lower (^3.11.0)?
- Should the Flutter folder names be renamed to match the new package names, or is the old folder name a permanent exception?

## 6. For skills and docs (not edited; report only)

- No skill under .agents/skills was found wrong for this area. cyl-xcode-compat (Flutter example objectVersion 54, RN 46) matches the pbxproj files. cyl-api-map rows for RN/Flutter match the files and channel names.
- Candidate additions: the 20-method tab bar channel and 24-method animation channel (section 2); the badge overflow constant pairing; the RN Swift-bridge rule (no Clang modules in the .mm files); Gradle property names; the trait-package workaround.

## 7. Coverage table (TSV: file, total lines, lines read)

Totals: 177 listed files, 16766 lines; 99 files read in full or in the stated part (9664 lines); 78 files NOT read (large example apps, Android/iOS launch resources, xcconfig, .gitignore of examples, one-line Swift stubs, licenses, the two new Swift test files `FlutterAnimationViewTests.swift`, 357 lines, and `CyltabbarAnimationViewTests.swift`, 388 lines). The listed rows exclude the skipped files below.
Skipped (not source): 37 PNG images, 6 project.pbxproj, 3 xcscheme, 6 storyboards, 3 xcworkspacedata, 16 JSON files (Contents.json, .spm-injected.json, strings.json, tsconfig.json, generated .dart_tool/package_graph.json and the rest of package_config.json) - images, binaries, generated or project-file formats. Lockfiles: none in the diff. Vendored copies: none in the area.

file	total_lines	lines_read
flutter_cyltabbar/CHANGELOG.md	25	25
flutter_cyltabbar/README.md	19	19
flutter_cyltabbar/android/build.gradle.kts	148	148
flutter_cyltabbar/android/settings.gradle.kts	1	1
flutter_cyltabbar/android/src/main/kotlin/com/cyl/tabbar/flutter_cyltabbar/CYLFlutterAnimationView.kt	160	160
flutter_cyltabbar/android/src/main/kotlin/com/cyl/tabbar/flutter_cyltabbar/CYLFlutterStillImage.kt	38	38
flutter_cyltabbar/android/src/main/kotlin/com/cyl/tabbar/flutter_cyltabbar/CYLFlutterTabBarView.kt	162	162
flutter_cyltabbar/example/android/app/build.gradle.kts	81	81
flutter_cyltabbar/example/android/app/src/main/AndroidManifest.xml	52	0
flutter_cyltabbar/example/android/app/src/main/res/drawable-v21/launch_background.xml	8	0
flutter_cyltabbar/example/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
flutter_cyltabbar/example/android/app/src/main/res/drawable/launch_background.xml	8	0
flutter_cyltabbar/example/android/app/src/main/res/values-night-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example/android/app/src/main/res/values-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
flutter_cyltabbar/example/android/build.gradle.kts	42	42
flutter_cyltabbar/example/android/settings.gradle.kts	30	0
flutter_cyltabbar/example/assets/remote_config_demo/template.json	25	25
flutter_cyltabbar/example/ios/CYLTabBarTraits/Package.swift	25	25
flutter_cyltabbar/example/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
flutter_cyltabbar/example/ios/Flutter/Debug.xcconfig	1	0
flutter_cyltabbar/example/ios/Flutter/Release.xcconfig	1	0
flutter_cyltabbar/example/ios/RunnerTests/FlutterAnimationViewTests.swift	357	0
flutter_cyltabbar/example/lib/demo/cyl_badge_tags_page.dart	132	0
flutter_cyltabbar/example/lib/demo/cyl_demo_list.dart	489	0
flutter_cyltabbar/example/lib/main.dart	1096	0
flutter_cyltabbar/example/lib/remote_config_demo.dart	320	0
flutter_cyltabbar/example/lib/remote_config_firebase.dart	58	58
flutter_cyltabbar/example/lib/remote_config_skin.dart	365	0
flutter_cyltabbar/example/pubspec.yaml	99	99
flutter_cyltabbar/example/test/remote_config_demo_test.dart	47	47
flutter_cyltabbar/example/test/remote_config_firebase_test.dart	28	28
flutter_cyltabbar/example/test/remote_config_skin_test.dart	132	132
flutter_cyltabbar/example_pag/README.md	19	19
flutter_cyltabbar/example_pag/android/app/src/main/res/drawable-v21/launch_background.xml	8	0
flutter_cyltabbar/example_pag/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
flutter_cyltabbar/example_pag/android/app/src/main/res/drawable/launch_background.xml	8	0
flutter_cyltabbar/example_pag/android/app/src/main/res/values-night-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example_pag/android/app/src/main/res/values-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example_pag/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
flutter_cyltabbar/example_pag/android/build.gradle.kts	42	42
flutter_cyltabbar/example_pag/ios/CYLTabBarTraits/Package.swift	25	25
flutter_cyltabbar/example_pag/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
flutter_cyltabbar/example_pag/ios/Flutter/Debug.xcconfig	1	0
flutter_cyltabbar/example_pag/ios/Flutter/Profile.xcconfig	1	0
flutter_cyltabbar/example_pag/ios/Flutter/Release.xcconfig	1	0
flutter_cyltabbar/example_pag/lib/main.dart	256	256
flutter_cyltabbar/example_pag/pubspec.yaml	99	99
flutter_cyltabbar/example_rive/android/app/src/main/res/drawable-v21/launch_background.xml	8	0
flutter_cyltabbar/example_rive/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
flutter_cyltabbar/example_rive/android/app/src/main/res/drawable/launch_background.xml	8	0
flutter_cyltabbar/example_rive/android/app/src/main/res/values-night-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example_rive/android/app/src/main/res/values-v31/cyl_launch_styles.xml	9	0
flutter_cyltabbar/example_rive/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
flutter_cyltabbar/example_rive/android/build.gradle.kts	42	42
flutter_cyltabbar/example_rive/ios/CYLTabBarTraits/Package.swift	27	27
flutter_cyltabbar/example_rive/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
flutter_cyltabbar/example_rive/ios/Flutter/Debug.xcconfig	1	0
flutter_cyltabbar/example_rive/ios/Flutter/Profile.xcconfig	1	0
flutter_cyltabbar/example_rive/ios/Flutter/Release.xcconfig	1	0
flutter_cyltabbar/example_rive/lib/main.dart	700	0
flutter_cyltabbar/example_rive/pubspec.yaml	113	113
flutter_cyltabbar/ios/cyl_tab_bar_controller/Package.swift	35	35
flutter_cyltabbar/ios/cyl_tab_bar_controller/Sources/cyl_tab_bar_controller/FlutterCyltabbarPlugin.m	679	679
flutter_cyltabbar/lib/src/cyl_animation_view.dart	403	403
flutter_cyltabbar/lib/src/cyl_badge_attribute_key.dart	51	51
flutter_cyltabbar/lib/src/cyl_tab_bar.dart	635	635
flutter_cyltabbar/pubspec.yaml	71	71
flutter_cyltabbar/test/cyl_animation_view_test.dart	179	179
flutter_cyltabbar/test/cyl_tab_bar_test.dart	100	100
flutter_cyltabbar/test/cyl_touch_regions_test.dart	45	45
flutter_cyltabbar_ohos/.dart_tool/version	0	0
flutter_cyltabbar_ohos/LICENSE	19	0
flutter_cyltabbar_ohos/lib/cyl_tab_bar_controller_ohos.dart	23	23
flutter_cyltabbar_ohos/ohos/.gitignore	10	10
flutter_cyltabbar_ohos/ohos/LICENSE	19	0
flutter_cyltabbar_ohos/ohos/hvigorfile.ts	6	6
flutter_cyltabbar_ohos/ohos/index.ets	3	3
flutter_cyltabbar_ohos/ohos/src/main/ets/components/plugin/FlutterCyltabbarOhosPlugin.ets	177	177
flutter_cyltabbar_ohos/ohos/src/main/module.json5	10	10
flutter_cyltabbar_ohos/pubspec.yaml	22	22
ios-test-support/CYLBridgeTestSupport.swift	105	105
react-native-cyltabbar/.gitignore	75	75
react-native-cyltabbar/Cyltabbar.podspec	38	38
react-native-cyltabbar/Package.swift	64	64
react-native-cyltabbar/README.md	39	39
react-native-cyltabbar/android/build.gradle	126	126
react-native-cyltabbar/android/src/main/java/com/cyltabbar/CyltabbarAnimationView.kt	164	164
react-native-cyltabbar/android/src/main/java/com/cyltabbar/CyltabbarAnimationViewManager.kt	190	190
react-native-cyltabbar/android/src/main/java/com/cyltabbar/CyltabbarStillImage.kt	38	38
react-native-cyltabbar/android/src/main/java/com/cyltabbar/CyltabbarView.kt	157	157
react-native-cyltabbar/android/src/main/java/com/cyltabbar/CyltabbarViewManager.kt	157	157
react-native-cyltabbar/example-pag/.gitignore	72	0
react-native-cyltabbar/example-pag/README.md	93	93
react-native-cyltabbar/example-pag/android/app/src/main/AndroidManifest.xml	28	0
react-native-cyltabbar/example-pag/android/app/src/main/java/cyltabbar/example/MainActivity.kt	32	32
react-native-cyltabbar/example-pag/android/app/src/main/res/drawable/cyl_launch_background.xml	8	0
react-native-cyltabbar/example-pag/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
react-native-cyltabbar/example-pag/android/app/src/main/res/values-v31/cyl_launch_themes.xml	9	0
react-native-cyltabbar/example-pag/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
react-native-cyltabbar/example-pag/android/app/src/main/res/values/cyl_launch_themes.xml	7	0
react-native-cyltabbar/example-pag/android/build.gradle	45	45
react-native-cyltabbar/example-pag/ios/.gitignore	6	0
react-native-cyltabbar/example-pag/ios/CYLTabBarTraits/Package.swift	25	0
react-native-cyltabbar/example-pag/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
react-native-cyltabbar/example-pag/package.json	35	35
react-native-cyltabbar/example-pag/react-native.config.js	16	16
react-native-cyltabbar/example-pag/src/App.tsx	229	229
react-native-cyltabbar/example-rive/.gitignore	72	0
react-native-cyltabbar/example-rive/README.md	91	91
react-native-cyltabbar/example-rive/android/app/src/main/AndroidManifest.xml	30	0
react-native-cyltabbar/example-rive/android/app/src/main/java/cyltabbar/example/MainActivity.kt	32	32
react-native-cyltabbar/example-rive/android/app/src/main/res/drawable/cyl_launch_background.xml	8	0
react-native-cyltabbar/example-rive/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
react-native-cyltabbar/example-rive/android/app/src/main/res/values-v31/cyl_launch_themes.xml	9	0
react-native-cyltabbar/example-rive/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
react-native-cyltabbar/example-rive/android/app/src/main/res/values/cyl_launch_themes.xml	7	0
react-native-cyltabbar/example-rive/android/build.gradle	45	45
react-native-cyltabbar/example-rive/ios/.gitignore	6	0
react-native-cyltabbar/example-rive/ios/CYLTabBarTraits/Package.swift	27	0
react-native-cyltabbar/example-rive/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
react-native-cyltabbar/example-rive/ios/CyltabbarExampleTests/CyltabbarAnimationViewTestSupport.h	40	40
react-native-cyltabbar/example-rive/ios/CyltabbarExampleTests/CyltabbarAnimationViewTestSupport.mm	131	131
react-native-cyltabbar/example-rive/ios/CyltabbarExampleTests/CyltabbarAnimationViewTests.swift	388	0
react-native-cyltabbar/example-rive/package.json	35	35
react-native-cyltabbar/example-rive/react-native.config.js	16	16
react-native-cyltabbar/example-rive/src/App.tsx	610	0
react-native-cyltabbar/example/.gitignore	72	0
react-native-cyltabbar/example/README.md	91	91
react-native-cyltabbar/example/android/app/build.gradle	142	142
react-native-cyltabbar/example/android/app/src/main/AndroidManifest.xml	28	0
react-native-cyltabbar/example/android/app/src/main/java/cyltabbar/example/MainActivity.kt	49	49
react-native-cyltabbar/example/android/app/src/main/res/drawable/cyl_launch_background.xml	8	0
react-native-cyltabbar/example/android/app/src/main/res/drawable/cyl_launch_splash_icon.xml	10	0
react-native-cyltabbar/example/android/app/src/main/res/values-v31/cyl_launch_themes.xml	9	0
react-native-cyltabbar/example/android/app/src/main/res/values/cyl_launch_colors.xml	5	0
react-native-cyltabbar/example/android/app/src/main/res/values/cyl_launch_themes.xml	7	0
react-native-cyltabbar/example/android/build.gradle	47	47
react-native-cyltabbar/example/index.js	21	21
react-native-cyltabbar/example/ios/.gitignore	6	0
react-native-cyltabbar/example/ios/CYLTabBarTraits/Package.swift	25	0
react-native-cyltabbar/example/ios/CYLTabBarTraits/Sources/CYLTabBarTraits/CYLTabBarTraits.swift	1	0
react-native-cyltabbar/example/ios/CyltabbarExample/AppDelegate.swift	20	20
react-native-cyltabbar/example/ios/CyltabbarExample/CYLFirebaseRemoteConfig.m	18	18
react-native-cyltabbar/example/ios/CyltabbarExample/CYLFirebaseRemoteConfig.swift	86	86
react-native-cyltabbar/example/ios/CyltabbarExample/SceneDelegate.swift	70	70
react-native-cyltabbar/example/package.json	38	38
react-native-cyltabbar/example/react-native.config.js	25	25
react-native-cyltabbar/example/src/App.tsx	776	0
react-native-cyltabbar/example/src/CYLSkins.ts	114	114
react-native-cyltabbar/example/src/demo/CYLBadgeTagsPage.tsx	92	0
react-native-cyltabbar/example/src/demo/CYLDemoList.tsx	270	0
react-native-cyltabbar/example/src/demo/RemoteConfigDemo.tsx	296	0
react-native-cyltabbar/example/src/demo/RemoteConfigDemo/template.json	25	25
react-native-cyltabbar/example/src/demo/RemoteConfigFirebase.ts	131	131
react-native-cyltabbar/example/src/demo/RemoteConfigSkin.ts	354	0
react-native-cyltabbar/example/src/demo/__tests__/RemoteConfigDemo.test.ts	49	49
react-native-cyltabbar/example/src/demo/__tests__/RemoteConfigFirebase.test.ts	77	77
react-native-cyltabbar/example/src/demo/__tests__/RemoteConfigSkin.test.ts	142	142
react-native-cyltabbar/ios/CyltabbarAnimationView.mm	340	340
react-native-cyltabbar/ios/CyltabbarSwiftBridge.h	109	109
react-native-cyltabbar/ios/CyltabbarSwiftBridge.m	68	68
react-native-cyltabbar/ios/CyltabbarView.mm	315	315
react-native-cyltabbar/package.json	147	147
react-native-cyltabbar/react-native-spm-prefix.h	10	10
react-native-cyltabbar/spm-cli-config.js	25	25
react-native-cyltabbar/spm-run-ios.sh	30	30
react-native-cyltabbar/src/CYLAnimationView.native.tsx	247	247
react-native-cyltabbar/src/CYLAnimationView.tsx	7	7
react-native-cyltabbar/src/CyltabbarAnimationViewNativeComponent.ts	154	154
react-native-cyltabbar/src/CyltabbarView.native.tsx	530	530
react-native-cyltabbar/src/CyltabbarViewNativeComponent.ts	159	159
react-native-cyltabbar/src/__tests__/animationView.test.tsx	182	182
react-native-cyltabbar/src/index.tsx	12	12
flutter_cyltabbar_ohos/ohos/oh-package.json5	11	11
flutter_cyltabbar_ohos/ohos/build-profile.json5	10	10
flutter_cyltabbar_ohos/.dart_tool/package_config.json	70	8 (head only; generated, see leads)

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified; diff read of the manifests, the React Native README and one iOS trait package. The diff stat shows no Flutter or React Native library source change; example projects were not read.

- Versions 1.110.0: `CrossPlatform/flutter_cyltabbar/pubspec.yaml`, `CrossPlatform/react-native-cyltabbar/package.json`.
- The React Native README now imports `CYLTabBar` with an `items` prop (`CrossPlatform/react-native-cyltabbar/README.md` line 17).
- `example/ios/CYLTabBarTraits/Package.swift` of React Native takes the library by local path (line 14); its comment says it was not built with Xcode since.
