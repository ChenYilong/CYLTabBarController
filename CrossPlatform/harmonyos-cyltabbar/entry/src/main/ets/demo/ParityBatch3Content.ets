import { CYLAnimatedItemView } from 'cyl-animated-item';
import { componentUtils } from '@kit.ArkUI';

/** [EN] A `$rect` of the component tree, in px. [CN] 组件树中的 `$rect`（px）。 */
interface CYLP3Rect {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** [EN] The rect of the first Text of `node` (getFilteredInspectorTree) that shows `content`. [CN] `node` 中第一个显示 `content` 的 Text 的矩形。 */
function cylP3TextRect(node: Object, content: string): CYLP3Rect | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  if (record['$type'] === 'Text' && attrs['content'] === content) {
    const n: number[] = ((record['$rect'] as string).match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value));
    return { left: n[0], top: n[1], right: n[2], bottom: n[3] };
  }
  const children = (record['$children'] ?? []) as Object[];
  for (const child of children) {
    const found = cylP3TextRect(child, content);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

/**
 * [EN] HarmonyOS parity batch 3 (PR 885): the layout props of `CYLAnimatedItemView`: `alignment` (Center / Leading), `contentInsetTop /
 *      Bottom / Leading / Trailing`, `accessoryWidth` / `accessoryHeight`, `iconHidden` and `dragMovesView`. The page measures its items
 *      (the button "Measure", also run once after 1 s) and writes px values into labels (ids `cyl-p3-*`): a title's distance from the
 *      item's leading edge, the size of items that fit their content, and, for the drag item, what a drag reports and where the item is
 *      during and after the drag. Shown by pages/ParityBatch3 (`cylScreen parity-batch-3`) and by the ohosTest fixture page; `ParityBatch3.test` reads the labels.
 * [CN] 鸿蒙对等批次 3（PR 885）：`CYLAnimatedItemView` 的布局属性：`alignment`（居中 / 靠前缘）、`contentInsetTop / Bottom / Leading / Trailing`、
 *      `accessoryWidth` / `accessoryHeight`、`iconHidden`、`dragMovesView`。页面测量各条目（按钮 “Measure”，1 秒后也自动运行一次），把 px 数值写入标签
 *      （id `cyl-p3-*`）：标题到条目前缘的距离、随内容大小的条目的尺寸，以及拖动条目在拖动中与拖动后的位置。用 `cylScreen parity-batch-3` 打开；
 *      `ParityBatch3.test`（ohosTest）读取这些标签。
 */
interface CYLP3Row {
  label: string;
  value: string;
  id: string;
}

@Component
export struct ParityBatch3Content {
  @State centerLeft: string = '?';
  @State leadingLeft: string = '?';
  @State insetW: string = '?';
  @State insetH: string = '?';
  @State plainW: string = '?';
  @State plainH: string = '?';
  @State accW: string = '?';
  @State accH: string = '?';
  @State accDefaultW: string = '?';
  @State accDefaultH: string = '?';
  @State hiddenW: string = '?';
  @State hiddenH: string = '?';
  @State shownW: string = '?';
  @State shownH: string = '?';
  @State dragDx: string = '?';
  @State dragShift: string = '?';
  @State dragAfter: string = '?';
  private dragMaxShift: number = 0;
  private dragBaseLeft: number = 0;

  aboutToAppear(): void {
    setTimeout(() => this.measure(), 1000);
  }

  private px(value: number): string {
    return `${Math.round(value)}`;
  }

  /** [EN] The item `id`'s rectangle in px (window offset and size). [CN] 条目 `id` 的矩形（px，窗口偏移与尺寸）。 */
  private rectOf(id: string): componentUtils.ComponentInfo {
    return this.getUIContext().getComponentUtils().getRectangleById(id);
  }

  /** [EN] The left edge (px) of the drag item's title in the component tree, which includes the item's translate. [CN] 组件树中拖动条目标题的左边缘（px），包含条目的位移。 */
  private dragTitleLeft(): number {
    const title = cylP3TextRect(JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object, 'Drag me');
    return title === undefined ? 0 : title.left;
  }

  /** [EN] Writes the measurements into the labels. [CN] 把测量值写入标签。 */
  private measure(): void {
    const tree = JSON.parse(this.getUIContext().getFilteredInspectorTree(['content'])) as Object;
    const centerTitle = cylP3TextRect(tree, 'Centered');
    const leadingTitle = cylP3TextRect(tree, 'Leading');
    const centerItem = this.rectOf('cyl-p3-center');
    const leadingItem = this.rectOf('cyl-p3-leading');
    this.centerLeft = centerTitle === undefined ? 'missing' : this.px(centerTitle.left - centerItem.windowOffset.x);
    this.leadingLeft = leadingTitle === undefined ? 'missing' : this.px(leadingTitle.left - leadingItem.windowOffset.x);
    this.insetW = this.px(this.rectOf('cyl-p3-inset').size.width);
    this.insetH = this.px(this.rectOf('cyl-p3-inset').size.height);
    this.plainW = this.px(this.rectOf('cyl-p3-plain').size.width);
    this.plainH = this.px(this.rectOf('cyl-p3-plain').size.height);
    this.accW = this.px(this.rectOf('cyl-p3-accessory').size.width);
    this.accH = this.px(this.rectOf('cyl-p3-accessory').size.height);
    this.accDefaultW = this.px(this.rectOf('cyl-p3-accessory-default').size.width);
    this.accDefaultH = this.px(this.rectOf('cyl-p3-accessory-default').size.height);
    this.hiddenW = this.px(this.rectOf('cyl-p3-icon-hidden').size.width);
    this.hiddenH = this.px(this.rectOf('cyl-p3-icon-hidden').size.height);
    this.shownW = this.px(this.rectOf('cyl-p3-icon-shown').size.width);
    this.shownH = this.px(this.rectOf('cyl-p3-icon-shown').size.height);
  }

  @Builder
  caption(text: string) {
    Text(text).fontSize(13).fontColor('#8E8E93').margin({ top: 14, bottom: 4 })
  }

  @Builder
  value(item: CYLP3Row) {
    Row() {
      Text(item.label).fontSize(13).width(170)
      Text(item.value).fontSize(13).fontWeight(FontWeight.Bold).id(item.id)
    }
    .width('100%')
    .padding({ left: 16 })
  }

  build() {
    Scroll() {
      Column() {
        Button('Measure').id('cyl-p3-measure').margin({ top: 8 }).onClick(() => this.measure())

        this.caption('alignment: Center (default) / Leading, items 260 vp wide')
        CYLAnimatedItemView({ itemTitle: 'Centered', alignment: 0 }).width(260).id('cyl-p3-center')
        CYLAnimatedItemView({ itemTitle: 'Leading', alignment: 1 }).width(260).id('cyl-p3-leading')
        this.value({ label: 'title left, Center (px)', value: this.centerLeft, id: 'cyl-p3-center-left' })
        this.value({ label: 'title left, Leading (px)', value: this.leadingLeft, id: 'cyl-p3-leading-left' })

        this.caption('contentInset top 40, bottom 20, leading 8, trailing 12 vs none (sizesToContent, same title)')
        Row({ space: 16 }) {
          CYLAnimatedItemView({
            itemTitle: 'Item', sizesToContent: true, contentInsetTop: 40, contentInsetBottom: 20, contentInsetLeading: 8,
            contentInsetTrailing: 12,
          }).id('cyl-p3-inset')
          CYLAnimatedItemView({ itemTitle: 'Item', sizesToContent: true }).id('cyl-p3-plain')
        }
        .padding({ left: 16 })
        this.value({ label: 'inset w / h (px)', value: `${this.insetW} / ${this.insetH}`, id: 'cyl-p3-inset-size' })
        this.value({ label: 'plain w / h (px)', value: `${this.plainW} / ${this.plainH}`, id: 'cyl-p3-plain-size' })

        this.caption('accessoryWidth 80, accessoryHeight 60 vs default 18 x 18, whose box is at least 44 x 44 (sizesToContent)')
        Row({ space: 16 }) {
          CYLAnimatedItemView({
            itemTitle: 'Acc', sizesToContent: true, accessoryImage: $r('app.media.startIcon'), accessoryWidth: 80,
            accessoryHeight: 60,
          }).id('cyl-p3-accessory')
          CYLAnimatedItemView({
            itemTitle: 'Acc', sizesToContent: true, accessoryImage: $r('app.media.startIcon'),
          }).id('cyl-p3-accessory-default')
        }
        .padding({ left: 16 })
        this.value({ label: '80 x 60 item w / h (px)', value: `${this.accW} / ${this.accH}`, id: 'cyl-p3-accessory-size' })
        this.value({ label: 'default item w / h (px)', value: `${this.accDefaultW} / ${this.accDefaultH}`, id: 'cyl-p3-accessory-default-size' })

        this.caption('iconHidden true vs false (icon 32 vp, sizesToContent)')
        Row({ space: 16 }) {
          CYLAnimatedItemView({
            itemTitle: 'Hid', image: $r('app.media.startIcon'), iconSize: 32, sizesToContent: true, iconHidden: true,
          }).id('cyl-p3-icon-hidden')
          CYLAnimatedItemView({
            itemTitle: 'Hid', image: $r('app.media.startIcon'), iconSize: 32, sizesToContent: true,
          }).id('cyl-p3-icon-shown')
        }
        .padding({ left: 16 })
        this.value({ label: 'hidden w / h (px)', value: `${this.hiddenW} / ${this.hiddenH}`, id: 'cyl-p3-icon-hidden-size' })
        this.value({ label: 'shown w / h (px)', value: `${this.shownW} / ${this.shownH}`, id: 'cyl-p3-icon-shown-size' })

        this.caption('dragMovesView: drag the item right; it follows and springs back')
        CYLAnimatedItemView({
          itemTitle: 'Drag me', sizesToContent: true, isDragEnabled: true, dragMovesView: true,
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
            this.dragDx = this.px(dx);
            this.dragMaxShift = Math.max(this.dragMaxShift, this.dragTitleLeft() - this.dragBaseLeft);
            this.dragShift = this.px(this.dragMaxShift);
            setTimeout(() => {
              this.dragAfter = this.px(this.dragTitleLeft() - this.dragBaseLeft);
            }, 700);
          },
        })
          .id('cyl-p3-drag')
          .margin({ left: 16 })
        this.value({ label: 'last reported dx (px)', value: this.dragDx, id: 'cyl-p3-drag-dx' })
        this.value({ label: 'largest title shift seen (px)', value: this.dragShift, id: 'cyl-p3-drag-shift' })
        this.value({ label: 'title shift after the end (px)', value: this.dragAfter, id: 'cyl-p3-drag-after' })
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F2F2F7')
  }
}
