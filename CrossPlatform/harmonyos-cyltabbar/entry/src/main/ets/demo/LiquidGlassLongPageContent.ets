import {
  CYLBottomOverlayInsetStorageKey, CYLLocalizedString, CYLTabBarController, CYLTabBarItemAttributes, CYLPlusButton, CYLTabBarStyleType, CYLTabBarMinimizeBehavior, cyl_reportScroll
} from 'cyl-tab-bar-controller';

const CYL_LG_ROW_COUNT: number = 24;

/**
 * [EN] A tab bar controller whose pages are taller than the screen, to see where the end of a page stops: tab 1 is a vertical Scroll, tab 2 a
 *      List, tab 3 a Grid and tab 4 a WaterFlow, each with 24 rows or cells (last ones `cyl-lg-scroll-last`, `cyl-lg-list-last`, `cyl-lg-grid-last`,
 *      `cyl-lg-waterflow-last`). A button (`cyl-lg-style`) cycles the bar style LiquidGlass, Default, System. Switches: the FlatDesign style instead of the style
 *      of the button (`cyl-lg-flat`), a raised plus button (`cyl-lg-plus`), the bar minimizing while the pages scroll down (`cyl-lg-minimize`, off at the
 *      start), the app hiding the bar (`cyl-lg-hidden`) and `drawsPagesUnderTabBar` (`cyl-lg-under`, off at the start): on, the pages run under the bar and
 *      the demo pads the end of each page with 16 vp plus the inset the controller reports. The ohosTest fixture page (`showFixtureControls`) adds
 *      the switch `cyl-lg-host-pads` (whether the demo pads with the reported inset), the switch `cyl-lg-second` (a second, hidden Default-style
 *      controller out of the layout flow) and `cyl-lg-second-under` (its `drawsPagesUnderTabBar`), the text `cyl-lg-tapped` (the Scroll row tapped last), the text
 *      field `cyl-lg-text` (opens the soft keyboard), the text `cyl-lg-inset` (the key `CYLBottomOverlayInsetStorageKey`) and the texts `cyl-lg-calls` and `cyl-lg-last` (how often
 *      `onBottomOverlayInsetChange` ran since the page started, and its last value). The Scroll page has a coloured background and dark row text.
 *      The bar is `cyl-tab-bar-container`. Shown by pages/LiquidGlassLongPage (`cylScreen liquid-glass-long-page`) and by the ohosTest fixture page;
 *      `CYLLiquidGlassLongPage.test` scrolls the pages to their end with the UI driver and compares the last row with the bar.
 * [CN] 页面高于屏幕的 TabBar 控制器，用来查看页面末尾停在哪里：Tab 1 是竖向 Scroll，Tab 2 是 List，Tab 3 是 Grid，Tab 4 是 WaterFlow，各 24 行或 24 格（最后一项 `cyl-lg-scroll-last`、
 *      `cyl-lg-list-last`、`cyl-lg-grid-last`、`cyl-lg-waterflow-last`）。按钮（`cyl-lg-style`）在液态玻璃、默认、系统样式间循环。开关：用 FlatDesign 样式代替按钮选择的样式
 *      （`cyl-lg-flat`）、凸起的加号按钮（`cyl-lg-plus`）、页面向下滚动时 TabBar 缩小（`cyl-lg-minimize`，初始为关）、App 隐藏 TabBar（`cyl-lg-hidden`）与
 *      `drawsPagesUnderTabBar`（`cyl-lg-under`，初始为关）：开启时页面延伸到 TabBar 下方，演示用 16 vp 加控制器报告的内边距设置每个页面的末尾内边距。
 *      ohosTest 测试页（`showFixtureControls`）另有开关 `cyl-lg-host-pads`（演示是否用报告的内边距设置内边距）、开关 `cyl-lg-second`（第二个隐藏的、不占布局的默认样式控制器）与 `cyl-lg-second-under`（它的 `drawsPagesUnderTabBar`）、
 *      文本 `cyl-lg-tapped`（最后点击的 Scroll 行）、文本框 `cyl-lg-text`（打开软键盘）、
 *      文本 `cyl-lg-inset`（键 `CYLBottomOverlayInsetStorageKey`）以及文本 `cyl-lg-calls` 与 `cyl-lg-last`（页面启动后 `onBottomOverlayInsetChange` 被调用的次数与最后一个值）。
 *      Scroll 页面有彩色背景与深色行文字。TabBar 为 `cyl-tab-bar-container`。由 pages/LiquidGlassLongPage（`cylScreen liquid-glass-long-page`）与
 *      ohosTest 的测试页显示；`CYLLiquidGlassLongPage.test` 用 UI 驱动把页面滚动到末尾，并比较最后一行与 TabBar。
 */
@Component
export struct LiquidGlassLongPageContent {
  @State selectedIndex: number = 0;
  /** [EN] The FlatDesign style instead of the button's; `--ps cylFlat true` starts with it on. [CN] 用 FlatDesign 样式代替按钮的样式；`--ps cylFlat true` 启动时开启。 */
  @State flat: boolean = AppStorage.get<boolean>('cylLaunchFlat') ?? false;
  /** [EN] The app `barTintColor` of the demo (`--ps cylBarTint #17203ACC`); '' for none. [CN] 演示的 App `barTintColor`（`--ps cylBarTint #17203ACC`）；'' 表示没有。 */
  @State barTint: string = AppStorage.get<string>('cylLaunchBarTint') ?? '';
  @State withPlus: boolean = false;
  @State minimizes: boolean = false;
  @State hidden: boolean = false;
  /** [EN] The demo's switch `drawsPagesUnderTabBar` (the only one the demo page shows for this); on, the pages pad their ends with 16 vp plus the reported inset; `--ps cylUnder true` starts with it on. [CN] 演示中 `drawsPagesUnderTabBar` 的开关（演示页只为此显示这一个）；开启时页面用 16 vp 加报告的内边距设置末尾内边距；`--ps cylUnder true` 启动时开启。 */
  @State underBar: boolean = AppStorage.get<boolean>('cylLaunchUnder') ?? false;
  /** [EN] Test fixture only: whether the pages pad with the reported inset while the pages are under the bar. [CN] 仅测试页使用：页面延伸到 TabBar 下方时，页面是否用报告的内边距设置内边距。 */
  @State hostPads: boolean = true;
  /** [EN] The inset the controller reports: how much of a page the bar covers (0 while the pages end above the bar). [CN] 控制器报告的内边距：TabBar 覆盖页面的高度（页面止于 TabBar 之上时为 0）。 */
  @StorageProp(CYLBottomOverlayInsetStorageKey) bottomInset: number = 0;
  /** [EN] Set by the ohosTest fixture: shows the switch `cyl-lg-host-pads` and the text `cyl-lg-inset`. [CN] 由 ohosTest 测试页设置：显示开关 `cyl-lg-host-pads` 与文本 `cyl-lg-inset`。 */
  showFixtureControls: boolean = false;
  /** [EN] Test fixture only: the plus button has no title, so its image is raised by `centerYOffset`. [CN] 仅测试页使用：加号按钮没有标题，因此其图片按 `centerYOffset` 上移。 */
  plusHasNoTitle: boolean = false;
  /** [EN] Test fixture only: the callback handed to `onBottomOverlayInsetChange`; set when the fixture controls are shown. [CN] 仅测试页使用：交给 `onBottomOverlayInsetChange` 的回调；显示测试控件时才设置。 */
  private insetCallback?: (inset: number) => void = undefined;
  /** [EN] Test fixture only: a second controller (Default style, hidden bar) is on the page. [CN] 仅测试页使用：页面上有第二个控制器（默认样式、TabBar 隐藏）。 */
  @State secondController: boolean = false;
  /** [EN] Test fixture only: the selected tab of the second controller. [CN] 仅测试页使用：第二个控制器选中的 Tab。 */
  @State secondIndex: number = 0;
  /** [EN] Test fixture only: `drawsPagesUnderTabBar` of the second controller. [CN] 仅测试页使用：第二个控制器的 `drawsPagesUnderTabBar`。 */
  @State secondUnder: boolean = false;
  /** [EN] Test fixture only: the number of the Scroll row tapped last (0 before the first tap). [CN] 仅测试页使用：最后点击的 Scroll 行号（第一次点击前为 0）。 */
  @State tappedRow: number = 0;
  /** [EN] Test fixture only: how often `onBottomOverlayInsetChange` ran since this page started, and its last value (kept in AppStorage). [CN] 仅测试页使用：本页启动后 `onBottomOverlayInsetChange` 的调用次数与最后一个值（存于 AppStorage）。 */
  @StorageProp('cylTestInsetCalls') insetCalls: number = 0;
  @StorageProp('cylTestInsetLast') insetLast: number = -1;
  @State baseStyle: number = 0;
  private rows: number[] = [];
  private listScroller: Scroller = new Scroller();
  /** [EN] The edge the List is at: -1 the start, 1 the end, 0 between them (`cylReportList`). [CN] List 所在的边缘：-1 起始，1 末尾，0 两者之间（`cylReportList`）。 */
  private listEdge: number = -1;
  private tabs: CYLTabBarItemAttributes[] = [];
  private plus: CYLPlusButton = { image: $r('app.media.post_normal'), selectedImage: $r('app.media.post_highlight'), title: CYLLocalizedString('发布'),
    centerYOffset: -14, imageSize: 52, alignsTitle: true, identifier: 'plus' };

  aboutToAppear(): void {
    if (this.showFixtureControls) {
      AppStorage.setOrCreate<number>('cylTestInsetCalls', 0);
      AppStorage.setOrCreate<number>('cylTestInsetLast', -1);
      this.insetCallback = (inset: number): void => this.recordInset(inset);
    }
    if (this.plusHasNoTitle) {
      this.plus.title = undefined;
    }
    for (let i = 1; i <= CYL_LG_ROW_COUNT; i++) {
      this.rows.push(i);
    }
    const home: CYLTabBarItemAttributes = { title: CYLLocalizedString('Home'), image: $r('app.media.home_normal'),
      selectedImage: $r('app.media.home_highlight'), identifier: 'home' };
    const video: CYLTabBarItemAttributes = { title: 'Video', image: $r('app.media.fishpond_normal'),
      selectedImage: $r('app.media.fishpond_highlight'), identifier: 'video' };
    const photo: CYLTabBarItemAttributes = { title: 'Photo', image: $r('app.media.img_tab_home_0'),
      selectedImage: $r('app.media.img_tab_home_1'), identifier: 'photo' };
    const message: CYLTabBarItemAttributes = { title: CYLLocalizedString('Message'), image: $r('app.media.message_normal'),
      selectedImage: $r('app.media.message_highlight'), identifier: 'message' };
    this.tabs = [home, video, photo, message];
  }

  /** [EN] The end padding of a page in vp: 16 plus the reported inset when the pages are under the bar and the host pads, else 0. [CN] 页面的末尾内边距（vp）：页面延伸到 TabBar 下方且宿主设置内边距时为 16 加报告的内边距，否则为 0。 */
  endPadding(): number {
    return this.underBar && this.hostPads ? 16 + this.bottomInset : 0;
  }

  @Builder
  switchRow(label: string, id: string, isOn: boolean, onChange: (value: boolean) => void) {
    Row({ space: 6 }) {
      Text(label).fontSize(12).maxLines(2).layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: isOn })
        .onChange(onChange)
        .id(id)
        .accessibilityText(label)
    }
    .layoutWeight(1)
    .padding({ left: 8, right: 8 })
  }

  /**
   * [EN] Reports a scroll of the List, the one page here with a rubber band: a movement that starts and ends at the same edge, or goes away from an edge and still ends at it, is past it, so the bounce neither hides the bar nor brings it back.
   * [CN] 报告 List 的滚动，它是这里唯一有回弹的页面：移动前后位于同一边缘，或远离某一边缘而结束时仍位于该边缘，即为越过边缘，因此回弹既不隐藏 TabBar 也不使其恢复。
   */
  cylReportList(offset: number): void {
    const edge: number = this.listScroller.currentOffset().yOffset <= 0 ? -1 : (this.listScroller.isAtEnd() ? 1 : 0);
    cyl_reportScroll(offset, edge !== 0 && (edge === this.listEdge || offset * edge < 0));
    this.listEdge = edge;
  }

  /** [EN] The recorder of the fixture: counts the calls of the callback and keeps the last value. [CN] 测试页的记录器：统计回调的调用次数并保存最后一个值。 */
  recordInset(inset: number): void {
    AppStorage.setOrCreate<number>('cylTestInsetCalls', (AppStorage.get<number>('cylTestInsetCalls') ?? 0) + 1);
    AppStorage.setOrCreate<number>('cylTestInsetLast', inset);
  }

  @Builder
  endFooter() {
    Row().width('100%').height(this.endPadding())
  }

  @Builder
  page(index: number, identifier: string) {
    if (index === 0) {
      Scroll() {
        Column() {
          ForEach(this.rows, (row: number) => {
            // [EN] Rows 11 and 12 are pure black (white text) and pure white (dark text), big and repeated across the width, so a bar over them shows how a glass
            //      capsule reads over the darkest and the brightest content at once (they sit under the capsule at scroll 0 with the pages under the bar).
            // [CN] 第 11、12 行分别为纯黑（白字）与纯白（深字），字号大并横向重复，使栏下方同时出现最暗与最亮的内容，用来观察玻璃胶囊的可读性（滚动位置 0 且页面在栏下方时它们位于胶囊之下）。
            Text(row === 11 || row === 12 ? `${CYLLocalizedString('Row %@', row)}   `.repeat(8) : CYLLocalizedString('Row %@', row))
              .fontSize(row === 11 || row === 12 ? 22 : 16)
              .width('100%')
              .height(48)
              .maxLines(1)
              .padding({ left: 16 })
              .backgroundColor(row === 11 ? '#000000' : (row === 12 ? '#FFFFFF' : undefined))
              // [EN] A fixed dark colour: the page background is a fixed peach, so the theme's white text in dark mode would not be readable. [CN] 固定的深色：页面背景是固定的桃色，深色模式下主题的白色文字将无法阅读。
              .fontColor(row === 11 ? '#FFFFFF' : '#1A1A1A')
              .id(row === CYL_LG_ROW_COUNT ? 'cyl-lg-scroll-last' : `cyl-lg-scroll-row-${row}`)
              .onClick(() => this.tappedRow = row)
          }, (row: number) => `${row}`)
          Row().width('100%').height(this.endPadding())
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#FFE3C2')
      .onDidScroll((_x: number, y: number) => cyl_reportScroll(y))
      .id('cyl-lg-scroll')
    } else if (index === 2) {
      Grid() {
        ForEach(this.rows, (row: number) => {
          GridItem() {
            Text(CYLLocalizedString('Row %@', row))
              .fontSize(16)
              .width('100%')
              .height(96)
              .padding({ left: 16 })
              .id(row === CYL_LG_ROW_COUNT ? 'cyl-lg-grid-last' : `cyl-lg-grid-row-${row}`)
          }
        }, (row: number) => `${row}`)
        GridItem() {
          Row().width('100%').height(this.endPadding())
        }
        GridItem() {
          Row().width('100%').height(this.endPadding())
        }
      }
      .columnsTemplate('1fr 1fr')
      .width('100%')
      .height('100%')
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
      .id('cyl-lg-grid')
    } else if (index === 3) {
      WaterFlow({ footer: this.endFooter() }) {
        ForEach(this.rows, (row: number) => {
          FlowItem() {
            Text(CYLLocalizedString('Row %@', row))
              .fontSize(16)
              .width('100%')
              .height(96)
              .padding({ left: 16 })
              .id(row === CYL_LG_ROW_COUNT ? 'cyl-lg-waterflow-last' : `cyl-lg-waterflow-row-${row}`)
          }
        }, (row: number) => `${row}`)
      }
      .columnsTemplate('1fr 1fr')
      .width('100%')
      .height('100%')
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
      .id('cyl-lg-waterflow')
    } else {
      List({ scroller: this.listScroller }) {
        ForEach(this.rows, (row: number) => {
          ListItem() {
            Text(CYLLocalizedString('Row %@', row))
              .fontSize(16)
              .width('100%')
              .height(48)
              .padding({ left: 16 })
              .id(row === CYL_LG_ROW_COUNT ? 'cyl-lg-list-last' : `cyl-lg-list-row-${row}`)
          }
        }, (row: number) => `${row}`)
      }
      .width('100%')
      .height('100%')
      .contentEndOffset(this.endPadding())
      .onDidScroll((offset: number) => this.cylReportList(offset))
      .id('cyl-lg-list')
    }
  }

  build() {
    Column() {
      Row() {
        this.switchRow(CYLLocalizedString('FlatDesign bar'), 'cyl-lg-flat', this.flat, (value: boolean) => this.flat = value)
        this.switchRow(CYLLocalizedString('Plus button'), 'cyl-lg-plus', this.withPlus, (value: boolean) => this.withPlus = value)
        this.switchRow(CYLLocalizedString('Minimize on scroll'), 'cyl-lg-minimize', this.minimizes, (value: boolean) => this.minimizes = value)
      }
      .width('100%')
      .height(48)

      Row() {
        Button(CYLLocalizedString('Style: %@', ['LiquidGlass', 'Default', 'System'][this.baseStyle]))
          .fontSize(13)
          .height(32)
          .onClick(() => this.baseStyle = (this.baseStyle + 1) % 3)
          .id('cyl-lg-style')
        this.switchRow(CYLLocalizedString('Hide bar'), 'cyl-lg-hidden', this.hidden, (value: boolean) => this.hidden = value)
      }
      .width('100%')
      .height(40)

      Row() {
        this.switchRow(CYLLocalizedString('Pages under the bar'), 'cyl-lg-under', this.underBar, (value: boolean) => this.underBar = value)
        if (this.showFixtureControls) {
          this.switchRow('Host pads', 'cyl-lg-host-pads', this.hostPads, (value: boolean) => this.hostPads = value)
          this.switchRow('Second under', 'cyl-lg-second-under', this.secondUnder, (value: boolean) => this.secondUnder = value)
          Text(`${Math.round(this.bottomInset * 100) / 100}`).fontSize(12).width(48).id('cyl-lg-inset')
        }
      }
      .width('100%')
      .height(40)

      if (this.showFixtureControls) {
        Row() {
          this.switchRow('Second controller', 'cyl-lg-second', this.secondController, (value: boolean) => this.secondController = value)
          Text(`${this.insetCalls}`).fontSize(12).width(36).id('cyl-lg-calls')
          Text(`${Math.round(this.insetLast * 100) / 100}`).fontSize(12).width(48).id('cyl-lg-last')
          Text(`${this.tappedRow}`).fontSize(12).width(28).id('cyl-lg-tapped')
          // [EN] Test fixture only: the text field opens the soft keyboard. [CN] 仅测试页使用：该文本框用来打开软键盘。
          TextInput({ placeholder: 'text' }).id('cyl-lg-text').height(36).layoutWeight(1)
        }
        .width('100%')
        .height(40)
      }

      CYLTabBarController({
        tabBarItemsAttributes: this.tabs,
        plusButton: this.withPlus ? this.plus : undefined,
        tabBarHidden: this.hidden,
        drawsPagesUnderTabBar: this.underBar,
        barTintColor: this.barTint !== '' ? this.barTint : undefined,
        onBottomOverlayInsetChange: this.insetCallback,
        selectedIndex: $selectedIndex,
        tabBarStyleType: this.flat ? CYLTabBarStyleType.FlatDesign : [CYLTabBarStyleType.LiquidGlass, CYLTabBarStyleType.Default, CYLTabBarStyleType.System][this.baseStyle],
        tintColor: '#007AFF',
        tabBarMinimizeBehavior: this.minimizes ? CYLTabBarMinimizeBehavior.OnScrollDown : CYLTabBarMinimizeBehavior.Never,
        pageBuilder: (index: number, identifier: string) => {
          this.page(index, identifier)
        },
      })
      .layoutWeight(1)

      if (this.showFixtureControls && this.secondController) {
        CYLTabBarController({
          tabBarItemsAttributes: this.tabs,
          tabBarHidden: true,
          drawsPagesUnderTabBar: this.secondUnder,
          selectedIndex: $secondIndex,
          tabBarStyleType: CYLTabBarStyleType.Default,
          pageBuilder: (index: number, identifier: string) => {
            this.emptyPage()
          },
        })
        .height(1)
        // [EN] Out of the column's flow, so the main controller neither moves nor resizes (and so does not report again) when this one comes or goes. [CN] 脱离 Column 布局，使它出现或消失时主控制器既不移动也不改变大小（因此不会再次报告）。
        .position({ x: 0, y: 0 })
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  emptyPage() {
    Row()
  }
}
