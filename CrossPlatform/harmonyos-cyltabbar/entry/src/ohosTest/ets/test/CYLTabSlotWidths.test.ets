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
 * [EN] Starts the right to left cases: sets the app language to Arabic (`CYLSetLocalizationLanguage('ar')`, as EntryAbility does), shows a fresh
 *      four tab bar, waits (at most 2 s) until it is mirrored (the first tab is the rightmost) and asserts that, then returns the tab ids and a
 *      `check` that waits for the lens, then asserts it sits on the selected tab and on no other slot (its center is inside that tab only;
 *      its left is the tab's less 4 vp and its width the tab's plus 8 vp, tolerance 2 vp). Every case ends with `cylRtlEnd`.
 * [CN] 开始从右到左用例：把应用语言设为阿拉伯语（`CYLSetLocalizationLanguage('ar')`，与 EntryAbility 相同），显示一个新的四 Tab TabBar，
 *      等待（最多 2 秒）其镜像完成（第一个 Tab 在最右）并断言，返回各 Tab 的 id 与 `check`：等镜片停下后断言它位于选中的 Tab 上而不在其他槽位上
 *      （中心只在该 Tab 内；左边缘为 Tab 左边缘减 4 vp，宽度为 Tab 宽度加 8 vp，容差 2 vp）。每个用例以 `cylRtlEnd` 结束。
 */
async function cylRtlStart(driver: Driver): Promise<CYLRtlCase> {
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
 * [EN] Whether the window lays the left to right bar out left to right now: the bar's first tab (`cylTestSlotHome`) is left of its second (`cylTestSlotOther`), both laid out (widths above 0).
 *      This is measured layout, not the app language string: after `CYLSetLocalizationLanguage('')` `getAppPreferredLanguage()` returns the word `default`, which `i18n.isRTL` reports as left to right
 *      whether or not the window is still mirrored.
 * [CN] 窗口现在是否把从左到右的 TabBar 从左到右排列：第一个 Tab（`cylTestSlotHome`）在第二个（`cylTestSlotOther`）左边，且都已布局（宽度大于 0）。
 *      这里测的是实际布局而不是应用语言字符串：`CYLSetLocalizationLanguage('')` 之后 `getAppPreferredLanguage()` 返回 `default`，`i18n.isRTL` 对它总是返回否，无论窗口是否仍然镜像。
 */
function cylLtrNow(ui: UIContext): boolean {
  const home = cylSpan(ui, 'cyl-tab-cylTestSlotHome');
  const other = cylSpan(ui, 'cyl-tab-cylTestSlotOther');
  return home[1] > 0 && other[1] > 0 && home[0] < other[0];
}

/**
 * [EN] Waits (at most `limitMs`, polling every 200 ms) until `cylLtrNow`. Returns whether it did.
 * [CN] 等待（最多 `limitMs`，每 200 毫秒轮询一次）直到 `cylLtrNow` 成立；返回是否成立。
 */
async function cylWaitLtr(driver: Driver, ui: UIContext, limitMs: number): Promise<boolean> {
  for (let waited = 0; waited < limitMs; waited += 200) {
    if (cylLtrNow(ui)) {
      return true;
    }
    await cylPause(driver, 200);
  }
  return cylLtrNow(ui);
}

/**
 * [EN] Ends a right to left case: shows the left to right bar again, gives the app language back to the system (`CYLSetLocalizationLanguage('')`) and waits (at most 5 s) until the window
 *      really lays the bar out left to right (`cylLtrNow`). If it does not return after 2.5 s, the language is nudged once through an explicit left to right language and given back again
 *      (logged). A window that is still mirrored after the wait fails the case: the later suites read this window.
 * [CN] 结束从右到左用例：重新显示从左到右的 TabBar，把应用语言还给系统（`CYLSetLocalizationLanguage('')`），并等待（最多 5 秒）窗口真正把 TabBar 从左到右排列（`cylLtrNow`）。
 *      若 2.5 秒后仍未恢复，则经由明确的从左到右语言推动一次再归还（有日志）。等待后窗口仍为镜像则用例失败：之后的套件读取的是这个窗口。
 */
async function cylRtlEnd(driver: Driver): Promise<void> {
  AppStorage.setOrCreate('cylTestRtlBar', false);
  CYLSetLocalizationLanguage('');
  const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
  let back = await cylWaitLtr(driver, ui, 2500);
  if (!back) {
    console.warn('[CYLAnimatedItemBadgeAnchor] rtl end: still mirrored after 2.5 s, nudging the language through en-Latn-US');
    CYLSetLocalizationLanguage('en-Latn-US');
    await cylPause(driver, 400);
    CYLSetLocalizationLanguage('');
    back = await cylWaitLtr(driver, ui, 2500);
  }
  console.info(`[CYLAnimatedItemBadgeAnchor] rtl end: left to right again ${back}, home ${cylSpan(ui, 'cyl-tab-cylTestSlotHome')} other ${cylSpan(ui, 'cyl-tab-cylTestSlotOther')}`);
  expect(back).assertTrue();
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
  // [EN] The app language when the suite is built, before any case changes it; the guard case compares with it. [CN] 套件构建时（任何用例改变它之前）的应用语言；守卫用例与之比较。
  const cylLanguageAtStart: string = i18n.System.getAppPreferredLanguage();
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
    // [EN] Right to left (four cases and a guard, each well under the 15 s the suite allows per case): a separate four tab bar (the first tab at the far right,
    //      the plus button in the middle) is shown in an Arabic app language. `cylRtlStart` sets the language and shows the bar; `cylRtlEnd`
    //      hides it and gives the language back in `finally`, so a failed assertion cannot leave the page or the language changed.
    // [CN] 从右到左（四个用例与一个守卫，每个都远低于测试套件允许的每用例 15 秒）：在阿拉伯语应用语言下显示另一个四 Tab 的 TabBar（第一个 Tab 在最右，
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
    // [EN] The guard, last of the group: whatever the right to left cases did, the app language, the layout direction and a Leading item are left to right again. Later suites (ParityBatch3
    //      measures a Leading item against the left edge) read this window, so a mirrored window must fail here, in the suite that caused it.
    // [CN] 守卫，本组最后一个用例：无论从右到左用例做了什么，应用语言、布局方向与 Leading 条目都已回到从左到右。之后的套件（ParityBatch3 以左边缘衡量 Leading 条目）读取的就是这个窗口，
    //      因此镜像状态必须在造成它的套件里失败。
    it('right to left: afterwards the language and the layout are left to right, and a Leading item sits at the left edge', 0, async (done: Function) => {
      const driver = Driver.create();
      try {
        const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
        AppStorage.setOrCreate('cylTestRtlBar', false);
        expect(await cylWaitLtr(driver, ui, 5000)).assertTrue();
        expect(i18n.isRTL(i18n.System.getAppPreferredLanguage())).assertFalse();
        expect(i18n.System.getAppPreferredLanguage()).assertEqual(cylLanguageAtStart);
        AppStorage.setOrCreate('cylTestLeadingProbe', true);
        let item = [0, 0];
        let icon = [0, 0];
        for (let waited = 0; waited < 3000 && item[1] === 0; waited += 200) {
          await cylPause(driver, 200);
          item = cylSpan(ui, 'cyl-test-leading');
          icon = cylSpan(ui, 'cyl-test-leading-icon');
        }
        console.info(`[CYLAnimatedItemBadgeAnchor] rtl guard: Leading item ${item} icon group ${icon}`);
        expect(item[1] > 0 && icon[1] > 0).assertTrue();
        expect(icon[0] - item[0] >= 0 && icon[0] - item[0] < item[1] * 0.1).assertTrue();
      } finally {
        AppStorage.setOrCreate('cylTestLeadingProbe', false);
        done();
      }
    });
  });
}
