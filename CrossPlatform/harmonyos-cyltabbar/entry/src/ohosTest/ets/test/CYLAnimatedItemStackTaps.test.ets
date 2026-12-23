import { describe, it } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { cylBounds, cylClick, cylCount, cylExpect, cylOpenScreen, cylText } from './ParityTestSupport';

/** [EN] Opens the page and sets the state with the button `state`. [CN] 打开页面并用按钮 `state` 设置状态。 */
async function cylOpenStack(state: string): Promise<Driver> {
  const driver = await cylOpenScreen('testability/pages/StackTaps', 'cyl-st-counts');
  await cylClick(driver, state);
  await driver.delayMs(300);
  return driver;
}

/** [EN] Runs `tap` and asserts how much each count grew. [CN] 执行 `tap` 并断言每个计数增加了多少。 */
async function cylExpectGrowth(driver: Driver, what: string, tap: () => Promise<void>, action: number, background: number, row: number): Promise<void> {
  const before = await cylText(driver, 'cyl-st-counts');
  await tap();
  await driver.delayMs(500);
  const after = await cylText(driver, 'cyl-st-counts');
  console.info(`[StackTaps] ${what}: ${before} -> ${after}`);
  const names: string[] = ['action', 'background', 'row'];
  const expected: number[] = [action, background, row];
  for (let i = 0; i < names.length; i++) {
    const grew = cylCount(after, names[i]) - cylCount(before, names[i]);
    cylExpect(`${what}: ${names[i]}`, grew === expected[i], `grew by ${grew}, expected ${expected[i]} (${after})`);
  }
}

/** [EN] A tap on the empty space of the stack: 12 px inside the host row's top left corner. [CN] 点击堆叠的空白处：宿主行左上角向内 12 px。 */
async function cylTapEmpty(driver: Driver): Promise<void> {
  const row = await cylBounds(driver, 'cyl-st-row');
  await driver.click(row.left + 12, row.top + 12);
}

/**
 * [EN] The taps of `CYLAnimatedItemStackView`, for what the code promises with `dispatchesItemTaps` true, and false without a background action.
 *      What false does with a background action, or on an item with an action, differs from iOS and is not asserted here; neither is who gets a tap
 *      on empty space with true and no background action.
 * [CN] `CYLAnimatedItemStackView` 的点击，覆盖 `dispatchesItemTaps` 为 true，以及为 false 且没有背景动作时代码的行为。为 false 且有背景动作、或点击带动作的条目时
 *      与 iOS 不同，此处不断言；为 true 且没有背景动作时点击空白处由谁接收，此处也不断言。
 */
export default function cylAnimatedItemStackTapsTest() {
  describe('CYLAnimatedItemStackTaps', () => {
    it('dispatchesItemTaps true: an item with an action runs only that action, a tap elsewhere runs the background action', 0, async (done: Function) => {
      const driver = await cylOpenStack('cyl-st-on');
      await cylExpectGrowth(driver, 'the item with an action', () => cylClick(driver, 'cyl-st-act-element'), 1, 0, 0);
      await cylExpectGrowth(driver, 'the plain item', () => cylClick(driver, 'cyl-st-plain-element'), 0, 1, 0);
      await cylExpectGrowth(driver, 'empty space', () => cylTapEmpty(driver), 0, 1, 0);
      done();
    });

    it('dispatchesItemTaps false without a background action: the host row gets the tap', 0, async (done: Function) => {
      const driver = await cylOpenStack('cyl-st-off-none');
      await cylExpectGrowth(driver, 'the plain item', () => cylClick(driver, 'cyl-st-plain-element'), 0, 0, 1);
      await cylExpectGrowth(driver, 'empty space', () => cylTapEmpty(driver), 0, 0, 1);
      done();
    });

    it('turning dispatchesItemTaps off while the stack is on screen hands the taps to the host row', 0, async (done: Function) => {
      const driver = await cylOpenStack('cyl-st-on-none');
      await cylClick(driver, 'cyl-st-switch-off');
      await driver.delayMs(300);
      await cylExpectGrowth(driver, 'empty space after the switch', () => cylTapEmpty(driver), 0, 0, 1);
      done();
    });

    it('axis horizontal set while the stack is on screen puts the second item beside the first', 0, async (done: Function) => {
      const driver = await cylOpenStack('cyl-st-on');
      await cylClick(driver, 'cyl-st-horizontal');
      await driver.delayMs(300);
      const first = await cylBounds(driver, 'cyl-st-act-element');
      const second = await cylBounds(driver, 'cyl-st-plain-element');
      cylExpect('the second item is right of the first', second.left >= first.right, `first ${first.left}..${first.right}, second ${second.left}..${second.right}`);
      cylExpect('the two items share a row', second.top < first.bottom && first.top < second.bottom, `first ${first.top}..${first.bottom}, second ${second.top}..${second.bottom}`);
      done();
    });
  });
}
