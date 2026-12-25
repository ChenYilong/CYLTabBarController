import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemAlignment, CYLAnimatedItemAxis, CYLAnimatedItemStyle, CYLAnimatedItemView } from 'cyl-animated-item';
import { ParityPlacementContent } from './ParityPlacementContent';
import { componentUtils } from '@kit.ArkUI';

/** [EN] A `$rect` of the component tree, in px. [CN] 组件树中的 `$rect`（px）。 */
interface CYLP3Rect {
  left: number;
  top: number;
  right: number;
  bottom: number;
  container?: CYLP3Rect;
}

/** [EN] The rect of the first Text of `node` (getFilteredInspectorTree) that shows `content`. [CN] `node` 中第一个显示 `content` 的 Text 的矩形。 */
export function cylP3TextRect(node: Object, content: string, parent?: Object, grandParent?: Object): CYLP3Rect | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  if (record['$type'] === 'Text' && attrs['content'] === content) {
    const rect: CYLP3Rect = cylP3Rect(record);
    if (grandParent !== undefined) {
      rect.container = cylP3Rect(grandParent as Record<string, Object>);
    }
    return rect;
  }
  const children = (record['$children'] ?? []) as Object[];
  for (const child of children) {
    const found = cylP3TextRect(child, content, node, parent);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

/** [EN] The `$rect` of a node of the component tree, in px. [CN] 组件树节点的 `$rect`（px）。 */
function cylP3Rect(record: Record<string, Object>): CYLP3Rect {
  const n: number[] = ((record['$rect'] as string).match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value));
  return { left: n[0], top: n[1], right: n[2], bottom: n[3] };
}

/** [EN] The values the page gives its items; `cyl-p3-props` shows them so the test computes its expectations from them. [CN] 页面传给各条目的值；`cyl-p3-props` 显示它们，测试据此计算期望值。 */
const CYL_P3_ITEM_WIDTH: number = 260;
const CYL_P3_INSET_TOP: number = 40;
const CYL_P3_INSET_BOTTOM: number = 20;
const CYL_P3_INSET_LEFT: number = 8;
const CYL_P3_INSET_RIGHT: number = 12;
const CYL_P3_ACCESSORY_WIDTH: number = 80;
const CYL_P3_ACCESSORY_HEIGHT: number = 60;
const CYL_P3_ACCESSORY_SMALL: number = 28;
const CYL_P3_SIDE_TOP: number = 40;
const CYL_P3_SIDE_LEFT: number = 20;

/** [EN] One label row: the label text, the value and the id of the value text. [CN] 一个标签行：标签文字、值与值文本的 id。 */
interface CYLP3Row {
  label: string;
  value: string;
  id: string;
}

/**
 * [EN] HarmonyOS parity batch 3: the layout props of `CYLAnimatedItemView`: `alignment` (Center / Leading), `contentInsetTop /
 *      Bottom / Left / Right`, `accessoryWidth` / `accessoryHeight`, `iconHidden` and `dragMovesView`. The page measures its items
 *      (the button "Measure", also run once after 1 s) and writes values into labels (ids `cyl-p3-*`): a title's distance from the
 *      item's leading edge, the size of items that fit their content, and, for the drag item, what a drag reports and where the item is
 *      during and after the drag. A host `Text` (`cyl-p3-icon-host`) is stacked at the icon rect of the `iconHidden` item. Shown by pages/ParityBatch3 (`cylScreen parity-batch-3`) and by the ohosTest fixture page; `ParityBatch3.test` (ohosTest) presses Measure, reads the labels and the bounds of components and drags items.
 *      The labels with the ids `cyl-p3-*` (the value rows and `cyl-p3-props`, not the host view) carry machine-readable English text on purpose (the ohosTest parses it). They are not marked `accessibilityLevel('no')`: on the emulator the UI driver reads a label marked that way as empty text.
 * [CN] 鸿蒙对等批次 3：`CYLAnimatedItemView` 的布局属性：`alignment`（居中 / 靠前缘）、`contentInsetTop / Bottom / Left / Right`、
 *      `accessoryWidth` / `accessoryHeight`、`iconHidden`、`dragMovesView`。页面测量各条目（按钮 “Measure”，1 秒后也自动运行一次），把值写入标签
 *      （id `cyl-p3-*`）：标题到条目前缘的距离、随内容大小的条目的尺寸，以及拖动条目上报的内容和拖动中与拖动后条目的位置。一个宿主 `Text`（`cyl-p3-icon-host`）叠放在 `iconHidden` 条目的图标矩形处。由 pages/ParityBatch3（`cylScreen parity-batch-3`）与 ohosTest 的夹具页面显示；
 *      `ParityBatch3.test`（ohosTest）点 Measure，读取这些标签与组件边界并拖动条目。
 *      id 为 `cyl-p3-*`（数值行与 `cyl-p3-props`，不含宿主视图）的标签有意携带可由机器解析的英文文字（ohosTest 会解析它）。它们没有标记 `accessibilityLevel('no')`：在模拟器上，UI 驱动把这样标记的标签读成空文字。
 */
@Component
export struct ParityBatch3Content {
  /**
   * [EN] The sections on the page: '' (the demo page) all of them; a fixture page of `ParityBatch3.test` passes one of 'touch' (iconHidden and
   *      the two drag items), 'inset', 'align', 'accessory', 'misc' (wider icon, countdown, bare icon), 'rows' (badge and vertical rows), 'place', 'corner' or 'titlebadge' (`ParityPlacementContent`), so that
   *      page needs no scroll on a 1316 x 2832 screen. A part has no captions.
   * [CN] 页面上的分区：''（演示页）为全部；`ParityBatch3.test` 的夹具页面传入 'touch'（iconHidden 与两个拖动条目）、'inset'、'align'、
   *      'accessory'、'misc'（较宽图标、倒计时、纯图标）、'rows'（角标与垂直行）、'place'、'corner' 或 'titlebadge'（`ParityPlacementContent`）之一，使该页在 1316 x 2832 屏幕上无需滚动。单个分区的页面没有说明文字。
   */
  part: string = '';
  @State centerLeft: string = '?';
  @State leadingLeft: string = '?';
  @State sideSizes: string = '?';
  @State insetW: string = '?';
  @State insetH: string = '?';
  @State plainW: string = '?';
  @State plainH: string = '?';
  @State accW: string = '?';
  @State accH: string = '?';
  @State accSmallW: string = '?';
  @State accSmallH: string = '?';
  @State accDefaultW: string = '?';
  @State accDefaultH: string = '?';
  @State edgeGaps: string = '?';
  @State stillDx: string = '?';
  @State stillShift: string = '?';
  @State hiddenW: string = '?';
  @State hiddenH: string = '?';
  @State shownW: string = '?';
  @State shownH: string = '?';
  @State dragDx: string = '?';
  @State dragShift: string = '?';
  @State dragAfter: string = '?';
  @State dragCount: string = '0';
  @State stillBase: string = '?';
  @State accImages: string = '?';
  @State edgesSize: string = '?';
  @State centerGaps: string = '?';
  @State hostX: number = 0;
  @State hostY: number = 0;
  @State hostW: number = 0;
  @State hostH: number = 0;
  @State hostClicks: number = 0;
  @State vCenterTitle: string = '?';
  @State vLeadingTitle: string = '?';
  @State hiddenTaps: number = 0;
  @State wCenterTitle: string = '?';
  @State wLeadingTitle: string = '?';
  @State accNone: string = '?';
  @State twoGaps: string = '?';
  @State twoHeight: string = '?';
  @State zeroGaps: string = '?';
  @State countWidths: string = '?';
  @State bareSizes: string = '?';
  @State rowPlain: string = '?';
  @State rowWeight: string = '?';
  @State rowHug: string = '?';
  @State rowBare: string = '?';
  private dragCountValue: number = 0;
  private dragMaxShift: number = 0;
  private dragBaseLeft: number = 0;
  private stillMaxShift: number = 0;
  private stillBaseLeft: number = 0;
  private timers: number[] = [];

  aboutToAppear(): void {
    this.timers.push(setTimeout(() => this.measure(), 1000));
  }

  /**
   * [EN] Clears the timers this page started (the first measure and the reads after a drag end), so none runs after the page is gone.
   * [CN] 清除本页启动的定时器（首次测量与拖动结束后的读取），页面销毁后没有定时器再运行。
   */
  aboutToDisappear(): void {
    for (const timer of this.timers) {
      clearTimeout(timer);
    }
    this.timers = [];
  }

  private px(value: number): string {
    return `${Math.round(value)}`;
  }

  /** [EN] The item `id`'s rectangle in px (window offset and size). [CN] 条目 `id` 的矩形（px，窗口偏移与尺寸）。 */
  private rectOf(id: string): componentUtils.ComponentInfo {
    try {
      return this.getUIContext().getComponentUtils().getRectangleById(id);
    } catch (error) {
      console.error(`[ParityBatch3Content] no rectangle of ${id}: ${error}`);
      throw error as Error;
    }
  }

  /**
   * [EN] The left edge (px) of the title `content` in the component tree, which includes the item's translate; NaN when the title is not in the tree
   *      (so a failed lookup shows as NaN in a label and fails a comparison, and never reads as "did not move").
   * [CN] 组件树中标题 `content` 的左边缘（px），包含条目的位移；标题不在树中时为 NaN（查找失败在标签中显示为 NaN 并使比较失败，不会被当作“没有移动”）。
   */
  private dragTitleLeft(content: string = 'Drag me'): number {
    const title = cylP3TextRect(JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object, CYLLocalizedString(content));
    return title === undefined ? Number.NaN : title.left;
  }

  /**
   * [EN] The gaps (px) from the left, right, top and bottom edges of the grandparent node of the title `content` (looked up in `tree`; for the title-only items of this page, not `isBare`, the item's root Flex, around the Flex of icon and title) to that title: "l / r / t / b", or 'missing'.
   * [CN] 标题 `content`（在 `tree` 中查找）的祖父节点（本页仅有标题、非 `isBare` 的条目中，即图标与标题的 Flex 外层的条目根 Flex）的左、右、上、下边缘到该标题的间距（px）：“l / r / t / b”，找不到时为 'missing'。
   */
  private gapsOf(tree: Object, content: string): string {
    const title = cylP3TextRect(tree, CYLLocalizedString(content));
    const item = title?.container;
    // [EN] The title's grandparent is the item's root Flex (its frame is the item's, padding included): both rects come from the same tree, so the scroll offset cancels out. [CN] 标题的祖父节点是条目的根 Flex（其框架就是条目的，含内边距）：两个矩形来自同一棵树，滚动偏移相互抵消。
    return title === undefined || item === undefined ? 'missing' : [
      title.left - item.left,
      item.right - title.right,
      title.top - item.top,
      item.bottom - title.bottom
    ].map((gap: number) => this.px(gap)).join(' / ');
  }

  /**
   * [EN] "title left in the item / title width / item width" (px) of the title `content` of the item `id`, or 'missing'.
   * [CN] 条目 `id` 的标题 `content`：“标题在条目内的左位置 / 标题宽度 / 条目宽度”（px），找不到时为 'missing'。
   */
  private titleBox(tree: Object, content: string, id: string): string {
    const title = cylP3TextRect(tree, CYLLocalizedString(content));
    const item = this.rectOf(id);
    return title === undefined ? 'missing'
      : `${this.px(title.left - item.windowOffset.x)} / ${this.px(title.right - title.left)} / ${this.px(item.size.width)}`;
  }

  /** [EN] The width (px) of the item `id`. [CN] 条目 `id` 的宽度（px）。 */
  private widthOf(id: string): string {
    return this.px(this.rectOf(id).size.width);
  }

  /** [EN] The width (px) of the title `content` in `tree`, 'missing' when it is not there. [CN] `tree` 中标题 `content` 的宽度（px），找不到时为 'missing'。 */
  private titleWidth(tree: Object, content: string): string {
    const title = cylP3TextRect(tree, content);
    return title === undefined ? 'missing' : this.px(title.right - title.left);
  }

  /** [EN] The page shows the sections of `part`. [CN] 页面显示 `part` 的分区。 */
  private shows(part: string): boolean {
    return this.part === '' || this.part === part;
  }

  /** [EN] Writes the measurements of the sections on the page into the labels. [CN] 把页面上各分区的测量值写入标签。 */
  private measure(): void {
    const tree = JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object;
    if (this.shows('align')) {
      this.measureAlign(tree);
    }
    if (this.shows('inset')) {
      this.measureInset(tree);
    }
    if (this.shows('accessory')) {
      this.measureAccessory(tree);
    }
    if (this.shows('touch')) {
      this.measureTouch();
    }
    if (this.shows('misc')) {
      this.measureMisc(tree);
    }
    if (this.shows('rows')) {
      this.measureRows(tree);
    }
  }

  private measureAlign(tree: Object): void {
    const centerTitle = cylP3TextRect(tree, CYLLocalizedString('Centered'));
    const leadingTitle = cylP3TextRect(tree, CYLLocalizedString('Leading'));
    const centerItem = this.rectOf('cyl-p3-center');
    const leadingItem = this.rectOf('cyl-p3-leading');
    this.centerLeft = centerTitle === undefined ? 'missing' : this.px(centerTitle.left - centerItem.windowOffset.x);
    this.leadingLeft = leadingTitle === undefined ? 'missing' : this.px(leadingTitle.left - leadingItem.windowOffset.x);
    // [EN] "left gap / right gap" (px) of the Center title inside its item. [CN] 居中标题在其条目内的“左间距 / 右间距”（px）。
    this.centerGaps = centerTitle === undefined ? 'missing'
      : `${this.px(centerTitle.left - centerItem.windowOffset.x)} / ${this.px(centerItem.windowOffset.x + centerItem.size.width - centerTitle.right)}`;
    this.vCenterTitle = this.titleBox(tree, 'VCenter', 'cyl-p3-vcenter');
    this.vLeadingTitle = this.titleBox(tree, 'VLeading', 'cyl-p3-vleading');
  }

  private measureInset(tree: Object): void {
    this.edgeGaps = this.gapsOf(tree, 'Edges');
    this.edgesSize = `${this.px(this.rectOf('cyl-p3-edges').size.width)} / ${this.px(this.rectOf('cyl-p3-edges').size.height)}`;
    // [EN] The size (px) of each one-sided inset item, then of its reference without insets (same title): "w h ; w h ; ...", 8 pairs. [CN] 每个单边内边距条目的尺寸（px），然后是同标题、无内边距的参照条目的尺寸：“w h ; w h ; ...”，共 8 对。
    this.sideSizes = ['top', 'bottom', 'left', 'right', 'ref-top', 'ref-bottom', 'ref-left', 'ref-right']
      .map((name: string) => `${this.px(this.rectOf('cyl-p3-side-' + name).size.width)} ${this.px(this.rectOf('cyl-p3-side-' + name).size.height)}`).join(' ; ');
    this.insetW = this.px(this.rectOf('cyl-p3-inset').size.width);
    this.insetH = this.px(this.rectOf('cyl-p3-inset').size.height);
    this.plainW = this.px(this.rectOf('cyl-p3-plain').size.width);
    this.plainH = this.px(this.rectOf('cyl-p3-plain').size.height);
  }

  private measureAccessory(tree: Object): void {
    this.accW = this.px(this.rectOf('cyl-p3-accessory').size.width);
    this.accH = this.px(this.rectOf('cyl-p3-accessory').size.height);
    this.accSmallW = this.px(this.rectOf('cyl-p3-accessory-small').size.width);
    this.accSmallH = this.px(this.rectOf('cyl-p3-accessory-small').size.height);
    this.accDefaultW = this.px(this.rectOf('cyl-p3-accessory-default').size.width);
    this.accDefaultH = this.px(this.rectOf('cyl-p3-accessory-default').size.height);
    // [EN] The sizes (px) of the accessory images and of the default accessory box: "w h ; w h ; w h ; w h" (80 x 60, small, default, default box); the UI driver only finds components that are on screen, the layout rectangle does not depend on that. [CN] 附件图片与默认附件框的尺寸（px）：“w h ; w h ; w h ; w h”（80 x 60、小、默认、默认框）；UI 驱动只能找到屏幕上的组件，而布局矩形与此无关。
    this.accImages = ['cyl-p3-accessory-accessory-image', 'cyl-p3-accessory-small-accessory-image', 'cyl-p3-accessory-default-accessory-image', 'cyl-p3-accessory-default-accessory']
      .map((id: string) => `${this.px(this.rectOf(id).size.width)} ${this.px(this.rectOf(id).size.height)}`).join(' ; ');
    const noImage = this.rectOf('cyl-p3-accessory-none-accessory-image');
    this.accNone = `${this.px(noImage.size.width)} / ${this.px(noImage.size.height)} / ${this.widthOf('cyl-p3-accessory-none')}`;
    this.twoGaps = this.gapsOf(tree, 'Two');
    this.twoHeight = this.px(this.rectOf('cyl-p3-inset-two').size.height);
    this.zeroGaps = this.gapsOf(tree, 'Zero');
  }

  private measureTouch(): void {
    this.hiddenW = this.px(this.rectOf('cyl-p3-icon-hidden').size.width);
    this.hiddenH = this.px(this.rectOf('cyl-p3-icon-hidden').size.height);
    this.shownW = this.px(this.rectOf('cyl-p3-icon-shown').size.width);
    this.shownH = this.px(this.rectOf('cyl-p3-icon-shown').size.height);
    // [EN] The host view `cyl-p3-icon-host` is placed at the rect (vp, relative to its item) of the iconHidden item's icon group `cyl-p3-icon-hidden-icon`, which keeps its layout while hidden. [CN] 宿主视图 `cyl-p3-icon-host` 放在 iconHidden 条目的图标组 `cyl-p3-icon-hidden-icon` 的矩形处（vp，相对其条目）；图标组隐藏时仍保留布局。
    const hiddenItem = this.rectOf('cyl-p3-icon-hidden');
    const hiddenIcon = this.rectOf('cyl-p3-icon-hidden-icon');
    const ui = this.getUIContext();
    this.hostX = ui.px2vp(hiddenIcon.windowOffset.x - hiddenItem.windowOffset.x);
    this.hostY = ui.px2vp(hiddenIcon.windowOffset.y - hiddenItem.windowOffset.y);
    this.hostW = ui.px2vp(hiddenIcon.size.width);
    this.hostH = ui.px2vp(hiddenIcon.size.height);
  }

  private measureMisc(tree: Object): void {
    this.wCenterTitle = this.titleBox(tree, 'Q', 'cyl-p3-wcenter');
    this.wLeadingTitle = this.titleBox(tree, 'Z', 'cyl-p3-wleading');
    this.countWidths = `${this.widthOf('cyl-p3-count-plain')} / ${this.widthOf('cyl-p3-count-inset')}`;
    const bare = this.rectOf('cyl-p3-bare-inset');
    const bareIcon = this.rectOf('cyl-p3-bare-inset-icon');
    this.bareSizes = [bare.size.width, bare.size.height, bareIcon.size.width].map((size: number) => this.px(size)).join(' / ');
  }

  private measureRows(tree: Object): void {
    this.rowPlain = this.widthOf('cyl-p3-row-plain-1');
    this.rowWeight = [1, 2, 3].map((index: number) => this.widthOf(`cyl-p3-row-weight-${index}`)).join(' / ');
    this.rowHug = [1, 2, 3].map((index: number) => this.widthOf(`cyl-p3-row-hug-${index}`))
      .concat([1, 2, 3].map((index: number) => this.titleWidth(tree, `Hug ${index}`))).join(' / ');
    this.rowBare = this.widthOf('cyl-p3-row-bare');
  }

  @Builder
  caption(text: string) {
    if (this.part === '') {
      Text(text).fontSize(13).fontColor($r('app.color.cyl_inset_caption')).margin({ top: 14, bottom: 4 })
    }
  }

  @Builder
  value(item: CYLP3Row) {
    Row() {
      Text(item.label).fontSize(13).width(170).fontColor($r('app.color.cyl_label'))
      Text(item.value).fontSize(13).fontWeight(FontWeight.Bold).fontColor($r('app.color.cyl_label')).id(item.id)
    }
    .width('100%')
    .padding({ left: 16 })
    .accessibilityGroup(true)
    .accessibilityText(`${item.label}: ${item.value}`)
  }

  // [EN] Vertical items side by side in a 300 vp row: as they are, weighted, sized to their content and bare. [CN] 300 vp 宽的行中并排的纵向条目：默认、按权重、按内容大小与纯图标模式。
  @Builder
  verticalRows() {
    Row() {
      ForEach([1, 2, 3], (index: number) => {
        CYLAnimatedItemView({ itemId: `cyl-p3-row-plain-${index}`, itemTitle: `Own ${index}`, image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical })
      }, (index: number) => `plain-${index}`)
    }
    .width(300)
    .clip(true)

    Row() {
      ForEach([1, 2, 3], (index: number) => {
        CYLAnimatedItemView({ itemId: `cyl-p3-row-weight-${index}`, itemTitle: `Weight ${index}`, image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical })
          .layoutWeight(1)
      }, (index: number) => `weight-${index}`)
    }
    .width(300)

    Row() {
      ForEach([1, 2, 3], (index: number) => {
        CYLAnimatedItemView({
          itemId: `cyl-p3-row-hug-${index}`, itemTitle: `Hug ${index}`, image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical,
          sizesToContent: true,
        })
      }, (index: number) => `hug-${index}`)
    }
    .width(300)

    Row() {
      CYLAnimatedItemView({ itemId: 'cyl-p3-row-bare', itemTitle: 'Bare', image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical, isBare: true })
    }
    .width(300)
  }

  build() {
    Scroll() {
      Column() {
        Button(CYLLocalizedString('Measure')).accessibilityText(CYLLocalizedString('Measure')).accessibilityDescription(CYLLocalizedString('Measures the items and writes the values into the rows')).id('cyl-p3-measure').margin({ top: 8 }).onClick(() => this.measure())

        this.caption(CYLLocalizedString('the values this page gives its items (vp): item width, inset top / bottom / left / right, accessory w / h / small, one-sided inset top / left'))
        Text([CYL_P3_ITEM_WIDTH, CYL_P3_INSET_TOP, CYL_P3_INSET_BOTTOM, CYL_P3_INSET_LEFT, CYL_P3_INSET_RIGHT,
          CYL_P3_ACCESSORY_WIDTH, CYL_P3_ACCESSORY_HEIGHT, CYL_P3_ACCESSORY_SMALL, CYL_P3_SIDE_TOP, CYL_P3_SIDE_LEFT].join(' / ')).fontSize(13).padding({ left: 16 }).fontColor($r('app.color.cyl_label')).id('cyl-p3-props')
        if (this.shows('touch')) {
          // [EN] The sizes of the two iconHidden items, whose row follows (below) these two rows. [CN] 两个 iconHidden 条目的尺寸；两个条目所在的行在这两行之下。
          this.caption(CYLLocalizedString('sizes of the iconHidden items below'))
          this.value({ label: CYLLocalizedString('hidden w / h (px)'), value: `${this.hiddenW} / ${this.hiddenH}`, id: 'cyl-p3-icon-hidden-size' })
          this.value({ label: CYLLocalizedString('shown w / h (px)'), value: `${this.shownW} / ${this.shownH}`, id: 'cyl-p3-icon-shown-size' })
          this.caption(CYLLocalizedString('iconHidden true vs false (icon 32 vp, sizesToContent)'))
          Row({ space: 16 }) {
            // [EN] A host view (`cyl-p3-icon-host`, text "H" and the number of its clicks) stacked at the hidden icon's rect; the host lies inside the item's rect, so the Stack and the row are as high as the item. [CN] 叠放在隐藏图标矩形处的宿主视图（`cyl-p3-icon-host`，文字为 “H” 加其被点击次数）；宿主视图位于条目的矩形之内，所以 Stack 与该行和条目一样高。
            Stack({ alignContent: Alignment.TopStart }) {
              CYLAnimatedItemView({
                itemId: 'cyl-p3-icon-hidden', itemTitle: CYLLocalizedString('Hid'), itemAccessibilityText: CYLLocalizedString('Icon hidden'), image: $r('app.media.startIcon'), iconSize: 32, sizesToContent: true, iconHidden: true,
                onItemTap: () => {
                  this.hiddenTaps += 1;
                },
              }).id('cyl-p3-icon-hidden')
              Text(`H${this.hostClicks}`).fontSize(14).textAlign(TextAlign.Center)
                .width(this.hostW).height(this.hostH).position({ x: this.hostX, y: this.hostY })
                .backgroundColor('#55FF8800').fontColor($r('app.color.cyl_label'))
                .accessibilityText(CYLLocalizedString('Host view in the place of the hidden icon'))
                .id('cyl-p3-icon-host').onClick(() => { this.hostClicks += 1; })
            }
            CYLAnimatedItemView({
              itemId: 'cyl-p3-icon-shown', itemTitle: CYLLocalizedString('Hid'), itemAccessibilityText: CYLLocalizedString('Icon shown'), image: $r('app.media.startIcon'), iconSize: 32, sizesToContent: true,
            }).id('cyl-p3-icon-shown')
            // [EN] The taps the hidden item itself reported ("T" and their number). [CN] 隐藏条目自身上报的点击次数（“T” 加次数）。
            Text(`T${this.hiddenTaps}`).fontSize(13).fontColor($r('app.color.cyl_label')).id('cyl-p3-icon-hidden-taps')
          }
          .padding({ left: 16 })

          // [EN] The iconHidden row and the two drag items come first, below the label rows at the top of the page. [CN] iconHidden 行与两个拖动条目排在最前面，位于页面顶部的标签行之下。
          this.caption(CYLLocalizedString('dragMovesView: drag the item right; it follows and springs back'))
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('Drag me'), sizesToContent: true, isDragEnabled: true, dragMovesView: true,
            onItemDragStart: () => {
              this.dragBaseLeft = this.dragTitleLeft();
              this.dragMaxShift = 0;
            },
            onItemDragMove: (dx: number) => {
              this.dragDx = this.px(dx);
              this.dragMaxShift = Math.max(this.dragMaxShift, this.dragTitleLeft() - this.dragBaseLeft);
              this.dragShift = this.px(this.dragMaxShift);
            },
            onItemDragEnd: (dx: number) => {
              this.dragCountValue += 1;
              this.dragCount = `${this.dragCountValue}`;
              this.dragDx = this.px(dx);
              this.dragMaxShift = Math.max(this.dragMaxShift, this.dragTitleLeft() - this.dragBaseLeft);
              this.dragShift = this.px(this.dragMaxShift);
              this.timers.push(setTimeout(() => {
                this.dragAfter = this.px(this.dragTitleLeft() - this.dragBaseLeft);
              }, 700));
            },
          })
            .id('cyl-p3-drag')
            .margin({ left: 16 })
          this.value({ label: CYLLocalizedString('drags that ended'), value: this.dragCount, id: 'cyl-p3-drag-count' })
          this.value({ label: CYLLocalizedString('last reported dx (vp)'), value: this.dragDx, id: 'cyl-p3-drag-dx' })
          this.value({ label: CYLLocalizedString('largest title shift seen (px)'), value: this.dragShift, id: 'cyl-p3-drag-shift' })
          this.value({ label: CYLLocalizedString('title shift after the end (px)'), value: this.dragAfter, id: 'cyl-p3-drag-after' })

          this.caption(CYLLocalizedString('dragMovesView false (control): the item reports the drag but does not move'))
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('Still'), sizesToContent: true, isDragEnabled: true, dragMovesView: false,
            onItemDragStart: () => {
              this.stillBaseLeft = this.dragTitleLeft('Still');
              this.stillBase = this.px(this.stillBaseLeft);
              this.stillMaxShift = 0;
            },
            onItemDragMove: (dx: number) => {
              this.stillDx = this.px(dx);
              this.stillMaxShift = Math.max(this.stillMaxShift, Math.abs(this.dragTitleLeft('Still') - this.stillBaseLeft));
              this.stillShift = this.px(this.stillMaxShift);
            },
          })
            .id('cyl-p3-still')
            .margin({ left: 16 })
          this.value({ label: CYLLocalizedString('control: title left at the start (px)'), value: this.stillBase, id: 'cyl-p3-still-base' })
          this.value({ label: CYLLocalizedString('control: last reported dx (vp)'), value: this.stillDx, id: 'cyl-p3-still-dx' })
          this.value({ label: CYLLocalizedString('control: largest title shift (px)'), value: this.stillShift, id: 'cyl-p3-still-shift' })
        }
        if (this.shows('inset')) {
          this.caption(CYLLocalizedString('the same four insets on a title of its own: the gaps to each edge differ per edge (left / right / top / bottom)'))
          CYLAnimatedItemView({
            itemTitle: CYLLocalizedString('Edges'), sizesToContent: true, contentInsetTop: CYL_P3_INSET_TOP, contentInsetBottom: CYL_P3_INSET_BOTTOM,
            contentInsetLeft: CYL_P3_INSET_LEFT, contentInsetRight: CYL_P3_INSET_RIGHT,
          }).id('cyl-p3-edges').margin({ left: 16 })
          this.value({ label: CYLLocalizedString('title gaps l / r / t / b (px)'), value: this.edgeGaps, id: 'cyl-p3-edges-gaps' })
          this.value({ label: CYLLocalizedString('Edges item w / h (px)'), value: this.edgesSize, id: 'cyl-p3-edges-size' })
        }
        if (this.shows('align')) {
          this.caption(CYLLocalizedString('alignment: Center (default) / Leading, items 260 vp wide'))
          CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Centered'), alignment: CYLAnimatedItemAlignment.Center }).width(CYL_P3_ITEM_WIDTH).id('cyl-p3-center')
          CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Leading'), alignment: CYLAnimatedItemAlignment.Leading }).width(CYL_P3_ITEM_WIDTH).id('cyl-p3-leading')
          this.value({ label: CYLLocalizedString('title left, Center (px)'), value: this.centerLeft, id: 'cyl-p3-center-left' })
          this.value({ label: CYLLocalizedString('title gaps l / r, Center (px)'), value: this.centerGaps, id: 'cyl-p3-center-gaps' })
          this.value({ label: CYLLocalizedString('title left, Leading (px)'), value: this.leadingLeft, id: 'cyl-p3-leading-left' })

          this.caption(CYLLocalizedString('vertical axis, alignment Center / Leading, items 260 vp wide: the group stays centered vertically, Leading moves it to the leading edge'))
          CYLAnimatedItemView({
            itemId: 'cyl-p3-vcenter', itemTitle: CYLLocalizedString('VCenter'), image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical,
            alignment: CYLAnimatedItemAlignment.Center,
          }).width(CYL_P3_ITEM_WIDTH).height(90).id('cyl-p3-vcenter')
          CYLAnimatedItemView({
            itemId: 'cyl-p3-vleading', itemTitle: CYLLocalizedString('VLeading'), image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical,
            alignment: CYLAnimatedItemAlignment.Leading,
          }).width(CYL_P3_ITEM_WIDTH).height(90).id('cyl-p3-vleading')
          this.value({ label: CYLLocalizedString('title left / width / item width, VCenter (px)'), value: this.vCenterTitle, id: 'cyl-p3-vcenter-title' })
          this.value({ label: CYLLocalizedString('title left / width / item width, VLeading (px)'), value: this.vLeadingTitle, id: 'cyl-p3-vleading-title' })
        }
        if (this.shows('inset')) {
          this.caption(CYLLocalizedString('contentInset top 40, bottom 20, left 8, right 12 vs none (sizesToContent, same title)'))
          Row({ space: 16 }) {
            CYLAnimatedItemView({
              itemTitle: CYLLocalizedString('Item'), sizesToContent: true, contentInsetTop: CYL_P3_INSET_TOP, contentInsetBottom: CYL_P3_INSET_BOTTOM,
              contentInsetLeft: CYL_P3_INSET_LEFT, contentInsetRight: CYL_P3_INSET_RIGHT,
            }).id('cyl-p3-inset')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Item'), sizesToContent: true }).id('cyl-p3-plain')
          }
          .padding({ left: 16 })
          Row({ space: 12 }) {
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Top'), sizesToContent: true }).id('cyl-p3-side-ref-top')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Bottom'), sizesToContent: true }).id('cyl-p3-side-ref-bottom')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Left'), sizesToContent: true }).id('cyl-p3-side-ref-left')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Right'), sizesToContent: true }).id('cyl-p3-side-ref-right')
          }
          .padding({ left: 16 })
          this.value({ label: CYLLocalizedString('inset items, then the same items without insets: w h (px)'), value: this.sideSizes, id: 'cyl-p3-side-sizes' })
          this.value({ label: CYLLocalizedString('inset w / h (px)'), value: `${this.insetW} / ${this.insetH}`, id: 'cyl-p3-inset-size' })
          this.value({ label: CYLLocalizedString('plain w / h (px)'), value: `${this.plainW} / ${this.plainH}`, id: 'cyl-p3-plain-size' })

          this.caption(CYLLocalizedString('one inset per item, the others 0: top 40, bottom 40, left 20, right 20 (the gap on that side is larger than on the opposite one)'))
          Row({ space: 12 }) {
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Top'), sizesToContent: true, contentInsetTop: CYL_P3_SIDE_TOP }).id('cyl-p3-side-top')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Bottom'), sizesToContent: true, contentInsetBottom: CYL_P3_SIDE_TOP }).id('cyl-p3-side-bottom')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Left'), sizesToContent: true, contentInsetLeft: CYL_P3_SIDE_LEFT }).id('cyl-p3-side-left')
            CYLAnimatedItemView({ itemTitle: CYLLocalizedString('Right'), sizesToContent: true, contentInsetRight: CYL_P3_SIDE_LEFT }).id('cyl-p3-side-right')
          }
          .padding({ left: 16 })
        }
        if (this.shows('accessory')) {
          this.caption(CYLLocalizedString('accessory 80 x 60, 28 x 28 and the default 18 x 18; each accessory box is its picture (sizesToContent)'))
          Row({ space: 16 }) {
            CYLAnimatedItemView({
              itemId: 'cyl-p3-accessory', itemTitle: CYLLocalizedString('Acc'), itemAccessibilityText: CYLLocalizedString('Accessory 80 x 60'), sizesToContent: true, accessoryImage: $r('app.media.startIcon'),
              accessoryWidth: CYL_P3_ACCESSORY_WIDTH, accessoryHeight: CYL_P3_ACCESSORY_HEIGHT,
            }).id('cyl-p3-accessory')
            CYLAnimatedItemView({
              itemId: 'cyl-p3-accessory-small', itemTitle: CYLLocalizedString('Acc'), itemAccessibilityText: CYLLocalizedString('Accessory 28 x 28'), sizesToContent: true, accessoryImage: $r('app.media.startIcon'),
              accessoryWidth: CYL_P3_ACCESSORY_SMALL, accessoryHeight: CYL_P3_ACCESSORY_SMALL,
            }).id('cyl-p3-accessory-small')
            CYLAnimatedItemView({
              itemId: 'cyl-p3-accessory-default', itemTitle: CYLLocalizedString('Acc'), itemAccessibilityText: CYLLocalizedString('Default accessory'), sizesToContent: true, accessoryImage: $r('app.media.startIcon'),
            }).id('cyl-p3-accessory-default')
          }
          .padding({ left: 16 })
          this.value({ label: CYLLocalizedString('80 x 60 item w / h (px)'), value: `${this.accW} / ${this.accH}`, id: 'cyl-p3-accessory-size' })
          this.value({ label: CYLLocalizedString('default item w / h (px)'), value: `${this.accDefaultW} / ${this.accDefaultH}`, id: 'cyl-p3-accessory-default-size' })
          this.value({ label: CYLLocalizedString('accessory images 80 x 60, 28 x 28, default, and the default box: w h (px)'), value: this.accImages, id: 'cyl-p3-accessory-images' })
          this.value({ label: CYLLocalizedString('28 x 28 item w / h (px)'), value: `${this.accSmallW} / ${this.accSmallH}`, id: 'cyl-p3-accessory-small-size' })
        }
        if (this.shows('misc')) {
          this.caption(CYLLocalizedString('vertical, icon 60 wider than the title, Center / Leading, items 260 x 110 vp'))
          CYLAnimatedItemView({
            itemId: 'cyl-p3-wcenter', itemTitle: 'Q', image: $r('app.media.startIcon'), iconSize: 60, axis: CYLAnimatedItemAxis.Vertical,
            alignment: CYLAnimatedItemAlignment.Center,
          }).width(CYL_P3_ITEM_WIDTH).height(110)
          CYLAnimatedItemView({
            itemId: 'cyl-p3-wleading', itemTitle: 'Z', image: $r('app.media.startIcon'), iconSize: 60, axis: CYLAnimatedItemAxis.Vertical,
            alignment: CYLAnimatedItemAlignment.Leading,
          }).width(CYL_P3_ITEM_WIDTH).height(110)
          this.value({ label: CYLLocalizedString('Q left / width / item width (px)'), value: this.wCenterTitle, id: 'cyl-p3-wcenter-title' })
          this.value({ label: CYLLocalizedString('Z left / width / item width (px)'), value: this.wLeadingTitle, id: 'cyl-p3-wleading-title' })
        }
        if (this.shows('accessory')) {
          this.caption(CYLLocalizedString('accessory 0 x 0; content insets of 2 and of 0'))
          Row({ space: 16 }) {
            CYLAnimatedItemView({
              itemId: 'cyl-p3-accessory-none', itemTitle: CYLLocalizedString('Acc'), sizesToContent: true, accessoryImage: $r('app.media.startIcon'),
              accessoryWidth: 0, accessoryHeight: 0,
            })
            CYLAnimatedItemView({
              itemId: 'cyl-p3-inset-two', itemTitle: 'Two', sizesToContent: true, contentInsetTop: 2, contentInsetBottom: 2, contentInsetLeft: 2, contentInsetRight: 2,
            })
            CYLAnimatedItemView({
              itemTitle: 'Zero', sizesToContent: true, contentInsetTop: 0, contentInsetBottom: 0, contentInsetLeft: 0, contentInsetRight: 0,
            })
          }
          .padding({ left: 16 })
          this.value({ label: CYLLocalizedString('accessory 0 x 0: image w / h, item w (px)'), value: this.accNone, id: 'cyl-p3-accessory-none-size' })
          this.value({ label: CYLLocalizedString('insets 2: title gaps l / r / t / b (px)'), value: this.twoGaps, id: 'cyl-p3-inset-two-gaps' })
          this.value({ label: CYLLocalizedString('insets 2: item h (px)'), value: this.twoHeight, id: 'cyl-p3-inset-two-height' })
          this.value({ label: CYLLocalizedString('insets 0: title gaps l / r / t / b (px)'), value: this.zeroGaps, id: 'cyl-p3-inset-zero-gaps' })
        }
        if (this.shows('misc')) {
          this.caption(CYLLocalizedString('countdown buttons without and with insets 2 / 2 / 3 / 3'))
          Row({ space: 16 }) {
            CYLAnimatedItemView({ itemId: 'cyl-p3-count-plain', itemStyle: CYLAnimatedItemStyle.Countdown, sizesToContent: true })
            CYLAnimatedItemView({
              itemId: 'cyl-p3-count-inset', itemStyle: CYLAnimatedItemStyle.Countdown, sizesToContent: true,
              contentInsetTop: 2, contentInsetBottom: 2, contentInsetLeft: 3, contentInsetRight: 3,
            })
          }
          .padding({ left: 16 })
          this.value({ label: CYLLocalizedString('countdown w, plain / insets (px)'), value: this.countWidths, id: 'cyl-p3-count-widths' })

          this.caption(CYLLocalizedString('a bare icon of 32 vp with four insets of 8'))
          CYLAnimatedItemView({
            itemId: 'cyl-p3-bare-inset', isBare: true, image: $r('app.media.startIcon'), iconSize: 32,
            contentInsetTop: 8, contentInsetBottom: 8, contentInsetLeft: 8, contentInsetRight: 8,
          })
          this.value({ label: CYLLocalizedString('bare: item w / h, icon w (px)'), value: this.bareSizes, id: 'cyl-p3-bare-inset-sizes' })
        }
        if (this.shows('rows')) {
          this.caption(CYLLocalizedString('a badge on a title without an icon: shown, then with iconHidden'))
          Row({ space: 16 }) {
            Column() {
              CYLAnimatedItemView({ itemId: 'cyl-p3-badge-shown', itemTitle: 'Badged', badgeValue: '7', sizesToContent: true })
            }
            .padding(16)
            .id('cyl-p3-badge-shown-box')
            Column() {
              CYLAnimatedItemView({ itemId: 'cyl-p3-badge-hidden', itemTitle: 'Badged', badgeValue: '7', sizesToContent: true, iconHidden: true })
            }
            // [EN] Another padding than the shown box: a snapshot of the other box then has another size. [CN] 内边距与显示角标的容器不同：拿到另一个容器的截图时尺寸不同。
            .padding(20)
            .id('cyl-p3-badge-hidden-box')
          }

          this.caption(CYLLocalizedString('vertical items in rows of 300 vp'))
          this.verticalRows()
          this.value({ label: CYLLocalizedString('first of three unsized, w (px)'), value: this.rowPlain, id: 'cyl-p3-row-plain' })
          this.value({ label: CYLLocalizedString('weighted w (px)'), value: this.rowWeight, id: 'cyl-p3-row-weight' })
          this.value({ label: CYLLocalizedString('sizesToContent w, then title w (px)'), value: this.rowHug, id: 'cyl-p3-row-hug' })
          this.value({ label: CYLLocalizedString('bare with a title, w (px)'), value: this.rowBare, id: 'cyl-p3-row-bare-width' })
        }
        if (this.shows('place')) {
          ParityPlacementContent({ part: 'place' })
        }
        if (this.shows('corner')) {
          ParityPlacementContent({ part: 'corner' })
        }
        if (this.shows('titlebadge')) {
          ParityPlacementContent({ part: 'titlebadge' })
        }
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}


/**
 * [EN] The right-to-left fixture of `ParityBatch3.test` (the case sets the app language to Arabic before it opens the page): two
 *      marked Texts in a Row tell whether the layout direction followed, and two `alignment: Leading` items with content insets
 *      left 16 / right 8 are measured. The labels carry machine-readable text.
 * [CN] `ParityBatch3.test` 的从右到左夹具页面（用例在打开页面前把应用语言设为阿拉伯语）：一行中的两个标记文本说明布局方向是否跟随，并测量两个
 *      `alignment: Leading`、内容内边距左 16 / 右 8 的条目。标签携带可由机器解析的文字。
 */
@Component
export struct ParityBatch3RtlContent {
  @State leadGaps: string = '?';
  @State downTitleGaps: string = '?';
  @State downIconGaps: string = '?';

  /** [EN] The item `id`'s rectangle in px. [CN] 条目 `id` 的矩形（px）。 */
  private rectOfItem(id: string): componentUtils.ComponentInfo {
    try {
      return this.getUIContext().getComponentUtils().getRectangleById(id);
    } catch (error) {
      console.error(`[ParityBatch3RtlContent] no rectangle of ${id}: ${error}`);
      throw error as Error;
    }
  }

  /** [EN] "left gap / right gap" (px) of `rect` inside the item `id`. [CN] `rect` 在条目 `id` 内的“左间距 / 右间距”（px）。 */
  private gapsIn(id: string, left: number, right: number): string {
    const item = this.rectOfItem(id);
    return `${Math.round(left - item.windowOffset.x)} / ${Math.round(item.windowOffset.x + item.size.width - right)}`;
  }

  /** [EN] Writes the measurements into the labels. [CN] 把测量值写入标签。 */
  private measure(): void {
    try {
      const tree = JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object;
      const lead = cylP3TextRect(tree, 'Lead');
      const down = cylP3TextRect(tree, 'Down');
      const icon = this.rectOfItem('cyl-p3-rtl-down-icon');
      this.leadGaps = lead === undefined ? 'missing' : this.gapsIn('cyl-p3-rtl-lead', lead.left, lead.right);
      this.downTitleGaps = down === undefined ? 'missing' : this.gapsIn('cyl-p3-rtl-down', down.left, down.right);
      this.downIconGaps = this.gapsIn('cyl-p3-rtl-down', icon.windowOffset.x, icon.windowOffset.x + icon.size.width);
    } catch (error) {
      console.error(`[ParityBatch3RtlContent] measure threw: ${error}`);
      throw error as Error;
    }
  }

  build() {
    Column() {
      Button(CYLLocalizedString('Measure')).accessibilityText(CYLLocalizedString('Measure')).id('cyl-p3-rtl-measure').margin({ top: 8 }).onClick(() => this.measure())
      Row({ space: 16 }) {
        Text('first').fontColor($r('app.color.cyl_label')).id('cyl-p3-rtl-first')
        Text('second').fontColor($r('app.color.cyl_label')).id('cyl-p3-rtl-second')
      }
      CYLAnimatedItemView({
        itemId: 'cyl-p3-rtl-lead', itemTitle: 'Lead', alignment: CYLAnimatedItemAlignment.Leading, contentInsetLeft: 16, contentInsetRight: 8,
      }).width(CYL_P3_ITEM_WIDTH).height(44)
      CYLAnimatedItemView({
        itemId: 'cyl-p3-rtl-down', itemTitle: 'Down', image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical,
        alignment: CYLAnimatedItemAlignment.Leading, contentInsetLeft: 16, contentInsetRight: 8,
      }).width(CYL_P3_ITEM_WIDTH).height(90)
      Text(this.leadGaps).fontColor($r('app.color.cyl_label')).id('cyl-p3-rtl-lead-gaps')
      Text(this.downTitleGaps).fontColor($r('app.color.cyl_label')).id('cyl-p3-rtl-down-title-gaps')
      Text(this.downIconGaps).fontColor($r('app.color.cyl_label')).id('cyl-p3-rtl-down-icon-gaps')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
