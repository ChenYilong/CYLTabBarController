import { CYLColor, CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType } from 'cyl-tab-bar-controller';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { common } from '@kit.AbilityKit';

/** [EN] Two tabs of the bar below the page's own bindings. [CN] 页面自身绑定之下的 TabBar 的两个 Tab。 */
const CYL_ORDER_TABS: CYLTabBarItemAttributes[] = [
  { title: 'Home', image: $r('app.media.startIcon'), identifier: 'cylOrderHome' },
  { title: 'Me', image: $r('app.media.startIcon'), identifier: 'cylOrderMe' },
];

/**
 * [EN] The page `CYLColorOrder.test` opens (router `testability/pages/ColorModeOrder`): a page that binds `@StorageProp('colorMode')` with its own default LIGHT and reads a CYLColor
 *      getter BEFORE the tab bar below it is built, so the system color mode key is created by the page, not by the bar. The labels show the page's binding, the real system mode,
 *      the getter value and the library's dark decision, for the UI driver.
 * [CN] `CYLColorOrder.test` 打开的页面（路由 `testability/pages/ColorModeOrder`）：页面以自己的默认值 LIGHT 绑定 `@StorageProp('colorMode')`，并在其下方的 TabBar 构建之前读取
 *      CYLColor 获取器，因此系统颜色模式的键由页面而不是 TabBar 创建。标签显示页面的绑定、真实的系统模式、获取器的值与库的深浅色判断，供 UI 驱动读取。
 */
@Entry
@Component
struct ColorModeOrderFixture {
  @StorageProp('colorMode') mode: number = ColorMode.LIGHT;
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
