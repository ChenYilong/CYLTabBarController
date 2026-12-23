# Changelog

## Unreleased

### Changed: HarmonyOS animated items, the item stack and tab icons behave as iOS — what an app on 1.101.2 sees / 变更：鸿蒙动画条目、条目堆叠与 Tab 图标和 iOS 一致——使用 1.101.2 的应用会看到什么

The owner allowed these changes of released behaviour on 2026-12-24. Not run on an emulator yet. Items keep a height of at least 44 vp. / 所有者于 2026-12-24 允许这些对已发布行为的改动。尚未在模拟器上运行。条目高度仍至少为 44 vp。

**[EN]** Each line: what changes, then how to keep the old behaviour.

- **Layout, only items with an accessory or a long title** (`CYLAnimatedItemView`; bare tab bar and stack items without an accessory are built as before):
  - A `Leading` or `Trailing` accessory sits at the item's leading or trailing edge on both axes, and the icon and title are aligned in the room left. Before, they were centred together, and a vertical item stacked the accessory above or below. Keep: on a horizontal item set `sizesToContent: true`, so no room is left between them; the item is then only as wide as its content, so its background and tap area no longer fill the row. The vertical stacking has no option.
  - The box, and so the tap area, of a picture accessory is `accessoryWidth` x `accessoryHeight` (18 x 18 by default), not at least 44 x 44. A text accessory keeps 44 x 44. Keep: set both to 44 and use a picture with empty space around the drawing.
  - A `TopTrailing` accessory is centred on the icon's top-trailing corner, adds no size, stays inside the item's top and lies under the badge; an `isBare` item with only an icon and such an accessory is as large as its icon. Before, it sat inside the corner and made the icon slot at least 44 x 44. On an item without an icon it is now drawn, and takes taps, on the edge of the title where the icon would be; before, it was not drawn. Keep: no option; give an `isBare` item the width you need, and set no `TopTrailing` accessory on an item without an icon.
  - A long title no longer shrinks the icon or the accessory, and a title of several lines is centred. Keep: no option.
- **Screen reader:** an item whose accessory has a label (`accessoryAccessibilityText`, or the accessory text) is no longer one grouped element: the item and the accessory are two focus stops. Keep: give a picture accessory no label; it is then not reachable and the item is one element. A text accessory always has its text as label.
- **Gestures** (see also the drag sections below):
  - A swipe that starts on an item whose drag is off (the default) or vetoed stays with a parent `Scroll` or `List`. Keep: no option.
  - Without `onItemLongPress` there is no long press, so a slow press is a tap. Keep: set `onItemLongPress: () => {}`.
  - A reported long press ends the pressed look (`itemHighlightedBackgroundColor`). Keep: no option.
  - A badge takes no touches, as on iOS: a tap on it reaches what lies under it, for example a `TopTrailing` accessory. Before, the badge's dot or text took the tap. Keep: no option.
- **Animation:**
  - The tab selected when a `CYLTabBarController` appears no longer plays its animation: a Lottie or SVGA icon shows its last frame and a Rive icon rests (Rive has no last frame), until the selection changes; tapping it again plays it. In FlatDesign it still plays at launch, as iOS (seen on iOS 26.5 with a PAG icon). Keep: no option.
  - A Rive item rests with its state off wherever a last frame or a progress of 1 is asked, as iOS: `showsLastFrameWhenSelected: true` on a selected item, `animationRestingProgress: 1` on an unselected one, and `stopAtProgress(1)` on its player. Before, these showed the switched-on state. Keep: no option.
  - A play-once Lottie pass reports its end once. Before, `onAnimationEnd` could run twice for one pass. Keep: no option.
  - A GIF ignores `animationRestingProgress` and rests on its first frame, as iOS. Keep: no option; put the wanted frame first in the GIF.
  - A new `animationRestingProgress` set at run time now also moves a selected item whose pass has ended or was stopped (not with `showsLastFrameWhenSelected`, and not while paused unless it was stopped); an item that is not selected already followed it. Keep: do not change the value at run time.
  - `drivesAnimationPlayback` changed at run time takes effect at once: true applies speed, loops and the resting progress without starting playback, false releases the player. Before, true did nothing until the file changed. Keep: do not change the value at run time.
- **Stack** (`CYLAnimatedItemStackView`):
  - With `dispatchesItemTaps: false` an item with an action keeps its own tap and a stack with a background action still runs it; before, the stack took no touches. Keep (the host gets every tap): give the items no action and the stack no background action.
  - A stack without a background action no longer takes taps beside its items or on items without an action, so a host row with its own `onClick` now gets them. The two editing icons of the pinned tag list (CollectionViewClassifyMenu) are such a stack, so a tap on them now reaches the tag, which handles rename and delete (read from the code, not run). Keep: set `backgroundAction` to an action name that has no handler (`setHandler`); the stack then takes these taps and runs nothing. A first item without an action then also takes taps and is read as a button.
  - A change of the stack keeps the item views, as iOS, so another item keeps its last frame or running pass; before, every view was built again. Unlike iOS, an item's view is still built again when its `iconSize` or `controller` changes, when it starts or stops taking taps (its action set or removed, `enabled` changed), when it is hidden and shown again, or when the `axis` changes. Keep: no option.
- **Countdown** (`CYLAnimatedItemController`):
  - `startCountdown(0)`, a negative value or NaN resets the countdown; before, it used `countdownDuration`. Keep: call `startCountdown()` without a value.
  - `startCountdown` on a plain item turns it into a countdown button; before, the timer ran and the look stayed plain. Keep: no option; run your own timer for a countdown with a plain look. To turn the item back, set `itemStyle` to `Countdown` and then to `Plain`: passing the `Plain` it already has changes nothing.
  - Changing `itemStyle` away from `Countdown` ends a running countdown. Keep: no option.
- **New, optional:** `CYLAnimatedItemAnimationContext.setHoldHandler` (an own `animationBuilder` follows Stop, Last frame and, except for a .riv file, the resting progress; without it, it behaves as before), `CYLRiveIcon.registerHold` and `CYLAnimatedItemStackItem.controller` (stop or restart one item of a stack, as iOS does through `itemViews`).
- Also changed since 1.101.2, in the sections below: the width of a vertical item and the drag callbacks ("Breaking"), and the space before the items of a horizontal stack in right-to-left.
- **Differences from iOS that stay** (accepted by the owner on 2026-12-24): negative margins count as 0; the spring back after a drag stays animated when system animations are off (there is no public API before API 23); Stop does nothing for a GIF that HarmonyOS cannot decode; an item without a width fills its row.

**[CN]** 每一条先写变化，再写如何保留原行为。

- **布局，只影响带附件或长标题的条目**（`CYLAnimatedItemView`；没有附件的纯图标 TabBar 条目与堆叠条目的结构不变）：
  - `Leading` 或 `Trailing` 附件在两个轴向上都位于条目的前缘或后缘，图标与标题在剩余空间内对齐。此前它们一起居中，垂直条目把附件堆叠在上方或下方。保留方法：水平条目设置 `sizesToContent: true`，两者之间就没有多余空间；此时条目只与内容同宽，背景与点击区域不再填满整行。垂直堆叠没有选项可保留。
  - 图片附件的框（即点击区域）为 `accessoryWidth` x `accessoryHeight`（默认 18 x 18），不再至少 44 x 44。文字附件仍为 44 x 44。保留方法：两者都设为 44，并使用图形四周留白的图片。
  - `TopTrailing` 附件居中在图标的尾部上角上，不增加尺寸，保持在条目顶部之内，位于角标之下；只有图标和该附件的 `isBare` 条目与图标一样大。此前附件位于角内，并使图标位至少为 44 x 44。没有图标的条目现在也会绘制该附件并响应点击，位置在标题边缘原本放图标的地方；此前不绘制。保留方法：没有选项；给 `isBare` 条目指定所需宽度，没有图标的条目不设置 `TopTrailing` 附件。
  - 长标题不再压缩图标或附件，多行标题居中。保留方法：没有选项。
- **屏幕朗读：**附件有标签（`accessoryAccessibilityText` 或附件文字）的条目不再是单个组合元素：条目与附件是两个焦点。保留方法：图片附件不给标签，它就不可达，条目仍是一个元素。文字附件总是以文字作为标签。
- **手势**（另见下面的拖动章节）：
  - 从拖动关闭（默认）或被否决的条目开始的滑动留给父 `Scroll` 或 `List`。保留方法：没有选项。
  - 未设置 `onItemLongPress` 时没有长按，因此慢速按压就是点击。保留方法：设置 `onItemLongPress: () => {}`。
  - 上报的长按结束按下外观（`itemHighlightedBackgroundColor`）。保留方法：没有选项。
  - 角标不接收触摸，与 iOS 一致：点在角标上会到达其下面的内容，例如 `TopTrailing` 附件。此前角标的红点或文字会接收点击。保留方法：没有选项。
- **动画：**
  - `CYLTabBarController` 出现时选中的 Tab 不再播放动画：Lottie 或 SVGA 图标显示最后一帧，Rive 图标保持静止（Rive 没有最后一帧），直到选中项改变；再次点击它会播放。扁平样式下启动时仍会播放，与 iOS 一致（在 iOS 26.5 上用 PAG 图标看到）。保留方法：没有选项。
  - 在要求最后一帧或进度 1 的地方，Rive 条目停在状态关闭的静止样子，与 iOS 一致：选中条目的 `showsLastFrameWhenSelected: true`、未选中条目的 `animationRestingProgress: 1`，以及对其播放器调用 `stopAtProgress(1)`。此前它们显示状态打开的样子。保留方法：没有选项。
  - 单次播放的 Lottie 一遍只上报一次结束。此前 `onAnimationEnd` 可能为一遍运行两次。保留方法：没有选项。
  - GIF 忽略 `animationRestingProgress`，停在第一帧，与 iOS 一致。保留方法：没有选项；把想要的帧放在 GIF 的第一帧。
  - 运行时设置新的 `animationRestingProgress` 现在也会移动一遍播放已结束或已停住的选中条目（带 `showsLastFrameWhenSelected` 时除外；处于暂停时也除外，除非它已被停住）；未选中的条目此前就会跟随。保留方法：运行时不改这个值。
  - 运行时改变 `drivesAnimationPlayback` 立即生效：true 应用速度、循环与静止进度但不开始播放，false 释放播放器。此前改为 true 在更换文件之前没有任何效果。保留方法：运行时不改这个值。
- **堆叠**（`CYLAnimatedItemStackView`）：
  - `dispatchesItemTaps: false` 时，带动作的条目保留自己的点击，带背景动作的堆叠仍执行背景动作；此前堆叠完全不接收触摸。保留方法（让宿主收到所有点击）：条目不设动作，堆叠不设背景动作。
  - 没有背景动作的堆叠不再接收条目之外以及无动作条目上的点击，因此带自己 `onClick` 的宿主行现在会收到。固定版本 TagList（CollectionViewClassifyMenu）的两个编辑图标就是这样的堆叠，所以点击它们现在到达 Tag，由 Tag 处理重命名与删除（读自代码，未运行）。保留方法：把 `backgroundAction` 设为一个没有处理（`setHandler`）的动作名；堆叠随后接收这些点击但不执行任何处理。此时没有动作的第一个条目也会接收点击，并被读作按钮。
  - 堆叠的变化保留条目视图，与 iOS 一致，因此其他条目保留其最后一帧或正在播放的一遍；此前每个视图都会重新创建。条目的 `iconSize` 或 `controller` 改变、开始或不再接收点击（设置或移除动作、改变 `enabled`）、隐藏后再显示，或 `axis` 改变时，仍会重新创建其视图（与 iOS 不同）。保留方法：没有选项。
- **倒计时**（`CYLAnimatedItemController`）：
  - `startCountdown(0)`、负数或 NaN 会重置倒计时；此前使用 `countdownDuration`。保留方法：调用不带值的 `startCountdown()`。
  - 对普通条目调用 `startCountdown` 会把它变成倒计时按钮；此前计时器运行而外观保持普通。保留方法：没有选项；需要普通外观的倒计时时，请使用自己的计时器。要变回原样，先把 `itemStyle` 设为 `Countdown` 再设为 `Plain`：传入它本来就有的 `Plain` 不会有任何变化。
  - 把 `itemStyle` 从 `Countdown` 改走会结束正在进行的倒计时。保留方法：没有选项。
- **新增，可选：**`CYLAnimatedItemAnimationContext.setHoldHandler`（自定义 `animationBuilder` 可以跟随停止、最后一帧与静止进度（.riv 文件没有静止进度）；不用它时行为与之前一样）、`CYLRiveIcon.registerHold` 与 `CYLAnimatedItemStackItem.controller`（单独停止或重播堆叠中的一个条目，iOS 通过 `itemViews` 做到）。
- 自 1.101.2 以来同样改变、见下面章节的内容：垂直条目的宽度与拖动回调（“Breaking”），以及水平堆叠在从右到左时条目前的间距。
- **保留的与 iOS 的差异**（所有者于 2026-12-24 接受）：负的边距按 0；系统动画关闭时拖动后的回弹仍做动画（API 23 之前没有公开 API）；HarmonyOS 无法解码的 GIF，停止无效果；没有宽度的条目填满所在行。

### Added: Traditional Chinese texts for every localization key of the HarmonyOS port / 新增：鸿蒙端每个本地化 key 的繁体中文文字

- **[EN]** Every localization key of the HarmonyOS port (567) now has a Traditional Chinese text (before, 169 showed English). Demo texts that do not go through `CYLLocalizedString` stay English, for example on parity batch 1, the Remote Config skin page and the configuration failures. Not run on an emulator yet.
- **[CN]** 鸿蒙端的每个本地化 key（共 567 个）现在都有繁体中文文字（此前有 169 个显示英文）。未经过 `CYLLocalizedString` 的演示文字仍显示英文，例如对齐第 1 批、Remote Config 皮肤页与配置失败列表中的文字。尚未在模拟器上运行。

### Fixed: HarmonyOS example, gallery texts, right-to-left headers and the dark skin page / 修复：鸿蒙示例的画廊文字、从右到左页眉与深色皮肤页

- **[EN]** The section titles, scene titles and subtitles of the tab bar gallery show in the app language: all 84 texts in Simplified Chinese, Traditional Chinese and Arabic; in the other languages the 46 texts that the iOS demo also has, the other 38 read English; the tab label Reading has a text in every language; the two gallery headers follow right-to-left; in dark mode the Remote Config skin page draws a dark gradient with a skin that has no bar color (Default, Grapefruit, Grass, Pink Rose); the badge 1 of the scene "Liquid Glass with badges" is blue, as on iOS. Example app only. Node tests `DemoGallery.test.mjs`, `CYLRemoteConfigSkinLogic.test.mjs`; not run on an emulator yet.
- **[CN]** TabBar 画廊的分组标题、场景标题与副标题按应用语言显示：简体中文、繁体中文与阿拉伯语有全部 84 条；其他语言有 iOS 示例也有的 46 条，其余 38 条显示英文；Tab 文字 Reading 在每种语言中都有文字；两个画廊页眉随从右到左布局；深色模式下 Remote Config 皮肤页在没有 TabBar 颜色的皮肤（Default、Grapefruit、Grass、Pink Rose）时绘制深色渐变；“带标记的液态玻璃”场景的标记 1 为蓝色，与 iOS 一致。仅示例应用。Node 测试 `DemoGallery.test.mjs`、`CYLRemoteConfigSkinLogic.test.mjs`；尚未在模拟器上运行。

### Fixed: HarmonyOS `CYLAnimatedItemStackView` in right-to-left, and changes while it is on screen / 修复：鸿蒙 `CYLAnimatedItemStackView` 的从右到左布局与屏幕上的运行时修改

- **[EN]** **The right-to-left look of a horizontal stack changes, in a component that is released since 1.100.0:** the space before an item was a left margin, so from right to left it stood on the wrong side of each item (read from the code). It is now on the item's leading side, as iOS. Left to right looks the same. A change of `axis`, `dispatchesItemTaps`, `contentMargin` or `hugsContent` while the stack is on screen now reaches the view. No API changes. The pinned tag list (CollectionViewClassifyMenu 3d09f5c7) draws the two editing icons of a tag (rename, delete) with a horizontal stack, so their right-to-left spacing changes too (read from the code, not run). Tests: `CYLAnimatedItemStackModel.test.mjs` (Node, reads the source text) and `CYLAnimatedItemStackTaps.test` (ohosTest) for `axis` and `dispatchesItemTaps`; no test changes `contentMargin` or `hugsContent` on screen (read from the code). Not run on an emulator yet.
- **[CN]** **已在 1.100.0 起发布的组件，水平堆叠在从右到左时的外观会改变：**条目之前的间距原来是左边距，因此从右到左时落在每个条目错误的一侧（读自代码）。现在它位于条目前侧，与 iOS 一致。从左到右时外观不变。堆叠在屏幕上时改变 `axis`、`dispatchesItemTaps`、`contentMargin` 或 `hugsContent` 现在会作用到视图。API 不变。固定版本的 TagList（CollectionViewClassifyMenu 3d09f5c7）用水平堆叠绘制 Tag 的两个编辑图标（重命名、删除），因此它们从右到左时的间距也会改变（读自代码，未运行）。测试：`CYLAnimatedItemStackModel.test.mjs`（Node，读取源码文本）与 `CYLAnimatedItemStackTaps.test`（ohosTest）覆盖 `axis` 与 `dispatchesItemTaps`；没有测试在屏幕上改变 `contentMargin` 或 `hugsContent`（读自代码）。尚未在模拟器上运行。

### Fixed: iOS `CYL_LOTTIE_AVAILABLE` is 0 with lottie-ios 2.x only, so the Lottie keys warn / 修复：iOS 只安装 lottie-ios 2.x 时 `CYL_LOTTIE_AVAILABLE` 为 0，Lottie key 给出警告

- **[EN]** With only lottie-ios 2.x installed, `CYL_LOTTIE_AVAILABLE` was 1 in every release from 1.100.0 to 1.101.2 (it looked for `<Lottie/Lottie.h>`), but the Lottie animator only builds a view with lottie-ios 4.x, so nothing animated and nothing warned. Now `CYL_LOTTIE_AVAILABLE` equals `CYL_LOTTIE_SWIFT_AVAILABLE` (lottie-ios 4.x, or the `LottieSwift` subspec): 2.x counts as absent. **Visible change for an app that still has lottie-ios 2.x:** the Lottie keys (`CYL_LOTTIE_REQUIRED`) now give a compile warning, the engine table (`CYLAnimationKeys.m`) reports Lottie as unavailable, and the tab shows its static image, as it already did at run time. Nothing changes for lottie-ios 4.x, CocoaPods or SwiftPM. Migration: `pod 'CYLTabBarController/LottieSwift'` (lottie-ios >= 4.5.1). Test: `scripts/test-lottie-availability.sh`.
- **[CN]** 只安装 lottie-ios 2.x 时，从 1.100.0 到 1.101.2 的每个发布版本里 `CYL_LOTTIE_AVAILABLE` 都是 1（它查找 `<Lottie/Lottie.h>`），但 Lottie animator 只能用 lottie-ios 4.x 创建视图，所以既没有动画也没有警告。现在 `CYL_LOTTIE_AVAILABLE` 等于 `CYL_LOTTIE_SWIFT_AVAILABLE`（lottie-ios 4.x，或 `LottieSwift` 子库）：2.x 视为不存在。**仍在使用 lottie-ios 2.x 的 App 会看到变化：**Lottie key（`CYL_LOTTIE_REQUIRED`）现在给出编译警告，引擎表（`CYLAnimationKeys.m`）把 Lottie 报告为不可用，Tab 显示静态图片（运行时本来就是这样）。lottie-ios 4.x、CocoaPods 与 SwiftPM 不受影响。迁移：`pod 'CYLTabBarController/LottieSwift'`（lottie-ios >= 4.5.1）。测试：`scripts/test-lottie-availability.sh`。

### Changed: iOS Liquid Glass default style is `.regular`, new `itemGlassStyle` / iOS 液态玻璃默认样式改为 `.regular`，新增 `itemGlassStyle`

- **[EN]** `CYLAnimatedItemView` and `CYLAnimatedItemStackView` get `itemGlassStyle` (`CYLAnimatedItemGlassStyle`: `.regular`, the default, or `.clear`), mapped to `UIGlassEffect.Style`. The default of a drawn Liquid Glass changes from `.clear` to `.regular` (owner, 2026-12-14): `.clear` has no visible edge on a plain white background. A host that wants the old see-through look sets `itemGlassStyle = .clear`. No border of our own is drawn on a glass.
- **[CN]** `CYLAnimatedItemView` 与 `CYLAnimatedItemStackView` 新增 `itemGlassStyle`（`CYLAnimatedItemGlassStyle`：默认 `.regular`，或 `.clear`），对应 `UIGlassEffect.Style`。已绘制的液态玻璃默认样式由 `.clear` 改为 `.regular`（所有者，2026-12-14）：`.clear` 在纯白背景上边缘不可见。想要原来的透出效果，设置 `itemGlassStyle = .clear`。玻璃上不再绘制我们自己的边框。

### New: UITabBarItem.cyl_tapBlock, a per-item tap action / 新增：UITabBarItem.cyl_tapBlock，单个 item 的点击操作

- **[EN]** `UITabBarItem.cyl_tapBlock` (`(UITabBarItem) -> Void`): a tap on that tab runs the block instead of selecting the tab, and the delegate is not called; it wins over the controller's `cyl_customTabActionHandler` for this item. nil (the default) changes nothing. Same name as `CYLTabBarItem.cyl_tapBlock` on Android.
- **[CN]** `UITabBarItem.cyl_tapBlock`（`(UITabBarItem) -> Void`）：点击该 Tab 时执行此 block，而不是选中该 Tab，也不调用 delegate；对此 item 优先于控制器的 `cyl_customTabActionHandler`。nil（默认）不改变任何行为。与 Android 的 `CYLTabBarItem.cyl_tapBlock` 同名。

### Added: a standalone tab bar on Android (`CYLTabBar.items`) / 新增：Android 单独使用的 TabBar（`CYLTabBar.items`）

- **[EN]** `CYLTabBar` can be used without a `CYLTabBarController`: set `items`, the bar is drawn in the FlatDesign style. A tap on an enabled item runs its new `CYLTabBarItem.cyl_tapBlock`, or, without one, selects it and calls `CYLFlatDesignTabBarDelegate.tabBar_didSelectItem` (the Android twin of the iOS `CYLFlatDesignTabBar`). A disabled item ignores taps. A browser page needs this for back, forward and new page.
- **[CN]** `CYLTabBar` 可不带 `CYLTabBarController` 单独使用：设置 `items` 即以扁平样式绘制。点击可用的 item 会执行新增的 `CYLTabBarItem.cyl_tapBlock`；没有时选中该 item 并调用 `CYLFlatDesignTabBarDelegate.tabBar_didSelectItem`（对应 iOS 的 `CYLFlatDesignTabBar`）。不可用的 item 忽略点击。浏览器页面的后退、前进、新建页面需要它。

### Fixed: the unselected title color on iOS Liquid Glass ([#855](https://github.com/ChenYilong/CYLTabBarController/issues/855)) / 修复：iOS 液态玻璃下未选中标题的颜色

- **[EN]** On Liquid Glass the unselected titles stayed black whatever `UITabBar.unselectedItemTintColor` was. UIKit ignores that property there, and a color handed to it (or read from its getter while the glass bar is built) even makes the titles black. `CYLTabBar` now writes the color into the item appearances of both `standardAppearance` and `scrollEdgeAppearance` (the glass bar draws the scroll edge one by default) and does not hand it to UIKit on glass; the getter returns the value of UIKit there, `CYLTabBar.cyl_unselectedItemTintColor` the color the app set. The bar background, shadow, blur and the selected tint stay the system's; `syncsClassicStylesToAppearance = NO` still turns it off. Set the color before the tab bar appears: UIKit does not redraw the unselected titles of a glass bar already on screen when an appearance changes (measured with a plain `UITabBarAppearance` too, iOS 26.1). The per-tab `CYLTabBarItemTitleColor` and a plain `UITabBarAppearance` already worked.
- **[CN]** 液态玻璃下，不管 `UITabBar.unselectedItemTintColor` 设成什么，未选中标题一直是黑色。UIKit 在玻璃下忽略该属性，而且交给它的颜色（或在建立玻璃 TabBar 时被读取的 getter 值）甚至会让标题变黑。`CYLTabBar` 现在把颜色写入 `standardAppearance` 与 `scrollEdgeAppearance`（玻璃 TabBar 默认使用滚动边缘的那个）的 item appearance，且在玻璃下不再交给 UIKit；该 getter 在玻璃下返回 UIKit 的值，App 设置的颜色通过 `CYLTabBar.cyl_unselectedItemTintColor` 读取。TabBar 背景、阴影、模糊与选中色仍由系统决定；`syncsClassicStylesToAppearance = NO` 仍可关闭。请在 TabBar 出现之前设置该颜色：已显示的玻璃 TabBar 在 appearance 改变时，UIKit 不会重绘未选中标题（用普通 `UITabBarAppearance` 同样如此，iOS 26.1 实测）。每个 Tab 的 `CYLTabBarItemTitleColor` 与普通 `UITabBarAppearance` 本来就有效。

### Fixed: the plus button of a routed configuration in CYLTabBarHostView / 修复：CYLTabBarHostView 中路由配置的 PlusButton

- **[EN]** `CYLTabBarHostView` (iOS and Android, so the React Native and Flutter components) reads `CYLTabBarControllerConfigurationRoute` / `CYLTabBarControllerManifestRoute` before it sets the plus button's tap action, so a plus button that only the routed file describes now gets taps. On iOS the tap action that the host view gives as a block was dropped by `as?`; it is now reinterpreted as the block it is (as the page provider is). Its page reports index -1 with `CYLTabBarItemIdentifier`, else `CYLTabBarItemPageIdentifier`. A plus button whose image name resolves to nothing is shown with the library's default icon (Android `cyl_tab_more`, iOS the system "ellipsis") and a warning, instead of not at all; with no image named it is still not registered. Details: docs/Cross-Platform-Components.md, "How it works".
- **[CN]** `CYLTabBarHostView`（iOS 与 Android，即 React Native 与 Flutter 组件）先读取 `CYLTabBarControllerConfigurationRoute` / `CYLTabBarControllerManifestRoute`，再设置 PlusButton 的点击回调，因此只在路由文件中描述的 PlusButton 现在可以点击。iOS 上，宿主视图以 block 形式给出的点击回调曾被 `as?` 丢弃，现按其实际的 block 类型重新解释（与页面提供者相同）。其页面以下标 -1 报告 `CYLTabBarItemIdentifier`，没有时为 `CYLTabBarItemPageIdentifier`。写了图片名但找不到图片的 PlusButton 会使用库的默认图标（Android `cyl_tab_more`，iOS 系统 "ellipsis"）并打印警告，而不是不显示；没有写图片名时仍不注册。详见 docs/Cross-Platform-Components.md 的「工作方式」。

### Deprecated: Swift names renamed to lowerCamelCase / Swift 名称改为 lowerCamelCase

- **[EN]** About 500 public Swift names (functions and properties of the `cyl_` extensions, the `CYL…` global functions, the `CYL…` configuration keys and notification names) have a lowerCamelCase replacement (`cyl_isTabButton()` to `cylIsTabButton()`, `CYLScreenWidth()` to `cylScreenWidth()`, `CYLTabBarItemTitle` to `cylTabBarItemTitle`). Every old Swift name still compiles: it is a deprecated forward (`@available(*, deprecated, renamed:)`, Xcode offers the fix-it) in the `Deprecated/` folders of each subspec, and they are removed at the next major version. Objective-C is not affected: every selector and `@_cdecl` name is unchanged. Names that apps override or implement (open members, the requirements of public protocols) keep their names. List and rule: `docs/Swift-Coding-Style.md`, "Sonar naming rename".
- **[CN]** 约 500 个公开 Swift 名称（`cyl_` 扩展的方法与属性、`CYL…` 全局函数、`CYL…` 配置键与通知名）有了 lowerCamelCase 的新名称（`cyl_isTabButton()` 改为 `cylIsTabButton()`，`CYLScreenWidth()` 改为 `cylScreenWidth()`，`CYLTabBarItemTitle` 改为 `cylTabBarItemTitle`）。所有旧的 Swift 名称仍可编译：它们是各子库 `Deprecated/` 文件夹中已废弃的转发（`@available(*, deprecated, renamed:)`，Xcode 提供一键修复），将在下一个主版本移除。Objective-C 不受影响：所有 selector 与 `@_cdecl` 名称均不变。App 会重写或实现的名称（open 成员、公开协议的要求）保持原名。清单与规则见 `docs/Swift-Coding-Style.md` 的 “Sonar naming rename”。
### Changed: Android manifest downloads are bounded and checked before they are kept / 变更：Android 清单下载有上限，并在保存前检查

- **[EN]** `CYLTabBarManifestLoader` (Android), found by code review of pull request 813 (2026-12-10): (1) a manifest `version` must be a plain folder name (letters, digits, `.`, `_`, `+`, `-`, not starting with a dot); `"."` used to delete the whole manifest cache. (2) One asset may have at most 10 MB and the manifest 5 MB, and one download may take at most 60 s (checked between reads). (3) A downloaded manifest must also read as a configuration before it is cached (an icon path with a bad `%` escape is refused instead of crashing later). (4) A failed load leaves no staging folder, and staging folders older than 10 minutes are removed. (5) A manifest that arrives as the `CYLTabBarManifest` parameter of Remote Config (`loadManifestWithDictionary`, new) needs a `hash` per asset and downloads over http or https only; a manifest loaded from its own URL is unchanged in this (a `hash` stays optional, `file:` stays allowed). Unit tests on the JVM (Robolectric); not run on a device.
- **[CN]** `CYLTabBarManifestLoader`（Android），由 PR 813 的代码审查发现（2026-12-10）：（1）清单的 `version` 必须是普通的目录名（字母、数字、`.`、`_`、`+`、`-`，不以点开头）；`"."` 曾会删除整个清单缓存。（2）单个资源最大 10 MB、清单最大 5 MB，一次下载最长 60 秒（在两次读取之间检查）。（3）下载的清单在缓存之前还必须能读取为配置（图标路径中错误的 `%` 转义会被拒绝，而不是之后崩溃）。（4）失败的加载不留下暂存目录，存在超过 10 分钟的暂存目录会被删除。（5）作为 Remote Config 的 `CYLTabBarManifest` 参数下发的清单（新增的 `loadManifestWithDictionary`）每个资源都需要 `hash`，且只能通过 http 或 https 下载；从自身 URL 加载的清单在这一点上不变（`hash` 仍为可选，仍允许 `file:`）。JVM 上的单元测试（Robolectric）；未在设备上运行。

### Changed: HarmonyOS `attachWindow` no longer forwards window size changes / 变更：HarmonyOS `attachWindow` 不再转发窗口尺寸变化

- **[EN]** `CYLLifecycleBridge.attachWindow` no longer listens to `windowSizeChange`. An app that used it for `viewWillTransition` and `viewDidLayoutSubviews` must forward the root component's `onAreaChange` itself (`CYLTabBarController` already does). UNVERIFIED, found by code review, 2026-12-06.
- **[CN]** `CYLLifecycleBridge.attachWindow` 不再监听 `windowSizeChange`。依赖它获得 `viewWillTransition` 与 `viewDidLayoutSubviews` 的 App 需要自己转发根组件的 `onAreaChange`（`CYLTabBarController` 已经这样做）。未验证，2026-12-06 代码审查发现。

### Breaking: HarmonyOS `CYLAnimatedItemView` vertical width and drag callbacks (with two changes that are not breaking: resting progress and item teardown) / 破坏性变更：HarmonyOS `CYLAnimatedItemView` 垂直条目宽度与拖动回调（另有两项不属破坏性的变更：静止进度与条目拆除）

- **[EN]** Affects a host that relied on the old width of a vertical item (1) or on the old rules of the drag callbacks (2). Behaviour changes of members that are in the tags up to 1.101.2 (checked with `git tag` and `git show 1.101.2:<path>`; the version of the next release is not decided here).
  - (1) `axis`, in the tags since 1.100.0: a vertical item that is neither a bare icon nor `sizesToContent` now fills its parent's width (`100%`), as the horizontal axis; before it was as wide as its content. A host that gave such an item no width or weight (for example three vertical items in a Row) now gets the first item taking the whole row: give the item a `layoutWeight` or a width (a host width is now honoured). Tab bars and `CYLAnimatedItemStackView` are unchanged.
  - (2) `onItemDragStart` / `onItemDragMove` / `onItemDragEnd`, in the tags at 1.101.2: they are reported only for a drag that began (`isDragEnabled` true and not vetoed, both asked before the pan is recognised). `isDragEnabled` turned false during a drag now ends it at once: `onItemDragEndWithCancel(dx, dy, true)` is called and `onItemDragEnd` is not, so a host with only `onItemDragEnd` gets no end, as in 1.101.2; a pan enabled in mid-gesture reports nothing. In 1.101.2 each callback checked the current `isDragEnabled` when it fired: a drag disabled midway reported no end, and a pan enabled midway reported moves and an end without a start.
  - (3) `animationRestingProgress` and the exported class `CYLAnimatedItemPlaybackDriver`, both in the tags at 1.101.2: a NaN resting progress now stops at 0 once; before, the driver passed NaN to `stopAtProgress` and, because NaN differs from itself, stopped the unselected item again at every later update that changed neither the restart token nor the selection; a driver used directly now clamps its resting progress to 0...1 (`cylAnimatedItemClampProgress`), where it passed the value on as it was.
  - (4) the controller's `restartAnimation()`, `startCountdown()`, `resetCountdown()` and `refreshCountdown()`, in the tags at 1.101.2: when an item is torn down (`aboutToDisappear`) it now gives each of the seven members (restart, hold, pause, resume, start countdown, reset countdown and refresh countdown) of the controller its closures were installed on (the one `aboutToAppear` attached, not the `controller` prop at that time) an empty closure where that controller still holds this item's closure, so a call after the item is gone does nothing; before, the controller kept the closures of the removed item (the teardown of 1.101.2 does not touch the controller) and a call still ran them (what they did on a removed item was not run).
  - Where the controller still holds this item's restart closure, the teardown also resets the controller's readout to idle (`animationReady` and `animationFailed` false; `animationRestartCount`, `countdownState` and `countdownRemainingSeconds` 0; the controller getters and `cylReadout` are not in 1.101.2, where `animationFailed` is only a `@State` field of the view).
  - A controller that another item has taken over keeps that item's closures.
  - This is not marked as breaking: it changes only calls made after the item was torn down and before another item took the controller; of the seven members, hold, pause and resume (`stopAnimation()`, `showAnimationLastFrame()`, `pauseAnimation()`, `resumeAnimation()`) are not in the tag at 1.101.2.
  - Not in 1.101.2, so no change for released users (among others): `alignment`, `iconHidden`, `shouldBeginDrag`, `onItemDragEndWithCancel`, `stopAnimation`, `accessoryWidth`, `cylReadout`, `showAnimationLastFrame`, `dragMovesView`, `contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight`, `accessoryHeight`, the controller getters `animationReady`, `animationRestartCount`, `countdownState` and `countdownRemainingSeconds`, and `CYLAnimatedItemDragState.end()` (module-internal, not exported by the package `Index.ets`).
  - Evidence:
    - for (1) the width rule and the iOS lines, read from the code (row B39 of docs/Animated-Item.md); the Windows own run, not independent, covers only a vertical item with a host width (`ParityBatch3.test`, 260 vp, Center and Leading); the `ParityBatch3.test` case whose title begins 'vertical items in a row' covers three vertical items in a Row without a size, with `layoutWeight` and with `sizesToContent`, and an `isBare` vertical item with a title; it is not run on an emulator yet, and no frame shows them;
    - for (2) the diff against the tag 1.101.2 and the Node test `CYLAnimatedItemDragState.test.mjs`, see row B40 of docs/Animated-Item.md; the `ParityBatch4.test` case that switches `isDragEnabled` off during a drag is not run on an emulator yet;
    - for (3) the diff against the tag 1.101.2 and the Node test `CYLAnimatedItemPlayer.test.mjs`, no emulator run;
    - for (4) the diff against the tag 1.101.2 and the Node test `CYLAnimatedItemControllerLink.test.mjs`, which tests the link of an item with a stub controller, not the real controller or view (`a late teardown of the first item does not detach a second item that attached the same controller`, `the controller the closures were installed on is detached, not the one the item holds at teardown`, `only the members another item replaced are kept, and the readout stays with the owner of the restart closure`), and `CYLAnimatedItemReadout.test.mjs`, which reads the source text of `CYLAnimatedItemView.ets` for the call sites of the link and the order of the detach (`the item installs its closures through the link and detaches through it after the didStop event (the behaviour is in CYLAnimatedItemControllerLink.test.mjs)`); no emulator case asserts it.
  - `shouldBeginDrag` and `onItemDragEndWithCancel` are new, so in (2) only the `isDragEnabled` rule changes for released users.
- **[CN]** 影响依赖旧的垂直条目宽度（1）或旧的拖动回调规则（2）的宿主。这些成员在直到 1.101.2 的发布标签中已存在，行为发生变化（用 `git tag` 与 `git show 1.101.2:<path>` 核对；下一个版本号此处不作决定）。
  - （1）`axis`，自 1.100.0 起在发布标签中：既不是裸图标也不是 `sizesToContent` 的垂直条目，现在占满父组件宽度（`100%`），与水平排列一致；此前宽度等于内容宽度。此前没有给这类条目设置宽度或权重的宿主（例如 Row 中的三个垂直条目），现在第一个条目会占满整行：请给条目设置 `layoutWeight` 或宽度（宿主设置的宽度现在会被遵守）。标签栏与 `CYLAnimatedItemStackView` 不变。
  - （2）`onItemDragStart` / `onItemDragMove` / `onItemDragEnd`，在 1.101.2 的标签中已存在：只对已经开始的拖动上报（`isDragEnabled` 为 true 且未被否决，两者都在平移被识别之前询问）。拖动过程中 `isDragEnabled` 变为 false 现在会立即结束拖动：调用 `onItemDragEndWithCancel(dx, dy, true)`，不调用 `onItemDragEnd`，因此只设置了 `onItemDragEnd` 的宿主收不到结束，与 1.101.2 相同；手势中途启用的平移不上报任何回调。1.101.2 中每个回调在触发时才检查当前的 `isDragEnabled`：中途被禁用的拖动不再上报结束，中途被启用的平移会在没有开始的情况下上报移动与结束。
  - （3）`animationRestingProgress` 与导出的类 `CYLAnimatedItemPlaybackDriver`，在 1.101.2 的标签中都已存在：NaN 的静止进度现在只停在 0 一次；此前驱动把 NaN 交给 `stopAtProgress`，并且因为 NaN 不等于自身，未选中的条目在之后每个既没有改变重播令牌也没有改变选中状态的更新中都会被再次停住；直接使用驱动时，静止进度现在被限制到 0...1（`cylAnimatedItemClampProgress`），此前按原值传给播放器。
  - （4）控制器的 `restartAnimation()`、`startCountdown()`、`resetCountdown()` 与 `refreshCountdown()`，在 1.101.2 的标签中都已存在：条目被拆除（`aboutToDisappear`）时，现在会把闭包所安装的控制器（即 `aboutToAppear` 所关联的那个，不是此时的 `controller` prop）的七个成员（重播、停住、暂停、恢复、开始倒计时、重置倒计时、刷新倒计时）中仍是本条目闭包的各设为空闭包，所以条目消失之后再调用不起作用；此前控制器保留已移除条目的闭包（1.101.2 的拆除不处理控制器），调用仍会运行它们（它们在已移除条目上做了什么没有运行过）。
  - 仍持有本条目重播闭包的控制器，拆除时还会把其读数重置为待机（`animationReady` 与 `animationFailed` 为 false；`animationRestartCount`、`countdownState` 与 `countdownRemainingSeconds` 为 0；控制器的这些 getter 与 `cylReadout` 不在 1.101.2 中，那里的 `animationFailed` 只是视图的一个 `@State` 字段）。
  - 已被另一个条目接管的控制器保留那个条目的闭包。
  - 这不算破坏性变更：它只改变条目被拆除之后、另一个条目接管控制器之前的调用；这七个成员中，停住、暂停与恢复（`stopAnimation()`、`showAnimationLastFrame()`、`pauseAnimation()`、`resumeAnimation()`）不在 1.101.2 的标签中。
  - 1.101.2 中不存在、因此对已发布用户没有变化的（不限于）有：`alignment`、`iconHidden`、`shouldBeginDrag`、`onItemDragEndWithCancel`、`stopAnimation`、`accessoryWidth`、`cylReadout`、`showAnimationLastFrame`、`dragMovesView`、`contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight`、`accessoryHeight`、控制器的 `animationReady`、`animationRestartCount`、`countdownState` 与 `countdownRemainingSeconds`，以及 `CYLAnimatedItemDragState.end()`（模块内部，包的 `Index.ets` 未导出）。
  - 证据：
    - （1）宽度规则与 iOS 的对应行，读自代码（docs/Animated-Item.md 的 B39 行）；Windows 自己的运行（非独立）只覆盖由宿主设置宽度的垂直条目（`ParityBatch3.test`，260 vp，Center 与 Leading）；`ParityBatch3.test` 中标题以 'vertical items in a row' 开头的用例覆盖 Row 中不设尺寸、按 `layoutWeight` 与按 `sizesToContent` 的三个垂直条目，以及带标题的 `isBare` 垂直条目；该用例尚未在模拟器上运行，也没有画面显示它们；
    - （2）与标签 1.101.2 的差异以及 Node 测试 `CYLAnimatedItemDragState.test.mjs`，见 docs/Animated-Item.md 的 B40 行；在拖动中关闭 `isDragEnabled` 的 `ParityBatch4.test` 用例尚未在模拟器上运行；
    - （3）与标签 1.101.2 的差异以及 Node 测试 `CYLAnimatedItemPlayer.test.mjs`，没有模拟器运行；
    - （4）与标签 1.101.2 的差异以及 Node 测试 `CYLAnimatedItemControllerLink.test.mjs`（它用桩控制器测试条目的 link，而不是真实的控制器或视图：`a late teardown of the first item does not detach a second item that attached the same controller`、`the controller the closures were installed on is detached, not the one the item holds at teardown`、`only the members another item replaced are kept, and the readout stays with the owner of the restart closure`）与 `CYLAnimatedItemReadout.test.mjs`（它读取 `CYLAnimatedItemView.ets` 的源码文本，检查 link 的调用位置与 detach 的顺序：`the item installs its closures through the link and detaches through it after the didStop event (the behaviour is in CYLAnimatedItemControllerLink.test.mjs)`），没有模拟器用例断言它。
  - `shouldBeginDrag` 与 `onItemDragEndWithCancel` 是新增的，所以（2）中对已发布用户只有 `isDragEnabled` 的规则变化。

### Changed: HarmonyOS `countdownRemainingSeconds` is read from the clock, as iOS / 变更：鸿蒙 `countdownRemainingSeconds` 与 iOS 一样按时钟读取

- **[EN]** `CYLAnimatedItemController.countdownRemainingSeconds` is computed on each read; before, it was the value stored at the last change, which could be late by a timer tick. The getter is not in the tag 1.101.2. Not run on an emulator yet.
- **[CN]** `CYLAnimatedItemController.countdownRemainingSeconds` 在每次读取时计算；此前是上一次变化时保存的值，最多滞后一个定时器周期。该 getter 不在标签 1.101.2 中。尚未在模拟器上运行。

### Changed: HarmonyOS `CYLAnimatedItemView` content insets, accessory size and the badge of a hidden icon, as iOS / 变更：鸿蒙 `CYLAnimatedItemView` 的内容内边距、附件尺寸与隐藏图标的角标和 iOS 一致

None of these members is in the tag 1.101.2, so released items look as before. Not run on an emulator yet. / 这些成员都不在标签 1.101.2 中，因此已发布的条目外观不变。尚未在模拟器上运行。

- **[EN]** `contentInsetTop` / `Bottom` / `Left` / `Right` are not set by default. With any one set (0 included) the four of them are the whole margin, as iOS `contentInsets`: the fixed padding (4; countdown 8 and 12) and the minimum height of 44 vp no longer apply. Before, the insets were added to the fixed padding and the item was at least 44 vp high. To keep the old margins set all four sides, each to its old value (0 where none was set) plus 4 (countdown: plus 8 top and bottom, plus 12 left and right; `isBare`: plus 0). An item that rested on the 44 vp minimum is lower now: raise its top and bottom insets to get 44 again.
- **[CN]** `contentInsetTop` / `Bottom` / `Left` / `Right` 默认不设置。设置任一个（包括 0）后，这四个内边距就是全部边距，与 iOS 的 `contentInsets` 一致：固定内边距（4；倒计时 8 与 12）和 44 vp 的最小高度不再生效。此前内边距叠加在固定内边距上，并且条目高度至少为 44 vp。要保持原来的边距，请把四边都设置为原值（未设置的按 0）加 4（倒计时上下加 8、左右加 12；`isBare` 加 0）。原先停在 44 vp 最小高度的条目现在会变低：需要 44 vp 时请再加大上下内边距。
- **[EN]** On a bare icon the insets add to the item's size instead of taking room from the icon.
- **[CN]** 纯图标条目上的内边距使条目变大，而不是从图标中扣除空间。
- **[EN]** `accessoryWidth` / `accessoryHeight` default to 18 and are used as given: 0 draws no picture and, for the width, drops `spacing` (before, 0 meant 18). The 44 x 44 vp accessory box stays for sides above 0 (changed again on 2026-12-24 for a picture accessory, see the first section of "Unreleased"); with a side of 0 the accessory takes no taps and, for the width, no room.
- **[CN]** `accessoryWidth` / `accessoryHeight` 默认为 18 并按给定值使用：0 不绘制图片，宽度为 0 时还去掉 `spacing`（此前 0 表示 18）。边长大于 0 时 44 x 44 vp 的附件框保留（图片附件在 2026-12-24 再次改变，见 “Unreleased” 的第一节）；有一边为 0 时附件不接收点击，宽度为 0 时也不占宽度。
- **[EN]** `iconHidden` also hides the badge of an item that has a title and no icon.
- **[CN]** `iconHidden` 还隐藏有标题而无图标的条目的角标。

### Changed: HarmonyOS `CYLAnimatedItemView` drag and the other gestures, as iOS / 变更：鸿蒙 `CYLAnimatedItemView` 的拖动与其他手势和 iOS 一致

- **[EN]** Only for items with `isDragEnabled` true (false by default); not run on an emulator yet. `onItemTap`, `onAccessoryTap` and `onItemLongPress` are in the tag 1.101.2.
  - A touch whose drag began no longer reports `onItemTap`, nor `onAccessoryTap` when it started on the accessory.
  - No long press is reported for a touch whose drag began, and after `onItemLongPress` was called the same touch begins no drag.
  - A mouse wheel or touchpad scroll over the item begins no drag.
  - A drag that begins ends the pressed look (`itemHighlightedBackgroundColor`).
  - `dragMovesView` (not in 1.101.2): the item springs back in 200 ms with ease-in-out (was 250 ms ease-out), and the property is read on every move and at the end, so switching it during a drag takes effect.
- **[CN]** 只影响 `isDragEnabled` 为 true 的条目（默认 false）；尚未在模拟器上运行。`onItemTap`、`onAccessoryTap` 与 `onItemLongPress` 在 1.101.2 的标签中已存在。
  - 已开始拖动的触摸不再上报 `onItemTap`；从附件开始的拖动也不再上报 `onAccessoryTap`。
  - 已开始拖动的触摸不上报长按；调用过 `onItemLongPress` 之后，同一次触摸不开始拖动。
  - 在条目上滚动鼠标滚轮或触控板不开始拖动。
  - 开始的拖动会结束按下外观（`itemHighlightedBackgroundColor`）。
  - `dragMovesView`（不在 1.101.2 中）：条目以 200 ms ease-in-out 回弹（此前为 250 ms ease-out），该属性在每次移动和结束时读取，因此拖动中切换会生效。

### Changed: HarmonyOS `CYLAnimatedItemView` stop, last frame and `animationReady`, as iOS / 变更：鸿蒙 `CYLAnimatedItemView` 的停止、最后一帧与 `animationReady` 和 iOS 一致

- **[EN]** `stopAnimation()`, `showAnimationLastFrame()` and the controller's `animationReady` are not in the tag 1.101.2; not run on an emulator yet.
  - The two calls also move a host-driven player (`drivesAnimationPlayback: false`): stop on the first frame, last frame on the last.
  - A call made before the controller's first item is on screen, or before the item's player is ready, is kept and applied; a call after the item was torn down is not kept. A restart or a new selection ends it.
  - Turning `animationLoops` on, or `showsLastFrameWhenSelected` off, no longer starts a stopped item again.
  - `stopAnimation()` posts `cyl.animation.didStop` once when the item was playing.
  - `animationReady` is true as soon as an engine view can be made for the file, also while it loads; false for a missing rawfile and after a failure.
- **[CN]** `stopAnimation()`、`showAnimationLastFrame()` 与控制器的 `animationReady` 不在 1.101.2 标签中；尚未在模拟器上运行。
  - 这两个调用现在也移动宿主驱动的播放器（`drivesAnimationPlayback: false`）：停止停在第一帧，最后一帧停在末帧。
  - 控制器的第一个条目上屏之前，或条目的播放器就绪之前的调用会被保留并应用；条目被拆除之后的调用不保留。重播或新的选中状态使其结束。
  - 开启 `animationLoops` 或关闭 `showsLastFrameWhenSelected` 不再让已停住的条目重新开始。
  - 条目正在播放时 `stopAnimation()` 发出一次 `cyl.animation.didStop`。
  - 只要能为该文件创建引擎视图，`animationReady` 就为 true，加载中也是；rawfile 缺失时与失败之后为 false。

### New: HarmonyOS CYLAnimatedItemView batches 2 to 5 / 新增：HarmonyOS CYLAnimatedItemView 第 2 至 5 批

- **[EN]** HarmonyOS `CYLAnimatedItemView` (`cylanimateditem`), parity batches 2 to 5. This lists the additions of these batches; it is not the complete difference to the tag 1.101.2 (`pauseAnimation()` and `resumeAnimation()` on `CYLAnimatedItemController` are not in that tag either, they are on master since commit `34abb8eca`). New members that are not in the tag 1.101.2 (checked with `git grep` at that tag; for `animationFailed` the grep finds only the internal `@State` of that name in the view, so only the controller getter is new): props `alignment` (`CYLAnimatedItemAlignment.Center` or `.Leading`), `contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight`, `accessoryWidth` / `accessoryHeight`, `iconHidden` and `dragMovesView`; callbacks `shouldBeginDrag` (return `true` to let a drag begin) and `onItemDragEndWithCancel(dx, dy, cancelled)`; on `CYLAnimatedItemController` the methods `stopAnimation()` and `showAnimationLastFrame()` and the read-only getters `animationReady`, `animationFailed`, `animationRestartCount`, `countdownState` and `countdownRemainingSeconds` (the getters of batch 2 were merged earlier as PR 884); the optional fields `holdToken` / `holdProgress` of the exported interface `CYLAnimatedItemPlayback` and the fields of the same names of the exported class `CYLAnimatedItemEngineState`; and the package exports `CYLAnimatedItemAlignment`, `CYLAnimatedItemAlignmentValue` and `CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE` (18 vp). Ranges, invalid values, differences from iOS and the status of each member are in `CrossPlatform/harmonyos-cyltabbar/cylanimateditem/README.md` and in rows B38 to B42 of docs/Animated-Item.md; the behaviour changes of released members are in the entries "Breaking: HarmonyOS `CYLAnimatedItemView` vertical width and drag callbacks" and "Changed: HarmonyOS `CYLAnimatedItemView` drag and the other gestures, as iOS" above.
- **[CN]** HarmonyOS `CYLAnimatedItemView`（`cylanimateditem`），鸿蒙对齐第 2 至 5 批。本条列出这几批的新增内容，不是与标签 1.101.2 的完整差异（`CYLAnimatedItemController` 的 `pauseAnimation()` 与 `resumeAnimation()` 在该标签中同样不存在，它们自提交 `34abb8eca` 起已在 master 上）。标签 1.101.2 中不存在的新成员（在该标签上用 `git grep` 核对；对 `animationFailed`，grep 只找到视图内部同名的 `@State`，所以只有控制器的 getter 是新增的）：属性 `alignment`（`CYLAnimatedItemAlignment.Center` 或 `.Leading`）、`contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight`、`accessoryWidth` / `accessoryHeight`、`iconHidden` 与 `dragMovesView`；回调 `shouldBeginDrag`（返回 `true` 才开始拖动）与 `onItemDragEndWithCancel(dx, dy, cancelled)`；`CYLAnimatedItemController` 上的方法 `stopAnimation()` 与 `showAnimationLastFrame()`，以及只读 getter `animationReady`、`animationFailed`、`animationRestartCount`、`countdownState` 与 `countdownRemainingSeconds`（第 2 批的 getter 已更早作为 PR 884 合并）；导出接口 `CYLAnimatedItemPlayback` 的可选字段 `holdToken` / `holdProgress`，以及导出类 `CYLAnimatedItemEngineState` 的同名字段；以及包导出的 `CYLAnimatedItemAlignment`、`CYLAnimatedItemAlignmentValue` 与 `CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE`（18 vp）。取值范围、无效值、与 iOS 的差异以及每个成员的状态见 `CrossPlatform/harmonyos-cyltabbar/cylanimateditem/README.md` 与 docs/Animated-Item.md 的 B38 至 B42 行；已发布成员的行为变更见上面的“破坏性变更：HarmonyOS `CYLAnimatedItemView` 垂直条目宽度与拖动回调”与“变更：鸿蒙 `CYLAnimatedItemView` 的拖动与其他手势和 iOS 一致”两个条目。

### New dependency: CYLDeallocBlockExecutor / 新依赖：CYLDeallocBlockExecutor

- **[EN]** The iOS core depends on [CYLDeallocBlockExecutor](https://github.com/ChenYilong/CYLDeallocBlockExecutor) 1.4 (CocoaPods Core subspec, Swift Package Manager, and the Xcode framework target that builds the Carthage XCFramework, linked statically). The one-time layout block (`viewDidLayoutSubviewsBlock`, `-setViewDidLayoutSubViewsBlockInvokeOnce:block:`, `-cyl_rearmViewDidLayoutSubviewsBlockInvokeOnce`) is kept by it under the key `cyl.core.layoutBlock`; its behavior and selectors are unchanged. The first CYLTabBarController that lays out installs the library's UIViewController lifecycle hooks (once per app). Details: docs/Lifecycle-Library.md.
- **[CN]** iOS 核心依赖 [CYLDeallocBlockExecutor](https://github.com/ChenYilong/CYLDeallocBlockExecutor) 1.4（CocoaPods Core 子库、Swift Package Manager，以及构建 Carthage XCFramework 的 Xcode framework target，静态链接）。只执行一次的布局 block（`viewDidLayoutSubviewsBlock`、`-setViewDidLayoutSubViewsBlockInvokeOnce:block:`、`-cyl_rearmViewDidLayoutSubviewsBlockInvokeOnce`）由它以 key `cyl.core.layoutBlock` 保存；行为与 selector 不变。第一个完成布局的 CYLTabBarController 会安装该库的 UIViewController 生命周期 hook（每个 App 一次）。详见 docs/Lifecycle-Library.md。
- **TODO:** 1.4.0 is not published yet; until then the Podfiles, `Package.swift` and the Xcode project pin the commit `b768b47` of the branch `feat/lifecycle-callbacks`. / 1.4.0 尚未发布；发布前各 Podfile、`Package.swift` 与 Xcode 工程指定分支 `feat/lifecycle-callbacks`。

### Breaking: the minimum iOS version is 15.0 / 最低 iOS 版本提高到 15.0

- **[EN]** `CYLTabBarController.podspec`, `CYLAnimatedItem.podspec` and `Package.swift` now require iOS 15.0 (they were iOS 12.0, with the LottieSwift and FlatDesign subspecs at 13.0 and Rive at 14.0). Apps that support iOS 12 to 14 stay on the previous release. The Example projects and their Podfiles are at 15.0 too. Reason: the Swift migration (docs/Swift-Migration.md) uses iOS 13+ UIKit types (`UITabBarItemAppearance`, `UITabBarItemStateAppearance`) without availability guards, which broke builds at deployment target 12.0 (CYLTableViewPlaceHolder's "iOS 12 runtime" job); current Xcode cannot build below iOS 15 anyway.
- **[CN]** `CYLTabBarController.podspec`、`CYLAnimatedItem.podspec` 与 `Package.swift` 现在要求 iOS 15.0（此前为 iOS 12.0，LottieSwift 与 FlatDesign 子库为 13.0，Rive 为 14.0）。仍支持 iOS 12 到 14 的 App 请继续使用上一个版本。Example 工程及其 Podfile 同样为 15.0。原因：Swift 迁移（docs/Swift-Migration.md）使用了 iOS 13+ 的 UIKit 类型（`UITabBarItemAppearance`、`UITabBarItemStateAppearance`）且没有可用性判断，导致以部署目标 12.0 构建失败（CYLTableViewPlaceHolder 的「iOS 12 runtime」任务）；当前 Xcode 本来也无法构建 iOS 15 以下。
- **TODO:** the podspec `version` is not bumped here; the maintainer picks the release number. Dead `#available(iOS 13...)` branches are removed in a separate cleanup step. / podspec 的 `version` 在这里没有修改，由维护者决定发布版本号；失效的 `#available(iOS 13...)` 分支在单独的清理步骤中移除。
