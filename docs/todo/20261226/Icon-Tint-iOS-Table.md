# Icon tint: the iOS table on Android and the Mini Program · 图标着色：Android 与小程序对照 iOS 表

[EN] Item 100, 2026-12-27. Source: the Mac handoff, iOS 27.2, default settings, Lottie on. Android rows are JVM
(Robolectric) tests in `CYLTabIconTintPixelTest`; they need no device but do need a Gradle build, which waits for the C:
gate and the heavy lock, so **none has been compiled or run**. Mini Program rows are node tests of render data
(`test/cyl_icon_tint_table.test.js`), not pixels.

[CN] 第 100 项，2026-12-27。来源：Mac 交接，iOS 27.2，默认设置，开启 Lottie。Android 行是 `CYLTabIconTintPixelTest` 中的 JVM
（Robolectric）测试，不需要设备但需要 Gradle 构建，须等 C: 空间与 heavy lock，因此**均未编译、未运行**。小程序行是读取渲染数据的 node 测试
（`test/cyl_icon_tint_table.test.js`），不是像素测试。

| Row · 行 | iOS expected · iOS 预期 | Android | Mini Program · 小程序 |
|:---|:---|:---|:---|
| 1a template, no selected image · 模板、无选中图 | same outline, only the color changes · 同一轮廓，只变颜色 | not compiled, not run (`aTemplateTabWithoutASelectedImageChangesOnlyItsColor`) | pass · 通过 |
| 1b only the icon color set · 只设图标颜色 | selected takes the bar tint · 选中取 TabBar 着色 | not compiled, not run (same test · 同上) | pass (failed before `c5336b706`) · 通过（修复前失败） |
| 1c tint through alpha only · 仅按 alpha 着色 | transparent stays transparent · 透明仍透明 | not compiled, not run (`aTemplateIconIsTheTintThroughTheIconsAlpha`) | not run: node draws no pixels · 未运行 |
| 2a original tab (Fishpond) · 原图 Tab | never changes · 从不改变 | not compiled, not run (`anOriginalIconKeepsItsColors`) | pass · 通过 |
| 2b Post plus button · PlusButton | never changes · 从不改变 | not compiled, not run (`thePlusButtonImageIsNeverTinted`) | pass · 通过 |
| 3 name, no mode · 图片名、无模式 | original · 原图 | not compiled, not run (`automaticModeFollowsWhereTheImageCameFrom`) | pass · 通过 |

## Not measured · 未测量

[EN] Root Nearby, Messages and Me are Lottie, not static, and are not in this table; on iOS the selected stroke goes from
grey to green.

[CN] 根页面的 Nearby、Messages 与 Me 是 Lottie 而非静态图，不在本表中；iOS 上选中时描边从灰变绿。

[EN] **Open note:** on iOS 27.2 the grey and red Home colors of gallery 8.5 and 8.6 are ignored; the cause is not
established, so no rule is taken from it and Android and the Mini Program are unchanged.

[CN] **未决记录：** iOS 27.2 上图库 8.5 与 8.6 中 Home 的灰色与红色被忽略；原因未确定，因此不据此定规则，Android 与小程序未改。
