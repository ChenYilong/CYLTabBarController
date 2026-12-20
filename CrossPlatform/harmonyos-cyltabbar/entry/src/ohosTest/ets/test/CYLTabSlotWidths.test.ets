import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { CYLSetLocalizationLanguage } from 'cyl-tab-bar-controller';
import { i18n } from '@kit.LocalizationKit';

/** [EN] The left edge and width (vp) of the component with `id`. [CN] 指定 id 组件的左边缘与宽度（vp）。 */
function cylSpan(uiContext: UIContext, id: string): number[] {
  const rect = uiContext.getComponentUtils().getRectangleById(id);
  return [uiContext.px2vp(rect.windowOffset.x), uiContext.px2vp(rect.size.width)];
}

/**
 * [EN] Waits `ms` milliseconds; `driver.delayMs` may throw, and a failed wait only shortens the pause, so the error is logged and dropped.
 * [CN] 等待 `ms` 毫秒；`driver.delayMs` 可能抛出异常，等待失败只会缩短停顿，因此记录错误后忽略。
 */
async function cylPause(driver: Driver, ms: number): Promise<void> {
  try {
    await driver.delayMs(ms);
  } catch (error) {
    console.info(`[CYLAnimatedItemBadgeAnchor] pause failed: ${JSON.stringify(error)}`);
  }
}

/**
 * [EN] Waits until the Liquid Glass lens stops moving: its rectangle is the same in two reads 200 ms apart, at most `limitMs` (2 s).
 * [CN] 等到液态玻璃镜片停止移动：相隔 200 毫秒的两次读取矩形相同，最多等待 `limitMs`（2 秒）。
 */
async function cylLensSettled(driver: Driver, uiContext: UIContext, limitMs: number = 2000): Promise<number[]> {
  let previous = cylSpan(uiContext, 'cyl-glass-lens');
  for (let waited = 0; waited < limitMs; waited += 200) {
    await cylPause(driver, 200);
    const now = cylSpan(uiContext, 'cyl-glass-lens');
    if (Math.abs(now[0] - previous[0]) < 0.5 && Math.abs(now[1] - previous[1]) < 0.5) {
      return now;
    }
    previous = now;
  }
  return previous;
}

/**
 * [EN] Whether the app language ran right to left before the case (the language string itself may differ before and after).
 * [CN] 用例之前应用语言是否为从右到左（语言字符串本身在前后可能不同）。
 */
let cylRtlBefore: boolean = false;

/**
 * [EN] Starts the right to left cases: sets the app language to Arabic (`CYLSetLocalizationLanguage('ar')`, as EntryAbility does), shows a fresh
 *      four tab bar, waits (at most 2 s) until it is mirrored (the first tab is the rightmost) and asserts that, then returns the tab ids and a
 *      `check` that waits for the lens, then asserts it sits on the selected tab and on no other slot (its center is inside that tab only;
 *      its left is the tab's less 4 vp and its width the tab's plus 8 vp, tolerance 2 vp). Every case ends with `cylRtlEnd`.
 * [CN] 开始从右到左用例：把应用语言设为阿拉伯语（`CYLSetLocalizationLanguage('ar')`，与 EntryAbility 相同），显示一个新的四 Tab TabBar，
 *      等待（最多 2 秒）其镜像完成（第一个 Tab 在最右）并断言，返回各 Tab 的 id 与 `check`：等镜片停下后断言它位于选中的 Tab 上而不在其他槽位上
 *      （中心只在该 Tab 内；左边缘为 Tab 左边缘减 4 vp，宽度为 Tab 宽度加 8 vp，容差 2 vp）。每个用例以 `cylRtlEnd` 结束。
 */
async function cylRtlStart(driver: Driver): Promise<CYLRtlCase> {
  cylRtlBefore = i18n.isRTL(i18n.System.getAppPreferredLanguage());
  CYLSetLocalizationLanguage('ar');
  AppStorage.setOrCreate('cylTestLongSlotTitle', false);
  AppStorage.setOrCreate('cylTestRtlBar', true);
  const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
  const ids: string[] = ['cylTestSlotHome', 'cylTestSlotOther', 'cylTestSlotC', 'cylTestSlotD'];
  const spans = (): number[][] => ids.map((id: string) => cylSpan(ui, `cyl-tab-${id}`));
  for (let waited = 0; waited < 2000; waited += 200) {
    await cylPause(driver, 200);
    const tabs = spans();
    if (tabs[3][1] > 0 && tabs[0][0] > tabs[1][0] && tabs[1][0] > tabs[2][0] && tabs[2][0] > tabs[3][0]) {
      break;
    }
  }
  const first = spans();
  console.info(`[CYLAnimatedItemBadgeAnchor] rtl tabs ${JSON.stringify(first)}`);
  // [EN] The bar really runs right to left: each next tab is further left. [CN] TabBar 确实从右到左排列：后一个 Tab 更靠左。
  expect(first[0][0] > first[1][0] && first[1][0] > first[2][0] && first[2][0] > first[3][0]).assertTrue();
  const check = async (selected: number, step: string): Promise<void> => {
    const lens = await cylLensSettled(driver, ui);
    const tabs = spans();
    const center = lens[0] + lens[1] / 2;
    console.info(`[CYLAnimatedItemBadgeAnchor] rtl ${step} tabs ${JSON.stringify(tabs)} lens ${lens}`);
    tabs.forEach((tab: number[], i: number) => {
      expect((center >= tab[0] && center <= tab[0] + tab[1]) === (i === selected)).assertTrue();
    });
    expect(Math.abs(lens[0] - (tabs[selected][0] - 4)) <= 2).assertTrue();
    expect(Math.abs(lens[1] - (tabs[selected][1] + 8)) <= 2).assertTrue();
  };
  return { ids, check };
}

/** [EN] What `cylRtlStart` hands to a case. [CN] `cylRtlStart` 交给用例的内容。 */
/**
 * [EN] Ends a right to left case: hides the right to left bar and gives the app language back to the system (`CYLSetLocalizationLanguage('')`),
 *      then asserts the language runs in the direction it had when the case began. [CN] 结束从右到左用例：隐藏从右到左的 TabBar，把应用语言还给系统（`CYLSetLocalizationLanguage('')`），并断言语言的排列方向与用例开始时相同。
 */
async function cylRtlEnd(driver: Driver): Promise<void> {
  AppStorage.setOrCreate('cylTestRtlBar', false);
  CYLSetLocalizationLanguage('');
  await cylPause(driver, 200);
  expect(i18n.isRTL(i18n.System.getAppPreferredLanguage())).assertEqual(cylRtlBefore);
}

interface CYLRtlCase {
  ids: string[];
  check: (selected: number, step: string) => Promise<void>;
}

/**
 * [EN] Tab slot widths follow the titles, as the iOS Liquid Glass bar: equal while every title fits; a title longer than its equal share widens its
 *      slot with the room short tabs leave, the other slots' total is unchanged (the plus button keeps its share), and the Liquid Glass lens covers the selected slot. Tolerance 2 vp.
 * [CN] Tab 槽位宽度随标题变化（与 iOS 液态玻璃相同）：所有标题放得下时等分；超过等分宽度的标题使用短 Tab 让出的空间加宽槽位，其余槽位总宽不变（加号按钮保持
 *      等分宽度），液态玻璃镜片覆盖选中的槽位。容差 2 vp。
 */
export default function cylTabSlotWidthsTest() {
  describe('CYLTabSlotWidths', () => {
    it('slots stay equal for short titles and follow a long one, with the lens on it', 0, async (done: Function) => {
      const driver = Driver.create();
      AppStorage.setOrCreate('cylTestRtlBar', false);
      AppStorage.setOrCreate('cylTestLongSlotTitle', false);
      await driver.delayMs(1500);
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const homeBefore = cylSpan(ui, 'cyl-tab-cylTestSlotHome');
      const otherBefore = cylSpan(ui, 'cyl-tab-cylTestSlotOther');
      console.info(`[CYLAnimatedItemBadgeAnchor] slots short ${homeBefore} ${otherBefore}`);
      expect(Math.abs(homeBefore[1] - otherBefore[1]) <= 2).assertTrue();
      AppStorage.setOrCreate('cylTestLongSlotTitle', true);
      await driver.delayMs(1500);
      const home = cylSpan(ui, 'cyl-tab-cylTestSlotHome');
      const other = cylSpan(ui, 'cyl-tab-cylTestSlotOther');
      const lens = cylSpan(ui, 'cyl-glass-lens');
      console.info(`[CYLAnimatedItemBadgeAnchor] slots long home ${home} other ${other} lens ${lens}`);
      expect(other[1] - home[1] > 15).assertTrue();
      expect(home[1] >= 66 + 4 - 0.5).assertTrue();
      expect(Math.abs(home[1] + other[1] - homeBefore[1] - otherBefore[1]) <= 2).assertTrue();
      expect(Math.abs(lens[0] - (other[0] - 4)) <= 2).assertTrue();
      expect(Math.abs(lens[1] - (other[1] + 8)) <= 2).assertTrue();
      done();
    });
    // [EN] Real touches on the widened slots: a tap selects and the lens follows, and a drag ends on the slot under the finger.
    // [CN] 在加宽的槽位上做真实触摸：点击选中且镜片跟随；拖动结束于手指下的槽位。
    it('taps and a drag land on the widened slots, and the app keeps answering', 0, async (done: Function) => {
      const driver = Driver.create();
      AppStorage.setOrCreate('cylTestRtlBar', false);
      AppStorage.setOrCreate('cylTestLongSlotTitle', true);
      await driver.delayMs(1000);
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const check = async (id: string, step: string): Promise<void> => {
        await driver.delayMs(2000);
        const tab = cylSpan(ui, id);
        const lens = cylSpan(ui, 'cyl-glass-lens');
        console.info(`[CYLAnimatedItemBadgeAnchor] slots ${step} tab ${tab} lens ${lens}`);
        expect(Math.abs(lens[0] - (tab[0] - 4)) <= 2).assertTrue();
        expect(Math.abs(lens[1] - (tab[1] + 8)) <= 2).assertTrue();
      };
      await (await driver.findComponent(ON.id('cyl-tab-cylTestSlotHome'))).click();
      await check('cyl-tab-cylTestSlotHome', 'tapHome');
      await (await driver.findComponent(ON.id('cyl-tab-cylTestSlotOther'))).click();
      await check('cyl-tab-cylTestSlotOther', 'tapOther');
      const from = await (await driver.findComponent(ON.id('cyl-tab-cylTestSlotOther'))).getBoundsCenter();
      const to = await (await driver.findComponent(ON.id('cyl-tab-cylTestSlotHome'))).getBoundsCenter();
      await driver.swipe(from.x, from.y, to.x, to.y, 600);
      await check('cyl-tab-cylTestSlotHome', 'drag');
      done();
    });
    // [EN] Right to left (four cases, each well under the 15 s the suite allows per case): a separate four tab bar (the first tab at the far right,
    //      the plus button in the middle) is shown in an Arabic app language. `cylRtlStart` sets the language and shows the bar; `cylRtlEnd`
    //      hides it and gives the language back in `finally`, so a failed assertion cannot leave the page or the language changed.
    // [CN] 从右到左（四个用例，每个都远低于测试套件允许的每用例 15 秒）：在阿拉伯语应用语言下显示另一个四 Tab 的 TabBar（第一个 Tab 在最右，
    //      加号按钮居中）。`cylRtlStart` 设置语言并显示该 TabBar；`cylRtlEnd` 在 `finally` 中隐藏它并归还语言，因此断言失败也不会让页面或语言停留在被改变的状态。
    it('right to left: tapping each tab puts the lens on that tab and on no other slot', 0, async (done: Function) => {
      const driver = Driver.create();
      try {
        const rtl = await cylRtlStart(driver);
        for (let i = 0; i < rtl.ids.length; i++) {
          await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[i]}`))).click();
          await rtl.check(i, `tap${i}`);
        }
      } finally {
        try {
          await cylRtlEnd(driver);
        } finally {
          done();
        }
      }
    });
    // [EN] One drag per case (each takes about 5 s on the emulator, the suite allows 15 s): from the first tab to the third (towards the screen's
    //      left in right to left) and from the last to the second (towards the right).
    // [CN] 每个用例一次拖动（模拟器上约 5 秒，测试套件允许 15 秒）：从第一个 Tab 拖到第三个（从右到左排列时朝屏幕左侧），以及从最后一个拖到第二个（朝右侧）。
    const cylRtlDrags: number[][] = [[0, 2], [3, 1]];
    cylRtlDrags.forEach((drag: number[]) => {
      it(`right to left: a drag from tab ${drag[0]} ends with the lens on tab ${drag[1]} under the finger`, 0, async (done: Function) => {
        const driver = Driver.create();
        try {
          const rtl = await cylRtlStart(driver);
          await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[drag[0]]}`))).click();
          await rtl.check(drag[0], 'start');
          const a = await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[drag[0]]}`))).getBoundsCenter();
          const b = await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[drag[1]]}`))).getBoundsCenter();
          await driver.swipe(a.x, a.y, b.x, b.y, 500);
          await rtl.check(drag[1], `drag${drag[0]}to${drag[1]}`);
        } finally {
          try {
            await cylRtlEnd(driver);
          } finally {
            done();
          }
        }
      });
    });
    it('right to left: tapping the selected tab again keeps the lens on it', 0, async (done: Function) => {
      const driver = Driver.create();
      try {
        const rtl = await cylRtlStart(driver);
        await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[2]}`))).click();
        await rtl.check(2, 'select');
        await (await driver.findComponent(ON.id(`cyl-tab-${rtl.ids[2]}`))).click();
        await rtl.check(2, 'retap');
      } finally {
        try {
          await cylRtlEnd(driver);
        } finally {
          done();
        }
      }
    });
  });
}
