import { describe, it, expect } from '@ohos/hypium';
import { display } from '@kit.ArkUI';
import { cylBounds, cylClick, cylExpect, cylExpectNear, cylOpenScreen, cylText, cylWaitText } from './ParityTestSupport';

/** [EN] Whether any text of the window contains `part`, read from the component tree. [CN] 窗口中是否有文字包含 `part`（从组件树读取）。 */
function cylPendingShowsText(part: string): boolean {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  return uiContext.getFilteredInspectorTree(['content']).includes(part);
}

/**
 * [EN] `CYLAnimatedItemStackModel.appendItem` and `startCountdown()` without a value, on the fixture page `testability/pages/PendingParity`.
 *      Added on 2026-12-27; not built or run on an emulator yet.
 * [CN] 在夹具页面 `testability/pages/PendingParity` 上检查 `CYLAnimatedItemStackModel.appendItem` 与不带值的 `startCountdown()`。
 *      2026-12-27 添加；尚未编译，也未在模拟器上运行。
 */
export default function pendingParityTest() {
  describe('PendingParity', () => {
    // [EN] Fails when the items are not appended in order, the returned item is not the drawn one, `spacingBefore` is lost (the gap is then the
    //      stack's 4 vp), an action goes to the wrong item, or `animationUrl` does not reach the view (not ready).
    // [CN] 以下情况失败：条目未按顺序追加；返回的条目不是绘制的那个；`spacingBefore` 丢失（间距变为堆叠的 4 vp）；动作归到错误条目；`animationUrl`
    //      未到达视图（未就绪）。
    it('appendItem appends in order with its spacing, action and animation file', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/PendingParity', 'cyl-pp-taps');
      const first = await cylBounds(driver, 'cyl-pp-first-element');
      const second = await cylBounds(driver, 'cyl-pp-second-element');
      const density = display.getDefaultDisplaySync().densityPixels;
      cylExpectNear('the gap before the second item (vp)', (second.top - first.bottom) / density, 40, 2);
      await cylClick(driver, 'cyl-pp-second-element');
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'first 0, second 1', 2000)).assertEqual('first 0, second 1');
      await cylClick(driver, 'cyl-pp-first-element');
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'first 1, second 1', 2000)).assertEqual('first 1, second 1');
      expect(await cylWaitText(driver, 'cyl-pp-ready', 'true', 3000)).assertEqual('true');
      done();
    });

    // [EN] The item has `countdownDuration` 30 and the default style. Fails when the call without a value does nothing (state 0), uses another
    //      duration such as the default 60 (over 30 s left), or counts without turning the item into a countdown button (no "wait" title).
    // [CN] 条目的 `countdownDuration` 为 30，样式为默认。以下情况失败：不带值的调用什么也不做（状态 0）；使用其他时长，如默认的 60（剩余超过 30 秒）；
    //      计时但没有把条目变为倒计时按钮（没有 "wait" 标题）。
    it('startCountdown() without a value runs countdownDuration on a plain item', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/PendingParity', 'cyl-pp-taps');
      expect(await cylText(driver, 'cyl-pp-cd-state')).assertEqual('0');
      expect(cylPendingShowsText('wait ')).assertFalse();
      await cylClick(driver, 'cyl-pp-cd-start');
      expect(await cylWaitText(driver, 'cyl-pp-cd-state', '1', 2000)).assertEqual('1');
      const left = Number(await cylText(driver, 'cyl-pp-cd-remaining'));
      // [EN] A loaded emulator reads the label late, so a few seconds under 30 pass. [CN] 负载高的模拟器读标签较晚，因此比 30 少几秒也通过。
      cylExpect('seconds left of countdownDuration 30', left >= 25 && left <= 30, `${left}`);
      expect(cylPendingShowsText('wait ')).assertTrue();
      done();
    });
  });
}
