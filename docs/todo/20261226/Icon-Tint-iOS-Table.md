# Icon tint: the iOS table on Android and the Mini Program · 图标着色：Android 与小程序对照 iOS 表

[EN] Item 100, 2026-12-27. Source: the Mac handoff, iOS 27.2, default settings, Lottie on. Android rows are JVM (Robolectric,
SDK 34) tests in `CYLTabIconTintPixelTest`, debug variant; **measured 2026-12-27**, no device or emulator. Mini Program rows are
node tests of render data (`test/cyl_icon_tint_table.test.js`), not pixels.

[CN] 第 100 项，2026-12-27。来源：Mac 交接，iOS 27.2，默认设置，开启 Lottie。Android 行是 `CYLTabIconTintPixelTest` 中的 JVM
（Robolectric，SDK 34）测试，debug 变体；**2026-12-27 实测**，未用设备或模拟器。小程序行是读取渲染数据的 node 测试
（`test/cyl_icon_tint_table.test.js`），不是像素测试。

| Row · 行 | iOS expected · iOS 预期 | Android | Mini Program · 小程序 |
|:---|:---|:---|:---|
| 1a template, no selected image · 模板、无选中图 | same outline, only the color changes · 同一轮廓，只变颜色 | pass · 通过 (`aTemplateTabWithoutASelectedImageChangesOnlyItsColor`) | pass · 通过 |
| 1b only the icon color set · 只设图标颜色 | selected takes the bar tint · 选中取 TabBar 着色 | pass · 通过 (same test · 同上) | pass (failed before `c5336b706`) · 通过（修复前失败） |
| 1c tint through alpha only · 仅按 alpha 着色 | transparent stays transparent · 透明仍透明 | pass · 通过 (`aTemplateIconIsTheTintThroughTheIconsAlpha`) | not run: node draws no pixels · 未运行 |
| 2a original tab (Fishpond) · 原图 Tab | never changes · 从不改变 | pass · 通过 (`anOriginalIconKeepsItsColors`) | pass · 通过 |
| 2b Post plus button · PlusButton | never changes · 从不改变 | pass · 通过 (`thePlusButtonImageIsNeverTinted`) | pass: image not tinted · 通过：图片不着色 |
| 3 name, no mode · 图片名、无模式 | original · 原图 | pass · 通过 (`automaticModeFollowsWhereTheImageCameFrom`) | pass · 通过 |

## Android before and after · Android 修复前后

[EN] The same tests against the older library sources. No row is red after. [CN] 同一批测试对照旧库源码运行，修复后没有红色行。

| Check · 检查 | `740ca280a` | `08b3ac1b5` | after · 修复后 |
|:---|:---|:---|:---|
| F1, F2, F3, F4, F6 as templates · 模板 | pass · 通过 | pass · 通过 | pass · 通过 |
| F5 (half alpha) as template · 半透明模板 | red: alpha 255, expected 128 · 红 | pass · 通过 | pass · 通过 |
| F1 to F6 by name, with a color · 按名称且设颜色 | red: tinted · 红：被着色 | red: tinted · 红：被着色 | original · 原图 |
| rows 1a, 1b, 2a, 2b | pass · 通过 | pass · 通过 | pass · 通过 |


## Not measured · 未测量

[EN] Root Nearby, Messages and Me are Lottie, not static, and are not in this table; on iOS the selected stroke goes from
grey to green.

[CN] 根页面的 Nearby、Messages 与 Me 是 Lottie 而非静态图，不在本表中；iOS 上选中时描边从灰变绿。

[EN] **Open note:** on iOS 27.2 the grey and red Home colors of gallery 8.5 and 8.6 are ignored; the cause is not
established, so no rule is taken from it and Android and the Mini Program are unchanged.

[CN] **未决记录：** iOS 27.2 上图库 8.5 与 8.6 中 Home 的灰色与红色被忽略；原因未确定，因此不据此定规则，Android 与小程序未改。
