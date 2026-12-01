import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { display } from '@kit.ArkUI';

/**
 * [EN] A title-only CYLAnimatedItemView shows its badge, centred 2 vp right of the title's top right corner, as on iOS and Android. The bounds
 *      come from the device's layout; the tolerance is 2 vp.
 * [CN] 只有标题的 CYLAnimatedItemView 显示角标，其中心位于标题右上角右侧 2 vp 处，与 iOS、Android 相同。边界取自设备上的布局，容差 2 vp。
 */
export default function cylAnimatedItemBadgeAnchorTest() {
  describe('CYLAnimatedItemBadgeAnchor', () => {
    it('with no icon the badge sits on the title top right corner', 0, async (done: Function) => {
      const driver = Driver.create();
      await driver.delayMs(1000);
      const title = await driver.findComponent(ON.text('Inbox'));
      const badge = await driver.findComponent(ON.text('7'));
      expect(title !== null && title !== undefined).assertTrue();
      expect(badge !== null && badge !== undefined).assertTrue();
      const titleBounds = await title.getBounds();
      const badgeBounds = await badge.getBounds();
      const density = display.getDefaultDisplaySync().densityPixels;
      const dx = (badgeBounds.left + badgeBounds.right) / 2 - (titleBounds.right + 2 * density);
      const dy = (badgeBounds.top + badgeBounds.bottom) / 2 - titleBounds.top;
      console.info(`[CYLAnimatedItemBadgeAnchor] title ${JSON.stringify(titleBounds)} badge ${JSON.stringify(badgeBounds)} dx ${dx} dy ${dy}`);
      expect(Math.abs(dx) <= 2 * density).assertTrue();
      expect(Math.abs(dy) <= 2 * density).assertTrue();
      done();
    });
  });
}
