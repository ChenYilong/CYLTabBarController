import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylBounds, cylClick, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

const CYL_SW_URL: string = 'testability/pages/LiquidGlassSwitch';
const CYL_SW_PROBE: string = 'cyl-sw-state';

/**
 * [EN] Opens the fixture page, vetoes the tab `veto` ('' = none), makes the tab `login` need a login ('' = none; the user is then logged out), disables the tab `disabled` ('' = none) and resets its counters and selection (a reset writes selectedIndex 0 from the parent).
 * [CN] 打开夹具页面，设置被拒绝的 Tab `veto`（'' 表示无），让 Tab `login` 需要登录（'' 表示无，此时用户未登录），禁用 Tab `disabled`（'' 表示无），并重置计数与选中项（重置由父组件写入 selectedIndex 0）。
 */
async function cylOpenSwitch(veto: string, login: string = '', disabled: string = ''): Promise<Driver> {
  AppStorage.setOrCreate('cylTestSwVeto', veto);
  AppStorage.setOrCreate('cylTestSwDisabled', disabled);
  AppStorage.setOrCreate('cylTestSwLogin', login);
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

/**
 * [EN] Tab switching on a Liquid Glass bar (fixture `testability/pages/LiquidGlassSwitch`: tabs A, B, plus, C, D). A tap selects the tab and skips the
 *      plus slot; a write of the bound selectedIndex from the parent shows the page of the new tab; the first tap on the minimized ball only expands the bar, for a tab and for
 *      the selected plus button; a tap refused by shouldSelect changes nothing and plays no select animation and no didSelectControl.
 * [CN] 液态玻璃 TabBar 的 Tab 切换（夹具 `testability/pages/LiquidGlassSwitch`：Tab A、B、加号、C、D）。点击选中 Tab 并跳过加号槽位；父组件写入绑定的
 *      selectedIndex 会显示新 Tab 的页面；点击缩小后的球，第一次只展开 TabBar（Tab 与已选中的加号按钮都一样）；被 shouldSelect 拒绝的点击不改变任何内容，
 *      不播放选中动画，也不调用 didSelectControl。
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
      await cylClick(driver, 'cyl-plus-button');
      const expanded = !(await cylWaitMinimized(driver, false, 2000));
      const after = await cylReadout(driver);
      cylExpect('the tap expanded the bar', expanded, after);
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
      await cylClick(driver, 'cyl-tab-cylSwD');
      const expanded = !(await cylWaitMinimized(driver, false, 2000));
      const after = await cylReadout(driver);
      cylExpect('the tap expanded the bar', expanded, after);
      cylExpect('the tap changed no counter', cylCount(after, 'control') === cylCount(before, 'control') &&
        cylCount(after, 'should') === cylCount(before, 'should'), `${before} -> ${after}`);
      cylExpect('the selection stayed', cylCount(after, 'selected') === 3, after);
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
    //      UNVERIFIED (static, 2026-12-21).
    // [CN] 槽位 A、B、加号、C、D：加号槽位之后的 Tab 是 C；从 Tab 0 计算会选中 B。禁用 D 只是为了打开夹具的滑动开关。未验证（静态编写，2026-12-21）。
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
  });
}
