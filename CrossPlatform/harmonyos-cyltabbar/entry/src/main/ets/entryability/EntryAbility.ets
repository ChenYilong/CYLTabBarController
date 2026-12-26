import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { Configuration } from '@kit.AbilityKit';
import { cyl_updateColorMode, cyl_simulateMemoryWarning, cyl_setLocalizationContext, CYLSetLocalizationLanguage, CYLThemeManagerCenter } from 'cyl-tab-bar-controller';

/**
 * [EN] The example's ability: one window showing pages/Index (the tab bar controller of the Objective-C Example).
 * [CN] 示例的 Ability：一个窗口显示 pages/Index（Objective-C Example 的 TabBarController）。
 */
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.cylFollowColorMode(this.context.config.colorMode);
    cyl_setLocalizationContext(this.context);
    this.cylApplyLaunchLanguage(want);
    this.cylApplyLaunchColorMode(want);
    this.cylStoreLaunchOptions(want);
  }

  /**
   * [EN] Records the color mode for the tab bars (cyl_updateColorMode) and lets every theme manager that follows the system pick the skin of that mode
   *      (CYLThemeManagerCenter.updateThemesForTraitCollection, as iOS does on a trait change).
   * [CN] 为 TabBar 记录颜色模式（cyl_updateColorMode），并让每个跟随系统的主题管理器选择该模式的皮肤（CYLThemeManagerCenter.updateThemesForTraitCollection，与 iOS 在 trait 变化时相同）。
   */
  private cylFollowColorMode(colorMode: number | undefined): void {
    cyl_updateColorMode(colorMode);
    CYLThemeManagerCenter.updateThemesForTraitCollection(colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK ? 'dark' : 'light');
  }

  /**
   * [EN] Launch parameter cylColorMode (`dark` or `light`, as ClassifyMenu's example) sets the app's color mode instead of the system's,
   *      for dark mode checks and screenshots: `aa start -b com.cyl.tabbar.harmony -a EntryAbility --ps cylColorMode dark`.
   * [CN] 启动参数 cylColorMode（`dark` 或 `light`，与 ClassifyMenu 示例一致）设置应用的颜色模式而不是系统的，用于深色模式检查与截图。
   */
  private cylApplyLaunchColorMode(want: Want): void {
    const mode = want.parameters?.['cylColorMode'];
    if (mode === 'dark' || mode === 'light') {
      this.context.getApplicationContext().setColorMode(mode === 'dark' ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
        : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
      this.cylFollowColorMode(mode === 'dark' ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    }
  }

  /** [EN] A relaunch with new launch options while the app runs. [CN] 应用运行时以新的启动参数再次启动。 */
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.cylApplyLaunchLanguage(want);
    this.cylStoreLaunchOptions(want);
  }

  /**
   * [EN] Launch options for automated checks and screenshots (pages/Index applies them once it appears):
   *      cylScreen <row id> runs a demo row as if tapped (e.g. configuration-svga, system-tab-bar-plus, any id of the
   *      demo lists); cylTheme <skin name or title> picks a skin; cylStyle flat|glass rebuilds the tab bar in that style; cylUnder true,
   *      cylFlat true and cylBarTint <#RRGGBB or #AARRGGBB> set the Liquid Glass long page (see below).
   *      `aa start -b com.cyl.tabbar.harmony -a EntryAbility --ps cylStyle flat --ps cylTheme 太空 --ps cylScreen skin`.
   * [CN] 自动化检查与截图用的启动参数（pages/Index 出现后应用）：cylScreen <行 id> 如同点击该演示行；cylTheme <皮肤名或标题> 选择皮肤；
   *      cylStyle flat|glass 以该样式重建 TabBar；cylUnder true、cylFlat true 与 cylBarTint <#RRGGBB 或 #AARRGGBB> 设置液态玻璃长页面（见下）。
   */
  private cylStoreLaunchOptions(want: Want): void {
    const text = (key: string): string => {
      const value = want.parameters?.[key];
      return typeof value === 'string' ? value as string : '';
    };
    // [EN] Launch switches of the Liquid Glass long page, written on every launch so a value never sticks to the next one (checks and screenshots without a live toggle):
    //      `--ps cylUnder true` starts with `drawsPagesUnderTabBar` on, `--ps cylFlat true` with the FlatDesign style, `--ps cylBarTint <#RRGGBB or #AARRGGBB>` with that app `barTintColor`.
    // [CN] 液态玻璃长页面的启动开关，每次启动都写入，因此取值不会留到下一次启动（检查与截图时无需实时切换）：`--ps cylUnder true` 启动时开启 `drawsPagesUnderTabBar`，
    //      `--ps cylFlat true` 使用 FlatDesign 样式，`--ps cylBarTint <#RRGGBB 或 #AARRGGBB>` 使用该 App `barTintColor`。
    AppStorage.setOrCreate<boolean>('cylLaunchUnder', text('cylUnder') === 'true');
    AppStorage.setOrCreate<boolean>('cylLaunchFlat', text('cylFlat') === 'true');
    AppStorage.setOrCreate<string>('cylLaunchBarTint', /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(text('cylBarTint')) ? text('cylBarTint') : '');
    const options = [text('cylStyle'), text('cylTheme'), text('cylScreen')];
    if (options.some((value: string) => value !== '')) {
      AppStorage.setOrCreate('cylLaunchOptions', options.join('|'));
    }
    // [EN] The Remote Config skin demo's hand on its fake server (pages/RemoteConfigSkinDemo reads them once), as the Android demo's launch
    //      extras: `--ps cylScreen remote-config-skin --ps CYLFakePublish Christmas --ps CYLFakeFollows true --ps CYLFakeOffline false
    //      --ps CYLFakeBadge 12 --ps CYLRemoteConfigMode live`. Written statically on 2026-12-09, not yet built.
    // [CN] Remote Config 皮肤演示对其 fake 服务器的操作（pages/RemoteConfigSkinDemo 读取一次），与 Android 演示的启动 extra 相同。2026-12-09 静态编写，尚未编译。
    const fake = [text('CYLFakePublish'), text('CYLFakeFollows'), text('CYLFakeOffline'), text('CYLFakeBadge'), text('CYLRemoteConfigMode')];
    if (fake.some((value: string) => value !== '')) {
      AppStorage.setOrCreate('cylRemoteConfigSkinOptions', fake.join('|'));
    }
  }

  /**
   * [EN] Launch parameter CYLDemoLanguage (a language tag such as zh-Hant, de, ar; '' follows the system), for automated UI tests
   *      and screenshots, like the iOS demos' launch arguments: `aa start -b com.cyl.tabbar.harmony -a EntryAbility
   *      --ps CYLDemoLanguage zh-Hant`. It sets the app's language through CYLSetLocalizationLanguage before the page loads.
   * [CN] 启动参数 CYLDemoLanguage（语言标签，如 zh-Hant、de、ar；'' 跟随系统），用于自动化 UI 测试与截图，与 iOS 示例的启动参数相同。在页面加载前
   *      通过 CYLSetLocalizationLanguage 设置应用语言。
   */
  private cylApplyLaunchLanguage(want: Want): void {
    // [EN] cylLanguage is an alias (as ClassifyMenu's example). [CN] cylLanguage 为别名（与 ClassifyMenu 示例一致）。
    const language = want.parameters?.['CYLDemoLanguage'] ?? want.parameters?.['cylLanguage'];
    if (typeof language === 'string') {
      CYLSetLocalizationLanguage(language as string);
    }
  }

  /** [EN] Item 54: follow the system's dark / light mode. [CN] 第 54 项：跟随系统深色 / 浅色模式。 */
  onConfigurationUpdate(config: Configuration): void {
    this.cylFollowColorMode(config.colorMode);
    this.cylUpdateSystemBars(config.colorMode);
  }

  /** [EN] A real memory warning reaches every tab bar controller (#426). [CN] 真实内存警告传给所有 TabBarController。 */
  onMemoryLevel(level: AbilityConstant.MemoryLevel): void {
    if (level !== AbilityConstant.MemoryLevel.MEMORY_LEVEL_MODERATE) {
      cyl_simulateMemoryWarning();
    }
  }

  private windowStage?: window.WindowStage;

  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.windowStage = windowStage;
    windowStage.loadContent('pages/Index');
    this.cylUpdateSystemBars(this.context.config.colorMode);
  }

  /**
   * [EN] The status bar takes the navigation bar's color (cyl_bar_background), dark text in light mode and light text in
   *      dark mode (issue list #4). [CN] 状态栏使用导航栏颜色；浅色模式深色文字，深色模式浅色文字（问题 #4）。
   */
  private cylUpdateSystemBars(colorMode: number | undefined): void {
    const dark = colorMode === 0;
    this.windowStage?.getMainWindow().then((main: window.Window) => {
      main.setWindowSystemBarProperties({
        statusBarColor: dark ? '#121212' : '#F8F8F8',
        statusBarContentColor: dark ? '#FFFFFF' : '#000000',
      }).catch(() => {});
    }).catch(() => {});
  }
}
