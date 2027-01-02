---
name: cyl-theme
description: "Theme switching (skins) in CYLTabBarController: CYLThemeManager, CYLTabBarTheme, how themes restore tabs and the plus button. Use when adding a skin, or changing theme or in-place tab update code."
---

# Themes

Main document: [docs/Theme-Switching.md](../../../Theme-Switching.md). In-place updates: [docs/Update-Tab-Bar-Items-In-Place.md](../../../Update-Tab-Bar-Items-In-Place.md). Source of truth: code, then `docs/`, then `README.md`. If they disagree, fix the wrong one first (usually `README.md`), then this skill.

## Use

- Register themes with `CYLThemeManagerCenter.defaultThemeManager` (`-addThemeIdentifier:theme:`), and set `currentThemeIdentifier`. Views and view controllers are told through `CYLThemeDidChangeNotification`. After a tab bar applied a skin it posts `CYLTabBarControllerThemeDidApplyNotification` (every tab counts as changed: `CYLTabBarItemIndexesKey`, `CYLTabBarItemIdentifiersKey`); each changed tab posts `CYLTabBarItemTitleDidChangeNotification` / `CYLTabBarItemIconDidChangeNotification` / `CYLTabBarItemDidChangeNotification` with its identifier, and navigation titles set to follow their tab (`CYL_NAVIGATION_TITLE_FOLLOWS_TAB_BAR_ITEM`) change too. Skin titles go through `-updateTabBarItemAtIndex:attributes:`: keep it that way, or these break. Android posts the same notifications through `CYLNotificationCenter`: a skin there replaces all attributes at once (`setViewControllers`), so `cyl_applyTabBarTheme` compares each tab before and after and posts only for the tabs that changed; keep that comparison when changing how skins apply.
- A theme object conforms to `CYLTabBarTheme` (in `CYLTabBarController.h`) to restyle the tab bar in place: no new tab bar and no new pages, in Liquid Glass, the system tab bar and FlatDesign.
- Register themes before the tab bar appears: the root demo's scene delegate (in `Example/`) calls the theme setup of the library first.

## Limits

- Themes go through the same code as the app's own updates: `-updateTabBarItemsWithAttributes:` for the tabs, `-updatePlusButtonWithAttributes:` for the plus button.
- What a theme changed is recorded and given back when a theme no longer provides it, unless the app changed it meanwhile (`CYLThemeRestorableValue`). A new attribute needs the same treatment.
- A plus button whose picture is its background image takes no theme image, including one that arrives after the theme.
- Liquid Glass has two layers, so theme icons use `-setTabBarItemIcon:selectedIcon:size:atIndex:`. Never change `tabBarItem.image` there: UIKit rebuilds the tab button.
- Liquid Glass and other styles differ here: isolate the code with the guard in `cyl-xcode-compat`.

- A theme or a tint never colors a CYLBadge (owner rule, 2026-12-30): the CYLBadge has its own color system, set only through its own API. On Android, HarmonyOS and the Mini Program the skin key `CYLTabBarItemBadgeBackgroundColor` is accepted and colors nothing (on the Mini Program also the color in `standardAppearance.badgeTextAttributes`; its font applies); `CYLTabBarItemBadgePositionAdjustment` still applies. On Android, a skin map that a tab references as `"@name"` in `CYLTabBarItemBadgeAttributes` loses its color keys (`color`, `textColor`, `borderColor`) and keeps the others.

## Check

`scripts/plus-child-theme-test.sh` and `STYLE=FlatDesign scripts/theme-screenshots.sh`; see [docs/Plus-Child-Theme-Switching-Test.md](../../../Plus-Child-Theme-Switching-Test.md).

## Android: theme values (Android only)

The Android library follows the same `CYLThemeManager` model. On top of it, theme values (adapted from QMUI_Android) let any view follow a theme by name: `View.cyl_themeValue = "textColor:title|background:surface"` (or `CYLThemeValueBuilder`, or `app:cyl_themeTextColor="title"` with `CYLThemeValues.installLayoutInflaterFactory` before `super.onCreate`). Names resolve in the current theme: a `CYLThemeStyle(R.style.X)` (theme attributes), a `Map`, or a `CYLThemeValueProviding`. Views outside a tab bar controller's activity need `CYLThemeValues.register(target)`. Never add these to the iOS API; they have no iOS twin. Details: docs/Android-Library.md, "Android-only extensions".

## Skins in a configuration file (iOS and Android)

A configuration file can carry skins: `CYLTabBarControllerThemes` (identifier -> named values), `CYLTabBarControllerThemeIdentifier` (base and first skin), `CYLTabBarControllerDarkThemeIdentifier` (Dark Mode) and `CYLTabBarControllerThemeManagerName`. Tab values written `"@name"` take the current skin's value; reserved names (`CYLTabBarBackgroundColor`, `CYLTabBarShadowColor`, the bar-wide title / icon colors and fonts) style the whole bar. Each skin is a `CYLTabBarConfigurationTheme` registered with the manager, so switching is `manager.currentThemeIdentifier = "dark"` and goes through the usual `CYLTabBarTheme` path. Use this instead of writing a `CYLTabBarTheme` class when the skins are data. A skin's `CYLTabBarBackgroundColor` gives an opaque bar (classic and FlatDesign; the Liquid Glass glass ignores it, iOS 26 and Android alike). A skin of an earlier configuration that a new configuration does not list is replaced by the new one's first skin (a skin the app registered itself stays): this is how a React Native / Flutter app switches skins, by passing a configuration with the chosen skin (see the examples' skin menus). Details: docs/Configuration-File.md, "Skins".

## Swift first on iOS (added 2026-11-19)

- **The iOS core is Swift; every new piece of code is Swift first (added 2026-11-19, owner)**: the core code of this project on iOS (the podspec / Swift Package Manager / Carthage sources under `CYLTabBarController/`, including the `CYLAnimatedItem` module) is Swift. Write every new class, extension, test and example in Swift. Use Objective-C only where Swift cannot do the job (a header that must stay importable from Objective-C without modules, a `+load`-time hook, a C macro), and give the reason in a comment and in the task's document in `docs/`. For examples: native iOS examples must have no Objective-C at all (owner, 2026-12-27); the React Native and Flutter iOS hosts use Objective-C or Objective-C++ only where the framework needs it, in the files named in `docs/instructions/examples.md`. Keep the public API usable from Objective-C (`@objc`, `@objcMembers`, `NS_SWIFT_NAME` counterparts) so existing Objective-C callers keep working. When you touch Objective-C code for a new feature, prefer adding the feature in a Swift file over growing the Objective-C file. Migration log: `docs/Swift-Migration.md`. Details: `AGENTS.md`, "Code rules".
