/**
 * [EN] The height (vp) at the bottom of every page that `CYLTabBarController` keeps free, so the last row of a page's content (a long Scroll,
 *      List, Grid or WaterFlow) can always be scrolled up to the top edge of the bar. `visible` is whether the bar is shown (false while it is
 *      hidden or hidden by scrolling, and while the keyboard takes it out of the layout). `overlays` is whether the bar lies over the pages (FlatDesign and
 *      Liquid Glass; Default and System pages already end above it): then the bar's measured height is kept free (for the minimized Liquid Glass
 *      ball, the ball's height). The raised plus button does not take part: it rises over the page content above the bar.
 *      Pure logic, unit tested with Node (test/CYLPagesBottomInset.test.mjs).
 * [CN] `CYLTabBarController` 在每个页面底部保留的高度（vp），使页面内容（很长的 Scroll、List、Grid 或 WaterFlow）的最后一行始终可以滚动到
 *      TabBar 的上边缘。`visible` 表示 TabBar 是否显示（隐藏、因滚动隐藏、因键盘退出布局时为 false）。`overlays` 表示 TabBar 是否覆盖在页面之上
 *      （FlatDesign 与液态玻璃；默认与系统样式的页面本来就止于 TabBar 之上）：此时保留 TabBar 的实测高度（液态玻璃缩小成球时为球的高度）。
 *      凸起的加号按钮不参与：它盖在 TabBar 上方的页面内容之上。纯逻辑，用 Node 做单元测试（test/CYLPagesBottomInset.test.mjs）。
 */
export function cylPagesBottomInset(visible: boolean, overlays: boolean, barHeight: number): number {
  if (!visible || !overlays) {
    return 0;
  }
  return Math.max(0, barHeight);
}

/**
 * [EN] How much of a page the bar covers, in vp: the number the controller reports through `CYLBottomOverlayInsetStorageKey` and
 *      `onBottomOverlayInsetChange`. With `drawsPagesUnderTabBar` the pages are full height under the bar (FlatDesign, Liquid Glass), so the bar covers
 *      its height while it is shown (for the minimized Liquid Glass ball, the ball's height), the measured height of the bar's container; for Liquid Glass it includes the bottom safe area and is then larger than what the default mode keeps free; 0 while the bar
 *      is hidden, hidden by scrolling or out of the layout because of the keyboard, for the Default and System styles, and 0 in the default mode, where the pages end
 *      above the bar and nothing is covered. The raised plus button does not take part.
 * [CN] TabBar 覆盖页面的高度（vp）：控制器通过 `CYLBottomOverlayInsetStorageKey` 与 `onBottomOverlayInsetChange` 报告的数值。开启
 *      `drawsPagesUnderTabBar` 时页面在 TabBar 下方占满全高（FlatDesign、液态玻璃），因此 TabBar 显示时覆盖其高度（液态玻璃缩小成球时为球的高度），
 *      即 TabBar 容器的实测高度；液态玻璃下它含底部安全区，因此大于默认模式保留的数值；TabBar 隐藏、因滚动隐藏、因键盘退出布局时为 0，默认与系统样式为 0；默认模式下页面止于 TabBar 之上，不覆盖任何东西，也为 0。
 *      凸起的加号按钮不参与。
 */
export function cylCoveredBottomInset(drawsPagesUnder: boolean, visible: boolean, overlays: boolean, barHeight: number): number {
  if (!drawsPagesUnder) {
    return 0;
  }
  return cylPagesBottomInset(visible, overlays, barHeight);
}

/**
 * [EN] What `cylBottomInsetPlan` decides: `writeKey` (write the inset to the AppStorage key) and `callCallback` (call `onBottomOverlayInsetChange`).
 * [CN] `cylBottomInsetPlan` 的决定：`writeKey`（把内边距写入 AppStorage 键）与 `callCallback`（调用 `onBottomOverlayInsetChange`）。
 */
export interface CYLBottomInsetPlan {
  writeKey: boolean;
  callCallback: boolean;
}

/**
 * [EN] What a controller does with the shared inset key at one report. `drawsPagesUnder` is the property, `ownCache` the controller's last reported value
 *      (-1 before the first report), `keyValue` the value in the key now (undefined when the key is absent), `inset` the value to report, `wasOwner` whether
 *      the controller is in the registry of owners before this report. The callback runs
 *      once at the start and on every change of the controller's own value. An opt-out controller (`drawsPagesUnder` true) writes whenever the key differs
 *      from its inset, so a stale value is repaired. A default-mode controller never overwrites a value another controller put there: it creates the key
 *      with its 0 when the key is absent, and otherwise changes the key only when it was an owner and the key still holds the value it last reported, 0 included (a live
 *      switch from opt-out to default, the same rule as leaving; it writes the value of the newest surviving owner, see `cylInsetKeyValue`). When the controller goes away its value is released (`cylInsetOwnersRelease`). Internal, not exported from Index.ets.
 * [CN] 控制器每次报告时如何处理共享的内边距键。`drawsPagesUnder` 为该属性，`ownCache` 为控制器上次报告的值（第一次报告前为 -1），`keyValue` 为键当前的值
 *      （键不存在时为 undefined），`inset` 为要报告的值，`wasOwner` 为本次报告之前控制器是否在拥有者注册表中。回调在启动时调用一次，之后控制器自己的值每次变化时调用。开启 `drawsPagesUnderTabBar` 的控制器（`drawsPagesUnder` 为 true）
 *      只要键与其内边距不同就写入，因此过期的值会被修复。默认模式的控制器从不覆盖其他控制器写入的值：键不存在时以自己的 0 创建它，否则只在它原是拥有者、
 *      且键中仍是它最后报告的值（含 0）时才改变键（运行时从开启 `drawsPagesUnderTabBar` 切换到默认，规则与消失时相同；写入仍存活的最近拥有者的值，见 `cylInsetKeyValue`）。控制器消失时释放它的值（`cylInsetOwnersRelease`）。内部使用，不从 Index.ets 导出。
 */
export function cylBottomInsetPlan(drawsPagesUnder: boolean, ownCache: number, keyValue: number | undefined, inset: number, wasOwner: boolean): CYLBottomInsetPlan {
  const changed: boolean = inset !== ownCache;
  let writeKey: boolean;
  if (drawsPagesUnder) {
    writeKey = keyValue !== inset;
  } else {
    writeKey = keyValue === undefined || (wasOwner && keyValue === ownCache);
  }
  return { writeKey: writeKey, callCallback: changed };
}

/**
 * [EN] A live opt-out controller that owns a value of the shared inset key (0 included): its unique `id`, the `value` it last reported and `seq`, the sequence number of
 *      that controller's latest report, whether or not it wrote the key (a larger `seq` is later).
 * [CN] 拥有共享内边距键中的值（含 0）且存活、开启 `drawsPagesUnderTabBar` 的控制器：唯一的 `id`、它最后报告的 `value`，以及该控制器最后一次报告的序号 `seq`（无论该次是否写入了键；`seq` 越大越晚）。
 */
export interface CYLInsetOwner {
  id: number;
  value: number;
  seq: number;
}

/**
 * [EN] What `cylInsetOwnersRelease` decides: the `owners` that remain, and whether the key is rewritten (`writeKey`) to `value`.
 * [CN] `cylInsetOwnersRelease` 的决定：剩下的 `owners`，以及是否把键重写（`writeKey`）为 `value`。
 */
export interface CYLInsetRelease {
  owners: CYLInsetOwner[];
  writeKey: boolean;
  value: number;
}

/**
 * [EN] Records a report of the controller `id` in the registry of owners and returns the new registry (the given one is not changed). An opt-out controller
 *      (`drawsPagesUnder` true) owns its value with the report sequence number `seq`, also when the value is 0 (a hidden bar, or the first report before the
 *      first layout), so that its release gives the key back to the newest owner that is still alive. A default-mode controller owns nothing and is removed. A
 *      controller that has gone away does not call this: its report returns first.
 * [CN] 在拥有者注册表中记录控制器 `id` 的一次报告并返回新的注册表（传入的不被修改）。开启 `drawsPagesUnderTabBar` 的控制器（`drawsPagesUnder` 为 true）以报告序号 `seq`
 *      拥有它的值，值为 0 时也一样（TabBar 隐藏，或第一次布局之前的第一次报告），因此它消失时键回到仍存活的最近拥有者的值。默认模式的控制器不拥有任何值，
 *      会被移除。已消失的控制器不会调用它：它的报告先行返回。
 */
export function cylInsetOwnersNote(owners: CYLInsetOwner[], id: number, inset: number, seq: number, drawsPagesUnder: boolean): CYLInsetOwner[] {
  const rest: CYLInsetOwner[] = owners.filter((owner: CYLInsetOwner): boolean => owner.id !== id);
  if (drawsPagesUnder) {
    rest.push({ id: id, value: Math.max(0, inset), seq: seq });
  }
  return rest;
}

/**
 * [EN] The controller `id` goes away: removes it from the registry and decides about the key. If the key holds the value this controller last reported, it is
 *      rewritten to the value of the most recent surviving owner, or to 0 when none is left; if the key holds anything else, or the id is unknown, the key
 *      is left alone. The given registry is not changed.
 * [CN] 控制器 `id` 消失：把它从注册表中移除并决定如何处理键。若键中是该控制器最后报告的值，则重写为最近一个仍存活的拥有者的值，没有则为 0；
 *      若键中是其他值，或 id 未知，则不动键。传入的注册表不被修改。
 */
export function cylInsetOwnersRelease(owners: CYLInsetOwner[], id: number, keyValue: number | undefined): CYLInsetRelease {
  const mine: CYLInsetOwner | undefined = owners.find((owner: CYLInsetOwner): boolean => owner.id === id);
  if (mine === undefined) {
    return { owners: owners, writeKey: false, value: 0 };
  }
  const rest: CYLInsetOwner[] = owners.filter((owner: CYLInsetOwner): boolean => owner.id !== id);
  if (keyValue !== mine.value) {
    return { owners: rest, writeKey: false, value: 0 };
  }
  return { owners: rest, writeKey: true, value: cylNewestOwnerValue(rest) };
}

/**
 * [EN] The value of the most recent owner in the registry (the largest report sequence number), or 0 when there is none.
 * [CN] 注册表中最近一个拥有者的值（报告序号最大），没有拥有者时为 0。
 */
export function cylNewestOwnerValue(owners: CYLInsetOwner[]): number {
  let value: number = 0;
  let latestSeq: number = -1;
  for (const owner of owners) {
    if (owner.seq > latestSeq) {
      latestSeq = owner.seq;
      value = owner.value;
    }
  }
  return value;
}

/**
 * [EN] The value a controller writes into the key when `cylBottomInsetPlan` says to write: its own `inset` when it is an opt-out controller or when the key is
 *      absent (a default-mode controller that starts creates the key with its own 0); otherwise it is a live switch to the default mode, and the key takes the value
 *      of the newest surviving owner, or 0 (`owners` is the registry after this controller's default-mode report was noted, which removed it). `keyValue` is the value in the key before the write.
 * [CN] 当 `cylBottomInsetPlan` 决定写入时，控制器写入键的值：开启 `drawsPagesUnderTabBar` 的控制器，或键不存在时（启动的默认模式控制器以自己的 0 创建键），为它自己的 `inset`；
 *      否则是运行时切换到默认模式，键取仍存活的最近拥有者的值，没有则为 0（`owners` 是记录本控制器的默认模式报告之后的注册表，其中已将它移除）。`keyValue` 是写入前键中的值。
 */
export function cylInsetKeyValue(drawsPagesUnder: boolean, keyValue: number | undefined, inset: number, owners: CYLInsetOwner[]): number {
  if (drawsPagesUnder || keyValue === undefined) {
    return inset;
  }
  return cylNewestOwnerValue(owners);
}

/**
 * [EN] Whether the bar is shown: not hidden by the app, not hidden by scrolling and not out of the layout because of the keyboard
 *      (`keyboardCoversTabBar`). The one factor that decides the padding of the pages and the reported inset (`cylPagesBottomInset`, `cylCoveredBottomInset`).
 * [CN] TabBar 是否显示：未被 App 隐藏、未因滚动隐藏，也没有因键盘而退出布局（`keyboardCoversTabBar`）。它是页面内边距与报告内边距
 *      （`cylPagesBottomInset`、`cylCoveredBottomInset`）共同依据的一个因子。
 */
export function cylBarShown(tabBarHidden: boolean, scrollHidden: boolean, keyboardCoversTabBar: boolean): boolean {
  return !tabBarHidden && !scrollHidden && !keyboardCoversTabBar;
}

/**
 * [EN] Whether the keyboard takes the bar out of the layout: it is up (`height` above 0) and the window's avoid mode is not the `offsetMode` (KeyboardAvoidMode.OFFSET,
 *      where the window keeps its size and the bar rides up on the keyboard). The SDK declares OFFSET 0 ("the layout moves up"), RESIZE 1 ("the layout is resized"), OFFSET_WITH_CARET 2, RESIZE_WITH_CARET 3 and NONE 4 ("the layout is not adjusted to avoid the keyboard").
 *      The code compares with OFFSET only: while the keyboard is up the bar leaves the layout in the four other modes, so also in OFFSET_WITH_CARET and NONE, where the SDK does not resize the layout.
 * [CN] 键盘是否使 TabBar 退出布局：键盘已弹出（`height` 大于 0）且窗口的避让模式不是 `offsetMode`（KeyboardAvoidMode.OFFSET，窗口大小不变，TabBar 随键盘上移）；
 *      SDK 声明 OFFSET 0（“布局上移”）、RESIZE 1（“布局的大小被调整”）、OFFSET_WITH_CARET 2、RESIZE_WITH_CARET 3 与 NONE 4（“布局不为避让键盘而调整”）。
 *      代码只与 OFFSET 比较：键盘弹出时，其余四种模式下 TabBar 都退出布局，因此 OFFSET_WITH_CARET 与 NONE 下也是如此，而 SDK 在这两种模式下不调整布局的大小。
 */
export function cylKeyboardCoversTabBar(height: number, mode: number, offsetMode: number): boolean {
  return height > 0 && mode !== offsetMode;
}
