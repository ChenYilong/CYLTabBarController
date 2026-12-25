import { CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarMinimizeBehavior, CYLTabBarStyleType, cyl_reportScroll } from 'cyl-tab-bar-controller';

/** [EN] Two tabs: a page with a Scroll and one with a List. Plain English titles and ids, no localized text. [CN] 两个 Tab：一个为 Scroll 页面，一个为 List 页面。标题与 id 为英文，不使用本地化文字。 */
const CYL_SH_TABS: CYLTabBarItemAttributes[] = [
  { title: 'Scroll', image: $r('app.media.startIcon'), identifier: 'cylShScroll' },
  { title: 'List', image: $r('app.media.startIcon'), identifier: 'cylShList' },
];

/** [EN] The content of a page is cut into this many rows. [CN] 页面内容分成的行数。 */
const CYL_SH_ROWS: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

/**
 * [EN] The page of a tab (`cyl-sh-scroll` or `cyl-sh-list`): its content is `extra` vp higher than the part of the page that is visible while the bar is shown, and it reports its scrolling to the bar. The edge
 *      effects are the defaults: none for the Scroll, a rubber band for the List.
 * [CN] Tab 的页面（`cyl-sh-scroll` 或 `cyl-sh-list`）：内容比 TabBar 显示时页面的可见部分高 `extra` vp，并向 TabBar 报告滚动。边缘效果为默认值：Scroll 没有，List 有回弹。
 */
@Component
struct CYLScrollHidePage {
  extra: number = 0;
  list: boolean = false;
  // [EN] AppStorage `cylTestShFling`: each change flings the List down by code, without a finger. [CN] AppStorage `cylTestShFling`：每次改变都由代码使 List 向下惯性滚动，没有手指。
  @StorageProp('cylTestShFling') @Watch('cylFling') flings: number = 0;
  private scroller: Scroller = new Scroller();
  // [EN] The edge the List is at: -1 the start, 1 the end, 0 between them. [CN] List 所在的边缘：-1 起始，1 末尾，0 两者之间。
  private edge: number = -1;
  // [EN] The smallest height the page had: the one with the bar shown. [CN] 页面出现过的最小高度：即 TabBar 显示时的高度。
  @State visibleHeight: number = 0;

  private cylMeasure(area: Area): void {
    const height: number = Number(area.height);
    if (height > 0 && (this.visibleHeight === 0 || height < this.visibleHeight)) {
      this.visibleHeight = height;
    }
  }

  cylFling(): void {
    if (this.list) {
      this.scroller.fling(-6000);
    }
  }

  // [EN] Reports a scroll of the List, with the second argument of `cyl_reportScroll` (as its comment shows) only while AppStorage `cylTestShEdge` is true. `cylTestShBack` keeps the longest step (vp, below 0) of a
  //      way back from beyond the end. [CN] 报告 List 的滚动，仅当 AppStorage `cylTestShEdge` 为 true 时传入 `cyl_reportScroll` 的第二个参数（写法与其注释相同）。`cylTestShBack` 保存从末尾之外返回时最长的一步（vp，小于 0）。
  private cylReport(offset: number): void {
    const edge: number = this.scroller.currentOffset().yOffset <= 0 ? -1 : (this.scroller.isAtEnd() ? 1 : 0);
    const isPastEdge: boolean = edge !== 0 && (edge === this.edge || offset * edge < 0);
    this.edge = edge;
    if (isPastEdge && edge === 1) {
      AppStorage.setOrCreate<number>('cylTestShBack', Math.min(AppStorage.get<number>('cylTestShBack') ?? 0, offset));
    }
    if (AppStorage.get<boolean>('cylTestShEdge') === true) {
      cyl_reportScroll(offset, isPastEdge);
    } else {
      cyl_reportScroll(offset);
    }
  }

  @Builder
  cylRow(row: number) {
    Text(`row ${row}`)
      .width('100%')
      .height((this.visibleHeight + this.extra) / CYL_SH_ROWS.length)
      .backgroundColor(row % 2 === 0 ? '#FFE9D6' : '#D6EBFF')
  }

  build() {
    Column() {
      if (this.list) {
        List({ scroller: this.scroller }) {
          ForEach(CYL_SH_ROWS, (row: number) => {
            ListItem() {
              this.cylRow(row)
            }
          }, (row: number) => `${row}`)
        }
        .width('100%')
        .height('100%')
        .onDidScroll((offset: number) => this.cylReport(offset))
        .id('cyl-sh-list')
      } else {
        Scroll() {
          Column() {
            ForEach(CYL_SH_ROWS, (row: number) => {
              this.cylRow(row)
            }, (row: number) => `${row}`)
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .align(Alignment.Top)
        .onDidScroll((x: number, y: number) => cyl_reportScroll(y))
        .id('cyl-sh-scroll')
      }
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_old: Area, area: Area) => this.cylMeasure(area))
  }
}

/**
 * [EN] The page `CYLScrollHidePages.test` opens in the test ability's window (router `testability/pages/ScrollHidePages`): a bar with `hidesTabBarOnScroll` over pages whose content is AppStorage `cylTestShExtra` vp
 *      higher than their visible part. The readout `cyl-sh-state` shows what `tabBarVisibilityDidChange` said last and how often it ran, `cyl-sh-style` switches between FlatDesign and Liquid Glass, and `cyl-sh-reset`
 *      starts a new controller with FlatDesign, or with Liquid Glass when AppStorage `cylTestShGlass` is true. While AppStorage `cylTestShUp` is true, `tabBarMinimizeBehavior` OnScrollUp takes the place of `hidesTabBarOnScroll`.
 * [CN] `CYLScrollHidePages.test` 在测试 Ability 的窗口中打开的页面（路由 `testability/pages/ScrollHidePages`）：TabBar 开启 `hidesTabBarOnScroll`，页面内容比可见部分高 AppStorage `cylTestShExtra` vp。
 *      读数标签 `cyl-sh-state` 显示 `tabBarVisibilityDidChange` 最后一次的值与调用次数，`cyl-sh-style` 在 FlatDesign 与液态玻璃之间切换，`cyl-sh-reset` 以 FlatDesign 启动新的控制器，AppStorage `cylTestShGlass` 为 true 时则为液态玻璃。AppStorage `cylTestShUp` 为 true 时，以 `tabBarMinimizeBehavior` OnScrollUp 代替 `hidesTabBarOnScroll`。
 */
@Entry
@Component
struct ScrollHidePagesFixture {
  @State selectedIndex: number = 0;
  @State glass: boolean = false;
  @State up: boolean = false;
  @State shown: boolean = true;
  @State changes: number = 0;
  @State generation: number = 0;

  @Builder
  page(index: number) {
    CYLScrollHidePage({ extra: AppStorage.get<number>('cylTestShExtra') ?? 0, list: index === 1 })
  }

  build() {
    Column() {
      Text(`shown ${this.shown ? 1 : 0}; changes ${this.changes}; glass ${this.glass ? 1 : 0}`)
        .fontSize(11)
        .id('cyl-sh-state')
      Row({ space: 8 }) {
        Button('style')
          .id('cyl-sh-style')
          .onClick(() => {
            this.glass = !this.glass;
          })
        Button('reset')
          .id('cyl-sh-reset')
          .onClick(() => {
            this.selectedIndex = 0;
            this.glass = AppStorage.get<boolean>('cylTestShGlass') === true;
            this.up = AppStorage.get<boolean>('cylTestShUp') === true;
            this.shown = true;
            this.changes = 0;
            this.generation += 1;
          })
      }
      // [EN] Each reset builds a new controller, so no page of an earlier case stays loaded. [CN] 每次重置都会创建新的控制器，前一个用例的页面不会保留。
      ForEach([this.generation], (generation: number) => {
        CYLTabBarController({
          tabBarItemsAttributes: CYL_SH_TABS,
          tabBarStyleType: this.glass ? CYLTabBarStyleType.LiquidGlass : CYLTabBarStyleType.FlatDesign,
          hidesTabBarOnScroll: !this.up,
          tabBarMinimizeBehavior: this.up ? CYLTabBarMinimizeBehavior.OnScrollUp : CYLTabBarMinimizeBehavior.Never,
          selectedIndex: $selectedIndex,
          tabBarVisibilityDidChange: (visible: boolean): void => {
            this.shown = visible;
            this.changes += 1;
          },
          pageBuilder: (index: number, identifier: string) => {
            this.page(index)
          },
        })
          .layoutWeight(1)
      }, (generation: number) => `cyl-sh-generation-${generation}`)
    }
    .width('100%')
    .height('100%')
  }
}
