import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON, Component, Rect, DisplayRotation } from '@kit.TestKit';
import { display, KeyboardAvoidMode, window } from '@kit.ArkUI';

/**
 * [EN] Shows the fixture page `testability/pages/LiquidGlassLongPage` (the content of pages/LiquidGlassLongPage) in the test ability's window through its
 *      router, unless its Scroll page is already on screen, and returns the UI driver.
 * [CN] 通过路由在测试 Ability 的窗口中显示回退页面 `testability/pages/LiquidGlassLongPage`（pages/LiquidGlassLongPage 的内容），除非其 Scroll 页已在屏幕上；
 *      返回 UI 驱动。
 */
async function cylOpenLongPage(): Promise<Driver> {
  const driver = Driver.create();
  const probe = await driver.findComponent(ON.id('cyl-lg-scroll'));
  if (probe === null || probe === undefined) {
    const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
    expect(uiContext !== undefined).assertTrue();
    await uiContext!.getRouter().pushUrl({ url: 'testability/pages/LiquidGlassLongPage' });
    await driver.delayMs(2000);
  }
  return driver;
}

async function cylFind(driver: Driver, id: string): Promise<Component> {
  const component = await driver.findComponent(ON.id(id));
  if (component === null || component === undefined) {
    console.info(`[CYLLiquidGlassLongPage] component ${id} not found`);
  }
  expect(component !== null && component !== undefined).assertTrue();
  return component;
}

/** [EN] Swipes the scroll container `id` up until its content has reached the end. [CN] 向上滑动滚动容器 `id`，直到内容到达末尾。 */
async function cylScrollToEnd(driver: Driver, id: string, swipes: number = 3): Promise<void> {
  const container = await cylFind(driver, id);
  const bounds: Rect = await container.getBounds();
  const height = bounds.bottom - bounds.top;
  // [EN] x = 40 px from the left edge: a swipe that starts on a row may be taken by it. [CN] 距左边缘 40 px：从行上开始的滑动可能被该行吞掉。
  for (let i = 0; i < swipes; i++) {
    await driver.swipe(bounds.left + 40, Math.round(bounds.top + height * 0.85), bounds.left + 40, Math.round(bounds.top + height * 0.1), 8000);
  }
  await driver.delayMs(500);
}

/** [EN] Switches the switch `id` when it is not in the state `on`. [CN] 开关 `id` 不是状态 `on` 时切换它。 */
async function cylSetSwitch(driver: Driver, id: string, on: boolean): Promise<void> {
  const toggle = await cylFind(driver, id);
  if ((await toggle.isChecked()) !== on) {
    await toggle.click();
    await driver.delayMs(800);
  }
  // [EN] The precondition of the case: the switch is in the state asked for, or the case fails. [CN] 用例的前置条件：开关处于要求的状态，否则用例失败。
  expect((await (await cylFind(driver, id)).isChecked()) === on).assertTrue();
}

/** [EN] Presses the style button until its label ends with `name` (LiquidGlass, Default, System). [CN] 点击样式按钮，直到其标签以 `name` 结尾。 */
async function cylSetStyle(driver: Driver, name: string): Promise<void> {
  for (let i = 0; i < 3; i++) {
    const text = await (await cylFind(driver, 'cyl-lg-style')).getText();
    if (text.endsWith(name)) {
      return;
    }
    await (await cylFind(driver, 'cyl-lg-style')).click();
    await driver.delayMs(800);
  }
  // [EN] The precondition of the case: the label ends with the style asked for, or the case fails. [CN] 用例的前置条件：标签以要求的样式结尾，否则用例失败。
  expect((await (await cylFind(driver, 'cyl-lg-style')).getText()).endsWith(name)).assertTrue();
}

/** [EN] The demo's start state: Liquid Glass, no plus button, no minimizing, pages not under the bar, the host pads, the Home tab. [CN] 演示的初始状态：液态玻璃、无加号按钮、不缩小、页面不延伸到 TabBar 下方、宿主设置内边距、首页 Tab。 */
async function cylReset(driver: Driver, style: string, flat: boolean, plus: boolean, tab: string): Promise<void> {
  await cylSetSwitch(driver, 'cyl-lg-hidden', false);
  await cylSetSwitch(driver, 'cyl-lg-minimize', false);
  await cylSetSwitch(driver, 'cyl-lg-under', false);
  await cylSetSwitch(driver, 'cyl-lg-host-pads', true);
  await cylSetSwitch(driver, 'cyl-lg-second', false);
  await cylSetSwitch(driver, 'cyl-lg-second-under', false);
  await cylSetSwitch(driver, 'cyl-lg-flat', flat);
  await cylSetStyle(driver, style);
  await cylSetSwitch(driver, 'cyl-lg-plus', plus);
  await (await cylFind(driver, `cyl-tab-${tab}`)).click();
  await driver.delayMs(800);
  // [EN] The precondition of the case: the raised plus button is on screen exactly when the case asks for it. [CN] 用例的前置条件：凸起的加号按钮恰好在用例要求时显示。
  const plusButton = await driver.findComponent(ON.id('cyl-plus-button'));
  expect((plusButton !== null && plusButton !== undefined) === plus).assertTrue();
}

/**
 * [EN] Asserts the last row `lastRowId` (bounds `row`) is on screen at its full height, 96 vp for a Grid or WaterFlow cell and 48 vp for a Scroll or List row:
 *      `getBounds` reports the visible part only, so a row that is partly scrolled out is shorter, although its bottom sits where a fully shown row's would.
 * [CN] 断言最后一行 `lastRowId`（边界 `row`）以完整高度显示在屏幕上：Grid 与 WaterFlow 的格子为 96 vp，Scroll 与 List 的行为 48 vp。`getBounds` 只报告可见部分，因此部分滚出的行更矮，尽管它的底部与完整显示时相同。
 */
function cylAssertFullRow(row: Rect, lastRowId: string): void {
  const height: number = (lastRowId.includes('grid') || lastRowId.includes('waterflow') ? 96 : 48) * display.getDefaultDisplaySync().densityPixels;
  console.info(`[CYLLiquidGlassLongPage] ${lastRowId}: ${row.top}-${row.bottom} px, full height ${height} px`);
  expect(Math.abs(row.bottom - row.top - height) <= 2).assertTrue();
}

/**
 * [EN] The bottom of the component `lastRowId` and the top of the bar, in px (`cyl-tab-bar-container`; it is the bar the user sees in every style).
 *      With `fullRow` true (the default) it also asserts the row is on screen at its full height (`cylAssertFullRow`); pass false where the row may be partly covered.
 * [CN] 组件 `lastRowId` 的底部与 TabBar 的顶部，单位 px（`cyl-tab-bar-container`，各样式下用户看到的 TabBar）。`fullRow` 为 true（默认）时同时断言该行以完整高度显示（`cylAssertFullRow`）；行可能部分被盖住时传 false。
 */
async function cylRowBottomAndBarTop(driver: Driver, lastRowId: string, fullRow: boolean = true): Promise<number[]> {
  const row: Rect = await (await cylFind(driver, lastRowId)).getBounds();
  const barTop: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
  console.info(`[CYLLiquidGlassLongPage] ${lastRowId}: bottom ${row.bottom} px, bar top ${barTop} px`);
  if (fullRow) {
    cylAssertFullRow(row, lastRowId);
  }
  return [row.bottom, barTop];
}

/**
 * [EN] The measured top of the bar's container, in px: the minimized Liquid Glass ball is a shorter container (161 px instead of 228 px on the emulator)
 *      whose bottom stays put, so its top moves down.
 * [CN] TabBar 容器的实测顶部，单位 px：缩小成球的液态玻璃容器更矮（模拟器上为 161 px，而不是 228 px），其底部不动，因此顶部下移。
 */
async function cylBarContainerTop(driver: Driver): Promise<number> {
  return (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
}

/**
 * [EN] Asserts the last row's bottom is at or above the bar's top (no part of it under the bar) and the gap between them is 0 to 2 vp: the
 *      last row can be scrolled up to the bar, and there is no strip between the content and the bar (the raised plus button takes no
 *      part, it rises over the content).
 * [CN] 断言最后一行的底部不低于 TabBar 顶部（没有任何部分在 TabBar 之下），且两者间距为 0 到 2 vp：最后一行可以滚动到 TabBar 处，
 *      内容与 TabBar 之间没有空白带（凸起的加号按钮不参与，它盖在内容之上）。
 */
function cylAssertRowAtBarTop(measure: number[], expectedGapVp: number = 0): void {
  const gap: number = measure[1] - measure[0];
  const density: number = display.getDefaultDisplaySync().densityPixels;
  console.info(`[CYLLiquidGlassLongPage] gap ${gap} px = ${gap / density} vp (expected ${expectedGapVp} vp)`);
  expect(gap >= Math.max(0, expectedGapVp * density - 1) && gap <= (expectedGapVp + 2) * density).assertTrue();
}

/**
 * [EN] The bottom inset the controller reports, in vp: the demo's fixture shows the AppStorage key `CYLBottomOverlayInsetStorageKey` (read with @StorageProp)
 *      in the text `cyl-lg-inset`.
 * [CN] 控制器报告的底部内边距（vp）：演示的测试页把 AppStorage 键 `CYLBottomOverlayInsetStorageKey`（用 @StorageProp 读取）显示在文本 `cyl-lg-inset` 中。
 */
async function cylReportedInset(driver: Driver): Promise<number> {
  const text: string = await (await cylFind(driver, 'cyl-lg-inset')).getText();
  console.info(`[CYLLiquidGlassLongPage] reported inset text "${text}"`);
  return Number.parseFloat(text);
}

/** [EN] The measured height of the bar's container, in vp. [CN] TabBar 容器的实测高度，单位 vp。 */
async function cylBarContainerHeightVp(driver: Driver): Promise<number> {
  const bounds: Rect = await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds();
  return (bounds.bottom - bounds.top) / display.getDefaultDisplaySync().densityPixels;
}

/**
 * [EN] Replaces the fixture page by a new instance of itself (a new controller starts, the recorder of the callback restarts) and returns the UI driver.
 * [CN] 用页面自身的新实例替换测试页（新的控制器启动，回调的记录器重新开始），并返回 UI 驱动。
 */
async function cylReopenLongPage(): Promise<Driver> {
  const driver = await cylOpenLongPage();
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
  expect(uiContext !== undefined).assertTrue();
  // [EN] Pages that an earlier case pushed stay alive under the top page and keep their own value in the key: clear them first, so only the page that is replaced is left. [CN] 前面用例压入的页面仍在顶部页面之下存活，并在键中保留各自的值：先清除它们，只剩被替换的页面。
  const router = uiContext!.getRouter();
  router.clear();
  await router.replaceUrl({ url: 'testability/pages/LiquidGlassLongPage' });
  await driver.delayMs(2000);
  return driver;
}

/** [EN] The background colour of the component `id`, as #AARRGGBB; the case fails when ArkUI reports none. [CN] 组件 `id` 的背景色，格式为 #AARRGGBB；ArkUI 没有报告时用例失败。 */
function cylBackground(id: string): string {
  const uiContext: UIContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  const info: string = JSON.stringify(uiContext.getFrameNodeById(id)?.getInspectorInfo());
  const match: RegExpMatchArray | null = info.match(/"backgroundColor":"(#[0-9A-Fa-f]+)"/);
  expect(match !== null).assertTrue();
  return match === null ? '' : match[1].toUpperCase();
}

/**
 * [EN] The colour mode key goes back to its old value. A key that was absent is deleted; when `AppStorage.delete` refuses (it returns false while a subscriber of the key lives), the key becomes 'light'.
 * [CN] 颜色模式键恢复为旧值。原本不存在的键被删除；`AppStorage.delete` 拒绝删除时（键仍有订阅者时返回 false），键的值设为 'light'。
 */
function cylRestoreColorMode(before: string | undefined): void {
  if (before !== undefined) {
    AppStorage.setOrCreate('cyl_colorMode', before);
  } else if (!AppStorage.delete('cyl_colorMode')) {
    AppStorage.setOrCreate('cyl_colorMode', 'light');
  }
}

/** [EN] How often the callback `onBottomOverlayInsetChange` ran since the page started. [CN] 页面启动后回调 `onBottomOverlayInsetChange` 的调用次数。 */
async function cylCallbackCalls(driver: Driver): Promise<number> {
  return Number.parseFloat(await (await cylFind(driver, 'cyl-lg-calls')).getText());
}

/** [EN] The last value the callback got, in vp (-1 before the first call). [CN] 回调最后收到的值（vp）；第一次调用之前为 -1。 */
async function cylCallbackLast(driver: Driver): Promise<number> {
  return Number.parseFloat(await (await cylFind(driver, 'cyl-lg-last')).getText());
}

/** [EN] The host's end padding of the demo: 16 vp plus the reported inset. [CN] 演示中宿主的末尾内边距：16 vp 加上报告的内边距。 */
const CYL_HOST_END_MARGIN_VP: number = 16;

/** [EN] Asserts the reported inset equals `expectedVp` within 1 vp. [CN] 断言报告的内边距等于 `expectedVp`（误差 1 vp）。 */
async function cylAssertReportedInset(driver: Driver, expectedVp: number): Promise<void> {
  const inset: number = await cylReportedInset(driver);
  console.info(`[CYLLiquidGlassLongPage] reported inset ${inset} vp, expected ${expectedVp} vp`);
  expect(Math.abs(inset - expectedVp) <= 1).assertTrue();
}

/** [EN] Scrolls `scrollId` to its end and asserts the last row ends at the bar top. [CN] 滚动到末尾并断言最后一行止于 TabBar 顶部。 */
async function cylAssertEndsAboveBar(driver: Driver, scrollId: string, lastRowId: string, swipes: number = 3, expectedGapVp: number = 0): Promise<void> {
  await cylScrollToEnd(driver, scrollId, swipes);
  cylAssertRowAtBarTop(await cylRowBottomAndBarTop(driver, lastRowId), expectedGapVp);
}

/**
 * [EN] The bar is hidden (hidden by the app, or hidden while the pages scroll): nothing is kept free, the last row ends at the bottom of the
 *      scroll container within 2 vp and reaches at least the default bar height (56 vp) below where the bar was (`barTop`, px).
 * [CN] TabBar 隐藏（App 隐藏，或页面滚动时隐藏）：不保留空间，最后一行止于滚动容器底部（误差 2 vp），并且到达原来 TabBar 所在位置（`barTop`，px）
 *      之下至少默认 TabBar 高度（56 vp）。
 */
async function cylAssertReachesBottom(driver: Driver, scrollId: string, lastRowId: string, barTop: number, swipes: number = 3): Promise<void> {
  await cylScrollToEnd(driver, scrollId, swipes);
  const row: Rect = await (await cylFind(driver, lastRowId)).getBounds();
  const view: Rect = await (await cylFind(driver, scrollId)).getBounds();
  const density: number = display.getDefaultDisplaySync().densityPixels;
  console.info(`[CYLLiquidGlassLongPage] hidden bar: ${lastRowId} bottom ${row.bottom} px, container bottom ${view.bottom} px, bar was at ${barTop} px`);
  expect(row.bottom >= barTop + 56 * density).assertTrue();
  expect(Math.abs(view.bottom - row.bottom) <= 2 * density).assertTrue();
  cylAssertFullRow(row, lastRowId);
}

/**
 * [EN] The last row of a long page can always be scrolled up to the bar's top edge, whatever the bar style: a vertical Scroll, a List, a Grid and a WaterFlow page of
 *      24 rows or cells taller than the screen are swiped to their end, in the Liquid Glass, FlatDesign, Default and System styles, with and without the raised
 *      plus button (the plus button takes no part: the last row bottom is 0 to 2 vp above the bar top), after a live style switch, while the bar is a minimized ball and after it is restored, after a
 *      tab switch and, when the display can rotate, in landscape. The first case sets nothing: it runs on the demo's start state, so it fails when the
 *      controller does not keep the bar's height free at the bottom of its pages. The check is the bounds of the last row against the bar, not pixels.
 * [CN] 很长页面的最后一行始终可以滚动到 TabBar 的上边缘，与 TabBar 样式无关：竖向 Scroll、List、Grid 与 WaterFlow 页面（各 24 行或 24 格，高于屏幕）滑到末尾，
 *      样式为液态玻璃、FlatDesign、默认与系统，有无凸起的加号按钮（加号按钮不参与：最后一行底部在 TabBar 顶部之上 0 到 2 vp），实时切换样式后，TabBar 缩成球时与恢复后，切换 Tab 后，
 *      显示可旋转时还有横屏。第一个用例不设置任何东西：它在演示的初始状态下运行，因此控制器没有在页面底部为 TabBar 高度预留空间时会失败。
 *      检查的是最后一行与 TabBar 的组件边界，不是像素。
 */
// [EN] Which cases pin the hidden terms (`!tabBarHidden && !scrollHidden`) of the bar-visible factor of the pages' bottom padding and of the reported inset: the Liquid
//      Glass bar hidden by the app, the FlatDesign bar hidden by scrolling, and the opt-out hidden-bar report. The two Default-bar hidden cases do not: the Default page's
//      bottom padding is 0 either way. The opt-out keyboard case
//      exercises the keyboard, but it has not been shown to fail without the keyboard factor (`!keyboardCoversTabBar`) of the reported inset.
// [CN] 哪些用例钉住页面底部内边距与报告内边距的「TabBar 可见」因子中的隐藏项（`!tabBarHidden && !scrollHidden`）：App 隐藏液态玻璃 TabBar、因滚动隐藏
//      FlatDesign TabBar、开启 `drawsPagesUnderTabBar` 时隐藏 TabBar 的报告。两个默认样式 TabBar 隐藏的用例不能：默认样式页面的底部内边距两种情况下都是 0。开启 `drawsPagesUnderTabBar` 的键盘用例会用到键盘，但尚未证明去掉报告内边距的键盘因子（`!keyboardCoversTabBar`）时它会失败。
export default function cylLiquidGlassLongPageTest() {
  describe('CYLLiquidGlassLongPage', () => {
    it('the start state: a Scroll page ends above the Liquid Glass bar', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last');
      done();
    });

    for (const style of ['LiquidGlass', 'FlatDesign', 'Default', 'System']) {
      for (const plus of [false, true]) {
        it(`a Scroll page ends at the ${style} bar ${plus ? 'with' : 'without'} a raised plus button`, 0, async (done: Function) => {
          const driver = await cylOpenLongPage();
          await cylReset(driver, style === 'FlatDesign' ? 'LiquidGlass' : style, style === 'FlatDesign', plus, 'home');
          await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last');
          done();
        });

        it(`a List page ends at the ${style} bar ${plus ? 'with' : 'without'} a raised plus button after a tab switch`, 0, async (done: Function) => {
          const driver = await cylOpenLongPage();
          await cylReset(driver, style === 'FlatDesign' ? 'LiquidGlass' : style, style === 'FlatDesign', plus, 'video');
          await cylAssertEndsAboveBar(driver, 'cyl-lg-list', 'cyl-lg-list-last');
          done();
        });
      }
    }

    it('a Grid page ends at the Liquid Glass bar', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'photo');
      await cylAssertEndsAboveBar(driver, 'cyl-lg-grid', 'cyl-lg-grid-last');
      done();
    });

    it('a WaterFlow page ends at the Liquid Glass bar', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'message');
      await cylAssertEndsAboveBar(driver, 'cyl-lg-waterflow', 'cyl-lg-waterflow-last');
      done();
    });

    for (const style of ['LiquidGlass', 'Default']) {
      it(style === 'Default' ? 'a Scroll page reaches the screen bottom while the app hides the Default bar (the Default page pads 0 either way)' : `a Scroll page reaches the screen bottom while the app hides the ${style} bar`, 0, async (done: Function) => {
        const driver = await cylOpenLongPage();
        await cylReset(driver, style, false, true, 'home');
        const barTop: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
        await cylSetSwitch(driver, 'cyl-lg-hidden', true);
        await driver.delayMs(800);
        await cylAssertReachesBottom(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', barTop);
        await cylSetSwitch(driver, 'cyl-lg-hidden', false);
        await driver.delayMs(800);
        await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 2);
        done();
      });
    }

    it('a Scroll page reaches the bottom while the Default bar is hidden by scrolling (the Default page pads 0 either way)', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'Default', false, false, 'home');
      const barTop: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
      const container = await cylFind(driver, 'cyl-lg-scroll');
      const bounds: Rect = await container.getBounds();
      // [EN] Away from the end first: the page may still be at its end from an earlier case, where a scroll down moves nothing. [CN] 先离开末尾：页面可能还停在上一个用例的末尾，在那里向下滚动不会产生移动。
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      let barHidden = false;
      for (let i = 0; i < 2 && !barHidden; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 1500), bounds.left + 40, Math.round(bounds.top + 700), 8000);
        await driver.delayMs(800);
        const shownBar = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        barHidden = shownBar === null || shownBar === undefined;
        console.info(`[CYLLiquidGlassLongPage] after swipe ${i + 1}: bar hidden ${barHidden}`);
      }
      expect(barHidden).assertTrue();
      await cylAssertReachesBottom(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', barTop);
      done();
    });

    it('the last row is at the bar after a live style switch at the end of the page, after one more swipe when the page shrank', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylScrollToEnd(driver, 'cyl-lg-scroll');
      await cylSetSwitch(driver, 'cyl-lg-flat', true);
      await driver.delayMs(1000);
      let measure = await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last');
      cylAssertRowAtBarTop(measure);
      await cylSetSwitch(driver, 'cyl-lg-flat', false);
      await driver.delayMs(1000);
      // [EN] Liquid Glass's bar is taller: the page shrinks and keeps its scroll offset, so part of the last row is out of view until the page is scrolled on. [CN] 液态玻璃的 TabBar 更高：页面缩小但保持滚动偏移，因此在继续滚动之前最后一行有一部分不在视野内。
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1);
      done();
    });

    it('a Scroll page keeps no inset while the FlatDesign bar is hidden by scrolling, and ends at the bar again when it returns', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', true, false, 'home');
      const barTop: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
      const bounds: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      let barHidden = false;
      for (let i = 0; i < 2 && !barHidden; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 1500), bounds.left + 40, Math.round(bounds.top + 700), 8000);
        await driver.delayMs(800);
        const shownBar = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        barHidden = shownBar === null || shownBar === undefined;
      }
      expect(barHidden).assertTrue();
      await cylAssertReachesBottom(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', barTop, 2);
      // [EN] Scrolling the other way brings the bar back; its height is kept free again. [CN] 反向滚动使 TabBar 回来；其高度再次被保留。
      let barReturned = false;
      for (let i = 0; i < 2 && !barReturned; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
        await driver.delayMs(1500);
        const returnedBar = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        barReturned = returnedBar !== null && returnedBar !== undefined;
        console.info(`[CYLLiquidGlassLongPage] after swipe back ${i + 1}: bar returned ${barReturned}`);
      }
      expect(barReturned).assertTrue();
      // [EN] Minimize off, so the final scroll to the end cannot hide the bar again. [CN] 关闭缩小，使最后滚动到末尾时不会再次隐藏 TabBar。
      await cylSetSwitch(driver, 'cyl-lg-minimize', false);
      await driver.delayMs(800);
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 2);
      done();
    });

    it('opt-out FlatDesign bar hidden by scrolling: the inset and the callback are 0, and the bar height again when it returns', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', true, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const barHeight: number = await cylBarContainerHeightVp(driver);
      await cylAssertReportedInset(driver, barHeight);
      const bounds: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      // [EN] Away from the end first: the page may still be at its end from an earlier case, where a scroll down moves nothing. [CN] 先离开末尾：页面可能还停在上一个用例的末尾，在那里向下滚动不会产生移动。
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      let barHidden = false;
      for (let i = 0; i < 2 && !barHidden; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 1500), bounds.left + 40, Math.round(bounds.top + 700), 8000);
        await driver.delayMs(800);
        const shownBar = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        barHidden = shownBar === null || shownBar === undefined;
      }
      expect(barHidden).assertTrue();
      await cylAssertReportedInset(driver, 0);
      expect((await cylCallbackLast(driver)) === 0).assertTrue();
      // [EN] Scrolling the other way brings the bar back. [CN] 反向滚动使 TabBar 回来。
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      await driver.delayMs(1000);
      await cylAssertReportedInset(driver, barHeight);
      expect(Math.abs((await cylCallbackLast(driver)) - barHeight) <= 1).assertTrue();
      done();
    });

    it('the minimized Liquid Glass bar sits lower as a ball, stable over two reads, and the last row ends above the bar at the end', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      const expandedTop: number = await cylBarContainerTop(driver);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      // [EN] A short scroll down (not to the end) minimizes the bar to a ball, which sits lower and is shorter; scrolling on to the end keeps it a ball (measured on the emulator: bar top 2573 px at the end, the same as before). [CN] 向下短距离滚动（不到末尾）使 TabBar 缩小成球，球更低更矮；继续滚动到页面末尾时仍是球（模拟器实测：末尾时 TabBar 顶部为 2573 px，与之前相同）。
      const bounds: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      const density: number = display.getDefaultDisplaySync().densityPixels;
      let ballTop1: number = expandedTop;
      for (let i = 0; i < 3 && ballTop1 - expandedTop < 10 * density; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 1500), bounds.left + 40, Math.round(bounds.top + 700), 8000);
        await driver.delayMs(1000);
        ballTop1 = await cylBarContainerTop(driver);
        console.info(`[CYLLiquidGlassLongPage] after swipe ${i + 1}: bar container top ${ballTop1} px`);
      }
      await driver.delayMs(1000);
      const ballTop2: number = await cylBarContainerTop(driver);
      console.info(`[CYLLiquidGlassLongPage] bar container top: expanded ${expandedTop} px, ball ${ballTop1} px then ${ballTop2} px (${(ballTop1 - expandedTop) / density} vp lower)`);
      expect(ballTop1 - expandedTop >= 10 * density).assertTrue();
      expect(Math.abs(ballTop1 - ballTop2) <= 1).assertTrue();
      // [EN] At the end of the page the bar is read after it has settled, twice: it is still the ball (it is not expanded again), and the last row ends at the ball's top. [CN] 在页面末尾读取 TabBar 两次（已稳定）：它仍是球（没有再次展开），最后一行止于球的顶部。
      await cylScrollToEnd(driver, 'cyl-lg-scroll');
      await driver.delayMs(1000);
      const endTop1: number = await cylBarContainerTop(driver);
      await driver.delayMs(1000);
      const endTop2: number = await cylBarContainerTop(driver);
      console.info(`[CYLLiquidGlassLongPage] at the end of the page: bar top ${endTop1} px then ${endTop2} px (ball ${ballTop1} px, expanded ${expandedTop} px)`);
      expect(Math.abs(endTop1 - endTop2) <= 1).assertTrue();
      expect(Math.abs(endTop1 - ballTop1) <= 1).assertTrue();
      expect(endTop1 - expandedTop >= 10 * density).assertTrue();
      cylAssertRowAtBarTop(await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last'));
      done();
    });

    // [EN] The soft keyboard with the window resizing for it: the bar leaves the layout and the page keeps nothing free, so the page ends at the keyboard's top edge (taken from the window, not from the page, which a kept-free strip would shrink) and the last row at the page's bottom; after the keyboard closes the bar is back at its first position and the last row ends at its top.
    // [CN] 窗口为软键盘缩小时：TabBar 退出布局，页面不保留任何空间，因此页面止于键盘的上边缘（取自窗口而非页面：保留的空白带会使页面缩小），最后一行止于页面底部；键盘收起后 TabBar 回到原来的位置，最后一行止于其顶部。
    it('the keyboard resizes the window: the bar leaves the layout, and the bar and the last row are right again after the keyboard closes', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const barTop: number = await cylBarContainerTop(driver);
      const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      uiContext!.setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
      try {
        await (await cylFind(driver, 'cyl-lg-text')).click();
        await driver.delayMs(1500);
        const barWhileKeyboard = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        const barGone: boolean = barWhileKeyboard === null || barWhileKeyboard === undefined;
        console.info(`[CYLLiquidGlassLongPage] keyboard up: the bar is out of the layout: ${barGone}`);
        expect(barGone).assertTrue();
        await cylScrollToEnd(driver, 'cyl-lg-scroll', 2);
        const resized: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
        const row: Rect = await (await cylFind(driver, 'cyl-lg-scroll-last')).getBounds();
        const appWindow: window.Window = await window.getLastWindow(uiContext!.getHostContext()!);
        const keyboardTop: number = appWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD).bottomRect.top;
        console.info(`[CYLLiquidGlassLongPage] keyboard up: keyboard top ${keyboardTop} px, page bottom ${resized.bottom} px (before ${page.bottom} px), last row bottom ${row.bottom} px`);
        expect(page.bottom - resized.bottom >= 200).assertTrue();
        expect(Math.abs(keyboardTop - resized.bottom) <= 2 * display.getDefaultDisplaySync().densityPixels).assertTrue();
        cylAssertRowAtBarTop([row.bottom, resized.bottom]);
        cylAssertFullRow(row, 'cyl-lg-scroll-last');
        await driver.pressBack();
        await driver.delayMs(1500);
        const backTop: number = await cylBarContainerTop(driver);
        console.info(`[CYLLiquidGlassLongPage] keyboard closed: bar top ${backTop} px, before ${barTop} px`);
        expect(Math.abs(backTop - barTop) <= 1).assertTrue();
        await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1);
      } finally {
        // [EN] Dismisses a keyboard that a failed step left up; unlike pressBack it cannot pop the page. [CN] 收起失败步骤留下的键盘；与 pressBack 不同，它不会退出页面。
        uiContext!.getFocusController().clearFocus();
        uiContext!.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
      }
      done();
    });

    it('the last row ends at the bar again, at its first position, stable over two reads, after the minimized bar is restored', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      const expanded: number = await cylBarContainerTop(driver);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      await cylScrollToEnd(driver, 'cyl-lg-scroll');
      await cylSetSwitch(driver, 'cyl-lg-minimize', false);
      await driver.delayMs(1000);
      const restored1: number = await cylBarContainerTop(driver);
      await driver.delayMs(1000);
      const restored2: number = await cylBarContainerTop(driver);
      console.info(`[CYLLiquidGlassLongPage] bar container top: expanded ${expanded} px, restored ${restored1} px then ${restored2} px`);
      expect(Math.abs(restored1 - expanded) <= 1).assertTrue();
      expect(Math.abs(restored1 - restored2) <= 1).assertTrue();
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 2);
      done();
    });

    it('the last row ends above the bar in landscape (needs display rotation: only logs "landscape not checked" without it)', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      let rotated = false;
      try {
        await driver.setDisplayRotation(DisplayRotation.ROTATION_90);
        rotated = (await driver.getDisplayRotation()) === DisplayRotation.ROTATION_90;
      } catch (error) {
        console.info(`[CYLLiquidGlassLongPage] the display cannot rotate: ${JSON.stringify(error)}`);
      }
      try {
        if (rotated) {
          await driver.delayMs(1500);
          await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last');
        } else {
          console.info('[CYLLiquidGlassLongPage] landscape not checked');
        }
      } finally {
        if (rotated) {
          await driver.setDisplayRotation(DisplayRotation.ROTATION_0);
          await driver.delayMs(1000);
        }
      }
      done();
    });
  });
  describe('CYLLiquidGlassUnderBar', () => {
    it('opt-out Liquid Glass: the pages reach the bottom of the screen and the capsule stays where the default mode has it, and back', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      const capsule: number = (await (await cylFind(driver, 'cyl-tab-bar')).getBounds()).top;
      const container: Rect = await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds();
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await driver.delayMs(800);
      const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      const height: number = display.getDefaultDisplaySync().height;
      const optOutCapsule: number = (await (await cylFind(driver, 'cyl-tab-bar')).getBounds()).top;
      console.info(`[CYLLiquidGlassLongPage] opt-out: page bottom ${page.bottom} px of ${height} px, capsule top ${optOutCapsule} px (default ${capsule} px)`);
      expect(Math.abs(page.bottom - height) <= 1).assertTrue();
      expect(Math.abs(optOutCapsule - capsule) <= 1).assertTrue();
      // [EN] Back in the default mode the container is where it was. [CN] 回到默认模式后容器回到原处。
      await cylSetSwitch(driver, 'cyl-lg-under', false);
      await driver.delayMs(800);
      const after: Rect = await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds();
      console.info(`[CYLLiquidGlassLongPage] container ${container.top}-${container.bottom} px before, ${after.top}-${after.bottom} px after`);
      expect(Math.abs(after.top - container.top) <= 1 && Math.abs(after.bottom - container.bottom) <= 1).assertTrue();
      done();
    });

    it('opt-out Liquid Glass at the end of the page: 16 vp above the ball, and above the bar again after it is restored', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const expanded: number = await cylBarContainerTop(driver);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      await cylScrollToEnd(driver, 'cyl-lg-scroll');
      const ball: number = await cylBarContainerTop(driver);
      expect(ball - expanded >= 10 * display.getDefaultDisplaySync().densityPixels).assertTrue();
      cylAssertRowAtBarTop(await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last'), CYL_HOST_END_MARGIN_VP);
      await cylSetSwitch(driver, 'cyl-lg-minimize', false);
      const read1: number[] = await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last');
      await driver.delayMs(1000);
      const read2: number[] = await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last');
      console.info(`[CYLLiquidGlassLongPage] restored: row bottom ${read1[0]} then ${read2[0]} px, bar top ${read1[1]} then ${read2[1]} px`);
      expect(Math.abs(read1[0] - read2[0]) <= 1 && Math.abs(read2[1] - expanded) <= 1).assertTrue();
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1, CYL_HOST_END_MARGIN_VP);
      done();
    });

    it('opt-out Liquid Glass: taps reach the page rows beside and below the capsule, and the tab items still switch', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await driver.delayMs(800);
      const capsule: Rect = await (await cylFind(driver, 'cyl-tab-bar')).getBounds();
      const screen: display.Display = display.getDefaultDisplaySync();
      const points: number[][] = [[15, Math.round((capsule.top + capsule.bottom) / 2)], [Math.round(screen.width * 0.2), Math.round((capsule.bottom + screen.height) / 2)]];
      for (const point of points) {
        let expected: number = 0;
        for (let row = 1; row < 24 && expected === 0; row++) {
          const found = await driver.findComponent(ON.id(`cyl-lg-scroll-row-${row}`));
          if (found !== null && found !== undefined) {
            const bounds: Rect = await found.getBounds();
            if (point[1] >= bounds.top && point[1] < bounds.bottom) {
              expected = row;
            }
          }
        }
        await driver.click(point[0], point[1]);
        await driver.delayMs(800);
        const tapped: string = await (await cylFind(driver, 'cyl-lg-tapped')).getText();
        console.info(`[CYLLiquidGlassLongPage] tap at ${point[0]},${point[1]}: row under the point ${expected}, tapped ${tapped}`);
        expect(expected > 0 && tapped === `${expected}`).assertTrue();
      }
      await (await cylFind(driver, 'cyl-tab-video')).click();
      await driver.delayMs(800);
      await cylFind(driver, 'cyl-lg-list');
      await (await cylFind(driver, 'cyl-tab-home')).click();
      await driver.delayMs(800);
      await cylFind(driver, 'cyl-lg-scroll');
      done();
    });

    it('opt-out with the keyboard up: the inset and the callback are 0 and the page is resized; after it closes the bar height again', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const barTop: number = await cylBarContainerTop(driver);
      const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      uiContext!.setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
      try {
        await (await cylFind(driver, 'cyl-lg-text')).click();
        await driver.delayMs(1500);
        const barWhileKeyboard = await driver.findComponent(ON.id('cyl-tab-bar-container'));
        expect(barWhileKeyboard === null || barWhileKeyboard === undefined).assertTrue();
        await cylAssertReportedInset(driver, 0);
        expect((await cylCallbackLast(driver)) === 0).assertTrue();
        await cylScrollToEnd(driver, 'cyl-lg-scroll', 2);
        const resized: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
        const row: Rect = await (await cylFind(driver, 'cyl-lg-scroll-last')).getBounds();
        console.info(`[CYLLiquidGlassLongPage] keyboard up: page bottom ${resized.bottom} px (before ${page.bottom} px), last row bottom ${row.bottom} px`);
        expect(page.bottom - resized.bottom >= 200).assertTrue();
        cylAssertRowAtBarTop([row.bottom, resized.bottom], CYL_HOST_END_MARGIN_VP);
        cylAssertFullRow(row, 'cyl-lg-scroll-last');
        await driver.pressBack();
        await driver.delayMs(1500);
        expect(Math.abs((await cylBarContainerTop(driver)) - barTop) <= 1).assertTrue();
        await cylAssertReportedInset(driver, await cylBarContainerHeightVp(driver));
        await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1, CYL_HOST_END_MARGIN_VP);
      } finally {
        uiContext!.getFocusController().clearFocus();
        uiContext!.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
      }
      done();
    });

    it('a second opt-out controller that reports 0 takes the key; switching it to default or removing it gives the key back', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const barHeight: number = await cylBarContainerHeightVp(driver);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-second-under', true);
      await cylSetSwitch(driver, 'cyl-lg-second', true);
      await cylAssertReportedInset(driver, 0);
      await cylSetSwitch(driver, 'cyl-lg-second-under', false);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-second-under', true);
      await cylAssertReportedInset(driver, 0);
      await cylSetSwitch(driver, 'cyl-lg-second', false);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-second-under', false);
      done();
    });

    /** [EN] The scroll container and the last row of a tab's page. [CN] Tab 页面的滚动容器与最后一行。 */
    const pageIds = (tab: string): string[] => {
      const names: Map<string, string> = new Map<string, string>([['home', 'scroll'], ['video', 'list'], ['photo', 'grid'], ['message', 'waterflow']]);
      const name: string = names.get(tab) ?? 'scroll';
      return [`cyl-lg-${name}`, `cyl-lg-${name}-last`];
    };


    // [EN] drawsPagesUnderTabBar true and the host pads with 16 vp plus the reported inset: the last row ends 16 vp above the bar top and the
    //      reported inset is the bar's height. [CN] drawsPagesUnderTabBar 为 true 且宿主用 16 vp 加报告的内边距设置内边距：最后一行止于 TabBar 顶部之上 16 vp，报告的内边距是 TabBar 的高度。
    for (const style of ['LiquidGlass', 'FlatDesign']) {
      for (const plus of [false, true]) {
        for (const tab of ['home', 'video']) {
          it(`pages under the ${style} bar ${plus ? 'with' : 'without'} a plus button: the host pads with the reported inset on the ${tab} tab`, 0, async (done: Function) => {
            const driver = await cylOpenLongPage();
            await cylReset(driver, style === 'FlatDesign' ? 'LiquidGlass' : style, style === 'FlatDesign', plus, tab);
            await cylSetSwitch(driver, 'cyl-lg-under', true);
            await cylAssertReportedInset(driver, await cylBarContainerHeightVp(driver));
            await cylAssertEndsAboveBar(driver, pageIds(tab)[0], pageIds(tab)[1], 3, CYL_HOST_END_MARGIN_VP);
            done();
          });
        }
      }
    }

    for (const tab of ['photo', 'message']) {
      it(`pages under the Liquid Glass bar: the host pads with the reported inset on the ${tab} tab`, 0, async (done: Function) => {
        const driver = await cylOpenLongPage();
        await cylReset(driver, 'LiquidGlass', false, false, tab);
        await cylSetSwitch(driver, 'cyl-lg-under', true);
        await cylAssertReportedInset(driver, await cylBarContainerHeightVp(driver));
        await cylAssertEndsAboveBar(driver, pageIds(tab)[0], pageIds(tab)[1], 3, CYL_HOST_END_MARGIN_VP);
        done();
      });
    }

    it('pages under the bar and the host does not pad: the last row is covered by the bar (the contract of the opt-out)', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await cylSetSwitch(driver, 'cyl-lg-host-pads', false);
      await cylScrollToEnd(driver, 'cyl-lg-scroll');
      const measure: number[] = await cylRowBottomAndBarTop(driver, 'cyl-lg-scroll-last', false);
      const barHeight: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).bottom - measure[1];
      // [EN] No full-row check here (cylRowBottomAndBarTop is called with `false`): the host does not pad, so the last row is covered by design and may be partly under the bar; the row bottom is below the bar top by at least half the bar's height. [CN] 这里不做完整行检查（cylRowBottomAndBarTop 传入 `false`）：宿主不设内边距，最后一行按设计被盖住，可能部分在 TabBar 之下；行底部在 TabBar 顶部之下，至少为 TabBar 高度的一半。
      console.info(`[CYLLiquidGlassLongPage] covered: row bottom ${measure[0]} px, bar top ${measure[1]} px, bar height ${barHeight} px`);
      expect(measure[0] - measure[1] >= barHeight / 2).assertTrue();
      done();
    });

    it('the default mode: the key stays 0 and the last row ends at the bar top', 0, async (done: Function) => {
      // [EN] A fresh page: a live switch to the default mode gives the key to the newest surviving owner, so no page of an earlier case may be alive. [CN] 全新的页面：运行时切换到默认模式时键交给仍存活的最近拥有者，因此之前用例的页面不能还存活。
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylAssertReportedInset(driver, 0);
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last');
      done();
    });

    it('pages under the bar: a hidden bar reports 0, and the bar shown again reports its height', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const barHeight: number = await cylBarContainerHeightVp(driver);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-hidden', true);
      await driver.delayMs(800);
      await cylAssertReportedInset(driver, 0);
      expect((await cylCallbackLast(driver)) === 0).assertTrue();
      await cylSetSwitch(driver, 'cyl-lg-hidden', false);
      await driver.delayMs(800);
      await cylAssertReportedInset(driver, barHeight);
      expect(Math.abs((await cylCallbackLast(driver)) - barHeight) <= 1).assertTrue();
      done();
    });

    it('the opt-out switched live: false to true to false, the last row and the reported inset are right after each', 0, async (done: Function) => {
      // [EN] A fresh page: a live switch to the default mode gives the key to the newest surviving owner, so no page of an earlier case may be alive. [CN] 全新的页面：运行时切换到默认模式时键交给仍存活的最近拥有者，因此之前用例的页面不能还存活。
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylAssertReportedInset(driver, 0);
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      // [EN] Read after the switch: the opt-out bar's container can differ from the default mode's. [CN] 切换之后读取：开启 `drawsPagesUnderTabBar` 时 TabBar 容器可能与默认模式不同。
      await cylAssertReportedInset(driver, await cylBarContainerHeightVp(driver));
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 2, CYL_HOST_END_MARGIN_VP);
      await cylSetSwitch(driver, 'cyl-lg-under', false);
      await cylAssertReportedInset(driver, 0);
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1);
      done();
    });

    it('pages under the bar and a live style switch: FlatDesign reports the bar height, the Default bar reports 0', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await cylSetSwitch(driver, 'cyl-lg-flat', true);
      await cylAssertReportedInset(driver, await cylBarContainerHeightVp(driver));
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 2, CYL_HOST_END_MARGIN_VP);
      await cylSetSwitch(driver, 'cyl-lg-flat', false);
      await cylSetStyle(driver, 'Default');
      await cylAssertReportedInset(driver, 0);
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 1, CYL_HOST_END_MARGIN_VP);
      done();
    });

    it('pages under the minimized Liquid Glass bar: the reported inset and the callback value are the ball height, stable over two reads 1 s apart', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const expanded: number = await cylBarContainerHeightVp(driver);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      const bounds: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      await driver.swipe(bounds.left + 40, Math.round(bounds.top + 400), bounds.left + 40, Math.round(bounds.top + 1700), 8000);
      let ball: number = expanded;
      for (let i = 0; i < 3 && expanded - ball < 10; i++) {
        await driver.swipe(bounds.left + 40, Math.round(bounds.top + 1500), bounds.left + 40, Math.round(bounds.top + 700), 8000);
        await driver.delayMs(1000);
        ball = await cylBarContainerHeightVp(driver);
      }
      expect(expanded - ball >= 10).assertTrue();
      const read1: number = await cylReportedInset(driver);
      await driver.delayMs(1000);
      const read2: number = await cylReportedInset(driver);
      console.info(`[CYLLiquidGlassLongPage] expanded ${expanded} vp, ball ${ball} vp, reported ${read1} then ${read2} vp`);
      expect(Math.abs(read1 - ball) <= 1).assertTrue();
      expect(Math.abs(read1 - read2) <= 1).assertTrue();
      expect(Math.abs((await cylCallbackLast(driver)) - ball) <= 1).assertTrue();
      done();
    });

    it('the callback ran once with 0 when the controller started in the default mode', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      expect((await cylCallbackCalls(driver)) === 1).assertTrue();
      expect((await cylCallbackLast(driver)) === 0).assertTrue();
      // [EN] The case before leaves the pages under the bar, so the key held the bar height: the old page released it as it went away, in whichever order the pages ran. [CN] 前一个用例让页面延伸到 TabBar 下方，键中是 TabBar 的高度：旧页面消失时释放了它，无论两个页面的运行顺序如何。
      expect((await cylReportedInset(driver)) === 0).assertTrue();
      done();
    });

    it('the callback gets the bar height after the opt-out is switched on, and at least two calls in all', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const barHeight: number = await cylBarContainerHeightVp(driver);
      console.info(`[CYLLiquidGlassLongPage] callback: ${await cylCallbackCalls(driver)} calls, last ${await cylCallbackLast(driver)} vp, bar ${barHeight} vp`);
      expect((await cylCallbackCalls(driver)) >= 2).assertTrue();
      expect(Math.abs((await cylCallbackLast(driver)) - barHeight) <= 1).assertTrue();
      done();
    });

    it('opt-out with the System style: the bar covers nothing (reported 0) and the last row ends 16 vp above it', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'System', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await cylAssertReportedInset(driver, 0);
      await cylAssertEndsAboveBar(driver, 'cyl-lg-scroll', 'cyl-lg-scroll-last', 3, CYL_HOST_END_MARGIN_VP);
      done();
    });

    // [EN] The key is one per app: a second controller in the default mode starts and goes away while the opt-out controller is on screen; the key keeps the bar height.
    // [CN] 此键每个 App 只有一个：第二个默认模式的控制器在开启 `drawsPagesUnderTabBar` 的控制器显示时启动并消失；键保持为 TabBar 高度。
    it('a second default-mode controller that starts and goes away does not overwrite the key of the opt-out controller', 0, async (done: Function) => {
      const driver = await cylOpenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      const barHeight: number = await cylBarContainerHeightVp(driver);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-second', true);
      await driver.delayMs(800);
      await cylAssertReportedInset(driver, barHeight);
      await cylSetSwitch(driver, 'cyl-lg-second', false);
      await driver.delayMs(800);
      await cylAssertReportedInset(driver, barHeight);
      done();
    });

    // [EN] The page is in the middle after the minimizing swipe (rows 7 to 19 are laid out, row 18 under the ball), so an upward swipe can move it: one that starts on the ball does not (the ball takes it),
    //      the same swipe from x = 700 px at the same height does (row 18 moves up by more than 300 px). Both must differ, so the ball is really hit.
    // [CN] 缩小滑动之后页面处于中部（第 7 至 19 行已布局，第 18 行在球下方），所以向上滑动可以移动它：从球上开始的滑动不会（球接收触摸），从同一高度 x = 700 px 开始的同样滑动会（第 18 行上移超过 300 px）。二者必须不同，说明球确实被命中。
    it('a swipe that starts on the minimized ball does not scroll the page, one beside it does', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      await driver.swipe(40, page.top + 800, 40, page.top + 100, 2000);
      await driver.delayMs(1500);
      const ball: Rect = await (await cylFind(driver, 'cyl-tab-bar')).getBounds();
      const x: number = Math.round((ball.left + ball.right) / 2);
      const y: number = Math.round((ball.top + ball.bottom) / 2);
      const rowBefore: Rect = await (await cylFind(driver, 'cyl-lg-scroll-row-18')).getBounds();
      await driver.swipe(x, y, x, y - 600, 2000);
      await driver.delayMs(1500);
      const rowAfterBall: Rect = await (await cylFind(driver, 'cyl-lg-scroll-row-18')).getBounds();
      console.info(`[CYLLiquidGlassLongPage] swipe up 600 px from the ball (${x}, ${y}): row 18 top ${rowBefore.top} -> ${rowAfterBall.top} px`);
      await driver.swipe(700, y, 700, y - 600, 2000);
      await driver.delayMs(1500);
      const rowAfterBeside: Rect = await (await cylFind(driver, 'cyl-lg-scroll-row-18')).getBounds();
      console.info(`[CYLLiquidGlassLongPage] swipe up 600 px beside the ball (700, ${y}): row 18 top ${rowAfterBall.top} -> ${rowAfterBeside.top} px`);
      expect(Math.abs(rowAfterBall.top - rowBefore.top)).assertLess(20);
      expect(rowAfterBall.top - rowAfterBeside.top).assertLarger(300);
      done();
    });

    // [EN] The minimized ball takes the touch that starts on it (iOS-like): a ball-sized Block layer (`cyl-glass-ball-hit`, `cylBallTakesTouch`) lies under the touch-transparent container; a click at the ball's centre must not
    //      tap the row under it; clicks beside the ball and swipes that start outside it keep reaching the pages. A swipe that starts on the ball is covered by the case above.
    // [CN] 缩小成球的 TabBar 接收从它上面开始的触摸（与 iOS 相同）：球大小的 Block 层（`cyl-glass-ball-hit`，`cylBallTakesTouch`）位于触摸透明的容器之下；点击球心不得点到其下的行；点击球旁边以及从球之外开始的滑动仍传给页面。
    //      从球上开始的滑动由上面的用例覆盖。
    it('the minimized ball takes the click: the row under it is not tapped, a click beside the capsule still reaches its row', 0, async (done: Function) => {
      const driver = await cylReopenLongPage();
      await cylReset(driver, 'LiquidGlass', false, false, 'home');
      await cylSetSwitch(driver, 'cyl-lg-under', true);
      await cylSetSwitch(driver, 'cyl-lg-minimize', true);
      // [EN] One slow swipe (2000 px/s) that minimizes the bar and leaves rows under the ball: at the end of the page the end padding sits under the ball and there is no
      //      row to tap, and after a fast fling (8000 px/s) the page still scrolls, so a click only stops it and taps no row. [CN] 一次慢速滑动（2000 px/s）：使 TabBar 缩小并让球下方仍有行；页面末尾时球下方是末尾内边距，没有可点击的行；快速甩动（8000 px/s）后页面仍在滚动，点击只会让它停下而不会点到行。
      const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
      await driver.swipe(40, page.top + 800, 40, page.top + 100, 2000);
      await driver.delayMs(1500);
      const collapsedHeight: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
      const ball: Rect = await (await cylFind(driver, 'cyl-tab-bar')).getBounds();
      const x: number = Math.round((ball.left + ball.right) / 2);
      const y: number = Math.round((ball.top + ball.bottom) / 2);
      // [EN] The hit layer sits exactly on the ball (within 3 px). [CN] 命中图层与球完全重合（误差 3 px 内）。
      const layer: Rect = await (await cylFind(driver, 'cyl-glass-ball-hit')).getBounds();
      expect(Math.abs(layer.left - ball.left) <= 3 && Math.abs(layer.right - ball.right) <= 3 && Math.abs(layer.top - ball.top) <= 3 && Math.abs(layer.bottom - ball.bottom) <= 3).assertTrue();
      expect((await (await cylFind(driver, 'cyl-lg-tapped')).getText()) === '0').assertTrue();
      await driver.click(x, y);
      await driver.delayMs(1000);
      const tappedAfterBall: string = await (await cylFind(driver, 'cyl-lg-tapped')).getText();
      const topAfterBall: number = (await (await cylFind(driver, 'cyl-tab-bar-container')).getBounds()).top;
      console.info(`[CYLLiquidGlassLongPage] ball ${JSON.stringify(ball)} click (${x}, ${y}): row tapped "${tappedAfterBall}", container top ${collapsedHeight} -> ${topAfterBall} px`);
      expect(tappedAfterBall === '0').assertTrue();
      // [EN] Controls: a click at the ball's height but at x = 700 px (clear of the ball) must tap the row there; one 15 px from the left edge is logged only (the system gesture zone may take it).
      //      Without a working control, the first assertion could be green only because no click reaches any row.
      // [CN] 对照：与球同高、x = 700 px（避开球）的点击必须点到该处的行；距左边缘 15 px 的点击只记录（系统手势区可能吞掉它）。没有有效的对照，第一个断言可能只是因为没有任何点击到达行而通过。
      await driver.click(15, y);
      await driver.delayMs(800);
      console.info(`[CYLLiquidGlassLongPage] click at the left edge (15, ${y}): row tapped "${await (await cylFind(driver, 'cyl-lg-tapped')).getText()}"`);
      await driver.click(700, y);
      await driver.delayMs(800);
      const tappedBeside: string = await (await cylFind(driver, 'cyl-lg-tapped')).getText();
      console.info(`[CYLLiquidGlassLongPage] click beside the ball (700, ${y}): row tapped "${tappedBeside}"`);
      expect(tappedBeside !== '0').assertTrue();
      done();
    });
    // [EN] The capsule keeps its designed fill after a touch: the fill of `cyl-tab-bar` is read after the reset, after a click on the selected tab, after a click on another tab, back on the first tab, minimized and expanded,
    //      and must be the designed colour of the mode and the option at each of the six reads. While the Row chain was a second writer, the fill became `#00000000` when the chain ran again (a tap; the switches of
    //      the reset too). One case per colour mode and option state (each stays under the 15 s limit); the colour mode is the app's `cyl_colorMode`, put back afterwards.
    // [CN] 胶囊在触摸之后保持设计的填充：在重置后、点击已选中的 Tab 后、点击另一个 Tab 后、回到第一个 Tab 后、缩小后与展开后读取 `cyl-tab-bar` 的填充，六次读取都必须是该模式与该选项的设计颜色。
    //      当 Row 链是第二个写入者时，链重新执行（点击；重置时的开关也会）后填充变为 `#00000000`。每种颜色模式与选项状态一个用例（各自不超过 15 秒限制）；颜色模式为 App 的 `cyl_colorMode`，之后恢复。
    for (const mode of ['light', 'dark']) {
      for (const under of [false, true]) {
        it(`the glass capsule keeps its fill after a tap and after minimize: ${mode}, pages under the bar ${under ? 'on' : 'off'}`, 0, async (done: Function) => {
          // [EN] The designed fill: dark #C21C1C1E; light #DBFAFAFC, or #C7FAFAFC with the option on (the clearer tint). [CN] 设计的填充：深色 #C21C1C1E；浅色 #DBFAFAFC，开启选项时 #C7FAFAFC（更清透的着色）。
          const expected: string = mode === 'dark' ? '#C21C1C1E' : (under ? '#C7FAFAFC' : '#DBFAFAFC');
          const before: string | undefined = AppStorage.get<string>('cyl_colorMode');
          AppStorage.setOrCreate('cyl_colorMode', mode);
          const fills: string[] = [];
          const steps: string[] = [];
          try {
            const driver = await cylReopenLongPage();
            await cylReset(driver, 'LiquidGlass', false, false, 'home');
            await cylSetSwitch(driver, 'cyl-lg-under', under);
            await driver.delayMs(500);
            const read = async (step: string): Promise<void> => {
              const fill: string = cylBackground('cyl-tab-bar');
              fills.push(fill);
              steps.push(step);
              console.info(`[CYLLiquidGlassLongPage] capsule fill ${mode} option ${under}: ${step} ${fill}`);
            };
            await read('after the reset');
            await (await cylFind(driver, 'cyl-tab-home')).click();
            await driver.delayMs(400);
            await read('after a click on the selected tab');
            await (await cylFind(driver, 'cyl-tab-video')).click();
            await driver.delayMs(400);
            await read('after a click on another tab');
            // [EN] The switches live on the Home page: back to it before minimizing. [CN] 开关在首页上：缩小之前回到首页。
            await (await cylFind(driver, 'cyl-tab-home')).click();
            await driver.delayMs(400);
            await read('back on the first tab');
            const expandedHeight: number = await cylBarContainerHeightVp(driver);
            await cylSetSwitch(driver, 'cyl-lg-minimize', true);
            const page: Rect = await (await cylFind(driver, 'cyl-lg-scroll')).getBounds();
            // [EN] Precondition as in the ball case: the bar container really shrank (retry the swipe up to 3 times). [CN] 前置条件与球用例相同：TabBar 容器确实缩小了（最多重试 3 次滑动）。
            let height: number = expandedHeight;
            for (let i = 0; i < 3 && expandedHeight - height < 10; i++) {
              await driver.swipe(40, page.top + 800, 40, page.top + 100, 2000);
              await driver.delayMs(700);
              height = await cylBarContainerHeightVp(driver);
            }
            expect(expandedHeight - height >= 10).assertTrue();
            await read('minimized');
            for (let i = 0; i < 3 && Math.abs(height - expandedHeight) > 1; i++) {
              await driver.swipe(40, page.top + 100, 40, page.top + 800, 2000);
              await driver.delayMs(700);
              height = await cylBarContainerHeightVp(driver);
            }
            expect(Math.abs(height - expandedHeight) <= 1).assertTrue();
            await read('expanded');
          } finally {
            cylRestoreColorMode(before);
          }
          expect(fills.length).assertEqual(6);
          for (let i = 0; i < fills.length; i++) {
            console.info(`[CYLLiquidGlassLongPage] capsule fill check ${steps[i]} ${fills[i]} expected ${expected}`);
            expect(fills[i]).assertEqual(expected);
          }
          done();
        });
      }
    }
    // [EN] FlatDesign paints its colour twice, on the row and on the bar's container: the app tint on both, else the default of the mode (the row a translucent one over the opaque one of the container). Read at the start,
    //      after a click on the selected tab, and after Liquid Glass and back, where a row that lost its tint would show. The page starts with `cylLaunchFlat` and `cylLaunchBarTint`, the keys of the demo's launch switches.
    // [CN] FlatDesign 绘制其颜色两次：在 Row 上和 TabBar 的容器上。有 App 着色时两者都是该着色，否则为该模式的默认颜色（Row 为半透明，叠在容器的不透明颜色之上）。在启动时、点击已选中的 Tab 后，以及切换到液态玻璃再切回后读取，
    //      Row 若丢失着色会在此显现。页面以 `cylLaunchFlat` 与 `cylLaunchBarTint`（演示启动开关的键）启动。
    for (const mode of ['light', 'dark']) {
      for (const tint of ['', '#17203ACC', '#FF203ACC']) {
        it(`the FlatDesign bar paints its colour on the row and on the container: ${mode}, app tint ${tint === '' ? 'none' : (tint.startsWith('#FF') ? 'opaque' : 'translucent')}`, 0, async (done: Function) => {
          const row: string = tint !== '' ? tint : (mode === 'dark' ? '#B31C1C1E' : '#BFF9F9F9');
          const container: string = tint !== '' ? tint : (mode === 'dark' ? '#FF1C1C1E' : '#FFF9F9F9');
          const before: string | undefined = AppStorage.get<string>('cyl_colorMode');
          AppStorage.setOrCreate('cyl_colorMode', mode);
          AppStorage.setOrCreate('cylLaunchFlat', true);
          AppStorage.setOrCreate('cylLaunchBarTint', tint);
          const fills: string[] = [];
          try {
            const driver = await cylReopenLongPage();
            const read = (step: string): void => {
              const fill: string = `${cylBackground('cyl-tab-bar')} ${cylBackground('cyl-tab-bar-container')}`;
              fills.push(fill);
              console.info(`[CYLLiquidGlassLongPage] FlatDesign fill ${mode} tint "${tint}": ${step} ${fill}`);
            };
            read('at the start');
            await (await cylFind(driver, 'cyl-tab-home')).click();
            await driver.delayMs(400);
            read('after a click on the selected tab');
            await cylSetSwitch(driver, 'cyl-lg-flat', false);
            await cylSetSwitch(driver, 'cyl-lg-flat', true);
            read('after Liquid Glass and back');
          } finally {
            AppStorage.setOrCreate('cylLaunchFlat', false);
            AppStorage.setOrCreate('cylLaunchBarTint', '');
            cylRestoreColorMode(before);
          }
          expect(fills.length).assertEqual(3);
          for (const fill of fills) {
            expect(fill).assertEqual(`${row} ${container}`);
          }
          done();
        });
      }
    }
  });
}
