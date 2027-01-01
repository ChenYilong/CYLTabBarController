# Icon tint: follow-up on item 58 · 图标着色：第 58 项后续

[EN] Written 2026-12-27 from the code; nothing on Android or HarmonyOS had been compiled or run then. Since then Android was
compiled and tested (JVM unit tests and lint, on a Windows computer and in the CI Gradle job, 2026-12-29), and the HarmonyOS
icon tint harness was built and run on an emulator (2026-12-28 and 2026-12-29). The ArkTS code changed after those HarmonyOS
runs and has not been built since.

[CN] 2026-12-27 按代码写成；当时 Android 与鸿蒙均未编译或运行。此后 Android 已编译并测试（JVM 单元测试与 lint，在一台
Windows 电脑与 CI 的 Gradle 任务上，2026-12-29），鸿蒙图标着色 harness 已构建并在模拟器上运行（2026-12-28 与 2026-12-29）。
这些鸿蒙运行之后 ArkTS 代码又有改动，此后未再构建。

## 1. "system:" names · "system:" 名称

[EN] Template is kept in every style. iOS creates `UIImage(systemName:)` with no rendering mode
(`Swift/CYLTabBarController+CYLConfiguration.swift:276`); it forces `alwaysOriginal` only on image **names**
(`Swift/UIImage+CYLTabBarControllerExtention.swift:662`), and FlatDesign sets the icon view's `tintColor`
(`CYLAnimatedItem/Swift/CYLAnimatedItemView.swift:2234`). Nothing forces original on FlatDesign. That a symbol image
takes the `tintColor` there is UIKit's behavior, not a line of this repository, and was not rendered here.

[CN] 所有样式保持模板。iOS 以 `UIImage(systemName:)` 创建，不设置渲染模式（上述第 276 行）；只对图片**名称**强制
`alwaysOriginal`（第 662 行），扁平样式设置图标视图的 `tintColor`（第 2234 行）。扁平样式没有强制原图。符号图片在那里按
`tintColor` 显示是 UIKit 的行为，并非本仓库中的某一行，本次也未渲染验证。

## 2. URL icon with "template" · "template" 下的网络图标

[EN] iOS draws every `setTabBarItemIcon` icon, URL icons included, `alwaysOriginal`
(`Swift/CYLTabBarController+CYLTabBarItemIconViews.swift:378-379`). So Android was wrong (it tinted them) and the Mini
Program right. Fixed on Android for URL icons and for icons passed to `setTabBarItemIcon` (red tests `d19062b10`,
`71f518f86`; fixes `151e87663`, `dda76bed7`).

[CN] iOS 对 `setTabBarItemIcon` 的所有图标（含网络图标）按 `alwaysOriginal` 绘制（上述第 378-379 行）。因此 Android 错（会
着色），小程序对。Android 已修复网络图标与传给 `setTabBarItemIcon` 的图标（红色测试 `d19062b10`、`71f518f86`；修复
`151e87663`、`dda76bed7`）。

## 3. Android demo · Android 演示

[EN] The demo now passes image names, as the iOS demo does (`ic_menu_*` as `android:drawable/…`), so they stay
original; their own alpha (about 60 %) is then correct. No max-alpha rescale. The holiday skin icons stay objects with
"original" (iOS draws them `alwaysOriginal`). `DemoPages` still maps `system:` names to `ic_menu_*`, which are
templates.

[CN] 演示现在与 iOS 演示一样传图片名称（`ic_menu_*` 写作 `android:drawable/…`），因此保持原图，其自身约 60% 的 alpha 即正确
效果。没有恢复按最大 alpha 归一。节日皮肤图标仍传对象并设为 "original"（iOS 按 `alwaysOriginal` 绘制）。`DemoPages` 仍把
`system:` 名称映射到 `ic_menu_*`，它们是模板。

## 4. HarmonyOS · 鸿蒙

[EN] Tab images there are `ResourceStr` (name, path, URL, `$r`), with no drawable objects, so the Mini Program rule
applies: "automatic" tints "system:" images only, URL icons never, D2 removed. The iOS rule it follows, in the iOS source:

- Image names are loaded `alwaysOriginal`: `CYLTabBarController/Swift/UIImage+CYLTabBarControllerExtention.swift:662`.
- "system:<name>" becomes `UIImage(systemName:)` with no rendering mode, so it stays a template:
  `CYLTabBarController/Swift/CYLTabBarController+CYLConfiguration.swift:276`.
- Only "template" and "original" change an image's rendering mode; otherwise it is kept:
  `CYLTabBarController/Swift/CYLTabBarController+CYLTabBarItemUpdate.swift:150-158`.
- Icons set with `setTabBarItemIcon`, downloaded URL icons included, are drawn `alwaysOriginal`:
  `CYLTabBarController/Swift/CYLTabBarController+CYLTabBarItemIconViews.swift:378-379`.

An `http(s)` string given as the tab image itself is not tinted either, as in the Mini Program; the iOS lines above cover
downloaded URL icons, not this form. A tab from a configuration file records per state
whether its image was a "system:" name, and no mode is written into it, so a controller-level `iconRenderingMode` applies. The
exported `cylStaticIconTintColor` keeps its released meaning (its fourth parameter is `fallsBackWhenUnset`); the tab bar
uses the non-exported `cylBarStaticIconTintColor`.

[EN] Tests: `cyltabbar/test/cyl_icon_tint.test.mjs` and `cyltabbar/test/cyl_icon_tint_rules.test.mjs`, run with `node --test` on
2026-12-29 (9 of 9 pass). The `ohosTest` file is as on master (the change of `6957579e7` was reverted) and was not run.

[CN] 鸿蒙的 Tab 图片是 `ResourceStr`（名称、路径、URL、`$r`），没有 drawable 对象，因此采用小程序的规则："automatic" 只给
"system:" 图片着色，网络图标从不着色，取消 D2。它所依据的 iOS 规则在 iOS 源码中的位置：

- 图片名称按 `alwaysOriginal` 加载：`CYLTabBarController/Swift/UIImage+CYLTabBarControllerExtention.swift:662`。
- "system:<名称>" 生成 `UIImage(systemName:)`，不设置渲染模式，因此保持模板：
  `CYLTabBarController/Swift/CYLTabBarController+CYLConfiguration.swift:276`。
- 只有 "template" 与 "original" 改变图片的渲染模式，其他情况保持原样：
  `CYLTabBarController/Swift/CYLTabBarController+CYLTabBarItemUpdate.swift:150-158`。
- 用 `setTabBarItemIcon` 设置的图标（含下载的网络图标）按 `alwaysOriginal` 绘制：
  `CYLTabBarController/Swift/CYLTabBarController+CYLTabBarItemIconViews.swift:378-379`。

直接作为 Tab 图片给出的 `http(s)` 字符串同样不着色，与小程序一致；上述 iOS 代码行针对下载的网络图标，不涵盖这种写法。配置文件中的 Tab 按状态记录图片是否为
"system:" 名称，不写入渲染方式，因此控制器级的 `iconRenderingMode` 对它生效。导出函数
`cylStaticIconTintColor` 保持已发布的含义（第四个参数是 `fallsBackWhenUnset`）；TabBar 使用未导出的 `cylBarStaticIconTintColor`。

[CN] 测试：`cyltabbar/test/cyl_icon_tint.test.mjs` 与 `cyltabbar/test/cyl_icon_tint_rules.test.mjs`，2026-12-29 用 `node --test` 运行
（9 项全部通过）。`ohosTest` 文件与 master 一致（`6957579e7` 的改动已撤回），未运行。
