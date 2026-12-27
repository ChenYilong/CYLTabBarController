# Examples and demos (tag: `examples`)

- **Native iOS examples: no Podfile, no Objective-C, Swift Package Manager (required, added 2026-12-27, owner).**
  - Scope: the native iOS examples of this library, that is the root example `Example/`, every `Example-*` folder that is
    an iOS app, and the sources they share (`Example-Shared/`). The React Native and Flutter hosts have their own point
    below.
  - A native iOS example must not have a `Podfile` or a `Podfile.lock`.
  - A native iOS example must not contain Objective-C code (`.h`, `.m` or `.mm` files): new or ported code is Swift, and
    an example that showed an Objective-C call is ported to the Swift API.
  - Every Xcode project and workspace of a native iOS example, the root one included, must use Swift Package Manager,
    taking this library by the local package (the mirror only in an example published inside a package).
  - An Xcode workspace is kept only when Swift Package Manager needs it, and is removed when it only wraps a project.
  - Exception the owner has to confirm (listed, not decided): the Carthage example (`Example-Swift-Carthage`, whose
    purpose is Carthage). Until the owner decides, leave it as it is.
  - An example in scope that does not meet this rule yet, and is not a listed exception, is converted in its own task;
    until then, nothing the rule forbids is added to it. On 2026-12-28 (`master` 56a5ac623), `Example/` held 9 `.h` and
    9 `.m` files, and `Example-Shared/` 1 `.h` and 1 `.m`.
  - Where this file says "the Objective-C example", read the root example `Example/`, in whatever language it is written;
    what those points require of it (sections, rows, cover) stays.
- **React Native and Flutter iOS hosts: Swift wherever Swift can do the job (added 2026-12-28).**
  - In the host apps under `CrossPlatform/`, new or ported code must be Swift. Objective-C or Objective-C++ stays only
    where the framework needs it (for example React's `RCT_EXTERN` registration and the C++ codegen test support), and
    each committed Objective-C file that stays is named here:
    - `CYLFirebaseRemoteConfig.m` (React Native example): React Native's export registration;
    - `CyltabbarAnimationViewTestSupport.h` and `.mm` (React Native Rive example tests), which pull request 916 adds;
    - `Runner-Bridging-Header.h` (the three Flutter examples), from the Flutter template.
  - On 2026-12-28 (`master` 56a5ac623) `CYLFirebaseRemoteConfig.m` held the whole module, and
    `CyltabbarAnimationViewTests.mm` and `FlutterAnimationViewTests.m` were in Objective-C. Draft pull request 916
    converts these three files to Swift and leaves the files named above.
  - Whether the rule covers these hosts more strictly (no Objective-C at all) is the owner's decision.
- **Read this file in full before any example operation (owner, 2026-12-09).** Before you create, change, build, run or
  screenshot an example, including any change to an example app or project, its README row or its dependency
  declarations (not the library modules in the non-standalone include of `Example-Android/settings.gradle.kts`:
  `tabpages`, `cylutils`, `cylbadge`, `cylanimateditem`, `cyltabbar`), read every line of this file (the `examples` tag
  file), then do the example work. Not optional.
- **Examples take this library by a local path (owner, 2026-12-24, for debugging; replaces the mirror for CYLTabBarController in
  the rule below; an example published inside a package, today the three Flutter ones, keeps the mirror).** How to wire it: [dependencies.md](dependencies.md), "Mirrors instead of library repositories", rule 4.
  On an external volume macOS writes `._*` files into `CYLTabBarController/Package/*/include`, and a local-path build fails until they are deleted: `find . -name '._*' -not -path './.git/*' -delete`, in your own checkout.
- **Examples and the core's sub-components depend on the `-Swift` mirrors, never on the library repositories (owner,
  2026-12-09; issue 826).** A mirror is named `<library>-Swift` (`CYLTabBarController-Swift`, `CYLDeallocBlockExecutor-Swift`,
  `CollectionViewClassifyMenu-Swift`, `CYLTableViewPlaceHolder-Swift`, `CYLSearchViewController-Swift`; list:
  `gh api 'users/ChenYilong/repos?per_page=100' --paginate --jq '.[].name' | grep -- '-Swift$'`). It holds only sources and
  release tags, so a fresh resolve downloads about 3 MB instead of the whole repository (703 MB before the slimming; a sync
  script fetching CYLTabBarController ran for more than ten minutes). Use SwiftPM `from: "<tag>"` with the mirror's newest
  tag (`scripts/latest-cyl-commit.sh --package`); this repository's own package stays a relative path. Full rule and the
  scripts it covers: [dependencies.md](dependencies.md), "Mirrors instead of library repositories".

**Superseded 2026-12-06 (owner: remove CocoaPods completely):** every Podfile rule in this file is void. No example has a Podfile except the React Native ones (their converter has not run, see `docs/Swift-Package-Slimming.md`). (2026-12-27: the React Native examples have no `Podfile` either.) The root demo is `Example/CYLTabBarControllerDemo.xcodeproj`.


Full text of the `examples` rules. [AGENTS.md](../../AGENTS.md#examples-and-demos-tag-examples) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

- **Example lists keep their rounded sections.** Every table in an example uses the inset grouped style
  (`UITableViewStyleInsetGrouped` / `.insetGrouped`), so each section has its own rounded background. In a
  `UITableViewController`, `self.view` is the table: never paint it `systemBackgroundColor` (white on white hides the
  sections); use `systemGroupedBackgroundColor` or leave the default. A library helper that adds a plain table (e.g.
  `cyl_addBadgeHelperTable`) is created by the example itself with `.insetGrouped`. Keep this when porting a demo.
- **Examples**: they import only `#import <CYLTabBarController/CYLTabBarController.h>` (Swift: `import CYLTabBarController`),
  and their Podfiles must not need changes. (**Superseded 2026-12-27 (owner):** native iOS examples must be Swift, so the line is `import CYLTabBarController`; the Objective-C line applies only to an example not yet converted.) **One explicit exception (owner, 2026-11-25):** the `Example/` Podfile adds `CollectionViewClassifyMenu` by commit for the
  tag list (see "Demo lists that need sections use a ClassifyMenu tag list" below); no other pod is added for it.
- **The first tab's cover image (owner, 2026-12-01, relayed by another Mac session).** The cover is the example's own
  app icon, round, 37 × 37 pt, with at least two images, one for light and one for dark mode. The image files are named (owner, 2026-12-01)
  `home_select_cover_ios_light`, `home_select_cover_ios_dark`, `home_select_cover_android_light` and
  `home_select_cover_android_dark`. On iOS (owner, 2026-12-01) the demo's resources are the two image sets
  `home_select_cover_light` and `home_select_cover_dark`, combined with
  `UIImage.cylImage(withImageInfo:darkImageInfo:)`, so the cover is right on the first frame and follows a mode switch
  while the app runs; this needs no new library API (it needed a bug fix in the library's pairing, 2026-12-01). Check a
  cover with screenshots of the running demo after a system appearance switch: unit tests with drawn images passed while
  the demo showed the wrong cover. `home_select_cover` keeps the light image.
  Which files each other example reads: Flutter and React Native, the four `home_select_cover_<ios|android>_<light|dark>`
  files; HarmonyOS, `home_select_cover.png` under `base/media` and `dark/media`; the Mini Program,
  `home_select_cover.png` and `home_select_cover_dark.png`, written by `cyl_sync_shared.js` from the iOS image sets; the
  native Android example, copies of the iOS image sets `home_select_cover` and `home_select_cover_dark` (a test compares
  them). Renaming the iOS sets or files breaks the last two.
  This project's dark app icon is the owner's GitHub
  avatar (`github.com/ChenYilong.png`, avatar user 2911921, 460 × 460, downloaded 2026-12-01 at the owner's request),
  cut to the same circle as the light
  image and anchored on the large "C" crescent (owner, 2026-12-01): scale and move the dark image so the four outer
  edges of its C land on those of the light icon, fill what that leaves empty with the avatar's background color, leave
  out its square border, and add a 1 pt ring in its border color. Only for an app that has no dark icon at all, derive
  one by a fixed, recorded rule and say so. Do not put
  a third-party mark (a platform vendor's logo or symbol, a framework's default icon) in the repository or in a
  screenshot without the owner's go, and record where the image comes from. One image with a tint per mode: build it
  with `UIImage.cylImage(withTemplate:tintColor:)`; on iOS 27.2 a view's tint is ignored inside the tab button.
- **Demo behavior: the first tab's cover is added by the demo, later.** In the Objective-C example the big icon over
  the first tab (the round app-icon cover, `-setSelectedCoverShow:`) is put on by the example itself, 1.5 s after launch
  (`-cyl_demo_decorateTabBarController:`), not by the library. Icons are replaced the normal way (skins, network icons,
  `-setTabBarItemIcon:…`), and a cover added after them stays on top. Every example (iOS, Android, React Native,
  Flutter) does the same: when the tab icons change (a new skin, icons downloaded from the network), the example adds
  the cover again once the new icons are in. (**Superseded 2026-12-27 (owner):** "the Objective-C example" here is the root example `Example/`, in whatever language it is written.) Do not change the library to keep a cover over icons that replace it later.
- **Demo table rows: never on the first tab, spread over the others.** In every example (Swift, SwiftUI, Android,
  React Native, Flutter), a new table-view demo row goes on a tab item **other than the first**, and each new one goes on
  the **next tab in turn** (the second, then the third, and so on, back to the second after the last), so the rows spread
  over the tabs instead of piling up on one. The **first tab item always imitates the Objective-C example's table view**
  (the sections and rows of `Example/Classes/Module/Home/CYLHomeViewController`): change it only to follow a change there. (**Superseded 2026-12-27 (owner):** the reference is the same table view of the root example `Example/`, in whatever language it is written.)
- **Animated icon examples: Play all, speed slider, loop switch (added 2026-11-13, TODO)**: every example page that shows tab icon animations, on every platform (iOS, Android, React Native, Flutter, WeChat Mini Program, HarmonyOS), offers "Play all" (each animation restarts from progress 0), a speed slider and a loop switch, which combine into one playback policy applied live; change the core when needed. Details and status: [docs/Tab-Icon-Animation-Quick-Start.md](../Tab-Icon-Animation-Quick-Start.md#enplayback-controls-in-the-animation-examples).
- **New demos** follow the `cyl-new-project` skill. **PlusButton with forced title alignment**: give it a title; see `cyl-plus-button`.
### How the examples set CYLTabBarController up (the default)

Unless a task says otherwise, every CYLTabBarController in the example layer is integrated the same way:
1. **With a plus button that has its own page** (a `plusChildViewController`): the plus button selects a page, it is not
   only an action.
2. **Initialized from a local configuration file** in the app (`Example-Shared/Configurations/cyl_tabbar_configuration.*`
   or the example's own copy), with `+[CYLTabBarController tabBarControllerWithConfigurationFile:error:]`: the tabs come
   from `CYLTabBarControllerTabBarItemsAttributes`, the plus button from `CYLTabBarControllerPlusButton`, and the plus
   button's page from `CYLTabBarItemPageIdentifier` inside it (resolved like a tab's page: the configuration's resolver,
   the page registry or the global registry). See [docs/Configuration-File.md](../Configuration-File.md).
A demo that shows another setup on purpose (no plus button, a plus button without a page, attributes built in code, a
`CYLPlusButtonSubclassing` subclass) says so in its title or comment.
3. **A raised plus button (added 2026-11-12)**: when an example demonstrates the plus button, always prefer the raised look: the top of the plus button reaches above the top edge of the tab bar (an image taller than the bar, and/or `+multiplierOfTabBarHeight:` below 0.5 or a negative `+constantOfPlusButtonCenterYOffsetForTabBarHeight:`), in every style (classic, Liquid Glass, FlatDesign). A demo that needs a flat plus button (inside the bar) says so in its title or comment.
- **Liquid Glass first, a flat switch, over a moving day / night gradient (owner, 2026-11-30).** Every example:
  - shows its tag lists in the Liquid Glass style first, and starts every CYLTabBarController tab bar in the Liquid Glass style (a system that cannot draw glass, such as iOS below 26, shows its own fallback);
  - offers a tap control that changes the tab bar and the tag lists together between flat and Liquid Glass, and keeps the choice (iOS `Example/`: the FlatDesign and LiquidGlass navigation buttons, user default `CYLDemoFlatStyle`, which is also a launch argument; `-CYLDemoStaticGradient YES` stops the wave);
  - draws a gradient on every page behind the CYLTabBarController tab bar: on the page or list background, never on the bar itself, so the glass shows it through.
  - **Principle: light mode has a light base, dark mode has a dark base, and the two look clearly different.** Without this the components cannot be tested over both. The gradient changes by itself when the system or the example switches between light and dark.
  - **Dark colors:** the two custom colors of the iTerm2 profile on the owner's Mac, `#00033F` (background) and `#00FFBC` (foreground), read on 2026-11-30, laid on the dark base: from `#00033F` to 35% `#00FFBC` mixed into it. (These colors are read on macOS; a Windows session that needs them read again asks a macOS session.)
  - **Light colors (owner, 2026-11-30, replacing the app icon colors of earlier that day):** those of the owner's reference screenshot (CYLSearchViewController's example): the same two iTerm2 colors mixed into white, from 35% `#00FFBC` (`#A6FFE8`) to 28% `#00033F` (`#B8B8C9`). So the dark gradient is `#00033F` → `#005B6B` and the light one `#A6FFE8` → `#B8B8C9`.
  - **The gradient moves in a wave.** Animate its geometry, not its colors, so the light / dark change works during the animation. With Reduce Motion on, it stands still (and follows a change of that setting). It starts again when the page returns from the background. A launch argument stops it for screenshots and UI tests.
  Check headers and other text in light and dark mode.
  - **Non-iOS status (2026-11-30, Windows session).** The owner there said (about the same reference picture): "需要暗黑模式与白天模式的背景保持区别，否则无法测试白天模式与暗黑模式的背景色与我们组件叠加后的效果。 白天要浅色低，暗黑要深色底。这个是原则". The non-iOS pages that already had a gradient now use these ends, with the middle stops `#AFDCD9` (light) and `#002F55` (dark): HarmonyOS `cyl_plate_*`, Android `DemoPlate.kt`, the mini program `home` / `badge-tags` / `inset` `index.wxss`, and the React Native and Flutter badge tags pages. Not done there: the wave, the flat switch, and pages without a gradient; the mini program `glass` page keeps its scene colors. On the content inset page the captions and the flat item background follow the mode too (HarmonyOS, Android, Mini Program). Seen on screen: Android `:app` home, badge and inset pages and the HarmonyOS home, badge and inset pages. Not seen: React Native, Flutter, Mini Program.

  Android API 37 emulator (CYL_Second_API_37, assembleDebug) and HarmonyOS 6.0.0.112 Mate 70 Pro emulator (hvigor), Windows 11, CYLTabBarController 9cb6a1b3 with the uncommitted changes committed with this image, feat/harmony-animated-item-engines, 2026-11-30. Purpose: light and dark example page gradients

  ![Light and dark example page gradients, Android and HarmonyOS](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/example-day-night-gradient-android-harmonyos.png)

- **Demo lists that need sections use a ClassifyMenu tag list (added 2026-11-25).** Where an example needs a table-view-like list
  with section grouping, use CollectionViewClassifyMenu's tag list instead of a table, taking the main title and the icon from each
  row. Rules, on every platform that has the library:
  - Sectioned layout: every section header **must have a title**. Tags are self-sized (adaptive width), so a line holds as many
    tags as fit.
  - Wrapping: the tag's title label may wrap (no one-line limit), using the library's wrapping API. An example sets the limit to
    **3 lines**; text beyond that is cut.
  - Folding: a section that needs more than the maximum number of rows shows a **More / Less** toggle with the library's built-in
    icon; More expands the section, Less folds it again.
  - Short titles: a tag's title is only the row's main title. What the row's title says in brackets, `(…)` or `（…）` (a parameter name, an issue
    number, a note), is moved out of the title and **appended to the subtitle** (after the row's own subtitle, joined by ` · `), so it shows only on a
    long press. A title that is only brackets stays as it is. Every example does this in the code that builds the tag list
    (HarmonyOS `demoTagText`, Android `DemoTagList.tagText`, mini program `cylTagText`), never in the library and never in the row data.
  - Fold control is a tail control: a section that folds (`defaultVisibleRows` 3) puts its expand / collapse button in the tag flow as the LAST tag,
    showing only the icon (a chevron, turned when expanded): `foldControl` position `tail`, content `icon`, on every platform. Never a header button and
    never a title on it. It is set in the same code that builds the tag list's configuration (HarmonyOS `demo/DemoTagList.ets`, Android `demo/DemoTagList.kt`,
    mini program `utils/cyl_demo_tags.js`).
  - Badge samples are tags too: the badge section of an example (the "Badges" / "角标" rows) is organized like every other section: a section with
    its main title, the badge samples as tags with the short main title, and the long press callout for the rest (the subtitle). No badge section keeps its
    own list rows, on any platform (HarmonyOS `Index.ets` `cylTagSections`, Android `DemoList.reload`, mini program `pages/home/index.js`).
  - Liquid background plate and a gradient page: the tag list's background plate is the Liquid Glass plate (`backgroundStyle` `liquidGlass`, with `backgroundColor`
    transparent so the page shows through), and the main page behind it has a GRADIENT background (light and dark variants), so the glass has colors to
    bend and blur: the liquid see-through effect is part of what the example tests. If the glass shows no see-through effect over the gradient on a
    platform, do not draw it in the example: report it to the CollectionViewClassifyMenu repository so its core code is fixed, and re-pin.
  - The new liquid plate, liquid tag and tail control together (the section style of the ClassifyMenu tag list, pin `bbe56951` or newer): every example tag list sets
    `style.backgroundStyle` `liquidGlass` (the tags), `style.sectionBackgroundStyle` `liquidGlass` (each section is a Liquid Glass card, `sectionStyle` insetGrouped), and
    `foldControl` position `tail`, content `icon` (the tail control is itself a glass tag). The page behind the list has the colorful gradient (light and dark) set in one
    shared place per example (HarmonyOS `cyl_plate_*` colors, Android `DemoList` gradient, mini program `pages/home/index.wxss`). Anything of these that a platform
    cannot show is reported to the CollectionViewClassifyMenu repository at once, and the example is re-pinned when it is fixed.
  - Liquid Glass style: every tag list in an example uses the library's Liquid Glass tag style (`backgroundStyle` `liquidGlass`: a glass background
    behind each tag, with the library's own border, corner radius and content inset), on every platform; the flat style appears only when the user switches to it (see "Liquid Glass first, a flat switch" above). It is set in the code that
    builds the tag list's configuration (HarmonyOS `demo/DemoTagList.ets`, Android `demo/DemoTagList.kt`, mini program `utils/cyl_demo_tags.js`), together with
    `titleMaxLines`. Where the platform cannot draw glass (the mini program outside a glass-capable view), the library falls back to its flat look; do not
    add example-only drawing to imitate it.
  - Dark mode: an example's tag list is checked in light and dark mode, and a dark mode check always includes the built-in default tint (a one-color
    animated file takes the library's color of its state and mode, a multi-color file keeps its own colors). The list's own default background is a fixed
    white that does not follow dark mode, so an example sets the style `backgroundColor` to clear (`#00000000`) and lets the page's background show;
    otherwise the header texts, which do follow dark mode, are white on white. HarmonyOS: `--ps cylColorMode dark|light` on `aa start` switches the app's
    color mode, and the `Default tint` row of the second tab (`cylScreen default-tint`, `pages/DefaultTint.ets`) shows a one-color and a multi-color Lottie
    file, normal and selected. Android: `adb shell cmd uimode night yes|no` (restore it afterwards: emulators are shared). Mini program: no real dark switch in
    DevTools automation; override `wx.getAppBaseInfo` to return `theme: 'dark'` in the app service and open the page again (the page's own background stays light).
  - Tap: tapping a tag does exactly what tapping the old cell did.
  - Long press: shows the row's subtitle in a small floating callout with an arrow, built with the tag list's long-press
    custom API (never with example-only gesture code).
  - Pin the library by commit, not by copy: HarmonyOS pins it in `CrossPlatform/harmonyos-cyltabbar/classifymenu.pin` and
    `scripts/fetch-classifymenu.sh` fetches `harmony/classifymenu` into the git-ignored `cylclassifymenu/` (the build script runs it).
    Every tab of an example uses it, the first one too (it keeps the Objective-C example's sections and rows, see "Demo table rows" above).
    (**Superseded 2026-12-27 (owner):** that is the root example `Example/`, in whatever language it is written.)
    (Superseded 2026-11-25 by "Badge samples are tags too" below: the badge sample rows are tags as well; a tag draws no badge.)
  - Android pins it the same way (`scripts/fetch-classifymenu.sh android` fetches `android/merged/library` into the git-ignored
    `Example-Android/cylclassifymenu/`, built with `Example-Android/cylclassifymenu.build.gradle.kts`); the tag list is the header view of the demo `ListView`,
    so scroll hiding keeps working, and the badge rows follow as rows. The callout stays until the next touch, tap or scroll (pin b79d2031 or later).
  - The mini program pins it the same way (`scripts/fetch-classifymenu.sh miniprogram`, run by `npm run setup`, fetches `cyl-tag-list-miniprogram` into the git-ignored
    `example/cylclassifymenu-miniprogram/`, installed as a `file:` dependency). A section becomes a tag list when every row is a plain row (no slider, switch, arrows or
    color swatch); the other sections keep their rows (`example/miniprogram/utils/cyl_demo_tags.js`). The expanded control reads "Less" there.
  - iOS takes it through SwiftPM: `Example/` and `Example-Swift-04` each reference the package `CollectionViewClassifyMenu-Swift` (`from: 1.0.1`) in their Xcode project, and neither has a Podfile. Before CocoaPods was removed (2026-12-06), `Example/` pinned it in the root `Podfile` (pin `9f6f80737a646fa3166e60ccac4c1897a3ab0950`, branch `feat/tag-final-merge-plus` of ClassifyMenu: the callout closes on scroll, sits below the tag when above would cover the section header, tag badges (an empty `badgeText` draws an 8 pt dot, `nil` draws nothing, a multi-character text grows the round badge into a capsule since `141740e8`); the iOS API has `sectionBackgroundStyle`); no sources are copied. The helper is `Example-Shared/CYLDemoTagList.swift` (moved from `Example/Classes/Module/` on 2026-11-26 so that Example-Swift-04 compiles it too, by a `SOURCE_ROOT` file reference, no copy)
    (`CYLDemoTagList`, `@objc`, with `CYLDemoTagList.tagText(title:subtitle:)` as the iOS twin of `demoTagText` / `DemoTagList.tagText` / `cylTagText`): it reads the demo
    sections from a `CYLDemoTagSectionSource` (the Objective-C example: an adapter over `UIViewController (CYLDemoSections)` in `CYLDemoBadgeTableViewController.swift`; Example-Swift-04: the page itself; title, subtitle and icon of each row's cell), builds the tag list from the configuration dictionary
    (`titleMaxLines` 3, `defaultVisibleRows` 3, `foldControl` tail + icon, `backgroundStyle` `liquidGlass`, `sectionBackgroundStyle` `liquidGlass` with `sectionStyle` `insetGrouped`,
    `backgroundColor` `#00000000`, `longPressAction` `callout`, `selectionMode` none), the badge samples as one more section (each has its badge as the round image before the title: `CYLTag.badgeText` / `badgeColor` / `badgeAccessibilityLabel` through `CYLTagDataSource.menuImageForItem(at:)`, the same texts the old badge rows showed; "" for a dot is drawn as nothing by the library, see the task log),
    a gradient page behind (`CYLDemoGradientView`, light and dark; its colors follow "Liquid Glass first, a flat switch" above),, and shows it as the only row of the table's first section (a clear cell), so the page's own rows (the tab bar gallery, Default tint) stay rows below it. A tap runs the
    old row's action (`cyl_demoDidSelectRow`) and builds the tags again. `Example-Swift/` has no sectioned list (its pages are the library's badge helper table:
    badge rows only), so the rule does not apply there and its Podfile is unchanged. **Corrected 2026-11-26 (owner): `Example-Swift-04` does have one.** Its "Badge" page (the
    library's `CYLBadgeHelperTableViewController`) is a sectioned list of settings rows (Language, Simulate memory warning, Title offset, standardAppearance theme, Login state,
    PlusButton touchable area, selectedIndex, Minimize / hide the TabBar on scroll, and more) followed by the badge samples, so the rule applies: its Podfile adds the same
    pod at the same pin as the root `Podfile`, and the page is `CYLBadgeTagTableViewController` (inset grouped table; row 0 is the tag list, whose sections are the library's settings groups
    (`cylSettingsGroups()`) plus the badge samples; a settings row with a switch, a slider or an arrow stays a table row in the second section, below the tag list). The same check
    applies to every other example page before it is said that the rule does not apply: look at the running page, not at the code that builds it.
  - Status (2026-11-25): HarmonyOS `entry` `Index.ets`, Android `DemoList.kt` and the mini program home page done; React Native and Flutter are not converted yet
    (each needs a native ClassifyMenu build chain; their demo rows also have switches, arrows and buttons).
  - iOS status (2026-11-25): `Example/` (ObjC example's pages and the FlatDesign page) uses the tag list; see the task log in docs/Animated-Item.md for the screenshots and the open points.
  - iOS status (2026-11-26): `Example-Swift-04` (Badge page) converted to the tag list, same pin `a40c4ee4`; `Example-Swift-02`, `Example-Swift-03`, `Example-Swift`, `Example-Swift-SwiftManager-FlatDesign` reference `CYLBadgeHelperTableViewController` in code and are not converted (their running pages were not checked here); see the task log in docs/Animated-Item.md.

React Native 与 Flutter 主示例启动后的页面（第二个 Windows 会话拍摄）。React Native and Flutter main examples after launch (taken by a second Windows session).

Android API 37 emulator (1080x2400, headless), Windows 11, CYLTabBarController b1836328, 2026-11-30. Purpose: React Native and Flutter main examples after the launch screen

![React Native and Flutter home and badge pages on Android](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/android-rn-flutter-ui-after-launch.png)

## SwiftPM instead of CocoaPods (owner, 2026-12-04)

- iOS examples, the iOS CI demo jobs and the README demo instructions take every dependency through a versioned Swift package
  (`from:` a release tag, or the local package `relativePath = ..` for this repository). No `Podfile`, no `pod install`.
- **Supersedes** (the older text above stays for history): "their Podfiles must not need changes"; the `Example/` Podfile exception
  for `CollectionViewClassifyMenu`; "every example pins CYLTableViewPlaceHolder's latest commit" (use the
  `CYLTableViewPlaceHolder-Swift` package by version).
- CocoaPods instructions for library users move to `docs/CocoaPods.md`; they are not demonstrated in README or in examples.
- **Firebase in the example only (owner, 2026-12-09):** `Example-Swift` links `FirebaseCore` and `FirebaseRemoteConfig` (package `firebase-ios-sdk`, no
  `-Swift` mirror exists) for the Remote Config demo; the core, `Package.swift` and the podspecs never depend on Firebase.
- **Updated 2026-12-06 (owner's task "replace CocoaPods with SwiftPM, write the code statically"):** PAG and SVGA now have SwiftPM
  traits, so `Example-Swift-02`, `Example-PAG`, `Example-Rive` and `Example-SwiftUI-Rive` use SwiftPM (a local `CYLTraits` package asks
  for the traits). **UNVERIFIED**; the owner can revert it. This replaces the 2026-12-04 line that kept them on CocoaPods.
- **Superseded 2026-12-24 (the next point and "Also still CocoaPods" are history):** the root demo (`Example/`) and `Example-Swift-04`
  use SwiftPM with the local package through the symlink ([dependencies.md](dependencies.md), rule 4), so SwiftPM accepts the pair. `Example-Swift-04` is in the CI demo matrix since 2026-12-25 (`Demo Example-Swift-04`).
- **History. Kept on CocoaPods (decision 2026-12-06, advisor; the owner can overrule):** the repository is used by a relative path (AGENTS.md, `dependencies`), and SwiftPM refuses it together with the
  `-Swift` mirror. The root demo and `Example-Swift-04` stay CocoaPods-only and out of the CI demo matrix and README. Do not
  add binary targets to `Package.swift`.
- `pod lib lint` stays in CI: it checks the published podspecs and is not a demo (the owner can overrule).
- **Cross-platform examples (owner, 2026-12-04):** try Flutter's Swift Package Manager support; leave React Native as it is (React
  Native has no SwiftPM path yet), so its examples and CI keep CocoaPods. (**Superseded, noted 2026-12-28:** the React Native examples have no `Podfile`, and CI runs no CocoaPods command.) Earlier note that Flutter turns SwiftPM off for the PAG and
  Rive subspecs (`cyl-new-project`) still describes those two engines until the trial shows otherwise.
- **History. Also still CocoaPods (found 2026-12-04):** `Example-Swift-04`. It needs the local library and `CollectionViewClassifyMenu-Swift`,
  which depends on the `-Swift` mirror; SwiftPM refuses the two packages together ("multiple similar targets").
  **Way around it, RAN 2026-12-08 in `Example-Swift`:** a local package takes its identity from the last path component, so the
  project links the library through the symlink `Example-Swift/LocalPackages/CYLTabBarController-Swift -> ../..`; that local package
  then stands in for the mirror ClassifyMenu asks for (SwiftPM warns "Conflicting identity", a warning today). ClassifyMenu's
  `traits: []` then turns `Lottie` off for the whole graph, and the project file names no traits here (choosing traits from
  Xcode is not tested, see Swift-Package-On-Demand-Engines.md), so the wrapper package
  `Example-Swift/LocalPackages/CYLDemoLottieTrait` asks for `traits: ["Lottie"]` (without it the build fails in
  `CYLLottieTabBarItemAnimator.m`: `unknown receiver 'CYLLottieSwiftTabBarItemAnimationPlayer'`). A checkout with
  `core.symlinks=false` (Windows default) gets a text file instead of the symlink; build on macOS.
  Two trait sets on one path dependency (`[]` from ClassifyMenu, `["Lottie"]` from the wrapper) resolved and built with Xcode 27.2
  (Swift 6.4.2), unlike the "exhausted attempts" failure in Swift-Package-On-Demand-Engines.md; the CI runner `macos-26` (Xcode
  26.x) is not tested.
- **Warning cleared (2026-12-26):** `Example`, `Example-Swift`, `Example-Swift-04` and the three React Native examples also
  list the symlink folder in the project navigator, which makes the local package a root package: package resolution and
  the build print no "Conflicting identity", and the same engines are built. `Example/CYLTraits` lists `pag-ios` and
  `rive-ios` as well, because without that resolution stops ("exhausted attempts").
- **Superseded the same day (owner, 2026-12-04):** "移除pod lib lint 完成spm版本同等效果的指令". `pod lib lint` left CI and the instructions;
  `scripts/spm-lint.sh` is the check. CI runs no CocoaPods command.
