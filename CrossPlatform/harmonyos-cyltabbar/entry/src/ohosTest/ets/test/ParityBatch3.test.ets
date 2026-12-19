import { display } from '@kit.ArkUI';
import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylBounds, cylSettledBounds, cylClick, cylExpect, cylExpectNear, cylOpenScreen, cylText } from './ParityTestSupport';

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
  sideTop: number;
  sideLeading: number;
}

async function cylMeasured(): Promise<Driver> {
  const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
  await cylClick(driver, 'cyl-p3-measure');
  await driver.delayMs(500);
  return driver;
}

async function cylProps(driver: Driver): Promise<CYLP3Props> {
  const n = cylNumbers(await cylText(driver, 'cyl-p3-props'));
  expect(n.length === 10 && n.every((value: number) => Number.isFinite(value))).assertTrue();
  return {
    itemWidth: n[0], top: n[1], bottom: n[2], leading: n[3], trailing: n[4],
    accessoryWidth: n[5], accessoryHeight: n[6], accessorySmall: n[7], sideTop: n[8], sideLeading: n[9]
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

    it('the four insets together:  the gaps to the left and right, top and bottom differ by the inset difference', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The title's gaps to the item's left, right, top and bottom edges; the fixed padding is equal on both sides of an axis, so the
      //      difference of the two gaps is the difference of the two insets (leading - trailing, top - bottom), whatever the fixed padding is.
      // [CN] 标题到条目左、右、上、下边缘的间距；同一轴上两侧的固定内边距相等，所以两侧间距之差等于两个内边距之差（leading - trailing、top - bottom），与固定内边距无关。
      const gaps = cylNumbers(await cylText(driver, 'cyl-p3-edges-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] edge gaps l/r/t/b ${gaps} vp for insets leading ${props.leading}, trailing ${props.trailing}, top ${props.top}, bottom ${props.bottom}`);
      expect(gaps.length === 4 && gaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      cylExpectNear('left - right gap', gaps[0] - gaps[1], props.leading - props.trailing, 2);
      cylExpectNear('top - bottom gap', gaps[2] - gaps[3], props.top - props.bottom, 2);
      expect(gaps[0] >= props.leading && gaps[1] >= props.trailing && gaps[2] >= props.top && gaps[3] >= props.bottom).assertTrue();
      done();
    });

    it('vertical axis: Center keeps the group centered, Leading moves its left edge (the icon group) to the leading edge', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The title box of a vertical item spans the item (its text is centered inside), so the group's left edge is the icon group's (id `<itemId>-icon`). [CN] 竖排条目的标题框占满条目宽度（文字在其中居中），因此以图标组（id `<itemId>-icon`）的左边缘代表内容组。
      const leftOf = async (name: string): Promise<number> => {
        const item = await cylSettledBounds(driver, `cyl-p3-${name}`);
        const icon = await cylBounds(driver, `cyl-p3-${name}-icon`);
        console.info(`[ParityBatch3] ${name}: item ${(item.right - item.left) / density} vp wide, icon group at ${(icon.left - item.left) / density} vp, ${(icon.right - icon.left) / density} vp wide`);
        return (icon.left - item.left) / density;
      };
      const centered = await leftOf('vcenter');
      const leading = await leftOf('vleading');
      console.info(`[ParityBatch3] vertical axis group left: Center ${centered} vp, Leading ${leading} vp (item ${props.itemWidth} vp)`);
      cylExpect('vertical Leading: the group is at the leading edge', leading >= 0 && leading < props.itemWidth * 0.1, `${leading} vp`);
      cylExpect('vertical Center: the group is centered', centered - leading > props.itemWidth * 0.2, `${centered} vs ${leading} vp`);
      done();
    });

    it('an inset on one side only grows the item by the inset on that axis alone, for each of the four sides', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The page measures the four one-sided items and, next to them, the same items without insets; the size grows by the inset on that axis only (the title's place per edge is the case above). [CN] 页面测量四个单边内边距条目，以及紧挨着的无内边距的同样条目；尺寸只在对应的轴上增加该内边距（标题在各边的位置见上一个用例）。
      const sizes = (await cylText(driver, 'cyl-p3-side-sizes')).split(';').map((pair: string) => pair.trim().split(' ').map((px: string) => Number(px) / density));
      console.info(`[ParityBatch3] side items w h (vp): ${JSON.stringify(sizes)}`);
      expect(sizes.length === 8 && sizes.every((pair: number[]) => pair.length === 2 && pair.every((value: number) => Number.isFinite(value)))).assertTrue();
      const grow = (index: number): number[] => [sizes[index][0] - sizes[index + 4][0], sizes[index][1] - sizes[index + 4][1]];
      const top: number[] = grow(0);
      const bottom: number[] = grow(1);
      const lead: number[] = grow(2);
      const trail: number[] = grow(3);
      // [EN] An item is at least 44 vp high, so a reference item (about 24 vp of content) is 44 and the 40 vp inset item is content + 40: the height grows by 20..40, not exactly 40.
      //      The top and the bottom item (same inset, same title height) must be equally high. [CN] 条目高度至少 44 vp，参照条目（内容约 24 vp）为 44，40 vp 内边距的条目为内容 + 40：高度增加 20 到 40，不是恰好 40。上、下条目（相同的内边距、相同的标题高度）高度必须相同。
      cylExpect('top inset: the height grows', top[1] >= props.sideTop / 2 && top[1] <= props.sideTop + 2, `${top[1]} vp`);
      cylExpectNear('top and bottom items are equally high', sizes[0][1], sizes[1][1], 2);
      cylExpectNear('top inset: the width stays', top[0], 0, 2);
      cylExpect('bottom inset: the height grows', bottom[1] >= props.sideTop / 2 && bottom[1] <= props.sideTop + 2, `${bottom[1]} vp`);
      cylExpectNear('bottom inset: the width stays', bottom[0], 0, 2);
      cylExpectNear('leading inset: the width grows by it', lead[0], props.sideLeading, 2);
      cylExpectNear('leading inset: the height stays', lead[1], 0, 2);
      cylExpectNear('trailing inset: the width grows by it', trail[0], props.sideLeading, 2);
      cylExpectNear('trailing inset: the height stays', trail[1], 0, 2);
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
      cylExpectNear('image 80 wide', (big.right - big.left) / density, props.accessoryWidth, 1);
      cylExpectNear('image 60 high', (big.bottom - big.top) / density, props.accessoryHeight, 1);
      cylExpectNear('small image wide', (small.right - small.left) / density, props.accessorySmall, 1);
      cylExpectNear('small image high', (small.bottom - small.top) / density, props.accessorySmall, 1);
      cylExpectNear('default image wide', (normal.right - normal.left) / density, 18, 1);
      cylExpectNear('default image high', (normal.bottom - normal.top) / density, 18, 1);
      // [EN] The item grows by what the image exceeds the box by; an image inside the box (28, 18) leaves the item's size alone. [CN] 图片超出框的部分使条目增大；框内的图片（28、18）不改变条目大小。
      cylExpectNear('item width growth', (bigItem[0] - normalItem[0]) / density, props.accessoryWidth - boxWidth, 3);
      cylExpect('item height growth', (bigItem[1] - normalItem[1]) / density >= props.accessoryHeight - boxHeight - 6, `${bigItem} vs ${normalItem} px`);
      cylExpectNear('small item width', (smallItem[0] - normalItem[0]) / density, 0, 2);
      cylExpectNear('small item height', (smallItem[1] - normalItem[1]) / density, 0, 2);
      done();
    });

    it('iconHidden keeps the size of the item and hides the icon', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const hidden = cylNumbers(await cylText(driver, 'cyl-p3-icon-hidden-size'));
      const shown = cylNumbers(await cylText(driver, 'cyl-p3-icon-shown-size'));
      console.info(`[ParityBatch3] icon hidden ${hidden} px, shown ${shown} px`);
      cylExpectNear('iconHidden: the item width', hidden[0], shown[0], 1);
      cylExpectNear('iconHidden: the item height', hidden[1], shown[1], 1);
      // [EN] The icon group has the id `<itemId>-icon`; a hidden one is not in the component tree. Both items are on screen after the first read. [CN] 图标组的 id 为 `<itemId>-icon`；被隐藏的不在组件树中。第一次读取后两个条目都在屏幕上。
      await cylSettledBounds(driver, 'cyl-p3-icon-hidden');
      const shownIcon = await driver.findComponent(ON.id('cyl-p3-icon-shown-icon'));
      const hiddenIcon = await driver.findComponent(ON.id('cyl-p3-icon-hidden-icon'));
      const hiddenItem = await driver.findComponent(ON.id('cyl-p3-icon-hidden'));
      cylExpect('the icon of the shown item is found by its id', shownIcon !== null && shownIcon !== undefined, 'not found');
      cylExpect('the hidden item is on screen', hiddenItem !== null && hiddenItem !== undefined, 'not found');
      cylExpect('the icon of iconHidden is not visible', hiddenIcon === null || hiddenIcon === undefined, 'the icon group is still in the tree');
      done();
    });

    it('dragMovesView: the title follows the finger (dx in vp, shift in px), springs back, and a second swipe starts at 0 again', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      const density = display.getDefaultDisplaySync().densityPixels;
      for (const round of ['first', 'second']) {
        const bounds = await cylBounds(driver, 'cyl-p3-drag');
        const y = Math.round((bounds.top + bounds.bottom) / 2);
        await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 400);
        await driver.delayMs(1200);
        const dx = Number(await cylText(driver, 'cyl-p3-drag-dx'));
        const shift = Number(await cylText(driver, 'cyl-p3-drag-shift'));
        const after = Number(await cylText(driver, 'cyl-p3-drag-after'));
        console.info(`[ParityBatch3] ${round} drag: reported dx ${dx} vp (${dx * density} px), largest title shift ${shift} px, title shift after the end ${after} px`);
        cylExpect(`${round} drag: dx`, dx > 20, `${dx} vp`);
        // [EN] The title is at most as far as the finger (the last move may be missed by a frame) and not much less; a second swipe that did not restart at 0 would be about twice. [CN] 标题与手指距离大致相同（最后一次移动可能差一帧）；若第二次滑动没有从 0 重新开始，则约为两倍。
        cylExpect(`${round} drag: the title shift follows dx * density`, Math.abs(shift - dx * density) <= dx * density * 0.25 + 10, `shift ${shift} px vs dx ${dx} vp * ${density}`);
        cylExpectNear(`${round} drag: the shift after the end`, after / density, 0, 2);
      }
      done();
    });

    it('dragMovesView false (control): the drag is reported but the title does not move', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      const density = display.getDefaultDisplaySync().densityPixels;
      const bounds = await cylBounds(driver, 'cyl-p3-still');
      const y = Math.round((bounds.top + bounds.bottom) / 2);
      await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 400);
      await driver.delayMs(800);
      const dx = Number(await cylText(driver, 'cyl-p3-still-dx'));
      const shift = Number(await cylText(driver, 'cyl-p3-still-shift'));
      console.info(`[ParityBatch3] control drag: reported dx ${dx} vp, largest title shift ${shift} px`);
      cylExpect('the control drag is reported', dx > 20, `${dx} vp`);
      cylExpect('the control title does not move', shift <= density * 2, `${shift} px`);
      done();
    });
  });
}
