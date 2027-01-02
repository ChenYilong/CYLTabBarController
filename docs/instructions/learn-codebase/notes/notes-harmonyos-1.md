# HarmonyOS modules (CrossPlatform/harmonyos-cyltabbar) - reading note 1

- commit read: e63965aa3 (changes since 05448162) · update of 2026-12-31 read at c83110378 (section at the end)
- date: 2026-12-16
- status: unverified (nothing was built, run or tested; defect claims are leads)
- reader scope: PARTIAL. See "Coverage" below: 40 files read in full, 32 read as header or outline only, 133 changed files NOT read (only line-counted). The assignment asked for every line; that was not met. A second pass is needed for the files marked "not read" (mostly demo pages, tests, and the big engines).

## 1. What the area is and how it is built

CYLTabBarController for HarmonyOS NEXT (ArkTS / ArkUI). Target HarmonyOS 6.0.1 (API 21), compatible SDK 5.0.0 (API 12), DevEco Studio 6.0. Root: CrossPlatform/harmonyos-cyltabbar. It is one hvigor project with these modules (build-profile.json5, "modules"):

| Folder | ohpm name | Role | Depends on (oh-package.json5) |
|:--|:--|:--|:--|
| cyltabbar | cyl-tab-bar-controller 1.101.2 | the tab bar library (HAR); public API in Index.ets | @ohos/lottie ^2.0.38, @ohos/rive 1.0.4, cyl-animated-item, cyl-animated-item-lottie, cyl-animated-item-rive-engine, cyl-badge, cyl-utils |
| cylanimateditem | cyl-animated-item | CYLAnimatedItemView, CYLAnimatedItemStackView, engine registry, GIF and SVGA engines (pure ArkTS), colors, contrast, glass background | cyl-badge, cyl-utils |
| cylanimateditem_lottie | cyl-animated-item-lottie | Lottie engine view (@ohos/lottie) | cyl-animated-item, cyl-utils |
| cylanimateditem_pag | cyl-animated-item-pag | PAG engine view (@tencent/libpag ^4.4.31; root overrides pin 4.4.31) | cyl-animated-item |
| cylanimateditem_rive | cyl-animated-item-rive | thin re-export of cylanimateditemrive | cyl-animated-item-rive-engine |
| cylanimateditemrive | cyl-animated-item-rive-engine | the single Rive implementation (CYLRiveIcon, options, CYLRiveAnimationBuilder, cylRegisterRiveEngine) | @ohos/rive 1.0.4, cyl-animated-item, cyl-utils |
| cylbadge | cyl-badge | animated badge (CYLBadge, attribute parser), build flag CYL_BADGE_ANIMATION_DISABLED in its build-profile (default false) | cyl-utils |
| cylutils | cyl-utils | bottom layer; re-exports the lifecycle library | cyl-dealloc-block-executor |
| cyldeallocblockexecutor | cyl-dealloc-block-executor 1.4.0 | VENDORED copy (VENDORED.md: pinned commit 7c636dde, sync with scripts/sync-cyldeallocblockexecutor.sh, --check) | none |
| cylclassifymenu (not committed) | cyl-collection-view-classify-menu | fetched at the SHA in classifymenu.pin by scripts/fetch-classifymenu.sh; folder is in the root .gitignore (line 119) | - |
| entry | entry | example HAP (bundle com.cyl.tabbar.harmony), replica of the Objective-C example; tests in entry/src/ohosTest (hypium) and entry/test (node) | cyl-tab-bar-controller, classify menu, cyl-animated-item, cyl-animated-item-rive, cyl-animated-item-pag, @tencent/libpag 4.4.31 |

Also in the area: CrossPlatform/flutter_cyltabbar_ohos (Flutter plugin, ohos/ folder with one 177-line plugin file, never compiled by its own header comment; handles setConfiguration, setSelectedIndex, setTabBarHidden, onTabSelect only; depends on cyl-tab-bar-controller by relative file path).

Layering rule stated in the sources: cylanimateditem must not depend on cyltabbar or on any animation library (Lottie, PAG, Rive live in sibling modules and register with CYLAnimatedItemEngines / CYLAnimatedItemEngineViews). cyltabbar re-exports names that moved to lower modules so its public API did not change (for example every Rive name comes from cylanimateditemrive).

Build and test tooling:
- scripts/harmonyos-build.sh [dir] [--ohos-test] [--run-ohos-test]: copies the project to an ASCII path (default ~/cyl-hm on macOS, /c/cyl-hm on Windows), fetches the PAG sample and the classify menu, runs ohpm install and hvigorw assembleHap, then assembleHar for cylanimateditem and cyldeallocblockexecutor; with the flags builds the ohosTest HAP (-p buildMode=emulatorTest) and runs hypium through hdc (install output is checked because hdc returns 0 on failure; pass needs "Failure: 0, Error: 0").
- .github/workflows/harmonyos.yml: only Node unit tests run in CI: every CrossPlatform/harmonyos-cyltabbar/*/test directory with *.test.mjs, Node 22 (node-version "22", not pinned to the 22.18 that the header comment says is needed to run .ts directly). No hvigor build and no device tests in CI. A "changes" job skips doc-only pushes.
- Node tests import .ts sources through a loader (test/cyl-ts-import.mjs + cyl-ts-resolve.mjs, one copy per module). Pure logic is therefore kept free of ArkUI imports on purpose (Types, Source, Player, SharedLoads, PauseState, Missing, GIFTiming, SVGATiming, Colors, ColorCount, StackModel, ConfigurationBadges, GIFImagePlayback, BadgeAttributeParser, RiveOptions, RivePausePolicy, SVGA decoder and inflate, CYLRemoteConfigSkinLogic, CYLFirebaseRest).
- Device tests: entry/src/ohosTest/ets/test (15 test files plus List; roughly 98 it() cases counted by grep).
- x86_64 emulator path (cylanimateditem/README.md): PAG and Rive native libs are arm64-v8a only. CYLAnimatedItemEngines reads deviceInfo.abiList; canPlay(url) is false without the ABI so the item keeps its still image; "emulator" build target/option excludes arm64 .so files; tools/cyl_hap_x86_64.py strips libs of an already built HAP and can add the x86_64 debug engine kit (x86_64-debug-engines/{rive,pag,pag-4.5.102}) for the engines the app imports and only for the exact package version; marker rawfile cyl_x86_64_debug_engines.json; CYLAnimatedItemEngines.loadX86_64DebugEngines(context) reads it in debug AND release builds (README: the debug-build guard was removed with the owner's approval on 2026-11-23).

## 2. Public API and configuration keys

### cyltabbar (Index.ets, read in full)
- Component: CYLTabBarController (struct). Props seen (outline): tabBarItemsAttributes, plusButton, @Link selectedIndex, tabBarHidden, tabBarHiddenAnimated, tintColor ('#FF8000'), unselectedColor ('#808080'), iconColor, selectedIconColor, iconRenderingMode ('template' | 'original' | 'automatic'), tabBarBackgroundColor ('' = '#F8F8F8' light / '#1C1C1E' dark), tabBarShadowColor, tabBarHeight (default CYLTabBarDefaultHeight 56 vp), tabBarStyleType (Default, System, FlatDesign, LiquidGlass), barTintColor, barBackgroundImage, shadowImage, itemEdgeInsets, titlePositionAdjustment, unloadsUnselectedViewsOnMemoryWarning, tabBarItemAnimationLoops, tabCoverImages / tabCoverDarkImages, userInterfaceStyle, loginRequiredTabBarItemIdentifiers + loggedIn, tapAnimationType, hapticFeedbackEnabled/Style (needs ohos.permission.VIBRATE), longPressDuration (500), doubleTapInterval (300), swipeToSwitchTabEnabled, slideTransitionDuration, tabBarMinimizeBehavior, hidesTabBarOnScroll, tapSoundEnabled/tapSoundPath, @BuilderParam pageBuilder(index, identifier).
- Item attributes interface CYLTabBarItemAttributes: title, selectedTitle, image, selectedImage, identifier, darkImage, darkSelectedImage, lottieFilePath (+Dark, Size), imageURL / selectedImageURL (needs INTERNET), gifFilePath, svgaFilePath / svgaURL (+Dark, Size), riveFilePath (+Dark, Size; Rive options in the fragment, "?" also read), titleColor, selectedTitleColor, iconColor, selectedIconColor, iconRenderingMode, backgroundColor, selectedBackgroundColor, enabled, imagePositionAdjustment, imageInsets, layoutCentered, titlePositionAdjustment.
- AppStorage keys and global functions: CYLColorModeStorageKey 'cyl_colorMode' + cyl_updateColorMode, CYLScrollStorageKey 'cyl_scrollDelta' + cyl_reportScroll / cyl_reportScrollStarted / cyl_reportScrollStopped, cyl_pausesAnimationsWhileUserScrolls, CYLRestoreTabBarStorageKey + cyl_restoreTabBar, CYLBottomOverlayInsetStorageKey 'cyl_bottomOverlayInset' (UNVERIFIED in source), CYLSelectRequestStorageKey 'cyl_selectRequest', CYLMemoryWarningStorageKey + cyl_simulateMemoryWarning, cyl_pushViewController, cyl_pushOrPopToViewController, cyl_popSelectTabBarChildViewControllerAtIndex / ForTabBarItemIdentifier, cyl_selectTabBarItemWithIdentifier, cyl_tabBarItemIdentifiers, cyl_indexOfTabBarItemWithIdentifier, cyl_addTabBarControllerDeallocCallback.
- Other exports: CYLTabBarConfiguration / CYLTabBarConfigurationParser (JSON, JSON5/JSONC; other formats report UnsupportedFormat), CYLThemeManager, CYLLocalizedString / cyl_localizationKey / cyl_setLocalizationContext / cyl_textOf / CYLSetLocalizationLanguage / cyl_pickerLanguages (34 entries: '' = system plus 33 languages), CYLTabBarPageRegistry, CYLTabBarManifest*, CYLTabButtonAnimation family, CYLLiquidGlassCapsuleEdge, CYLFlatDesign* (tint, unselected, modifiers), CYLSVGAView, CYLLottieIcon, CYLBadge* re-exports, Rive options re-exported from cylanimateditemrive.
- Configuration keys read by CYLTabBarConfiguration (outline): sideValue accepts number, "{32, 32}" or [32, 32]; colorValue accepts "#RRGGBB", "#RRGGBBAA", "#RGB"; boolValue accepts true/false, yes/no, 1/0; plus button needs CYLTabBarItemImage or CYLPlusButtonBackgroundImage. Badge keys (CYLConfigurationBadges.ts, read in full): CYLTabBarItemBadgeValue, CYLTabBarItemBadgeAttributes, CYLTabBarControllerBadgeAnimationType (names none, scale, shake, bounce, breathe, leftrightonce, rightleftonce, fadeinonce, rollingonce, scaleonce, any case, or 0..9), CYLTabBarItemBadgeBackgroundColor (accepted, colours nothing), CYLTabBarItemBadgePositionAdjustment (-> 'centerOffset'). The value key wins over a 'value' inside the attributes map (so a remote edit of the value keeps the style); a skin's value wins over the top level; the tab's own style wins over the skin's.
- Helper pure functions: cylTabSlotWidths(titleWidths, iconWidths, available) (equal shares while titles fit; otherwise the plus slot keeps its share, long titles take room short slots spare, the longest are capped first with ellipsis; min slot 44 vp, gap 4 vp).
- GIF as a tab image (CYLGIFImagePlayback.ts): rests on the first frame; plays one pass when its tab is selected or tapped again; loops while tabBarItemAnimationLoops; a stale finish (older token) is ignored.

### cylanimateditem (Index.ets, read in full)
- Components: CYLAnimatedItemView (about 70 @Prop inputs; see outline: itemTitle, image, selectedImage, placeholderImage, animationUrl, isItemSelected, animationSpeed, animationLoops, animationRestartToken, animationRestingProgress (UNVERIFIED in source), showsImageWhenAnimationEnds, badgeValue/badgeAttributes/reservesBadgeSpace/badgeAccessibilityLabel, isItemEnabled, axis, iconSize, iconColor/selectedIconColor/disabledIconColor, titleColor/selectedTitleColor, animationRenderingMode ('automatic' | 'alwaysTemplate' | 'alwaysOriginal'), animationTint/animationDarkTint/animationTintColor, the stack*, subclass* and builtIn* color layers, itemBackgroundStyle (flat | liquidGlass), itemBackgroundColor, itemCornerRadius (-1 unset, CYLAnimatedItemCornerRadiusCapsule = 1000), itemContentHorizontalInset (-1 unset; glass default 14 vp), itemBorderWidth/Color, itemGlassTintAlpha (-1 = 0.75), itemHighlightedBackgroundColor, itemDisabledAnimationAlpha, showsLastFrameWhenSelected, disabledWinsImage, showsOutlineWhenIncreaseContrast, respectsReduceMotion, userInterfaceStyle, spacing, titleLines, titleFontSize, accessory*, isDragEnabled, countdown* (itemStyle Plain | countdown button), accessibility*, isBare, sizesToContent, @BuilderParam animationBuilder, drivesAnimationPlayback), CYLAnimatedItemStackView (model, item background props, titleColor, titleFontSize, animationBuilder).
- Controller: CYLAnimatedItemController (restartAnimation, pauseAnimation, resumeAnimation, startCountdown(seconds), resetCountdown, refreshCountdown). Events posted: cyl.animation.didStart / didPause / didResume.
- Registry: CYLAnimatedItemEngines (register, unregister, isRegistered, registeredTypes, missingTypes, canPlay, isSupportedOnDevice, unsupportedReason, setRequiredNativeAbis, requiredNativeAbis, deviceAbis, setDeviceAbis, loadX86_64DebugEngines, x86_64DebugEngines, resourceMissingListener, warnMissingEngine). Built-in types: Lottie (json, lottie), PAG (pag; arm64-v8a), Rive (riv; arm64-v8a), SVGA (svga), GIF (gif). A trailing ".bin" is ignored ("icons.riv.bin" is Rive). An app-added type wins over a built-in one for the same extension. Inline JSON starting with { or [ is treated as Lottie.
- Source string rules (CYLAnimatedItemSource): optional "asset:" prefix dropped; options after the first "#" or "?" (pairs split at "&"; a "#" inside a value such as tint=#FF0000 is not a separator); values URL-decoded (decode errors keep the text); rawFileCandidates tries the full path, then the last component.
- Missing-resource reasons (same four strings on every platform): 'not found', 'unreadable', 'decode failed', 'engine library missing'; reported once per resource per item, to the item's onResourceMissing then the global listener; a throwing callback does not stop the other.
- Player contract: CYLAnimatedItemPlayer (play, stopAtProgress, speed (0 or less becomes 1), loops, paused, isPlaying, progress, supportsSpeed/Loops/Progress/Colors, applyColors, onEnded, destroy); CYLAnimatedItemTimedPlayer (16 ms timer; paused keeps the timer and holds the frame); CYLAnimatedItemPlaybackDriver default rules (selected: play once from the start, or rest on the last frame with showsLastFrameWhenSelected; unselected: rest at restingProgress, default 0; turning loops on replays a finished pass of a selected item; a new restart token plays again; item speed 0 means paused by scrolling); CYLAnimatedItemEngineBinding (ready, failed, update, release).
- Pause model (CYLAnimatedItemPauseState): scroll pause and host pause are tracked separately; end of a scroll does not resume a host-paused item; restart() ends the host pause but not a running scroll pause.
- Engine views are created one at a time, 50 ms apart (anti-freeze, issue Z5 of the classify menu project); the item shows its still image meanwhile.
- Shared loads (CYLAnimatedItemSharedLoads): one load per key with use counting; idle values kept up to idleByteLimit, oldest evicted; a value larger than the limit is not kept unused; releaseIdle on memory warning; failed loads not kept; http(s) paths are never shared (key '').
- GIF engine: delays of 10 ms or less become 100 ms (as browsers, iOS and Android); a GIF without the 0x3B trailer drops its incomplete last frame; if frames fail, first frame as a still; if that fails, ArkUI Image on a cache copy (cacheDir/cyl-gif-<hash>-<len>.gif); only then failure. SVGA: SVGA 2.x only (1.x ZIP rejected), default 20 fps, own inflate, ".matte" masks not supported. PAG: libpag has no speed on HarmonyOS, so the player drives progress itself. Rive: no speed, no progress (CYLRivePausePolicy holds a view instead of speed 0).
- Glass: CYLLiquidGlass.isActive() is always true unless activeOverride is set (blur 28, saturation 1.6, tint alpha 0.75; API 12-21 have no system glass material; "the system material replaces it from API 24"). Dark mode: AppStorage 'cyl_colorMode' ('dark'/'light') wins over system 'colorMode'. Contrast rule: only an explicit static #RRGGBB / #AARRGGBB color is lightened in dark glass (4.5:1 text, 3:1 icon); light glass is not adapted.
- Color precedence: item explicit > stack explicit > built-in (built-ins: font_primary, interactive_active, disabled #73868686 light / #598C8C8C dark, divider font_secondary). One-color detection (Lottie keypath colors, GIF first frame; PAG, SVGA, Rive and unreadable are 'unknown' = keep original colors).
- Stack view: tap on an item with an action runs its handler; tap elsewhere runs backgroundAction; decoration items are hidden from screen readers; accessibilityRole is set only when sdkApiVersion >= 18.

### Other modules
- cylanimateditemrive: CYLRiveIcon props path, iconSize, selected, replayToken, loops, loopPolicy, callbacks onLoaded, onEnded, onLoadError, registerReplay; CYLRiveLoopPolicy.WhileSelected (tab bar) / WhilePlaying (tags, placeholders); CYLRiveAnimationBuilder; cylRegisterRiveEngine(context?).
- cylbadge: CYLBadge, CYLBadgeView, CYLBadgeAttributeKey (value, color, animation, radius, centerOffset, textColor, font, borderColor, borderWidth, maximumNumber, respectsReduceMotion, minimumSize, contentInsets, ...); cylApplyBadgeAttributes; null and unknown types are ignored, never a crash.
- cyldeallocblockexecutor: LifecycleController, LifecycleRegistry, LifecycleCenter, CYLLifecycleBridge (page forwards aboutToAppear, onPageShow, onPageHide, aboutToDisappear, onAreaChange).
- Example launch parameters (EntryAbility, read in full): cylColorMode dark|light, CYLDemoLanguage or cylLanguage (language tag), cylScreen <row id>, cylTheme, cylStyle flat|glass, and for the Remote Config skin demo CYLFakePublish, CYLFakeFollows, CYLFakeOffline, CYLFakeBadge, CYLRemoteConfigMode. Example Firebase Remote Config settings come from rawfile RemoteConfigDemo/cyl_firebase_web_config.json, never committed; library modules must not name Firebase (scripts/check-core-without-firebase.py).

## 3. Behaviours and invariants docs/ or skills should state

1. Layering: cylanimateditem does not import cyltabbar or any animation library; engines register themselves (XXX.register() once, for example in EntryAbility.onCreate); an item without animationBuilder uses the registered engine view of the file type; an unregistered type shows the still image (debug builds log it once per type).
2. Registration order trap (fixed): registering an engine after loadX86_64DebugEngines used to reset PAG/Rive ABIs to arm64-only; now an ABI list set earlier wins (CYLAnimatedItemTypeRegistry.register).
3. Pause semantics: item playback speed 0 is "paused by scroll"; host pauseAnimation() is separate; didPause/didResume fire only on state change.
4. Resource-missing reasons are four fixed strings shared across platforms.
5. The Rive loop policy differs by host: tab bar loops only while selected; tags and placeholders loop while playing.
6. Min API 12: accessibilityRole (API 18) and accessibilitySelected (API 13) must be guarded or put in description text.
7. hvigor refuses paths with spaces or non-ASCII; macOS AppleDouble files (._X.ets) break the ArkTS build (the build script drops them).
8. CI runs Node tests only; hvigor builds and hypium tests are local (scripts/harmonyos-build.sh).
9. Configuration files may use "?" or "#" for Rive/animation options; "#" is the current form.
10. Many parts are explicitly labeled static/unverified in their own comments: pages reaching under FlatDesign/Liquid Glass bars and onBottomOverlayInsetChange (CYLTabBarController.ets lines ~140 and ~535, 2410), animationRestingProgress, the Remote Config skin demo (written statically 2026-12-09, never built), the Flutter ohos plugin, badge attribute parser ("written statically, not built in DevEco yet").

## 4. Defects and leads (each marked)

| # | Lead | Mark |
|:--|:--|:--|
| L1 | cylanimateditem/README.md says the module "depends on the lifecycle library cyldeallocblockexecutor ... and on no animation library"; its Index.ets header says it "depends on no other package"; oh-package.json5 says it depends on cyl-badge and cyl-utils (cyl-utils re-exports the lifecycle library). Three different statements. | checked in source |
| L2 | scripts/harmonyos-build.sh comment says "cylanimateditem is a HAR no module depends on yet" but cyltabbar, the engines and entry all depend on it. The extra assembleHar loop still works (it builds the two HARs separately) but the comment is stale. | checked in source |
| L3 | Root CrossPlatform/harmonyos-cyltabbar/README.md (22 lines) documents only cyltabbar and entry and one import line; it does not list the other 9 modules, the ohpm names, the x86_64 path, the classify-menu fetch, or the build script. | checked in source |
| L4 | CrossPlatform/flutter_cyltabbar_ohos/.dart_tool/{package_config.json, package_graph.json, version} are tracked in git (generated files); no ignore rule matches them. | checked in source (git ls-files; grep of .gitignore) |
| L5 | cylanimateditemrive/src/main/ets/CYLAnimatedItemRiveOptions.ts header names the test as cylanimateditem/test/CYLAnimatedItemRiveOptions.test.mjs, but the file lives in cylanimateditemrive/test/. | checked in source |
| L6 | .github/workflows/harmonyos.yml uses node-version "22" while its comment says Node 22.18 or later is needed to run .ts directly; a runner image with an older 22.x would fail all module tests at import. | unverified |
| L7 | cyldeallocblockexecutor version 1.4.0 while all other modules are 1.101.2; the vendored copy is expected, but the version policy is not written anywhere I read. | unverified |
| L8 | CYLAnimatedItemColorCount.ts lottieColor: the doc/comment says a fully transparent color is ignored; code returns undefined for alpha 0 only when the array has 4 values; arrays with 3 values are always used. Probably intended. | unverified (only the head was read) |
| L9 | CYLAnimatedItemEngine.cylEnqueueCreate: the queue timer callback has no try/catch; one create() that throws would stop the interval callback for that tick but the timer stays registered until the queue empties; a thrown create leaves later creates delayed by one interval. Low impact. | unverified (guess from code read) |
| L10 | CYLAnimatedItemGIFView.cylLoad does not release frames if the view disappears while cylDecode is running other than the url check (it checks url equality, not "still mounted"); a view removed mid-decode and not re-created keeps its decoded PixelMaps until GC. | unverified (guess) |
| L11 | CYLLiquidGlass.isActive() in cylanimateditem always returns true (unless overridden), so itemBackgroundStyle liquidGlass never falls back to flat on HarmonyOS; docs that promise "flat elsewhere" are only true with activeOverride. | checked in source |
| L12 | cyl-animated-item oh-package.json5 has no "description" while siblings do (cosmetic); entry/oh-package.json5 depends on cyl-animated-item-pag but not on -lottie or -rive-engine (they arrive transitively through cyltabbar). | checked in source |
| L13 | CYLAnimatedItemStackView.cylElements indents ForEach inside @Builder oddly and the key function uses revision, so every model change rebuilds every element (all engine views are re-created, each delayed 50 ms). | unverified (guess; performance) |
| L14 | The x86_64 debug-kit install in tools/cyl_hap_x86_64.py skips a kit when the app's package version differs (message only); a stale kit folder name (pag vs pag-4.5.102) selection logic was not read in full. | unverified (not read) |
| L15 | The Flutter ohos plugin calls CYLTabBarConfiguration.resultWithConfiguration(configuration, '1.0.0', false): hard-coded app version '1.0.0' and darkMode false, so version-gated configuration entries and dark skins cannot work there. | checked in source |

## 5. Stale existing text found (not edited)

- .agents/skills/cyl-harmonyos-setup/SKILL.md, last section: says Plan 1 is "behind the debug guard", "turned on by loadX86_64DebugEngines in debug builds; guard removal needs the owner's approval". cylanimateditem/README.md says the guard was removed with the owner's approval on 2026-11-23 and the marker is read in debug and release builds. WRONG now.
- .agents/skills/cyl-harmonyos-setup/SKILL.md says the x86_64 fix "Status: built in cylanimateditem (2026-11-22); dependents adopt it" - the README says cyltabbar example, and the sibling projects already adopt it (README "Used by"). Outdated wording.
- .agents/skills/cyl-harmonyos-a11y-l10n/SKILL.md line 31: names `cyl_badgeAccessibilityText(badge)`. No such symbol: the export is `badgeAccessibilityText` (cyltabbar Index.ets line 49) and `cylBadgeAccessibilityText` in cylbadge. WRONG.
- a11y-l10n skill lists "What the library already does (cyltabbar)" ignoring that tab icons are now rendered by CYLAnimatedItemView (cylanimateditem) with its own accessibility (stack items hidden or role set); not wrong, incomplete.
- Neither skill mentions the modules cylanimateditem, cylbadge, cylutils or the engine modules (cyl-api-map is not in my area; its HarmonyOS rows should be compared with the module list in section 1).
- cylanimateditem/README.md and the Index.ets header disagree on dependencies (L1).
- scripts/harmonyos-build.sh comment on cylanimateditem (L2).
- Root harmonyos-cyltabbar/README.md is incomplete (L3).

## 6. Open questions

1. Is Node 22 on the CI runner new enough to import .ts directly (>= 22.18)? Does any workflow step verify it?
2. Should the vendored dealloc library keep its own version or follow 1.101.2?
3. Should .dart_tool be removed from git and ignored?
4. Was the Remote Config skin demo, the Flutter plugin and the badge attribute parser ever built after their "written statically" notes (2026-12-05 to 12-09)? The notes still say not built.
5. Which statement about cylanimateditem dependencies is right for docs (README, Index.ets header or oh-package.json5)? (The last is authoritative for builds.)
6. API 24 system glass material: nothing in the area uses it; docs/HarmonyOS-Liquid-Glass-Parity.md is the tracking place (not read by me).

## 7. Coverage (per file: total lines, lines read, mode)

Modes: full = whole file displayed (lines containing CJK characters were hidden from view for most .ets/.ts files; the English [EN] text is complete); header = first ~28 non-CJK lines only; outline = signature/@Prop lines with the nearest [EN] sentence; not read = only counted. The "lines read" for header and outline is approximate.

Skipped (not source or generated): 33 localized string.json files (generated by scripts/harmonyos-l10n.py), 8 images/animation binaries (png, gif, riv), 4 test fixtures (JSON), 4 oh-package-lock.json5 lockfiles, 8 LICENSE copies, 3 flutter .dart_tool files (committed generated files, see L4), 16 other binary or zero-size files (wc failed on some while the shell hook was flaky; counted as skipped).
Also read outside the area to check facts: .github/workflows/harmonyos.yml, scripts/harmonyos-build.sh, scripts/fetch-classifymenu.sh (first 40 lines), two skills under .agents/skills, .gitignore lines 119-121, flutter plugin file (full, 177 lines).

file	total_lines	lines_read	mode
CrossPlatform/flutter_cyltabbar_ohos/ohos/build-profile.json5	10	0	not read
CrossPlatform/flutter_cyltabbar_ohos/ohos/hvigorfile.ts	6	0	not read
CrossPlatform/flutter_cyltabbar_ohos/ohos/index.ets	3	0	not read
CrossPlatform/flutter_cyltabbar_ohos/ohos/oh-package.json5	11	0	not read
CrossPlatform/flutter_cyltabbar_ohos/ohos/src/main/ets/components/plugin/FlutterCyltabbarOhosPlugin.ets	177	0	not read
CrossPlatform/flutter_cyltabbar_ohos/ohos/src/main/module.json5	10	0	not read
README.md	22	22	full
build-profile.json5	92	92	full
classifymenu.pin	1	1	full
cylanimateditem/Index.ets	61	61	full
cylanimateditem/README.md	158	158	full
cylanimateditem/oh-package.json5	12	0	not read
cylanimateditem/src/main/ets/CYLAnimatedItemBackground.ets	150	150	full
cylanimateditem/src/main/ets/CYLAnimatedItemColorCount.ts	243	28	header
cylanimateditem/src/main/ets/CYLAnimatedItemColorCountLoader.ets	90	90	full
cylanimateditem/src/main/ets/CYLAnimatedItemColors.ts	429	28	header
cylanimateditem/src/main/ets/CYLAnimatedItemContrast.ets	345	28	header
cylanimateditem/src/main/ets/CYLAnimatedItemEngine.ets	0	0	full
cylanimateditem/src/main/ets/CYLAnimatedItemGIF.ets	0	0	full
cylanimateditem/src/main/ets/CYLAnimatedItemGIFTiming.ts	79	79	full
cylanimateditem/src/main/ets/CYLAnimatedItemMissing.ts	58	58	full
cylanimateditem/src/main/ets/CYLAnimatedItemPauseState.ts	77	77	full
cylanimateditem/src/main/ets/CYLAnimatedItemPlayer.ts	447	447	full
cylanimateditem/src/main/ets/CYLAnimatedItemSVGA.ets	308	28	header
cylanimateditem/src/main/ets/CYLAnimatedItemSVGATiming.ts	25	25	full
cylanimateditem/src/main/ets/CYLAnimatedItemSharedLoads.ts	219	219	full
cylanimateditem/src/main/ets/CYLAnimatedItemSource.ts	158	158	full
cylanimateditem/src/main/ets/CYLAnimatedItemStackModel.ts	824	28	header
cylanimateditem/src/main/ets/CYLAnimatedItemStackView.ets	257	257	full
cylanimateditem/src/main/ets/CYLAnimatedItemTypes.ts	253	253	full
cylanimateditem/src/main/ets/CYLAnimatedItemView.ets	2044	150	outline
cylanimateditem/src/main/ets/CYLLiquidGlass.ets	113	113	full
cylanimateditem/src/main/ets/svga/CYLInflate.ts	262	28	header
cylanimateditem/src/main/ets/svga/CYLSVGADecoder.ts	449	28	header
cylanimateditem/src/main/ets/svga/CYLSVGAMovie.ets	17	0	not read
cylanimateditem/src/main/ets/svga/CYLSVGARenderer.ets	265	28	header
cylanimateditem/test/CYLAnimatedItemBadgeAnchor.test.mjs	20	0	not read
cylanimateditem/test/CYLAnimatedItemBuiltIns.test.mjs	90	0	not read
cylanimateditem/test/CYLAnimatedItemColorCount.test.mjs	115	0	not read
cylanimateditem/test/CYLAnimatedItemColors.test.mjs	147	0	not read
cylanimateditem/test/CYLAnimatedItemGIFFallback.test.mjs	30	0	not read
cylanimateditem/test/CYLAnimatedItemMissing.test.mjs	46	0	not read
cylanimateditem/test/CYLAnimatedItemPauseState.test.mjs	137	0	not read
cylanimateditem/test/CYLAnimatedItemPlayer.test.mjs	176	0	not read
cylanimateditem/test/CYLAnimatedItemSVGADecoder.test.mjs	146	0	not read
cylanimateditem/test/CYLAnimatedItemSVGATiming.test.mjs	23	0	not read
cylanimateditem/test/CYLAnimatedItemSharedLoads.test.mjs	284	0	not read
cylanimateditem/test/CYLAnimatedItemSource.test.mjs	54	0	not read
cylanimateditem/test/CYLAnimatedItemStackModel.test.mjs	271	0	not read
cylanimateditem/test/CYLAnimatedItemStackTint.test.mjs	434	0	not read
cylanimateditem/test/CYLAnimatedItemTypes.test.mjs	99	0	not read
cylanimateditem/test/cyl-ts-import.mjs	5	0	not read
cylanimateditem/test/cyl-ts-resolve.mjs	13	0	not read
cylanimateditem/tools/cyl_hap_x86_64.py	251	0	not read
cylanimateditem/x86_64-debug-engines/pag-4.5.102/README.md	22	0	not read
cylanimateditem/x86_64-debug-engines/pag/README.md	25	0	not read
cylanimateditem/x86_64-debug-engines/rive/README.md	30	0	not read
cylanimateditem_lottie/Index.ets	6	6	full
cylanimateditem_lottie/build-profile.json5	9	0	not read
cylanimateditem_lottie/hvigorfile.ts	6	0	not read
cylanimateditem_lottie/oh-package.json5	13	0	not read
cylanimateditem_lottie/src/main/ets/CYLAnimatedItemLottie.ets	334	28	header
cylanimateditem_lottie/src/main/module.json5	10	0	not read
cylanimateditem_pag/Index.ets	6	6	full
cylanimateditem_pag/build-profile.json5	9	0	not read
cylanimateditem_pag/hvigorfile.ts	6	0	not read
cylanimateditem_pag/oh-package.json5	12	0	not read
cylanimateditem_pag/src/main/ets/CYLAnimatedItemPAG.ets	120	120	full
cylanimateditem_pag/src/main/module.json5	10	0	not read
cylanimateditem_rive/Index.ets	9	9	full
cylanimateditem_rive/build-profile.json5	9	0	not read
cylanimateditem_rive/hvigorfile.ts	6	0	not read
cylanimateditem_rive/oh-package.json5	11	0	not read
cylanimateditem_rive/src/main/module.json5	10	0	not read
cylanimateditemrive/Index.ets	22	22	full
cylanimateditemrive/README.md	45	45	full
cylanimateditemrive/oh-package.json5	13	0	not read
cylanimateditemrive/src/main/ets/CYLAnimatedItemRive.ets	875	28	header
cylanimateditemrive/src/main/ets/CYLAnimatedItemRiveOptions.ts	122	28	header
cylanimateditemrive/src/main/ets/CYLRiveAnimationBuilder.ets	45	0	not read
cylanimateditemrive/src/main/ets/CYLRiveIcon.ets	226	28	header
cylanimateditemrive/src/main/ets/CYLRivePausePolicy.ts	38	28	header
cylanimateditemrive/test/CYLAnimatedItemRiveOptions.test.mjs	77	0	not read
cylanimateditemrive/test/CYLRiveExports.test.mjs	43	0	not read
cylanimateditemrive/test/CYLRivePausePolicy.test.mjs	39	0	not read
cylbadge/Index.ets	8	8	full
cylbadge/build-profile.json5	18	0	not read
cylbadge/hvigorfile.ts	6	0	not read
cylbadge/oh-package.json5	11	0	not read
cylbadge/src/main/ets/CYLBadgeAttributeParser.ts	208	28	header
cylbadge/src/main/ets/CYLBadgeAttributes.ets	87	28	header
cylbadge/src/main/ets/CYLBadgeEvents.ts	13	0	not read
cylbadge/src/main/module.json5	10	0	not read
cylbadge/test/CYLBadgeAttributes.test.mjs	96	0	not read
cylbadge/test/cyl-ts-import.mjs	5	0	not read
cylbadge/test/cyl-ts-resolve.mjs	13	0	not read
cyldeallocblockexecutor/Index.ets	8	8	full
cyldeallocblockexecutor/VENDORED.md	13	13	full
cyldeallocblockexecutor/build-profile.json5	9	0	not read
cyldeallocblockexecutor/hvigorfile.ts	6	0	not read
cyldeallocblockexecutor/oh-package.json5	9	0	not read
cyldeallocblockexecutor/src/main/ets/CYLLifecycleBridge.ets	110	28	header
cyldeallocblockexecutor/src/main/ets/center.ts	159	0	not read
cyldeallocblockexecutor/src/main/ets/controller.ts	165	0	not read
cyldeallocblockexecutor/src/main/ets/index.ts	10	0	not read
cyldeallocblockexecutor/src/main/ets/log.ts	26	0	not read
cyldeallocblockexecutor/src/main/ets/registry.ts	357	28	header
cyldeallocblockexecutor/src/main/ets/types.ts	84	0	not read
cyldeallocblockexecutor/src/main/module.json5	10	0	not read
cyltabbar/Index.ets	96	96	full
cyltabbar/build-profile.json5	9	0	not read
cyltabbar/oh-package.json5	17	17	full
cyltabbar/src/main/ets/CYLBadgeSamples.ets	132	28	header
cyltabbar/src/main/ets/CYLConfigurationBadges.ts	114	114	full
cyltabbar/src/main/ets/CYLFlatDesignTabBar.ets	200	28	header
cyltabbar/src/main/ets/CYLGIFImagePlayback.ts	94	94	full
cyltabbar/src/main/ets/CYLLiquidGlass.ets	148	28	header
cyltabbar/src/main/ets/CYLLocalization.ets	109	109	full
cyltabbar/src/main/ets/CYLLocalizationTable.ets	261	0	not read
cyltabbar/src/main/ets/CYLLottieIcon.ets	90	28	header
cyltabbar/src/main/ets/CYLRiveTabBarItemAnimator.ets	93	28	header
cyltabbar/src/main/ets/CYLTabBarConfiguration.ets	493	25	outline
cyltabbar/src/main/ets/CYLTabBarController.ets	2541	75	outline
cyltabbar/src/main/ets/CYLTabBarItem.ets	150	150	full
cyltabbar/src/main/ets/CYLTabSlotWidths.ets	87	87	full
cyltabbar/src/main/ets/svga/CYLSVGAMovie.ets	9	0	not read
cyltabbar/src/main/ets/svga/CYLSVGARenderer.ets	6	0	not read
cyltabbar/src/main/ets/svga/CYLSVGAView.ets	231	28	header
cyltabbar/test/CYLConfigurationBadges.test.mjs	79	0	not read
cyltabbar/test/CYLGIFImagePlayback.test.mjs	50	0	not read
cyltabbar/test/CYLIconFillColorGuard.test.mjs	23	0	not read
cyltabbar/test/cyl-ts-import.mjs	5	0	not read
cyltabbar/test/cyl-ts-resolve.mjs	18	0	not read
cylutils/Index.ets	5	5	full
cylutils/build-profile.json5	9	0	not read
cylutils/hvigorfile.ts	6	0	not read
cylutils/oh-package.json5	11	0	not read
cylutils/src/main/module.json5	10	0	not read
entry/oh-package.json5	16	16	full
entry/src/main/ets/demo/CYLGlassDock.ets	435	28	header
entry/src/main/ets/demo/DemoFlatDesign.ets	46	0	not read
entry/src/main/ets/demo/DemoGalleryScenes.ets	114	0	not read
entry/src/main/ets/demo/DemoLiquidGlass.ets	24	0	not read
entry/src/main/ets/demo/DemoPages.ets	55	0	not read
entry/src/main/ets/demo/DemoRows.ets	62	0	not read
entry/src/main/ets/demo/DemoScrollHide.ets	102	0	not read
entry/src/main/ets/demo/DemoTagList.ets	135	0	not read
entry/src/main/ets/demo/DemoTeardown.ets	66	0	not read
entry/src/main/ets/demo/DemoThemes.ets	101	0	not read
entry/src/main/ets/demo/remoteconfig/CYLFakeRemoteConfig.ets	192	28	header
entry/src/main/ets/demo/remoteconfig/CYLFirebaseRest.ts	113	28	header
entry/src/main/ets/demo/remoteconfig/CYLRemoteConfigSkinLogic.ts	350	28	header
entry/src/main/ets/entryability/EntryAbility.ets	115	115	full
entry/src/main/ets/pages/AnimatedItemEnd.ets	120	0	not read
entry/src/main/ets/pages/AnotherTabBar.ets	150	0	not read
entry/src/main/ets/pages/BadgeTags.ets	143	0	not read
entry/src/main/ets/pages/ConfigurationDemo.ets	175	0	not read
entry/src/main/ets/pages/ConfigurationFailures.ets	167	0	not read
entry/src/main/ets/pages/ContentInset.ets	78	0	not read
entry/src/main/ets/pages/DefaultTint.ets	103	0	not read
entry/src/main/ets/pages/Gallery.ets	95	0	not read
entry/src/main/ets/pages/GalleryScene.ets	200	0	not read
entry/src/main/ets/pages/Index.ets	1436	28	header
entry/src/main/ets/pages/LiquidGlassDock.ets	137	0	not read
entry/src/main/ets/pages/PopPushDemo.ets	88	0	not read
entry/src/main/ets/pages/Released.ets	45	0	not read
entry/src/main/ets/pages/RemoteConfigDemo.ets	256	0	not read
entry/src/main/ets/pages/RemoteConfigSkinDemo.ets	423	28	header
entry/src/main/ets/pages/ResourceMissing.ets	143	0	not read
entry/src/main/ets/pages/RiveAndPag.ets	164	0	not read
entry/src/main/ets/pages/RiveColors.ets	107	0	not read
entry/src/main/ets/pages/SystemTabs.ets	95	0	not read
entry/src/main/ets/pages/TextPage.ets	78	0	not read
entry/src/main/module.json5	41	41	full
entry/src/main/resources/base/element/color.json	44	0	not read
entry/src/main/resources/base/profile/main_pages.json	24	0	not read
entry/src/main/resources/dark/element/color.json	44	0	not read
entry/src/main/resources/rawfile/RemoteConfigDemo/template.json	25	0	not read
entry/src/main/resources/rawfile/configurations/cyl_tabbar_configuration.json	51	0	not read
entry/src/main/resources/rawfile/configurations/cyl_tabbar_configuration.json5	54	0	not read
entry/src/main/resources/rawfile/configurations/cyl_tabbar_configuration.jsonc	36	0	not read
entry/src/main/resources/rawfile/lottie/default_tint_multi_color.json	0	0	not read
entry/src/main/resources/rawfile/lottie/default_tint_one_color.json	0	0	not read
entry/src/main/resources/rawfile/rive/NOTICE.md	14	0	not read
entry/src/ohosTest/ets/test/CYLAnimatedItemBadgeAnchor.test.ets	96	0	not read
entry/src/ohosTest/ets/test/CYLAnimatedItemColorResolver.test.ets	251	0	not read
entry/src/ohosTest/ets/test/CYLAnimatedItemContrast.test.ets	181	0	not read
entry/src/ohosTest/ets/test/CYLAnimatedItemFallback.test.ets	125	0	not read
entry/src/ohosTest/ets/test/CYLAnimatedItemFlatContrast.test.ets	133	0	not read
entry/src/ohosTest/ets/test/CYLBadgeAnchorWidth.test.ets	48	0	not read
entry/src/ohosTest/ets/test/CYLGlassHighlight.test.ets	124	0	not read
entry/src/ohosTest/ets/test/CYLIconRenderingMode.test.ets	65	0	not read
entry/src/ohosTest/ets/test/CYLPlusButtonTitleBadgeAnchor.test.ets	91	0	not read
entry/src/ohosTest/ets/test/CYLRiveLoopPolicy.test.ets	46	0	not read
entry/src/ohosTest/ets/test/CYLRiveOptions.test.ets	61	0	not read
entry/src/ohosTest/ets/test/CYLSkinUserInterfaceStyle.test.ets	38	0	not read
entry/src/ohosTest/ets/test/CYLTabBarHeight.test.ets	33	0	not read
entry/src/ohosTest/ets/test/CYLTabSlotWidths.test.ets	66	0	not read
entry/src/ohosTest/ets/test/DemoTeardown.test.ets	34	0	not read
entry/src/ohosTest/ets/test/List.test.ets	33	0	not read
entry/src/ohosTest/ets/testability/TestAbility.ets	24	0	not read
entry/src/ohosTest/ets/testability/pages/Index.ets	149	0	not read
entry/test/CYLFirebaseRest.test.mjs	39	0	not read
entry/test/CYLRemoteConfigSkinLogic.test.mjs	78	0	not read
oh-package.json5	11	11	full

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified: a read-only reader went through the library diff; nothing was built, run or tested. Not read: `cylanimateditem/README.md`, locale strings, `entry` sources, test bodies, parts of the view diff. `V` = `CrossPlatform/harmonyos-cyltabbar/cylanimateditem/src/main/ets/CYLAnimatedItemView.ets`.

- Packages are 1.110.0 (`CrossPlatform/harmonyos-cyltabbar/cylanimateditem/oh-package.json5` line 3).
- `CYLAnimatedItemView` new props: `alignment`, `contentInset*`, `accessoryWidth` / `accessoryHeight`, `iconHidden`, `dragMovesView` (V lines 956-965); callbacks `shouldBeginDrag`, `onItemDragEndWithCancel` (V lines 1089-1095). A cancelled drag reports only through the latter.
- Controller adds `stopAnimation()`, `showAnimationLastFrame()` (V lines 272-284) and state readouts that are plain fields, so UI bound to them does not refresh (`CrossPlatform/harmonyos-cyltabbar/cylanimateditem/src/main/ets/CYLAnimatedItemReadout.ts` lines 13-23).
- Layout change: a vertical item without `sizesToContent` now has width 100% (V lines 2195-2196).
- `flutter-asset:` sources are treated like `asset:` (`CrossPlatform/harmonyos-cyltabbar/cylanimateditem/src/main/ets/CYLAnimatedItemSource.ts`, lines 96-106).
