import { AbilityConstant, Configuration, EnvironmentCallback, common } from '@kit.AbilityKit';

/**
 * [EN] The Liquid Glass of `CYLAnimatedItemView` on HarmonyOS NEXT (`itemBackgroundStyle = liquidGlass`): the availability rule and
 *      the blur values of the glass imitation (API 12 to 21 have no system glass material, so the glass is a blur with a tint). The
 *      tab bar (`cyltabbar`) depends on this module and draws its own capsule with the same values; this module knows nothing of it.
 *      An ArkUI struct has no static members, so the rule is this exported class (iOS and Android: `CYLAnimatedItemView.isLiquidGlassActive()`).
 * [CN] 鸿蒙 `CYLAnimatedItemView` 的液态玻璃（`itemBackgroundStyle = liquidGlass`）：可用性判断与玻璃仿制的模糊数值（API 12 到 21 没有系统玻璃材质，
 *      因此玻璃是带着色的模糊）。TabBar（`cyltabbar`）依赖本模块并用相同的数值绘制自己的胶囊；本模块不了解 TabBar。ArkUI struct 没有静态成员，
 *      所以规则是这个导出的类（iOS 与 Android 为 `CYLAnimatedItemView.isLiquidGlassActive()`）。
 */
export class CYLLiquidGlass {
  /**
   * [EN] The blur radius of the glass imitation, vp. [CN] 玻璃仿制的模糊半径，单位 vp。
   */
  static readonly BLUR_RADIUS: number = 28;
  /**
   * [EN] The share of a host color's alpha that tints the glass. [CN] 宿主颜色透明度中用于给玻璃着色的比例。
   */
  static readonly GLASS_TINT_ALPHA: number = 0.75;
  /**
   * [EN] The saturation of the glass imitation. [CN] 玻璃仿制的饱和度。
   */
  static readonly BLUR_SATURATION: number = 1.6;
  /**
   * [EN] The brightness of light glass. [CN] 浅色玻璃的亮度。
   */
  static readonly LIGHT_BRIGHTNESS: number = 1.05;
  /**
   * [EN] The brightness of dark glass. [CN] 深色玻璃的亮度。
   */
  static readonly DARK_BRIGHTNESS: number = 0.9;

  /**
   * [EN] The width of the glass rim, vp (Android: 1 dp). [CN] 玻璃边缘细边的宽度，单位 vp（Android 为 1 dp）。
   */
  static readonly RIM_WIDTH: number = 1;
  /**
   * [EN] Registers ArkUI's system color mode in AppStorage under 'colorMode' (`Environment.envProp`); idempotent, safe to call often. It also runs once when this module is loaded
   *      (the last statement of the file, without an argument), before any component is built: `Environment.envProp` changes nothing when the key already exists, and a
   *      `@StorageProp('colorMode')` with a default creates the key, so a registration that came later would leave the key at its default LIGHT in a dark system. Returns true on every call (the
   *      flag of this class, also with a `context`), whatever `envProp` answered: it answers false when another module created the key first.
   *      With a `context` (the host context of a component, `this.getUIContext().getHostContext()`, passed by a tab bar or an animated item in `aboutToAppear`) it also writes the
   *      color mode of the host configuration (ConfigurationConstant.ColorMode: 0 dark, 1 light) into 'colorMode' as the ArkUI ColorMode, and listens for configuration updates:
   *      measured on the Windows x86_64 emulator (OpenHarmony API 21, not on a real device), a dark system at launch left the key `envProp` bound at LIGHT; a real device is not proven. 'colorMode' is an app-wide key that ArkUI's `Environment` owns, and with a `context` this
   *      function writes it. Without a `context` nothing is written and no listener is registered (only the `envProp` registration above). The write happens only
   *      while AppStorage 'cyl_colorMode' is unset ('' or undefined, read at the moment of each write, also in the listener): an app's own mode ('dark' / 'light', see
   *      `cyl_updateColorMode`) wins and leaves 'colorMode' as it was. The listener is registered once per process, however many components pass a context, and lives for the
   *      whole app (it is never removed). A configuration mode other than 0 and 1 changes nothing.
   *      After a host unsets its mode with `cyl_updateColorMode(-1)`, 'colorMode' is re-synced only at the next configuration update or the next `aboutToAppear` of a tab bar or an animated item.
   * [CN] 把系统颜色模式登记到 AppStorage 的 'colorMode'（`Environment.envProp`）；幂等，可反复调用。模块加载时也会执行一次（文件的最后一条语句，不带参数），早于任何组件的构建：
   *      键已存在时 `Environment.envProp` 什么也不改变，而带默认值的 `@StorageProp('colorMode')` 会创建该键，所以较晚的登记会让深色系统中的键停留在默认的 LIGHT。
   *      每次调用都返回 true（本类自己的标志，带 `context` 时也是），无论 `envProp` 回答什么：别的模块先创建了该键时它回答 false。
   *      传入 `context`（组件的宿主上下文 `this.getUIContext().getHostContext()`，由 TabBar 或动效条目在 `aboutToAppear` 中传入）时，还会把宿主配置的颜色模式
   *      （ConfigurationConstant.ColorMode：0 深色，1 浅色）以 ArkUI 的 ColorMode 写入 'colorMode'，并监听配置更新：在 Windows x86_64 模拟器（OpenHarmony API 21，未在真机上）上
   *      测得，启动时系统为深色，`envProp` 绑定的键停留在 LIGHT；真机未证实。'colorMode' 是 ArkUI 的 `Environment` 所拥有的应用级键，传入 `context` 时本函数会写入它。
   *      不传 `context` 时不写入任何东西，也不登记监听器（只有上面的 `envProp` 登记）。只有在 AppStorage 的 'cyl_colorMode' 未设置（'' 或 undefined；每次写入时读取，监听器中也是）时才写入：
   *      应用自己的模式（'dark' / 'light'，见 `cyl_updateColorMode`）优先，'colorMode' 保持原值。监听器每个进程只登记一次，无论多少组件传入上下文，并在整个应用生命周期内存在
   *      （从不移除）。0 与 1 以外的配置模式不改变任何东西。
   *      宿主用 `cyl_updateColorMode(-1)` 取消自己的模式后，'colorMode' 只在下一次配置更新或下一个 TabBar 或动效条目的 `aboutToAppear` 时重新同步。
   */
  static trackSystemColorMode(context?: Context): boolean {
    if (!CYLLiquidGlass.systemModeTracked) {
      CYLLiquidGlass.systemModeTracked = true;
      Environment.envProp<ColorMode>('colorMode', ColorMode.LIGHT);
    }
    if (context !== undefined) {
      cylFollowHostColorMode(context);
    }
    return CYLLiquidGlass.systemModeTracked;
  }
  private static systemModeTracked: boolean = false;

  /**
   * [EN] The one resolver of the color mode: `explicit` (AppStorage `cyl_colorMode`, set by cyltabbar's `cyl_updateColorMode`) when it is 'dark' or
   *      'light', else the system mode (`system`, AppStorage 'colorMode' as a ColorMode).
   * [CN] 颜色模式的唯一解析：`explicit`（AppStorage 的 `cyl_colorMode`）为 'dark' 或 'light' 时取它，否则取系统模式（`system`）。
   */
  static resolveDark(explicit: string | undefined, system: number | undefined): boolean {
    if (explicit === 'dark') {
      return true;
    }
    if (explicit === 'light') {
      return false;
    }
    return system === ColorMode.DARK;
  }

  /**
   * [EN] Whether the color mode is dark: the explicit `cyl_colorMode` ('dark' / 'light', set by cyltabbar's `cyl_updateColorMode`) wins; when it
   *      is unset the system dark / light mode decides. The rule of the rim and the sheen: read when the background is applied.
   * [CN] 颜色模式是否为深色：明确的 `cyl_colorMode`（'dark' / 'light'，由 cyltabbar 的 `cyl_updateColorMode` 设置）优先；未设置时由系统深浅色决定。
   *      细边与高光的规则：应用背景时读取。
   */
  static isDark(): boolean {
    CYLLiquidGlass.trackSystemColorMode();
    return CYLLiquidGlass.resolveDark(AppStorage.get<string>('cyl_colorMode'), AppStorage.get<number>('colorMode'));
  }

  /**
   * [EN] The rim of every glass (a tag, a section card behind tags, an item, the tab bar capsule): the hairline of Android's sampled glass, the same on all four edges
   *      (white 70% on light glass, white 22% on dark glass: the bright edge of the Android screenshots). One definition: the tag list applies it to its cards and tags through
   *      `CYLAnimatedItemBackgroundModifier`, and no host keeps its own.
   * [CN] 所有玻璃（标签、标签后的分组卡片、条目、TabBar 胶囊）的细边：Android 采样玻璃的细边，四条边相同（浅色玻璃上为白色 70%，深色玻璃上为白色 22%：Android 截图里明亮的边缘）。
   *      只有这一份定义：标签列表通过 `CYLAnimatedItemBackgroundModifier` 把它用于卡片与标签，宿主不保留自己的。
   */
  static rimEdgeColors(dark: boolean): EdgeColors {
    const edge: string = dark ? '#38FFFFFF' : '#B3FFFFFF';
    const colors: EdgeColors = { top: edge, right: edge, bottom: edge, left: edge };
    return colors;
  }

  /**
   * [EN] The sheen of every glass over its tint, top to bottom: a specular band at the top fading down and a faint glow at the bottom (the light of
   *      the tab bar capsule).
   * [CN] 所有玻璃在着色之上的高光，自上而下：顶部向下渐隐的高光带与底部微弱的反光（TabBar 胶囊的光）。
   */
  static sheenColors(dark: boolean): Array<[ResourceColor, number]> {
    return dark ?
      [['#2EFFFFFF', 0], ['#0AFFFFFF', 0.35], ['#00FFFFFF', 0.6], ['#12FFFFFF', 1]] :
      [['#66FFFFFF', 0], ['#14FFFFFF', 0.35], ['#00FFFFFF', 0.6], ['#1FFFFFFF', 1]];
  }

  /**
   * [EN] For tests: replaces the rule of `isActive()` (`undefined`, the default, uses the rule). [CN] 供测试使用：替代 `isActive()` 的规则（默认 `undefined`，使用规则）。
   */
  static activeOverride: boolean | undefined = undefined;

  /**
   * [EN] Whether Liquid Glass is in use: always true on HarmonyOS, whose tab bar draws the blur imitation on every supported API
   *      (the system material replaces it from API 24); when false a host keeps its flat background.
   * [CN] 是否使用液态玻璃：在鸿蒙上始终为真，因为 TabBar 在每个受支持的 API 上都绘制模糊仿制（系统材质从 API 24 起替代它）；为 false 时宿主保持扁平背景。
   */
  static isActive(): boolean {
    const override: boolean | undefined = CYLLiquidGlass.activeOverride;
    return override !== undefined ? override : true;
  }
}

/**
 * [EN] Module-private (not exported). Writes the host configuration mode into AppStorage 'colorMode' and registers the configuration listener once (it is never removed).
 * [CN] 模块私有（不导出）。把宿主配置的模式写入 AppStorage 的 'colorMode'，并只登记一次配置监听器（从不移除）。
 */
function cylFollowHostColorMode(context: Context): void {
  try {
    cylStoreSystemColorMode((context as common.UIAbilityContext).config.colorMode);
    if (!cylHostColorModeListening) {
      context.getApplicationContext().on('environment', CYL_COLOR_MODE_LISTENER);
      cylHostColorModeListening = true;
    }
  } catch (error) {
    // [EN] Without a host configuration the key stays as `Environment.envProp` left it. [CN] 没有宿主配置时，该键保持 `Environment.envProp` 留下的值。
  }
}
let cylHostColorModeListening: boolean = false;

/**
 * [EN] Module-private. 0 (dark) and 1 (light) of ConfigurationConstant.ColorMode become the ArkUI ColorMode in AppStorage 'colorMode'; other values change nothing, and so does
 *      a set 'cyl_colorMode' ('dark' / 'light'), read here at the moment of the write.
 * [CN] 模块私有。ConfigurationConstant.ColorMode 的 0（深色）与 1（浅色）成为 AppStorage 'colorMode' 中的 ArkUI ColorMode；其他值不改变任何东西，
 *      'cyl_colorMode' 已设置（'dark' / 'light'）时也不改变，它在写入的当下读取。
 */
function cylStoreSystemColorMode(mode: number | undefined): void {
  const host: string | undefined = AppStorage.get<string>('cyl_colorMode');
  if (host === 'dark' || host === 'light') {
    return;
  }
  if (mode === 0) {
    AppStorage.setOrCreate<number>('colorMode', ColorMode.DARK);
  } else if (mode === 1) {
    AppStorage.setOrCreate<number>('colorMode', ColorMode.LIGHT);
  }
}

/** [EN] Configuration updates (the system dark / light switch) reach AppStorage 'colorMode'. [CN] 配置更新（系统深浅色切换）写入 AppStorage 的 'colorMode'。 */
const CYL_COLOR_MODE_LISTENER: EnvironmentCallback = {
  onConfigurationUpdated(config: Configuration): void {
    cylStoreSystemColorMode(config.colorMode);
  },
  onMemoryLevel(level: AbilityConstant.MemoryLevel): void {
  }
};

// [EN] Registers the system color mode when the module is loaded (see `trackSystemColorMode`). [CN] 模块加载时登记系统颜色模式（见 `trackSystemColorMode`）。
CYLLiquidGlass.trackSystemColorMode();
