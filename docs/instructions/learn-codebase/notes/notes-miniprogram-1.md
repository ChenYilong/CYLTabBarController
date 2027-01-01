# Notes: WeChat Mini Program packages (notes-miniprogram-1)

- commit read: e63965aa3 (branch master); range since 05448162 · update of 2026-12-31 read at c83110378 (section at the end)
- date: 2026-12-16
- status: UNVERIFIED. Nothing was built, run or tested. Defect claims are leads.
- **Coverage warning (read this first):** the task asked for a full line-by-line read. The changed set is about 1.5 MB (26,906 lines in 191 text files). Only about 3,060 lines (about 11 percent) were delivered to the reader: all engine packages (lottie, pag mostly, rive, gif, svga README/package files), all READMEs and NOTICE files, the small helper files of cyl-tab-bar, and the first half plus the tail of cyl_configuration.js. The large core components (cyl-tab-bar/index.js, cyl-animated-item/index.js and model, cyl-tab-bar-item, badge, stack), all 50 tests and the example pages were NOT read line by line; for them only property lists, key names and counts were extracted with grep/awk. Statements about those files below come from those extracts, from README text, and from the git log subjects. Re-read them in a follow-up run (notes-miniprogram-2).
- Counts: 191 text files changed (4 binary or lockfile files skipped: 2 PNG, 1 GIF, 1 package-lock.json); 24 read in full, 2 partly, 1 skipped as byte-identical copy, 9 skipped as vendored, 155 not read line by line.

## 1. What the area is and how it is built

Six npm packages, all version 1.101.2 (same as the podspec), under CrossPlatform/:

| Package (npm name) | Folder | Role |
|:---|:---|:---|
| cyl-tab-bar-controller-miniprogram | wechat-miniprogram-cyltabbar | The tab bar: custom-tab-bar component set in src/ (cyl-tab-bar, cyl-tab-bar-item, cyl-animated-item, cyl-animated-item-stack, cyl-badge, cyl-glass-lens, cyl-animation-placeholder, cyl-utils, vendored cyl-dealloc-block-executor). package.json: "miniprogram": "src", "main": "src/cyl-tab-bar/cyl_configuration.js". Tests: node --test test/*.test.js (about 366 test cases counted by grep in 44 test files). |
| cyl-animated-item-lottie-miniprogram | lottie-miniprogram | Fork of wechat-miniprogram/lottie-miniprogram (lottie-web 5.13 light canvas build, no eval) plus the cyl-lottie component. src/ is built by webpack into miniprogram_dist (committed); miniprogram_dist/cyl-lottie/index.js is byte-identical to src/cyl-lottie/index.js. |
| cyl-animated-item-pag-miniprogram | pag-miniprogram | cyl-pag component on vendored libpag-miniprogram 4.5.85 (Apache-2.0, Tencent; wasm shipped as libpag.wasm.br). No src/, the component lives directly in miniprogram_dist/cyl-pag. |
| cyl-animated-item-rive-miniprogram | rive-miniprogram | cyl-rive component on @rive-app/canvas-advanced 2.39.1 (MIT) run on a 2D canvas, WASM loaded by WXWebAssembly (rive.wasm.br, Brotli). scripts/cyl_build.js produces miniprogram_dist/rive (committed); cyl-rive/ is hand-written in dist. cyl_rive_options.js is pure and tested in Node. |
| cyl-animated-item-svga-miniprogram | svga-miniprogram | cyl-svga: own SVGA 2.x player (zlib via fflate 0.8.2) on a 2D canvas. Only README, NOTICE and package.json changed in the range; source not re-read. |
| cyl-animated-item-gif-miniprogram | gif-miniprogram | No component: GIF plays in <image>. index.js only exports { cylGIFNeedsNoRuntime: true }. Holds the example's GIF icons (cylExampleResources). |

Design: the tab bar depends on no animation runtime. The animation engines are optional packages bound through abstract nodes (componentGenerics) of cyl-tab-bar, cyl-tab-bar-item and cyl-animated-item: cyl-lottie-view, cyl-pag-view, cyl-rive-view, cyl-svga-view (confirmed in the three index.json files), default cyl-animation-placeholder (emits error). The main code package limit is 2 MB, so the example installs ONE engine (example/scripts/cyl_animation_choice.js: lottie, pag, rive, svga, gif; choice saved in .cyl-animation, default from package.json cylExampleAnimation = lottie). example/scripts: cyl_setup.js, cyl_install_components.js, cyl_sync_shared.js (copies Example-Shared configuration, localization, skins, Lottie icons into example/miniprogram/shared). The example also depends on a local package cyl-tag-list-miniprogram (file:cylclassifymenu-miniprogram).

Engine component contract (shared by cyl-lottie, cyl-pag, cyl-rive, cyl-svga): properties path, loop, autoplay, speed, restingFrame (first/last), fit (contain/cover/fill), colors, label; events ready, complete, loopcomplete, error; methods cyl_play, cyl_pause, cyl_stop, cyl_playFromStart(offsetSeconds), cyl_animation(); a play requested before the file is loaded is kept in cylPendingPlay and run on ready (with the elapsed time added). Per-engine extras: cyl-lottie animationData, cyl_goToAndStop/goToAndPlay/playSegments/setSpeed; cyl-pag wasmPath, cyl_setProgress; cyl-rive artboard, stateMachine, input, triggerInput, active, trigger, numberInput, number, values, duration, tint, wasmPath, cyl_input.

Shared implementation patterns seen in all three engines read: random canvas id set in attached, canvas sized by pixel ratio, a load token (cylLoadToken) that cancels stale loads, a load key / last-inputs compare so that observers (WeChat runs them on every set, even with equal values) reload only on a real change or after a failed load (bugs B8 / B11), and a DevTools-only snapshot mode (CYL_USES_SNAPSHOTS: canvas.toDataURL into an <image> at most every 33 ms) because DevTools moves a canvas inside a fixed bar while scrolling; phones show the canvas.

## 2. Public API and configuration keys

Package entry (cyl_configuration.js exports): cylReadConfiguration, cylConfigurationBadge, cylBadgeValueText, cylAnimationFragment, cylPAG, cylRive, cylSVGA, cylLottie, cylGIF, cylAnimationPath, cylFont, cylRenderingMode, cylArray, cylColor, cylInsets, cylOffset, cylSize, cylStringList, cylBool, cylCompareVersions, cylIsItemEligible, cylImagePath, cylThemes, cylActiveThemeIdentifier, CYLTabBarItemStyle, CYLGlassLensStyle.

Configuration keys the reader uses (grep of the file; the full per-key behaviour was not read): top level CYLTabBarControllerContext, StyleType (name or number 0..3: default, system, flatDesign, liquidGlass), TabButtonTapAnimation (none, scale, zoomIn, bounce, bounceWithFireworks, rotation, flip, fume, frames), TabButtonTapAnimationDuration (0.5 s default, divided by TabBarItemAnimationSpeed), TabButtonPlaysFireworks, TabButtonFireworksImage, TabButtonFlipDirection (1..6), TabButtonTapSoundURL, TabButtonTapHapticStyle (light, medium, heavy), SwipeToSwitchTab, TabBarItemLongPressDuration (0.5), TabBarItemDoubleTapInterval (0.35), LoginRequiredTabBarItemIdentifiers, ThemeIdentifier, DarkThemeIdentifier, Themes (dictionary or list form), UserInterfaceStyle (light, dark, system), Localization, PlusButton, TitlePositionAdjustment, ImageInsets, IconColor, SelectedIconColor, IconRenderingMode, BadgeAnimationType, TabBarItemsAttributes. Item keys: Title, SelectedTitle, Image, SelectedImage, DarkImage, SelectedDarkImage, ImageURLSize, ImageInsets, Identifier, PageIdentifier, PageParameters, Platforms (miniprogram, wechat, weixin, wechat-miniprogram, all), MinimumAppVersion, BadgeValue, BadgeAttributes, TabButtonTapAnimation, Accessibility Label/Hint/Identifier, colors and fonts. Animation keys: CYLTabBarLottie{URL,DarkURL,Size,DarkColors,LoopsWhenUnselected}, PAG{URL,FilePath,Size}, Rive{URL,FilePath,Size,DarkColors}, SVGA{URL,FilePath,Size}, GIF{URL,FilePath,DarkURL,DarkFilePath}, generic CYLTabBarAnimation{URL,FilePath,DarkURL,DarkFilePath,Size,Colors,DarkColors,Options}, CYLTabBarAnimationOptionTint, and CYLTabBarAnimationURLWithOptions. The file extension picks the engine: .json Lottie, .pag / .pag.bin, .riv / .riv.bin, .svga / .svga.bin, .gif.

Skin keys: CYLTabBarThemeIdentifier, CYLTabBarThemeValues, CYLTabBarUserInterfaceStyle (skin level: light, dark, or '' = follow app; a skin that is the dark identifier and not the base is dark by default), CYLTabBarBackgroundColor, ItemTitleColor, SelectedTitleColor, ItemBackgroundColor, ItemSelectedBackgroundColor, ItemIconColor, ItemSelectedIconColor, ShadowColor, ItemBadgeBackgroundColor.

Validation rules (read in source): colors must match #RGB, #RRGGBB or #RRGGBBAA else dropped (B19); an array may arrive as an object {"0":..,"1":..} and cylArray converts it; CGSize needs both numbers above 0; booleans accept true/false/yes/no/1/0; version compare is numeric per part (B24); a tab is dropped when CYLTabBarItemPlatforms is set and does not name this platform, or the app version is older than MinimumAppVersion (unknown version passes) (B22); image route "system:<name>" is looked up in environment.symbols (symbolsByTheme), http(s), data: and "/" paths pass unchanged, others go under imageBasePath; animation routes under animationBasePath, the "#fragment" removed.

Component properties (awk extract of properties blocks):
- cyl-tab-bar: configuration, tabBarHeight (0 = 48 px), strings, symbolsByTheme, imageBasePath, animationBasePath, itemStyle (flat, liquidGlass), glassLensStyle (regular, skeuomorphic), animationSpeed, animationLoop, selectedIdentifier, selectedIndex, loggedIn, appVersion, hiddenIdentifiers, tabBarHidden. Events select, reselect, plustap, loginrequired. Methods (from README): cylSelectIdentifier, cylShowBadgeValue, cylShowBadge, cylClearBadge, cylSetThemeIdentifier, cylThemeIdentifiers, cylPlayLottie, cylSelectAdjacent, cylSetItemStyle, cylSetGlassLensStyle, cylTabBarPlayAll, cylSetAnimationSpeed, cylSetAnimationLoop, cylSetHiddenIdentifiers, cylSetTabBarHidden; behavior cyl_swipe_behavior (cylOnSwipeStart / cylOnSwipeEnd, 60 px, horizontal distance must be at least twice the vertical one, calls tabBar.cyl_swipe(+1/-1)).
- cyl-animated-item (about 110 properties): title, image, selectedImage, placeholderImage, animationUrl, animationData, animationType, selected, enabled, axis, iconSize, loop, speed, autoplay, embedded, showsImageWhenAnimationEnds, drivesAnimationPlayback, restartToken, animationRestartToken, restingProgress, gifFirstFrame/gifLastFrame/gifDuration, riveWasmPath, pagWasmPath, accessory*, dragEnabled, accessibilityLabel, badgeValue, badgeAttributes, reservesBadgeSpace, badgeAccessibilityLabel, badgeTextStyle, colors, iconTint, selectedIconTint, animationTint, animationDarkTint, animationIconTint, animationSelectedIconTint, animationRenderingMode, animationContentMode, item background (itemBackgroundStyle/Color, itemCornerRadius, itemContentHorizontalInset, itemBorderWidth/Color, itemGlassTintAlpha), title typography (titleColor, titleDarkColor, titleFontSize, titleFontWeight, titleLines, titleLineHeight, titleSpacing, userInterfaceStyle), divider (cylInternalDivider, cylDividerColor/Length/Vertical), countdown (countdownDuration, countdownIdleTitle, countdownRunningTitleFormat, countdownFinishedTitle, countdownImage, countdownRunningTitleColor, startsCountdownOnTap, countdownCacheKey), colour roles (builtIn*/subclass*/inherited*), itemHighlightedBackgroundColor, itemDisabledAnimationAlpha, showsLastFrameWhenSelected, playsWhenSelected, disabledWinsImage, showsOutlineWhenIncreaseContrast, respectsReduceMotion, iconWidth, iconHeight, bare, accessibilityHidden, accessibilityRole, itemStyle. Method cylAnimatedItemPlayer() (index.js line 1126).
- cyl-tab-bar-item: title, image, selectedImage, index, positions/insets, lottieFilePath/lottieURL/lottieSizeValue, animationPath/animationSize/animationColors, loopsWhenUnselected, badge* (value, color, size, contentInset, positionAdjustment, animation, boxStyle), iconTint, selectedIconTint, animationTint, animationDarkTint, animationRenderingMode, itemStyle, isDark, glassLensStyle, lensAnimated, animationSpeed, animationLoop.
- cyl-animated-item-stack: items, contentMargin, itemContentHorizontalInset, backgroundAction, axis, spacing, colors, showsDividers, divider*, userInterfaceStyle, hugsContent, dispatchesItemTaps.
- cyl-badge: value, attributes, reduceMotion, textStyle, variant, valueText, dot, styleText, classText.

## 3. Behaviours and invariants docs and skills should state

1. One engine per example (2 MB main package limit); the tab bar never imports an engine; a missing engine shows cyl-animation-placeholder and emits error.
2. WebAssembly cannot be read from miniprogram_npm: libpag.wasm.br and rive.wasm.br must be copied to /cyl-animated-item-pag-miniprogram/libpag.wasm.br and /cyl-animated-item-rive-miniprogram/rive.wasm.br (defaults CYL_DEFAULT_WASM), or set wasmPath. The example installer does it. libpag 4.4.76 fails in DevTools (UnboundTypeError); 4.5.85 works.
3. Package files: .riv / .pag / .svga are not allowed in the code package; use the .bin copy (*.riv.bin, *.pag.bin, *.svga.bin) or a URL / user data file. In cyl-pag and cyl-rive, a path with http(s) that points into wx.env.USER_DATA_PATH (DevTools writes it as http://usr) is read through the file system, not the network.
4. Observers run on every set in WeChat: any host component that re-renders and re-binds an Object property (colors) would restart loads dozens of times a second. All engines compare the last inputs (cyl-lottie: path, animationData by reference, colors by JSON, fit; others: JSON key of path, fit, artboard, stateMachine, colors) and reload only on a change or after a failed load; playback inputs (loop, autoplay, restingFrame) are compared separately so a finished play-once animation is not replayed.
5. A play request before load is kept (cylPendingPlay) and run when ready with the elapsed time added; each tab page owns its own custom tab bar, so cyl_playFromStart(offset) continues a playback another tab bar started.
6. Tab switch contract (README): a switch stops and resets every other tab first (cylStopOtherAnimations), then plays the selected one (cylSyncLottie / cylPlayLottie); engines must stop on pause and cancel a pending play; a seek is not a stop; exception CYLTabBarLottieLoopsWhenUnselected.
7. cyl-rive: a file rests on its first frame until played (state machines that move by themselves, shapes.riv / truck.riv, no longer run from load); the render loop stops after CYL_REST_FRAMES = 2 frames for a resting icon or CYL_SETTLED_FRAMES = 3 for a settled state machine (B32), and wakes (cyl_wake) on any change; tint is painted with source-atop after the frame; play kinds: trigger, viewModelTrigger, number, input (turn off, then on 50 ms later, so a play always makes a transition), restart; loop delay computed by cylRiveLoopDelay (input duration + 0.4 s pause, else animation length, else 1.5 s, divided by speed); options from the path fragment ("#artboard=..&stateMachine=..&input=..") are overridden by properties; duration clamped 0..60, default 1.
8. Rive option parsing is a shared rule with the other platforms: CrossPlatform/animated-item-fixtures/source-options.json (options after the first # or ?, for http(s) only #; asset: prefix dropped; percent-decoding with undecodable text kept; pairs without name or value dropped).
9. Lottie: path loads first and returns a stand-in; when colors are set with a path, the component waits for DOMLoaded, destroys, and replaces its own properties with animationData and path '' (setData on its own properties).
10. PAG ignores colors (kept for parity) and applies speed with PAGFile.setDuration (README).
11. Badge debugging switch: cyl-tab-bar/cyl_debug.js re-exports cyl-badge/cyl_badge_debug.js (docs/Badge-Debugging.md names cyl_debug.js).
12. Badge events (cyl.badge.didShow, didClear, didBecomeReady, animationDidStart, animationDidStop) are now owned by cyl-tab-bar/cyl_badge_events.js (CYLDeallocBlockExecutor 1.4.0 no longer defines them). The vendored executor is pinned to commit 7c636dde08e6d54174a7b58423c1f6002ae5208d (folder MiniProgram of the library); update with scripts/sync-cyldeallocblockexecutor.sh, check with --check.
13. Configuration badges (git log: remote config + badges) are shown once per configuration object; a badge the app showed itself (cylShowBadgeValue) wins; a new configuration replaces the previous configuration's badges (comment in cyl-tab-bar/index.js).
14. Dark mode needs "darkmode": true in app.json for userInterfaceStyle 'system'.

Recent changes in the range (git log subjects only, not read as diffs): Remote Config skin demo and Firebase REST demo in the example (example/miniprogram/utils/cyl_firebase_rest.js, cyl_remote_config_skin.js, pages/remote-config*, tests firebase_rest_demo, remote_config_demo_page, remote_config_skin_demo), Rive icon that does not move stops drawing (perf), a GIF played again no longer stays still or blank, host-described badge and animationContentMode, Home tab cover with light and dark resources, plus title aligned with tab titles, skin can make the bar dark, badges in sample files, Dealloc moved to 1.4.0, SonarCloud clean-ups.

## 4. Defects and leads

| # | Lead | Status |
|:---|:---|:---|
| D1 | cylAnimationFragment and cylFragmentOptions in cyl_configuration.js call decodeURIComponent(value) with no try/catch (lines 404 and 427). A malformed percent sequence in a CYLTabBarAnimation route or CYLTabBarAnimationOptions value throws URIError while reading the whole configuration, whereas cyl_rive_options.js (cylRiveDecode) catches it and keeps the text. | checked in source |
| D2 | cyl-tab-bar/cyl_badge_events.js has CR CR LF ("\r\r\n") line endings (grep for \r lists only this file among the changed set). Editors show a blank line after each line; harmless to Node, but likely an unwanted artefact. | checked in source |
| D3 | The README of wechat-miniprogram-cyltabbar says "four animation packages" and lists lottie, pag, rive, gif only, and lists --animation values "lottie, pag, rive, gif"; example/scripts/cyl_animation_choice.js also has svga, cyl-tab-bar has the cyl-svga-view generic, and the svga package exists. Docs lag the code. | checked in source |
| D4 | The README "Layout" table says test/ holds "Node tests of the configuration reader"; there are 44 test files (about 366 cases) covering components, badges, tint, tab switch, demos. Stale wording. | checked in source |
| D5 | cyl-lottie observers mutate the component's own properties after load when colors are given with a path (setData({animationData, path: ''})). If the host later binds the same path again the compare uses the stored inputs of the new animationData; whether a host that re-binds path loads twice was not traced. | unverified |
| D6 | cyl-rive cyl_stop clears timers and sets the boolean input to false but does not set state.playing = false nor stop the render loop explicitly; the loop stops by itself after the rest frames only if the state machine settles. Whether a stopped icon keeps drawing was not traced. | unverified |
| D7 | cyl-pag cyl_load: when CYL_USES_SNAPSHOTS is on, getContext('webgl', ...) is called before libpag; if libpag asks for another context type the first one wins. In PAG docs this is commented as intended. Low risk. | unverified |
| D8 | package.json "files" of gif, pag, rive, svga lists LICENSE; the folders do contain LICENSE (ls). svga NOTICE and pag NOTICE exist; the lottie package has no NOTICE listed in files (it is a fork of an MIT project; its LICENSE presence was not checked). | unverified |
| D9 | cyl-pag NOTICE gives SHA-256 values for libpag.js and libpag.wasm.br; they were not recomputed. | unverified |

## 5. Documents and skills that look wrong or incomplete

- .agents/skills/cyl-api-map/SKILL.md line 119 names the mini program method `cyl_player()`. The source has only `cylAnimatedItemPlayer()` (src/cyl-animated-item/index.js line 1126); no cyl_player exists in that file. WRONG.
- .agents/skills/cyl-tab-animation/SKILL.md line 35 lists four optional packages (lottie, pag, rive, gif) and Lottie/PAG/Rive only; the svga package, the cyl-svga-view generic and CYLTabBarSVGA* keys exist for the mini program. INCOMPLETE.
- CrossPlatform/wechat-miniprogram-cyltabbar/README.md (not a skill): the package table and the --animation list omit svga (D3); the Layout row for test/ is stale (D4).

## 6. Open questions

- Does docs/WeChat-Mini-Program.md describe svga, and the rive "tint / darkTint" keys, as the code does? (not opened)
- Are the engine abstract nodes meant to be four (lottie, pag, rive, svga) with gif separate? README says three nodes in one place and four in another.
- Does the lottie package's webpack build reproduce miniprogram_dist exactly (only a cmp of the component file was done)?
- What is in cylclassifymenu-miniprogram (dependency of the example, not in the changed set)?

## 7. Not covered (needs another reader)

All 44 test files, the example pages and utils, cyl-tab-bar/index.js (1,473 lines), cyl-animated-item/index.js and cyl_animated_item_model.js (about 85 KB each), cyl-tab-bar-item, cyl-badge, cyl-animated-item-stack, cyl-glass-lens, cyl_animated_item_player/contrast/countdown, the svga source, the middle of cyl_configuration.js (about lines 400 to 770) and lines 301 to 339 of cyl-pag/index.js.

## 8. Per-file table (path relative to CrossPlatform/; total lines; lines read; note)

path	total_lines	lines_read	note
gif-miniprogram/README.md	16	16	full
gif-miniprogram/miniprogram_dist/index.js	9	9	full
gif-miniprogram/package.json	21	21	full
lottie-miniprogram/README.md	104	104	full
lottie-miniprogram/miniprogram_dist/cyl-lottie/index.js	474	0	skipped: byte-identical build copy of src/cyl-lottie/index.js (cmp)
lottie-miniprogram/package.json	53	53	full
lottie-miniprogram/src/cyl-lottie/index.js	474	474	full
lottie-miniprogram/test/cyl_lottie.test.js	397	0	not read (budget): test
pag-miniprogram/NOTICE	9	9	full
pag-miniprogram/README.md	25	25	full
pag-miniprogram/miniprogram_dist/cyl-pag/index.js	445	405	partial (middle not delivered, see section 8)
pag-miniprogram/package.json	24	24	full
rive-miniprogram/NOTICE	11	11	full
rive-miniprogram/README.md	28	28	full
rive-miniprogram/miniprogram_dist/cyl-rive/cyl_rive_options.js	186	186	full
rive-miniprogram/miniprogram_dist/cyl-rive/index.js	794	794	full
rive-miniprogram/package.json	30	30	full
rive-miniprogram/test/cyl_rive_options.test.js	89	0	not read (budget): test
rive-miniprogram/test/cyl_rive_rest.test.js	145	0	not read (budget): test
svga-miniprogram/NOTICE	11	11	full
svga-miniprogram/README.md	25	25	full
svga-miniprogram/package.json	29	29	full
wechat-miniprogram-cyltabbar/NOTICE	15	15	full
wechat-miniprogram-cyltabbar/README.md	138	138	full
wechat-miniprogram-cyltabbar/example/miniprogram/app.js	247	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/app.json	60	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/custom-tab-bar/index.js	274	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/custom-tab-bar/index.json	10	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/custom-tab-bar/index.wxml	27	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/badge-tags/index.js	53	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/badge-tags/index.json	6	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/badge-tags/index.wxml	10	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/badge-tags/index.wxss	40	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/demo/index.js	81	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/demo/index.json	6	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/demo/index.wxml	36	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/glass/index.js	191	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/glass/index.json	7	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/glass/index.wxml	106	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/home/index.js	546	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/home/index.json	1	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/home/index.wxml	73	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/home/index.wxss	300	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/inset/index.js	28	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/inset/index.json	6	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/inset/index.wxml	12	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/inset/index.wxss	32	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/item/index.json	6	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/lottie/index.js	130	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/lottie/index.json	9	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/lottie/index.wxml	115	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/me/index.js	185	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/me/index.wxml	97	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/message/index.js	75	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/message/index.wxml	28	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/publish/index.wxml	8	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/pushed/index.json	4	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/pushed/locked.json	5	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/released/index.js	22	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/released/index.json	3	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/released/index.wxml	4	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/released/index.wxss	2	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config-skin/index.js	220	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config-skin/index.json	8	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config-skin/index.wxml	15	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config-skin/index.wxss	25	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/index.js	152	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/index.json	7	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/index.wxml	9	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/index.wxss	23	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/template.json	25	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/pages/web/index.wxml	25	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/shared/configuration.js	67	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/shared/strings_more.js	513	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_demo_cases.js	184	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_demo_skins.js	175	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_demo_strings.js	721	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_demo_tags.js	73	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_demo_teardown.js	109	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_firebase_rest.js	105	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_home_actions.js	263	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_item_players.js	56	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_remote_config_skin.js	499	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_scroll_pause.js	14	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_tab_page.js	64	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/package.json	25	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/project.config.json	32	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/scripts/cyl_animation_choice.js	67	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/scripts/cyl_install_components.js	166	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/scripts/cyl_setup.js	26	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/scripts/cyl_sync_shared.js	514	0	not read (budget): example
wechat-miniprogram-cyltabbar/example/test-ui/cyl_tab_bar.ui.test.js	1081	0	not read (budget): example
wechat-miniprogram-cyltabbar/package.json	31	31	full
wechat-miniprogram-cyltabbar/src/cyl-animated-item-stack/cyl_animated_item_stack_model.js	232	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item-stack/index.js	132	0	not read line by line; property list extracted with awk
wechat-miniprogram-cyltabbar/src/cyl-animated-item-stack/index.wxml	58	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item-stack/index.wxss	36	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_animated_item_contrast.js	191	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_animated_item_countdown.js	189	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_animated_item_model.js	1183	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_animated_item_player.js	178	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_animation_events.js	99	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_engine_methods.js	26	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/cyl_one_color_detector.js	106	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/index.js	1244	0	not read line by line; property list extracted with awk
wechat-miniprogram-cyltabbar/src/cyl-animated-item/index.json	20	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/index.wxml	73	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animated-item/index.wxss	156	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-animation-placeholder/index.js	55	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-badge/cyl_badge_debug.js	18	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-badge/cyl_badge_model.js	185	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-badge/index.js	41	0	not read line by line; property list extracted with awk
wechat-miniprogram-cyltabbar/src/cyl-badge/index.json	4	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-badge/index.wxml	3	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-badge/index.wxss	55	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/LICENSE	19	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/VENDORED.md	13	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/center.js	144	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/controller.js	185	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/index.js	9	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/log.js	31	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/package.json	12	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/registry.js	334	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-dealloc-block-executor/types.js	49	0	skipped: vendored copy (VENDORED.md, pinned commit)
wechat-miniprogram-cyltabbar/src/cyl-glass-lens/index.js	30	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-glass-lens/index.wxml	2	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-glass-lens/index.wxss	66	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar-item/cyl_tab_bar_item_model.js	242	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar-item/index.js	257	0	not read line by line; property list extracted with awk
wechat-miniprogram-cyltabbar/src/cyl-tab-bar-item/index.json	22	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar-item/index.wxml	50	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar-item/index.wxss	101	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/cyl_badge_events.js	16	16	full
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/cyl_configuration.js	862	490	partial (middle not delivered, see section 8)
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/cyl_debug.js	14	14	full
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/cyl_swipe_behavior.js	37	37	full
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/cyl_tab_bar_item_style.js	67	67	full
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/index.js	1473	0	not read line by line; property list extracted with awk
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/index.json	22	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/index.wxml	91	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-tab-bar/index.wxss	257	0	not read (budget): src
wechat-miniprogram-cyltabbar/src/cyl-utils/index.js	10	0	not read (budget): src
wechat-miniprogram-cyltabbar/test/cyl_animated_item.test.js	254	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_background.test.js	131	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_badge_anchor.test.js	85	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_component.test.js	451	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_content_mode.test.js	121	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_contrast.test.js	147	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_countdown.test.js	237	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_divider.test.js	253	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_flat_contrast.test.js	71	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_parity.test.js	363	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_player.test.js	355	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_source.test.js	36	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_stack.test.js	138	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_animated_item_tint.test.js	127	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_badge_component.test.js	71	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_badge_model.test.js	137	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_configuration.test.js	275	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_configuration_badges.test.js	131	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_demo_tags.test.js	45	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_demo_teardown.test.js	72	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_engine_contract.test.js	176	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_example_item_players.test.js	84	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_lifecycle_forwarding.test.js	131	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_plus_title_align.test.js	19	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_skin_style.test.js	82	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_syntax_guard.test.js	167	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_badge_accessibility.test.js	79	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_badge_box.test.js	53	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_cleanup.test.js	89	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_height.test.js	53	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_item.test.js	143	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_plus_title_badge_anchor.test.js	63	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_redraw.test.js	105	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_bar_selection.test.js	92	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_flicker.test.js	106	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_paint.test.js	145	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_route_sync.test.js	63	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_switch.test.js	206	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tab_tap_animation.test.js	79	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_tint_rendering.test.js	228	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/cyl_utils_layering.test.js	35	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/firebase_rest_demo.test.js	76	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/fixtures/lottie_camera_one_color.json	236	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/fixtures/lottie_gradient.json	200	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/fixtures/lottie_multi_color.json	0	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/remote_config_demo_page.test.js	79	0	not read (budget): test
wechat-miniprogram-cyltabbar/test/remote_config_skin_demo.test.js	227	0	not read (budget): test
	?	0	not read (budget): src
Changes:	?	0	not read (budget): src

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified; diff read of `CrossPlatform/wechat-miniprogram-cyltabbar/src/cyl-tab-bar` and `package.json` only. The core components not read on 2026-12-16 are still not read.

- A URL fragment value that cannot be percent-decoded is kept as written instead of throwing (`cyl_configuration.js` line 396, `cylDecodeFragmentValue`).
- Plus button title alignment uses image height 0 when no image is shown (`index.js` line 884).
- Package version 1.110.0.
