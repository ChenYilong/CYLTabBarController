import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';

/** [EN] The left edge and width (vp) of the component with `id`. [CN] 指定 id 组件的左边缘与宽度（vp）。 */
function cylSpan(uiContext: UIContext, id: string): number[] {
  const rect = uiContext.getComponentUtils().getRectangleById(id);
  return [uiContext.px2vp(rect.windowOffset.x), uiContext.px2vp(rect.size.width)];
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
    // [EN] With the default, a centered PlusButton mirrors the widths: the long title widens both sides alike.
    // [CN] 默认情况下 PlusButton 居中并镜像宽度：长标题使两侧同样加宽。
    it('a centered plus button keeps both sides equal under a long title', 0, async (done: Function) => {
      const driver = Driver.create();
      AppStorage.setOrCreate('cylTestLongSlotTitle', true);
      AppStorage.setOrCreate('cylTestSymmetricSlots', true);
      await driver.delayMs(1500);
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const home = cylSpan(ui, 'cyl-tab-cylTestSlotHome');
      const other = cylSpan(ui, 'cyl-tab-cylTestSlotOther');
      expect(Math.abs(home[1] - other[1]) <= 1).assertTrue();
      AppStorage.setOrCreate('cylTestSymmetricSlots', false);
      done();
    });
    // [EN] Real touches on the widened slots: a tap selects and the lens follows, and a drag ends on the slot under the finger.
    // [CN] 在加宽的槽位上做真实触摸：点击选中且镜片跟随；拖动结束于手指下的槽位。
    it('taps and a drag land on the widened slots, and the app keeps answering', 0, async (done: Function) => {
      const driver = Driver.create();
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
  });
}
