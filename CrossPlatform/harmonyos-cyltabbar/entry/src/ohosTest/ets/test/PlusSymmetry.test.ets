import { describe, it } from '@ohos/hypium';
import { display, window } from '@kit.ArkUI';
import { i18n } from '@kit.LocalizationKit';
import { Driver, ON, Rect } from '@kit.TestKit';
import { inputMethod } from '@kit.IMEKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { cyl_reportScroll, cyl_resetTabOrder, CYLBadgeAppearance, CYLOffset, CYLSetLocalizationLanguage } from 'cyl-tab-bar-controller';
import { CYL_SYMMETRY_LIVE, CYL_SYMMETRY_SETTINGS, CYL_SYMMETRY_TEST_KEY } from '../testability/PlusSymmetrySettings';
import { cylClick, cylExpect, cylExpectNear, cylOpenScreen, cylText, cylWaitText } from './ParityTestSupport';

/**
 * [EN] The fixture page with its default settings (5 tabs, symmetric) and `words` (PlusSymmetrySettings): a new controller,
 *      without the card or sheet of an earlier case.
 * [CN] 默认设置（5 个 Tab，对称）加 `words`（PlusSymmetrySettings）的夹具页面：新的控制器，不带之前用例的卡片或面板。
 */
async function cylOpenSymmetry(words: string = ''): Promise<Driver> {
  AppStorage.setOrCreate(CYL_SYMMETRY_LIVE, false);
  AppStorage.setOrCreate(CYL_SYMMETRY_SETTINGS, `${Date.now()} ${words}`);
  const driver = await cylOpenScreen('testability/pages/PlusSymmetryFixture', 'symmetry-reset');
  await driver.waitForComponent(ON.id('cyl-tab-sym-0'), 1000);
  await cylStill(driver, 'cyl-tab-sym-0');
  return driver;
}

/**
 * [EN] The bounds of `id`, or undefined when it is not there, also when it goes between the lookup and the read (the bar takes a
 *      new order). Only the error of a lost component (17000004) is caught.
 * [CN] `id` 的边界；不存在时返回 undefined，查找与读取之间消失（TabBar 换成新顺序）时也一样。只捕获组件丢失的错误（17000004）。
 */
async function cylBoundsNow(driver: Driver, id: string): Promise<Rect | undefined> {
  const component = await driver.findComponent(ON.id(id));
  if (component === null || component === undefined) {
    return undefined;
  }
  try {
    return await component.getBounds();
  } catch (error) {
    if ((error as BusinessError).code !== 17000004) {
      throw error as Error;
    }
    return undefined;
  }
}

/** [EN] The bounds of `id` once two reads 100 ms apart agree (it has stopped moving). [CN] 间隔 100 ms 的两次读取一致（停止移动）后 `id` 的边界。 */
async function cylStill(driver: Driver, id: string): Promise<Rect> {
  let last: Rect | undefined = undefined;
  for (let i = 0; i < 15; i++) {
    const now: Rect | undefined = await cylBoundsNow(driver, id);
    if (now !== undefined) {
      if (last !== undefined && now.left === last.left && now.top === last.top) {
        return now;
      }
      last = now;
    }
    await driver.delayMs(100);
  }
  cylExpect(`${id} at rest`, false, last === undefined ? 'not found' : 'still moving');
  return last!;
}

function cylX(rect: Rect): number {
  return Math.round((rect.left + rect.right) / 2);
}

function cylY(rect: Rect): number {
  return Math.round((rect.top + rect.bottom) / 2);
}

/** [EN] Of the demo's tabs, those on screen under `prefix`, in reading order: along x, or down when `vertical`. [CN] 演示 Tab 中以 `prefix` 显示在屏幕上的部分，按 x 顺序，`vertical` 时自上而下。 */
async function cylOrder(driver: Driver, prefix: string, vertical: boolean): Promise<string> {
  const found: string[] = [];
  const places: number[] = [];
  for (let i = 0; i < 5; i++) {
    const rect: Rect | undefined = await cylBoundsNow(driver, `${prefix}sym-${i}`);
    if (rect !== undefined) {
      const place = vertical ? rect.top : rect.left;
      let at = 0;
      while (at < places.length && places[at] < place) {
        at++;
      }
      places.splice(at, 0, place);
      found.splice(at, 0, `sym-${i}`);
    }
  }
  return found.join(' ');
}

/** [EN] Waits, at most about 1.5 s, until the bar shows `expected`. [CN] 最多等待约 1.5 秒直到 TabBar 显示 `expected`。 */
async function cylWaitBar(driver: Driver, expected: string): Promise<void> {
  let order = await cylOrder(driver, 'cyl-tab-', false);
  for (let i = 0; i < 6 && order !== expected; i++) {
    await driver.delayMs(150);
    order = await cylOrder(driver, 'cyl-tab-', false);
  }
  cylExpect('the tabs of the bar', order === expected, `${order} is not ${expected}`);
}

async function cylOpenMoreSheet(driver: Driver): Promise<void> {
  await cylClick(driver, 'cyl-tab-more');
  await cylWaitFor(driver, 'cyl.moreSheet.done', true);
  await cylStill(driver, 'cyl.moreSheet.done');
}

async function cylDone(driver: Driver): Promise<void> {
  await cylClick(driver, 'cyl.moreSheet.done');
  await cylWaitFor(driver, 'cyl.moreSheet', false);
}

/** [EN] Drags the sheet's row `from` to just above the middle of the row `onto`. [CN] 把面板行 `from` 拖到 `onto` 行中线偏上处。 */
async function cylDragRow(driver: Driver, from: string, onto: string): Promise<void> {
  const start = await cylStill(driver, `cyl.moreSheet.row.${from}`);
  const end = await cylStill(driver, `cyl.moreSheet.row.${onto}`);
  await driver.drag(cylX(start), cylY(start), cylX(start), Math.round(cylY(end) - (end.bottom - end.top) / 4), 800);
}

/** [EN] Drags the folded sym-3 up across the divider and returns the sheet's new order. [CN] 把折叠的 sym-3 向上拖过分隔行，返回面板的新顺序。 */
async function cylReorderInSheet(driver: Driver): Promise<string> {
  await cylOpenMoreSheet(driver);
  await cylDragRow(driver, 'sym-3', 'sym-2');
  await cylStill(driver, 'cyl.moreSheet.row.sym-3');
  const order = await cylOrder(driver, 'cyl.moreSheet.row.', true);
  cylExpect('the drag changed the order of the sheet', order.split(' ').length === 5 && order !== CYL_APP_ORDER, order);
  return order;
}

/** [EN] What the bar of five tabs shows for a sheet order: its first three. [CN] 五个 Tab 时 TabBar 显示面板顺序的前三个。 */
function cylBarOf(order: string): string {
  return order.split(' ').slice(0, 3).join(' ');
}

/** [EN] The soft keyboard, asked for from code: the card and the sheet leave no field to tap. [CN] 由代码请求软键盘：卡片与面板打开时没有可点击的输入框。 */
async function cylShowKeyboard(): Promise<void> {
  const config: inputMethod.TextConfig = {
    inputAttribute: { textInputType: inputMethod.TextInputType.TEXT, enterKeyType: inputMethod.EnterKeyType.NONE },
  };
  await inputMethod.getController().attach(true, config);
}

async function cylHideKeyboard(driver: Driver): Promise<void> {
  await inputMethod.getController().detach();
  // [EN] The bar is back once the keyboard's animation has ended. [CN] 键盘动画结束后 TabBar 返回。
  await driver.delayMs(800);
}

/** [EN] After the login: `identifier` is reported at `index` and its page shows. [CN] 登录之后：以 `index` 报告 `identifier`，其页面可见。 */
async function cylExpectChosen(driver: Driver, identifier: string, index: string): Promise<void> {
  const event = await cylWaitText(driver, 'symmetry-event', `didSelect ${identifier}`, 1500);
  cylExpect('the chosen tab is reported', event === `didSelect ${identifier}`, event);
  const at = await cylText(driver, 'symmetry-chosen-at');
  cylExpect('at its new index', at === index, at);
  await cylWaitFor(driver, `symmetry-page-${identifier}`, true);
}

/** [EN] The time of a case, for the 8 s limit. [CN] 用例耗时，用于核对 8 秒上限。 */
function cylElapsed(name: string, start: number): void {
  console.info(`[PlusSymmetry] elapsed ${name} ${Date.now() - start} ms`);
}

/** [EN] The rects of every node of the subtree that `matches`. [CN] 子树中所有符合 `matches` 的节点矩形。 */
function cylRects(node: Object, matches: (record: Record<string, Object>) => boolean, found: number[][]): void {
  const record = node as Record<string, Object>;
  if (matches(record)) {
    found.push(((record['$rect'] as string).match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value)));
  }
  for (const child of (record['$children'] ?? []) as Object[]) {
    cylRects(child, matches, found);
  }
}

function cylNodeId(record: Record<string, Object>): string {
  return String(((record['$attrs'] ?? record) as Record<string, Object>)['id']);
}

function cylNode(node: Object, id: string): Object | undefined {
  const record = node as Record<string, Object>;
  if (cylNodeId(record) === id) {
    return node;
  }
  for (const child of (record['$children'] ?? []) as Object[]) {
    const found = cylNode(child, id);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

/**
 * [EN] The dot of "More" is where the badge of a tab is: the same distance, to the same side, from the middle of its icon
 *      (2 vp tolerance), in both directions of layout. The dots are read from the component tree: "More" is one accessibility
 *      node.
 * [CN] 「更多」的红点与 Tab 角标位置一致：相对各自图标中心的方向与距离相同（容差 2 vp），两种布局方向都如此。红点从组件树读取：
 *      「更多」是一个无障碍节点。
 */
async function cylExpectDot(words: string, sameHeight: boolean = false): Promise<void> {
  const driver = await cylOpenSymmetry(words);
  const more = await cylStill(driver, 'cyl-tab-more');
  const first = await cylStill(driver, 'cyl-tab-sym-0');
  cylExpect('the direction of the bar', (cylX(more) < cylX(first)) === (words.indexOf('rtl') >= 0), `More ${more.left}, sym-0 ${first.left}`);
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  const tree = JSON.parse(uiContext.getFilteredInspectorTree(['id'])) as Object;
  const moreNode = cylNode(tree, 'cyl-tab-more');
  const tabNode = cylNode(tree, 'cyl-tab-sym-1');
  cylExpect('the tree has More and sym-1', moreNode !== undefined && tabNode !== undefined, 'not found');
  const circles: number[][] = [];
  cylRects(moreNode!, (record: Record<string, Object>) => record['$type'] === 'Circle', circles);
  cylExpect('three dots of the icon and the red dot', circles.length === 4, `${circles.length} circles`);
  circles.sort((a: number[], b: number[]) => (a[1] + a[3]) - (b[1] + b[3]));
  const icon = circles.slice(1).reduce((sum: number, rect: number[]) => sum + (rect[0] + rect[2]) / 2, 0) / 3;
  const dot = (circles[0][0] + circles[0][2]) / 2 - icon;
  const badges: number[][] = [];
  cylRects(tabNode!, (record: Record<string, Object>) => cylNodeId(record) === 'cyl-badge', badges);
  cylExpect('sym-1 has its badge', badges.length === 1, `${badges.length} badges`);
  const tab: number[][] = [];
  cylRects(tabNode!, (record: Record<string, Object>) => cylNodeId(record) === 'cyl-tab-sym-1', tab);
  const badge = (badges[0][0] + badges[0][2]) / 2 - (tab[0][0] + tab[0][2]) / 2;
  const density = display.getDefaultDisplaySync().densityPixels;
  const tolerance = 2 * density;
  console.info(`[PlusSymmetry] dot ${words}: More ${dot / density} vp from its icon, the tab badge ${badge / density} vp from its tab`);
  // [EN] Right to left a tab's badge floats away from its icon (an older fault of the bar, not of "More"): the dot is checked against its
  //      own icon, 15 vp: half the 26 vp icon plus 2. [CN] 从右到左时 Tab 角标偏离图标（TabBar 原有问题，与「更多」无关）：红点以自身图标为
  //      基准检查，15 vp：26 vp 图标的一半加 2。
  cylExpectNear('the dot of More from its icon', dot, words.indexOf('rtl') >= 0 ? 15 * density : badge, tolerance);
  if (sameHeight) {
    cylExpectNear('the height of the dot', (circles[0][1] + circles[0][3]) / 2, (badges[0][1] + badges[0][3]) / 2, tolerance);
  }
}

/** [EN] The long-press card of the second tab lies above it, spans its middle and closes. [CN] 第二个 Tab 的长按卡片位于其上方、跨过其中线并能关闭。 */
async function cylExpectCardIn(style: string): Promise<void> {
  const driver = await cylOpenSymmetry(style);
  const tab = await cylStill(driver, 'cyl-tab-sym-1');
  await cylLongPress(driver, 'cyl-tab-sym-1');
  await cylWaitFor(driver, 'cyl.tabCard.row.row2', true);
  const last = await cylStill(driver, 'cyl.tabCard.row.row2');
  const top = await cylStill(driver, 'cyl.tabCard.row.row1');
  cylExpect('the card is above its tab', last.bottom <= tab.top, `row bottom ${last.bottom}, tab top ${tab.top}`);
  const size = await driver.getDisplaySize();
  cylExpect('the card is on screen', top.top >= 0 && top.left >= 0 && top.right <= size.x, `${top.left}..${top.right}, ${top.top}`);
  cylExpect('the card spans the middle of its tab', last.left <= cylX(tab) && cylX(tab) <= last.right,
    `${last.left}..${last.right}, tab ${cylX(tab)}`);
  await driver.pressBack();
  await cylWaitFor(driver, 'cyl.tabCard.row.row2', false);
  await cylWaitFor(driver, 'cyl-tab-sym-1', true);
  cylExpect('nothing was selected', (await cylText(driver, 'symmetry-event')) === '-', 'an event');
}

/** [EN] The More sheet is docked at the bottom and closes. [CN] 「更多」面板停靠在底部并能关闭。 */
async function cylExpectSheetIn(style: string): Promise<void> {
  const driver = await cylOpenSymmetry(style);
  await cylOpenMoreSheet(driver);
  const sheet = await cylStill(driver, 'cyl.moreSheet');
  const size = await driver.getDisplaySize();
  cylExpect('the sheet is at the bottom', sheet.top > size.y * 0.25 && sheet.bottom >= size.y * 0.9,
    `${sheet.top}..${sheet.bottom} of ${size.y}`);
  await cylDone(driver);
  await cylWaitFor(driver, 'cyl-tab-more', true);
  cylExpect('nothing was selected', (await cylText(driver, 'symmetry-event')) === '-', 'an event');
}

/** [EN] The opacity the node `id` is drawn with: the product of its own and its ancestors'. [CN] 节点 `id` 的绘制不透明度：自身与各级祖先之积。 */
function cylDrawnOpacity(node: Object, id: string, above: number): number | undefined {
  const record = node as Record<string, Object>;
  const own = Number(((record['$attrs'] ?? record) as Record<string, Object>)['opacity'] ?? 1);
  const opacity = above * (Number.isFinite(own) ? own : 1);
  if (cylNodeId(record) === id) {
    return opacity;
  }
  for (const child of (record['$children'] ?? []) as Object[]) {
    const found = cylDrawnOpacity(child, id, opacity);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

function cylTree(attributes: string[]): Object {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  return JSON.parse(uiContext.getFilteredInspectorTree(attributes)) as Object;
}

const CYL_APP_ORDER: string = 'sym-0 sym-1 sym-2 sym-3 sym-4';

async function cylHas(driver: Driver, id: string): Promise<boolean> {
  const component = await driver.findComponent(ON.id(id));
  return component !== null && component !== undefined;
}

/** [EN] Waits, at most 1.5 s, until `id` is on screen (`present`) or gone. [CN] 最多等待 1.5 秒直到 `id` 出现或消失。 */
async function cylWaitFor(driver: Driver, id: string, present: boolean): Promise<void> {
  let has = await cylHas(driver, id);
  for (let i = 0; i < 10 && has !== present; i++) {
    await driver.delayMs(150);
    has = await cylHas(driver, id);
  }
  cylExpect(`${id} ${present ? 'on screen' : 'gone'}`, has === present, `present=${has}`);
}

async function cylLongPress(driver: Driver, id: string): Promise<void> {
  const component = await driver.findComponent(ON.id(id));
  cylExpect(`${id} on screen`, component !== null && component !== undefined, 'not found');
  await component.longClick();
}

/** [EN] The event came after the card and the sheet were gone. [CN] 事件发生在卡片与面板消失之后。 */
async function cylExpectAfterClose(driver: Driver): Promise<void> {
  const overlay = await cylText(driver, 'symmetry-overlay');
  cylExpect('after the card or sheet closed', overlay === 'gone', overlay);
}

/** [EN] Within 1 px of the bar's own center, with a long title on one side. [CN] 单侧长标题时，与 TabBar 中心相差不超过 1 px。 */
async function cylExpectCentered(styleSteps: number): Promise<void> {
  const driver = await cylOpenSymmetry();
  for (let i = 0; i < styleSteps; i++) {
    await cylClick(driver, 'symmetry-style');
  }
  await cylClick(driver, 'symmetry-long');
  await driver.delayMs(300);
  const plus = await (await driver.findComponent(ON.id('cyl-plus-button'))).getBoundsCenter();
  const bar = await (await driver.findComponent(ON.id('cyl-tab-bar-container'))).getBoundsCenter();
  // [EN] Off again before the assertion, which would skip it. [CN] 断言前关闭，否则失败时会跳过。
  await cylClick(driver, 'symmetry-long');
  cylExpectNear('PlusButton centre x', plus.x, bar.x, 1);
}

/** [EN] A swipe to the left across the first page. [CN] 在第一页上向左滑动。 */
async function cylSwipeForward(words: string): Promise<Driver> {
  const driver = await cylOpenSymmetry(words);
  const page = await cylStill(driver, 'symmetry-page-sym-0');
  const size = await driver.getDisplaySize();
  await driver.swipe(Math.round(size.x * 0.85), cylY(page), Math.round(size.x * 0.15), cylY(page), 2000);
  return driver;
}

/** [EN] A tap on `id` while the card of the second tab is open only closes it. [CN] 第二个 Tab 的卡片打开时点击 `id` 只关闭卡片。 */
async function cylExpectTapOnlyCloses(id: string): Promise<void> {
  const driver = await cylOpenSymmetry();
  // [EN] Read before the card opens: the bar is then hidden from the accessibility tree the driver reads.
  // [CN] 在卡片打开前读取：之后 TabBar 从驱动读取的无障碍树中隐藏。
  const other = await (await driver.findComponent(ON.id(id))).getBoundsCenter();
  await cylLongPress(driver, 'cyl-tab-sym-1');
  await cylWaitFor(driver, 'cyl.tabCard.row.row2', true);
  await driver.click(other.x, other.y);
  await cylWaitFor(driver, 'cyl.tabCard.row.row2', false);
  await driver.delayMs(300);
  cylExpect('nothing was selected or opened',
    (await cylText(driver, 'symmetry-event')) === '-' && !(await cylHas(driver, 'cyl.moreSheet')), 'an event');
}

export default function plusSymmetryTest() {
  describe('PlusSymmetry', () => {
    it('oddCountFoldsTheLastTwoAndCentersThePlusButton', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylWaitFor(driver, 'cyl-tab-more', true);
      cylExpect('two tabs are folded', !(await cylHas(driver, 'cyl-tab-sym-3')) && !(await cylHas(driver, 'cyl-tab-sym-4')), 'shown');
    });

    it('switchOffShowsEveryTabAndNoMore', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylClick(driver, 'symmetry-switch');
      await cylWaitFor(driver, 'cyl-tab-sym-4', true);
      await cylWaitFor(driver, 'cyl-tab-more', false);
    });

    it('evenCountHasNoMore', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylClick(driver, 'symmetry-tabs-minus');
      await cylWaitFor(driver, 'cyl-tab-sym-3', true);
      await cylWaitFor(driver, 'cyl-tab-more', false);
    });

    it('moreOpensTheSheetAndDoneChangesNoSelection', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylClick(driver, 'cyl-tab-more');
      await cylWaitFor(driver, 'cyl.moreSheet.done', true);
      await cylWaitFor(driver, 'cyl.moreSheet.row.sym-4', true);
      await cylClick(driver, 'cyl.moreSheet.done');
      await cylWaitFor(driver, 'cyl.moreSheet', false);
      // [EN] A selection made as the sheet disappears would come after its id is gone. [CN] 面板消失时的选中会晚于 id 消失。
      await driver.delayMs(500);
      cylExpect('nothing was selected', (await cylText(driver, 'symmetry-event')) === '-', 'an event');
    });

    it('aFoldedRowOfTheSheetIsSelectedAfterItCloses', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylClick(driver, 'cyl-tab-more');
      await cylWaitFor(driver, 'cyl.moreSheet.row.sym-4', true);
      await cylClick(driver, 'cyl.moreSheet.row.sym-4');
      cylExpect('the folded tab is selected',
        (await cylWaitText(driver, 'symmetry-event', 'didSelect sym-4', 1500)) === 'didSelect sym-4', 'not selected');
      await cylExpectAfterClose(driver);
    });

    it('aTapOnAnotherTabOnlyClosesTheCard', 0, async () => {
      await cylExpectTapOnlyCloses('cyl-tab-sym-2');
    });

    it('aTapOnTheCurrentTabOnlyClosesTheCard', 0, async () => {
      await cylExpectTapOnlyCloses('cyl-tab-sym-0');
    });

    it('aTapOnMoreOnlyClosesTheCard', 0, async () => {
      await cylExpectTapOnlyCloses('cyl-tab-more');
    });

    it('aTapOnThePlusButtonOnlyClosesTheCard', 0, async () => {
      await cylExpectTapOnlyCloses('cyl-plus-button');
    });

    it('backClosesTheCardAndStaysOnThePage', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row2', true);
      // [EN] A Back that comes while the card's layer is still opening is not passed to it: wait until it is at rest. [CN] 卡片图层仍在打开时的返回键不会传给它：等待其静止。
      await cylStill(driver, 'cyl.tabCard.row.row2');
      await cylStill(driver, 'cyl.tabCard.row.row1');
      await driver.pressBack();
      await cylWaitFor(driver, 'cyl.tabCard.row.row2', false);
      await cylWaitFor(driver, 'cyl-tab-sym-1', true);
    });

    it('thePlusButtonIsCenteredInTheClassicBar', 0, async () => {
      await cylExpectCentered(0);
    });

    it('thePlusButtonIsCenteredInFlatDesign', 0, async () => {
      await cylExpectCentered(1);
    });

    it('thePlusButtonIsCenteredInLiquidGlass', 0, async () => {
      await cylExpectCentered(2);
    });

    it('aCardRowActsAfterTheCardCloses', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row2', true);
      await cylClick(driver, 'cyl.tabCard.row.row2');
      cylExpect('the action ran', (await cylWaitText(driver, 'symmetry-event', 'action row2', 1500)) === 'action row2', 'no');
      const atAction = await cylText(driver, 'symmetry-at-action');
      cylExpect('the card was gone when the action ran', atAction === 'gone', atAction);
      await cylExpectAfterClose(driver);
      await cylWaitFor(driver, 'cyl.tabCard.row.row2', false);
    });

    it('thePlusButtonLongPressShowsTheCardAndDoesNotClick', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylLongPress(driver, 'cyl-plus-button');
      await cylWaitFor(driver, 'cyl.tabCard.row.create', true);
      // [EN] A click that follows the lift would close the card: give it time. [CN] 抬手后的点击会关闭卡片：留出时间。
      await driver.delayMs(400);
      await cylWaitFor(driver, 'cyl.tabCard.row.create', true);
      cylExpect('no selection from the lift', (await cylText(driver, 'symmetry-event')) === '-', 'an event');
    });

    it('moreLongPressListsTheFoldedTabs', 0, async () => {
      const driver = await cylOpenSymmetry();
      await cylLongPress(driver, 'cyl-tab-more');
      await cylWaitFor(driver, 'cyl.tabCard.row.sym-4', true);
      cylExpect('the sheet did not open', !(await cylHas(driver, 'cyl.moreSheet')), 'open');
      await cylClick(driver, 'cyl.tabCard.row.sym-4');
      cylExpect('the folded tab is selected',
        (await cylWaitText(driver, 'symmetry-event', 'didSelect sym-4', 1500)) === 'didSelect sym-4', 'not selected');
    });

    it('aRowChosenBeforeALoginThatChangesTheTabsIsSelected', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('login');
      await cylOpenMoreSheet(driver);
      await cylClick(driver, 'cyl.moreSheet.row.sym-4');
      await cylExpectChosen(driver, 'sym-4', '3');
      cylElapsed('aRowChosenBeforeALoginThatChangesTheTabsIsSelected', start);
    });

    it('aTabTappedBeforeALoginThatChangesTheTabsIsSelected', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('login');
      await cylClick(driver, 'cyl-tab-sym-2');
      await cylExpectChosen(driver, 'sym-2', '1');
      cylElapsed('aTabTappedBeforeALoginThatChangesTheTabsIsSelected', start);
    });

    it('aDraggedRowChangesTheSheetAndTheBarAndReportsOnce', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry();
      const order = await cylReorderInSheet(driver);
      await cylDone(driver);
      await cylWaitBar(driver, cylBarOf(order));
      const reported = await cylText(driver, 'symmetry-reorders');
      cylExpect('didReorderTabs came once, with the new order', reported === `1 ${order}`, reported);
      cylElapsed('aDraggedRowChangesTheSheetAndTheBarAndReportsOnce', start);
    });

    it('aSavedOrderComesBackAndResetRestoresTheAppOrder', 0, async () => {
      const start = Date.now();
      let driver = await cylOpenSymmetry('saving');
      try {
        // [EN] What an interrupted run may have left. [CN] 清除中断的运行可能遗留的顺序。
        cyl_resetTabOrder(CYL_SYMMETRY_TEST_KEY);
        await cylWaitBar(driver, 'sym-0 sym-1 sym-2');
        const order = await cylReorderInSheet(driver);
        await cylDone(driver);
        driver = await cylOpenSymmetry('saving');
        await cylWaitBar(driver, cylBarOf(order));
        await cylClick(driver, 'symmetry-restore');
        await cylWaitBar(driver, 'sym-0 sym-1 sym-2');
        const reported = await cylText(driver, 'symmetry-reorders');
        cylExpect('the reset is reported once', reported === `1 ${CYL_APP_ORDER}`, reported);
      } finally {
        cyl_resetTabOrder(CYL_SYMMETRY_TEST_KEY);
      }
      cylElapsed('aSavedOrderComesBackAndResetRestoresTheAppOrder', start);
    });

    it('thePlainListSelectsARowAndDoesNotDrag', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('plain');
      await cylOpenMoreSheet(driver);
      cylExpect('only the folded tabs are listed', !(await cylHas(driver, 'cyl.moreSheet.row.sym-0')), 'sym-0');
      await cylDragRow(driver, 'sym-4', 'sym-3');
      await cylStill(driver, 'cyl.moreSheet.row.sym-4');
      const order = await cylOrder(driver, 'cyl.moreSheet.row.', true);
      cylExpect('the drag moved nothing', order === 'sym-3 sym-4', order);
      await cylClick(driver, 'cyl.moreSheet.row.sym-4');
      await cylWaitFor(driver, 'cyl.moreSheet', false);
      cylExpect('the row is selected',
        (await cylWaitText(driver, 'symmetry-event', 'didSelect sym-4', 1500)) === 'didSelect sym-4', 'not selected');
      cylExpect('no order was reported', (await cylText(driver, 'symmetry-reorders')) === '0', 'a report');
      cylElapsed('thePlainListSelectsARowAndDoesNotDrag', start);
    });

    it('theDotOfMoreSitsAsATabBadgeLeftToRight', 0, async () => {
      const start = Date.now();
      await cylExpectDot('badged');
      cylElapsed('theDotOfMoreSitsAsATabBadgeLeftToRight', start);
    });

    it('aTapOverTheBarUnderTheSheetSelectsNothingThere', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('plain');
      const tab = await cylStill(driver, 'cyl-tab-sym-1');
      await cylOpenMoreSheet(driver);
      const sheet = await cylStill(driver, 'cyl.moreSheet');
      cylExpect('the sheet covers the tab', sheet.top < cylY(tab) && sheet.bottom > cylY(tab), `${sheet.top}..${sheet.bottom}`);
      // [EN] A row of the sheet may lie there: the tap is then that row's. [CN] 该处可能是面板的某一行：点击即属于该行。
      let row = '';
      for (const identifier of ['sym-3', 'sym-4']) {
        const rect = await cylStill(driver, `cyl.moreSheet.row.${identifier}`);
        if (rect.top <= cylY(tab) && cylY(tab) <= rect.bottom) {
          row = identifier;
        }
      }
      await driver.click(cylX(tab), cylY(tab));
      // [EN] Nothing to poll for: give a wrong selection the time to come. [CN] 无可轮询：留出时间让错误的选中出现。
      await driver.delayMs(500);
      if (row === '') {
        cylExpect('the sheet is still open', await cylHas(driver, 'cyl.moreSheet'), 'closed');
        await cylDone(driver);
      } else {
        await cylWaitFor(driver, 'cyl.moreSheet', false);
      }
      const expected = row === '' ? '-' : `didSelect ${row}`;
      const event = await cylWaitText(driver, 'symmetry-event', expected, 1000);
      cylExpect('the tab under the sheet was not selected', event === expected, event);
      cylElapsed('aTapOverTheBarUnderTheSheetSelectsNothingThere', start);
    });

    it('theCardOpensAboveItsTabAndClosesInFlatDesign', 0, async () => {
      const start = Date.now();
      await cylExpectCardIn('flat');
      cylElapsed('theCardOpensAboveItsTabAndClosesInFlatDesign', start);
    });

    it('theCardOpensAboveItsTabAndClosesInLiquidGlass', 0, async () => {
      const start = Date.now();
      await cylExpectCardIn('glass');
      cylElapsed('theCardOpensAboveItsTabAndClosesInLiquidGlass', start);
    });

    it('theMoreSheetOpensAtTheBottomAndClosesInFlatDesign', 0, async () => {
      const start = Date.now();
      await cylExpectSheetIn('flat');
      cylElapsed('theMoreSheetOpensAtTheBottomAndClosesInFlatDesign', start);
    });

    it('theMoreSheetOpensAtTheBottomAndClosesInLiquidGlass', 0, async () => {
      const start = Date.now();
      await cylExpectSheetIn('glass');
      cylElapsed('theMoreSheetOpensAtTheBottomAndClosesInLiquidGlass', start);
    });

    it('theCardIsDrawnAndATapInTheBottomStripClosesIt', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('glass');
      // [EN] Ours: below the capsule, above the gesture bar's inset. [CN] 属于本应用的区域：胶囊下方、手势条安全区上方。
      const bar = await cylStill(driver, 'cyl-tab-bar');
      const context = AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext()!;
      const indicator = (await window.getLastWindow(context)).getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR).bottomRect;
      const strip = Math.round((bar.bottom + indicator.top) / 2);
      cylExpect('there is a strip below the bar', indicator.top - bar.bottom >= 4, `bar ${bar.bottom}, inset ${indicator.top}`);
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      await cylStill(driver, 'cyl.tabCard.row.row1');
      // [EN] The open animation takes 200 ms. [CN] 打开动画 200 ms。
      await driver.delayMs(250);
      const drawn = cylDrawnOpacity(cylTree(['id', 'opacity']), 'cyl.tabCard.row.row1', 1);
      cylExpect('the card is visible, not only present', drawn !== undefined && drawn >= 0.99, `${drawn}`);
      const size = await driver.getDisplaySize();
      await driver.click(Math.round(size.x / 2), strip);
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', false);
      cylElapsed('theCardIsDrawnAndATapInTheBottomStripClosesIt', start);
    });

    it('aRouterPushRemovesTheCardAndTheBarStillWorks', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry();
      const tab = await cylStill(driver, 'cyl-tab-sym-2');
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      const router = AppStorage.get<UIContext>('cylTestUIContext')!.getRouter();
      await router.pushUrl({ url: 'testability/pages/PlusSymmetryFixture' });
      await driver.delayMs(400);
      router.back();
      await cylWaitFor(driver, 'cyl-tab-sym-2', true);
      await cylStill(driver, 'cyl-tab-sym-2');
      // [EN] One tap: a card left behind would take it. [CN] 只点一次：残留的卡片会吞掉它。
      await driver.click(cylX(tab), cylY(tab));
      const event = await cylWaitText(driver, 'symmetry-event', 'didSelect sym-2', 1000);
      cylExpect('the first tap selects', event === 'didSelect sym-2', event);
      cylElapsed('aRouterPushRemovesTheCardAndTheBarStillWorks', start);
    });

    it('theRaisedHoleIsOverThisPlusButtonWithAnotherControllerUnder', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry();
      // [EN] The page under keeps its controller, with the PlusButton in the middle; the one on top gets it first. [CN] 下层页面保留其控制器（PlusButton 居中）；上层页面的 PlusButton 移到首位。
      const router = AppStorage.get<UIContext>('cylTestUIContext')!.getRouter();
      await router.pushUrl({ url: 'testability/pages/PlusSymmetryFixture' });
      try {
        await driver.delayMs(400);
        await cylClick(driver, 'symmetry-switch');
        await cylClick(driver, 'symmetry-index');
        await driver.delayMs(400);
        const plus = await cylStill(driver, 'cyl-plus-button');
        await cylLongPress(driver, 'cyl-tab-sym-1');
        await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
        await driver.delayMs(400);
        // [EN] The raised part's hole is the gap of the veil's strip that is not the window's width. Measured from the veil's own
        //      left edge: the driver reports this layer shifted. [CN] 凸起部分的挖空是蒙层中不满窗口宽度的那一行里的缺口；以蒙层自身左边缘为基准：驱动报告的该图层有偏移。
        const pieces: Rect[] = [];
        for (const piece of await driver.findComponents(ON.id('cyl.tabCard.veil'))) {
          pieces.push(await piece.getBounds());
        }
        const left = Math.min(...pieces.map((rect: Rect) => rect.left));
        const right = Math.max(...pieces.map((rect: Rect) => rect.right));
        let from = left;
        let to = right;
        let strip = 0;
        for (const rect of pieces) {
          if (rect.right - rect.left < right - left) {
            strip++;
            from = rect.left === left ? rect.right : from;
            to = rect.right === right ? rect.left : to;
          }
        }
        const seen = `plus ${plus.left}..${plus.right}, hole ${from - left}..${to - left}, veil ${pieces.map((rect: Rect) => `[${rect.left},${rect.top},${rect.right},${rect.bottom}]`).join(' ')}`;
        console.info(`[PlusSymmetry] raised ${seen}`);
        const density = display.getDefaultDisplaySync().densityPixels;
        cylExpect('the veil has a strip for the raised part', strip > 0, seen);
        cylExpect('the raised hole is over this PlusButton', Math.abs(from - left - plus.left) <= 2 * density
          && Math.abs(to - left - plus.right) <= 2 * density, seen);
      } finally {
        router.back();
      }
      cylElapsed('theRaisedHoleIsOverThisPlusButtonWithAnotherControllerUnder', start);
    });

    it('aScrollThatHidesTheBarClosesTheCard', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('flat hides');
      // [EN] A new controller ignores scrolls that hide for 600 ms. [CN] 新控制器在 600 ms 内忽略导致隐藏的滚动。
      await driver.delayMs(700);
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      // [EN] The page scrolls from code: the card takes every touch. [CN] 由代码滚动页面：卡片会拦截所有触摸。
      // [EN] 0 is ignored; it makes the next value a change. [CN] 0 会被忽略；保证下一个值是变化。
      cyl_reportScroll(0);
      cyl_reportScroll(100);
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', false);
      await cylWaitFor(driver, 'cyl.tabCard.veil', false);
      await cylWaitFor(driver, 'cyl-tab-sym-1', false);
      cylElapsed('aScrollThatHidesTheBarClosesTheCard', start);
    });

    it('anOpenSheetShowsANewTitleDotAndEnabledState', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('badged');
      await cylOpenMoreSheet(driver);
      AppStorage.setOrCreate(CYL_SYMMETRY_LIVE, true);
      await driver.delayMs(400);
      const tree = cylTree(['id', 'content']);
      const renamed = cylNode(tree, 'cyl.moreSheet.row.sym-3');
      cylExpect('the row of sym-3', renamed !== undefined, 'not found');
      const texts: number[][] = [];
      cylRects(renamed!, (record: Record<string, Object>) => record['$type'] === 'Text'
        && ((record['$attrs'] ?? record) as Record<string, Object>)['content'] === 'changed', texts);
      cylExpect('the new title shows', texts.length === 1, `${texts.length}`);
      const dots: number[][] = [];
      cylRects(renamed!, (record: Record<string, Object>) => record['$type'] === 'Circle', dots);
      cylExpect('the new badge shows', dots.length === 1, `${dots.length}`);
      // [EN] The disabled row takes no choice. [CN] 禁用行不可选。
      await cylClick(driver, 'cyl.moreSheet.row.sym-4');
      await driver.delayMs(500);
      cylExpect('the sheet is still open', await cylHas(driver, 'cyl.moreSheet'), 'closed');
      await cylDone(driver);
      cylExpect('nothing was selected', (await cylText(driver, 'symmetry-event')) === '-', 'an event');
      cylElapsed('anOpenSheetShowsANewTitleDotAndEnabledState', start);
    });

    it('aKeyboardThatComesUpClosesTheCardAndTheBarStillWorks', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry();
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      await cylShowKeyboard();
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', false);
      await cylHideKeyboard(driver);
      await cylClick(driver, 'cyl-tab-sym-2');
      const event = await cylWaitText(driver, 'symmetry-event', 'didSelect sym-2', 1000);
      cylExpect('the first tap selects', event === 'didSelect sym-2', event);
      cylElapsed('aKeyboardThatComesUpClosesTheCardAndTheBarStillWorks', start);
    });

    it('aKeyboardThatComesUpClosesTheMoreSheet', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry();
      await cylOpenMoreSheet(driver);
      await cylShowKeyboard();
      await cylWaitFor(driver, 'cyl.moreSheet', false);
      await cylHideKeyboard(driver);
      await cylClick(driver, 'cyl-tab-sym-2');
      const event = await cylWaitText(driver, 'symmetry-event', 'didSelect sym-2', 1000);
      cylExpect('the first tap selects', event === 'didSelect sym-2', event);
      cylElapsed('aKeyboardThatComesUpClosesTheMoreSheet', start);
    });

    it('theKeyboardFocusIsBackInThePageAfterTheCard', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('probe');
      const context = AppStorage.get<UIContext>('cylTestUIContext')!;
      context.getFocusController().requestFocus('symmetry-focus');
      await driver.delayMs(300);
      const probe = await driver.findComponent(ON.id('symmetry-focus'));
      cylExpect('the control of the page has the focus before', await probe.isFocused(), 'not focused');
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      // [EN] A tap on the veil, away from the card: Back has its own case. [CN] 点击卡片之外的蒙层：返回键由另一个用例覆盖。
      const size = await driver.getDisplaySize();
      await driver.click(Math.round(size.x / 2), Math.round(size.y * 0.3));
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', false);
      await driver.delayMs(300);
      const after = await driver.findComponent(ON.id('symmetry-focus'));
      cylExpect('and has it again after the card', await after.isFocused(), 'not focused');
      cylElapsed('theKeyboardFocusIsBackInThePageAfterTheCard', start);
    });

    it('theGlassVeilHasAHoleAsHighAsTheBar', 0, async () => {
      const start = Date.now();
      const driver = await cylOpenSymmetry('glass');
      // [EN] Read before the card opens, which hides the bar from the driver. [CN] 在卡片打开前读取，打开后驱动读不到 TabBar。
      const bar = await cylStill(driver, 'cyl-tab-bar');
      const x = cylX(await cylStill(driver, 'cyl-tab-sym-0'));
      await cylLongPress(driver, 'cyl-tab-sym-1');
      await cylWaitFor(driver, 'cyl.tabCard.row.row1', true);
      await driver.delayMs(400);
      // [EN] Only that the veil has a hole, as high as the bar. Where it is cannot be told from this window (the driver reports the
      //      layer's pieces shifted): the position is covered by the Node test of cylBarMoved and by the pictures of the demo.
      // [CN] 只检查蒙层有挖空且高度等于 TabBar。挖空的位置在此窗口中无法判断（驱动报告的图层分块位置有偏移）：位置由
      //      cylBarMoved 的 Node 测试与演示截图覆盖。
      const column: Rect[] = [];
      for (const piece of await driver.findComponents(ON.id('cyl.tabCard.veil'))) {
        const rect = await piece.getBounds();
        if (rect.left <= x && x <= rect.right) {
          column.push(rect);
        }
      }
      column.sort((a: Rect, b: Rect) => a.top - b.top);
      let holeTop = column.length > 0 ? column[0].bottom : 0;
      let next = 1;
      while (next < column.length && column[next].top <= holeTop + 1) {
        holeTop = column[next].bottom;
        next++;
      }
      const height = next < column.length ? column[next].top - holeTop : 0;
      const seen = `bar ${bar.top}..${bar.bottom}, veil ${column.map((rect: Rect) => `${rect.top}..${rect.bottom}`).join(' ')}`;
      console.info(`[PlusSymmetry] veil ${seen}`);
      const density = display.getDefaultDisplaySync().densityPixels;
      cylExpect('the hole is as high as the bar', Math.abs(height - (bar.bottom - bar.top)) <= density, seen);
      cylElapsed('theGlassVeilHasAHoleAsHighAsTheBar', start);
    });

    it('aPageSwipeSkipsADisabledTab', 0, async () => {
      const driver = await cylSwipeForward('swipe offsecond');
      const event = await cylWaitText(driver, 'symmetry-event', 'didSelect sym-2', 1500);
      cylExpect('the swipe passed the disabled tab', event === 'didSelect sym-2', event);
    });

    it('aPageSwipeWithEveryOtherTabDisabledStays', 0, async () => {
      const driver = await cylSwipeForward('swipe offothers');
      // [EN] Nothing to poll for: give a wrong selection the time to come. [CN] 无可轮询：留出时间让错误的选中出现。
      await driver.delayMs(600);
      const event = await cylText(driver, 'symmetry-event');
      cylExpect('nothing was selected', event === '-', event);
    });

    it('theDotOfMoreFollowsTheBadgeOffset', 0, async () => {
      const start = Date.now();
      const kept: CYLOffset = CYLBadgeAppearance.globalAppearance.centerOffset;
      CYLBadgeAppearance.globalAppearance.centerOffset = { horizontal: -5, vertical: 3 };
      try {
        await cylExpectDot('badged', true);
      } finally {
        CYLBadgeAppearance.globalAppearance.centerOffset = kept;
      }
      cylElapsed('theDotOfMoreFollowsTheBadgeOffset', start);
    });

    it('theDotOfMoreSitsAsATabBadgeRightToLeft', 0, async () => {
      const start = Date.now();
      // [EN] The bar mirrors with the app's language, as in the demo's Arabic pictures. The setting outlives the case. [CN] TabBar 随 App 语言镜像，与演示的阿拉伯语截图相同。该设置在用例结束后仍然保留。
      const router = AppStorage.get<UIContext>('cylTestUIContext')!.getRouter();
      const kept = i18n.System.getAppPreferredLanguage();
      CYLSetLocalizationLanguage('ar');
      try {
        await router.replaceUrl({ url: 'testability/pages/PlusSymmetryFixture' });
        await cylExpectDot('badged rtl');
      } finally {
        CYLSetLocalizationLanguage(kept);
        await router.replaceUrl({ url: 'testability/pages/PlusSymmetryFixture' });
      }
      cylElapsed('theDotOfMoreSitsAsATabBadgeRightToLeft', start);
    });
  });
}
