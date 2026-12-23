import { CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType, CYLTabBarMinimizeBehavior, CYLTabButtonAnimation,
  CYLTabButtonView, cyl_reportScroll, cyl_selectTabBarItemWithIdentifier } from 'cyl-tab-bar-controller';

/**
 * [EN] Four tabs and a selectable plus button at index 2 (slots: A, B, plus, C, D), for `LiquidGlassSwitch.test`. Plain English titles and ids,
 *      no localized text.
 * [CN] 四个 Tab 与位于第 2 位、可选中的加号按钮（槽位：A、B、加号、C、D），用于 `LiquidGlassSwitch.test`。标题与 id 为英文，不使用本地化文字。
 */
const CYL_SW_TABS: CYLTabBarItemAttributes[] = [
  { title: 'A', image: $r('app.media.startIcon'), identifier: 'cylSwA' },
  { title: 'B', image: $r('app.media.startIcon'), identifier: 'cylSwB' },
  { title: 'C', image: $r('app.media.startIcon'), identifier: 'cylSwC' },
  { title: 'D', image: $r('app.media.startIcon'), identifier: 'cylSwD' },
];

/**
 * [EN] The tabs, with the tab named by AppStorage `cylTestSwDisabled` ('' = none) disabled (`enabled: false`).
 * [CN] Tab 列表；AppStorage `cylTestSwDisabled`（'' 表示无）指定的 Tab 为不可用（`enabled: false`）。
 */
function cylSwTabs(): CYLTabBarItemAttributes[] {
  const disabled: string = AppStorage.get<string>('cylTestSwDisabled') ?? '';
  const tabs: CYLTabBarItemAttributes[] = [];
  CYL_SW_TABS.forEach((tab: CYLTabBarItemAttributes) => {
    tabs.push({ title: tab.title, image: tab.image, identifier: tab.identifier, enabled: tab.identifier !== disabled });
  });
  return tabs;
}

/**
 * [EN] Counts what the controller plays on a tap: the select and the deselect animation of `tabButtonAnimation`.
 * [CN] 统计控制器在点击时播放的内容：`tabButtonAnimation` 的选中与取消选中动画。
 */
class CYLSwitchCounter extends CYLTabButtonAnimation {
  onPlay: (selected: boolean) => void = (selected: boolean): void => {};

  cyl_playSelectAnimationWithTabButton(button: CYLTabButtonView): void {
    this.onPlay(true);
  }

  cyl_playDeselectAnimationWithTabButton(button: CYLTabButtonView): void {
    this.onPlay(false);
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
 *      tabs above, `shouldSelect` that refuses the tab named in AppStorage `cylTestSwVeto` ('' = none), `didSelectControl`, `didSelect`, `plusButtonAction`
 *      and a `tabButtonAnimation` that count their calls, a button that writes the bound `selectedIndex` from the parent (`cyl-sw-write-2`), a reset button, and
 *      the readout `cyl-sw-state`. Scrolling a page minimizes the bar. No tag list, no Index.
 * [CN] `LiquidGlassSwitch.test` 在测试 Ability 的窗口中打开的页面：带上述 Tab 的液态玻璃 TabBar；`shouldSelect` 拒绝 AppStorage `cylTestSwVeto` 指定的 Tab
 *      （'' 表示不拒绝）；`didSelectControl`、`didSelect`、`plusButtonAction` 与 `tabButtonAnimation` 统计各自的调用次数；父组件写入绑定的 `selectedIndex` 的按钮
 *      （`cyl-sw-write-2`）、重置按钮与读数标签 `cyl-sw-state`。滚动页面会使 TabBar 缩小。不含 TagList，不使用 Index。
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
  private pendingLogin: ((loggedIn: boolean) => void) | undefined = undefined;
  private counter: CYLSwitchCounter = new CYLSwitchCounter();
  // [EN] The page is reused by the next case, so a reset reads the tabs and the swipe flag again. [CN] 页面会被下一个用例复用，所以重置时重新读取 Tab 与滑动开关。
  @State tabs: CYLTabBarItemAttributes[] = cylSwTabs();
  @State swipeOn: boolean = (AppStorage.get<string>('cylTestSwDisabled') ?? '') !== '';

  aboutToAppear(): void {
    this.counter.onPlay = (selected: boolean): void => {
      if (selected) {
        this.selectCount += 1;
      } else {
        this.deselectCount += 1;
      }
    };
  }

  private readout(): string {
    return `selected ${this.selectedIndex}; should ${this.shouldCount}; control ${this.controlCount}; select ${this.selectCount}; ` +
      `deselect ${this.deselectCount}; did ${this.didCount}; plus ${this.plusCount}; login ${this.loginCount}; prev ${this.previous}; built [${this.built}]`;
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
            this.tabs = cylSwTabs();
            this.swipeOn = (AppStorage.get<string>('cylTestSwDisabled') ?? '') !== '';
            this.generation += 1;
          })
      }
      // [EN] A second row, so that the reset button stays on the display. [CN] 第二行，使重置按钮保持在屏幕内。
      Row({ space: 8 }) {
        Button('request')
          .id('cyl-sw-request')
          .onClick(() => {
            cyl_selectTabBarItemWithIdentifier(AppStorage.get<string>('cylTestSwDisabled') ?? '');
          })
      }
      // [EN] Each reset builds a new controller, so no page of an earlier case stays loaded. [CN] 每次重置都会创建新的控制器，前一个用例的页面不会保留。
      ForEach([this.generation], (generation: number) => {
      CYLTabBarController({
        tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
        tabBarItemsAttributes: this.tabs,
        swipeToSwitchTabEnabled: this.swipeOn,
        plusButton: { title: 'Add', index: 2, identifier: 'cylSwPlus', selectable: true },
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
          return identifier !== AppStorage.get<string>('cylTestSwVeto');
        },
        didSelectControl: (index: number, previous: number): void => {
          this.controlCount += 1;
          this.previous = previous;
        },
        didSelect: (index: number, identifier: string): void => {
          this.didCount += 1;
        },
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
