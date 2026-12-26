import { describe, it } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cyl_reportScroll, cyl_restoreTabBar } from 'cyl-tab-bar-controller';
import { cylBounds, cylClick, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

const CYL_SH_STATE: string = 'cyl-sh-state';

/**
 * [EN] Opens the fixture page with a new controller: pages whose content is `extra` vp higher than their visible part, the FlatDesign bar or the Liquid Glass one, the tab `tab` selected; with `up` scrolling up hides the bar.
 * [CN] 打开夹具页面并创建新的控制器：页面内容比可见部分高 `extra` vp，使用 FlatDesign 或液态玻璃 TabBar，选中 Tab `tab`；`up` 为 true 时向上滚动隐藏 TabBar。
 */
async function cylOpenScrollHide(extra: number, glass: boolean = false, tab: string = 'cylShScroll', up: boolean = false): Promise<Driver> {
  AppStorage.setOrCreate<number>('cylTestShExtra', extra);
  AppStorage.setOrCreate<boolean>('cylTestShGlass', glass);
  AppStorage.setOrCreate<boolean>('cylTestShUp', up);
  AppStorage.setOrCreate<boolean>('cylTestShEdge', false);
  const driver = await cylOpenScreen('testability/pages/ScrollHidePages', CYL_SH_STATE);
  await cylClick(driver, 'cyl-sh-reset');
  await driver.delayMs(1200);
  await cylClick(driver, `cyl-tab-${tab}`);
  await driver.delayMs(800);
  return driver;
}

/** [EN] Moves a finger over the pages from one point to another, both in parts of the display (0 to 1), with `speed` px/s, then waits. [CN] 手指在页面上以 `speed` px/s 从一点移动到另一点（均为屏幕的比例，0 到 1），然后等待。 */
async function cylMove(driver: Driver, fromX: number, fromY: number, toX: number, toY: number, speed: number = 1500): Promise<void> {
  const size = await driver.getDisplaySize();
  await driver.swipe(Math.round(size.x * fromX), Math.round(size.y * fromY), Math.round(size.x * toX), Math.round(size.y * toY), speed);
  await driver.delayMs(1200);
}

/** [EN] Whether the bar is in the layout. [CN] TabBar 是否在布局中。 */
async function cylBarIsThere(driver: Driver): Promise<boolean> {
  const bar = await driver.findComponent(ON.id('cyl-tab-bar-container'));
  return bar !== null && bar !== undefined;
}

/** [EN] Checks that the bar is there (`shown` true) or not, and that the callback said the same last. [CN] 检查 TabBar 存在（`shown` 为 true）或不存在，且回调最后一次的值与之相同。 */
async function cylExpectShown(driver: Driver, what: string, shown: boolean): Promise<void> {
  const there: boolean = await cylBarIsThere(driver);
  const text: string = await cylText(driver, CYL_SH_STATE);
  console.info(`[CYLScrollHidePages] ${what}: bar ${there ? 'there' : 'gone'}, ${text}`);
  cylExpect(`${what}: the bar is ${shown ? 'there' : 'gone'}`, there === shown, text);
  cylExpect(`${what}: the callback said ${shown ? 'shown' : 'hidden'}`, (cylCount(text, 'shown') === 1) === shown, text);
}

/**
 * [EN] Flings the List by code past its end and waits until it is still; with `told` the page passes the second argument of `cyl_reportScroll`. Checks that the List sprang back.
 * [CN] 由代码使 List 惯性滚动到末尾之外，并等待其静止；`told` 为 true 时页面传入 `cyl_reportScroll` 的第二个参数。检查 List 发生了回弹。
 */
async function cylFlingPastEnd(driver: Driver, told: boolean): Promise<void> {
  AppStorage.setOrCreate<boolean>('cylTestShEdge', told);
  AppStorage.setOrCreate<number>('cylTestShBack', 0);
  AppStorage.setOrCreate<number>('cylTestShFling', (AppStorage.get<number>('cylTestShFling') ?? 0) + 1);
  await driver.delayMs(3000);
  const back: number = AppStorage.get<number>('cylTestShBack') ?? 0;
  console.info(`[CYLScrollHidePages] flung past the end, ${told ? 'with' : 'without'} the argument: longest step back ${back.toFixed(1)} vp, ${await cylText(driver, CYL_SH_STATE)}`);
  cylExpect('the List sprang back from beyond its end', back <= -2, `${back} vp`);
}

/** [EN] The width of the bar as a part of the display: about 1 expanded, under a quarter as a ball. [CN] TabBar 宽度占屏幕的比例：展开时约为 1，缩小成球时小于四分之一。 */
async function cylBarPart(driver: Driver): Promise<number> {
  const bar = await cylBounds(driver, 'cyl-tab-bar');
  return (bar.right - bar.left) / display.getDefaultDisplaySync().width;
}

/**
 * [EN] `hidesTabBarOnScroll` on short pages and across a change of the bar style. The page is higher while the bar is gone, so on a page that is only a little longer than its visible part nothing is left to scroll then
 *      and no scrolling can bring the bar back: the bar hides only after the page has scrolled farther than the bar is high plus 16 vp, and a finger that moves back over the page shows it too
 *      (CYLScrollHide.ts).
 * [CN] 较短页面上以及 TabBar 样式变化时的 `hidesTabBarOnScroll`。TabBar 隐藏后页面变高，因此只比可见部分略长的页面不再有可滚动的内容，滚动无法使 TabBar 恢复：
 *      只有页面滚动超过 TabBar 高度加 16 vp 之后才隐藏 TabBar，手指在页面上往回移动也会显示它（CYLScrollHide.ts）。
 */
export default function cylScrollHidePagesTest() {
  describe('CYLScrollHidePages', () => {
    it('a Scroll page 40 vp longer than its visible part never hides the bar', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(40);
      await cylMove(driver, 0.5, 0.7, 0.5, 0.3);
      await cylExpectShown(driver, 'after a drag to the end', true);
      await cylMove(driver, 0.5, 0.3, 0.5, 0.7);
      await cylExpectShown(driver, 'after a drag back', true);
      const text: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the visibility never changed', cylCount(text, 'changes') === 0, text);
      done();
    });

    // [EN] A finger that pulls the page past its end counts as scrolling, so a long drag may hide the bar here, once; a drag back must show it. [CN] 手指把页面拉过末尾也算作滚动，因此这里较长的拖动可能隐藏 TabBar，但只有一次；往回拖动必须使其显示。
    it('a List page 40 vp longer than its visible part has the bar after long drags to the end and one drag back', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(40, false, 'cylShList');
      await cylMove(driver, 0.5, 0.75, 0.5, 0.2);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.2);
      const text: string = await cylText(driver, CYL_SH_STATE);
      console.info(`[CYLScrollHidePages] List after two drags to the end: ${text}`);
      cylExpect('the bar changed once at most', cylCount(text, 'changes') <= 1, text);
      await cylMove(driver, 0.5, 0.3, 0.5, 0.7);
      await cylExpectShown(driver, 'after a drag back', true);
      done();
    });

    // [EN] The rubber band springs back at the end, and at the start after the drag back. [CN] 页面在末尾回弹，往回拖动后在起始处回弹。
    it('a List page pulled past its end and past its start changes the bar once each way', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(200, false, 'cylShList');
      await cylMove(driver, 0.5, 0.75, 0.5, 0.2);
      await cylExpectShown(driver, 'past the end', false);
      const end: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the bar changed once', cylCount(end, 'changes') === 1, end);
      await cylMove(driver, 0.5, 0.25, 0.5, 0.7);
      await cylExpectShown(driver, 'past the start', true);
      const start: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the bar changed twice', cylCount(start, 'changes') === 2, start);
      done();
    });

    // [EN] Longer than the bar is high plus 16 vp, but not twice as long: when the bar hides, the end of the page moves up and the page corrects its position. [CN] 比 TabBar 高度加 16 vp 更长，但不到两倍：TabBar 隐藏时页面末尾上移，页面会修正其位置。
    it('a page 130 vp longer than its visible part has the bar after a drag back', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(130);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.2);
      await cylExpectShown(driver, '130 vp, after a drag to the end', false);
      const text: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the bar changed once', cylCount(text, 'changes') === 1, text);
      await cylMove(driver, 0.5, 0.3, 0.5, 0.7);
      await cylExpectShown(driver, 'after a drag back', true);
      done();
    });

    it('a longer page hides the bar while it scrolls down and shows it on the way back', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.3);
      await cylExpectShown(driver, 'after scrolling down', false);
      await cylMove(driver, 0.5, 0.35, 0.5, 0.6);
      await cylExpectShown(driver, 'after scrolling back', true);
      done();
    });

    // [EN] The reported scroll hides the bar at the start of the page, where a finger that moves down scrolls nothing: only the movement of the finger is left. The sideways swipe also goes 35 vp down, more than the 24 vp
    //      that a vertical movement needs. [CN] 报告的滚动在页面起始处隐藏 TabBar，此处手指向下移动不会产生滚动：只剩手指的移动本身。横向滑动同时向下 35 vp，超过竖直移动所需的 24 vp。
    it('a finger that moves back shows the bar although the page does not scroll, a mostly horizontal swipe leaves it hidden', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(0);
      cyl_reportScroll(300);
      await driver.delayMs(800);
      await cylExpectShown(driver, 'after a reported scroll', false);
      const down: number = 35 * display.getDefaultDisplaySync().densityPixels / display.getDefaultDisplaySync().height;
      await cylMove(driver, 0.2, 0.5, 0.8, 0.5 + down);
      await cylExpectShown(driver, 'after a mostly horizontal swipe', false);
      await cylMove(driver, 0.5, 0.4, 0.5, 0.4 + down);
      await cylExpectShown(driver, 'after a finger moved back', true);
      done();
    });

    it('a finger that moves back expands a Liquid Glass bar from the ball although the page does not scroll', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(0, true);
      cyl_reportScroll(300);
      await driver.delayMs(800);
      const ball: number = await cylBarPart(driver);
      cylExpect('the reported scroll minimized the bar', ball < 0.25, `${ball} of the display`);
      const down: number = 35 * display.getDefaultDisplaySync().densityPixels / display.getDefaultDisplaySync().height;
      await cylMove(driver, 0.5, 0.4, 0.5, 0.4 + down);
      const back: number = await cylBarPart(driver);
      cylExpect('the bar is expanded', back > 0.5, `${back} of the display`);
      done();
    });

    // [EN] A fling by code has no finger, so only the argument tells the bounce at the end from a scroll back. Without it this case would show the bar again at the end: the next case shows that. After a fling with a
    //      finger the bar stays away also without the argument (`CYLScrollFinger`), as in the case of a List that is pulled past its end.
    // [CN] 代码触发的惯性滚动没有手指，因此只有该参数能区分末尾的回弹与往回滚动。没有它，本用例会在末尾再次显示 TabBar，见下一个用例。手指触发的惯性滚动之后，没有该参数 TabBar 也不会恢复（`CYLScrollFinger`），见把 List 拉过末尾的用例。
    it('OnScrollDown: the bounce of a List flung to its end does not bring the bar back when it is reported as past the edge', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600, false, 'cylShList');
      await cylFlingPastEnd(driver, true);
      await cylExpectShown(driver, 'flung past the end, with the argument', false);
      const text: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the bar changed once', cylCount(text, 'changes') === 1, text);
      cyl_restoreTabBar();
      await driver.delayMs(800);
      await cylExpectShown(driver, 'cyl_restoreTabBar at the end of the List', true);
      done();
    });

    it('OnScrollDown: without the argument the same bounce brings the bar back', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600, false, 'cylShList');
      await cylFlingPastEnd(driver, false);
      const text: string = await cylText(driver, CYL_SH_STATE);
      cylExpect('the bar was hidden and came back', cylCount(text, 'changes') >= 2, text);
      done();
    });

    // [EN] OnScrollUp is for content that starts at its end, such as a chat. The way counts upwards: a scroll down before it neither shortens it nor stands in for it.
    // [CN] OnScrollUp 用于从末尾开始的内容，例如聊天。距离按向上计算：此前的向下滚动既不会缩短它，也不能代替它。
    it('OnScrollUp: up from the end of a page the bar stays for 40 vp and is gone after a longer way', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600, false, 'cylShScroll', true);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.3);
      await cylExpectShown(driver, 'OnScrollUp, after scrolling down', true);
      // [EN] Slow, so the page does not glide on far. [CN] 速度较慢，页面不会继续滑行很远。
      const short: number = 40 * display.getDefaultDisplaySync().densityPixels / display.getDefaultDisplaySync().height;
      await cylMove(driver, 0.5, 0.4, 0.5, 0.4 + short, 200);
      await cylExpectShown(driver, 'OnScrollUp, 40 vp up', true);
      await cylMove(driver, 0.5, 0.35, 0.5, 0.65);
      await cylExpectShown(driver, 'OnScrollUp, farther up', false);
      done();
    });

    it('OnScrollUp: after another tab and back, up from the end of a page hides the bar, and down shows it', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600, false, 'cylShScroll', true);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.3);
      await cylClick(driver, 'cyl-tab-cylShList');
      await driver.delayMs(800);
      await cylClick(driver, 'cyl-tab-cylShScroll');
      await driver.delayMs(800);
      await cylMove(driver, 0.5, 0.35, 0.5, 0.65);
      await cylExpectShown(driver, 'OnScrollUp, up after another tab', false);
      await cylMove(driver, 0.5, 0.6, 0.5, 0.4);
      await cylExpectShown(driver, 'OnScrollUp, down again', true);
      done();
    });

    it('a FlatDesign bar hidden by scrolling is there after a switch to Liquid Glass, and the callback says so', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.3);
      await cylExpectShown(driver, 'FlatDesign after scrolling down', false);
      await cylClick(driver, 'cyl-sh-style');
      await driver.delayMs(1200);
      await cylExpectShown(driver, 'after the switch to Liquid Glass', true);
      const part: number = await cylBarPart(driver);
      cylExpect('the bar is expanded', part > 0.5, `${part} of the display`);
      done();
    });

    it('a Liquid Glass bar minimized to a ball starts expanded after FlatDesign and back', 0, async (done: Function) => {
      const driver = await cylOpenScrollHide(600, true);
      await cylMove(driver, 0.5, 0.75, 0.5, 0.3);
      const ball: number = await cylBarPart(driver);
      cylExpect('scrolling minimized the bar', ball < 0.25, `${ball} of the display`);
      await cylClick(driver, 'cyl-sh-style');
      await driver.delayMs(1000);
      await cylClick(driver, 'cyl-sh-style');
      await driver.delayMs(1200);
      const back: number = await cylBarPart(driver);
      cylExpect('the bar is expanded', back > 0.5, `${back} of the display`);
      done();
    });
  });
}
