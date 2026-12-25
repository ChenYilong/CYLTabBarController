import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { CYLSetLocalizationLanguage, cyl_reportScroll } from 'cyl-tab-bar-controller';
import { cylBounds, cylClick, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

const CYL_SW_URL: string = 'testability/pages/LiquidGlassSwitch';
const CYL_SW_PROBE: string = 'cyl-sw-state';

/**
 * [EN] Opens the fixture page, vetoes the tabs `veto` (comma separated, '' = none), makes the tab `login` need a login ('' = none; the user is then logged out), disables the tab `disabled` ('' = none), listens to long presses when `longPress` is true, gives the bar the height `barHeight` (vp) and tab A a cover when `cover` is true, and resets its counters and selection (a reset writes selectedIndex 0 from the parent).
 * [CN] 打开夹具页面，设置被拒绝的 Tab `veto`（以逗号分隔，'' 表示无），让 Tab `login` 需要登录（'' 表示无，此时用户未登录），禁用 Tab `disabled`（'' 表示无），`longPress` 为 true 时监听长按，把 TabBar 高度设为 `barHeight`（vp），`cover` 为 true 时为 Tab A 设置封面图，并重置计数与选中项（重置由父组件写入 selectedIndex 0）。
 */
async function cylOpenSwitch(veto: string, login: string = '', disabled: string = '', longPress: boolean = false, barHeight: number = 56, cover: boolean = false, badge: string = ''): Promise<Driver> {
  AppStorage.setOrCreate('cylTestSwVeto', veto);
  AppStorage.setOrCreate('cylTestSwDisabled', disabled);
  AppStorage.setOrCreate('cylTestSwLogin', login);
  AppStorage.setOrCreate('cylTestSwLongPress', longPress);
  AppStorage.setOrCreate('cylTestSwHeight', barHeight);
  AppStorage.setOrCreate('cylTestSwCover', cover);
  AppStorage.setOrCreate('cylTestSwBadge', badge);
  const driver = await cylOpenScreen(CYL_SW_URL, CYL_SW_PROBE);
  await cylClick(driver, 'cyl-sw-reset');
  await driver.delayMs(1500);
  return driver;
}

/** [EN] The readout label `cyl-sw-state`. [CN] 读数标签。 */
async function cylReadout(driver: Driver): Promise<string> {
  return await cylText(driver, CYL_SW_PROBE);
}

/**
 * [EN] Whether the bar is minimized into a ball: its width is under a quarter of the display (expanded it fills the display less the side margins).
 * [CN] TabBar 是否已缩小成球：宽度小于屏幕的四分之一（展开时为屏幕宽度减去两侧边距）。
 */
async function cylBarMinimized(driver: Driver): Promise<boolean> {
  const bar = await cylBounds(driver, 'cyl-tab-bar');
  const display = await driver.getDisplaySize();
  return (bar.right - bar.left) < display.x / 4;
}

/** [EN] Waits up to `timeoutMs` for the bar to be minimized (true) or expanded (false); returns the last state. [CN] 等待 TabBar 缩小（true）或展开（false），最长 `timeoutMs`；返回最后状态。 */
async function cylWaitMinimized(driver: Driver, minimized: boolean, timeoutMs: number): Promise<boolean> {
  let state = await cylBarMinimized(driver);
  for (let waited = 0; state !== minimized && waited < timeoutMs; waited += 300) {
    await driver.delayMs(300);
    state = await cylBarMinimized(driver);
  }
  return state;
}

/** [EN] Scrolls the page under the bar down by a finger swipe above the bar. [CN] 在 TabBar 上方用手指滑动把页面向下滚动。 */
async function cylScrollPage(driver: Driver): Promise<void> {
  const display = await driver.getDisplaySize();
  const x = Math.round(display.x / 2);
  await driver.swipe(x, Math.round(display.y * 0.65), x, Math.round(display.y * 0.3), 900);
}

/** [EN] The centre of the component `id`, in px. [CN] 组件 `id` 的中心（px）。 */
async function cylCenter(driver: Driver, id: string): Promise<number[]> {
  const bounds = await cylBounds(driver, id);
  return [Math.round((bounds.left + bounds.right) / 2), Math.round((bounds.top + bounds.bottom) / 2)];
}

/**
 * [EN] Checks that the minimized ball holds the slot `id` (their centers are within 2 vp sideways), taps the middle of the ball, not the slot, and checks that the bar expands.
 * [CN] 检查缩小的球内是槽位 `id`（两者的中心横向相差不超过 2 vp），点击球的中央（而不是槽位），并检查 TabBar 展开。
 */
async function cylTapBall(driver: Driver, id: string): Promise<void> {
  // [EN] The bar takes 300 ms to become the ball. [CN] TabBar 变成球需要 300 毫秒。
  await driver.delayMs(500);
  const ball = await cylCenter(driver, 'cyl-tab-bar');
  const slot = await cylCenter(driver, id);
  cylExpect(`${id} is in the middle of the ball`, Math.abs(ball[0] - slot[0]) <= 2 * display.getDefaultDisplaySync().densityPixels, `ball ${ball}, slot ${slot}`);
  await driver.click(ball[0], ball[1]);
  cylExpect('the tap on the ball expanded the bar', !(await cylWaitMinimized(driver, false, 2000)), await cylReadout(driver));
}

/** [EN] What the minimized ball shows in the cases about its middle. [CN] 有关球心的用例中，缩小的球所显示的内容。 */
interface CYLSwitchBallContent {
  name: string;
  id: string;
  plus: boolean;
  cover: boolean;
}

const CYL_SW_BALL_CONTENTS: CYLSwitchBallContent[] = [
  { name: 'the icon of a tab', id: 'cyl-icon-cylSwA', plus: false, cover: false },
  { name: 'the cover of a tab', id: 'cyl-cover-cylSwA', plus: false, cover: true },
  { name: 'the image of the selected plus button', id: 'cyl-plus-image', plus: true, cover: false },
];

/**
 * [EN] Checks what the eye sees: the component `id` that the ball shows (not its slot) has its middle in the middle of the ball, within 1 vp sideways and up and down, and is not higher than 34 vp.
 * [CN] 检查肉眼所见：球所显示的组件 `id`（而不是其槽位）的中点位于球心，横向与竖向误差均不超过 1 vp，且高度不超过 34 vp。
 */
async function cylExpectInBall(driver: Driver, id: string, what: string): Promise<void> {
  const density: number = display.getDefaultDisplaySync().densityPixels;
  const component = await driver.findComponent(ON.id(id));
  cylExpect(`${what}: ${id} is in the layout`, component !== null && component !== undefined, await cylReadout(driver));
  const shown = await component.getBounds();
  const ball = await cylBounds(driver, 'cyl-tab-bar');
  const x: number = ((shown.left + shown.right) - (ball.left + ball.right)) / 2 / density;
  const y: number = ((shown.top + shown.bottom) - (ball.top + ball.bottom)) / 2 / density;
  const height: number = (shown.bottom - shown.top) / density;
  console.info(`[LiquidGlassSwitch] ball, ${what}: ${id} is ${x.toFixed(2)} vp beside and ${y.toFixed(2)} vp below the middle, ${height.toFixed(2)} vp high; ball ${JSON.stringify(ball)}, shown ${JSON.stringify(shown)}`);
  cylExpect(`${what}: the middle sideways`, Math.abs(x) <= 1, `${x} vp`);
  cylExpect(`${what}: the middle up and down`, Math.abs(y) <= 1, `${y} vp`);
  cylExpect(`${what}: it fits into the ball`, height > 10 && height <= 34.6, `${height} vp`);
}

/**
 * [EN] Waits up to 5 s until the window runs right to left (`rtl`) or left to right: by two buttons above the bar, which are there also while the bar is the ball. Returns whether it does.
 * [CN] 最多等待 5 秒，直到窗口从右到左（`rtl`）或从左到右排列：依据 TabBar 上方的两个按钮，TabBar 缩小成球时它们也在。返回是否如此。
 */
async function cylWaitWindow(driver: Driver, rtl: boolean): Promise<boolean> {
  for (let waited = 0; waited < 5000; waited += 300) {
    const first = await cylCenter(driver, 'cyl-sw-write-2');
    const last = await cylCenter(driver, 'cyl-sw-reset');
    if ((first[0] > last[0]) === rtl) {
      return true;
    }
    await driver.delayMs(300);
  }
  return false;
}

/**
 * [EN] Waits up to 5 s until the bar runs right to left (`rtl`) or left to right: tab A is right or left of tab D. Returns whether it does.
 * [CN] 最多等待 5 秒，直到 TabBar 从右到左（`rtl`）或从左到右排列：Tab A 在 Tab D 的右边或左边。返回是否如此。
 */
async function cylWaitDirection(driver: Driver, rtl: boolean): Promise<boolean> {
  for (let waited = 0; waited < 5000; waited += 300) {
    const a = await cylCenter(driver, 'cyl-tab-cylSwA');
    const d = await cylCenter(driver, 'cyl-tab-cylSwD');
    if (a[0] !== d[0] && (a[0] > d[0]) === rtl) {
      return true;
    }
    await driver.delayMs(300);
  }
  return false;
}

/**
 * [EN] A tap on the tab `id` (or on the ball) whose finger moves 10 vp sideways inside it: farther than the 6 vp that start a drag of the lens, so the touch is a drag and a click at once.
 * [CN] 点击 Tab `id`（或球），手指在其内横向移动 10 vp：超过开始拖动镜片的 6 vp，因此这次触摸既是拖动又是点击。
 */
async function cylSloppyTap(driver: Driver, id: string): Promise<void> {
  const center = await cylCenter(driver, id);
  const half = Math.round(5 * display.getDefaultDisplaySync().densityPixels);
  await driver.swipe(center[0] - half, center[1], center[0] + half, center[1], 400);
  await driver.delayMs(1200);
}

/** [EN] Swipes the page to the left, which asks for the next tab. [CN] 向左滑动页面，请求下一个 Tab。 */
async function cylSwipeToNext(driver: Driver): Promise<void> {
  const size = await driver.getDisplaySize();
  const y = Math.round(size.y * 0.45);
  await driver.swipe(Math.round(size.x * 0.85), y, Math.round(size.x * 0.15), y, 900);
  await driver.delayMs(1200);
}

/**
 * [EN] Tab switching on a Liquid Glass bar (fixture `testability/pages/LiquidGlassSwitch`: tabs A, B, plus, C, D). A tap selects the tab and skips the
 *      plus slot; a write of the bound selectedIndex from the parent shows the page of the new tab; the first tap on the minimized ball only expands the bar, for a tab and for
 *      the selected plus button; a tap refused by shouldSelect changes nothing and plays no select animation and no didSelectControl. The icon, the cover or the plus image that the ball shows is in its middle.
 * [CN] 液态玻璃 TabBar 的 Tab 切换（夹具 `testability/pages/LiquidGlassSwitch`：Tab A、B、加号、C、D）。点击选中 Tab 并跳过加号槽位；父组件写入绑定的
 *      selectedIndex 会显示新 Tab 的页面；点击缩小后的球，第一次只展开 TabBar（Tab 与已选中的加号按钮都一样）；被 shouldSelect 拒绝的点击不改变任何内容，
 *      不播放选中动画，也不调用 didSelectControl。球所显示的图标、封面图或加号图片位于球心。
 */
export default function liquidGlassSwitchTest() {
  describe('LiquidGlassSwitch', () => {
    it('a tap selects the tab and the plus slot is skipped', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      const ids: string[] = ['cyl-tab-cylSwD', 'cyl-tab-cylSwA', 'cyl-tab-cylSwC', 'cyl-tab-cylSwB'];
      const selected: number[] = [3, 0, 2, 1];
      for (let i = 0; i < ids.length; i++) {
        await cylClick(driver, ids[i]);
        await driver.delayMs(900);
        const step = await cylReadout(driver);
        cylExpect(`a tap on ${ids[i]}`, cylCount(step, 'selected') === selected[i], step);
      }
      const text = await cylReadout(driver);
      cylExpect('every tap ran didSelectControl once', cylCount(text, 'control') === 4, text);
      done();
    });

    it('a parent write of selectedIndex shows the page of the new tab without a tap', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylClick(driver, 'cyl-sw-write-2');
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('the parent write moved the selection', cylCount(text, 'selected') === 2, text);
      cylExpect('the page of tab 2 (C) was built', text.indexOf('cylSwC') >= 0, text);
      const page = await driver.findComponent(ON.id('cyl-sw-page-cylSwC'));
      cylExpect('the page of tab 2 (C) is on screen', page !== null && page !== undefined, text);
      done();
    });

    it('the first tap on the minimized ball with the plus page selected only expands the bar', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylClick(driver, 'cyl-plus-button');
      await driver.delayMs(1200);
      await cylScrollPage(driver);
      const minimized = await cylWaitMinimized(driver, true, 3000);
      cylExpect('scrolling minimized the bar', minimized, await cylReadout(driver));
      const before = await cylReadout(driver);
      cylExpect('the plus page is selected', cylCount(before, 'selected') === -1, before);
      await cylTapBall(driver, 'cyl-plus-button');
      const after = await cylReadout(driver);
      cylExpect('the tap did not run plusButtonAction', cylCount(after, 'plus') === cylCount(before, 'plus'), `${before} -> ${after}`);
      done();
    });

    it('the first tap on the minimized ball with a tab selected only expands the bar', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylClick(driver, 'cyl-tab-cylSwD');
      await driver.delayMs(1200);
      await cylScrollPage(driver);
      const minimized = await cylWaitMinimized(driver, true, 3000);
      cylExpect('scrolling minimized the bar', minimized, await cylReadout(driver));
      const before = await cylReadout(driver);
      await cylTapBall(driver, 'cyl-tab-cylSwD');
      const after = await cylReadout(driver);
      cylExpect('the tap changed no counter', cylCount(after, 'control') === cylCount(before, 'control') &&
        cylCount(after, 'should') === cylCount(before, 'should'), `${before} -> ${after}`);
      cylExpect('the selection stayed', cylCount(after, 'selected') === 3, after);
      // [EN] In the ball the last slot lies before the first one, as in a mirrored bar. The expanded bar must still run left to right: a drag inside tab D ends on tab D, not on the mirrored tab A.
      // [CN] 在球内，最后一个槽位位于第一个之前，如同镜像后的 TabBar。展开后的 TabBar 仍须从左到右：在 Tab D 内的拖动停在 Tab D，而不是镜像位置的 Tab A。
      await cylSloppyTap(driver, 'cyl-tab-cylSwD');
      cylExpect('a drag inside the last tab stays on it', cylCount(await cylReadout(driver), 'selected') === 3, await cylReadout(driver));
      done();
    });

    // [EN] A finger rarely stays still: 10 vp from side to side, inside the ball, start the drag of the lens as well, and the drag must not take the tap away.
    // [CN] 手指很少完全静止：在球内横向移动 10 vp 同时会开始镜片的拖动，而该拖动不得取走点击。
    it('a tap on the minimized ball whose finger moves 10 vp inside it expands the bar and selects nothing', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylScrollPage(driver);
      cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      // [EN] The bar takes 300 ms to become the ball. [CN] TabBar 变成球需要 300 毫秒。
      await driver.delayMs(500);
      const before = await cylReadout(driver);
      await cylSloppyTap(driver, 'cyl-tab-bar');
      const after = await cylReadout(driver);
      cylExpect('the bar is expanded', !(await cylWaitMinimized(driver, false, 2000)), after);
      cylExpect('the tap changed no counter', cylCount(after, 'control') === cylCount(before, 'control') &&
        cylCount(after, 'should') === cylCount(before, 'should'), `${before} -> ${after}`);
      done();
    });

    it('right to left: the minimized ball holds the selected tab, and a tap on the ball expands the bar', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      let back = false;
      try {
        CYLSetLocalizationLanguage('ar');
        cylExpect('the bar runs right to left', await cylWaitDirection(driver, true), await cylReadout(driver));
        await cylScrollPage(driver);
        cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
        await cylTapBall(driver, 'cyl-tab-cylSwA');
      } finally {
        // [EN] The later cases read this window. '' alone gives the language back to the system but leaves the window mirrored, so a left to right language comes first.
        // [CN] 之后的用例会读取此窗口。仅设为 '' 会把语言交还给系统，但窗口仍保持镜像，因此先设为从左到右的语言。
        CYLSetLocalizationLanguage('en-Latn-US');
        back = await cylWaitWindow(driver, false);
        CYLSetLocalizationLanguage('');
      }
      await driver.delayMs(300);
      cylExpect('the bar runs left to right again', back && await cylWaitDirection(driver, false), await cylReadout(driver));
      done();
    });

    it('a tap refused by shouldSelect changes nothing and plays no select animation and no didSelectControl', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('cylSwB');
      await cylClick(driver, 'cyl-tab-cylSwB');
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('shouldSelect was asked once', cylCount(text, 'should') === 1, text);
      cylExpect('the selection stayed on A', cylCount(text, 'selected') === 0, text);
      cylExpect('no didSelect', cylCount(text, 'did') === 0, text);
      cylExpect('no didSelectControl', cylCount(text, 'control') === 0, text);
      cylExpect('no select animation', cylCount(text, 'select') === 0, text);
      cylExpect('no deselect animation', cylCount(text, 'deselect') === 0, text);
      done();
    });

    it('an allowed tap runs shouldSelect, the select and deselect animation, didSelectControl and didSelect once', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('cylSwB');
      await cylClick(driver, 'cyl-tab-cylSwD');
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('selected D', cylCount(text, 'selected') === 3, text);
      cylExpect('shouldSelect once', cylCount(text, 'should') === 1, text);
      cylExpect('didSelectControl once', cylCount(text, 'control') === 1, text);
      cylExpect('didSelect once', cylCount(text, 'did') === 1, text);
      cylExpect('select animation once', cylCount(text, 'select') === 1, text);
      cylExpect('deselect animation once', cylCount(text, 'deselect') === 1, text);
      done();
    });

    it('a tap on a login-required tab while logged out presents the login and plays and reports nothing', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwD');
      await cylClick(driver, 'cyl-tab-cylSwD');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('the login was presented once', cylCount(text, 'login') === 1, text);
      cylExpect('nothing was selected', cylCount(text, 'selected') === 0, text);
      cylExpect('no animation, didSelectControl or didSelect', cylCount(text, 'control') === 0 && cylCount(text, 'select') === 0 &&
        cylCount(text, 'deselect') === 0 && cylCount(text, 'did') === 0, text);
      done();
    });

    it('after the login succeeds the tab is selected with the animation, didSelectControl and didSelect once', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwD');
      await cylClick(driver, 'cyl-tab-cylSwD');
      await driver.delayMs(900);
      await cylClick(driver, 'cyl-sw-login-ok');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('the login was presented once', cylCount(text, 'login') === 1, text);
      cylExpect('the tab is selected', cylCount(text, 'selected') === 3, text);
      cylExpect('the select and deselect animation each ran once', cylCount(text, 'select') === 1 && cylCount(text, 'deselect') === 1, text);
      cylExpect('didSelectControl ran once with the previous index 0', cylCount(text, 'control') === 1 && cylCount(text, 'prev') === 0, text);
      cylExpect('didSelect ran once', cylCount(text, 'did') === 1, text);
      done();
    });

    it('a login that is refused selects nothing and reports no didSelectControl', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwD');
      await cylClick(driver, 'cyl-tab-cylSwD');
      await driver.delayMs(900);
      await cylClick(driver, 'cyl-sw-login-no');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('nothing was selected', cylCount(text, 'selected') === 0, text);
      cylExpect('no animation, didSelectControl or didSelect', cylCount(text, 'control') === 0 && cylCount(text, 'select') === 0 &&
        cylCount(text, 'deselect') === 0 && cylCount(text, 'did') === 0, text);
      done();
    });

    it('a drag released over a disabled tab selects nothing, a drag over an enabled tab selects it', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', 'cylSwB');
      const a = await cylBounds(driver, 'cyl-tab-cylSwA');
      const b = await cylBounds(driver, 'cyl-tab-cylSwB');
      const c = await cylBounds(driver, 'cyl-tab-cylSwC');
      const y = Math.round((a.top + a.bottom) / 2);
      await driver.swipe(Math.round((a.left + a.right) / 2), y, Math.round((b.left + b.right) / 2), y, 300);
      await driver.delayMs(1200);
      const refused = await cylReadout(driver);
      cylExpect('the drag over the disabled tab B selected nothing', cylCount(refused, 'selected') === 0 && cylCount(refused, 'control') === 0, refused);
      await driver.swipe(Math.round((a.left + a.right) / 2), y, Math.round((c.left + c.right) / 2), y, 300);
      await driver.delayMs(1200);
      const allowed = await cylReadout(driver);
      cylExpect('the drag over the enabled tab C selected it', cylCount(allowed, 'selected') === 2, allowed);
      done();
    });

    it('a swipe of the page skips a disabled tab', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', 'cylSwB');
      const display = await driver.getDisplaySize();
      const y = Math.round(display.y * 0.45);
      await driver.swipe(Math.round(display.x * 0.85), y, Math.round(display.x * 0.15), y, 900);
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('the swipe to the next tab went past the disabled tab B to C', cylCount(text, 'selected') === 2, text);
      done();
    });

    // [EN] Slots A, B, plus, C, D: the tab after the plus slot is C; counting from tab 0 would select B. Disabling D only turns the fixture's swipe on.
    // [CN] 槽位 A、B、加号、C、D：加号槽位之后的 Tab 是 C；从 Tab 0 计算会选中 B。禁用 D 只是为了打开夹具的滑动开关。
    it('a swipe of the plus page selects the tab after the plus slot', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', 'cylSwD');
      await cylClick(driver, 'cyl-plus-button');
      await driver.delayMs(1200);
      const before = await cylReadout(driver);
      cylExpect('the plus page is selected', cylCount(before, 'selected') === -1, before);
      const display = await driver.getDisplaySize();
      const y = Math.round(display.y * 0.45);
      await driver.swipe(Math.round(display.x * 0.85), y, Math.round(display.x * 0.15), y, 900);
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('the swipe to the next tab selected C, the tab after the plus slot', cylCount(text, 'selected') === 2, text);
      done();
    });

    it('a select request for a disabled tab selects nothing', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', 'cylSwB');
      await cylClick(driver, 'cyl-sw-request');
      await driver.delayMs(1200);
      const text = await cylReadout(driver);
      cylExpect('the request did not select the disabled tab B', cylCount(text, 'selected') === 0, text);
      done();
    });

    it('a tap whose finger moves inside the tab selects it once: one shouldSelect, didSelectControl and didSelect, no double tap', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylSloppyTap(driver, 'cyl-tab-cylSwB');
      const text = await cylReadout(driver);
      cylExpect('B is selected', cylCount(text, 'selected') === 1, text);
      cylExpect('shouldSelect, didSelectControl and didSelect each ran once', cylCount(text, 'should') === 1 && cylCount(text, 'control') === 1 && cylCount(text, 'did') === 1, text);
      cylExpect('no double tap', cylCount(text, 'double') === 0, text);
      done();
    });

    it('a tap whose finger moves inside a tab that needs a login presents the login once', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwB');
      await cylSloppyTap(driver, 'cyl-tab-cylSwB');
      const text = await cylReadout(driver);
      cylExpect('the login was presented once', cylCount(text, 'login') === 1, text);
      cylExpect('nothing was selected', cylCount(text, 'selected') === 0 && cylCount(text, 'control') === 0 && cylCount(text, 'did') === 0, text);
      done();
    });

    it('a tap on the selected tab that shouldSelect refuses is still reported as a re-tap', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('cylSwA');
      await cylClick(driver, 'cyl-tab-cylSwA');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('shouldSelect was asked once', cylCount(text, 'should') === 1, text);
      cylExpect('didSelectControl ran once with the previous index 0', cylCount(text, 'control') === 1 && cylCount(text, 'prev') === 0, text);
      cylExpect('the reselect animation ran once', cylCount(text, 'again') === 1, text);
      cylExpect('no didSelect', cylCount(text, 'did') === 0, text);
      done();
    });

    it('a long press without a listener selects the tab when the finger lifts', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      const b = await cylCenter(driver, 'cyl-tab-cylSwB');
      await driver.longClick(b[0], b[1]);
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('B is selected', cylCount(text, 'selected') === 1 && cylCount(text, 'control') === 1, text);
      done();
    });

    it('a long press without a listener selects a tab that shows its still image because its animation cannot play', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      const d = await cylCenter(driver, 'cyl-tab-cylSwD');
      await driver.longClick(d[0], d[1]);
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('D is selected', cylCount(text, 'selected') === 3 && cylCount(text, 'control') === 1, text);
      done();
    });

    it('a long press with a listener reports it and selects nothing, and after one that ends on another tab the next tap selects at once', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', '', true);
      const a = await cylCenter(driver, 'cyl-tab-cylSwA');
      const b = await cylCenter(driver, 'cyl-tab-cylSwB');
      const c = await cylCenter(driver, 'cyl-tab-cylSwC');
      await driver.longClick(b[0], b[1]);
      await driver.delayMs(700);
      const pressed = await cylReadout(driver);
      cylExpect('the long press on B was reported and selected nothing', cylCount(pressed, 'long') === 1 && cylCount(pressed, 'selected') === 0, pressed);
      await driver.drag(a[0], a[1], c[0], c[1], 900);
      await driver.delayMs(900);
      const dragged = await cylReadout(driver);
      cylExpect('the long press on A was reported and the drag selected C', cylCount(dragged, 'long') === 2 && cylCount(dragged, 'selected') === 2, dragged);
      await cylClick(driver, 'cyl-tab-cylSwA');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('one tap selected A', cylCount(text, 'selected') === 0, text);
      done();
    });

    // [EN] A finger that rests on a tab drifts: farther than the 6 vp that start a drag of the lens. The end of that drag is no tap either. [CN] 停留在 Tab 上的手指会移动：超过开始拖动镜片的 6 vp。该拖动的结束同样不算点击。
    it('a long press with a listener whose finger moves 10 vp inside the tab reports it and selects nothing', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', '', true);
      const b = await cylCenter(driver, 'cyl-tab-cylSwB');
      const half = Math.round(5 * display.getDefaultDisplaySync().densityPixels);
      await driver.drag(b[0] - half, b[1], b[0] + half, b[1], 300);
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('the long press on B was reported once', cylCount(text, 'long') === 1, text);
      cylExpect('nothing was selected', cylCount(text, 'selected') === 0 && cylCount(text, 'control') === 0 && cylCount(text, 'did') === 0, text);
      done();
    });

    it('after a login the page of the plus button is selected without didSelectControl', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwPlus');
      await cylClick(driver, 'cyl-plus-button');
      await driver.delayMs(900);
      const waiting = await cylReadout(driver);
      cylExpect('the login was presented once and nothing was selected', cylCount(waiting, 'login') === 1 && cylCount(waiting, 'selected') === 0, waiting);
      await cylClick(driver, 'cyl-sw-login-ok');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('the plus page is selected', cylCount(text, 'selected') === -1 && cylCount(text, 'did') === 1, text);
      cylExpect('no didSelectControl', cylCount(text, 'control') === 0, text);
      done();
    });

    it('a swipe of the page goes past a tab that shouldSelect refuses', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('cylSwB');
      await cylSwipeToNext(driver);
      const text = await cylReadout(driver);
      cylExpect('the swipe to the next tab went past the refused tab B to C', cylCount(text, 'selected') === 2 && cylCount(text, 'did') === 1, text);
      done();
    });

    it('a swipe of the page selects nothing when shouldSelect refuses every other tab', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('cylSwB,cylSwC,cylSwD');
      await cylSwipeToNext(driver);
      const text = await cylReadout(driver);
      cylExpect('every other tab was asked once', cylCount(text, 'should') === 3, text);
      cylExpect('A stays selected and is not reported again', cylCount(text, 'selected') === 0 && cylCount(text, 'did') === 0, text);
      done();
    });

    // [EN] A page that glides on: the test reports scrolling every 16 ms until 1.5 s after the tap, longer than the 600 ms in which no scroll hides the bar. [CN] 页面继续滑行：测试每 16 毫秒报告一次滚动，直到点击后 1.5 秒，长于任何滚动都不隐藏 TabBar 的 600 毫秒。
    it('a tap on the minimized ball expands the bar although the page still glides', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylScrollPage(driver);
      cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      const glide: number = setInterval(() => cyl_reportScroll(10), 16);
      try {
        await cylTapBall(driver, 'cyl-tab-cylSwA');
        await driver.delayMs(1500);
      } finally {
        clearInterval(glide);
      }
      await driver.delayMs(500);
      cylExpect('the page did not minimize the bar again', !(await cylBarMinimized(driver)), await cylReadout(driver));
      await cylScrollPage(driver);
      cylExpect('a new finger on the page minimizes it', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      done();
    });

    // [EN] A finger on the bar is not one on the page under it: it neither ends the wait for a new scroll nor lets the page that glides on minimize the bar before the tap counts.
    // [CN] TabBar 上的手指不是其下页面上的手指：它既不会结束对新滚动的等待，也不会让继续滑行的页面在点击生效之前使 TabBar 缩小。
    it('after a tap on the ball, a tap on another tab selects it although the page still glides', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('');
      await cylScrollPage(driver);
      cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      const glide: number = setInterval(() => cyl_reportScroll(10), 16);
      try {
        await cylTapBall(driver, 'cyl-tab-cylSwA');
        await driver.delayMs(700);
        const b = await cylCenter(driver, 'cyl-tab-cylSwB');
        await driver.click(b[0], b[1]);
        await driver.delayMs(900);
      } finally {
        clearInterval(glide);
      }
      const text = await cylReadout(driver);
      cylExpect('B is selected', cylCount(text, 'selected') === 1 && cylCount(text, 'control') === 1, text);
      cylExpect('the bar is expanded', !(await cylBarMinimized(driver)), text);
      done();
    });

    it('a tap on the minimized ball expands the bar also when the selected tab is disabled', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', 'cylSwA');
      await cylScrollPage(driver);
      cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      await cylTapBall(driver, 'cyl-tab-cylSwA');
      const text = await cylReadout(driver);
      cylExpect('A is still selected and nothing was reported', cylCount(text, 'selected') === 0 && cylCount(text, 'control') === 0, text);
      done();
    });

    it('a select request for a tab that needs a login selects it after the login with didSelect only', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', 'cylSwD');
      await cylClick(driver, 'cyl-sw-request');
      await driver.delayMs(900);
      await cylClick(driver, 'cyl-sw-login-ok');
      await driver.delayMs(900);
      const text = await cylReadout(driver);
      cylExpect('D is selected after one login', cylCount(text, 'selected') === 3 && cylCount(text, 'login') === 1, text);
      cylExpect('didSelect ran once', cylCount(text, 'did') === 1, text);
      cylExpect('no didSelectControl and no select animation', cylCount(text, 'control') === 0 && cylCount(text, 'select') === 0, text);
      done();
    });

    // [EN] A text badge wider than the icon stays on the corner of the icon and does not push the icon out of the middle. The box of the icon must be as wide as the icon: one as wide as the badge has its own middle in the
    //      middle of the ball, with the icon beside it. [CN] 比图标宽的文字角标保持在图标的角上，不会把图标推离球心。图标的容器必须与图标同宽：与角标同宽的容器自身位于球心，而图标在其旁边。
    it('the icon of a tab with the badge 999+ is in the middle of the ball, and the badge on its corner', 0, async (done: Function) => {
      const driver = await cylOpenSwitch('', '', '', false, 56, false, '999+');
      await cylScrollPage(driver);
      cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
      await driver.delayMs(500);
      await cylExpectInBall(driver, 'cyl-icon-cylSwA', 'badge 999+');
      const density: number = display.getDefaultDisplaySync().densityPixels;
      const icon = await cylBounds(driver, 'cyl-icon-cylSwA');
      const badge = await cylBounds(driver, 'cyl-badge');
      console.info(`[LiquidGlassSwitch] badge 999+: icon ${JSON.stringify(icon)}, badge ${JSON.stringify(badge)}`);
      cylExpect('the badge is wider than the icon', badge.right - badge.left > icon.right - icon.left, `${badge.right - badge.left} px`);
      cylExpect('the box of the icon is as wide as the icon', Math.abs((icon.right - icon.left) - (icon.bottom - icon.top)) <= density, `${icon.right - icon.left} x ${icon.bottom - icon.top} px`);
      cylExpect('the middle of the badge is 2 vp beside the corner of the icon', Math.abs((badge.left + badge.right) / 2 - icon.right - 2 * density) <= density, `${(badge.left + badge.right) / 2 - icon.right} px`);
      done();
    });

    // [EN] Last in the suite: the right to left cases leave the bar as the ball, and the next case builds a new controller. [CN] 放在套件末尾：从右到左的用例结束时 TabBar 仍是球，下一个用例会创建新的控制器。
    [false, true].forEach((rtl: boolean) => {
      [56, 69].forEach((barHeight: number) => {
        CYL_SW_BALL_CONTENTS.forEach((content: CYLSwitchBallContent) => {
          it(`${content.name} is in the middle of the ball: a bar ${barHeight} vp high, ${rtl ? 'right to left' : 'left to right'}`, 0, async (done: Function) => {
            const driver = await cylOpenSwitch('', '', '', false, barHeight, content.cover);
            try {
              if (rtl) {
                CYLSetLocalizationLanguage('ar');
                cylExpect('the bar runs right to left', await cylWaitDirection(driver, true), await cylReadout(driver));
              }
              if (content.plus) {
                await cylClick(driver, 'cyl-plus-button');
                await driver.delayMs(700);
              }
              await cylScrollPage(driver);
              cylExpect('scrolling minimized the bar', await cylWaitMinimized(driver, true, 3000), await cylReadout(driver));
              // [EN] The bar takes 300 ms to become the ball. [CN] TabBar 变成球需要 300 毫秒。
              await driver.delayMs(500);
              await cylExpectInBall(driver, content.id, `${barHeight} vp, ${rtl ? 'right to left' : 'left to right'}`);
            } finally {
              if (rtl) {
                CYLSetLocalizationLanguage('en-Latn-US');
                await cylWaitWindow(driver, false);
                CYLSetLocalizationLanguage('');
                await driver.delayMs(300);
              }
            }
            done();
          });
        });
      });
    });
  });
}
