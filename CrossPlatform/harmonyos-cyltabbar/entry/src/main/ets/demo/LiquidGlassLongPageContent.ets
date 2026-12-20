import {
  CYLLocalizedString, CYLTabBarController, CYLTabBarItemAttributes, CYLPlusButton, CYLTabBarStyleType, CYLTabBarMinimizeBehavior, cyl_reportScroll
} from 'cyl-tab-bar-controller';

const CYL_LG_ROW_COUNT: number = 24;

/**
 * [EN] A tab bar controller whose pages are taller than the screen, to see where the end of a page stops: tab 1 is a vertical Scroll, tab 2 a
 *      List, tab 3 a Grid and tab 4 a WaterFlow, each with 24 rows or cells (last ones `cyl-lg-scroll-last`, `cyl-lg-list-last`, `cyl-lg-grid-last`,
 *      `cyl-lg-waterflow-last`). A button (`cyl-lg-style`) cycles the bar style LiquidGlass, Default, System; the FlatDesign switch overrides it. Three switches set the FlatDesign style instead of the style of the
 *      button (`cyl-lg-flat`), a raised plus button (`cyl-lg-plus`) and the bar minimizing while the pages scroll down (`cyl-lg-minimize`, off at the start) and the app hiding the bar (`cyl-lg-hidden`). The Scroll page has a coloured background. The bar is
 *      `cyl-tab-bar-container`. Shown by pages/LiquidGlassLongPage (`cylScreen liquid-glass-long-page`) and by the ohosTest fixture page;
 *      `CYLLiquidGlassLongPage.test` scrolls both pages to their end with the UI driver and compares the last row with the bar.
 * [CN] 页面高于屏幕的 TabBar 控制器，用来查看页面末尾停在哪里：Tab 1 是竖向 Scroll，Tab 2 是 List，Tab 3 是 Grid，Tab 4 是 WaterFlow，各 24 行或 24 格（最后一项 `cyl-lg-scroll-last`、
 *      `cyl-lg-list-last`、`cyl-lg-grid-last`、`cyl-lg-waterflow-last`）。按钮（`cyl-lg-style`）在液态玻璃、默认、系统样式间循环；FlatDesign 开关优先。三个开关分别设置用 FlatDesign 样式代替按钮选择的样式（`cyl-lg-flat`）、
 *      凸起的加号按钮（`cyl-lg-plus`）、页面向下滚动时 TabBar 缩小（`cyl-lg-minimize`，初始为关）、App 隐藏 TabBar（`cyl-lg-hidden`）。Scroll 页面有彩色背景。TabBar 为 `cyl-tab-bar-container`。由 pages/LiquidGlassLongPage（`cylScreen liquid-glass-long-page`）与
 *      ohosTest 的回退页面显示；`CYLLiquidGlassLongPage.test` 用 UI 驱动把两个页面滚动到末尾，并比较最后一行与 TabBar。
 */
@Component
export struct LiquidGlassLongPageContent {
  @State selectedIndex: number = 0;
  @State flat: boolean = false;
  @State withPlus: boolean = false;
  @State minimizes: boolean = false;
  @State hidden: boolean = false;
  @State baseStyle: number = 0;
  private rows: number[] = [];
  private tabs: CYLTabBarItemAttributes[] = [];
  private plus: CYLPlusButton = { image: $r('app.media.post_normal'), selectedImage: $r('app.media.post_highlight'), title: CYLLocalizedString('发布'),
    centerYOffset: -14, imageSize: 52, alignsTitle: true, identifier: 'plus' };

  aboutToAppear(): void {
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

  @Builder
  page(index: number, identifier: string) {
    if (index === 0) {
      Scroll() {
        Column() {
          ForEach(this.rows, (row: number) => {
            Text(CYLLocalizedString('Row %@', row))
              .fontSize(16)
              .width('100%')
              .height(48)
              .padding({ left: 16 })
              .id(row === CYL_LG_ROW_COUNT ? 'cyl-lg-scroll-last' : `cyl-lg-scroll-row-${row}`)
          }, (row: number) => `${row}`)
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
      }
      .columnsTemplate('1fr 1fr')
      .width('100%')
      .height('100%')
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
      .id('cyl-lg-grid')
    } else if (index === 3) {
      WaterFlow() {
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
      List() {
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
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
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

      CYLTabBarController({
        tabBarItemsAttributes: this.tabs,
        plusButton: this.withPlus ? this.plus : undefined,
        tabBarHidden: this.hidden,
        selectedIndex: $selectedIndex,
        tabBarStyleType: this.flat ? CYLTabBarStyleType.FlatDesign : [CYLTabBarStyleType.LiquidGlass, CYLTabBarStyleType.Default, CYLTabBarStyleType.System][this.baseStyle],
        tintColor: '#007AFF',
        tabBarMinimizeBehavior: this.minimizes ? CYLTabBarMinimizeBehavior.OnScrollDown : CYLTabBarMinimizeBehavior.Never,
        pageBuilder: (index: number, identifier: string) => {
          this.page(index, identifier)
        },
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
