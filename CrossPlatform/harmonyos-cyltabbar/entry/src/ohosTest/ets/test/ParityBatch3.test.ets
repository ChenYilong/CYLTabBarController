import { display } from '@kit.ArkUI';
import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylClick, cylOpenScreen, cylText } from './ParityTestSupport';

/** [EN] "w / h" of a size label as numbers. [CN] 尺寸标签 “w / h” 的数值。 */
function cylSize(text: string): number[] {
  return text.split('/').map((part: string) => Number(part.trim()));
}

/**
 * [EN] PR 885: the layout props of `CYLAnimatedItemView` (`alignment`, `contentInset…`, `accessoryWidth` / `accessoryHeight`, `iconHidden`,
 *      `dragMovesView`). The entry app's page `testability/pages/ParityBatch3` (pages/ParityBatch3) measures its items and writes px values into labels;
 *      this suite opens it, presses Measure, reads the labels and compares them in vp (px / display density). Tolerance 2 vp.
 * [CN] PR 885：`CYLAnimatedItemView` 的布局属性。entry 应用的 `testability/pages/ParityBatch3` 页面（pages/ParityBatch3）测量各条目并把 px 数值写入标签；
 *      本套件打开该页，点 Measure，读取标签并以 vp（px / 屏幕密度）比较。容差 2 vp。
 */
export default function parityBatch3Test() {
  describe('ParityBatch3', () => {
    it('alignment Leading puts the title against the leading edge, Center does not', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      await cylClick(driver, 'cyl-p3-measure');
      await driver.delayMs(500);
      const density = display.getDefaultDisplaySync().densityPixels;
      const centered = Number(await cylText(driver, 'cyl-p3-center-left')) / density;
      const leading = Number(await cylText(driver, 'cyl-p3-leading-left')) / density;
      console.info(`[ParityBatch3] title left: Center ${centered} vp, Leading ${leading} vp (density ${density})`);
      expect(Number.isFinite(centered) && Number.isFinite(leading)).assertTrue();
      expect(leading < 20).assertTrue();
      expect(centered - leading > 40).assertTrue();
      done();
    });

    it('contentInset adds 20 vp to the width and 60 vp to the height', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      await cylClick(driver, 'cyl-p3-measure');
      await driver.delayMs(500);
      const density = display.getDefaultDisplaySync().densityPixels;
      const inset = cylSize(await cylText(driver, 'cyl-p3-inset-size'));
      const plain = cylSize(await cylText(driver, 'cyl-p3-plain-size'));
      console.info(`[ParityBatch3] inset ${inset} px, plain ${plain} px`);
      // [EN] Same title: the width grows by leading 8 + trailing 12 vp. The plain item rests on the 44 vp minimum height, the inset one is
      //      content + 40 + 20 vp tall, so its height grows by at least 30 vp. [CN] 相同标题：宽度增加 8 + 12 vp；无内边距的条目停在 44 vp 最小高度，有内边距的为内容 + 40 + 20 vp。
      expect(Math.abs((inset[0] - plain[0]) / density - 20) <= 2).assertTrue();
      expect((inset[1] - plain[1]) / density >= 30).assertTrue();
      done();
    });

    it('accessoryWidth and accessoryHeight resize the accessory image', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      await cylClick(driver, 'cyl-p3-measure');
      await driver.delayMs(500);
      const density = display.getDefaultDisplaySync().densityPixels;
      const big = cylSize(await cylText(driver, 'cyl-p3-accessory-size'));
      const normal = cylSize(await cylText(driver, 'cyl-p3-accessory-default-size'));
      console.info(`[ParityBatch3] accessory 80 x 60: ${big} px, default 18 x 18: ${normal} px`);
      // [EN] The accessory box is at least 44 x 44 vp, so 80 x 60 widens the item by 36 vp and makes it at least 10 vp taller. [CN] 附件框至少 44 x 44 vp，所以 80 x 60 使条目加宽 36 vp、至少增高 10 vp。
      expect(Math.abs((big[0] - normal[0]) / density - 36) <= 3).assertTrue();
      expect((big[1] - normal[1]) / density >= 10).assertTrue();
      done();
    });

    it('iconHidden removes the icon from the item', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      await cylClick(driver, 'cyl-p3-measure');
      await driver.delayMs(500);
      const density = display.getDefaultDisplaySync().densityPixels;
      const hidden = cylSize(await cylText(driver, 'cyl-p3-icon-hidden-size'));
      const shown = cylSize(await cylText(driver, 'cyl-p3-icon-shown-size'));
      console.info(`[ParityBatch3] icon hidden ${hidden} px, shown ${shown} px`);
      expect((shown[0] - hidden[0]) / density > 10 || (shown[1] - hidden[1]) / density > 10).assertTrue();
      done();
    });

    it('dragMovesView follows the drag and springs back', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      const item = await driver.findComponent(ON.id('cyl-p3-drag'));
      expect(item !== null && item !== undefined).assertTrue();
      const bounds = await item.getBounds();
      const y = Math.round((bounds.top + bounds.bottom) / 2);
      await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 400);
      await driver.delayMs(1200);
      const density = display.getDefaultDisplaySync().densityPixels;
      const dx = Number(await cylText(driver, 'cyl-p3-drag-dx'));
      const shift = Number(await cylText(driver, 'cyl-p3-drag-shift'));
      const after = Number(await cylText(driver, 'cyl-p3-drag-after'));
      console.info(`[ParityBatch3] drag: reported dx ${dx} px, largest title shift ${shift} px, title shift after the end ${after} px`);
      expect(dx / density > 20).assertTrue();
      expect(shift / density > 5).assertTrue();
      expect(Math.abs(after / density) <= 2).assertTrue();
      done();
    });
  });
}
