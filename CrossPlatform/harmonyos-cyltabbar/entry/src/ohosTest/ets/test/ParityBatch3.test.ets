import { display } from '@kit.ArkUI';
import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylBounds, cylClick, cylOpenScreen, cylText } from './ParityTestSupport';

/** [EN] "w / h" or "l / r / t / b" of a label as numbers. [CN] 标签中 “w / h” 或 “l / r / t / b” 的数值。 */
function cylNumbers(text: string): number[] {
  return text.split('/').map((part: string) => Number(part.trim()));
}

/**
 * [EN] The values the page gave its items (vp), read from its `cyl-p3-props` label, so no expectation below copies a number of the page or of
 *      the item: item width, insets top / bottom / leading / trailing, accessory width / height / small side.
 * [CN] 页面传给各条目的值（vp），从其 `cyl-p3-props` 标签读取，所以下面的期望值不再抄写页面或条目里的数字：条目宽度、四个内边距、附件宽 / 高 / 小边长。
 */
interface CYLP3Props {
  itemWidth: number;
  top: number;
  bottom: number;
  leading: number;
  trailing: number;
  accessoryWidth: number;
  accessoryHeight: number;
  accessorySmall: number;
}

async function cylMeasured(): Promise<Driver> {
  const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
  await cylClick(driver, 'cyl-p3-measure');
  await driver.delayMs(500);
  return driver;
}

async function cylProps(driver: Driver): Promise<CYLP3Props> {
  const n = cylNumbers(await cylText(driver, 'cyl-p3-props'));
  expect(n.length === 8 && n.every((value: number) => Number.isFinite(value))).assertTrue();
  return {
    itemWidth: n[0], top: n[1], bottom: n[2], leading: n[3], trailing: n[4],
    accessoryWidth: n[5], accessoryHeight: n[6], accessorySmall: n[7]
  };
}

/**
 * [EN] PR 885: the layout props of `CYLAnimatedItemView` (`alignment`, `contentInset…`, `accessoryWidth` / `accessoryHeight`, `iconHidden`,
 *      `dragMovesView`). The entry app's page `testability/pages/ParityBatch3` (pages/ParityBatch3) measures its items and writes px values into labels;
 *      this suite opens it, presses Measure, reads the labels and the components' bounds and compares them in vp (px / display density). Tolerance 2 vp.
 *      The cases share one page (opened by the first, kept for the rest), change nothing on it except the drag case, and may run in any order.
 *      Left-to-right only: the page is not mirrored, so a swapped leading / trailing shows as a wrong sign in the inset case.
 *      Measured, not asserted against the item's constants: a sizesToContent item's accessory box is at least 44 x 44 vp (`constraintSize`
 *      in `cylAccessory`), so an accessory side below 44 vp changes the image but not the item's size; the cases derive that box from a
 *      default item on the page.
 * [CN] PR 885：`CYLAnimatedItemView` 的布局属性。entry 应用的 `testability/pages/ParityBatch3` 页面（pages/ParityBatch3）测量各条目并把 px 数值写入标签；
 *      本套件打开该页，点 Measure，读取标签与组件边界，并以 vp（px / 屏幕密度）比较。容差 2 vp。各用例共用一个页面（由第一个打开，其余沿用），
 *      除拖动用例外不改变页面，可任意顺序运行。仅限从左到右：页面不镜像，所以前缘 / 后缘互换会在内边距用例中表现为符号错误。
 *      测量值而非条目常量：sizesToContent 条目的附件框至少 44 x 44 vp（`cylAccessory` 中的 `constraintSize`），所以小于 44 vp 的附件边长只改变图片、不改变条目大小；
 *      用例用页面上的默认条目推出该框。
 */
export default function parityBatch3Test() {
  describe('ParityBatch3', () => {
    it('alignment Leading puts the title against the leading edge, Center does not', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const centered = Number(await cylText(driver, 'cyl-p3-center-left')) / density;
      const leading = Number(await cylText(driver, 'cyl-p3-leading-left')) / density;
      console.info(`[ParityBatch3] title left: Center ${centered} vp, Leading ${leading} vp (density ${density}, item ${props.itemWidth} vp)`);
      expect(Number.isFinite(centered) && Number.isFinite(leading)).assertTrue();
      // [EN] Centered, the title is about half the free width away from the edge; against the leading edge it is far closer. [CN] 居中时标题离边缘约一半空闲宽度；靠前缘时近得多。
      expect(leading < props.itemWidth * 0.1).assertTrue();
      expect(centered - leading > props.itemWidth * 0.2).assertTrue();
      done();
    });

    it('contentInset adds leading + trailing to the width, and makes the item taller than the plain one by at least the smaller of top and bottom', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const inset = cylNumbers(await cylText(driver, 'cyl-p3-inset-size'));
      const plain = cylNumbers(await cylText(driver, 'cyl-p3-plain-size'));
      console.info(`[ParityBatch3] inset ${inset} px, plain ${plain} px`);
      expect(Math.abs((inset[0] - plain[0]) / density - (props.leading + props.trailing)) <= 2).assertTrue();
      // [EN] The inset item has top + bottom more than its content; the plain item may rest on the minimum height, so it is only never taller. [CN] 有内边距的条目比内容多出 top + bottom；无内边距的条目可能停在最小高度，所以只断言它不更高。
      expect(inset[1] / density >= plain[1] / density + Math.min(props.top, props.bottom)).assertTrue();
      done();
    });

    it('each inset lands on its own edge: the gaps to the left and right, top and bottom differ by the inset difference', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The title's gaps to the item's left, right, top and bottom edges; the fixed padding is equal on both sides of an axis, so the
      //      difference of the two gaps is the difference of the two insets (leading - trailing, top - bottom), whatever the fixed padding is.
      // [CN] 标题到条目左、右、上、下边缘的间距；同一轴上两侧的固定内边距相等，所以两侧间距之差等于两个内边距之差（leading - trailing、top - bottom），与固定内边距无关。
      const gaps = cylNumbers(await cylText(driver, 'cyl-p3-edges-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] edge gaps l/r/t/b ${gaps} vp for insets leading ${props.leading}, trailing ${props.trailing}, top ${props.top}, bottom ${props.bottom}`);
      expect(gaps.length === 4 && gaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      expect(Math.abs((gaps[0] - gaps[1]) - (props.leading - props.trailing)) <= 2).assertTrue();
      expect(Math.abs((gaps[2] - gaps[3]) - (props.top - props.bottom)) <= 2).assertTrue();
      expect(gaps[0] >= props.leading && gaps[1] >= props.trailing && gaps[2] >= props.top && gaps[3] >= props.bottom).assertTrue();
      done();
    });

    it('accessoryWidth and accessoryHeight resize the accessory image itself, and the item only when they exceed its box', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const big = await cylBounds(driver, 'cyl-p3-accessory-accessory-image');
      const small = await cylBounds(driver, 'cyl-p3-accessory-small-accessory-image');
      const normal = await cylBounds(driver, 'cyl-p3-accessory-default-accessory-image');
      const box = await cylBounds(driver, 'cyl-p3-accessory-default-accessory');
      const bigItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-size'));
      const smallItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-small-size'));
      const normalItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-default-size'));
      const boxWidth = (box.right - box.left) / density;
      const boxHeight = (box.bottom - box.top) / density;
      console.info(`[ParityBatch3] accessory image ${props.accessoryWidth} x ${props.accessoryHeight}: ${big.right - big.left} x ${big.bottom - big.top} px, ` +
        `${props.accessorySmall} x ${props.accessorySmall}: ${small.right - small.left} x ${small.bottom - small.top} px, default: ` +
        `${normal.right - normal.left} x ${normal.bottom - normal.top} px, default box ${boxWidth} x ${boxHeight} vp`);
      // [EN] The image's own size follows the props (the default is the 18 vp of iOS). [CN] 图片自身大小随 prop 变化（默认为 iOS 的 18 vp）。
      expect(Math.abs((big.right - big.left) / density - props.accessoryWidth) <= 1).assertTrue();
      expect(Math.abs((big.bottom - big.top) / density - props.accessoryHeight) <= 1).assertTrue();
      expect(Math.abs((small.right - small.left) / density - props.accessorySmall) <= 1).assertTrue();
      expect(Math.abs((small.bottom - small.top) / density - props.accessorySmall) <= 1).assertTrue();
      expect(Math.abs((normal.right - normal.left) / density - 18) <= 1).assertTrue();
      expect(Math.abs((normal.bottom - normal.top) / density - 18) <= 1).assertTrue();
      // [EN] The item grows by what the image exceeds the box by; an image inside the box (28, 18) leaves the item's size alone. [CN] 图片超出框的部分使条目增大；框内的图片（28、18）不改变条目大小。
      expect(Math.abs((bigItem[0] - normalItem[0]) / density - (props.accessoryWidth - boxWidth)) <= 3).assertTrue();
      expect((bigItem[1] - normalItem[1]) / density >= props.accessoryHeight - boxHeight - 6).assertTrue();
      expect(Math.abs((smallItem[0] - normalItem[0]) / density) <= 2).assertTrue();
      expect(Math.abs((smallItem[1] - normalItem[1]) / density) <= 2).assertTrue();
      done();
    });

    it('iconHidden removes the icon from the item', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const density = display.getDefaultDisplaySync().densityPixels;
      const hidden = cylNumbers(await cylText(driver, 'cyl-p3-icon-hidden-size'));
      const shown = cylNumbers(await cylText(driver, 'cyl-p3-icon-shown-size'));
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
