import { CYLAnimatedItemAnimationContext, CYLAnimatedItemEngines, CYLAnimatedItemView, CYLBadge, CYLBadgeView, CYLTabBarController,
  CYLTabBarItemAttributes, CYLTabBarStyleType } from 'cyl-tab-bar-controller';
import { CYLAnimatedItemAlignment, CYLAnimatedItemAxis } from 'cyl-animated-item';

/** [EN] Two tabs of CYLPlusButtonTitleBadgeAnchor.test; the second title is longer than its slot. [CN] 该测试的两个 Tab；第二个标题超出槽位宽度。 */
const CYL_TEST_PLUS_TABS: CYLTabBarItemAttributes[] = [
  { title: 'Home', image: $r('app.media.startIcon'), identifier: 'cylTestHome' },
  { title: '收藏夹与历史浏览记录', image: $r('app.media.startIcon'), identifier: 'cylTestLong' },
];

/**
 * [EN] The Liquid Glass tabs of CYLTabSlotWidths.test, the second with a short or a long title; with `rtlBar` (the right to left case)
 *      four tabs, so the plus slot is in the middle of five slots.
 * [CN] 该测试的液态玻璃 Tab，第二个标题可短可长；`rtlBar`（从右到左用例）时为四个 Tab，加号槽位位于五个槽位的中间。
 */
function cylTestSlotTabs(longTitle: boolean, rtlBar: boolean): CYLTabBarItemAttributes[] {
  const tabs: CYLTabBarItemAttributes[] = [
    { title: 'Home', image: $r('app.media.startIcon'), identifier: 'cylTestSlotHome' },
    { title: longTitle ? '场景二：搜索分类历史' : 'Me', image: $r('app.media.startIcon'), identifier: 'cylTestSlotOther' },
  ];
  if (rtlBar) {
    tabs.push({ title: 'Cart', image: $r('app.media.startIcon'), identifier: 'cylTestSlotC' });
    tabs.push({ title: 'Chat', image: $r('app.media.startIcon'), identifier: 'cylTestSlotD' });
  }
  return tabs;
}

/**
 * [EN] One item of the system tab bar whose height CYLTabBarHeight.test measures (it fills the bar's height).
 * [CN] CYLTabBarHeight.test 测量其高度的系统 TabBar 的一项（填满 TabBar 的高度）。
 */
@Builder
function cylSystemTabBarItem(index: number) {
  Column() {
    Text(`${index}`)
  }
  .height('100%')
  .width('100%')
  .id(`cyl-test-system-bar-item-${index}`)
}

/**
 * [EN] The x86_64 fallback page (cylanimateditem/README.md, "x86_64 emulator"): a Rive item and a Lottie item with a still
 *      image. Their animation builder draws only a marker (id `cyl-test-engine-<type>`), never a real engine, so the UI test
 *      sees whether the component would create an engine view: on a device without arm64-v8a the Rive item must not (it
 *      shows its still image), the Lottie item must.
 * [CN] x86_64 回退页面：一个 Rive 条目与一个 Lottie 条目，都带静态图片。它们的动画 builder 只绘制一个标记（id `cyl-test-engine-<类型>`），
 *      不创建真正的引擎，UI 测试据此判断组件是否会创建引擎视图：在没有 arm64-v8a 的设备上 Rive 条目不得创建（显示静态图片），Lottie 条目必须创建。
 */
@Entry
@Component
struct Index {
  @State selectedIndex: number = 0;
  private plusBadge: CYLBadge = new CYLBadge();
  @State private anchorBadge: CYLBadge = new CYLBadge();
  @StorageProp('cylTestAnchorWidth') anchorWidth: number = 60;
  @State slotSelectedIndex: number = 1;
  @StorageProp('cylTestLongSlotTitle') longSlotTitle: boolean = false;
  @StorageProp('cylTestRtlBar') rtlBar: boolean = false;
  @StorageProp('cylTestLeadingProbe') leadingProbe: boolean = false;

  aboutToAppear(): void {
    this.plusBadge.showBadgeValue('7');
    this.anchorBadge.showBadgeValue('9');
    CYLAnimatedItemEngines.register('Rive');
    CYLAnimatedItemEngines.register('Lottie');
    // [EN] The x86_64 debug engine kit marker is a rawfile of the app module (entry), not of this test module.
    // [CN] x86_64 调试引擎包的标记是 App 模块（entry）的 rawfile，而不是本测试模块的。
    try {
      CYLAnimatedItemEngines.loadX86_64DebugEngines(this.getUIContext().getHostContext()?.createModuleContext('entry'));
    } catch (e) {
      // [EN] No entry module context: the kit stays off. [CN] 没有 entry 模块 context：调试引擎包保持关闭。
    }
  }

  @Builder
  marker(type: string, context: CYLAnimatedItemAnimationContext) {
    Text(type)
      .id(`cyl-test-engine-${type}`)
      .onAppear(() => context.onLoaded())
  }

  build() {
    Column({ space: 8 }) {
      CYLAnimatedItemView({
        isBare: true,
        image: $r('app.media.startIcon'),
        animationUrl: 'rive/cyl_test.riv',
        iconSize: 48,
        isItemSelected: true,
        animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
          this.marker('Rive', context)
        },
      })
        .id('cyl-test-rive-item')
      CYLAnimatedItemView({
        isBare: true,
        image: $r('app.media.startIcon'),
        animationUrl: 'lottie/cyl_test.json',
        iconSize: 48,
        isItemSelected: true,
        animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
          this.marker('Lottie', context)
        },
      })
        .id('cyl-test-lottie-item')
      // [EN] A title-only item with a badge, for CYLAnimatedItemBadgeAnchor.test: no icon, so the badge is on the title.
      // [CN] 只有标题、带角标的条目，用于 CYLAnimatedItemBadgeAnchor.test：没有图标，角标位于标题上。
      // [EN] The box is what the pixel test snapshots: the title is centred in it and the badge stays inside it.
      // [CN] 像素测试对该容器截图：标题在其中居中，角标不超出容器。
      Column() {
        CYLAnimatedItemView({ itemTitle: 'Inbox', badgeValue: '7' })
          .id('cyl-test-title-badge-item')
      }
      .padding(16)
      .id('cyl-test-title-badge-box')
      // [EN] A badge on an anchor whose width changes after it was created, for CYLBadgeAnchorWidth.test. [CN] 创建后锚点宽度改变的角标。
      Stack() {
        Text('Anchor')
        CYLBadgeView({ badge: this.anchorBadge, anchorWidth: this.anchorWidth })
      }
      .alignContent(Alignment.TopStart)
      .width(80)
      .height(24)
      // [EN] A narrow tab bar with a title-only plus button, for CYLPlusButtonTitleBadgeAnchor.test. [CN] 窄 TabBar 与只有标题的加号按钮。
      Column() {
        CYLTabBarController({
          tabBarItemsAttributes: CYL_TEST_PLUS_TABS,
          plusButton: { title: 'Publish', identifier: 'cylTestPlus' },
          plusButtonBadge: this.plusBadge,
          selectedIndex: $selectedIndex,
        })
      }
      .width(200)
      .height(96)
      .id('cyl-test-plus-bar')
      // [EN] A Liquid Glass bar for CYLTabSlotWidths.test. [CN] 用于 CYLTabSlotWidths.test 的液态玻璃 TabBar。
      if (!this.rtlBar) {
        Column() {
          CYLTabBarController({
            tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
            tabBarItemsAttributes: cylTestSlotTabs(this.longSlotTitle, false),
            plusButton: { title: 'Add', identifier: 'cylTestSlotPlus' },
            // [EN] An icon wider than the 44 vp touch floor: its slot keeps room for it. [CN] 宽于 44 vp 下限的图标：槽位为其保留空间。
            imageSize: 66,
            selectedIndex: $slotSelectedIndex,
          })
        }
        .width(280)
        .height(90)
      } else {
        // [EN] CYLTabSlotWidths.test, right to left cases: a separate bar (the tab count of a bar does not change while it lives), four tabs and the plus button in the middle (it
        //      is mirrored when the case sets an Arabic app language). It replaces the bar above, so the ids `cyl-glass-lens` and `cyl-tab-*` stay unique.
        // [CN] CYLTabSlotWidths.test 的从右到左用例：另一个 TabBar（TabBar 存续期间 Tab 数量不变），四个 Tab，加号按钮居中（用例把应用语言设为阿拉伯语时它会镜像）。
        //      它取代上面的 TabBar，因此 id `cyl-glass-lens` 与 `cyl-tab-*` 保持唯一。
        Column() {
          CYLTabBarController({
            tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
            tabBarItemsAttributes: cylTestSlotTabs(false, true),
            plusButton: { title: 'Add', identifier: 'cylTestSlotPlus' },
            imageSize: 66,
            selectedIndex: $slotSelectedIndex,
          })
        }
        .width(280)
        .height(90)
      }
      // [EN] A system tab bar (ArkUI Tabs, bottom bar, default barHeight) for the default height test.
      // [CN] 系统 TabBar（ArkUI Tabs，底部 TabBar，默认 barHeight），用于默认高度测试。
      Tabs({ barPosition: BarPosition.End }) {
        TabContent() { Text('a') }.tabBar(cylSystemTabBarItem(0))
        TabContent() { Text('b') }.tabBar(cylSystemTabBarItem(1))
      }
      .height(240)
      .width('100%')
      // [EN] The left to right guard of CYLTabSlotWidths.test (shown only while that case runs): a Leading item, whose icon group must sit at the item's left edge. [CN] CYLTabSlotWidths.test 的从左到右守卫（仅在该用例运行时显示）：一个 Leading 条目，其图标组必须在条目左边缘。
      if (this.leadingProbe) {
        CYLAnimatedItemView({
          itemId: 'cyl-test-leading', itemTitle: 'Leading', image: $r('app.media.startIcon'), iconSize: 28, axis: CYLAnimatedItemAxis.Vertical,
          alignment: CYLAnimatedItemAlignment.Leading,
        }).width(260).height(90).id('cyl-test-leading')
      }
    }
    .padding({ left: 40, right: 40, top: 32 })
  }
}
