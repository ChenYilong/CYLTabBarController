import { describe, it } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { CYLLocalizationLanguage, CYLSetLocalizationLanguage } from 'cyl-tab-bar-controller';
import { cylBounds, cylClick, cylCount, cylExpect, cylExpectNear, cylOpenScreen, cylRestoreLanguage, cylText } from './ParityTestSupport';

/** [EN] Opens the page and sets the state with the button `state`. [CN] 打开页面并用按钮 `state` 设置状态。 */
async function cylOpenStack(state: string): Promise<Driver> {
  try {
    const driver = await cylOpenScreen('testability/pages/StackTaps', 'cyl-st-counts');
    await cylClick(driver, state);
    await driver.delayMs(300);
    return driver;
  } catch (error) {
    console.error(`[StackTaps] cylOpenStack threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Runs `tap` and asserts how much each count grew. [CN] 执行 `tap` 并断言每个计数增加了多少。 */
async function cylExpectGrowth(driver: Driver, what: string, tap: () => Promise<void>, action: number, background: number, row: number): Promise<void> {
  try {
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
  } catch (error) {
    console.error(`[StackTaps] cylExpectGrowth threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] A tap on the empty space of the stack: 12 px inside the host row's top left corner. [CN] 点击堆叠的空白处：宿主行左上角向内 12 px。 */
async function cylTapEmpty(driver: Driver): Promise<void> {
  try {
    const row = await cylBounds(driver, 'cyl-st-row');
    await driver.click(row.left + 12, row.top + 12);
  } catch (error) {
    console.error(`[StackTaps] cylTapEmpty threw: ${error}`);
    throw error as Error;
  }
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
      const density = display.getDefaultDisplaySync().densityPixels;
      const upper = await cylBounds(driver, 'cyl-st-act-element');
      const lower = await cylBounds(driver, 'cyl-st-plain-element');
      cylExpectNear('column: the gap is the default spacing in vp', (lower.top - upper.bottom) / density, 16, 1);
      await cylClick(driver, 'cyl-st-horizontal');
      await driver.delayMs(300);
      const first = await cylBounds(driver, 'cyl-st-act-element');
      const second = await cylBounds(driver, 'cyl-st-plain-element');
      cylExpect('the second item is right of the first', second.left >= first.right, `first ${first.left}..${first.right}, second ${second.left}..${second.right}`);
      cylExpect('the two items share a row', second.top < first.bottom && first.top < second.bottom, `first ${first.top}..${first.bottom}, second ${second.top}..${second.bottom}`);
      cylExpectNear('row: the gap is the default spacing in vp', (second.left - first.right) / density, 16, 1);
      done();
    });

    it('a stack created with dispatchesItemTaps false leaves the tap to the host row', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/StackTaps', 'cyl-st-counts');
      await cylExpectGrowth(driver, 'the item', () => cylClick(driver, 'cyl-st-still-element'), 0, 0, 1);
      done();
    });

    // [EN] Keep this case last: it changes the app language (restored at the end) and opens the page again. [CN] 此用例须放在最后：它修改应用语言（结束时恢复）并重新打开页面。
    it('right to left: the gap of a horizontal stack stays between the two items', 0, async (done: Function) => {
      const language = CYLLocalizationLanguage();
      CYLSetLocalizationLanguage('ar');
      try {
        // [EN] The probe id does not exist, so the page is opened again and laid out in the new direction. [CN] 探测 id 不存在，所以页面会重新打开并按新方向布局。
        const driver = await cylOpenScreen('testability/pages/StackTaps', 'cyl-st-none');
        await cylClick(driver, 'cyl-st-horizontal');
        await driver.delayMs(300);
        const density = display.getDefaultDisplaySync().densityPixels;
        const first = await cylBounds(driver, 'cyl-st-act-element');
        const second = await cylBounds(driver, 'cyl-st-plain-element');
        cylExpectNear('the gap, right to left', (first.left - second.right) / density, 16, 1);
      } finally {
        cylRestoreLanguage(language);
      }
      done();
    });
  });
}
