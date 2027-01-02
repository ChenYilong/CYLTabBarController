# iOS core, tests and iOS examples (notes-ios-1)

commit read: e63965aa3 (branch master; previous snapshot 05448162) · update of 2026-12-31 read at c83110378 (section at the end)
date: 2026-12-16
status: unverified. Nothing was built, run or tested. Static reading of a diff only; see "Coverage" for what was and was not read.

Companion file: `notes-ios-2.md` (per-file table: total lines, added lines, how each file was read).

## Coverage (read this first)

- Changed or added files in the area since 05448162 (`git diff --diff-filter=AM`, paths of this area): 427. 62 skipped (binary images, generated Xcode projects and schemes, 34 localization tables with the same 25 new keys, plist and protobuf sample data, test fixture JSON). 365 text files read as a diff.
- The diff is 27.5k lines (about 20.9k added). **The rule "read every line of every changed file" was NOT met.** What was read: (a) 235 files whose change is 14 lines or less (almost all module-import edits), in full; (b) 72 core files as added lines at indent 4 or less plus every [EN] comment, so inner function bodies were skipped; (c) the three giants (`CYLAnimatedItemView.swift` 3816 lines, `UIView+CYLBadgeExtention.swift` 1708, `CYLAnimatedItemStackView.swift` 965) as declarations and [EN] comments only; (d) 55 test and example files as class or test names and the first [EN] comment only. Whole files (not the diff) were not read. Treat statements about function bodies as leads.
- Skipped on purpose, each with its reason, in notes-ios-2.md.

## What the area is and how it is built (changed since 05448162)

**The iOS code is now four modules, not one.** The old single pod was split (docs/Animated-Item-Badge.md, "pod split"; D2 to D8 markers in comments):

| Layer (bottom to top) | Folder | Module / pod | Rule |
| --- | --- | --- | --- |
| Utils | `CYLTabBarController/CYLUtils` | `CYLUtilsKit` (pod CYLUtils) | Bottom layer, sees nothing above it. Only direct user of the lifecycle library CYLDeallocBlockExecutor, which it re-exports (`@_exported import CYLDeallocBlockExecutor`). Owns the animation keys (`CYLAnimationKeys.h`), `CYLUtilsMacros.h` (the single definition of `CYL_SUPPRESS_ARC_PERFORM_SELECTOR_LEAKS`), the Liquid Glass check (`CYLUtils.isLiquidGlassActive()`, `liquidGlassActiveOverride` for tests) and the URL options reader (`CYLAnimationURLOptions.swift`; `CYLTabBarAnimationOptionsFromURL` is an Objective-C forwarder in `CYLAnimationKeys.m` to the Swift reader). |
| Badge | `CYLBadgeView` | `CYLBadge` | Sees only CYLUtils. New: `CYLBadgeAttributeKey`, `CYLBadgeHosting` protocol, `CYLBadgeSwiftInterface.h`, `cyl_applyBadgeAttributes:`. |
| Animated item | `CYLAnimatedItem`, `CYLTabBarItemAnimation`, engines | `CYLAnimatedItem` (SwiftPM: `CYLAnimatedItemSwift`, `CYLAnimatedItemViews`, C target `CYLAnimatedItemEngines`) | Depends on CYLUtils only; never on CYLTabBarController. Macros in `CYLAnimatedItemMacros.h`. |
| Core | `CYLTabBarController/Swift`, headers | `CYLTabBarController` | `CYLTabBarControllerObjCImport.swift` re-exports `CYLAnimatedItem`, `CYLBadge`, `CYLUtilsKit` (`@_exported`). |

- **Each layer has its own Objective-C interface header** for its Swift code: `CYLUtils/CYLSwiftInterface.h` (now only the CYLUtilsKit part: 21 lines added, 64 removed), `CYLBadgeView/CYLBadgeSwiftInterface.h` (new), `CYLTabBarControllerSwiftInterface.h` (new). 35 headers changed their import from `CYLSwiftInterface.h` to `CYLTabBarControllerSwiftInterface.h`, 6 to `CYLBadgeSwiftInterface.h`. Each skips itself with `CYL_SKIP_SWIFT_INTERFACE` when compiled inside the SwiftPM C targets (`CYLTabBarControllerObjC`, `CYLUtilsObjC`, `CYLBadgeObjC`) or inside its own module.
- **SwiftPM scaffolding added**: `CYLTabBarController/Package/{Badge,Utils,ObjC,AnimatedItemEngines}/include/module.modulemap`, placeholder sources (`CYLBadgeObjC.m`, `CYLUtilsObjC.m`, 2 lines each), `CYLBadgeObjCImport.swift`, `CYLUtilsObjCImport.swift`. The header comment of `CYLAnimatedItemEngines.h` says "UNVERIFIED, written without a compiler".
- **90 Swift files** gained `#if canImport(CYLUtilsKit) import CYLUtilsKit #endif` (and `CYLBadge`), and `internal import CYLDeallocBlockExecutor` where they use lifecycle events. Mechanical, no behaviour change.
- **Lifecycle through CYLDeallocBlockExecutor**: layout block (`cyl.core.layoutBlock`, `cyl.core.itemLayoutBlock`, `cyl.core.didLayoutSubViewsBlock` in CYLTabBar), the four appearance callbacks (keyed `.afterSuper` blocks), memory warning (`cyl.core.memoryWarning`), `cyl.core.tabBarItemsReady`, badge event `cyl.badge.didBecomeReady`. Keys with prefix `cyl.core.` belong to the core; only the core's keyed block is re-armed, the app's own invoke-once blocks keep their state.
- **Lottie is Lottie 4 only.** `CYLLottieTabBarItemAnimator.m` lost 176 lines (the lottie-ios 2.x path). `CYLAnimatedItemMacros.h`: `CYL_LOTTIE_SWIFT_AVAILABLE` = `CYL_LOTTIE_SUBSPEC` defined or `<Lottie/Lottie-Swift.h>` found; `CYL_LOTTIE_AVAILABLE` = that or `<Lottie/Lottie.h>`.
- **Tint code moved out of the engine**: `CYLTabBarItemAnimationEngine.m` lost 272 lines; the tint logic is now `CYLTabBarItemAnimationTint.{h,m}` (121 + 466 lines, new, in CYLAnimatedItem); the one-color detector is `CYLTabBarItemAnimationColorCount.{h,m}`. The engine reports failures to `CYLAnimationEngines` by selector (`cyl_reportTabAnimationFailureOfURL:error:owner:`, `cyl_reportTabAnimationNotMadeForURL:owner:`) found with `NSClassFromString`.
- **Player contract extended** (`CYLTabBarItemAnimationPlayer.h`): `pausePlayback`, `resumePlayback`, `supportsSpeed/Loops/Progress/Colors`, `playing`, `speed`, `onEnded`, `applyColors:`; the base player answers from `respondsToSelector:` and gives `-notifyPlaybackEnded` (main queue, never while looping). The playable-view protocol gained optional `cyl_animationViewIsPlaying` and `cyl_setAnimationViewEndHandler:`; GIF, SVGA, PAG, Rive and Rive legacy implement them.

## Public API and configuration keys that are new or changed

Animated item (`CYLAnimatedItemView`, public Swift):
- Background: `itemBackgroundStyle` (.flat default, .liquidGlass), `itemBackgroundColor`, `itemHighlightedBackgroundColor`, `itemCornerRadius` / `itemCornerRadiusNumber` (capsule constant `cylAnimatedItemCornerRadiusCapsule` = 1000), `itemContentHorizontalInset` (+ `resolvedItemContentHorizontalInset`; 14 on drawn glass, 0 flat), `itemBorderWidth`, `itemBorderColor`, `itemGlassTintAlpha`, `itemGlassStyle` (.regular default, .clear), `showsOutlineWhenIncreaseContrast`, `liquidGlassActiveOverride`, `isLiquidGlassActive()`, `defaultGlassTint` (225,222,220; alpha 0.10 light, 0.04 dark), `drawsLiquidGlass`.
- Tint: `animationTint`, `animationDarkTint` (`open dynamic`), `animationRenderingMode` (.automatic, .alwaysTemplate, .alwaysOriginal), inherited variants, `applyInheritedItemAppearance(_:)`.
- Color roles: `CYLAnimatedItemColorRole` (struct; static `.title`, `.icon`, `.animationTint`), `register(_:)`, `setSubclassColor(_:for:role:)`, `setSubclassTitleColor/IconColor`, `applyBuiltInColor`, `CYLAnimatedItemColorLevel` (none, explicit, subclassBuiltIn, componentBuiltIn), `CYLAnimatedItemResolvedColor`.
- Contrast: `CYLAnimatedItemContrast` (pure functions): icon minimum 3, title 4.5, frosted white alpha 0.14, rendered dark glass floor 0.28, default tint share 0.75, lightness step 0.005.
- Playback and events: `onAnimationEnd`, `onAnimationLoaded`, `onAnimationFailed`, `onResourceMissing`, `CYLAnimationEngines.resourceMissingListener` (reasons "not found", "unreadable", "decode failed", "engine library missing"), `showsImageWhenAnimationEnds`, `showsLastFrameWhenSelected`, `respectsReduceMotion`, `disabledWinsImage`, `itemDisabledAnimationAlpha`, `drivesAnimationPlayback`, `pauseAnimation()`, `resumeAnimation()`, `noteAnimationRestart()`, `animationRestartToken`. Deferred builds: 3 per frame; still-image cache (NSCache) keyed by file and look; GPU read-back for Rive stills (`cyl_captureAnimationStill:`); a host that never resumes gets the live view after 2 s.
- Badge on the item: `badgeValue`, `badgeAttributes`, `reservesBadgeSpace`, `isShowingBadge`, `badgeAnchorView`, `mirrorsBadgeInRightToLeft` (true; the flat tab button overrides to false); conforms to `CYLBadgeHosting`.
- `CYLAnimatedItemStackView`: the same background and tint properties plus dividers (`showsDividers`, `dividerColor`, `dividerLength` 20, `dividerSpacingBefore/After`, `appendDivider`, `setDivider(after:)`, `removeDivider(after:)`, `hasDivider(after:)`, `dividerViews`), `move(_:to:)`, `replaceItemViews(_:)`.
- `CYLTabBarController.tabBarItemAnimationRenderingMode`: bar-wide default; applies only to tabs whose URL has no tint or rendering mode (read by the tab button through `cyl_tabBarItemAnimationDefaultRenderingMode`).

Badge component (`CYLBadge`): `CYLBadgeAttributeKey` keys `value, color, animation, radius, centerOffset, textColor, font, borderColor, borderWidth, maximumNumber, respectsReduceMotion, minimumSize, contentInsets, accessibilityDescription`; `cyl_applyBadgeAttributes:`; `cyl_badgeMinimumSize`, `cyl_badgeContentInsets`, `cyl_badgeTextAttributes`, `cyl_badgeAccessibilityDescription` on UIView, UIBarButtonItem, UITabBarItem, UIViewController, UIControl; `cylResetBadgeAttributes(_:)`; `cylSetCustomBadgeAnimation(_:)`; the UITabBarItem badge follows a replaced tab button (3 retries).

Configuration keys (new in `CYLTabBarController.h` and `CYLConstants+Keys.swift`, PR 813): `CYLTabBarControllerConfigurationVersion`, `CYLTabBarControllerBadgeAnimationType`, `CYLTabBarItemBadgeValue`, `CYLTabBarItemBadgeAttributes` (also inside `CYLTabBarControllerPlusButton`), `CYLTabBarItemBadgeBackgroundColor` and `CYLTabBarItemBadgePositionAdjustment` (skin or top level), `CYLTabBarUserInterfaceStyle` ("light", "dark", "system", per skin; theme protocol method `cyl_userInterfaceStyleForTabBarController:`). Rules (1) to (7) are in docs/Configuration-File.md, "Setting badges at initialization". A skin switch restyles configuration badges (color, offset) but never restores a badge value the app changed.

Remote configuration (new `CYLRemoteConfig.swift`, ported from Android with the same names): `CYLRemoteConfigValueType`, `CYLRemoteConfigPayload`, protocol `CYLRemoteConfigSource` (`fetchWithCompletion:`), protocol `CYLRemoteConfigMapper`, `CYLRemoteConfigMappers` (register / unregister; "firebase" built in), `CYLFirebaseRemoteConfigMapper`, `CYLRemoteConfigResult`, `CYLRemoteConfigLoader` (`loadWithDefaults:completion:`; the defaults are the answer at once; version numbers only grow; manifest key `CYLTabBarManifest`). Parser: `+[CYLTabBarConfigurationParser dictionaryWithRemoteConfigValues:error:]`, `versionNumberOfConfiguration:`; `+[CYLTabBarController configurationWithRemoteConfigValues:error:]`. A STRING-typed parameter stays text ("2024", "true", "[Beta]") except keys that only accept a list or dictionary (`containerKeys`). Core does not depend on Firebase; the Firebase SDK adapter is in the example.

Other: `CYLAnimationEventBridge` (`install()`, `setAnimationsPaused(_:)`, `pauseCount`, `resumeCount`, `logsLifecycleMoments(_:)`, `pausesAnimationsWhileUserScrolls(_:)`), installed lazily by the first `CYLAnimatedItemView` through the `CYLAnimationEventBridgeInstaller` class found by name. `CYLTabBarHostView`: `didPostLifecycleEvent`, `tabCoverDarkImages`, `animationsPaused`, badges by identifier. `CYLTabBar`: `cyl_unselectedItemTintColor`, and the app's unselected color is kept out of UIKit on Liquid Glass (issue 855). `UITabBarItem.cyl_tapBlock`. `UIImage cyl_imageWithTemplateImage:tintColor:`. `+cyl_moreTabNoticeForTabNames:plusSlotIndex:` (DEBUG notice; more than five tabs stay supported). `cyl_hideNavigationBarSeparatorIfNeeded` is now deprecated: it does nothing with Liquid Glass.

## Behaviours and invariants docs or skills should state

1. Layer rule: CYLUtils imports nothing above it; CYLBadge only CYLUtils; CYLAnimatedItem only CYLUtils; Core re-exports all three. A new type belongs to the lowest layer that can hold it.
2. A layer above CYLUtils must not import `CYLSwiftInterface.h`; it uses its own interface header (`CYLBadgeSwiftInterface.h`, `CYLTabBarControllerSwiftInterface.h`).
3. Contrast lift applies to explicit, static colors on drawn dark Liquid Glass only; dynamic colors are returned unchanged; light glass is not adapted; flat items are judged against their own fill and are not adapted without one.
4. One tint truth table (`CYLTabBarItemAnimationResolveTint`), the same on iOS, Android, HarmonyOS and the mini program. URL options `tint` ("title" or "#RRGGBB(AA)"), `darkTint`, `renderingMode`; an explicit tint wins over the rendering mode; automatic with a one-color file tints with the icon color, multi-color or undetectable stays original. The one-color detector reads Lottie (tolerance 2; file at most 8 MB) and GIF (98% share; 16 megapixel cap), cached per path, size and mtime; a remote URL is undetectable.
5. A Rive state machine input pass ends by `CYLRiveInputPass`: an input held YES (`activeDuration` 0) has no end; the NO window lasts between 0.05 s and 1.5 s.
6. The Liquid Glass default style is `.regular` (owner decision, 2026-12-14), because `.clear` has no visible edge on a plain white page.
7. Manifest asset downloads: http, https and file only, 30 s timeout, an ephemeral session (not `URLSession.shared`); **every asset needs a `hash`** (owner decision 2026-12-13, PR 813).
8. A page under UIKit "More" has no tab button; its configuration badge goes to its item.
9. PAG is paused by `pausePlayback` (speed 0 kept it rendering every frame); GIF stops its frames and shows the still frame.

## Defects and leads (unverified unless marked)

| # | Lead | Status |
| --- | --- | --- |
| 1 | `CYL_LOTTIE_AVAILABLE` is 1 when only lottie-ios 2.x (`<Lottie/Lottie.h>`) is present, but `CYLLottieTabBarItemAnimator.m` builds a view only under `CYL_LOTTIE_SWIFT_AVAILABLE`; with Lottie 2.x the animator returns nil silently and `CYL_LOTTIE_REQUIRED` gives no deprecation warning. | checked in source (macros lines 36-44; animator lines 107-143); not built |
| 2 | `CYLAnimatedItemEngines.h`, the download code in `CYLTabBarManifest.swift` and the three `CYLTraits/Package.swift` files say "UNVERIFIED, never built". Docs and skills must not call the SwiftPM split or the trait packages verified. | checked in source (comments) |
| 3 | `CYLAnimatedItemView.liquidGlassActiveOverride`, `CYLUtils.liquidGlassActiveOverride` and `CYLLiquidGlass.activeOverride` are three entry points to one `nonisolated(unsafe)` static; a test that sets it and does not reset it leaks into other tests. | unverified |
| 4 | The Rive still read-back and the PAG `makeSnapshot` path call methods through `NSSelectorFromString` and `unsafeBitCast` of an IMP; a signature change in PAG or Rive crashes at run time with no compile error. | unverified (declarations only) |
| 5 | `CYLTabBarItemAnimationEngine.m` finds `CYLAnimationEngines` and its report selectors by name; a rename on the Swift side silences failure reports with no warning. | unverified |
| 6 | The badge option accessors (`cylBadgeMinimumSize` etc.) are copied on UIView, UIBarButtonItem, UITabBarItem, UIViewController and UIControl; the UITabBarItem copy goes through `cyl_perform(NSSelectorFromString("cyl_setBadgeOption:forKey:"))`. Drift risk. | unverified |
| 7 | `cylMoveBadgeToCurrentTabButton` retries 3 times on the main queue; a bar that is not laid out in time leaves the badge on the old button. | unverified |
| 8 | The umbrella headers `CYLBadge.h` and `CYLUtilsKit.h` say "Built on macOS, 2026-11-29" (stale date, harmless). | checked in source |
| 9 | 34 `CYLDemo.strings` files each got the same +25 keys; no key-parity check was run. | unverified |

## Open questions

- Does any header above CYLUtils still import `CYLSwiftInterface.h`? 41 headers moved off it; a tree-wide grep for stragglers was not done.
- `Example-Swift/LocalPackages/CYLTabBarController-Swift` is in the diff as a path that is not a regular file (a symlink or a nested entry). Not opened.
- About 300 new tests exist (counts below); none was run.
- Do the Rive legacy view (282 added lines) and the GPU read-back run on a real device? Comments mention only the simulator.

## Tests and examples (names only)

New or extended tests: AnimatedItemBadge (39), AnimatedItemColorRole (9), AnimatedItemContrast (11), AnimatedItemDefaultTint (16), AnimatedItemIconAlignment (4), AnimatedItemStackTint (21), AnimatedItemSubclassChannel (35), AnimatedItemTintState (22; item background rules), AnimationEngineSwift (25), AnimationEventBridge (7) and LazyInstall (1), ConfigurationBadges (16), FlatDesignDelegate (3; issue 855), FlatDesignTint (23), LayoutBlock (6), RemoteConfigInterfaces (13), RiveInputPass (13), SystemBars (8), TabBarControllerDealloc (2); extensions of HostView, Manifest, Toolkit, Theme and TabBarController tests (Objective-C). Fixtures: three Lottie JSON files (one-color, multi-color, gradient). `Tests/CYLTabBarItemAnimation/` (run.sh, stubs, `main.m`) got stand-ins for `CYLAnimationEngines` and the options entry point.

Examples: `Example-Shared/RemoteConfigDemo/*` (skin demo, twin of the Android demo: fake server, bundled template, https template; the Firebase SDK source lives in the example only), `CYLDemoTagList`, `CYLDemoPlaybackControlsView`; `Example-Rive` pages for the engine API and the tint API; `CYLDefaultTintViewController` (Example); `CYLMessageViewController` teardown demo (`CYLDemoTeardown` releases the tab bar controller); each example got a local `CYLTraits` package (an Xcode project cannot name package traits; "UNVERIFIED, never built"); `Example` got a new project file (788 lines) and a shared scheme; light and dark `home_select_cover` image sets.

## Carried over from the previous run (05448162), still unchecked

Public headers (all read in the first run): mostly shims over Swift; Objective-C stays for block typedefs, NS_OPTIONS, key macros, `+load` animator registration and `@try`. Engines are optional subspecs behind `CYL_*_AVAILABLE`.

Plus button (`CYLPlusButton.swift`, `CYLPlusButton+CYLImplementation.swift`; only +22 lines changed since, about the title following the tab item title colors, `alignsTitleWithTabBarItemTitles`): a plus button made from a configuration is a runtime subclass (`objc_allocateClassPair`), so class methods must be called through the runtime, not `type(of:)`. Registrations are per tab bar context (NSRecursiveLock) with a per-controller binding; the legacy globals are mirrored. Images are forced `alwaysOriginal`; unset derived states copy the source state. Liquid Glass issue 636: the title moves into the tab item under the plus button (`cylShowsTitleInTabBarItem`) and a stand-in in the selected layer stays on the plus button center. The lens mask compiles only with `CYL_PLUS_BUTTON_LENS_MASK_ENABLED` (off) and relies on a private UIKit class name containing "LiquidLens".

Titles of the earlier claude-mem observations (bodies dropped to keep the file small; none re-checked):
- #209 — Static-image tint rule was tied to animation colour path before commit 5958f8a3
- #213 — Regression tests added for contrast lift after byte rounding
- #261 — Package header CYLPAGTabBarItemAnimator.h is a text placeholder, not the real header
- #262 — Package header CYLPlusButton.h is also a text redirect to ../../../CYLPlusButton.h
- #263 — Deprecated Swift name shim for UINavigationController in CYLFlatDesignTabBar forwards old names to new ones
- #265 — Flat design page tab item moved into FlatDesign subspec with lazy creation and a More-tab icon fix
- #266 — Tab bar item animation factory binds players to views through associated objects and reports load or failure to the host tab button
- #404 — C global variables remain in Objective-C during Swift migration
- #405 — Lottie tab animation view uses autoresizing mask to avoid tab bar platter stretch on iOS 27.1
- #406 — Objective-C compatible Lottie wrapper gains keypath-string color override and provider removal
- #444 — KVO-safe removeObserver wrappers stay in Objective-C during the Swift migration
- #445 — CYLBaseNavigationController is now an open Swift class that toggles tab bar visibility on stack changes
- #446 — CYLBaseTableViewController forwards view lifecycle events to navigation-setting hooks and cleans up in deinit
- #447 — CYLBaseViewController is the Swift base view controller that applies navigation settings on appear and disappear
- #448 — CYLConstants ported from Objective-C to Swift, keeping C-callable exports for the header macros
- #455 — CYLConstants+Keys.swift is the Swift catalog of CYLTabBarController configuration, attribute, and notification keys
- #470 — PAG tab animator stays in Objective-C as the registration entry point
- #471 — PAG views render on the main thread on every target
- #472 — PAG remote animations download to caches and fall back to static images
- #473 — PAG player separates two libpag configurations for the PAGEnterprise subspec

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified: static reading of the diff of `CYLTabBarController/` and the podspec (22 source files plus `CYLTabBarController.podspec`); nothing was built, run or tested. Tests, `Example/` and `Example-Shared/` changes were listed by name only. `notes-ios-2.md` was not refreshed.

- New public API `cylPerformStackChange(showing:animated:change:)` (issue #906), `CYLTabBarController/Swift/UIViewController+CYLTabBarControllerExtention.swift`; the condition that disables animations is `cylCanGrowOnScreen` (line 699: iOS 27+, `animated` false, page hides the bar, bar visible, view in a window). `cylPush` and `cylPushOrPop` go through `cylPushInStackChange` (line 636).
- Replacing tabs: UIKit's own setter does it in one call (`CYLTabBarController/Swift/CYLTabBarController.swift`, `cylHandToUIKit` line 385, `cylReplaceTabsInUIKit` line 451). While it runs, assigning `viewControllers`, reloading or replacing is ignored (`CYLTabBarController/Swift/CYLTabBarController+CYLTabSetup.swift` lines 135, 194, 435, 507). These guards were added after tag 1.110.0; checked in master commit `c83110378`.
- The library does not select the plus slot after it changes tabs (`cylIndexAvoidingPlusSlot`, `CYLTabBarController/Swift/CYLTabBarController.swift` line 427).
- A configuration that names no tabs keeps the tabs the app assigned in `viewDidLoad` (`CYLTabBarController/Swift/CYLTabBarController+CYLSetUp.swift` line 90).
- FlatDesign push / pop hooks install when a FlatDesign-style controller installs its tab bar (`CYLTabBarController+CYLFlatDesignTabBarAccessors.swift` line 44) and act only in that style (issue #671); checked in master commit `c83110378`. FlatDesign items also accept `UITabBarItem` objects from Objective-C (`CYLFlatDesignTabBar+CYLImplementation.swift` lines 214-222).
- `CYL_LOTTIE_AVAILABLE` equals `CYL_LOTTIE_SWIFT_AVAILABLE`: lottie-ios 2.x counts as absent (`CYLTabBarController/CYLAnimatedItem/CYLAnimatedItemMacros.h` line 45).
- Badges are placed by frame and KVO, not by constraints (`CYLTabBarController/Swift/UIControl+CYLBadgeExtention.swift`, `CYLBadgeAnchorView` line 57). In the classic style a badge follows its tab when tabs are replaced (`CYLBadgeView/Swift/UITabBarItem+CYLBadgeExtention.swift` line 262).
- iOS 27.1 vertical bar: the plus button takes touches only inside its picture (`CYLTabBarController/Swift/CYLTabBar+CYLImplementation.swift` line 1583).
- `CYLTabBarHostView` uses a UUID context and removes its plus button registration when released (`CYLTabBarController/Swift/CYLTabBarHostView.swift` lines 582 and 616).
- The podspec says `1.130.0` (line 3); no tag with that number existed on 2026-12-31 (`git ls-remote --tags origin`: newest 1.110.0).
