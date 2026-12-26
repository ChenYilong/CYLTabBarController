import {
  CYLTabBarController, CYLTabBarItemAttributes, CYLPlusButton, CYLTabBarStyleType, CYLTabCardItem, CYLTabCardItemKind,
  cyl_resetTabOrder, CYLLocalizedString, cyl_localizationKey, CYLBadge, CYLTabBarMinimizeBehavior, cyl_reportScroll,
  cyl_reportScrollStarted, cyl_reportScrollStopped
} from 'cyl-tab-bar-controller';
import { LengthMetrics } from '@kit.ArkUI';

const SYMMETRY_TITLES: string[] = [cyl_localizationKey('首页'), cyl_localizationKey('同城'), cyl_localizationKey('消息'),
  cyl_localizationKey('我的')];
const SYMMETRY_IMAGES: Resource[] = [$r('app.media.home_normal'), $r('app.media.message_normal'),
  $r('app.media.fishpond_normal'), $r('app.media.account_normal')];
const SYMMETRY_SELECTED: Resource[] = [$r('app.media.home_highlight'), $r('app.media.message_highlight'),
  $r('app.media.fishpond_highlight'), $r('app.media.account_highlight')];
const SYMMETRY_INDEXES: string[] = [cyl_localizationKey('None'), cyl_localizationKey('First'), cyl_localizationKey('Middle'),
  cyl_localizationKey('Last')];
// [EN] System comes last, so the first three styles keep their steps (the ohosTest clicks them); on HarmonyOS System draws as Classic.
// [CN] System 放在最后，前三种样式的步数不变（ohosTest 按步数点击）；在鸿蒙上 System 与 Classic 外观相同。
const SYMMETRY_STYLES: string[] = [cyl_localizationKey('Classic'), cyl_localizationKey('Flat Design'),
  cyl_localizationKey('Liquid Glass'), cyl_localizationKey('System')];

/**
 * [EN] The symmetric PlusButton, the long-press card and the More sheet (docs/PlusButton-Symmetry.md, Tab-Card.md,
 *      More-Sheet.md), as the Android page "keepsTabBarItemsSymmetric": choose the tab count, the requested PlusButton index, the
 *      switch, the PlusButton's page, the bar style and whether the bar minimizes on scroll. A long press opens the card; a tap on "More" opens the sheet.
 *      Shown by pages/PlusSymmetry and by the ohosTest fixture page. The event line is a raw readout (callback name and identifiers) for the tests.
 * [CN] 对称 PlusButton、长按卡片与「更多」面板，对应 Android 的 "keepsTabBarItemsSymmetric" 页面：选择 Tab 个数、请求的 PlusButton
 *      下标、开关、PlusButton 页面、样式与滚动时是否缩小。长按打开卡片，点击「更多」打开面板。由 pages/PlusSymmetry 与 ohosTest 的夹具页面显示。事件行是供测试读取的原始记录（回调名与标识）。
 */
@Component
export struct PlusSymmetryContent {
  /** [EN] The key of this page's saved order; '' saves nothing. [CN] 本页保存顺序的 key；'' 不保存。 */
  storageKey: string = 'cyl.tabOrder.symmetryDemo';
  /** [EN] The first tab gets a long title (the centering test). [CN] 第一个 Tab 使用长标题（居中测试）。 */
  @Prop @Watch('rebuild') longTitle: boolean = false;
  /** [EN] The controller's moreSheetReorderingEnabled (the tests). [CN] 控制器的 moreSheetReorderingEnabled（测试用）。 */
  reordering: boolean = true;
  /** [EN] The fourth tab gets a new title and the fifth is disabled, without a new controller (the tests). [CN] 第四个 Tab 换标题、第五个禁用，不重建控制器（测试用）。 */
  @Prop live: boolean = false;
  probe: boolean = false;
  /** [EN] The controller's swipeToSwitchTabEnabled, and the tabs that are disabled (the tests). [CN] 控制器的 swipeToSwitchTabEnabled 与禁用的 Tab（测试用）。 */
  swipes: boolean = false;
  disabledTabs: number[] = [];
  /** [EN] The controller's hidesTabBarOnScroll (the tests). [CN] 控制器的 hidesTabBarOnScroll（测试用）。 */
  hides: boolean = false;
  /** [EN] sym-2 and sym-4 need a login, which drops sym-1 and completes in the same task (the tests). [CN] sym-2 与 sym-4 需要登录；登录移除 sym-1 并在同一任务中完成（测试用）。 */
  login: boolean = false;
  @State private signedIn: boolean = false;
  /** [EN] Whether the bar minimizes when the page scrolls down (E5: the Liquid Glass capsule folds into a ball); the pages scroll only then. [CN] 页面向下滚动时 TabBar 是否缩小（E5：液态玻璃胶囊收成球）；只有此时页面才可滚动。 */
  @State private minimizes: boolean = false;
  @State private chosenAt: string = '-';
  /** [EN] The tabs' badges; the controller adds the missing ones (the tests). [CN] 各 Tab 的角标；缺少的由控制器补齐（测试用）。 */
  badges: CYLBadge[] = [];
  @State tabs: number = 5;
  @State requested: number = 0;
  @State symmetric: boolean = true;
  @State plusPage: boolean = true;
  @State style: number = 0;
  @State selectedIndex: number = 0;
  @State event: string = '-';
  // [EN] Whether the card or the sheet was still up when the event came. [CN] 事件发生时卡片或面板是否仍在。
  @State overlayState: string = '-';
  // [EN] How often didReorderTabs came, and the last order. [CN] didReorderTabs 的回调次数与最后的顺序。
  @State private reorders: string = '0';
  private reorderCount: number = 0;
  // [EN] Whether the card was still up when a row's action ran. [CN] 行操作执行时卡片是否仍在。
  @State private atAction: string = '-';
  @State private generation: number = 0;

  private items(): CYLTabBarItemAttributes[] {
    const items: CYLTabBarItemAttributes[] = [];
    for (let i = 0; i < this.tabs; i++) {
      if (this.signedIn && i === 1) {
        continue;
      }
      items.push({
        title: this.live && i === 3 ? 'changed' : `${CYLLocalizedString(SYMMETRY_TITLES[i % 4])} ${i + 1}${this.longTitle && i === 0 ? ' — — — —' : ''}`, image: SYMMETRY_IMAGES[i % 4], selectedImage: SYMMETRY_SELECTED[i % 4],
        identifier: `sym-${i}`, enabled: !(this.live && i === 4) && this.disabledTabs.indexOf(i) < 0,
      });
    }
    return items;
  }

  private plus(): CYLPlusButton {
    const indexes: (number | undefined)[] = [undefined, 0, Math.floor(this.tabs / 2), this.tabs];
    return {
      image: $r('app.media.post_normal'), selectedImage: $r('app.media.post_highlight'), title: CYLLocalizedString('New item'), centerYOffset: -14,
      imageSize: 52, alignsTitle: true, identifier: 'plus', selectable: this.plusPage, index: indexes[this.requested],
      keepsItemsSymmetric: this.symmetric,
    };
  }

  /**
   * [EN] The record of an event, read a moment later: a state change is drawn with the next frame, so the layer that has just
   *      closed is still in the tree. 50 ms is less than the close of the card or sheet.
   * [CN] 记录一个事件，稍后读取：状态变化在下一帧绘制，刚关闭的图层此刻仍在树中。50 ms 短于卡片或面板的关闭时间。
   */
  private report(event: string): void {
    setTimeout(() => {
      this.overlayState = this.onScreen('cyl.tabCard') || this.onScreen('cyl.moreSheet') ? 'up' : 'gone';
      this.event = event;
    }, 50);
  }

  private onScreen(id: string): boolean {
    try {
      return this.getUIContext().getComponentUtils().getRectangleById(id).size.width > 0;
    } catch (e) {
      return false;
    }
  }

  /** [EN] The rows of docs/Tab-Card.md's demo; none from the fourth tab on. [CN] docs/Tab-Card.md 演示的各行；第四个 Tab 起没有行。 */
  private rows(index: number): CYLTabCardItem[] {
    const row = (identifier: string, title: string, image?: Resource, dot: boolean = false): CYLTabCardItem => {
      const item = new CYLTabCardItem(identifier, title);
      item.image = image;
      item.showsUnreadDot = dot;
      item.action = (chosen: CYLTabCardItem) => {
        this.atAction = this.onScreen('cyl.tabCard') ? 'up' : 'gone';
        this.report(`action ${chosen.identifier}`);
      };
      return item;
    };
    const create = row('create', CYLLocalizedString('New item'));
    create.kind = CYLTabCardItemKind.Create;
    if (index === -1) {
      return [row('row1', CYLLocalizedString('Row %@', 1), SYMMETRY_IMAGES[0]), create];
    }
    if (index === 0) {
      return [row('row1', CYLLocalizedString('Row %@', 1), SYMMETRY_IMAGES[0])];
    }
    if (index === 1) {
      return [row('row1', CYLLocalizedString('Row %@', 1), SYMMETRY_IMAGES[0], true),
        row('row2', CYLLocalizedString('Row %@', 2), SYMMETRY_IMAGES[1])];
    }
    if (index === 2) {
      return [row('row1', CYLLocalizedString('Row %@', 1), SYMMETRY_IMAGES[0]), row('row2', CYLLocalizedString('Row %@', 2)),
        row('row3', CYLLocalizedString('Row %@', 3), SYMMETRY_IMAGES[2], true),
        row('row4', CYLLocalizedString('Row %@', 4), SYMMETRY_IMAGES[3]), create];
    }
    return [];
  }

  private rebuild(): void {
    this.selectedIndex = 0;
    this.signedIn = false;
    this.chosenAt = '-';
    this.event = '-';
    this.overlayState = '-';
    this.reorderCount = 0;
    this.reorders = '0';
    this.atAction = '-';
    this.generation += 1;
  }

  /** [EN] The rows of the scrolling page: digits only, so no text needs a translation. [CN] 可滚动页面的行：只有数字，因此没有需要翻译的文字。 */
  private scrollRows(): number[] {
    const rows: number[] = [];
    for (let i = 0; i < 40; i++) {
      rows.push(i);
    }
    return rows;
  }

  @Builder
  page(index: number, identifier: string) {
    if (this.minimizes) {
      // [EN] Minimizing needs a scroll: the list reports it as Index.ets does (cyl_reportScroll, then the scroll start and stop). [CN] 缩小需要滚动：列表像 Index.ets 那样报告滚动（cyl_reportScroll，然后是滚动开始与停止）。
      List() {
        ListItem() {
          Text(identifier).fontSize(16).fontColor($r('app.color.cyl_label')).id(`symmetry-page-${identifier}`)
        }
        ForEach(this.scrollRows(), (row: number) => {
          ListItem() {
            Text(`${row + 1}`).fontSize(13).fontColor($r('app.color.cyl_label'))
          }
        }, (row: number) => `${row}`)
      }
      .width('100%')
      .height('100%')
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
      .onScrollStart(() => cyl_reportScrollStarted())
      .onScrollStop(() => cyl_reportScrollStopped())
    } else {
      Column() {
        Text(identifier).fontSize(16).fontColor($r('app.color.cyl_label')).id(`symmetry-page-${identifier}`)
        // [EN] For the device cases: something in the page that can hold the keyboard focus. [CN] 供设备用例使用：页面内可持有键盘焦点的控件。
        if (this.probe) {
          Button('F').height(24).id('symmetry-focus')
        }
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
  }

  @Builder
  control(text: string, identifier: string, spoken: string, action: () => void) {
    Button(text)
      .fontSize(13)
      .height(32)
      .accessibilityText(spoken)
      .id(identifier)
      .onClick(() => action())
  }

  build() {
    Column() {
      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
        this.control('−', 'symmetry-tabs-minus', CYLLocalizedString('Remove a tab'), () => {
          if (this.tabs > 0) {
            this.tabs -= 1;
            this.rebuild();
          }
        })
        this.control('+', 'symmetry-tabs-plus', CYLLocalizedString('Add a tab'), () => {
          if (this.tabs < 8) {
            this.tabs += 1;
            this.rebuild();
          }
        })
        Button(CYLLocalizedString('Index: %@', CYLLocalizedString(SYMMETRY_INDEXES[this.requested]))).fontSize(13).height(32).id('symmetry-index').onClick(() => {
          this.requested = (this.requested + 1) % SYMMETRY_INDEXES.length;
          this.rebuild();
        })
        Button(CYLLocalizedString('Symmetric: %@', this.symmetric ? CYLLocalizedString('on') : CYLLocalizedString('off'))).fontSize(13).height(32).id('symmetry-switch').onClick(() => {
          this.symmetric = !this.symmetric;
          this.rebuild();
        })
        Button(CYLLocalizedString('PlusButton page: %@', this.plusPage ? CYLLocalizedString('on') : CYLLocalizedString('off'))).fontSize(13).height(32).id('symmetry-page').onClick(() => {
          this.plusPage = !this.plusPage;
          this.rebuild();
        })
        Button(CYLLocalizedString('Style: %@', CYLLocalizedString(SYMMETRY_STYLES[this.style]))).fontSize(13).height(32).id('symmetry-style').onClick(() => {
          this.style = (this.style + 1) % SYMMETRY_STYLES.length;
          this.rebuild();
        })
        Button(`${CYLLocalizedString('滚动时缩小 / 隐藏 TabBar（issue #13）')}: ${CYLLocalizedString(this.minimizes ? CYLLocalizedString('on') : CYLLocalizedString('off'))}`).fontSize(13).height(32).id('symmetry-minimize').onClick(() => {
          this.minimizes = !this.minimizes;
          this.rebuild();
        })
        this.control(CYLLocalizedString('还原顺序'), 'symmetry-restore', CYLLocalizedString('还原顺序'), () => cyl_resetTabOrder(this.storageKey))
        this.control(CYLLocalizedString('Start over'), 'symmetry-reset', CYLLocalizedString('Start over'), () => {
          this.tabs = 5;
          this.requested = 0;
          this.symmetric = true;
          this.plusPage = true;
          this.style = 0;
          this.minimizes = false;
          this.rebuild();
        })
      }
      .padding(8)

      Text(CYLLocalizedString('Tabs: %@', this.tabs)).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-summary')
      Text(this.event).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-event')
      Text(this.overlayState).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-overlay')
      Text(this.reorders).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-reorders')
      Text(this.atAction).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-at-action')
      if (this.login) {
        Text(this.chosenAt).fontSize(13).fontColor($r('app.color.cyl_label')).id('symmetry-chosen-at')
      }

      Column() {
        // [EN] A new controller for every setting, as the Android page. [CN] 每次设置变化都新建控制器，与 Android 页面相同。
        ForEach([this.generation], () => {
          CYLTabBarController({
            tabBarStyleType: [CYLTabBarStyleType.Default, CYLTabBarStyleType.FlatDesign, CYLTabBarStyleType.LiquidGlass, CYLTabBarStyleType.System][this.style],
            tabBarItemsAttributes: this.items(),
            plusButton: this.plus(),
            selectedIndex: $selectedIndex,
            tabOrderStorageKey: this.storageKey,
            moreSheetReorderingEnabled: this.reordering,
            swipeToSwitchTabEnabled: this.swipes,
            hidesTabBarOnScroll: this.hides,
            tabBarMinimizeBehavior: this.minimizes ? CYLTabBarMinimizeBehavior.OnScrollDown : CYLTabBarMinimizeBehavior.Never,
            badges: this.badges,
            loginRequiredTabBarItemIdentifiers: this.login ? ['sym-2', 'sym-4'] : [],
            loggedIn: !this.login || this.signedIn,
            presentLogin: (index: number, identifier: string, completion: (loggedIn: boolean) => void) => {
              this.signedIn = true;
              completion(true);
            },
            didSelect: (index: number, identifier: string) => {
              this.chosenAt = `${index}`;
              this.report(`didSelect ${identifier}`);
            },
            didReorderTabs: (identifiers: string[]) => {
              this.reorderCount += 1;
              this.reorders = `${this.reorderCount} ${identifiers.join(' ')}`;
            },
            itemsForLongPress: (index: number, identifier: string) => this.rows(index),
            pageBuilder: (index: number, identifier: string) => {
              this.page(index, identifier)
            },
          })
        }, (generation: number) => `symmetry-${generation}`)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }
}
