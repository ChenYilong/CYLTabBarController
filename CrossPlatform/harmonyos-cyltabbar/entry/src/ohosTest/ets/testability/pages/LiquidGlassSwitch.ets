import { CYLBadge, CYLBadgeAnimationType, CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType, CYLTabBarMinimizeBehavior, CYLTabButtonAnimation,
  CYLTabButtonView, cyl_reportScroll, cyl_selectTabBarItemWithIdentifier } from 'cyl-tab-bar-controller';

/**
 * [EN] The icon of the tabs, the image of the plus button and the cover, as small PNG data: `$r('app.media.startIcon')` does not load in the window of the test ability, and a cover whose image does not load has no size.
 * [CN] Tab 的图标、加号按钮的图片与封面图，均为内嵌的小 PNG：`$r('app.media.startIcon')` 在测试 Ability 的窗口中加载不到，而图片加载失败的封面图没有尺寸。
 */
const CYL_SW_ICON: string = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABgAAAAYAQMAAADaua+7AAAABlBMVEUAAAA8PDzUiqBDAAAAAXRSTlMAQObYZgAAAD5JREFUeNpVxrEJgDAABMDzCZgypWUKBwlO5nAO4iaxsBCLgwM2sYsDUxZnYgQpeqqWpqYrGWKdd/C6fP+DB0GDBcueG7RcAAAAAElFTkSuQmCC';
const CYL_SW_PLUS: string = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABgAAAAYAgMAAACdGdVrAAAACVBMVEUAAAAAev/////uujFNAAAAAXRSTlMAQObYZgAAAChJREFUeNpjDGVgYGBgYGLAS7EGEFIiGsAagkvu9YbfawjZ8HsDfhsAxjwGhQu3pcsAAAAASUVORK5CYII=';
const CYL_SW_COVER: string = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABgAAAAYAgMAAACdGdVrAAAACVBMVEUAAAD/lQD///9+/8x+AAAAAXRSTlMAQObYZgAAAFhJREFUeNptzqENwzAABdHnL4ebdB+PEJBBM4JHMq8lBwSUFJ10Rw6fizh6OUWjik6RAj0VWhrUAOE4SdeqUumv9A9jk2EuO3zvX5uwsmBmw4jBFpPFO/gA/yITluqz3ggAAAAASUVORK5CYII=';

/**
 * [EN] Four tabs and a selectable plus button at index 2 (slots: A, B, plus, C, D), for `LiquidGlassSwitch.test`. Plain English titles and ids,
 *      no localized text. The animation file of D does not exist, so D shows its still image.
 * [CN] 四个 Tab 与位于第 2 位、可选中的加号按钮（槽位：A、B、加号、C、D），用于 `LiquidGlassSwitch.test`。标题与 id 为英文，不使用本地化文字。
 *      D 的动画文件不存在，因此显示静态图片。
 */
const CYL_SW_TABS: CYLTabBarItemAttributes[] = [
  { title: 'A', image: CYL_SW_ICON, identifier: 'cylSwA' },
  { title: 'B', image: CYL_SW_ICON, identifier: 'cylSwB' },
  { title: 'C', image: CYL_SW_ICON, identifier: 'cylSwC' },
  { title: 'D', image: CYL_SW_ICON, identifier: 'cylSwD', lottieFilePath: 'cyl-sw-missing.json' },
];

/**
 * [EN] The tabs, with the tab named by AppStorage `cylTestSwDisabled` ('' = none) disabled (`enabled: false`).
 * [CN] Tab 列表；AppStorage `cylTestSwDisabled`（'' 表示无）指定的 Tab 为不可用（`enabled: false`）。
 */
function cylSwTabs(): CYLTabBarItemAttributes[] {
  const disabled: string = AppStorage.get<string>('cylTestSwDisabled') ?? '';
  const tabs: CYLTabBarItemAttributes[] = [];
  CYL_SW_TABS.forEach((tab: CYLTabBarItemAttributes) => {
    tabs.push({ title: tab.title, image: tab.image, identifier: tab.identifier, lottieFilePath: tab.lottieFilePath, enabled: tab.identifier !== disabled });
  });
  return tabs;
}

/** [EN] The height of the bar, AppStorage `cylTestSwHeight` (vp). [CN] TabBar 的高度，AppStorage `cylTestSwHeight`（vp）。 */
function cylSwBarHeight(): number {
  return AppStorage.get<number>('cylTestSwHeight') ?? 56;
}

/** [EN] A cover for tab A while AppStorage `cylTestSwCover` is true. [CN] AppStorage `cylTestSwCover` 为 true 时 Tab A 的封面图。 */
function cylSwCovers(): ResourceStr[] {
  return AppStorage.get<boolean>('cylTestSwCover') === true ? [CYL_SW_COVER] : [];
}

/** [EN] The badges: AppStorage `cylTestSwBadge` on tab A ('' = none), without an animation, because its place is read. [CN] 角标：AppStorage `cylTestSwBadge` 显示在 Tab A 上（'' 表示无），不播放动画，因为会读取其位置。 */
function cylSwBadges(): CYLBadge[] {
  const text: string = AppStorage.get<string>('cylTestSwBadge') ?? '';
  const badges: CYLBadge[] = CYL_SW_TABS.map((_tab: CYLTabBarItemAttributes) => new CYLBadge());
  if (text !== '') {
    badges[0].showBadgeValue(text, CYLBadgeAnimationType.None);
  }
  return badges;
}

/**
 * [EN] Whether the page swipe is on: in the cases that disable a tab or let shouldSelect refuse one. [CN] 是否开启页面滑动：禁用某个 Tab 或由 shouldSelect 拒绝某个 Tab 的用例中开启。
 */
function cylSwSwipes(): boolean {
  return (AppStorage.get<string>('cylTestSwDisabled') ?? '') !== '' || (AppStorage.get<string>('cylTestSwVeto') ?? '') !== '';
}

/**
 * [EN] Counts what the controller plays on a tap: the select, the deselect and the reselect animation of `tabButtonAnimation`.
 * [CN] 统计控制器在点击时播放的内容：`tabButtonAnimation` 的选中、取消选中与再次选中动画。
 */
class CYLSwitchCounter extends CYLTabButtonAnimation {
  onPlay: (selected: boolean) => void = (selected: boolean): void => {};
  onReselect: () => void = (): void => {};

  cyl_playSelectAnimationWithTabButton(button: CYLTabButtonView): void {
    this.onPlay(true);
  }

  cyl_playDeselectAnimationWithTabButton(button: CYLTabButtonView): void {
    this.onPlay(false);
  }

  cyl_playReselectAnimationWithTabButton(button: CYLTabButtonView): void {
    this.onReselect();
  }
}

/**
 * [EN] The page of a tab or of the plus button: a marker label `cyl-sw-page-<identifier>` over a long list that reports its scroll to the bar.
 *      It reports that it was built, one tick after its creation.
 * [CN] Tab 或加号按钮的页面：标记标签 `cyl-sw-page-<identifier>` 与向 TabBar 报告滚动的长列表；创建后的下一个时刻报告“已创建”。
 */
@Component
struct CYLSwitchPage {
  identifier: string = '';
  onBuilt: (identifier: string) => void = (identifier: string): void => {};
  private rows: number[] = [];

  aboutToAppear(): void {
    for (let i = 0; i < 60; i++) {
      this.rows.push(i);
    }
    setTimeout(() => this.onBuilt(this.identifier), 0);
  }

  build() {
    Column() {
      Text(`page ${this.identifier}`)
        .height(40)
        .id(`cyl-sw-page-${this.identifier}`)
      List() {
        ForEach(this.rows, (row: number) => {
          ListItem() {
            Text(`row ${row}`)
              .height(60)
          }
        }, (row: number) => `${row}`)
      }
      .layoutWeight(1)
      .width('100%')
      .onDidScroll((offset: number) => cyl_reportScroll(offset))
    }
    .width('100%')
    .height('100%')
  }
}

/**
 * [EN] The page `LiquidGlassSwitch.test` opens in the test ability's window (router `testability/pages/LiquidGlassSwitch`): a Liquid Glass bar with the
 *      tabs above, `shouldSelect` that refuses the tabs named in AppStorage `cylTestSwVeto` (comma separated, '' = none), `didSelectControl`, `didSelect`, `didDoubleTap`,
 *      `plusButtonAction`, `didLongPress` (only while AppStorage `cylTestSwLongPress` is true) and a `tabButtonAnimation` that count their calls, a button that writes the bound `selectedIndex` from the parent (`cyl-sw-write-2`), a reset button, and
 *      the readout `cyl-sw-state`. Scrolling a page minimizes the bar. AppStorage `cylTestSwHeight` sets the height of the bar, `cylTestSwCover` gives tab A a cover and `cylTestSwBadge` a text badge. No tag list, no Index.
 * [CN] `LiquidGlassSwitch.test` 在测试 Ability 的窗口中打开的页面：带上述 Tab 的液态玻璃 TabBar；`shouldSelect` 拒绝 AppStorage `cylTestSwVeto` 指定的 Tab
 *      （以逗号分隔，'' 表示不拒绝）；`didSelectControl`、`didSelect`、`didDoubleTap`、`plusButtonAction`、`didLongPress`（仅当 AppStorage `cylTestSwLongPress` 为 true）与 `tabButtonAnimation` 统计各自的调用次数；父组件写入绑定的 `selectedIndex` 的按钮
 *      （`cyl-sw-write-2`）、重置按钮与读数标签 `cyl-sw-state`。滚动页面会使 TabBar 缩小。AppStorage `cylTestSwHeight` 设置 TabBar 的高度，`cylTestSwCover` 为 Tab A 设置封面图，`cylTestSwBadge` 为其设置文字角标。不含 TagList，不使用 Index。
 */
@Entry
@Component
struct LiquidGlassSwitchFixture {
  @State selectedIndex: number = 0;
  @State shouldCount: number = 0;
  @State controlCount: number = 0;
  @State didCount: number = 0;
  @State plusCount: number = 0;
  @State selectCount: number = 0;
  @State deselectCount: number = 0;
  @State built: string = '';
  @State generation: number = 0;
  @State loginCount: number = 0;
  @State previous: number = -9;
  @State reselectCount: number = 0;
  @State doubleCount: number = 0;
  @State longCount: number = 0;
  private pendingLogin: ((loggedIn: boolean) => void) | undefined = undefined;
  private counter: CYLSwitchCounter = new CYLSwitchCounter();
  // [EN] The page is reused by the next case, so a reset reads the tabs and the swipe flag again. [CN] 页面会被下一个用例复用，所以重置时重新读取 Tab 与滑动开关。
  @State tabs: CYLTabBarItemAttributes[] = cylSwTabs();
  @State swipeOn: boolean = cylSwSwipes();
  @State barHeight: number = cylSwBarHeight();
  @State covers: ResourceStr[] = cylSwCovers();
  @State badges: CYLBadge[] = cylSwBadges();

  aboutToAppear(): void {
    this.counter.onPlay = (selected: boolean): void => {
      if (selected) {
        this.selectCount += 1;
      } else {
        this.deselectCount += 1;
      }
    };
    this.counter.onReselect = (): void => {
      this.reselectCount += 1;
    };
  }

  private readout(): string {
    return `selected ${this.selectedIndex}; should ${this.shouldCount}; control ${this.controlCount}; select ${this.selectCount}; ` +
      `deselect ${this.deselectCount}; did ${this.didCount}; plus ${this.plusCount}; login ${this.loginCount}; prev ${this.previous}; ` +
      `again ${this.reselectCount}; double ${this.doubleCount}; long ${this.longCount}; built [${this.built}]`;
  }

  @Builder
  page(index: number, identifier: string) {
    CYLSwitchPage({
      identifier: identifier,
      onBuilt: (built: string): void => {
        this.built = this.built.length === 0 ? built : `${this.built},${built}`;
      },
    })
  }

  build() {
    Column() {
      Text(this.readout())
        .fontSize(11)
        .id('cyl-sw-state')
      Row({ space: 8 }) {
        Button('write 2')
          .id('cyl-sw-write-2')
          .onClick(() => {
            this.selectedIndex = 2;
          })
        Button('login ok')
          .id('cyl-sw-login-ok')
          .onClick(() => {
            this.pendingLogin?.(true);
          })
        Button('login no')
          .id('cyl-sw-login-no')
          .onClick(() => {
            this.pendingLogin?.(false);
          })
        Button('reset')
          .id('cyl-sw-reset')
          .onClick(() => {
            this.shouldCount = 0;
            this.controlCount = 0;
            this.didCount = 0;
            this.plusCount = 0;
            this.selectCount = 0;
            this.deselectCount = 0;
            this.selectedIndex = 0;
            this.built = '';
            this.loginCount = 0;
            this.previous = -9;
            this.reselectCount = 0;
            this.doubleCount = 0;
            this.longCount = 0;
            this.tabs = cylSwTabs();
            this.swipeOn = cylSwSwipes();
            this.barHeight = cylSwBarHeight();
            this.covers = cylSwCovers();
            this.badges = cylSwBadges();
            this.generation += 1;
          })
      }
      // [EN] A second row, so that the reset button stays on the display. [CN] 第二行，使重置按钮保持在屏幕内。
      Row({ space: 8 }) {
        Button('request')
          .id('cyl-sw-request')
          // [EN] The disabled tab, else the one that needs a login. [CN] 不可用的 Tab；没有时为需要登录的 Tab。
          .onClick(() => {
            const disabled: string = AppStorage.get<string>('cylTestSwDisabled') ?? '';
            cyl_selectTabBarItemWithIdentifier(disabled !== '' ? disabled : (AppStorage.get<string>('cylTestSwLogin') ?? ''));
          })
      }
      // [EN] Each reset builds a new controller, so no page of an earlier case stays loaded. [CN] 每次重置都会创建新的控制器，前一个用例的页面不会保留。
      ForEach([this.generation], (generation: number) => {
      CYLTabBarController({
        tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
        tabBarItemsAttributes: this.tabs,
        tabBarHeight: this.barHeight,
        tabCoverImages: this.covers,
        badges: this.badges,
        swipeToSwitchTabEnabled: this.swipeOn,
        plusButton: { title: 'Add', image: CYL_SW_PLUS, index: 2, identifier: 'cylSwPlus', selectable: true },
        selectedIndex: $selectedIndex,
        // [EN] AppStorage `cylTestSwLogin` ('' = none) names the tab that needs a login; then the user is logged out. [CN] AppStorage `cylTestSwLogin`（'' 表示无）指定需要登录的 Tab；此时用户处于未登录状态。
        loggedIn: AppStorage.get<string>('cylTestSwLogin') === '',
        loginRequiredTabBarItemIdentifiers: AppStorage.get<string>('cylTestSwLogin') === '' ? [] : [AppStorage.get<string>('cylTestSwLogin') as string],
        presentLogin: (index: number, identifier: string, completion: (loggedIn: boolean) => void): void => {
          this.loginCount += 1;
          this.pendingLogin = completion;
        },
        tabBarMinimizeBehavior: CYLTabBarMinimizeBehavior.OnScrollDown,
        tabButtonAnimation: this.counter,
        shouldSelect: (index: number, identifier: string): boolean => {
          this.shouldCount += 1;
          return (AppStorage.get<string>('cylTestSwVeto') ?? '').split(',').indexOf(identifier) < 0;
        },
        didSelectControl: (index: number, previous: number): void => {
          this.controlCount += 1;
          this.previous = previous;
        },
        didSelect: (index: number, identifier: string): void => {
          this.didCount += 1;
        },
        didDoubleTap: (index: number, identifier: string): void => {
          this.doubleCount += 1;
        },
        didLongPress: AppStorage.get<boolean>('cylTestSwLongPress') === true ? (index: number, identifier: string): void => {
          this.longCount += 1;
        } : undefined,
        plusButtonAction: (): void => {
          this.plusCount += 1;
        },
        pageBuilder: (index: number, identifier: string) => {
          this.page(index, identifier)
        },
      })
        .layoutWeight(1)
      }, (generation: number) => `cyl-sw-generation-${generation}`)
    }
    .width('100%')
    .height('100%')
  }
}
