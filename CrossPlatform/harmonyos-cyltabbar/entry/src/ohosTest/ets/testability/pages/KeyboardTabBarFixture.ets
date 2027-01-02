import { CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType } from 'cyl-tab-bar-controller';

/** [EN] The colors of the bar and of the field, and of nothing else on the page: CYLKeyboardTabBar.test looks for them in the pixels of the window (Liquid Glass paints no bar colour, so its bar rows come from the layout). [CN] 仅用于 TabBar 与搜索框的颜色：CYLKeyboardTabBar.test 在窗口像素中查找它们（液态玻璃不绘制 TabBar 颜色，其行取自布局）。 */
const CYL_KEYBOARD_BAR_COLOR: string = '#FF00FF';
const CYL_KEYBOARD_FIELD_COLOR: string = '#FFE000';

const CYL_KEYBOARD_TABS: CYLTabBarItemAttributes[] = [
  { title: 'TabOne', image: $r('app.media.startIcon'), identifier: 'cylKeyboardOne' },
  { title: 'TabTwo', image: $r('app.media.startIcon'), identifier: 'cylKeyboardTwo' },
  { title: 'TabThree', image: $r('app.media.startIcon'), identifier: 'cylKeyboardThree' },
];

function cylKeyboardRows(): string[] {
  const rows: string[] = [];
  for (let i = 1; i <= 30; i++) {
    rows.push(`Row ${i}`);
  }
  return rows;
}

/**
 * [EN] The page of CYLKeyboardTabBar.test (router `testability/pages/KeyboardTabBarFixture`): a search field at the bottom of the page, touching the tab
 *      bar, with a scrolling list above it. AppStorage keys: `cylTestKeyboardStyle` picks the bar (`classic`, `glass`, `flat`; under the last two the page
 *      reaches under the bar and keeps the reported inset free itself, so the field ends at the bar's top in all of them), `cylTestKeyboardFieldTop` puts
 *      the field at the top of the page, `cylTestKeyboardHidden` is `tabBarHidden`, `cylTestKeyboardShowsBar` and
 *      `cylTestKeyboardShowsField` (both true by default) take the whole controller and the field away, and `cylTestKeyboardSelected` gets the selected index.
 * [CN] CYLKeyboardTabBar.test 的页面（路由 `testability/pages/KeyboardTabBarFixture`）：搜索框位于页面底部、紧贴 TabBar，其上是可滚动列表。AppStorage 键：
 *      `cylTestKeyboardStyle` 选择 TabBar（`classic`、`glass`、`flat`；后两者页面延伸到 TabBar 下方，由页面自己留出报告的内边距，因此各样式下搜索框都止于 TabBar 顶部），
 *      `cylTestKeyboardFieldTop` 把搜索框放到页面顶部，`cylTestKeyboardHidden` 即 `tabBarHidden`，`cylTestKeyboardShowsBar` 与
 *      `cylTestKeyboardShowsField`（均默认为 true）用于移除整个控制器与搜索框，`cylTestKeyboardSelected` 得到选中索引。
 */
@Entry
@Component
struct KeyboardTabBarFixture {
  @State @Watch('cylReportSelected') selectedIndex: number = 0;
  @State bottomInset: number = 0;
  @StorageProp('cylTestKeyboardStyle') barStyle: string = 'classic';
  @StorageProp('cylTestKeyboardFieldTop') fieldTop: boolean = false;
  @StorageProp('cylTestKeyboardHidden') barHidden: boolean = false;
  @StorageProp('cylTestKeyboardShowsBar') showsBar: boolean = true;
  @StorageProp('cylTestKeyboardShowsField') showsField: boolean = true;
  private rows: string[] = cylKeyboardRows();

  aboutToAppear(): void {
    this.cylReportSelected();
  }

  cylReportSelected(): void {
    AppStorage.setOrCreate<number>('cylTestKeyboardSelected', this.selectedIndex);
  }

  cylStyleType(): CYLTabBarStyleType {
    return this.barStyle === 'glass' ? CYLTabBarStyleType.LiquidGlass : (this.barStyle === 'flat' ? CYLTabBarStyleType.FlatDesign : CYLTabBarStyleType.Default);
  }

  @Builder
  field() {
    // [EN] No margin: Search has 8 vp above and below by default. [CN] 不留外边距：Search 默认上下各有 8 vp。
    Search({ placeholder: 'Search' })
      .width('100%')
      .height(40)
      .margin(0)
      .backgroundColor(CYL_KEYBOARD_FIELD_COLOR)
      .id('cyl-test-keyboard-field')
  }

  @Builder
  page() {
    Column() {
      if (this.showsField && this.fieldTop) {
        this.field()
      }
      List() {
        ForEach(this.rows, (row: string) => {
          ListItem() {
            Text(row)
              .fontSize(16)
              .width('100%')
              .height(48)
              .padding({ left: 16 })
          }
        }, (row: string) => row)
      }
      .width('100%')
      .layoutWeight(1)
      if (this.showsField && !this.fieldTop) {
        this.field()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ bottom: this.bottomInset })
    .linearGradient({ angle: 180, colors: [['#A6FFE8', 0], ['#B8B8C9', 1]] })
  }

  build() {
    Column() {
      if (this.showsBar) {
        CYLTabBarController({
          tabBarStyleType: this.cylStyleType(),
          tabBarItemsAttributes: CYL_KEYBOARD_TABS,
          selectedIndex: $selectedIndex,
          tabBarHidden: this.barHidden,
          tabBarBackgroundColor: CYL_KEYBOARD_BAR_COLOR,
          barTintColor: CYL_KEYBOARD_BAR_COLOR,
          tintColor: '#FFFFFF',
          unselectedColor: '#000000',
          onBottomOverlayInsetChange: (inset: number) => {
            this.bottomInset = inset;
          },
          pageBuilder: (index: number, identifier: string) => {
            this.page()
          },
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
