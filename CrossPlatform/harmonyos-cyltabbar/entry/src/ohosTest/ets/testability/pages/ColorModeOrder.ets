import { CYLColor, CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType } from 'cyl-tab-bar-controller';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { common } from '@kit.AbilityKit';

/** [EN] Two tabs of the bar below the page's own bindings. [CN] 页面自身绑定之下的 TabBar 的两个 Tab。 */
const CYL_ORDER_TABS: CYLTabBarItemAttributes[] = [
  { title: 'Home', image: $r('app.media.startIcon'), identifier: 'cylOrderHome' },
  { title: 'Me', image: $r('app.media.startIcon'), identifier: 'cylOrderMe' },
];

/**
 * [EN] The page `CYLColorOrder.test` opens (router `testability/pages/ColorModeOrder`): a page that binds the key under which the library keeps the mode of the host configuration, and reads a CYLColor
 *      getter above its tab bar. The key is not public (an app binds `cyl_colorMode`, see `CYLColor`); here the binding shows when a page is updated. It opens after the library has the system mode (the first page of the test ability has a tab bar), so it does not show what a page before any tab bar gets. The labels show the page's binding, the real system mode,
 *      the getter value and the library's dark decision, for the UI driver.
 * [CN] `CYLColorOrder.test` 打开的页面（路由 `testability/pages/ColorModeOrder`）：页面绑定库保存宿主配置模式所用的键，并在 TabBar 上方读取
 *      CYLColor 获取器。该键不公开（应用绑定 `cyl_colorMode`，见 `CYLColor`），此处的绑定用于显示页面何时更新。它在库已有系统模式之后打开（测试 Ability 的首页带有 TabBar），因此不能说明出现在任何 TabBar 之前的页面会得到什么。标签显示页面的绑定、真实的系统模式、获取器的值与库的深浅色判断，供 UI 驱动读取。
 */
@Entry
@Component
struct ColorModeOrderFixture {
  @StorageProp('cyl_systemColorMode') mode: number = -1;
  @State selectedIndex: number = 0;

  private realMode(): number {
    const mode: number | undefined = (this.getUIContext().getHostContext() as common.UIAbilityContext | undefined)?.config.colorMode;
    return mode === undefined ? -2 : mode;
  }

  build() {
    Column({ space: 8 }) {
      Text(`${this.mode}`).id('cyl-cm-parent')
      Text(`${this.realMode()}`).id('cyl-cm-real')
      Text(CYLColor.cyl_systemRedColor).id('cyl-cm-red')
      Text(`${CYLLiquidGlass.isDark()}`).id('cyl-cm-dark')
      Column() {
        CYLTabBarController({
          tabBarStyleType: CYLTabBarStyleType.Default,
          tabBarItemsAttributes: CYL_ORDER_TABS,
          selectedIndex: $selectedIndex,
        })
      }
      .width('100%')
      .height(90)
    }
    .width('100%')
    .height('100%')
  }
}
