# cylanimateditem

[EN] The animated icon + title component of CYLTabBarController for HarmonyOS NEXT (`CYLAnimatedItemView`,
`CYLAnimatedItemStackView`, `CYLAnimatedItemEngines`). It depends on `cyl-utils` (which brings the lifecycle library `cyldeallocblockexecutor`, teardown blocks) and on `cyl-badge`, and on no animation library.
Guide: [docs/Animated-Item.md](../../../docs/Animated-Item.md) in CYLTabBarController. To play `.riv` files in it with one shared
Rive view and a working Loop, add the sibling module [cylanimateditemrive](../cylanimateditemrive/README.md).
[CN] 鸿蒙版（HarmonyOS NEXT）CYLTabBarController 的动效图标 + 标题组件（`CYLAnimatedItemView`、
`CYLAnimatedItemStackView`、`CYLAnimatedItemEngines`）。它依赖 `cyl-utils`（带来生命周期库 `cyldeallocblockexecutor`，销毁块）与 `cyl-badge`，不依赖任何动画库。
指南：CYLTabBarController 中的 [docs/Animated-Item.md](../../../docs/Animated-Item.md)。要在其中用一个共享的
Rive 视图并让 Loop 正常工作地播放 `.riv` 文件，请添加同级模块 [cylanimateditemrive](../cylanimateditemrive/README.md)。

## Engine views (no `animationBuilder` needed)

[EN] The component carries the engine views, so an app no longer writes its own players. Register the engines once (for
example in `EntryAbility.onCreate`); every `CYLAnimatedItemView` without an `animationBuilder` then plays files of those
types by its selection and playback (selected: once from the start; unselected: progress 0; `animationRestartToken` /
`controller.restartAnimation()`: again; `animationSpeed`, `animationLoops` at once; `onAnimationEnd`).
`controller.pauseAnimation()` holds one item's animation on its frame and `controller.resumeAnimation()` continues it (iOS
`CYLAnimatedItemView.pauseAnimation()` / `resumeAnimation()`; events `cyl.animation.didPause` / `cyl.animation.didResume`). This pause
is the host's own: the end of a user scroll does not resume it, and `restartAnimation()` ends it.
`onAnimationEnd` comes from the engine view's player (`onEnded`); one exception: the GIF last-resort path (`CYLAnimatedItemGIF.ets`), an ArkUI `Image` of a cache copy that is used when ImageKit cannot decode the file, reports no end.
[CN] 组件自带引擎视图，App 不再编写自己的播放器。注册一次引擎（例如在 `EntryAbility.onCreate` 中）后，所有未传入 `animationBuilder` 的
`CYLAnimatedItemView` 都按其选中状态与播放设置播放这些类型的文件（选中：从头播放一次；未选中：进度 0；`animationRestartToken` /
`controller.restartAnimation()`：重新播放；`animationSpeed`、`animationLoops` 立即生效；`onAnimationEnd`）。
`controller.pauseAnimation()` 让单个条目的动画停在当前帧，`controller.resumeAnimation()` 继续播放（对应 iOS 的
`CYLAnimatedItemView.pauseAnimation()` / `resumeAnimation()`；事件 `cyl.animation.didPause` / `cyl.animation.didResume`）。这是宿主自己的暂停：
用户滚动结束不会恢复它，`restartAnimation()` 会结束它。
`onAnimationEnd` 来自引擎视图播放器的 `onEnded`；一个例外：GIF 的最后手段路径（`CYLAnimatedItemGIF.ets`，ImageKit 无法解码文件时使用的、绘制缓存副本的 ArkUI `Image`）不报告结束。

| Type | Where | Register |
|:---|:---|:---|
| GIF | this module (ImageKit, no library; a frame of 10 ms or less shows for 100 ms, as browsers and the iOS / Android engines do) | `CYLAnimatedItemGIF.register()` |
| SVGA | this module (pure TypeScript decoder and renderer, `svga/`) | `CYLAnimatedItemSVGA.register()` |
| Lottie | module `cylanimateditem_lottie` (`@ohos/lottie` ^2.0.38) | `CYLAnimatedItemLottie.register()` |
| PAG | module `cylanimateditem_pag` (`@tencent/libpag` ^4.4.31; an app on another version can pin one with ohpm `overrides`) | `CYLAnimatedItemPAG.register()` |
| Rive | module `cylanimateditem_rive` (`@ohos/rive` 1.0.4) | `CYLAnimatedItemRive.register()` |

Used by: cyltabbar (Lottie and SVGA tabs through the engine views; `CYLRiveIcon` and `svga/` delegate to the modules),
CollectionViewClassifyMenu (every tag icon; no players of its own), CYLTableViewPlaceHolder and CYLSearchViewController
(switching).

- A host that drives playback itself (resting progress, Play all) sets `drivesAnimationPlayback: false` and gets the
  player in `onAnimationPlayer`: `CYLAnimatedItemPlayer` (`play()`, `stopAtProgress(p)`, `speed`, `loops`,
  `supportsSpeed` / `supportsLoops` / `supportsProgress`, `isPlaying`, `progress`, `onEnded`, `supportsColors` /
  `applyColors(colors)`).
- Writing an engine: a `@Component` that gets `state: CYLAnimatedItemEngineState` (the parsed
  `CYLAnimatedItemSource` with its `#` options, the size, the playback, the callbacks), makes a player (subclass
  `CYLAnimatedItemPlayer`, or `CYLAnimatedItemTimedPlayer` for an engine without speed), and calls
  `CYLAnimatedItemEngineBinding.ready(state, player)` / `failed(state)` / `update(state)` /
  `release()`, listening with `state.listen(...)` in `aboutToAppear` (and calling the returned function in `aboutToDisappear`); then `CYLAnimatedItemEngineViews.register(type, wrapBuilder(globalBuilder))`. `CYLAnimatedItemGIF.ets` is
  the smallest example.
- Engine views are created one at a time, 50 ms apart (a screen full of animated items froze while decoding all of them
  at once: CollectionViewClassifyMenu Z5).
- Tests: `node --test test/*.test.mjs` (`CYLAnimatedItemSource`, `CYLAnimatedItemPlayer`, GIF timing).
- SVGA: `CYLAnimatedItemSVGA.register()` (in this module: `svga/` decoder and renderer, a timed player). Rive: the
  `cylanimateditem_rive` module, `CYLAnimatedItemRive.register()`; cyltabbar's `CYLRiveIcon` is a thin wrapper over its
  `CYLAnimatedItemRiveView`. Checked on the x86_64 emulator with the debug engine kit (2026-11-22, own run, not independent, session not recorded):
  ![Rive tabs on cylanimateditem_rive](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-x86-64-rive-tabs-on-cylanimateditem-rive.png)
- The SVGA decoder is plain TypeScript (`svga/CYLInflate.ts`, `svga/CYLSVGADecoder.ts`), tested with Node
  (`test/CYLAnimatedItemSVGADecoder.test.mjs`). SVGA tabs on the x86_64 emulator (2026-11-22, own run, not independent, session not recorded):
  ![SVGA tabs on the pure TypeScript decoder](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-x86-64-svga-tabs-on-pure-ts-decoder.png)

## 控制器读数、布局属性、拖动与停止（鸿蒙对齐第 2 至 5 批） / Controller readout, layout props, drag and stop (HarmonyOS parity batches 2 to 5)

[EN] Batch 2: a parent reads an item through its `CYLAnimatedItemController`: `animationReady`, `countdownState` (0 idle, 1 running,
2 finished) and `countdownRemainingSeconds` (iOS `animationReady`, `countdownState`, `countdownRemainingSeconds`), plus `animationFailed`
(iOS reports it as the event `onAnimationFailed`; this item has no such event) and `animationRestartCount` (iOS: the read-only counter
`animationRestartToken`; here it restarts at 0 for each new file). The values are snapshots, except `countdownRemainingSeconds`, which is computed from the clock on each read, as iOS (ran in `ohosTest` on `7dab8bf71`): read them in `onAnimationEnd`,
`onResourceMissing` (after an engine failure `animationFailed` is true; when no engine plays the file the callback fires but `animationFailed` stays false: the type has no registered engine, the type is unknown, or the engine's native library is not built for this device, for example Rive or PAG on the x86_64 emulator without the debug engine kit), `onCountdownStart` / `onCountdownTick` / `onCountdownFinish` or a tap handler, not in `onAnimationPlayer`,
which can run before the file is loaded (`animationReady` is true as soon as an engine view can be made for the file, as iOS, also while a remote file loads; false for a missing rawfile and after a failure; ran in `ohosTest` on `7dab8bf71`); use one controller per item (two items that share one share the readout, the last writer wins); the item wires the controller once, in `aboutToAppear`, and resets it then, so a controller replaced at runtime keeps its idle readout. At teardown (`aboutToDisappear`) the item's `CYLAnimatedItemControllerLink` (internal, `Index.ets` does not export it; plain TypeScript, `CYLAnimatedItemControllerLink.ts`) acts on the controller the item's seven closures were installed on in `aboutToAppear`, not on the `controller` prop at that time, which may be another one: it gives each of that controller's seven members (restart, hold, pause, resume, start countdown, reset countdown, refresh countdown) a shared empty closure where the controller still holds this item's closure, and, only where it still holds this item's restart closure, resets the readout to idle (`animationReady` and `animationFailed` false; `animationRestartCount`, `countdownState` and `countdownRemainingSeconds` 0); a Node test with a stub controller (`CYLAnimatedItemControllerLink.test.mjs`) checks the attach, the detach, a late teardown of the first of two items that attached the same controller, a controller other than the one the item holds at teardown, and each member on its own; for the teardown, `CYLAnimatedItemReadout.test.mjs` reads the source text of `CYLAnimatedItemView.ets` and matches only the two attach calls through the link, `cylDetachController` calling `detach()` and the detach coming after the `cyl.animation.didStop` event (another case of it matches that the controller class implements the link's target, that each default closure is the matching empty one and that the link is a per-item field); no ohosTest case asserts the teardown. The item writes the internal field `cylReadout`: an app reads only the five getters. Batch 3, props of `CYLAnimatedItemView`: `alignment` (typed `CYLAnimatedItemAlignmentValue`, 0 or 1: `CYLAnimatedItemAlignment.Center` or `.Leading`; on the vertical axis an item that is neither a bare icon nor `sizesToContent` fills its parent's width (see the behaviour change below), and Leading keeps the group vertically centred and moves it to the leading edge),
`contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight` (vp, not set by default: with none set an item that is not `isBare` has its fixed padding (4; countdown 8 top and bottom, 12 left and right) and a height of at least 44 (`isBare`: no padding and no minimum), and with any one set, 0 included, the four insets are the whole margin, unset ones 0, with no minimum height, as iOS; a height the host sets with `.height()` goes to ArkUI's container around the item and does not reach a horizontal item (read from the ArkUI pages, not run), so its background and touch area are as high as the content plus the top and bottom insets, while on iOS they fill the host's height: with left and right insets only, set `contentInsetTop` / `contentInsetBottom` too to reach 44 vp; on a bare icon they add to the icon's size; this rule passed in `ohosTest` on `7dab8bf71`; a negative, NaN or infinite value counts as 0, iOS `UIEdgeInsets` does not clamp; the physical left and right edges, as the iOS `contentInsets`, renamed from `contentInsetLeading` / `contentInsetTrailing`, which were in no release tag), `accessoryWidth` / `accessoryHeight`
(vp, default 18; 0 draws no picture and takes no taps, as iOS, and for the width takes no room and drops `spacing`, as the size iOS measures (its `layoutContent` still reserves the spacing); a negative value counts as 0, NaN or infinite as 18; this rule passed in `ohosTest` on `7dab8bf71`; the box of a picture accessory, and so its tap area, is that size, as iOS, and a text accessory keeps at least 44 x 44; a `Leading` or `Trailing` accessory sits at the left or right edge of the item on both axes, and `TopTrailing` is centred on the icon's top trailing corner and adds no size, as iOS; ran in `ohosTest` on `7dab8bf71`), `iconHidden` (hides the icon but keeps its size and place; it also hides the badge of an item that has a title and no icon, as iOS, ran in `ohosTest` on `7dab8bf71`; the icon group has the id `<itemId>-icon`; a host `Text` that the demo page stacks at the icon's rect lies in its item within 2 vp of where the shown twin's icon group lies in its item and reads `H` and a number: the `ParityBatch3.test` case whose title begins 'iconHidden: a host view stacked', Windows own run, not independent; the `Text` has an `onClick` that counts its clicks; the same case now also clicks it and expects the item to report no tap, which passed in `ohosTest` on `7dab8bf71`), `dragMovesView` (needs `isDragEnabled`: with `isDragEnabled` false no drag begins, the start, move, end and end-with-cancel callbacks are not called and the title does not move during the swipe, a `ParityBatch4.test` case, ran in `ohosTest` on `7dab8bf71` in this form; the item springs back in 200 ms with ease-in-out, and the property is read on every move and at the end, as iOS); `alignment` Leading follows the layout direction while the content insets are physical edges; no right-to-left run of `alignment` or of the content insets exists (the Arabic right-to-left frame of the gallery on `98b2290ca`, the tree the run was made on, [harmonyos-893-i-gallery-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-i-gallery-98b2290ca.png), shows the tab bar mirrored; the gallery sets neither). Batch 4: `shouldBeginDrag` (return `true` to let a drag begin; false, a throwing callback or any other answer vetoes it; it is asked before the pan is recognised, as iOS asks, so a swipe that starts on an item whose drag is off or vetoed stays with a parent `Scroll` or `List`; the `ParityBatch4.test` cases for such a vertical swipe passed in `ohosTest` on `7dab8bf71`) and
`onItemDragEndWithCancel(dx, dy, cancelled)`; `onItemDragEnd` stays. `ParityBatch4.test` drives the veto on the emulator (Windows own run, not independent): an item without a veto, a veto that answers true, one that answers false and one that throws; the true and the false veto get two drags each and are asked once per drag, a vetoed drag grows none of the start, move, end and end-with-cancel counts, and after the throwing veto a drag of an item without a veto still begins and ends. The drag callbacks are reported only for a drag that began (`isDragEnabled` true and not vetoed, both asked before the pan is recognised); `isDragEnabled` turned false during a drag ends it at once with `onItemDragEndWithCancel` and `cancelled` true, and a moved item springs back; a touch whose drag began reports no tap, on the item or on its accessory; no long press is reported for a touch whose drag began, and after a handled long press the same touch begins no drag; a mouse wheel or touchpad scroll begins no drag; a drag that begins, and a long press that is reported, end the pressed look; without `onItemLongPress` there is no long press, so a slow press is a tap, as iOS (the gestures ran in `ohosTest` on `7dab8bf71`; no emulator case checks the pressed look); `onItemDragEnd` is not called for a cancelled drag, use `onItemDragEndWithCancel`. Cancelled drag: the `ParityBatch4.test` case that turns `isDragEnabled` false during a drag drives one cancelled end (ran in `ohosTest` on `7dab8bf71`); no ohosTest covers a drag cancelled by the system (no case presses HOME or another system key during a drag; Windows states that the UI driver of the ohosTest has a swipe and a drag but no cancel and that pressing HOME in the suite would put the test app in the background, so the spring-back after a system cancel runs only in the code of `onActionCancel`; `CYLAnimatedItemDragState.end(true, …)` is tested on Node, and a Node test reads the source text of the item for `onActionCancel` springing back and then reporting `cancelled` true); one run outside the suite on `98b2290ca`, the tree the run was made on (x86_64 emulator, HarmonyOS 6.0.1 API 21; Windows own run, not independent) pressed HOME with the finger down on the item of the batch 4 page whose `shouldBeginDrag` answers true, and its screenshot ([harmonyos-893-f-cancelled-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-f-cancelled-98b2290ca.png)) shows the page's counters asked 1, starts 1, moves 81, ends 0, endsWithCancel 1, touches 0, cancelled true, lastDx 24, lastDy 7 (the page rounds the translation to whole vp): `onItemDragEndWithCancel` was called once with `cancelled` true and a translation of 24 and 7, and `onItemDragEnd` was not called; that these two values are the last translation the item saw rests on the code (`CYLAnimatedItemDragState.reportsMove` and `end`) and on the Node test `CYLAnimatedItemDragState.test.mjs`, not on the frame; the frame does not show the spring-back, which stays unverified, and no test repeats the run. Batch 5: in the default engine view with `drivesAnimationPlayback` true (the default),
`controller.stopAnimation()` stops on `animationRestingProgress` and `controller.showAnimationLastFrame()` on progress 1 (iOS
`stopAnimation()` / `showAnimationLastFrame()`); a host-driven player (`drivesAnimationPlayback: false`) stops on its first or last frame, as iOS, and an own
`animationBuilder` follows both calls when it registers `context.setHoldHandler` (without it, it does not move); a call made before the item is on screen or before its player is ready is kept (before any attach: for the first item that attaches), a restart or a new selection ends it, `animationLoops` turned on or `showsLastFrameWhenSelected` turned off does not start a stopped item again, `stopAnimation()` posts `cyl.animation.didStop` once when the item was playing (these rules passed in `ohosTest` on `7dab8bf71`); an animated still `image` keeps playing, which iOS stops; after a play-once pass (`animationLoops` off, `showsImageWhenAnimationEnds` on) has ended on the still image, either call shows the animation again in each attached case, because the hold closure sets `cylShowsImageAfterEnd` to false (in the default engine view the animation is then held at the resting progress or at progress 1: two `ParityBatch5.test` cases, a Lottie item, Windows own run, not independent, assert after each call only that the still image is hidden, opacity at most 0.01 in the component tree of the test window, without a screenshot and without reading the progress; two screenshots of the third item of the batch 5 page on `98b2290ca`, the tree the run was made on (x86_64 emulator; Windows own run, not independent, outside the suite) show the result: after the pass ended the still house image, after `stopAnimation()` the animation's shop icon in grey ([harmonyos-893-a-stop-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-a-stop-98b2290ca.png), `onAnimationEnd` calls 2) and after `showAnimationLastFrame()` the shop icon in green ([harmonyos-893-b-last-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-b-last-98b2290ca.png), calls 3); the frames do not tell the progress; the `ParityBatch5.test` cases with `drivesAnimationPlayback: false` and with an own `animationBuilder` passed in `ohosTest` on `7dab8bf71`); Lottie, PAG and SVGA stop at the progress, a GIF stops on its first frame and shows its last frame for `showAnimationLastFrame()`, and Rive has no progress (every value, 1 included, runs `view.stop()` when the `ANIMATION` option is set and otherwise turns the state off); the progress that stops a player is clamped to 0...1 in the playback driver (NaN counts as 0, +Infinity as 1; checked on Node only);
`restartAnimation()` plays again. Demo pages of the `entry` app: the content of the per-batch pages `pages/ParityBatch2` to `pages/ParityBatch5` (`demo/ParityBatchNContent`) is what the ohosTest cases drive, through the fixture pages `testability/pages/ParityBatchN` of the ohosTest HAP; the combined page `pages/ParityBatch2to5` (ids `cyl-all-p2-…` to `cyl-all-p5-…`) is driven by hand only; two screenshots on `98b2290ca`, the tree the run was made on (x86_64 emulator; Windows own run, not independent) show it: the countdown of its batch 2 section finished with the readout 'state 2, left 0' ([harmonyos-893-c-countdown-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-c-countdown-98b2290ca.png)), and the top and the end of the page ([harmonyos-893-e-combined-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-e-combined-98b2290ca.png)). Details, evidence and limits: rows B38 to B42 of [docs/Animated-Item.md](../../../docs/Animated-Item.md) (B42 for the demo pages).
[CN] 第 2 批：父组件通过条目的 `CYLAnimatedItemController` 读取状态：`animationReady`、`countdownState`（0 待机，1 运行中，2 已结束）和
`countdownRemainingSeconds`（对应 iOS 的同名属性；只要能为该文件创建引擎视图，`animationReady` 就为 true，远程文件仍在加载时也是，与 iOS 一致；rawfile 缺失时与失败之后为 false；已随 `7dab8bf71` 的 `ohosTest` 运行），另有 `animationFailed`（iOS 以事件 `onAnimationFailed` 报告，本条目没有该事件）与 `animationRestartCount`（iOS 为只读计数
`animationRestartToken`；这里每个新文件从 0 重新计数）。这些值是快照，只有 `countdownRemainingSeconds` 与 iOS 一样在每次读取时按时钟计算（已随 `7dab8bf71` 的 `ohosTest` 运行）：请在 `onAnimationEnd`、`onResourceMissing`（引擎失败后 `animationFailed` 为 true；没有引擎能播放该文件时，回调会触发，但 `animationFailed` 保持 false：类型没有已注册的引擎、类型未知，或引擎的原生库没有为本设备构建，例如没有调试引擎包的 x86_64 模拟器上的 Rive 或 PAG）、
`onCountdownStart` / `onCountdownTick` / `onCountdownFinish` 或点击处理中读取，不要在 `onAnimationPlayer` 中读取（它可能在文件加载完成之前运行）；
每个条目使用一个控制器（两个条目共用一个控制器时共用读数，后写者生效）；条目在 `aboutToAppear` 中只关联并重置一次控制器，所以运行时替换的控制器保持待机读数。条目被拆除（`aboutToDisappear`）时，条目的 `CYLAnimatedItemControllerLink`（内部成员，`Index.ets` 没有导出它；纯 TypeScript，`CYLAnimatedItemControllerLink.ts`）作用于 `aboutToAppear` 中安装条目七个闭包的那个控制器，而不是此时的 `controller` prop（它可能已是另一个）：把该控制器七个成员（重播、停住、暂停、恢复、开始倒计时、重置倒计时、刷新倒计时）中仍是本条目闭包的各设为共用的空闭包，并且仅当它仍持有本条目的重播闭包时，把读数重置为待机（`animationReady` 与 `animationFailed` 为 false；`animationRestartCount`、`countdownState` 与 `countdownRemainingSeconds` 为 0）；使用桩控制器的 Node 测试（`CYLAnimatedItemControllerLink.test.mjs`）检查关联、取消关联、共用同一控制器的两个条目中第一个条目的迟到拆除、不是条目在拆除时持有的那个控制器的情形，以及每个成员单独的情形；就拆除而言，`CYLAnimatedItemReadout.test.mjs` 读取 `CYLAnimatedItemView.ets` 的源码文本，只匹配两处通过该 link 的关联调用、`cylDetachController` 调用 `detach()`，以及取消关联在 `cyl.animation.didStop` 事件之后（它的另一个用例匹配控制器类实现该 link 的目标接口、每个默认闭包是对应的空闭包、link 是每个条目一个的字段）；没有 ohosTest 用例断言拆除。条目写入内部字段 `cylReadout`，应用只读取这五个 getter。第 3 批，`CYLAnimatedItemView` 的属性：`alignment`（类型为 `CYLAnimatedItemAlignmentValue`，0 或 1：`CYLAnimatedItemAlignment.Center` 或 `.Leading`；垂直排列时，既不是裸图标也不是 `sizesToContent` 的条目占满父组件宽度（见下面的行为变更），Leading 保持内容组垂直居中并移到前缘）、
`contentInsetTop` / `contentInsetBottom` / `contentInsetLeft` / `contentInsetRight`（vp，默认不设置：一个都不设置时，非 `isBare` 条目使用固定内边距（4；倒计时上下 8、左右 12）且高度至少为 44（`isBare` 没有内边距，也没有最小高度）；设置任一个（包括 0）后这四个内边距就是全部边距，未设置的为 0，也没有最小高度，与 iOS 一致；宿主用 `.height()` 设置的高度作用于 ArkUI 包裹条目的容器，不会传到横排条目（读自 ArkUI 文档，未运行），所以其背景与触摸区域的高度是内容加上下内边距，而 iOS 会填满宿主高度：只设置左右内边距时，请同时设置 `contentInsetTop` / `contentInsetBottom` 以达到 44 vp；纯图标条目上它们加到图标尺寸之外；该规则已随 `7dab8bf71` 的 `ohosTest` 运行；负数、NaN 或无穷大按 0 处理，iOS 的 `UIEdgeInsets` 不做限制；物理的左右边，与 iOS 的 `contentInsets` 一致，由 `contentInsetLeading` / `contentInsetTrailing` 改名而来，后者不在任何发布标签中）、`accessoryWidth` / `accessoryHeight`（vp，默认 18；0 不绘制图片也不接收点击，与 iOS 一致；宽度为 0 时还不占宽度并去掉 `spacing`，与 iOS 测量的尺寸一致（其 `layoutContent` 仍会预留间距）；负数按 0，NaN 或无穷大按 18；该规则已随 `7dab8bf71` 的 `ohosTest` 运行；图片附件的框（即点击区域）就是该尺寸，与 iOS 一致，文字附件至少 44 x 44；`Leading` 或 `Trailing` 附件在两个轴向上都位于条目的左或右边缘，`TopTrailing` 居中于图标的尾部上角且不占尺寸，与 iOS 一致；已随 `7dab8bf71` 的 `ohosTest` 运行）、
`iconHidden`（隐藏图标但保留其大小与位置；它还隐藏有标题而无图标的条目的角标，与 iOS 一致，已随 `7dab8bf71` 的 `ohosTest` 运行；图标组的 id 为 `<itemId>-icon`；演示页叠放在图标矩形处的宿主 `Text` 在其条目内的位置与显示的孪生条目的图标组在其条目内的位置相差 2 vp 以内，显示 `H` 加一个数字：`ParityBatch3.test` 中标题以 'iconHidden: a host view stacked' 开头的用例，Windows 自己的运行，非独立；该 `Text` 有一个统计点击次数的 `onClick`；同一用例现在还点击它，并期望条目不上报点击，这一部分已随 `7dab8bf71` 的 `ohosTest` 运行）、`dragMovesView`（需要 `isDragEnabled`：`isDragEnabled` 为 false 时不开始拖动，开始、移动、结束与带取消标志的结束回调都不被调用，滑动期间标题不移动，这是 `ParityBatch4.test` 的一个用例，当前形式已随 `7dab8bf71` 的 `ohosTest` 运行；条目以 200 ms ease-in-out 回弹，该属性在每次移动和结束时读取，与 iOS 一致）；`alignment` 的 Leading 跟随布局方向，而内容边距是物理边；没有 `alignment` 或内容边距的从右到左运行记录（`98b2290ca`（运行所用的目录树） 上图库的阿拉伯语从右到左画面，[harmonyos-893-i-gallery-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-i-gallery-98b2290ca.png)，显示标签栏已镜像；图库两者都没有设置）。第 4 批：`shouldBeginDrag`（返回 `true` 才开始拖动；false、回调抛出异常或其他返回值都会否决；与 iOS 一致，在平移被识别之前询问，所以在拖动未启用或被否决的条目上开始的滑动仍留给父 `Scroll` 或 `List`；这类纵向滑动的 `ParityBatch4.test` 用例已随 `7dab8bf71` 的 `ohosTest` 运行）和
`onItemDragEndWithCancel(dx, dy, cancelled)`；`onItemDragEnd` 保留。`ParityBatch4.test` 在模拟器上驱动否决（Windows 自己的运行，非独立）：没有否决的条目、返回 true 的否决、返回 false 的否决和抛出异常的否决；返回 true 与返回 false 的否决各拖动两次，每次拖动否决被询问一次，被否决的拖动不会使开始、移动、结束与带取消标志的结束的计数增加，抛出异常的否决之后，对没有否决的条目的拖动仍会开始并结束。拖动回调只对已经开始的拖动上报（`isDragEnabled` 为 true 且未被否决，两者都在平移被识别之前询问）；拖动过程中 `isDragEnabled` 变为 false 会立即结束拖动：以 `cancelled` 为 true 调用 `onItemDragEndWithCancel`，移动过的条目回弹；已开始拖动的触摸不上报点击（条目与附件都是）；已开始拖动的触摸不上报长按，处理过长按之后同一次触摸不开始拖动；鼠标滚轮或触控板滚动不开始拖动；开始的拖动与已上报的长按会结束按下外观；未设置 `onItemLongPress` 时没有长按，慢速按下即为点击，与 iOS 一致（手势部分已随 `7dab8bf71` 的 `ohosTest` 运行；按下外观没有模拟器用例检查）；被取消的拖动不调用 `onItemDragEnd`，请使用 `onItemDragEndWithCancel`。被取消的拖动：`ParityBatch4.test` 中在拖动期间把 `isDragEnabled` 变为 false 的用例驱动其中一种取消的结束（已随 `7dab8bf71` 的 `ohosTest` 运行）；没有 ohosTest 覆盖被系统取消的拖动（没有用例在拖动期间按 HOME 或其他系统按键；Windows 表示 ohosTest 的 UI 驱动有 swipe 与 drag、没有取消，在套件中按 HOME 会使测试应用退到后台，所以系统取消之后的回弹只在 `onActionCancel` 的代码中执行；`CYLAnimatedItemDragState.end(true, …)` 在 Node 上测试，并有一个 Node 测试读取条目的源码文本，检查 `onActionCancel` 先回弹、再以 `cancelled` 为 true 上报）；在`98b2290ca`（运行所用的目录树） 上有一次套件之外的运行（x86_64 模拟器，HarmonyOS 6.0.1 API 21；Windows 自己的运行，非独立）：手指按下时按 HOME，对象是第 4 批页面上 `shouldBeginDrag` 返回 true 的条目，其截图（[harmonyos-893-f-cancelled-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-f-cancelled-98b2290ca.png)）显示页面的计数为 asked 1、starts 1、moves 81、ends 0、endsWithCancel 1、touches 0、cancelled true、lastDx 24、lastDy 7（页面把位移取整到整数 vp）：`onItemDragEndWithCancel` 被调用一次，`cancelled` 为 true，位移为 24 与 7，`onItemDragEnd` 没有被调用；这两个值就是条目看到的最后一次位移，这一点依据的是代码（`CYLAnimatedItemDragState.reportsMove` 与 `end`）和 Node 测试 `CYLAnimatedItemDragState.test.mjs`，而不是这一帧；该画面没有显示回弹，回弹仍未验证，也没有测试重复这次运行。第 5 批：在默认引擎视图且 `drivesAnimationPlayback` 为 true（默认）时，
`controller.stopAnimation()` 停在 `animationRestingProgress`，`controller.showAnimationLastFrame()` 停在进度 1（对应 iOS 的
`stopAnimation()` / `showAnimationLastFrame()`）。
停住的行为：宿主驱动的播放器停在第一帧或最后一帧，与 iOS 一致，自定义 `animationBuilder` 注册 `context.setHoldHandler` 后跟随这两个调用（未注册时不移动）；条目上屏之前或播放器就绪之前的调用会保留（在任何关联之前：留给第一个关联的条目），重播或新的选中状态使其结束，开启 `animationLoops` 或关闭 `showsLastFrameWhenSelected` 不会让已停住的条目重新开始，条目正在播放时 `stopAnimation()` 发出一次 `cyl.animation.didStop`（这些规则已随 `7dab8bf71` 的 `ohosTest` 运行）；动态静态 `image` 继续播放，而 iOS 会停止它；只播放一次（`animationLoops` 关闭、`showsImageWhenAnimationEnds` 开启）的一遍播放已在静态图片上结束后，在每种已附加的情况下两个调用都会让动画重新显示，因为停住闭包把 `cylShowsImageAfterEnd` 设为 false（默认引擎视图中动画随后停在静止进度或进度 1：`ParityBatch5.test` 的两个用例，Lottie 条目，Windows 自己的运行，非独立，在每次调用之后只断言静态图片被隐藏，即测试窗口组件树中的不透明度至多为 0.01，没有截图，也没有读取进度；`98b2290ca`（运行所用的目录树） 上第 5 批页面第三个条目的两张截图（x86_64 模拟器；Windows 自己的运行，非独立，在套件之外）显示了结果：播放结束后是静态的房子图片，调用 `stopAnimation()` 之后是动画的灰色商店图标（[harmonyos-893-a-stop-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-a-stop-98b2290ca.png)，`onAnimationEnd` 调用 2 次），调用 `showAnimationLastFrame()` 之后是绿色的商店图标（[harmonyos-893-b-last-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-b-last-98b2290ca.png)，调用 3 次）；这些画面看不出进度；`ParityBatch5.test` 中 `drivesAnimationPlayback: false` 与自己的 `animationBuilder` 的用例已随 `7dab8bf71` 的 `ohosTest` 运行）；Lottie、PAG 与 SVGA 停在该进度，GIF 停在第一帧、`showAnimationLastFrame()` 时显示最后一帧，Rive 没有进度（任何值，包括 1，在设置了 `ANIMATION` 选项时执行 `view.stop()`，否则关闭其状态）；停住播放器的进度在播放驱动中限制到 0...1（NaN 得 0，+Infinity 得 1；只在 Node 上检查）；`restartAnimation()` 重新播放。
`entry` 应用的演示页：按批次的页面 `pages/ParityBatch2` 至 `pages/ParityBatch5` 的内容（`demo/ParityBatchNContent`）由 ohosTest 用例通过 ohosTest HAP 中的夹具页 `testability/pages/ParityBatchN` 驱动；合并页 `pages/ParityBatch2to5`（id 为 `cyl-all-p2-…` 至 `cyl-all-p5-…`）只用手动驱动；`98b2290ca`（运行所用的目录树） 上有两张截图（x86_64 模拟器；Windows 自己的运行，非独立）：其第 2 批部分的倒计时已结束，读数为 'state 2, left 0'（[harmonyos-893-c-countdown-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-c-countdown-98b2290ca.png)），以及页面的顶部与末尾（[harmonyos-893-e-combined-98b2290ca.png](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/harmonyos-893-e-combined-98b2290ca.png)）。详情、证据与限制见 [docs/Animated-Item.md](../../../docs/Animated-Item.md) 的 B38 至 B42 行（演示页见 B42）。

**[EN]** Types and helpers added by HarmonyOS parity batches 2 to 5 (HarmonyOS only, no iOS counterpart): `CYLAnimatedItemAlignmentValue` (`0 | 1`, the type of `alignment`) is exported by the package and compiled into every build. `CYLAnimatedItemDragEnd` (`{ dx, dy, cancelled }`, the result of a finished drag) and `CYLAnimatedItemDragState.end(cancelled, dx, dy)` are internal (`Index.ets` does not export them): the item uses them to report a finished drag; `end()` returns `undefined` when no drag is active, reports the last translation seen for a cancelled end and the event translation for a normal one. They are unreleased. `end()` is unit-tested on Node; its normal-end path also runs in the ohosTest case `a drag with no veto begins, moves and ends with cancelled false` (Windows own run, not independent), and its cancelled path is in the `ParityBatch4.test` case that turns `isDragEnabled` off during a drag (ran in `ohosTest` on `7dab8bf71`). `Index.ets` also exports two more new symbols that, unlike the types above, have an iOS counterpart: `CYLAnimatedItemAlignment` (the class with the values `Center` = 0 and `Leading` = 1; the iOS enum `CYLAnimatedItemAlignment` has `center` = 0 and `leading`) and `CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE` (18, the accessory image side in vp when no size is set; iOS `accessorySize` defaults to 18 x 18); neither is exported by the `Index.ets` of tag 1.101.2.
**[CN]** 鸿蒙对齐第 2 至 5 批新增的类型与辅助（仅 HarmonyOS，没有 iOS 对应）：`CYLAnimatedItemAlignmentValue`（`0 | 1`，`alignment` 的类型）由包导出，并编译进每个构建。`CYLAnimatedItemDragEnd`（`{ dx, dy, cancelled }`，一次结束的拖动的结果）与 `CYLAnimatedItemDragState.end(cancelled, dx, dy)` 是内部成员（`Index.ets` 没有导出它们）：条目用它们上报结束的拖动；`end()` 没有进行中的拖动时返回 `undefined`，被取消的结束上报最后一次看到的位移，正常结束上报事件位移。它们尚未发布。`end()` 在 Node 上做单元测试；其正常结束路径也在 ohosTest 用例 `a drag with no veto begins, moves and ends with cancelled false` 中运行（Windows 自己的运行，非独立），其取消路径在 `ParityBatch4.test` 中拖动期间关闭 `isDragEnabled` 的用例里（已随 `7dab8bf71` 的 `ohosTest` 运行）。`Index.ets` 还导出两个新增符号，与上述类型不同，它们有 iOS 对应：`CYLAnimatedItemAlignment`（取值 `Center` = 0 与 `Leading` = 1 的类；iOS 的枚举 `CYLAnimatedItemAlignment` 有 `center` = 0 与 `leading`）与 `CYL_ANIMATED_ITEM_ACCESSORY_DEFAULT_SIDE`（18，未设置尺寸时附件图片的边长，单位 vp；iOS 的 `accessorySize` 默认为 18 x 18）；两者都不在标签 1.101.2 的 `Index.ets` 中导出。

### 行为变更：垂直条目的宽度 / Behaviour change: the width of a vertical item

[EN] **Behaviour change of the released prop `axis` (in tags since 1.100.0):** since the unreleased change that adds HarmonyOS parity batches 2 to 5 (after 1.101.2) a vertical-axis item that is neither a bare icon (`isBare` with no title, accessory image or accessory text) nor `sizesToContent` fills its parent's width (`100%`), like the horizontal axis; before it was as wide as its content. A host that gave such an item no width or weight (for example three vertical items in a Row) now gets the first item taking the whole row, an `isBare` item with a title fills it too, and a host width or `layoutWeight` is now honoured, so `alignment` Leading and Center then differ. Give the item a `layoutWeight` or a width. Tab bars (`isBare`, horizontal axis) and `CYLAnimatedItemStackView` (`sizesToContent`) are unchanged. iOS has no such rule: no line makes a vertical item as wide as its parent, the width is the host's constraint (`layoutContent`, `intrinsicContentSize`). The width rule in the code and the iOS lines are in row B39 of [docs/Animated-Item.md](../../../docs/Animated-Item.md); the `ParityBatch3.test` case whose title begins 'vertical items in a row' covers three vertical items in a Row without a size, with `layoutWeight` and with `sizesToContent`, and an `isBare` vertical item with a title; it passed in `ohosTest` on `7dab8bf71`, and no frame shows them.
[CN] **已发布属性 `axis`（自 1.100.0 起在发布标签中）的行为变更：** 自新增鸿蒙对齐第 2 至 5 批的未发布改动起（1.101.2 之后），既不是裸图标（`isBare` 且没有标题、附件图片和附件文字）也不是 `sizesToContent` 的垂直排列条目会占满父组件宽度（`100%`），与水平排列一致；此前宽度只等于内容宽度。此前没有给这类条目设置宽度或权重的宿主（例如 Row 中的三个垂直条目），现在第一个条目会占满整行，带标题的 `isBare` 条目同样占满；宿主设置的宽度或 `layoutWeight` 现在会被遵守，此时 `alignment` 的 Leading 与 Center 才有区别。请给条目设置 `layoutWeight` 或宽度。标签栏（`isBare`，水平排列）与 `CYLAnimatedItemStackView`（`sizesToContent`）不变。iOS 没有这条规则：没有任何一行让垂直条目与父视图一样宽，宽度由宿主的约束决定（`layoutContent`、`intrinsicContentSize`）。 代码中的宽度规则与 iOS 的对应行见 [docs/Animated-Item.md](../../../docs/Animated-Item.md) 的 B39 行；`ParityBatch3.test` 中标题以 'vertical items in a row' 开头的用例覆盖 Row 中不设尺寸、按 `layoutWeight` 与按 `sizesToContent` 的三个垂直条目，以及带标题的 `isBare` 垂直条目；该用例已随 `7dab8bf71` 的 `ohosTest` 运行，也没有画面显示它们。

## Behaving as iOS: what 2026-12-24 added / 与 iOS 一致：2026-12-24 的改动

**[EN]** The owner allowed these changes of released behaviour; what an app on 1.101.2 sees and how to keep the old
behaviour is in the [CHANGELOG](../../../CHANGELOG.md). The `ohosTest` set passed on `7dab8bf71`; a change that no case covers was not checked on an emulator.

- Accessory: a `Leading` or `Trailing` one sits at the item's edge on both axes; a picture accessory is tapped on its
  picture, a text accessory on at least 44 x 44. With a label (`accessoryAccessibilityText`, or the accessory text) it
  is its own screen reader focus and the item is no longer one grouped element.
- New optional names:

  | Name | Contract |
  | --- | --- |
  | `CYLAnimatedItemAnimationContext.setHoldHandler` | An own `animationBuilder` registers `(progress: number) => void` and stops on that progress. It gets the resting progress for `stopAnimation()` (0 when `drivesAnimationPlayback` is false) and 1 for `showAnimationLastFrame()`. While the item drives its playback and nothing plays, it also gets `animationRestingProgress` (not for a .riv file, Rive has no progress): at registration (so an item that is not selected calls it at once), when the value changes, on deselection and when `drivesAnimationPlayback` turns on. The same value can come more than once. A hold asked before the registration is delivered at registration instead. |
  | `CYLRiveIcon.registerHold` | An own view that draws `CYLRiveIcon` passes `context.setHoldHandler` through it. Rive has no progress: every value rests the icon. |
  | `CYLAnimatedItemStackItem.controller` | A `CYLAnimatedItemController` for that item alone; set it before the stack draws the item. |

- A GIF ignores `animationRestingProgress` and rests on its first frame. A Rive item has no progress: it rests.
- Stack: `CYLAnimatedItemStackItem.controller` stops or restarts one item. With `dispatchesItemTaps: false` an item with
  an action keeps its own tap (override `CYLAnimatedItemStackModel.tapItem` to change that) and the background action
  still runs; a stack without a background action takes no taps beside its items or on items without an action.
  A change of the stack keeps the other item views, as iOS; unlike iOS, an item's view is still built again when its `iconSize`,
  `animationUrl` or `controller` changes, when it starts or stops taking taps (its action set or removed, `enabled` changed; for the
  first visible item without an active action also when `backgroundAction` is set or removed, or when it becomes or stops being the
  first while there is one), when it is shown again after `isHidden`, or when `axis` changes.
  Accepted difference (25 December 2026): a stack item may be built again when it is switched on or off.
- Countdown: `startCountdown()` uses `countdownDuration`, `startCountdown(0)` or less resets; a plain item becomes a
  countdown button; setting `itemStyle` away from `Countdown` ends a running countdown.

**[CN]** 所有者允许了这些对已发布行为的改动；使用 1.101.2 的应用会看到什么、如何保留原行为见
[CHANGELOG](../../../CHANGELOG.md)。`ohosTest` 已在 `7dab8bf71` 上通过；没有用例覆盖的改动未在模拟器上检查。

- 附件：`Leading` 或 `Trailing` 附件在两个轴向上都位于条目边缘；图片附件在图片上响应点击，文字附件的点击区域至少 44 x 44。
  带标签（`accessoryAccessibilityText` 或附件文字）的附件是独立的屏幕朗读焦点，条目不再是单个组合元素。
- 新增的可选名称：

  | 名称 | 约定 |
  | --- | --- |
  | `CYLAnimatedItemAnimationContext.setHoldHandler` | 自定义 `animationBuilder` 注册 `(progress: number) => void`，并停在该进度。`stopAnimation()` 传静止进度（`drivesAnimationPlayback` 为 false 时传 0），`showAnimationLastFrame()` 传 1。条目自行播放且没有在播放时，还会传 `animationRestingProgress`（.riv 文件除外，Rive 没有进度）：注册时（因此未选中的条目会立即调用）、值变化时、取消选中时，以及开启 `drivesAnimationPlayback` 时。同一个值可能传来多次。注册之前请求的停住改在注册时送达。 |
  | `CYLRiveIcon.registerHold` | 绘制 `CYLRiveIcon` 的自定义视图通过它传递 `context.setHoldHandler`。Rive 没有进度：任何值都让图标回到静止。 |
  | `CYLAnimatedItemStackItem.controller` | 仅用于该条目的 `CYLAnimatedItemController`；请在堆叠绘制条目之前设置。 |

- GIF 忽略 `animationRestingProgress`，停在第一帧。Rive 条目没有进度：回到静止状态。
- 堆叠：`CYLAnimatedItemStackItem.controller` 单独停止或重播一个条目。`dispatchesItemTaps: false` 时带动作的条目保留自己的
  点击（要改变这一点，重写 `CYLAnimatedItemStackModel.tapItem`），背景动作仍执行；没有背景动作的堆叠不接收条目之外以及无动作条目上的点击。
  堆叠的变化保留其他条目视图，与 iOS 一致；与 iOS 不同，条目的 `iconSize`、`animationUrl` 或 `controller` 改变、开始或不再接收点击
  （设置或移除动作、改变 `enabled`；对没有有效动作的第一个可见条目，还包括设置或移除 `backgroundAction`，以及有 `backgroundAction` 时
  成为或不再是第一个）、`isHidden` 后再次显示、或 `axis` 改变时，仍会重新创建其视图。
  已接受的差异（2026-12-25）：堆叠条目在启用或停用时可以重新创建。
- 倒计时：`startCountdown()` 使用 `countdownDuration`，`startCountdown(0)` 或更小的值会重置；普通条目变为倒计时按钮；把
  `itemStyle` 从 `Countdown` 改走会结束正在进行的倒计时。

## x86_64 emulator

The local HarmonyOS emulator (Mate 70 Pro image, HarmonyOS 6.0.1) is x86_64. `@ohos/rive` 1.0.4 (`libohos_rive.so`) and
`@tencent/libpag` 4.4.31 (`libpag.so`) ship `arm64-v8a` libraries only, so a HAP that bundles them does not install
there ("install parse native so failed", error 9568347), and a HAP without them crashes at the first PAG or Rive view.
This module owns the x86_64 test path, so every app and library that depends on it (the cyltabbar example,
CollectionViewClassifyMenu, CYLTableViewPlaceHolder, CYLSearchViewController) can test fully on the x86_64 emulator.

### 1. Runtime check (in this module)

`CYLAnimatedItemEngines` reads the device's ABIs (`deviceInfo.abiList`) and knows the ABIs each engine's library ships:
PAG and Rive need `arm64-v8a`; Lottie, SVGA and GIF are pure ArkTS. On a device without them:

- `CYLAnimatedItemEngines.canPlay(url)` is false, so `CYLAnimatedItemView` never calls `animationBuilder` for that item:
  no engine view is created, nothing loads the missing `.so`, and the item shows its still image (or the placeholder).
- `CYLAnimatedItemEngines.isSupportedOnDevice('Rive')` is false and `unsupportedReason(url)` says why
  ("Rive needs a native library built for arm64-v8a; this device has x86_64"); debug builds log it once per type.
- `setRequiredNativeAbis(type, abis)` (or the fourth argument of `register`) changes what an engine needs, e.g. when a
  library version adds x86_64, or for an app's own engine with a native library; `setDeviceAbis(['x86_64'])` simulates
  the emulator in a test.

Static imports of `@ohos/rive` / `@tencent/libpag` are fine: the native library is resolved when a view is created
(checked 2026-11-22, own run, not independent, recorded by the Windows session chen-yilong-b6 in the row "HarmonyOS x86_64 emulator" of `docs/Animated-Item.md`: CollectionViewClassifyMenu's animations page, which imports both statically, ran without its
`.so` files once no PAG or Rive view was built). An app that creates PAG or Rive views outside `animationBuilder`
checks `CYLAnimatedItemEngines.isSupportedOnDevice(type)` first.

### 2. A HAP for the emulator (in the app's build profile)

`entry/build-profile.json5`: an `emulator` build option that leaves out every `arm64-v8a` library (`libc++_shared.so`
too: leaving it alone still fails the install), an `emulator` target bound to it, and, for an app with an `ohosTest`
target, an `emulatorTest` build mode:

```json5
"buildOptionSet": [
  { "name": "emulator", "nativeLib": { "filter": { "excludes": ["**/arm64-v8a/*.so"] } } }
],
"buildModeBinder": [
  { "buildModeName": "debug", "mappings": [{ "targetName": "emulator", "buildOptionName": "emulator" }] },
  { "buildModeName": "release", "mappings": [{ "targetName": "emulator", "buildOptionName": "emulator" }] },
  { "buildModeName": "emulatorTest", "mappings": [{ "targetName": "ohosTest", "buildOptionName": "emulator" }] }
],
"targets": [{ "name": "default" }, { "name": "ohosTest" }, { "name": "emulator" }]
```

The root `build-profile.json5` lists the target (`{ "name": "emulator", "applyToProducts": ["default"] }`) and, with
`ohosTest`, the mode (`buildModeSet`: `{ "name": "emulatorTest" }`). Build with
`hvigorw --mode module -p module=entry@emulator -p product=default assembleHap` and install
`entry/build/default/outputs/emulator/entry-emulator-unsigned.hap`; tests with `-p buildMode=emulatorTest`. Phones,
arm64 emulators and releases keep the `default` target. The cyltabbar example (`entry/build-profile.json5`) has it.

### 3. A HAP built without it: `tools/cyl_hap_x86_64.py`

`python3 tools/cyl_hap_x86_64.py install <app.hap> [--target 127.0.0.1:5557]` asks the device for its ABIs, strips the
`libs/<abi>/` folders it cannot load, and runs `hdc install -r` (`--strip yes|no` or `CYL_HAP_STRIP_LIBS=1|0` forces
it); `strip <in.hap> [<out.hap>]` only copies the HAP without native libraries. Standard library only; tests in
`test/test_cyl_hap_x86_64.py`.

### 4. Test plan on x86_64

| Testable on the x86_64 emulator | Needs an arm64 device |
|:---|:---|
| Lottie, SVGA and GIF playback; still images and placeholders; PAG and Rive items on their still images (no crash, no blank item); Rive and PAG playback with the debug engine kit (section 5); `showsImageWhenAnimationEnds` with Lottie or SVGA; layout, dark mode, accessibility, localization, gestures, countdown, stack view | Rive and PAG without the kit; Rive's dispose crash workarounds on a real device |

Device tests (hypium): the cyltabbar example's `entry/src/ohosTest` (`CYLAnimatedItemFallback.test.ets`) checks the
ABI rules on the device (expectations follow `deviceInfo.abiList`, so it also passes on arm64), a simulated x86_64 and
arm64 device, an app engine with a native library, and a UI test whose page holds a Rive and a Lottie item with a marker
builder: without `arm64-v8a` the Rive item builds no engine view and keeps its still image, the Lottie item builds one.
On the x86_64 emulator:

```sh
hvigorw --mode module -p module=entry@emulator -p product=default assembleHap
hvigorw --mode module -p module=entry@ohosTest -p isOhosTest=true -p buildMode=emulatorTest -p product=default assembleHap
hdc install -r entry/build/default/outputs/emulator/entry-emulator-unsigned.hap
hdc install -r entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap
hdc shell aa test -b com.cyl.tabbar.harmony -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 15000
```

Result on 2026-11-22 (x86_64 emulator, HarmonyOS 6.0.1; own run, not independent, recorded by the Windows session chen-yilong-b6 in the row "HarmonyOS x86_64 emulator" of `docs/Animated-Item.md`): Tests run: 6, Failure: 0, Error: 0, Pass: 6. On Windows give hdc
backslash paths (`tools/cyl_hap_x86_64.py` does).

### 5. Rive and PAG playback on x86_64: the debug engine kit (owner's Plan 1)

`x86_64-debug-engines/rive/` holds `libohos_rive.so` of @ohos/rive 1.0.4 built for x86_64 from its sources and the x86_64
`libc++_shared.so` it links; `x86_64-debug-engines/pag/` holds `libpag.so` of @tencent/libpag 4.4.31 built for x86_64 from
GitHub Tencent/libpag `v4.4.31`, and `x86_64-debug-engines/pag-4.5.102/` the same for 4.5.102 (provenance, checksums and
licenses in each README; each folder's `kit.json` names its package and version). It is never part of a build:

- `tools/cyl_hap_x86_64.py install <app.hap>` adds the kit (`libs/x86_64/`) and the marker rawfile
  `cyl_x86_64_debug_engines.json` when the device is x86_64, only for the engines the app uses (its `libs/` files and the
  native modules its `ets/modules.abc` imports) and only in the exact package version the app's ArkTS was built with (read
  from `ets/modules.abc`; a native library of another version crashed the app, so a mismatch is skipped with a message) (`--x86-engines auto`, the default; `no` / `yes` or
  `CYL_X86_ENGINES=0|1` force it).
- `CYLAnimatedItemEngines.loadX86_64DebugEngines(context)` (called by `CYLAnimatedItemView` and `CYLTabBarController`)
  reads the marker (debug and release builds) and lets the engines it names (Rive, PAG) accept `x86_64`; `x86_64DebugEngines()` lists what it turned on.
  A HAP installed without the kit keeps the still images.
- The debug-build guard was removed with the owner's approval (2026-11-23), after Rive and PAG (4.5.102) played on the
  x86_64 emulator without crashes (the runs of 2026-11-22 are recorded by the Windows session chen-yilong-b6 in the row "Rive and PAG on the x86_64 emulator" of `docs/Animated-Item.md`, own runs, not independent; chen-yilong-3a also confirmed PAG 4.5.102 there on its own checkout); the marker and the device's x86_64 ABI remain the guards.

Checked on the x86_64 emulator (2026-11-22, own run, not independent, recorded by the Windows session chen-yilong-b6 in the row "Rive and PAG on the x86_64 emulator" of `docs/Animated-Item.md`): with the kit the Rive tab icons draw and animate, without it they keep their
still images, and the hypium suite passes 9 / 9 in both installs; in CollectionViewClassifyMenu the PAG icons play and end
on their last frame with the kit, no crash.

Say in every report and screenshot footer which part ran on x86_64 and which still needs an arm64 device.
