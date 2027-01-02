---
name: cyl-plus-button
description: "Rules and limits of CYLPlusButton: registering, position, title alignment, the Liquid Glass stand-in, selected images, background images, late images, badges and touches. Use before writing or changing a plus button, in the library or in an app."
---

# CYLPlusButton

Read [docs/PlusButton.md](../../../PlusButton.md) before changing its images, its stand-in or its theming. Source of truth: code, then `docs/`, then `README.md`. If they disagree, fix the wrong one first (usually `README.md`), then this skill.

## Create it

- A `CYLPlusButton` subclass conforming to `CYLPlusButtonSubclassing`. Prefer `+cyl_plusButtonWithImage:title:selectedTitle:selectedTitleColor:` in `+plusButton`.
- Call `[YourClass registerPlusButton]` before any `CYLTabBarController` is created, in `-application:didFinishLaunchingWithOptions:` or a SwiftUI `App`'s `init`. Never in `+load`.
- The plus button is not counted in the `viewControllers` and `tabBarItemsAttributes` the app passes in. With a page of its own (or on Liquid Glass and FlatDesign) the core adds its slot to `viewControllers`, and an iPhone shows at most five items, so more than four tabs end up in "More" (docs/PlusButton-Slot.md, "Limits").
- `+keepsTabBarItemsSymmetric` defaults to true: the button is in the middle, a custom index is ignored, and tabs that do not fit symmetrically move into "More" (three tabs: one tab, the plus button and a "More" of two). On iOS a tap on that "More" opens a sheet where the user can reorder the tabs ([docs/More-Sheet.md](../../../More-Sheet.md); needs explicit tab identifiers; unverified on a device). Return false for a custom index; only then must `+indexOfPlusButtonInTabBar` be implemented when the number of tab items is odd. See [docs/PlusButton-Symmetry.md](../../../PlusButton-Symmetry.md).
- Several tab bar controllers: `+tabBarContext` must match the controller's `context`.
- Without a subclass (a configuration file, React Native, Flutter): `CYLTabBarControllerPlusButton` = `{CYLTabBarItemTitle, CYLTabBarItemImage, CYLTabBarItemSelectedTitle?, CYLTabBarItemSelectedTitleColor?}` in the configuration, `CYLTabBarControllerPlusButtonAction` (code only) for taps; in code, `+[CYLPlusButton cyl_registerPlusButtonWithAttributes:action:context:]` (Android: `CYLPlusButton.cyl_registerPlusButtonWithAttributes`). One per context (each keeps its attributes and action); it aligns its title when it has one. More keys in the same dictionary: `CYLPlusButtonBackgroundImage` (title drawn on it, button takes its size; titles not aligned by default), `CYLPlusButtonIndexInTabBar`, `CYLPlusButtonKeepsItemsSymmetric`, `CYLPlusButtonCenterYMultiplier` / `CYLPlusButtonCenterYOffset`, `CYLPlusButtonAlignsTitle`, `CYLPlusButtonKeepsTitleVisible`, `CYLTabBarItemTitleColor` / `CYLTabBarItemTitleFont`, `CYLTabBarItemSelectedImage`, `CYLPlusButtonSize` (the button's size, as a subclass's frame), `CYLPlusButtonImageSize` (its images drawn aspect fit in that size, e.g. a 512 px network image), and `CYLTabBarItemPageIdentifier` for its own page (the action still runs: it fires from `cyl_sendDidSelectControl:`). iOS makes a subclass per registration (`objc_allocateClassPair`), adding only the class methods for keys that are present. On Android the configured title color is a `ForegroundColorSpan` on the title text (a `Spannable.Factory`), drawn over the tab bar's tint; with a background image the badge offset (`cyl_badgeCenterOffset`) puts the badge on the image's visible top-right corner (`opaqueBounds`). On iOS 15+ the configured button lays out with a `UIButtonConfiguration` (image on top, `imagePadding` 0, no leading / trailing insets), like `CYLPlusButtonSubclass`, so an aligned title lands where the root example puts it. Android's aligned rule is the same: button height = image + title, title on the tab titles' line, image right above it. Badges on both platforms anchor at the image's top-right corner: center = (image right + 2 + offset.x, image top + offset.y) (`cyl_badgeOrigin` on Android). See [docs/Configuration-File.md](../../../Configuration-File.md).

## Title alignment: decide this first

| The app wants | Do | Avoid |
|:---|:---|:---|
| The title on the tab titles' line, with their font and colors | `+alignsTitleWithTabBarItemTitles` returns YES, **and give the button a title** | YES with no title: the method then does nothing, and on Liquid Glass the button covers the whole tab item instead of replacing its icon. Not recommended |
| A title drawn on the picture (background image only) | Do not implement it. Place the button with `+multiplierOfTabBarHeight:` and `+constantOfPlusButtonCenterYOffsetForTabBarHeight:` | YES: the title leaves the picture for the tab titles' line |
| No title at all | Do not implement it | |

With YES on Liquid Glass the title moves into the tab item under the button (#636), so the system draws it in both layers, and `currentTitle` is nil on the button. Read `tabBarItem.title` of the child view controller instead.

### When the button's own title is removed, and when it is kept

**Removed** from the button (and from its stand-in) and shown by the tab item: only when **all** of these hold (`cylShowsTitleInTabBarItem()`, run by the title alignment step):

| # | Condition |
|:---|:---|
| 1 | Title alignment is on: `+alignsTitleWithTabBarItemTitles` returns YES, or is not implemented and the button has a title that is not drawn over a background image |
| 2 | Liquid Glass is active |
| 3 | The slot has a tab item: the plus child view controller, else the placeholder |
| 4 | The button has a non-empty image |
| 5 | It has a title (still on the button, or already moved) |
| 6 | A `UITabBar` is among its superviews, or it is in the platter's selected layer (the stand-in). The second half covers the iOS 27.1 vertical bar, where the platter is outside the tab bar (#653) |

The tab item's `image` is not replaced: the plus button sits over that slot and draws its own picture. The vertical bar hides tab item titles, so no plus title shows there.

**Kept** on the button:

| Case | Where the title goes |
|:---|:---|
| Alignment off (`NO`, or `CYLPlusButtonAlignsTitle` = NO) | The button's own layout |
| Not Liquid Glass (below iOS 26, or Liquid Glass off) | On the button, moved to the tab titles' line with their font and colors when alignment is on |
| FlatDesign bar (also on iOS 26+; no `UITabBar` above the button) | Same as above |
| Title only, no image | On the button: it is the whole content |
| Background image and no image | Part of the picture: on the button, not aligned by default. With alignment forced to YES it is moved to the tab titles' line |
| No tab item in the slot | On the button |

Related, not a removal:

- The picture changes: a moved title comes back to the button, and the next layout measures and moves it again.
- `-setTabLabelHidden:` (called by the app) only hides or shows the tab label between the two layers. `CYLPlusButtonKeepsTitleVisible` (`cyl_keepShowingPlusButtonLabel`) makes it do nothing.
- The lens mask (`CYL_PLUS_BUTTON_LENS_MASK_ENABLED`, OFF) would only cover the title visually.

- Mini program (`cylPlusSlot` in `CrossPlatform/wechat-miniprogram-cyltabbar/src/cyl-tab-bar/index.js`): the title is aligned with the tab titles only when `plus.alignsTitle && titleHeight` (a title that is kept visible); otherwise the button is centered by `centerY - imageHeight / 2`. When aligned, the plus title is raised by the image height **only when the plus button shows an image** (`image`, or `selectedImage` while the plus page is selected); with none, the title sits on the tab titles' line by itself (PR 859, measured 801 vs 801 px; before 745). Unit test: `CrossPlatform/wechat-miniprogram-cyltabbar/test/cyl_tab_bar_plus_title_alignment.test.js`. Known gap: `cylTitleLine` reads only the first tab (the first slot that is not the plus button) and assumes its icon box is drawn (default icon height 28, or that tab's configured size), but the item draws the box only with an image or an animation. When that first tab has no icon, its title is centered alone and the plus title ends half the icon height lower: 14 px with the default 28. The other tabs do not change this gap.

## Liquid Glass (iOS 26+, not FlatDesign), with a plus child view controller

**The normal-image rule below is for iOS Liquid Glass only** (a system limit). All platforms except iOS Liquid Glass show the selected image of a selected PlusButton; Android (Liquid Glass included) also gives its title the selected color (its own, else the selected tab title color or the tint).

- The real button sits in `CYLTabBar`; its stand-in (`-selectedContentView`) sits in the selected layer. For a subclass the stand-in is another `+plusButton` instance, so anything `+plusButton` schedules also runs on the stand-in.
- The tab bar keeps the real button above the glass platter (since 2026-12-27): iPad's glass blurs what is below it. While a finger drags UIKit's lens past the plus slot, the lifted lens is still drawn over the button (system effect).
- **`-[CYLPlusButton cyl_updateLiquidGlassMask]` is a known source of plus button bugs (added 2026-11-12)**: Current state (2026-11-12): OFF (`CYL_PLUS_BUTTON_LENS_MASK_ENABLED` 0, the maintainer's decision); the code behind the switch masks only the title's own frame, never the icon, and only when `+alignsTitleWithTabBarItemTitles` returns YES. implement it only with great care. When any plus button bug shows up (missing, cut, offset, flickering), first disable this method (its first line returns, through `CYL_PLUS_BUTTON_LENS_MASK_ENABLED` set to 0) and test again, to rule it out before looking anywhere else. Known failure: on iOS 26 and later, Liquid Glass (not FlatDesign), with a plus button that has a plus child view controller, select the plus button, then drag the Liquid Glass lens to another item: the plus button is cut in two. The maintainer removed an earlier implementation because of this. Keep an implementation only after complete testing shows that dragging the lens never cuts the plus button (the drag UI tests in `Example-SwiftUI/HealthyHomeUITests`, recorded on video, raised and flat plus buttons), and that the plus button is never missing or offset on first display or when the plus tab is selected in code. **Same risk, to verify (added 2026-11-13, TODO)**: PR #793 keeps the Liquid Glass lens on the plus page when the plus button's title is drawn by its tab item (`-[CYLTabBarController cyl_plusButtonTitleIsDrawnByItsTabItem]`, switch `CYL_PLUS_BUTTON_TITLE_KEEPS_LENS_ENABLED` (since Swift migration step 62 it is on unless the Swift compilation condition `CYL_PLUS_BUTTON_TITLE_KEEPS_LENS_DISABLED` is set)). The maintainer considers it as dangerous as the mask: verify it the same way, and on any plus button bug after selection turn both off first.
- Both draw **only the normal image**, selected or not. A selected image set by the app or a theme stays readable through `-imageForState:` and is used by FlatDesign and the classic tab bar.
- With title alignment the two line up **by icon only**: take the icon's coordinates and ignore other subviews. With no drawn icon (background image, removed image) they line up by button center.
- Keep this inside the plus button, behind a Liquid Glass guard. The guard is Liquid Glass active **and** not FlatDesign: `+isLiquidGlassActive` is also YES with FlatDesign on iOS 26.
- A badge goes through `-cyl_performSelector:` to both layers (#779): the real button and the stand-in, so it stays sharp in the glass. An icon with transparent parts can show a blurred halo in the glass: the mask that hid it was removed.

## Images that change later

- A late image, a replacement, a removal (`setImage:nil`) or a late background image must end like the same image set at launch. The root demo's row "PlusButton 图片之后才加载" compares each case with a control.
- A plus button whose picture is its background image takes no image from a theme or the demo's "change all icons" rows: an icon would sit over the picture, beside the title. Only an app calling `-updatePlusButtonWithAttributes:` itself can add one.
- A theme gives way to a background image; see `cyl-theme`. A badge asked for before the picture arrives is shown when it arrives.
- All plus button images are drawn as original, never tinted and not darkened on touch.

## Other limits

- Title in a rounded corner (iOS 26+, issue 904): when the title box of a plus button with a `UIButtonConfiguration` leaves the rounded rectangle of its content view, the core turns that view's clip off, and on again once the box, visible and non-empty, fits. While it is off, a mask on the image view keeps the same corners on the image, each with its own radius; a mask the app set on the image view is kept instead, and then nothing trims the image at the corners. An aligned title that leaves the view's rectangle gets no mask either: the image is not trimmed there: where the title was moved, as before issue 904 (checked by geometry, not by a render). After the title is cleared, the title label is no longer inside the button, so the check skips it, and the image keeps the content view's corners (test `testTheImageKeepsItsCornersWhenTheTitleGoes`). A clip already off stays off, except that a title Liquid Glass moves into the tab item gets its clips turned on again. A title label that is not inside the button is not checked. The new check requires a configuration; without one it does not run; the old rectangle check is unchanged (read in the code, not run). See the bug record in [docs/PlusButton.md](../../../PlusButton.md).
- A disabled plus button (`isEnabled = false`) with a plus child view controller blocks that page: swipe, the slot under it, the system tab bar (its item is disabled with it) and VoiceOver. Code (`selectedIndex`) still selects it. [docs/Tab-Interactions.md](../../../Tab-Interactions.md), "Swipe to switch tabs".
- iOS 27.1 vertical bar (`allowsVerticalBar`, unfolded iPhone Duo): the Y offset methods are ignored, because the button is centered in the bar. Tabs are stacked there, so only the plus button's picture (its frame for a background image or an empty one) is checked before the tabs: `touchableAreaOutsets`, `touchableAreaScale` and `-touchableRect` never take a neighbouring tab's taps. Interactive subviews still get their touches.
- Taps and `tabBarController:didSelectControl:`: use `plusButton.reportsTapsToDelegate` (default YES; NO keeps the plus button's taps out). ⚠️ `cyl_userInteractionDisabled` / `cyl_shouldNotSelect` are deprecated: they were also the library's selection lock, so the plus button stopped reporting once its page was selected. Do not decide reporting from the layout at creation. See [docs/PlusButton-Badge.md](../../../PlusButton-Badge.md).
- Touchable area on Liquid Glass: points above the bar reach the plus button through `CYLTabBarOverflowTouchView` (iOS 26+), but a point in a neighboring tab's column goes to the system tab bar's gesture, not the plus button. Do not override `-touchableRect` to return `frame`: it disables `touchableAreaOutsets` and `touchableAreaScale`.
- Subviews that take touches (an X button, a view with a gesture) get them first (#202). On Liquid Glass `-[CYLTabBar gestureRecognizerShouldBegin:]` refuses UIKit's selection gesture for such a subview; without that the gesture selected the stand-in tab under the plus button and cancelled the subview's touch.
- Height and touches: [docs/PlusButton-Touchable-Area.md](../../../PlusButton-Touchable-Area.md), [docs/PlusButton-Subview-Touches.md](../../../PlusButton-Subview-Touches.md).
- `selectedIndex` and the slot: [docs/SelectedIndex-PlusButton.md](../../../SelectedIndex-PlusButton.md), [docs/PlusButton-Slot.md](../../../PlusButton-Slot.md).
- Its page's navigation title: `CYL_NAVIGATION_TITLE_FOLLOWS_TAB_BAR_ITEM(plusChildViewController)` makes it follow the plus button's title (`cyl_title`), at setup and after `-updatePlusButtonWithAttributes:` / skins; the tab notifications then carry `CYLPlusButtonKey`. Android: `plusChildViewController().cyl_navigationTitleFollowsTabBarItemTitle = true` (the activity title while the plus page is selected). See [docs/Update-Tab-Bar-Items-In-Place.md](../../../Update-Tab-Bar-Items-In-Place.md).
- Badge: [docs/PlusButton-Badge.md](../../../PlusButton-Badge.md). Background image: [docs/PlusButton-Background-Image-Liquid-Glass.md](../../../PlusButton-Background-Image-Liquid-Glass.md).

### Default setup in the examples

Unless the task says otherwise, an example's CYLTabBarController has a plus button **with its own page**
(`plusChildViewController`) and is created **from a local configuration file** with
`+tabBarControllerWithConfigurationFile:error:` (tabs in `CYLTabBarControllerTabBarItemsAttributes`, the plus button in
`CYLTabBarControllerPlusButton`, its page by `CYLTabBarItemPageIdentifier`). Another setup is used only on purpose and named
in the demo. AGENTS.md, tag `examples` (`docs/instructions/examples.md`).

## Demos

- **A raised plus button (added 2026-11-12)**: when an example demonstrates the plus button, always prefer the raised look: the top of the plus button reaches above the top edge of the tab bar (an image taller than the bar, and/or `+multiplierOfTabBarHeight:` below 0.5 or a negative `+constantOfPlusButtonCenterYOffsetForTabBarHeight:`), in every style (classic, Liquid Glass, FlatDesign). A demo that needs a flat plus button (inside the bar) says so in its title or comment.

## Swift first on iOS (added 2026-11-19)

- **The iOS core is Swift; every new piece of code is Swift first (added 2026-11-19, owner)**: the core code of this project on iOS (the podspec / Swift Package Manager / Carthage sources under `CYLTabBarController/`, including the `CYLAnimatedItem` module) is Swift. Write every new class, extension, test and example in Swift. Use Objective-C only where Swift cannot do the job (a header that must stay importable from Objective-C without modules, a `+load`-time hook, a C macro), and give the reason in a comment and in the task's document in `docs/`. For examples: native iOS examples must have no Objective-C at all (owner, 2026-12-27); the React Native and Flutter iOS hosts use Objective-C or Objective-C++ only where the framework needs it, in the files named in `docs/instructions/examples.md`. Keep the public API usable from Objective-C (`@objc`, `@objcMembers`, `NS_SWIFT_NAME` counterparts) so existing Objective-C callers keep working. When you touch Objective-C code for a new feature, prefer adding the feature in a Swift file over growing the Objective-C file. Migration log: `docs/Swift-Migration.md`. Details: `AGENTS.md`, "Code rules".
