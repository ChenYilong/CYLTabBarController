# Android library and examples: reading note 1 (Example-Android)

- commit read: e63965aa3 (branch master), compared with 05448162 · update of 2026-12-31 read at c83110378 (section at the end)
- date: 2026-12-16
- status: unverified (nothing was built, run or tested; this is a reading note, and coverage is PARTIAL, see section 9)
- scope: Example-Android and every module in it. The CrossPlatform wrappers (React Native, Flutter) are other readers' areas.

## 0. Honest coverage statement

The task asked for every changed file to be read in full. The changed set is 355 files and 66168 lines (git diff --diff-filter=AM 05448162..HEAD). That did not fit in one reader. What was really done:

- read in full (all lines, comments in Chinese and blank lines filtered from the view only): 27 files, listed in table A, plus the build files in table B;
- read as a diff against 05448162 (all added and removed lines, Chinese comment lines filtered): 6 core files (table C);
- NOT read (structure known only from file names, diff statistics, grep of declarations or the module headers): the rest. Their share is in table D. Claims about these files in sections 2 to 7 come from comments of other files, docs, grep, or the diff stat, and are marked "from names/grep".
Treat the "full" files as the only ones whose lines were all seen.

## 1. What the area is and how it is built

Gradle multi-project build in Example-Android (root name CYLTabBarControllerAndroid). Settings (settings.gradle.kts) include, when the build is the root ("standalone"): :tabpages, :cylutils, :cylbadge, :cylanimateditem, :classifymenu (directory cylclassifymenu, git-ignored, fetched at the commit in CrossPlatform/harmonyos-cyltabbar/classifymenu.pin by scripts/fetch-classifymenu.sh android; its build file is the checked-in cylclassifymenu.build.gradle.kts), :cyltabbar, :demokit, :app, :example-gif, :example-pag, :example-rive, :example-remoteconfig. When another build includes the folder (gradle.parent != null) only the five library modules are included and nothing outside the folder is read or run.

Module layers, bottom to top (each higher module uses api(project(...)) of the ones below):
1. :cylutils (namespace com.cyl.utils; artifact cyl-utils): geometry and font types (CYLEdgeInsets, CYLFont in package com.cyl.tabbar; CYLOffset, CYLSize, CYLEnums, CYLLocalization are named in its header but live elsewhere or in files not read). The ONLY module that declares the lifecycle library CYLDeallocBlockExecutor (api(libs.cyldeallocblockexecutor), release 1.4.0 from JitPack, group <jitpack group>.CYLDeallocBlockExecutor). "D8" in comments is the design decision that only this module depends on it.
2. :cylbadge (namespace com.cyl.badge; artifact cyl-badge): CYLBadge.kt (CYLBadgeView, CYLBadgeState, View.cylShowBadge...), CYLBadgeAppearance (global defaults), CYLBadgeAttributeKey (style keys of a configuration), CYLBadgeEvents, interface CYLBadgeHosting. Sees no tab bar class. Build option: resValue bool cyl_badge_animation_disabled from -PcylBadgeAnimationDisabled=true. Strings cyl_badge_strings.xml in 34 locales; res/raw/cyl_badge_keep.xml keeps cyl_badge_* strings and bools against resource shrinking (the badge looks resources up by name because the React Native and Flutter wrappers compile its sources into their own namespace).
3. :cylanimateditem (namespace com.cyl.animateditem; artifact cyl-animated-item): the animation engine (Lottie, PAG, Rive, SVGA, GIF animators, registry), CYLAnimatedItemView (2507 lines, animated icon + title view to subclass), CYLAnimatedItemStackView, Liquid Glass drawing (CYLLiquidGlass, CYLLiquidGlassEffects, CYLLiquidGlassView, CYLGlassBehind, CYLGlassEdge), colour roles and contrast, CYLAnimatedItemPlayer, CYLAnimatedItemSource, CYLUserInterfaceStyle (per-view night mode). No dependency on the tab bar. api(project(":cylbadge")).
4. :tabpages (pure Kotlin/JVM; artifact cyl-tab-bar-controller-pages): page registry and configuration rules; only build.gradle.kts changed in the range (its sources were not in the changed set).
5. :cyltabbar (namespace com.cyl.tabbar; artifact cyl-tab-bar-controller): CYLTabBarController (2323 lines), CYLTabBar (1501), CYLTabBarHostView (979, used by RN and Flutter), CYLTabBarConfigurationParser (2727, every iOS file format), CYLTabBarConfiguration, CYLTabBarManifest (+ loader, conditions), CYLRemoteConfig (new), CYLResourceRoute, CYLPlusButton, themes, styles. api(:tabpages, :cylanimateditem, :cylbadge); viewpager2 is compileOnly.
6. :demokit (namespace com.cyl.tabbar.demokit): demo code shared by the demo apps; adds Example-Shared/Configurations, the iOS CYLTabBarController.bundle resources and the iOS LottieResources folder as asset source dirs; api(:cyltabbar), implementation(:classifymenu).
7. Apps: :app (com.cyl.tabbar.demo, minify on in release), :example-gif, :example-pag (libpag; task fetchPAGResources runs scripts/fetch-animation-resources.py PAGResources when tab_home.pag is missing, ignore exit value), :example-rive, :example-remoteconfig (new, see section 5).

Common: compileSdk 35, minSdk 23, Java/Kotlin 17, AGP 8.7.3, Kotlin 2.0.21 (gradle/libs.versions.toml), Robolectric 4.14.1, lottie 6.6.2, libpag 4.5.98, rive 10.3.0, SVGAPlayer 2.6.1. Every configuration is dependency-locked (allprojects dependencyLocking lockAllConfigurations; each module has gradle.lockfile, update with --write-locks). Repositories: google, then the Maven Central mirror at maven-central.storage-download.googleapis.com (first, to avoid HTTP 429 from Maven Central, also for the Gradle plugins), then mavenCentral, jitpack.io limited to com.github.yyued and <jitpack owner group> groups; FAIL_ON_PROJECT_REPOS.

Publishing (root build.gradle.kts, scripts/publish-android.sh): groups <published group>; version from CYLTabBarController.podspec s.version unless -PcylVersion; publish list in the script is MODULES=(:tabpages :cylutils :cylbadge :cylanimateditem :cyltabbar); signing from SIGNING_KEY/SIGNING_PASSWORD or gpg, skipped without a key; repos: staging folder (Central bundle) and GitHub Packages. Each module's javadoc jar carries docs/*.md (cyltabbar: Android-Library.md, Android-API-Map.md, Configuration-File.md; cylanimateditem: Animated-Item.md; cylbadge and cylutils: Animated-Item-Badge.md).

Tests: JVM unit tests with Robolectric (unitTests.isIncludeAndroidResources, Robolectric jars from the same mirror via system properties). Test file counts: cyltabbar 44, cylanimateditem 44 (+ fixtures json/gif), cylbadge 4, app 3, example-gif 1, example-remoteconfig 2. cyltabbar tests read the shared configuration file Example-Shared/Configurations/cyl_tabbar_configuration.json through system property cyl.sharedConfiguration. CI (.github/workflows/android.yml): gradle 8.14.3, `gradle -p Example-Android testDebugUnitTest :tabpages:test lintDebug assembleRelease`, retry only on "Too Many Requests", then scripts/publish-android.sh staging --skip-tests.

## 2. Public API and configuration keys (new or changed since 05448162)

### 2.1 Remote Config (CYLRemoteConfig.kt, read in full; CYLTabBarConfiguration.kt, read in full)
- Interfaces (no Firebase in any library): CYLRemoteConfigSource { identifier; fetch(completion(payload?, Throwable?)) } (completion once, on the thread the service completes on), CYLRemoteConfigMapper { sourceIdentifier; configuration(payload) throws CYLConfigurationException }, CYLRemoteConfigPayload(sourceIdentifier, values: Map<String, Any?>, valueTypes: Map<String, CYLRemoteConfigValueType>), enum CYLRemoteConfigValueType { STRING, NUMBER, BOOLEAN, JSON } with of(name) (case-insensitive).
- CYLRemoteConfigMappers registry (register, unregister, mapper); "firebase" is pre-registered (CYLFirebaseRemoteConfigMapper, IDENTIFIER "firebase"). A STRING-typed key keeps its text if it does not parse as JSON.
- CYLRemoteConfigLoader(source, mapper = null, context = null).load(defaults, completion(CYLRemoteConfigResult)): defaults first, mapped values over them key by key; result has configuration, isRemote, error, manifestSource. Rules: the remote CYLTabBarControllerConfigurationVersion.versionNumber lower than the defaults' is refused (NotEligible); the result must have a tab (requireTabs, NoTabs); parameter CYLTabBarManifest (MANIFEST_KEY) must be a dictionary and needs a Context (else UnsupportedManifest); the manifest is downloaded and verified by CYLTabBarManifestLoader.loadManifestWithDictionary; on manifest refusal with a fallback "isRemote" is true and error says why: callers must decide by isRemote, not error.
- CYLTabBarConfiguration: configurationWithRemoteConfigValues(values) (also on CYLTabBarController as a @JvmStatic), versionNumber(configuration), configurationWithRoute(s), sourceOfRoutes, withRoutedFile, parse(bytes, format), loadConfigurationWithURL(Request), CYLURLRequest, drawable(context, name) (asset: prefix, folder-qualified asset names, @2x/@3x density, else imageResolver), colorValue (#RGB, #RRGGBB, #RRGGBBAA), boolValue, edgeInsetsValue, offsetValue, sizeValue, tapAnimationValue, iconRenderingModeValue, cyl_normalizedConfiguration(configuration, platform = "android", appVersion, darkMode). Error enum CYLTabBarConfigurationError codes 1..14 (FileNotFound=1 ... AssetInvalid=14). Max file or response size 5 MB.
- CYLTabBarConfigurationParser (diff): new internal object CYLRemoteConfigReader (WHOLE_CONFIGURATION_KEY "CYLTabBarConfiguration", PARAMETER_PREFIX "CYL"), dictionaryWithRemoteConfigValues, template JSON reading (parameters and parameterGroups, valueType, defaultValue; useInAppDefault skipped; template version number kept as CYLTabBarControllerConfigurationVersion), remote_config_defaults.xml entry maps, iOS defaults plist with JSON strings (only for the property list format, owner decision on PR 813). Protobuf text schema gained CYLTabBarItemBadgeValue, map:CYLTabBarItemBadgeAttributes and field 16 CYLTabBarControllerBadgeAnimationType.
- Manifest (diff): conditions subset adds dateTime comparisons with dateTime('ISO', 'zone'); fractional seconds removed; manifest in hand (Remote Config) skips conditions and needs a hash per asset and http(s) only; downloads capped at 10 MB per asset and 60 s; stale ".download-" staging folders removed after 10 minutes; saved manifests with conditionsResolved=true are not evaluated again.

### 2.2 Badges from a configuration (CYLConfigurationBadges.kt, read in full)
Keys CYLTabBarItemBadgeValue, CYLTabBarItemBadgeAttributes (also inside CYLTabBarControllerPlusButton), CYLTabBarControllerBadgeAnimationType; theme key CYLTabBarItemBadgePositionAdjustment (centerOffset); CYLTabBarItemBadgeBackgroundColor is accepted and colors nothing (the CYLBadge colour comes only from its own API). Value "dot" = red dot, "" = clear, number 5.0 becomes "5". One path shows every badge: CYLConfigurationBadges.show (used by the controller and CYLTabBarHostView), which remembers applied keys so a key removed later returns to its default. Configuration badges are applied once after the buttons exist (cyl_applyConfigurationBadges); a badge shown by the app before wins; a skin switch never brings a file badge back; updateTabBarItemAtIndex with badge keys shows them at once. Theme badge look is re-applied after every rebuild of the buttons. A rebuilt tab keeps its badge (cyl_carryBadgesOver by CYLTabBarItemIdentifier, else index while counts are equal; the plus button too).

### 2.3 Badge API renamed on Android (diff of CYLBadgeExtensions.kt; CYLBadge.kt structure)
The Android badge extension functions moved from snake style to camel style: View.cyl_showBadge, cyl_clearBadge, cyl_isShowBadge, cyl_badge, cyl_pauseBadge/resumeBadge ... are now View.cylShowBadge, cylClearBadge, cylIsShowBadge, cylBadge, cylPauseBadge, cylResumeBadge, cylIsPauseBadge, cylMoveBadgeTo, cylRefreshBadge, cylBadgeState, cylBadgeOrigin, cylApplyBadgeAttributes(map), cylResetBadgeAttributes(keys), TextView.cylBadgeTextDisplaying(). The removed lines include CYLTabBarItem.cyl_showBadge, MenuItem.cyl_showBadge and others. grep of main sources finds no remaining definition of the old names; only a "Deprecated badge points" block (@Deprecated ReplaceWith to the new names, lines ~546-590 of CYLBadgeExtensions.kt) exists for the old tab badge point names. Hosts adopt interface CYLBadgeHosting { cylBadgeAnchorView; cylBadgeIconView; cylBadgePlacesBadge (default false); cylBadgeHostDescribesBadge (default false) } (CYLTabBarItemButton and CYLPlusButton do). Event names: cyl.badge.didShow, didClear, didBecomeReady, animationDidStart, animationDidStop; animation events cyl.animation.didStart, didPause, didResume, didStop (object AnimationEvents in CYLAnimationEvents.kt, same strings as iOS, HarmonyOS, Mini Program; CYLDeallocBlockExecutor 1.4.0 no longer defines them).
CYLBadgeAppearance.globalAppearance (singleton, private constructor; defaults red/white, font 9 bold, radius 4, margin 8, max 99; setters sanitize non-finite values) and CYLBadgeAppearance.reset().

### 2.4 Other API additions found in diffs
- Standalone CYLTabBar (CYLTabBar.kt diff): var items: List<CYLTabBarItem> (ignored while a controller owns the bar; forces CYLFlatDesignTabBarStyle), selectedItem (private set), delegate: CYLFlatDesignTabBarDelegate? (fun tabBar_didSelectItem(tabBar, item), optional), item.cyl_tapBlock now takes the item only (refactor, as iOS PR 854), disabled item ignores taps.
- CYLTabBarHostView: didPostLifecycleEvent: ((name, userInfoJSON) -> Unit)? relays the 4 animation and 5 badge events through LifecycleCenter custom callbacks (registered while attached, key per instance); tabCoverDarkImages (dark covers, drawn by new CYLTabBarCoverImageView, which follows the skin's CYLTabBarUserInterfaceStyle first, then the system); animationsPaused (pauseAllAnimations/resumeAllAnimations, for RN/Flutter lists); CYLTabBarControllerThemeIdentifier in a configuration is applied when it differs from the last requested skin (requestedSkin) so a Remote Config change switches the skin while an unchanged value leaves the app's choice alone; routed files (CYLTabBarControllerConfigurationRoute and ManifestRoute) are resolved first (withRoutedFile); plus button identifier falls back to CYLTabBarItemPageIdentifier; controller.cyl_backdropHost = host so Liquid Glass samples views behind the host.
- CYLTabBarController: default tabBarHeight is now CYLConstants.CYLDefaultTabBarHeight = 64 dp (was cyl_systemTabBarHeight(context), Material 80 or 56); cyl_systemTabBarHeight stays public. Pages containers get ids from a counter starting at 0x00C00000 (not View.generateViewId). cyl_removeRestoredPages removes pages of a destroyed controller after activity recreation (tags matching CYLTabBarController--?N-(N|plus|more) whose owner is not in liveFragmentTags). Layout block and memory warning now go through CYLDeallocBlockExecutor keys "cyl.core.layoutBlock" and "cyl.core.memoryWarning"; setViewDidLayoutSubViewsBlock(once) re-arms the callback; ON_DESTROY runs the teardown (removes theme listeners, unregisters component callbacks). cyl_badgeAnimationTypeOfConfiguration property. A skin's CYLTabBarUserInterfaceStyle sets the bar's per-view night mode (cyl_setUserInterfaceStyle), but is ignored while tabBarStyleType is LiquidGlass (as iOS); skin changes of bar colours are undone by themeRestores when the skin changes.
- CYLTabBarItemButton: tab icon tint filter via CYLTabIconTint (full tint colour for icons whose max alpha is below 250, measured once per bitmap, cached); FlatDesign unselected icon without icon colour takes unselectedTintColor; animation tint resolved by the component from hostIconColor/hostSelectedIconColor (cyl_passTitleColorsToAnimation); owner decision 2026-11-27: a tab animation URL with no tint and no renderingMode uses the component's automatic mode (a one-colour Lottie JSON/GIF follows the title colour); tab bar sets drivesAnimationPlayback=false and tintsStaticImageAutomatically=false.
- CYLPlusButton: implements CYLBadgeHosting (cylBadgePlacesBadge true); when it shows only its title the badge anchors to the title's right edge and top.
- CYLScrollReporting.listViewScrollStateChanged(listView, scrollState) (ListView and GridView scroll states to LifecycleCenter); CYLSpring (damped spring, step capped at 64 ms, sub-steps 4 ms) used by the Liquid Glass bar.
- CYLResourceRoute (read in full up to line ~123 of 213): prefixes bundle:, sandbox:Documents|Caches|tmp|<data folder>, file:, absolute /, ~/, ASSET_PREFIX "asset:", relative to baseDirectory; query name/theme/version/format picks {name}[-{theme}][@{version}].{format}; Source enum Bundle/Sandbox/Local (named as Firebase VALUE_SOURCE_*); extension order json, json5, jsonc, yaml, yml, plist, xml, toml, ini ... strings.
- CYLAnimatedItemSource.parse(input) (file plus # or ? options, inline JSON when text starts with "{", asset: prefix removed; shared fixtures CrossPlatform/animated-item-fixtures/source-options.json); CYLAnimatedItemPlayer (supportsSpeed: Lottie, PAG, Rive, SVGA; supportsProgress: Lottie, PAG, SVGA; supportsColors: Lottie, Rive; GIF none; loops for every type; stopAtProgress; onEnded; applyColors); CYLAnimationEngines (types Lottie, PAG, Rive, SVGA, GIF; typeOf, isAvailable, knownTypes, dependencyOf, warnMissingEngine in debuggable apps only, resourceMissingListener); CYLTabBarItemAnimationKeys.java (animation keys plus Rive options input/numberInput/triggerInput/stateMachine/artboard/viewModelInstance/darkViewModelInstance, tint, darkTint); View.cyl_setUserInterfaceStyle(nightMode) / cyl_userInterfaceStyle / cyl_styleConfiguration(base) (tag cyl_user_interface_style, lookup walks parents); CYLRiveInputPass (internal pure rules: hasEnd, offMilliseconds, caps 50 and 1500 ms).

## 3. Behaviours and invariants docs/ or skills should state

1. Module direction is fixed: cylutils <- cylbadge <- cylanimateditem <- cyltabbar (+ tabpages). cylbadge and cylanimateditem never import tab bar classes; the lifecycle library is declared only in cylutils. The five library modules are published together with the same group and version (podspec version).
2. The packages do not match the modules: cylutils and cylbadge use package com.cyl.tabbar (a package may span modules; namespaces are com.cyl.utils and com.cyl.badge), cylanimateditem uses com.cyl.animateditem.
3. Resources of cylbadge and cylanimateditem are found by name (getIdentifier); consumers that shrink resources need the keep files (res/raw/cyl_badge_keep.xml, cyl_animated_item_keep.xml, shipped in the AARs).
4. Remote Config never links Firebase in the libraries; only example-remoteconfig links the Firebase SDK, and only applies the google-services plugin when example-remoteconfig/google-services.json exists (never committed). Values come from Gradle properties cylFirebaseProjectId, cylFirebaseApiKey, cylFirebaseAppIdAndroid, cylRemoteConfigTemplateUrl or the environment CYL_FIREBASE_PROJECT_ID, CYL_FIREBASE_API_KEY, CYL_FIREBASE_APP_ID_ANDROID, CYL_REMOTE_CONFIG_TEMPLATE_URL; empty means the bundled template.
5. A configuration from Remote Config is always merged over the shipped defaults; a lower version number, a missing tab or an invalid value keeps the defaults and reports an error; use result.isRemote.
6. A remote manifest is stricter than a local one: every asset needs a hash, http(s) only, size and time limits; since 2026-12-13 a manifest loaded from its own http(s) URL follows the same two rules, a file: URL needs only the hash.
7. Badge persistence: file badges are applied once; a skin switch, reload or updateTabBarItemAtIndex without badge keys does not re-show them; badges survive rebuilt buttons.
8. Default tab bar height on Android is 64 dp above the safe area, not the theme's Material height.
9. The skin's interface style has no effect on a Liquid Glass bar.
10. The demo apps' asset catalogs come from the iOS examples; release builds drop .lproj, Configurations, AppIcon.appiconset and Info.plist assets (ignoreAssetsPatterns).

## 4. Defects and leads (all unverified unless marked)

| # | Lead | Status |
|---|---|---|
| 1 | Public API break: Android badge functions were renamed cyl_xxxBadge to cylXxxBadge; most old names (View, CYLTabBarItem, MenuItem, Fragment extensions) are deleted without deprecated aliases, which contradicts the rule "Never remove or change a public API" (AGENTS.md tag code). Only the old "tab badge point" names carry @Deprecated shims. Docs/Android-API-Map.md already lists the new names. Check CrossPlatform wrappers and the example apps for old names (grep of Example-Android main found none). | checked in source (diff + grep) |
| 2 | Stale header comments say "Not compiled yet" in cylbadge CYLBadgeAttributeKey.kt, CYLBadgeAppearance.kt and cylutils CYLFont.kt; the modules are in the build and have tests. | checked in source |
| 3 | Comments marked "UNVERIFIED (written without a compiler/never built)" remain in main sources: CYLTabBarController.kt line ~124 (pages bottom inset), CYLTabBarManifest.kt lines ~426 and ~562 (fractional seconds, conditionsResolved), CYLRemoteConfig.kt line ~145 (STRING-typed JSON text). Either verified by later tests or still open. | checked in source (comment text only) |
| 4 | libs.versions.toml comment on cyldeallocblockexecutor says "see cyltabbar/build.gradle.kts" but the dependency is declared only in cylutils/build.gradle.kts; cylutils/build.gradle.kts has a TODO "replace the commit pin (JitPack) with a release" while the version is a release 1.4.0 (JitPack). The published POM references an artifact that is only on JitPack: Maven Central consumers cannot resolve it (the TODO says the next release waits for it). | checked in source |
| 5 | Root build.gradle.kts comment about publishing lists only tabpages, cyltabbar, cylanimateditem while the code and the script publish also cylbadge and cylutils; the CI workflow header says "four demo Apps" while there are five (app, gif, pag, rive, remoteconfig). | checked in source |
| 6 | CYLResourceRoute.locationOf joins the part after "sandbox:Caches/", "Documents/" or "~/" without normalizing ".."; a route that reaches the configuration (CYLTabBarControllerConfigurationRoute can come from Remote Config values) could name a file outside the intended folder. The file is only parsed as a configuration, so impact is limited to what a parse error or the parsed keys reveal. Not read to the end of the file (lines 123-213 unseen). | unverified (guess from the first 123 lines) |
| 7 | CYLTabBarConfiguration.numbers() accepts a Map with the keys top/left/bottom/right case-insensitively but CYLBadgeAttributeKey.insets documents an array in the same order; CYLEdgeInsets constructor order is (top, left, bottom, right) while iOS UIEdgeInsets is (top, left, bottom, right) too; no conflict found, listed as a check. | unverified |
| 8 | CYLTabBarConfiguration.loadConfigurationWithURLRequest follows redirects by default (HttpURLConnection) including http to https only within same protocol; no scheme check on url (file: and ftp: URLs reach URI.toURL().openConnection). The manifest download() does check the scheme (http, https, file). | checked in source for this function |
| 9 | FakeRemoteConfigBackend and SkinStore use commit() on the main thread paths (SharedPreferences) in a demo only. Low value. | unverified |
| 10 | CYLRemoteConfigLoader.load: when the manifest is present and applying it throws after some state, defaults are returned; error carries the reason. completion may run on a background thread (documented). Callers of CYLTabBarController must hop to the main thread. | checked in source (docs say so) |
| 11 | CYLTabBarController.pagesBottomInset now uses maxOf(cyl_overlayTabBarHeight(), tabBar.height); the bar layout listener re-requests insets when the height changes. Written "without a compiler or a device" per its own comment. | unverified |

## 5. example-remoteconfig and demos (partly read)

- example-remoteconfig (new app, com.cyl.tabbar.example.remoteconfig): sources RemoteConfigSources.kt (read in full): payloadFromTemplate, payloadFromFetchResponse, BundledTemplate(asset "RemoteConfigDemo/template.json"), TemplateUrl (https only), FirebaseRest (client REST fetch, no installation token; verified only through CI per its comment), FirebaseSdk (fetchAndActivate, remote-source values only, real-time listener, ifConfigured), payloadFromValues. FakeRemoteConfig.kt (full): a fake server in SharedPreferences "CYLFakeRemoteConfigServer" with publish(skin), publishBadge(identifier, value), offline switch, 600 ms latency, launch extras CYLFakePublish and CYLFakeOffline, broadcast com.cyl.tabbar.example.remoteconfig.FAKE_PUBLISH. SkinStore.kt (full): remembers ACTIVE and PENDING overlays (keys CYLTabBarControllerThemeIdentifier, CYLTabBarControllerThemes, CYLDemoThemeFollowsSystem, badges by tab identifier CYLDemoTabBadges), so the next launch starts from activated values. Skins.kt (full): 17 iOS skins plus remote-only "campaign"; DARK/DEFAULT identifiers; follow-system mapping. MainActivity.kt (282 lines) and SkinPageFragment.kt: not read. Assets: default_configuration.json, template.json (not read).
- demokit: DemoCatalog (368), DemoGallery (443), DemoList (248), DemoBadgeTagActivity (237), DemoTagList, DemoThemes, DemoTeardown, DemoContentInsetActivity, DemoReleasedActivity, DemoPlate, DemoPlusButton, DemoShared, DemoText: not read (names and the build file only). demokit uses :classifymenu from a git-ignored folder fetched at build time.
- app tests: DemoTeardownTest, DemoHomeCoverTest, DemoAppearanceSwitchTest (not read).
- All demo apps have a launch splash (cyl_launch_logo.png 587 lines binary, themes in values and values-v31).

## 6. Facts about files read in full that others may need

- CYLTabBarConfiguration: "Every iOS format is read by CYLTabBarConfigurationParser"; error codes are shared with the parser's CYLTabBarConfigurationErrorCode through CYLTabBarConfigurationError.of(code). Excluded tabs are kept as placeholders with keys _CYLTabBarItemExcluded and _CYLTabBarItemExclusionReason (EXCLUDED_KEY, EXCLUSION_REASON_KEY). Duplicate identifiers get -2, -3 suffixes.
- CYLTabIconTint: filter() uses a ColorMatrix when maxAlpha is between 1 and 249; hardware bitmaps are copied before measuring (API 26+).
- CYLAnimationEngines: GIF needs no library; PAG needs com.tencent.tav:libpag, Rive app.rive:rive-android, SVGA com.github.yyued:SVGAPlayer-Android, Lottie com.airbnb.android:lottie. A missing engine shows the still image or the placeholder (cyl_animated_item_placeholder, shown at 24 dp); a debuggable app logs the dependency to add.
- CYLScrollReporting only handles AbsListView; RecyclerView and ScrollView are reported by the lifecycle library (AndroidBinding.observeScrolling).
- The cylanimateditem POLICY.md (META-INF) is a bilingual table: contents, copyright (MIT), use, purpose, privacy (no data, no network, no permission), how to change the bundle.

## 7. Where docs/skills may now be wrong (checked or suspected)

- .agents/skills/cyl-verify/SKILL.md line ~113 and .github/workflows/android.yml header: "four demo apps" / the Gradle command list does not mention :example-remoteconfig or the new modules; the command itself is still the one CI runs (checked in workflow). Minor.
- cyl-api-map: row for Android default tab bar height (64 dp) matches code (checked in source: CYLDefaultTabBarHeight = 64f in CYLConstants.java). CYLConstants.java still documents cyl_systemTabBarHeight as "Material 3 navigation bar height 80", consistent with the code comments.
- docs and skills that show Android badge calls with cyl_showBadge / cyl_clearBadge in Kotlin code: grep of docs/*.md and .agents/skills found only iOS selector names in Android-API-Map.md, so no stale Kotlin sample was found (checked by grep only).
- cyl-api-map line "Remote Config demo (Android, Example-Android/example-remoteconfig)" and the Remote Config rows exist; the row on Firebase says "adapters, examples and other platforms still TODO" for the Android core: the Android example now exists (not verified against that row's full text).

## 8. Open questions

1. Was the removal of the snake-case Android badge names an owner decision? No note about it was found in the files read.
2. Is the 64 dp default height also applied to the standalone CYLTabBar (yes, in CYLTabBar.kt fallback) and to RN/Flutter hosts (not checked)?
3. Does CYLTabBarHostView.didPostLifecycleEvent deliver info values as strings only (v.toString())? Yes in the diff; wrappers should not expect typed values.
4. Is the JitPack-only dependency acceptable for the next Maven Central release (TODO in cylutils build file)?
5. Test coverage of the 84 test files was not read; whether they cover the "UNVERIFIED" comment items is unknown.

## 9. Coverage tables (lines in file / lines in the view that were read)

Table A: read in full. Columns: file (under Example-Android), total lines, lines read, mode. "read" counts all lines of the file passed through the view; the view dropped only blank lines, lines of Chinese comments, import/package lines and bare comment delimiters.

file	total	read	mode
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLTabBarConfiguration.kt	570	570	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLRemoteConfig.kt	287	287	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLConfigurationBadges.kt	121	121	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLFlatDesignTabBarDelegate.kt	20	20	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLScrollReporting.kt	52	52	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLSpring.kt	38	38	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLTabBarCoverImageView.kt	41	41	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLTabIconTint.kt	78	78	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLAnimatedItemSource.kt	80	80	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLAnimatedItemPlayer.kt	88	88	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLAnimationEvents.kt	19	19	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLUserInterfaceStyle.kt	48	48	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLRiveInputPass.kt	57	57	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLAnimationEngines.kt	165	165	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLLiquidGlass.kt	38	38	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLGlassBehind.kt	87	87	full
cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLGlassEdge.kt	97	97	full
cylanimateditem/src/main/java/com/cyl/animateditem/CYLTabBarItemAnimationKeys.java	90	90	full
cylanimateditem/src/main/resources/META-INF/cylanimateditem/POLICY.md	10	10	full
cylanimateditem/src/main/res/raw/cyl_animated_item_keep.xml	9	9	full
cylbadge/src/main/res/raw/cyl_badge_keep.xml	11	11	full
cylbadge/consumer-rules.pro	1	1	full
example-remoteconfig/src/main/kotlin/com/cyl/tabbar/example/remoteconfig/RemoteConfigSources.kt	213	213	full
example-remoteconfig/src/main/kotlin/com/cyl/tabbar/example/remoteconfig/FakeRemoteConfig.kt	162	162	full
example-remoteconfig/src/main/kotlin/com/cyl/tabbar/example/remoteconfig/SkinStore.kt	97	97	full
example-remoteconfig/src/main/kotlin/com/cyl/tabbar/example/remoteconfig/Skins.kt	91	91	full
cyltabbar/src/main/kotlin/com/cyl/tabbar/CYLResourceRoute.kt	213	213	full

Table B: build files read in full (printed completely, except where noted)
build.gradle.kts (root)	105	105	full
settings.gradle.kts	55	55	full
gradle/libs.versions.toml	48	48	full
cylclassifymenu.build.gradle.kts	25	25	full
tabpages/build.gradle.kts	43	43	full
cyltabbar/build.gradle.kts	93	93	full
cylanimateditem/build.gradle.kts	74	74	full
cylbadge/build.gradle.kts	76	76	full
cylutils/build.gradle.kts	62	62	full
app/build.gradle.kts	59	59	full
demokit/build.gradle.kts	48	48	full
example-pag/build.gradle.kts	78	78	full
example-remoteconfig/build.gradle.kts (tail 20 lines elided in view)	89	89	full
cylbadge/.../CYLBadgeEvents.kt (view partly elided)	16	16	full
cylbadge/.../CYLBadgeAttributeKey.kt (first ~70 lines elided in view)	139	139	full
cylbadge/.../CYLBadgeAppearance.kt	177	177	full
cylutils/.../CYLFont.kt	54	54	full

Table C: read as a diff against 05448162 (-U0, Chinese comment lines and blank lines dropped); the full file was NOT read
CYLTabBarController.kt	2323
CYLTabBar.kt	1501
CYLTabBarHostView.kt	979
CYLTabBarManifest.kt	787
CYLTabBarConfigurationParser.kt	2727
CYLPlusButton.kt	552
(file, total lines now). CYLTabBarController diff 381 lines changed, CYLTabBar 226, CYLTabBarHostView 176 (all seen); CYLTabBarManifest and CYLTabBarConfigurationParser diffs were cut by the output limit after the parser's Remote Config section and the manifest loader's first half; CYLPlusButton diff was seen.

Table D: not read (counts: files, total lines)
- source files: 109 files, 17054 lines (includes all of cylanimateditem except the files in table A; CYLBadge.kt seen as a grep of declarations only; CYLBadgeExtensions.kt seen as a diff-filtered grep only; CYLConstants.java seen by grep only; demokit, apps, example-remoteconfig MainActivity)
- tests: 84 files, 12964 lines (names only)
- localized strings: 99 files, 12705 lines (3 resource sets of 33 locales each; skipped because they are translations)
- generated: 3 files, 6213 lines (cyltabbar/api-map.json 6133, api-map-animated-item.json 49, api-map-android-only.json 31; generated by scripts/android-api-map.py, skipped)
- lockfiles: 10 files, 2059 lines (generated)
- binary: 15 files (11 png, 4 gif), skipped
- license: 2 files (META-INF/.../LICENSE of cylbadge and cylutils), 38 lines, not read

Skipped by rule: no vendored or third-party copy lives in Example-Android in the changed set, except the demokit asset copies of the iOS example (Contents.json plus png), which are images and catalogs.

## 10. Suggestions for the next run

- Read next, in this order: CYLBadge.kt (794), CYLBadgeExtensions.kt (590), CYLAnimatedItemView.kt (2507), CYLTabBarConfigurationParser.kt Remote Config tail, CYLTabBarManifest.kt loader, the example-remoteconfig MainActivity (282), the tests named *RemoteConfig*, *Badge*, *RecreatedActivity*.
- Run (nothing was run in this pass): the Gradle command of the CI workflow, then grep the CrossPlatform Android wrappers for the old cyl_ badge names.

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified: a read-only reader went through the library diff; nothing was built, run or tested. Not read: `cyltabbar/api-map.json`, `cyl_localized_keys.xml`, test bodies, demo diff. `K` = `Example-Android/cyltabbar/src/main/kotlin/com/cyl/tabbar`.

- New colour and image API (`CYLDynamicColor`, `CYLColors`, `CYLImages`) and `View` helpers in `K/CYLTabBarControllerExtention.kt`; dark resource suffix defaults to `_dark` (line 143).
- New tab view replace / cover API (`K/CYLTabButtonReplace.kt` lines 129-190). A cover clears the badge. Replacements are reattached after a rebuild by index, not by tab identity (`K/CYLTabBar.kt` line 1016).
- New `CYLImageCache`; remote tab icons now load through it (`K/CYLTabBarController.kt` line 1307). Expiry counts from last access, so a changed image at the same URL stays stale while in use; call `removeImageForURL` (`K/CYLImageCache.kt` lines 194-197).
- New `CYLLocalizedString` functions (`K/CYLLocalizedString.kt` lines 24-71).
- New notifications for item width, login state and style type (`Example-Android/cyltabbar/src/main/java/com/cyl/tabbar/CYLConstants.java` lines 295-303).
- Animation player gains `supportsSpeed` / `Loops` / `Progress` / `Colors` and `onEnded` (`Example-Android/cylanimateditem/src/main/kotlin/com/cyl/animateditem/CYLAnimatedItemView.kt` line 1762 calls it).
- Lead (unverified): a delayed `cyl_cover...` is not cancelled on rebuild (`K/CYLTabButtonReplace.kt` lines 159-161).
