# cyl-tab-bar-controller-miniprogram

CYLTabBarController for WeChat Mini Program: `cyl-tab-bar`, a custom tab bar component configured with the same keys as
the iOS and Android libraries ([docs/Configuration-File.md](../../docs/Configuration-File.md)). It depends on no
animation library: animated tab icons come from four optional packages, one per library, so an app ships only the
runtime it uses (the main code package is limited to 2 MB). Full documentation, the scores (keys, API,
lottie-miniprogram issues) and the screenshots: [docs/WeChat-Mini-Program.md](../../docs/WeChat-Mini-Program.md).

## Run the example

1. `cd example && npm run setup` (Node 18+, no network): installs `cyl-tab-bar-controller-miniprogram` and **one** animation package
   into `example/miniprogram/miniprogram_npm`, and copies the shared configuration, localization tables, skin images and
   that package's icons into `example/miniprogram/shared`. Lottie by default; choose another with
   `npm run setup -- --animation=pag` (`lottie`, `pag`, `rive`, `gif`; remembered in `.cyl-animation`).
2. Import `example/` in [WeChat DevTools](https://developers.weixin.qq.com/miniprogram/dev/devtools/download.html)
   (AppID `wx5e29c9d33906f074`; use your own AppID for your app) and compile.

`npm run check` (in `example/`) fails when `miniprogram_npm` or `shared` is out of date. Tests of the configuration
reader: `npm test` here.

The example has a symmetry demo (Me, "Symmetry and More", `pages/symmetry`): its own bar with 0 to 8 or 12 tabs, the plus button first, in the middle or last (its index acts with symmetry off only), symmetry on or off, the plus button with or without a page, and long press rows on tab 1 (one row), tab 2 (two), tab 3 (five) and the plus button (two). "More" folds exactly 2 tabs and exists only for an odd number of 3 or more tabs with symmetry on (3, 5 or 7 here); an even number of tabs shows every tab, and so does symmetry off. A folded tab chosen there is selected on that page and opens no page.

The example also has a More sheet demo (Me, "More sheet", `pages/more-sheet`): its own bar with Tab A to Tab H (3 to 8, 7 at first, each with an explicit identifier), a switch for reordering, a switch for saving the order, and a button that calls `resetTabOrder()`. The sheet has two heights, a lock icon on the pinned row and move up / move down steps for a screen reader, two buttons in place of the grip while a reader is on (`wx.checkIsOpenAccessibility`, base library 2.13.0). A row held near the top or bottom edge of the list scrolls it. It ran in the WeChat DevTools simulator, not on a device (docs/More-Sheet.md lists the results and the open steps).

## Depend on it

```json
// package.json of your mini program
{ "dependencies": { "cyl-tab-bar-controller-miniprogram": "file:../path/to/wechat-miniprogram-cyltabbar" } }
```

Copy `example/scripts/cyl_install_components.js` into your project (or use DevTools' "Build npm" on a file system with
symbolic links) to install the relative-path dependencies.

**Animated tab icons: add the packages you need** and name their components through the abstract nodes of `cyl-tab-bar`
(`cyl-lottie-view`, `cyl-pag-view`, `cyl-rive-view`). A node you leave out shows an empty placeholder
(`cyl-animation-placeholder`), which emits `error`.

| Package | Folder | Component | Code package cost (example, measured) |
|:---|:---|:---|:---|
| `cyl-animated-item-lottie-miniprogram` | `../lottie-miniprogram` | `cyl-lottie` | 0.45 MB in all |
| `cyl-animated-item-pag-miniprogram` | `../pag-miniprogram` | `cyl-pag` (copy `libpag.wasm.br` to `/cyl-animated-item-pag-miniprogram/`) | 1.20 MB in all |
| `cyl-animated-item-rive-miniprogram` | `../rive-miniprogram` | `cyl-rive` (copy `rive.wasm.br` to `/cyl-animated-item-rive-miniprogram/`) | 0.85 MB in all |
| `cyl-animated-item-gif-miniprogram` | `../gif-miniprogram` | none: GIF plays in `<image>`, the package holds the icons | 0.33 MB in all |

Each package lists its sample icons in `cylExampleResources` of its `package.json`; the example copies only those of the
package it installed.

```json
// app.json
{ "tabBar": { "custom": true, "list": [{ "pagePath": "pages/home/index", "text": "Home" }] } }
// custom-tab-bar/index.json
{ "component": true, "usingComponents": {
  "cyl-tab-bar": "cyl-tab-bar-controller-miniprogram/cyl-tab-bar/index",
  "cyl-lottie": "cyl-animated-item-lottie-miniprogram/cyl-lottie/index"
} }
```

```xml
<!-- custom-tab-bar/index.wxml -->
<cyl-tab-bar generic:cyl-lottie-view="cyl-lottie" configuration="{{configuration}}" selected-identifier="{{selected}}" animation-base-path="/assets/lottie" bind:select="onSelect" />
```

Properties: `tabBarHeight` (px; the default, 0, is 48 px, the WeChat native tab bar's height; not used by Liquid Glass), `itemStyle` (CYLTabBarItemStyle `flat` / `liquidGlass`), `glassLensStyle` (CYLGlassLensStyle `regular`, the default "liquid", / `skeuomorphic`, "skeuomorphic liquid"; Liquid Glass only), `animationSpeed`, `animationLoop`, `configuration`, `strings`, `symbolsByTheme`, `imageBasePath`, `animationBasePath`, `selectedIdentifier`,
`loggedIn`, `appVersion`, `scrollMode` and `itemSpaceInScrollMode` (see Scrolling tabs below), `moreSheetReorderingEnabled` (Boolean, default true; false makes the More sheet a plain list of the folded tabs, the bar shows the app's order and no storage is read or written) and `tabOrderStorageKey` (String, default `cyl.tabOrder.cyl-tab-bar`, set the property to use another key; the `wx` storage key of the saved tab order, a JSON text of identifiers; an empty key stores nothing, so the bar keeps the order it shows until the tabs are set again, then shows the app's order; give each different tab bar of one app its own key, and let the bars that the tab pages create from one `custom-tab-bar` share one key, so a change made on one page shows on the others at once; on a page whose sheet is open, when that sheet closes, and a move the user makes in that sheet first wins). Events: `select`, `reselect`, `plustap`, `loginrequired`, `longpress`, `doubletap`, `longpressitem` and `reorder` (detail: `index`, `identifier`, `title`,
`pageIdentifier`, `pageParameters`, `context`, `isPlusButton`, and, on a long press of "More" only, `isMore: true` (detect "More" by `isMore`, never by an empty `identifier`); `longpressitem` adds `itemIdentifier`; `reorder` has `identifiers` only: the identifiers of every tab, the folded ones included, in the new order, sent after each change the user makes in the sheet (a drop or a step), after Restore order and after a `resetTabOrder()` that changed something; a bar that only follows another bar's change sends nothing). A plus button that has a page emits `select` (or `reselect`), not `plustap`, so bind `select` on every page with a bar. A `longpress` bubbling up from the native `view` has no `identifier` (it is `undefined`): a handler ignores it with `event.detail.identifier === undefined`, not with a falsy test, because the `identifier` of a long press on "More" is an empty string. Methods: `cylSelectIdentifier`, `cylShowBadgeValue`,
`cylShowBadge`, `cylClearBadge`, `cylSetThemeIdentifier`, `cylThemeIdentifiers`, `cylPlayLottie`,
`cylSelectAdjacent`, `cylSetItemStyle`, `cylSetGlassLensStyle`, `cylTabBarPlayAll`, `cylSetAnimationSpeed`, `cylSetAnimationLoop`, `cylSetHiddenIdentifiers` (property `hiddenIdentifiers`: tabs or the plus button left out of the bar, e.g. by user role), `cylSetTabBarHidden` (property `tabBarHidden`: hides the bar of one page), `resetTabOrder()` (through `selectComponent`: clears the saved tab order and shows the app's own; it returns `true` when the order changed, that is when a saved order existed or the bar showed another order, and `false` otherwise; it clears the saved text also when reordering is off or the tabs have no explicit identifiers (nothing is reported for the latter); with the More sheet up it waits until the sheet is gone and returns `false` at once). Page behavior for swiping between tabs: `cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_swipe_behavior` (longer than 60 px, or at least 10 px at a mean speed above 500 px/s, and 1.5 times as far sideways as vertical); the three parts to wire, a copyable example and the limit with sideways lists are in docs/WeChat-Mini-Program.md, "Swiping between tabs". `cylSelectAdjacent(step)` returns `true` only when it selected the neighbouring tab and `false` when it selected nothing (no neighbour, a tab that needs login, or a tap that only closed a card). The neighbour is the next stop in the order the bar shows: a plus button with a page is one (a swipe leaves it again, and `select` has `isPlusButton: true`), a plus button that is only a button is passed over, folded tabs come after the last shown tab and "More" is no stop. The swipe behaviour passes 1 when the finger moves left. A custom tab bar does not take the page's direction: on a right-to-left page set `direction: rtl` on the bar itself (a view around it), which mirrors it, and pass `-step` from your custom tab bar to `cylSelectAdjacent`, as the example does.

Every title is one line cut with an ellipsis, on every bar and in `cyl-tab-bar-item` used alone, also without a plus button and with `CYLPlusButtonKeepsItemsSymmetric: false`; a title that fitted before only by wrapping at a space is now cut.

**Long press card (`CYLTabBarItemLongPressItems`).** A tab, or the plus button, whose attributes in the configuration carry `CYLTabBarItemLongPressItems` (`longPressItems` is read as an alias; the new key wins when both are set) shows a card after its long
press (`CYLTabBarControllerTabBarItemLongPressDuration`, 0.5 s) and after the `longpress` event, which fires first and unchanged. `CYLTabBarItemLongPressItems` is an array of
plain objects `{ identifier, title, image?, showsUnreadDot?, kind?: 'normal' | 'create', enabled? }`, in the order shown (a row without an identifier or a title, as strings, is dropped; an empty string is kept): the title is localized through `strings` and
the image resolved as a tab's, `kind` is `'create'` (the library draws its icon, a filled circle with a plus, and no dot) or else normal, and a row with
`enabled: false` is dimmed and does nothing. Without the key, or with an empty or invalid list, nothing else happens. The card is the one of "More", above the pressed tab or plus button, centred on it and clamped to the window; `wx.vibrateShort` runs on open only when `CYLTabBarControllerTabButtonTapHapticStyle` is set, for this card and for "More" alike (and only when the card finds room to open).
A configuration is data, so a chosen row is reported, not run: the card closes and is gone, then the bar emits `longpressitem` with `{ index, identifier, itemIdentifier, ... }`
(the tab's index and identifier as in `longpress`, and the row's `identifier`); no `select` is sent. A host that binds `longpress` on the bar no longer loses a tap held 350 to 500 ms (with the default long press duration): WeChat answers such a hold with its own native longpress and no tap, so the bar acts as the tap itself (60 ms after the touch ends, once, only for an unmoved hold of at least 340 ms and less than the long press duration; a real tap that still comes does not act twice). The rows, the veil and the Close button of the card have the same recovery (one module, a hold of at least 340 ms with no upper bound, as a card has no long press): the row is chosen, or the card closes, once. The recovery applies when `longpress` is bound on the bar or on an ancestor of it; a host's handler for it still gets the native `longpress` at about 350 ms (without an `identifier`), and then the recovered `select`, `reselect`, `plustap` or `loginrequired`, which cannot be told from the event of a tap; any `touchmove` cancels the recovery. The recovery keeps the state of one touch (a second finger replaces the first). It was run in the WeChat DevTools simulator only. The lift of the long press selects nothing (a tap that ends a long press
was always swallowed). A move of less than 10 px on both axes from where the touch began keeps the long press; before, any move ended it. The card closes on a tap on the veil or on any item (More included), the page going away (the app going to the background too), a window resize or rotation (`wx.onWindowResize`) and a
hidden bar; while it is open the bar starts no long press, and it never shows together with the "More" card. A long press on "More" fires `longpress` (`isMore: true`, `index: -1`, `identifier: ''`, the title of "More") and opens the card of the folded tabs; nothing is selected, and its lift opens no sheet (a tap on "More" opens the More sheet).
A measurement still in flight when the bar changes (a tap elsewhere, a new selection, a changed tab set, a hidden bar, the bar going away) opens no card. The title of a row is 22 px with a line height of 28 at WeChat's standard text size and follows the font size setting (`wx.getAppBaseInfo().fontSizeSetting` over 17 on iOS and over 16 elsewhere, WeChat's own standard sizes, with no upper limit); a row that grows makes the card taller. The card's top margin is taken from the safe area in viewport coordinates (`wx.getWindowInfo().screenTop`), so the native navigation bar is not counted twice.
While a card is open, and while it fades out, a transparent catcher lies over the bar and the part of the raised plus button above it: a tap on it, wherever it lands (on a tab, the current tab, the plus button or More too), closes the card and goes no further, and so does a hold on it of 340 ms or more (the same recovery); a swipe, a double tap and a long press go no further either, so none of them selects, reselects, sends `plustap`, `longpress` or `longpressitem`, or opens a second card. While a card is open the bar's own root and the veil are hidden from the screen reader, and the card has a `Close` button of its own for it (clipped to one pixel, first in the card's reader order, named by `strings.Close`, else "Close"; it closes the card with no choice); the host page is outside the component and cannot be reached from here, and the component sends no event when the card opens or closes. The native navigation bar is outside the page: neither the veil nor the catcher covers it, and it stays usable while a card is open. Its corners are circular arcs of min(36, height / 2) px (CSS draws no continuous curve, so the platform uses the doc's circular value; one row is 80.3 px high and gets 36). The card follows the system theme and the app-wide `CYLTabBarControllerUserInterfaceStyle`, never a skin's own `CYLTabBarUserInterfaceStyle` (a dark skin on a light system gives a dark bar and a light card). The card is opaque in every style (no glass surface), with its own colours for light and dark mode (fill, title, check mark, icons, border, veil, pressed row; a skin's title colours never reach it); the unread dot is a fixed blue (#007AFF, #0A84FF dark); the component reads no tint. For UI tests the card has the `data-id` `cyl.tabCard` and a row `cyl.tabCard.row.<identifier>` (the item's own identifier; a row without one has no `data-id`; select them as `[data-id="cyl.tabCard"]`; they are never part of the spoken label). The title of a row of "More" is the folded tab's title, else its identifier, else empty. The card does not intercept the system Back (the Android back key, the swipe back gesture, the navigation bar's back button): a Back leaves the page and the card goes with it (the bar closes it when the page goes away). The Mini Program route for catching a Back is the `page-container` component (`show`, `bind:beforeleave`, base library 2.16.0); it was not built or verified here, so the card does not rely on it.

**Scrolling tabs (`scroll-mode`, key `CYLTabBarControllerScrollMode`; docs/Tab-Bar-Scroll.md).** `fixed` (default) shares the width among the items; `scrollable` keeps each item at least as wide as its title and icon need and lets the row scroll sideways, for example with seven or eight tabs. Values: `fixed` / `scrollable` in any letter case, with or without the prefix `CYLTabBarScrollMode`, or `0` / `1`. `item-space-in-scroll-mode` (key `CYLTabBarControllerItemSpaceInScrollMode`, px, default 24) is the space between two items' contents. A set property wins over the configuration, so `scroll-mode="fixed"` overrides a scrollable one; a wrong value is logged once and the default is used. Items that fit have equal widths, except one that needs more; when they do not fit, each is as wide as it needs, the plus button has its own width, at least half an equal share, without the space, badges and the lens move with their items, and the bar's background stays. The row starts at the first item and moves the selected one towards the middle when the selection or the row's layout changes, without animation. A drag selects nothing; a touch that stops a moving row only stops it. With Liquid Glass the row is cut 14 px inside the capsule. WebView renderer only. Every tab is in the row: there is no "More", PlusButton symmetry is not applied, and the plus button stays at its own index. A bar does not notice a change of the page's direction while it lives: make it again (`wx:if`). A bar inside a view that has the swipe behaviour must be wrapped in a view with `catchtouchstart` and `catchtouchend`, or a drag on it would also switch the tab.

**PlusButton symmetry (key `CYLPlusButtonKeepsItemsSymmetric`, default true, also for an invalid value).** With a plus button, from two tabs on, the bar keeps
the same number of items on both sides of it, and no `CYLPlusButtonIndexInTabBar` acts. When the tabs do not fit in pairs, the
extra tabs fold into a "More" item, the last item of the bar: three tabs show one tab, the plus button and "More" with two tabs;
five tabs show two tabs, the plus button, one tab and "More" with two. "More" counts as one item, is drawn selected while a folded tab is
selected, shows a dot while a folded tab has a badge, and a tap on it opens the More sheet (`cyl-more-sheet`, nothing is selected), while a long press on it opens the tab card (`cyl-tab-card`, above the "More" slot, over a veil) that lists
the folded tabs (icon, title, a dot for a badge, a check mark for the current one); while the sheet or the card is open "More" looks selected and a tap on any
other item only closes the card. Choosing a row closes the card; once it is gone the bar emits the same `select`, `reselect` or `loginrequired` event as a tap on that tab, so the app switches pages as it does for any tab. WeChat allows at most 5 pages in `tabBar.list`: a folded tab whose page is not in that list cannot be reached by `wx.switchTab`, so give `wx.switchTab` a `fail` handler (the example shows the error in a toast).
Its title is `strings["More"]`, else "More". The More sheet reads its texts from `strings` too, under the keys `MoreSheetExplainer`, `NotInTheBar`, `Pinned`, `RestoreOrder`, `Done`, `ExpandSheet`, `CollapseSheet`, `MoveUp` and `MoveDown`, else in English (docs/More-Sheet.md, Strings). A folded tab keeps the `selectedIndex` and the event `index` it would have unfolded (its position
in the order the bar shows, the plus button counted; that is the app's order until the user reorders the tabs in the More sheet, so find a tab by its `identifier`, never by a fixed position); selecting by `selectedIndex` reaches it too. Set the key to false to get the previous release's layout: every tab shown, the
custom index when valid, no "More". Without a plus button nothing changes. The layout functions are in `cyl-tab-bar/cyl_plus_layout.js`.

## The icon + title component: `cyl-animated-item`

`src/cyl-animated-item/` is the icon + title view other repositories reuse (the counterpart of iOS and Android
`CYLAnimatedItemView`, see [docs/Animated-Item.md](../../docs/Animated-Item.md)). It takes the same abstract nodes
(`cyl-lottie-view`, `cyl-pag-view`, `cyl-rive-view`, `cyl-svga-view`) and draws GIF with `<image>`.

Properties: `title`, `image`, `selectedImage`, `placeholderImage`, `animationUrl` or `animationData` (Lottie JSON as an
object, each item plays its own copy), `animationType` (when the extension does not say it, e.g. `.riv.bin`), `selected`, `enabled`, `axis`, `iconSize`, `loop`, `speed`, `autoplay` (default
true; false rests until `playAnimation()`), `restingProgress` (0...1, the frame at rest; selected shows the last),
`gifFirstFrame` / `gifLastFrame` / `gifDuration` (GIF stills at rest and one pass in milliseconds on play; without
stills a GIF always plays), `riveWasmPath` / `pagWasmPath` (cyl-rive / cyl-pag `wasm-path`; '' keeps their default), `accessoryImage`, `accessoryText`,
`accessoryAccessibilityLabel`, `accessoryPlacement`, `animationTint` (one color for a Rive animation, passed to cyl-rive `tint`; '' keeps the file's colors), `titleColor`, `titleDarkColor` (the title color while dark; '' keeps `titleColor`), `userInterfaceStyle` ('system', the default, follows the system theme and needs `"darkmode": true` in app.json; 'light' or 'dark' forces it), `titleFontSize` (px; 0 keeps 14), `titleFontWeight` ('normal', 'bold', 'bolder', 'lighter' or 100–900; '' keeps the default), `titleLines` (1: one line with an ellipsis, the default; 0: no limit; n > 1: up to n lines), `titleLineHeight` (px; 0 keeps the default), `titleSpacing` (px between the icon and the title; -1 keeps 2 px vertical / 4 px horizontal; a vertical item centres each wrapped line), `dragEnabled`, `accessibilityLabel`, `embedded` (inside a control that is the accessibility element: no padding, no 44 px
minimum, hidden from accessibility, no gestures). Methods (through
`selectComponent`): `playAnimation()` (from progress 0; a file still loading plays when ready), `restartAnimation()`,
`stopAnimation()`, `cylAnimatedItemPlayer()` (the player, below). Events: `itemtap`, `itemlongpress`, `accessorytap`, `dragstart` / `dragmove` / `dragend`, and the engine's own, forwarded with its detail: `animationready` (e.g. `duration`), `animationcomplete` (a non-looping pass ended, e.g. to count repeats; `animationend` is sent with it, the same detail, the HarmonyOS name), `animationloopcomplete` (a looping pass ended), `animationerror` (`message`; the item still shows its image). GIF sends none of the four.

### Engine contract: the player, host-driven mode, `restartToken`

The same contract HarmonyOS defines (`CrossPlatform/harmonyos-cyltabbar/cylanimateditem/README.md`, "Engine views";
[docs/Animated-Item.md](../../docs/Animated-Item.md), "Engine API across platforms").

- **`cylAnimatedItemPlayer()`** (a method, not an event) returns the item's one `CYLAnimatedItemPlayer`
  (`src/cyl-animated-item/cyl_animated_item_player.js`, pure JavaScript): `play()` (from progress 0 once; before
  `animationready` it waits for the file), `stopAtProgress(p)` (pauses, then seeks to 0...1; where the engine has no seek it
  rests on the first frame, or the last at 1), `speed`, `loops` (the item's `speed` and `loop`, applied at once),
  `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors`, `isPlaying`, `onEnded(cb)` (the end of a
  play-once pass, the same moment as `animationcomplete`; returns a function that removes it), `applyColors(colors)` (a `Map`
  or an object; undefined restores the file's colors). Support, by type: Lottie speed, progress, colors; PAG and SVGA speed,
  progress; Rive speed, colors (no seek); GIF none of them (loops only with stills). `progress` (the current position) is not
  offered: no engine component reports it.
- **`drivesAnimationPlayback`** (default true). false: the item applies none of the default rules (a selection change touches no
  engine, the engine never autoplays on `ready`, `restartToken` is ignored, the engine's own resting frame stays on the host's
  last `stopAtProgress`) and the host plays through `cylAnimatedItemPlayer()`. `playAnimation()`, `restartAnimation()` and `stopAnimation()`
  still do what they are called for. Set it when the item is created. All engines stay behind the four generic nodes
  (`generic:cyl-lottie-view=…`), each package with its own default, so the 2 MB package limit is unchanged.
- **`animationContentMode`** (String, default `aspectFit`; attribute `animation-content-mode`): how the animation fills the icon box,
  with the iOS `UIView.ContentMode` names: `aspectFit` shows all of it, `aspectFill` fills the box and crops, `scaleToFill`
  stretches; any other text counts as `aspectFit`. It reaches the engine component as its `fit` (`contain` | `cover` | `fill`,
  which cyl-lottie, cyl-pag, cyl-rive and cyl-svga already take) and a playing GIF as the image's `mode`. The still images
  keep aspect fit, as on iOS. A page that uses an engine component directly sets its `fit`.
- **`restartToken`** (Number, default 0): each time it grows the item plays again from the start, like `restartAnimation()`;
  the value at creation and a lower value are not restarts. **`animationRestartToken`** is the same property under the HarmonyOS
  name: growth of either one restarts (each has its own baseline).
- **The end callback** is the `animationcomplete` event, sent together with its alias `animationend` (the HarmonyOS name, the same
  detail), and `player.onEnded`. A GIF given
  as the `image` (canvas) sends neither.
- Tests: `test/cyl_animated_item_player.test.js` (player, host-driven mode, restart token) and
  `test/cyl_animated_item_source.test.js` (`cylAnimatedItemSource`, the `#` options, against
  `CrossPlatform/animated-item-fixtures/source-options.json`).

## The tab switch contract

The same as iOS (`CYLTabBar` / `CYLAnimatedItemView`): **a switch stops and resets every other tab first, then the selected tab
plays.** After any switch exactly one tab is selected (its `selected` comes from the one `selectedIdentifier`), and every other tab is
stopped on its unselected look (`restingProgress` frame or static image), also when the switch comes mid-animation or two taps arrive
quickly. `cyl-tab-bar` does it in `cylSyncLottie` (`cylStopOtherAnimations`, then `cylPlayLottie`); `cyl-animated-item` does it for
itself when `selected` turns false (`cylHalt`: cancel a play still waiting for the file, pause the engine, then the resting frame).
Exception: a tab with `CYLTabBarLottieLoopsWhenUnselected` keeps looping. Engines must stop on `cylPause()` and cancel a pending
`cylPlayFromStart`; a seek alone (`cylSetProgress`) is not a stop. Tests: `test/cyl_tab_switch.test.js`.

## Layout

| Path | What |
|:---|:---|
| `src/cyl-tab-bar/` | The component; `cyl_configuration.js` reads the configuration (no wx API, tested in Node) |
| `src/cyl-tab-bar-item/` | The icon and title of a tab (`CYLFlatDesignTabBarItem`); its abstract nodes take the animation components |
| `src/cyl-animated-item/` | The reusable icon + title component; `cyl_animated_item_model.js` holds its display logic (tested in Node) |
| `src/cyl-animation-placeholder/` | The default of the abstract nodes: an empty view for a library that is not installed |
| `test/` | Node tests of the configuration reader |
| `example/` | The example mini program: `project.config.json`, `miniprogram/` (pages, custom tab bar, generated `shared/`), `scripts/` |
| `../lottie-miniprogram/`, `../pag-miniprogram/`, `../rive-miniprogram/`, `../gif-miniprogram/` | The optional animation packages |

No code was copied from the projects listed as references in the documentation: see [NOTICE](NOTICE).
