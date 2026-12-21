import { display } from '@kit.ArkUI';
import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';
import { cylBounds, cylSettledBounds, cylClick, cylExpect, cylExpectNear, cylOpenScreen, cylText } from './ParityTestSupport';

/** [EN] A size as a box at the origin (px). [CN] 以原点为起点的尺寸方框（px）。 */
interface CYLBox {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** [EN] The numbers of a label whose parts are separated by "/" (for example "w / h", "l / r" or "l / r / t / b"). [CN] 标签中以 “/” 分隔的各部分的数值（例如 “w / h”、“l / r” 或 “l / r / t / b”）。 */
function cylNumbers(text: string): number[] {
  return text.split('/').map((part: string) => Number(part.trim()));
}

/**
 * [EN] The values the page gave its items (vp), read from its `cyl-p3-props` label: item width, insets top / bottom / left / right, accessory width / height / small side,
 *      one-sided inset top / left. The expectations take these numbers from the page; the constants asserted are the default accessory side, 18 vp (the documented default of
 *      `accessoryWidth` / `accessoryHeight` in `CYLAnimatedItemView.ets`), and the minimum item height, 44 vp.
 * [CN] 页面传给各条目的值（vp），从其 `cyl-p3-props` 标签读取：条目宽度、四个内边距 top / bottom / left / right、附件宽 / 高 / 小边长、
 *      单边内边距 top / left。期望值从页面取这些数字；断言的常量是默认附件边长 18 vp（`CYLAnimatedItemView.ets` 中 `accessoryWidth` / `accessoryHeight` 的文档化默认值）与最小条目高度 44 vp。
 */
interface CYLP3Props {
  itemWidth: number;
  top: number;
  bottom: number;
  left: number;
  right: number;
  accessoryWidth: number;
  accessoryHeight: number;
  accessorySmall: number;
  sideTop: number;
  sideLeft: number;
}

/**
 * [EN] Content plus the fixed padding (vp) of a title one line high, measured on the page's 'Edges' item: its height minus its top and bottom insets.
 *      Valid only while the item is higher than the minimum height of 44 vp, which the check below asserts directly.
 * [CN] 一行标题的内容加固定内边距（vp），取自页面的 “Edges” 条目：其高度减去上、下内边距。仅当该条目高于 44 vp 的最小高度时有效，下面的检查直接断言这一点。
 */
async function cylContentAndPadding(driver: Driver, props: CYLP3Props, density: number): Promise<number> {
  // [EN] The height comes from the page's layout rectangle (`cyl-p3-edges-size`): the UI driver only finds components that are on screen, so the item itself need not be. [CN] 高度取自页面的布局矩形（`cyl-p3-edges-size`）：UI 驱动只能找到屏幕上的组件，而条目本身不必在屏幕上。
  const edges = cylNumbers(await cylText(driver, 'cyl-p3-edges-size'));
  expect(edges.length === 2 && edges.every((px: number) => Number.isFinite(px))).assertTrue();
  const value = edges[1] / density - (props.top + props.bottom);
  console.info(`[ParityBatch3] content + padding from the Edges item: ${value} vp`);
  cylExpect('the Edges item is higher than the minimum height of 44 vp, so its height minus the insets is content + padding', edges[1] / density > 44, `${edges[1] / density} vp`);
  return value;
}

async function cylMeasured(): Promise<Driver> {
  try {
    const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
    await cylClick(driver, 'cyl-p3-measure');
    await driver.delayMs(500);
    return driver;
  } catch (error) {
    console.error(`[ParityBatch3] cylMeasured threw: ${error}`);
    throw error as Error;
  }
}

async function cylProps(driver: Driver): Promise<CYLP3Props> {
  const n = cylNumbers(await cylText(driver, 'cyl-p3-props'));
  expect(n.length === 10 && n.every((value: number) => Number.isFinite(value))).assertTrue();
  return {
    itemWidth: n[0], top: n[1], bottom: n[2], left: n[3], right: n[4],
    accessoryWidth: n[5], accessoryHeight: n[6], accessorySmall: n[7], sideTop: n[8], sideLeft: n[9]
  };
}

/**
 * [EN] The layout props of `CYLAnimatedItemView` (`alignment`, `contentInset…`, `accessoryWidth` / `accessoryHeight`, `iconHidden`,
 *      `dragMovesView`). The page, the fixture page `testability/pages/ParityBatch3` of the ohosTest module (it shows the entry app's demo content in the test ability's window), measures its items and writes values into labels;
 *      this suite opens it, presses Measure, reads the labels and the components' bounds and compares them in vp (px / display density). Tolerance 2 vp unless a check says otherwise; some checks compare px.
 *      A case opens the page when its Measure button is not on screen, otherwise it keeps the open page.
 *      Apart from the two drag cases, which drag an item and change the drag labels, the cases change only what Measure writes (the labels and the rect of the host view) and the scroll position of the page; they may run in any order.
 *      Left-to-right only: the cases assume a left-to-right layout, so a swapped left / right shows as a wrong sign in the case whose title begins 'the four insets together'.
 *      The constants of the item that are asserted: the default accessory side (18 vp) and a minimum item height of 44 vp (the Edges item is checked to be taller); the other numbers are read from the page. A sizesToContent item's accessory box is at least 44 x 44 vp (`constraintSize`
 *      in `cylAccessory`), so an accessory side below 44 vp changes the image but not the item's size; the cases derive that box from a
 *      default item on the page.
 * [CN] `CYLAnimatedItemView` 的布局属性（`alignment`、`contentInset…`、`accessoryWidth` / `accessoryHeight`、`iconHidden`、`dragMovesView`）。该页，即 ohosTest 模块的夹具页面 `testability/pages/ParityBatch3`（在测试 ability 的窗口中显示 entry 应用的演示内容），测量各条目并把值写入标签；
 *      本套件打开该页，点 Measure，读取标签与组件边界，并以 vp（px / 屏幕密度）比较。容差 2 vp，除非某项检查另有说明；有些检查比较 px。用例在 Measure 按钮不在屏幕上时打开页面，否则沿用已打开的页面。
 *      除两个拖动用例（它们拖动条目并改变拖动标签）外，用例只改变 Measure 写入的内容（标签与宿主视图的矩形）与页面的滚动位置；可任意顺序运行。仅限从左到右：用例假定从左到右的布局，所以左 / 右互换会在标题以 'the four insets together' 开头的用例中表现为符号错误。
 *      断言的条目常量：默认附件边长（18 vp）与 44 vp 的最小条目高度（检查 Edges 条目高于它）；其他数字从页面读取。sizesToContent 条目的附件框至少 44 x 44 vp（`cylAccessory` 中的 `constraintSize`），所以小于 44 vp 的附件边长只改变图片、不改变条目大小；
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
      const centerGaps = cylNumbers(await cylText(driver, 'cyl-p3-center-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] title left: Center ${centered} vp, Leading ${leading} vp (density ${density}, item ${props.itemWidth} vp)`);
      expect(Number.isFinite(centered) && Number.isFinite(leading)).assertTrue();
      // [EN] Centered, the title is about half the free width away from the edge; against the leading edge it is far closer. [CN] 居中时标题离边缘约一半空闲宽度；靠前缘时近得多。
      expect(leading < props.itemWidth * 0.1).assertTrue();
      expect(centered - leading > props.itemWidth * 0.2).assertTrue();
      // [EN] Center means centered: the gap to the left edge equals the gap to the right edge. [CN] 居中即左右间距相等。
      expect(centerGaps.length === 2 && centerGaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      cylExpectNear('Center: the left gap equals the right gap', centerGaps[0], centerGaps[1], 2);
      done();
    });

    it('contentInset adds left + right to the width, and the item is as high as the larger of the plain item and content + padding + top + bottom', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const contentAndPadding = await cylContentAndPadding(driver, props, density);
      const inset = cylNumbers(await cylText(driver, 'cyl-p3-inset-size'));
      const plain = cylNumbers(await cylText(driver, 'cyl-p3-plain-size'));
      console.info(`[ParityBatch3] inset ${inset} px, plain ${plain} px`);
      expect(Math.abs((inset[0] - plain[0]) / density - (props.left + props.right)) <= 2).assertTrue();
      // [EN] The 'Edges' item has the same four insets and a title of the same height: its height minus top + bottom is the content plus the fixed padding (valid above the minimum
      //      height). The inset item is as high as the larger of that sum plus top + bottom and the plain item (which rests on the minimum height when its content is smaller).
      // [CN] “Edges” 条目有相同的四个内边距、相同高度的标题：其高度减去 top + bottom 即内容加固定内边距（高于最小高度时成立）。有内边距的条目的高度等于“该和加 top + bottom”与无内边距条目（内容较小时停在最小高度）两者中的较大者。
      cylExpectNear('the inset item height', inset[1] / density, Math.max(plain[1] / density, contentAndPadding + props.top + props.bottom), 2);
      done();
    });

    it('the four insets together: the gaps to the left and right, top and bottom differ by the inset difference', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The title's gaps to the item's left, right, top and bottom edges; the fixed padding is equal on both sides of an axis, so the
      //      difference of the two gaps is the difference of the two insets (left - right, top - bottom), whatever the fixed padding is.
      // [CN] 标题到条目左、右、上、下边缘的间距；同一轴上两侧的固定内边距相等，所以两侧间距之差等于两个内边距之差（left - right、top - bottom），与固定内边距无关。
      const gaps = cylNumbers(await cylText(driver, 'cyl-p3-edges-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] edge gaps l/r/t/b ${gaps} vp for insets left ${props.left}, right ${props.right}, top ${props.top}, bottom ${props.bottom}`);
      expect(gaps.length === 4 && gaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      cylExpectNear('left - right gap', gaps[0] - gaps[1], props.left - props.right, 2);
      cylExpectNear('top - bottom gap', gaps[2] - gaps[3], props.top - props.bottom, 2);
      expect(gaps[0] >= props.left && gaps[1] >= props.right && gaps[2] >= props.top && gaps[3] >= props.bottom).assertTrue();
      done();
    });

    it('vertical axis: Center keeps the group centered, Leading moves its left edge (the icon group) to the leading edge', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The icon group (id `<itemId>-icon`) gives the gaps to the item's left and right edges; the title's box comes from the page (`cyl-p3-v*-title`: left in the item / width / item width, px).
      // [CN] 图标组（id `<itemId>-icon`）给出到条目左、右边缘的间距；标题框来自页面（`cyl-p3-v*-title`：在条目内的左位置 / 宽度 / 条目宽度，px）。
      const gapsOf = async (name: string): Promise<number[]> => {
        const item = await cylSettledBounds(driver, `cyl-p3-${name}`);
        const icon = await cylBounds(driver, `cyl-p3-${name}-icon`);
        console.info(`[ParityBatch3] ${name}: item ${(item.right - item.left) / density} vp wide, icon group at ${(icon.left - item.left) / density} vp, ${(icon.right - icon.left) / density} vp wide`);
        return [(icon.left - item.left) / density, (item.right - icon.right) / density];
      };
      const titleOf = async (name: string): Promise<number[]> => {
        const box = cylNumbers(await cylText(driver, `cyl-p3-${name}-title`)).map((px: number) => px / density);
        expect(box.length === 3 && box.every((value: number) => Number.isFinite(value))).assertTrue();
        console.info(`[ParityBatch3] ${name} title: left ${box[0]} vp, ${box[1]} vp wide, in an item ${box[2]} vp wide`);
        return box;
      };
      const centered = await gapsOf('vcenter');
      const leading = await gapsOf('vleading');
      const centeredTitle = await titleOf('vcenter');
      const leadingTitle = await titleOf('vleading');
      console.info(`[ParityBatch3] vertical axis group gaps l/r: Center ${centered} vp, Leading ${leading} vp (item ${props.itemWidth} vp)`);
      cylExpect('vertical Leading: the group is at the leading edge', leading[0] >= 0 && leading[0] < props.itemWidth * 0.1, `${leading[0]} vp`);
      cylExpect('vertical Center: the group is away from the leading edge', centered[0] - leading[0] > props.itemWidth * 0.2, `${centered[0]} vs ${leading[0]} vp`);
      cylExpectNear('vertical Center: the group is centered (left gap = right gap)', centered[0], centered[1], 2);
      // [EN] The title follows the icon group: at the leading edge for Leading (its box is under 60% of the item width, so the text is not just centered in a full-width box), centered for Center.
      // [CN] 标题跟随图标组：Leading 时靠前缘（标题框的宽度不到条目宽度的 60%，因此不是在全宽框内居中），Center 时居中。
      cylExpect('vertical Leading: the title is at the leading edge', leadingTitle[0] >= 0 && leadingTitle[0] < leadingTitle[2] * 0.1, `${leadingTitle[0]} vp of ${leadingTitle[2]} vp`);
      cylExpectNear('vertical Leading: the title left equals the icon group left', leadingTitle[0], leading[0], 2);
      cylExpect('vertical Leading: the title box is under 60% of the item width', leadingTitle[1] < leadingTitle[2] * 0.6, `${leadingTitle[1]} vp of ${leadingTitle[2]} vp`);
      cylExpectNear('vertical Center: the title is centered (left gap = right gap)', centeredTitle[0], centeredTitle[2] - centeredTitle[0] - centeredTitle[1], 2);
      // [EN] For Center the title and the icon group have different widths, so their centres are compared: the title centre equals the icon group centre (both in the item's coordinates, vp).
      // [CN] Center 时标题与图标组的宽度不同，所以比较它们的中心：标题中心等于图标组中心（均为条目坐标，vp）。
      cylExpectNear('vertical Center: the title centre equals the icon group centre', centeredTitle[0] + centeredTitle[1] / 2, (centered[0] + centeredTitle[2] - centered[1]) / 2, 2);
      done();
    });

    it('an inset on one side only: a left or right inset grows the width by it, and the height is the larger of the reference and content + padding + the top or bottom inset', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const contentAndPadding = await cylContentAndPadding(driver, props, density);
      // [EN] The page measures the four one-sided items and the same items without insets (`cyl-p3-side-ref-*`); the width of a left / right item grows by the inset (within 2 vp), and the height of a top / bottom item follows the rule below. [CN] 页面测量四个单边内边距条目，以及无内边距的同样条目（`cyl-p3-side-ref-*`）；左 / 右条目的宽度增加该内边距（误差 2 vp 以内），上 / 下条目的高度遵循下面的规则。
      const sizes = (await cylText(driver, 'cyl-p3-side-sizes')).split(';').map((pair: string) => pair.trim().split(' ').map((px: string) => Number(px) / density));
      console.info(`[ParityBatch3] side items w h (vp): ${JSON.stringify(sizes)}`);
      expect(sizes.length === 8 && sizes.every((pair: number[]) => pair.length === 2 && pair.every((value: number) => Number.isFinite(value)))).assertTrue();
      const grow = (index: number): number[] => [sizes[index][0] - sizes[index + 4][0], sizes[index][1] - sizes[index + 4][1]];
      const top: number[] = grow(0);
      const bottom: number[] = grow(1);
      const left: number[] = grow(2);
      const right: number[] = grow(3);
      // [EN] An item is at least as high as its reference item (which rests on the minimum height when its content is smaller): a one-sided inset item is as high as the larger of
      //      its reference and content + padding + the inset, where content + padding comes from the 'Edges' item, so the height grows by the inset only above the minimum.
      //      The top and the bottom item (same inset, same title height) must be equally high.
      // [CN] 条目至少与其参照条目一样高（内容较小时参照条目停在最小高度）：单边内边距条目的高度等于“参照条目高度”与“内容 + 固定内边距 + 该内边距”两者中的较大者，其中“内容 + 固定内边距”取自 “Edges” 条目，所以只有超过最小高度的部分才随内边距增长。上、下条目（相同的内边距、相同的标题高度）高度必须相同。
      cylExpectNear('top inset: the item height', sizes[0][1], Math.max(sizes[4][1], contentAndPadding + props.sideTop), 2);
      cylExpectNear('top and bottom items are equally high', sizes[0][1], sizes[1][1], 2);
      cylExpectNear('top inset: the width stays', top[0], 0, 2);
      cylExpectNear('bottom inset: the item height', sizes[1][1], Math.max(sizes[5][1], contentAndPadding + props.sideTop), 2);
      cylExpectNear('bottom inset: the width stays', bottom[0], 0, 2);
      cylExpectNear('left inset: the width grows by it', left[0], props.sideLeft, 2);
      cylExpectNear('left inset: the height stays', left[1], 0, 2);
      cylExpectNear('right inset: the width grows by it', right[0], props.sideLeft, 2);
      cylExpectNear('right inset: the height stays', right[1], 0, 2);
      done();
    });

    it('accessoryWidth and accessoryHeight resize the accessory image itself, and the item only when they exceed its box', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The sizes come from the page's layout rectangles: the UI driver only finds components that are on screen, so the images need not be. [CN] 尺寸取自页面的布局矩形：UI 驱动只能找到屏幕上的组件，而图片不必在屏幕上。
      const images = (await cylText(driver, 'cyl-p3-accessory-images')).split(';').map((pair: string) => pair.trim().split(' ').map((px: string) => Number(px)));
      expect(images.length === 4 && images.every((pair: number[]) => pair.length === 2 && pair.every((value: number) => Number.isFinite(value)))).assertTrue();
      const sizeOf = (index: number): CYLBox => ({ left: 0, top: 0, right: images[index][0], bottom: images[index][1] });
      const big = sizeOf(0);
      const small = sizeOf(1);
      const normal = sizeOf(2);
      const box = sizeOf(3);
      const bigItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-size'));
      const smallItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-small-size'));
      const normalItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-default-size'));
      const boxWidth = (box.right - box.left) / density;
      const boxHeight = (box.bottom - box.top) / density;
      console.info(`[ParityBatch3] accessory image ${props.accessoryWidth} x ${props.accessoryHeight}: ${big.right - big.left} x ${big.bottom - big.top} px, ` +
        `${props.accessorySmall} x ${props.accessorySmall}: ${small.right - small.left} x ${small.bottom - small.top} px, default: ` +
        `${normal.right - normal.left} x ${normal.bottom - normal.top} px, default box ${boxWidth} x ${boxHeight} vp`);
      // [EN] The image's own size follows the props (the default is the 18 vp of iOS). [CN] 图片自身大小随 prop 变化（默认为 iOS 的 18 vp）。
      cylExpectNear('the big image is accessoryWidth wide', (big.right - big.left) / density, props.accessoryWidth, 1);
      cylExpectNear('the big image is accessoryHeight high', (big.bottom - big.top) / density, props.accessoryHeight, 1);
      cylExpectNear('small image wide', (small.right - small.left) / density, props.accessorySmall, 1);
      cylExpectNear('small image high', (small.bottom - small.top) / density, props.accessorySmall, 1);
      cylExpectNear('default image wide', (normal.right - normal.left) / density, 18, 1);
      cylExpectNear('default image high', (normal.bottom - normal.top) / density, 18, 1);
      // [EN] The item grows by what the image exceeds the box by; an image inside the box (the small and the default one) leaves the item's size alone. [CN] 图片超出框的部分使条目增大；框内的图片（小图与默认图）不改变条目大小。
      cylExpectNear('item width growth', (bigItem[0] - normalItem[0]) / density, props.accessoryWidth - boxWidth, 3);
      cylExpectNear('item height growth', (bigItem[1] - normalItem[1]) / density, props.accessoryHeight - boxHeight, 3);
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
      // [EN] The icon group has the id `<itemId>-icon`; the UI driver does not report the icon group of an item with `iconHidden` (and does report the shown one). The sizes above come from labels at the top of the page, and the two items are in one row below them; `cylSettledBounds` reads the bounds twice, at least 700 ms apart. The icon lookups only see what is on screen. [CN] 图标组的 id 为 `<itemId>-icon`；UI 驱动不会报告 `iconHidden` 条目的图标组（而会报告显示的那个）。上面的尺寸来自页面顶部的标签；两个条目在它们下方的同一行；`cylSettledBounds` 两次读取边界，间隔至少 700 ms。图标查找只能看到屏幕上的内容。
      const settled = await cylSettledBounds(driver, 'cyl-p3-icon-hidden');
      const shownIcon = await driver.findComponent(ON.id('cyl-p3-icon-shown-icon'));
      const hiddenIcon = await driver.findComponent(ON.id('cyl-p3-icon-hidden-icon'));
      cylExpect('the icon of the shown item is found by its id', shownIcon !== null && shownIcon !== undefined, 'not found');
      // [EN] The hidden item's bounds lie inside the display (px). [CN] 隐藏条目的边界位于屏幕之内（px）。
      const screen = display.getDefaultDisplaySync();
      cylExpect('the hidden item lies inside the display', settled.left >= 0 && settled.top >= 0 && settled.right > settled.left && settled.bottom > settled.top && settled.right <= screen.width && settled.bottom <= screen.height,
        `bounds ${settled.left}, ${settled.top}, ${settled.right}, ${settled.bottom} in a display of ${screen.width} x ${screen.height} px`);
      cylExpect('the icon of iconHidden is not visible', hiddenIcon === null || hiddenIcon === undefined, 'the driver still finds the icon group');
      done();
    });

    it('iconHidden: a host view stacked at the hidden icon\'s rect lies in its item where the shown twin\'s icon group lies in its item (within 2 vp) and is readable', 0, async (done: Function) => {
      const driver = await cylMeasured();
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The host `Text` (`cyl-p3-icon-host`, "H" and its click count) is placed by the page at the rect of the hidden item's icon group. Its bounds relative to the hidden item must equal the bounds of the shown twin's icon group relative to the shown item (the hidden item and its shown twin have the same width and height within 1 px; the case whose title begins 'iconHidden keeps the size of the item' asserts it), within 2 vp. [CN] 宿主 `Text`（`cyl-p3-icon-host`，文字为 “H” 加点击次数）由页面放在隐藏条目的图标组矩形处。它相对隐藏条目的边界必须等于显示的孪生条目的图标组相对显示条目的边界（隐藏条目与其显示的孪生条目的宽和高相差在 1 px 以内；标题以 'iconHidden keeps the size of the item' 开头的用例断言了这一点），误差 2 vp 以内。
      const hiddenItem = await cylSettledBounds(driver, 'cyl-p3-icon-hidden');
      const host = await cylBounds(driver, 'cyl-p3-icon-host');
      const shownItem = await cylBounds(driver, 'cyl-p3-icon-shown');
      const shownIcon = await cylBounds(driver, 'cyl-p3-icon-shown-icon');
      cylExpectNear('host left in the item', (host.left - hiddenItem.left) / density, (shownIcon.left - shownItem.left) / density, 2);
      cylExpectNear('host top in the item', (host.top - hiddenItem.top) / density, (shownIcon.top - shownItem.top) / density, 2);
      cylExpectNear('host right in the item', (host.right - hiddenItem.left) / density, (shownIcon.right - shownItem.left) / density, 2);
      cylExpectNear('host bottom in the item', (host.bottom - hiddenItem.top) / density, (shownIcon.bottom - shownItem.top) / density, 2);
      const hostText = await cylText(driver, 'cyl-p3-icon-host');
      cylExpect('the host text is readable: "H" and a number', /^H[0-9]+$/.test(hostText), `"${hostText}"`);
      done();
    });

    it('dragMovesView: in each of two swipes the title follows the finger (dx in vp, shift in px) and is back at 0 after the end', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      const density = display.getDefaultDisplaySync().densityPixels;
      for (const round of ['first', 'second']) {
        // [EN] In the first round the read is repeated after 700 ms. [CN] 第一轮中的读取在 700 ms 后重复一次。
        const bounds = round === 'first' ? await cylSettledBounds(driver, 'cyl-p3-drag') : await cylBounds(driver, 'cyl-p3-drag');
        const y = Math.round((bounds.top + bounds.bottom) / 2);
        // [EN] The labels keep what the previous round wrote, so the count of ended drags must go up by one: a swipe that never reached the item does not raise the count. [CN] 标签保留上一轮写入的内容，所以已结束拖动的计数必须加一：没有到达条目的滑动不会使该计数增加。
        const countBefore = Number(await cylText(driver, 'cyl-p3-drag-count'));
        expect(Number.isFinite(countBefore)).assertTrue();
        await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 800);
        await driver.delayMs(1200);
        cylExpectNear(`${round} drag: one more drag ended`, Number(await cylText(driver, 'cyl-p3-drag-count')), countBefore + 1, 0);
        const dx = Number(await cylText(driver, 'cyl-p3-drag-dx'));
        const shift = Number(await cylText(driver, 'cyl-p3-drag-shift'));
        const after = Number(await cylText(driver, 'cyl-p3-drag-after'));
        console.info(`[ParityBatch3] ${round} drag: reported dx ${dx} vp (${dx * density} px), largest title shift ${shift} px, title shift after the end ${after} px`);
        cylExpect(`${round} drag: dx`, dx > 20, `${dx} vp`);
        // [EN] The title moves about as far as the finger (the tolerance is 25% of the finger distance + 10 px, too far or too short). [CN] 标题移动的距离与手指大致相同（容差为手指移动距离的 25% + 10 px，过远或过近都算）。
        cylExpect(`${round} drag: the title shift follows dx * density`, Math.abs(shift - dx * density) <= dx * density * 0.25 + 10, `shift ${shift} px vs dx ${dx} vp * ${density}`);
        cylExpectNear(`${round} drag: the shift after the end`, after / density, 0, 2);
      }
      done();
    });

    it('dragMovesView false (control): the drag is reported but the title does not move', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/ParityBatch3', 'cyl-p3-measure');
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The first read is repeated after 700 ms. [CN] 第一次读取在 700 ms 后重复一次。
      const bounds = await cylSettledBounds(driver, 'cyl-p3-still');
      const y = Math.round((bounds.top + bounds.bottom) / 2);
      await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 800);
      await driver.delayMs(800);
      const dx = Number(await cylText(driver, 'cyl-p3-still-dx'));
      const shift = Number(await cylText(driver, 'cyl-p3-still-shift'));
      const base = Number(await cylText(driver, 'cyl-p3-still-base'));
      console.info(`[ParityBatch3] control drag: reported dx ${dx} vp, title left at the start ${base} px, largest title shift ${shift} px`);
      cylExpect('the control drag is reported', dx > 20, `${dx} vp`);
      // [EN] A title that is not found reads NaN (never 0), and a NaN shift fails "does not move"; this check reports a failed lookup at the start by its own message. [CN] 未找到的标题读作 NaN（而不是 0），而 NaN 的位移会使“不移动”检查失败；本检查用它自己的信息报告开始时的查找失败。
      cylExpect('the control title was found at the start of the drag', Number.isFinite(base) && base > 0, `${base} px`);
      cylExpect('the control title does not move', Number.isFinite(shift) && shift <= density * 2, `${shift} px`);
      done();
    });
  });
}
