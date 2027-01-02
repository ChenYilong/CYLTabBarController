# Icon tint: Mini Program fix · 图标着色：小程序修复

[EN] 2026-12-27, the same rule as Android (item 58). Tests first: `test/cyl_icon_tint.test.js`, 5 of 6 failed, then
`node --test test/*.test.js` passed 389 of 389. Nothing was rendered in DevTools or on a phone: these tests read the
tint values, not pixels.

[CN] 2026-12-27，与 Android 同一规则（第 58 项）。先写测试：`test/cyl_icon_tint.test.js`，6 项中 5 项失败，修复后
`node --test test/*.test.js` 389 项全部通过。没有在开发者工具或真机上渲染：测试读取的是着色值，不是像素。

| Case · 情况 | Before · 修复前 | After · 修复后 | Where · 位置 |
|:---|:---|:---|:---|
| URL image, "template" · URL 图片 | tinted · 着色 | original · 原图 | `cyl_configuration.js:687-702` `cylIconTint` |
| template or `system:`, no color · 无颜色 | original · 原图 | bar tint · TabBar 着色 | `cyl_configuration.js:694-696` |
| FlatDesign, unselected name, no color (D2) · 扁平、未选中 | tinted · 着色 | original · 原图 | `cyl-tab-bar/index.js:250-253` `cylFlatUnselectedIconTint` |
| `alwaysOriginal` + `iconTint` | tinted · 着色 | original · 原图 | `cyl_animated_item_model.js:324-328` `cylAnimatedItemStillLayers` |
| name, path, URL in "automatic" · automatic 下 | original · 原图 | original · 原图 | unchanged · 未变 |

[EN] "Where" lines are those of `08b3ac1b5`. Commits: tests `68a829a9b`, fix `395cb1e31`.

[CN] “位置”列的行号对应 `08b3ac1b5`。提交：测试 `68a829a9b`，修复 `395cb1e31`。

[EN] Update 2027-01-01: the `alwaysOriginal` + `iconTint` row was reverted later. The animation rendering mode does not change the explicit
tint of a static image, as on iOS, so that case is tinted (`test/cyl_icon_tint.test.js`).

[CN] 2027-01-01 更新：`alwaysOriginal` + `iconTint` 一行后来已撤回。动画渲染方式不改变静态图片的显式着色，与 iOS 一致，因此该情况
会着色（`test/cyl_icon_tint.test.js`）。

[EN] The bar tint is the state's title color, else `#8E8E93` unselected and `#007AFF` (dark: `#0A84FF`) selected.
`cyl-tab-bar-item` and `cyl-animated-item` have no `iconRenderingMode`; `animationRenderingMode="alwaysOriginal"` is
their "original". An explicit `iconTint` still tints a name there, as before. The demo still forces "template" on its
`_normal` / `_highlight` pictures (`example/miniprogram/utils/cyl_demo_configuration.js:50-57`), so its filled
highlight icons remain; the iOS example passes names, which stay original.

[CN] TabBar 着色取当前状态的标题颜色，没有时未选中为 `#8E8E93`，选中为 `#007AFF`（深色 `#0A84FF`）。`cyl-tab-bar-item` 与
`cyl-animated-item` 没有 `iconRenderingMode`，`animationRenderingMode="alwaysOriginal"` 即它们的“原图”。在这两个组件上显式
`iconTint` 仍像以前一样给图片着色。Demo 仍对 `_normal` / `_highlight` 图片强制 "template"
（`example/miniprogram/utils/cyl_demo_configuration.js:50-57`），实心高亮图标仍在；iOS 示例传的是名称，保持原图。
