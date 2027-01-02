/**
 * [EN] Reads a CYLTabBarController configuration (the keys of docs/Configuration-File.md) into the plain data the
 *      cyl-tab-bar component renders. Pure functions without any wx API, so Node tests can run them
 *      (test/cyl_configuration.test.js). Values are validated as the iOS library does: an invalid value is dropped
 *      and the default is used.
 * [CN] 把 CYLTabBarController 配置（docs/Configuration-File.md 中的键）读取为 cyl-tab-bar 组件渲染所需的普通数据。
 *      纯函数，不调用任何 wx API，因此可以在 Node 中测试（test/cyl_configuration.test.js）。取值按 iOS 库的方式校验：
 *      无效值被丢弃，使用默认值。
 */
const { resolvePlusLayout, CYL_MINIPROGRAM_STYLE_ROW } = require('./cyl_plus_layout');

/**
 * [EN] The platform names this component answers to in `CYLTabBarItemPlatforms`.
 * [CN] 本组件在 `CYLTabBarItemPlatforms` 中认可的平台名称。
 */
const CYL_PLATFORM_NAMES = new Set(['miniprogram', 'wechat', 'weixin', 'wechat-miniprogram', 'all']);

/**
 * [EN] Style types of `CYLTabBarControllerStyleType`, by name and by number (CYLTabBarStyleType).
 * [CN] `CYLTabBarControllerStyleType` 的样式，按名称与数字（CYLTabBarStyleType）。
 */
const CYL_STYLE_TYPES = ['default', 'system', 'flatDesign', 'liquidGlass'];

/**
 * [EN] Tap animations of `CYLTabBarControllerTabButtonTapAnimation`.
 * [CN] `CYLTabBarControllerTabButtonTapAnimation` 的点击动画。
 */
const CYL_TAP_ANIMATIONS = new Set(['none', 'scale', 'zoomIn', 'bounce', 'bounceWithFireworks', 'rotation', 'flip', 'fume', 'frames']);

/**
 * [EN] Theme value keys the component applies to the whole bar.
 * [CN] 组件应用到整个 TabBar 的皮肤取值键。
 */
const CYL_THEME_KEYS = [
  'CYLTabBarBackgroundColor',
  'CYLTabBarItemTitleColor',
  'CYLTabBarItemSelectedTitleColor',
  'CYLTabBarItemBackgroundColor',
  'CYLTabBarItemSelectedBackgroundColor',
  'CYLTabBarItemIconColor',
  'CYLTabBarItemSelectedIconColor',
  // [EN] UITabBarAppearance shadowColor: the line on top of the bar. [CN] UITabBarAppearance 的 shadowColor：TabBar 顶部的线。
  'CYLTabBarShadowColor',
  // [EN] UITabBarItemStateAppearance badgeBackgroundColor: badges without a color of their own. [CN] 没有自定颜色的角标的背景色。
  'CYLTabBarItemBadgeBackgroundColor',
];

const CYL_COLOR_PATTERN = /^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;

/**
 * [EN] A color string as CSS, or '' when it is not "#RGB", "#RRGGBB" or "#RRGGBBAA" (B19).
 * [CN] 颜色字符串转为 CSS；不是 "#RGB"、"#RRGGBB" 或 "#RRGGBBAA" 时返回 ''（B19）。
 */
function cylColor(value) {
  return typeof value === 'string' && CYL_COLOR_PATTERN.test(value.trim()) ? value.trim() : '';
}

/**
 * [EN] An array from an array or an array-like object ({"0": …, "1": …}): the base library may hand an array nested
 *      in an Object property to a component as such an object. null for anything else.
 * [CN] 从数组或类数组对象（{"0": …, "1": …}）得到数组：基础库可能把 Object 属性中嵌套的数组以这种对象传给组件。
 *      其他值返回 null。
 */
function cylArray(value) {
  if (Array.isArray(value)) {
    return value;
  }
  if (!value || typeof value !== 'object') {
    return null;
  }
  const keys = Object.keys(value);
  if (keys.length === 0 || !keys.every((key) => /^\d+$/.test(key))) {
    return null;
  }
  return keys.map(Number).sort((a, b) => a - b).map((key) => value[key]);
}

/**
 * [EN] Numbers from "{a, b, …}", "a, b", [a, b] or a dictionary with the given names; null when invalid.
 * [CN] 从 "{a, b, …}"、"a, b"、[a, b] 或带指定名称的字典中取出数字；无效时返回 null。
 */
function cylNumbers(value, names) {
  let list = cylArray(value);
  if (!list && typeof value === 'string') {
    list = value.replace(/[{}[\]\s]/g, '').split(',').filter((part) => part !== '');
  } else if (!list && value && typeof value === 'object') {
    list = names.map((name) => value[name]);
  }
  if (!list || list.length !== names.length) {
    return null;
  }
  const numbers = list.map(Number);
  return numbers.every(Number.isFinite) ? numbers : null;
}

/**
 * [EN] UIEdgeInsets as {top, left, bottom, right}; zero when invalid.
 * [CN] UIEdgeInsets，返回 {top, left, bottom, right}；无效时为 0。
 */
function cylInsets(value) {
  const numbers = cylNumbers(value, ['top', 'left', 'bottom', 'right']) || [0, 0, 0, 0];
  return { top: numbers[0], left: numbers[1], bottom: numbers[2], right: numbers[3] };
}

/**
 * [EN] UIOffset as {horizontal, vertical}; zero when invalid.
 * [CN] UIOffset，返回 {horizontal, vertical}；无效时为 0。
 */
function cylOffset(value) {
  const numbers = cylNumbers(value, ['horizontal', 'vertical']) || [0, 0];
  return { horizontal: numbers[0], vertical: numbers[1] };
}

/**
 * [EN] CGSize as {width, height}; null when invalid or not above 0.
 * [CN] CGSize，返回 {width, height}；无效或不大于 0 时返回 null。
 */
function cylSize(value) {
  const numbers = cylNumbers(value, ['width', 'height']);
  return numbers && numbers[0] > 0 && numbers[1] > 0 ? { width: numbers[0], height: numbers[1] } : null;
}

/**
 * [EN] A list of strings from an array or one comma-separated string.
 * [CN] 从数组或逗号分隔的字符串中得到字符串列表。
 */
function cylStringList(value) {
  const list = cylArray(value) || (typeof value === 'string' ? value.split(',') : []);
  return list.map((item) => String(item).trim()).filter((item) => item !== '');
}

/**
 * [EN] A boolean from true / false, yes / no, 1 / 0; `fallback` otherwise.
 * [CN] 从 true / false、yes / no、1 / 0 得到布尔值；否则返回 `fallback`。
 */
function cylBool(value, fallback) {
  if (typeof value === 'boolean') {
    return value;
  }
  const text = String(value).trim().toLowerCase();
  if (['true', 'yes', '1'].includes(text)) {
    return true;
  }
  if (['false', 'no', '0'].includes(text)) {
    return false;
  }
  return fallback;
}

/**
 * [EN] -1, 0 or 1, comparing "1.2.10" and "1.10" number by number (B24).
 * [CN] 逐段按数字比较 "1.2.10" 与 "1.10"，返回 -1、0 或 1（B24）。
 */
function cylCompareVersions(left, right) {
  const a = String(left).split('.').map((part) => Number.parseInt(part, 10) || 0);
  const b = String(right).split('.').map((part) => Number.parseInt(part, 10) || 0);
  for (let index = 0; index < Math.max(a.length, b.length); index += 1) {
    const difference = (a[index] || 0) - (b[index] || 0);
    if (difference !== 0) {
      return difference > 0 ? 1 : -1;
    }
  }
  return 0;
}

/**
 * [EN] Whether a tab is shown here: `CYLTabBarItemPlatforms` names this platform (or is missing), and the app is not
 *      older than `CYLTabBarItemMinimumAppVersion` (an unknown app version, as in the DevTools, passes) (B22).
 * [CN] Tab 是否在此显示：`CYLTabBarItemPlatforms` 包含本平台（或未设置），且 App 版本不低于
 *      `CYLTabBarItemMinimumAppVersion`（未知的 App 版本，例如在开发者工具中，视为通过）（B22）。
 */
function cylIsItemEligible(attributes, environment) {
  const platforms = cylStringList(attributes.CYLTabBarItemPlatforms).map((name) => name.toLowerCase());
  if (platforms.length > 0 && !platforms.some((name) => CYL_PLATFORM_NAMES.has(name))) {
    return false;
  }
  const minimum = attributes.CYLTabBarItemMinimumAppVersion;
  if (minimum && environment.appVersion && cylCompareVersions(environment.appVersion, minimum) < 0) {
    return false;
  }
  return true;
}

/**
 * [EN] An image route as a path the <image> tag loads, or '' when it cannot be resolved:
 *      - "system:<name>": looked up in `environment.symbols` (an SF Symbol has no mini program counterpart);
 *      - http(s) URLs and absolute package paths ("/…") as they are;
 *      - other names and relative paths under `environment.imageBasePath`.
 * [CN] 把图片路由转为 <image> 可加载的路径，无法解析时返回 ''：
 *      - "system:<名称>"：在 `environment.symbols` 中查找（SF Symbol 在小程序中没有对应物）；
 *      - http(s) URL 与以 "/" 开头的代码包路径保持不变；
 *      - 其他名称与相对路径放在 `environment.imageBasePath` 之下。
 */
function cylImagePath(route, environment) {
  if (typeof route !== 'string' || route.trim() === '') {
    return '';
  }
  const value = route.trim();
  if (value.startsWith('system:')) {
    return environment.symbols?.[value.slice('system:'.length)] || '';
  }
  if (/^(https?:\/\/|data:)/.test(value) || value.startsWith('/')) {
    return value;
  }
  const base = environment.imageBasePath || '';
  return base ? `${base.replace(/\/$/, '')}/${value}` : value;
}

/**
 * [EN] A title through the configuration's localization table (`environment.strings`), as the iOS library does with
 *      `CYLTabBarControllerLocalization`; the title itself when the table has no entry.
 * [CN] 通过配置的本地化表（`environment.strings`）翻译标题，与 iOS 库的 `CYLTabBarControllerLocalization` 相同；
 *      表中没有时返回标题本身。
 */
function cylLocalizedTitle(title, environment) {
  if (typeof title !== 'string' && typeof title !== 'number') {
    return '';
  }
  const text = String(title);
  return environment.strings?.[text] || text;
}

/**
 * [EN] The skins of `CYLTabBarControllerThemes`, as {identifier: values}, from the dictionary form or the list form
 *      `[{CYLTabBarThemeIdentifier, CYLTabBarThemeValues}]`.
 * [CN] `CYLTabBarControllerThemes` 中的皮肤，返回 {标识: 取值}，支持字典写法与列表写法
 *      `[{CYLTabBarThemeIdentifier, CYLTabBarThemeValues}]`。
 */
function cylThemes(value) {
  const themes = {};
  const list = cylArray(value);
  if (list) {
    list.forEach((entry) => {
      if (entry && typeof entry.CYLTabBarThemeIdentifier === 'string' && entry.CYLTabBarThemeValues) {
        themes[entry.CYLTabBarThemeIdentifier] = entry.CYLTabBarThemeValues;
      }
    });
  } else if (value && typeof value === 'object') {
    Object.keys(value).forEach((identifier) => {
      if (value[identifier] && typeof value[identifier] === 'object') {
        themes[identifier] = value[identifier];
      }
    });
  }
  return themes;
}

/**
 * [EN] The identifier of the skin in use: the dark skin in Dark Mode, otherwise `CYLTabBarControllerThemeIdentifier`,
 *      otherwise the first skin alphabetically; '' without skins.
 * [CN] 当前使用的皮肤标识：深色模式下用深色皮肤，否则用 `CYLTabBarControllerThemeIdentifier`，否则按字母顺序的第一个；
 *      没有皮肤时返回 ''。
 */
function cylActiveThemeIdentifier(configuration, themes, isDark, requested) {
  const identifiers = Object.keys(themes).sort((a, b) => String(a).localeCompare(String(b)));
  if (identifiers.length === 0) {
    return '';
  }
  if (requested && themes[requested]) {
    return requested;
  }
  const dark = configuration.CYLTabBarControllerDarkThemeIdentifier;
  if (isDark && dark && themes[dark]) {
    return dark;
  }
  const light = configuration.CYLTabBarControllerThemeIdentifier;
  return light && themes[light] ? light : identifiers[0];
}

/**
 * [EN] Whether the bar is dark: `CYLTabBarControllerUserInterfaceStyle` (light, dark, system), the system theme for
 *      "system" or a missing value.
 * [CN] TabBar 是否为深色：取 `CYLTabBarControllerUserInterfaceStyle`（light、dark、system），"system" 或未设置时跟随系统。
 */
function cylIsDark(configuration, systemTheme) {
  const style = String(configuration.CYLTabBarControllerUserInterfaceStyle || 'system').toLowerCase();
  if (style === 'light' || style === 'dark') {
    return style === 'dark';
  }
  return systemTheme === 'dark';
}

/** [EN] The skin value that styles the bar itself (iOS `CYLTabBarUserInterfaceStyle`). [CN] 设置 TabBar 自身样式的皮肤值（iOS 的 `CYLTabBarUserInterfaceStyle`）。 */
const CYL_SKIN_USER_INTERFACE_STYLE = 'CYLTabBarUserInterfaceStyle';

/**
 * [EN] The interface style the skin gives the tab bar: 'light', 'dark', or '' (the bar follows the app). The skin's own value, else the
 *      base skin's; without either, the skin named by `CYLTabBarControllerDarkThemeIdentifier` is dark. "system" or another value is ''.
 *      It styles the bar only: which skin the system theme chooses does not change.
 * [CN] 皮肤赋予 TabBar 的界面样式：'light'、'dark' 或 ''（TabBar 跟随应用）。取皮肤自身的值，否则取基础皮肤的值；两者都没有时，
 *      `CYLTabBarControllerDarkThemeIdentifier` 指定的皮肤为深色。"system" 或其他值为 ''。只影响 TabBar：系统主题选择哪个皮肤不变。
 */
function cylSkinUserInterfaceStyle(configuration, themes, identifier) {
  const theme = themes[identifier];
  if (!theme) {
    return '';
  }
  const identifiers = Object.keys(themes).sort((a, b) => String(a).localeCompare(String(b)));
  const baseIdentifier = configuration.CYLTabBarControllerThemeIdentifier;
  const base = themes[themes[baseIdentifier] ? baseIdentifier : identifiers[0]];
  const value = theme[CYL_SKIN_USER_INTERFACE_STYLE] ?? base[CYL_SKIN_USER_INTERFACE_STYLE];
  if (value === undefined || value === null) {
    // [EN] One skin named as both the base and the dark one is kept in either system theme; that says nothing about its colors.
    // [CN] 同时被指定为基础皮肤与深色皮肤的皮肤，用于任一系统主题；这并不说明它的配色是深色。
    return identifier === configuration.CYLTabBarControllerDarkThemeIdentifier && identifier !== baseIdentifier ? 'dark' : '';
  }
  const style = String(value).toLowerCase();
  return style === 'light' || style === 'dark' ? style : '';
}

/**
 * [EN] An animation file route as a path: http(s) URLs and absolute package paths ("/…") as they are, a file name
 *      or a relative path under `environment.animationBasePath` (the iOS "file name in the main bundle"); '' when empty.
 * [CN] 把动画文件路由转为路径：http(s) URL 与以 "/" 开头的包内路径保持不变，文件名或相对路径放在
 *      `environment.animationBasePath` 之下（对应 iOS 的「main bundle 中的文件名」）；为空时返回 ''。
 */
function cylAnimationPath(route, environment) {
  if (typeof route !== 'string' || route.trim() === '') {
    return ''
  }
  const value = route.trim().split('#')[0]
  if (/^https?:\/\//.test(value) || value.startsWith('/')) {
    return value
  }
  const base = environment.animationBasePath || ''
  return base ? `${base.replace(/\/$/, '')}/${value}` : value
}

/**
 * [EN] keypath -> color, keeping valid colors only; null when none is left.
 * [CN] keypath -> 颜色，只保留有效颜色；没有剩余时返回 null。
 */
function cylColorMap(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    return null
  }
  const colors = {}
  Object.keys(value).forEach((keypath) => {
    if (cylColor(value[keypath])) {
      colors[keypath] = value[keypath]
    }
  })
  return Object.keys(colors).length > 0 ? colors : null
}

/**
 * [EN] The Lottie icon of a tab, or null: CYLTabBarLottieURL / CYLTabBarLottieDarkURL / CYLTabBarLottieSize /
 *      CYLTabBarLottieDarkColors / CYLTabBarLottieLoopsWhenUnselected, then the generic keys CYLTabBarAnimationURL,
 *      CYLTabBarAnimationFilePath (and their Dark variants), CYLTabBarAnimationSize, CYLTabBarAnimationColors /
 *      CYLTabBarAnimationDarkColors when the file is a .json (the file type picks the library, as on iOS).
 * [CN] Tab 的 Lottie 图标，没有时返回 null：先读 CYLTabBarLottieURL / CYLTabBarLottieDarkURL / CYLTabBarLottieSize /
 *      CYLTabBarLottieDarkColors / CYLTabBarLottieLoopsWhenUnselected，再读通用键 CYLTabBarAnimationURL、
 *      CYLTabBarAnimationFilePath（及其 Dark 版本）、CYLTabBarAnimationSize、CYLTabBarAnimationColors /
 *      CYLTabBarAnimationDarkColors，前提是文件为 .json（与 iOS 一样由文件类型决定动画库）。
 */
function cylLottie(attributes, environment) {
  return cylAnimationIcon(attributes, environment, 'Lottie', /\.json(\?|#|$)/i)
}

/**
 * [EN] The PAG icon of a tab, or null: CYLTabBarPAGURL / CYLTabBarPAGFilePath (and their Dark variants),
 *      CYLTabBarPAGSize, then the generic animation keys when the file is a .pag.
 * [CN] Tab 的 PAG 图标，没有时返回 null：先读 CYLTabBarPAGURL / CYLTabBarPAGFilePath（及其 Dark 版本）、
 *      CYLTabBarPAGSize，再读文件为 .pag 的通用动画键。
 */
function cylPAG(attributes, environment) {
  return cylAnimationIcon(attributes, environment, 'PAG', /\.pag(\.bin)?(\?|#|$)/i)
}

/**
 * [EN] The Rive icon of a tab, or null: CYLTabBarRiveURL / CYLTabBarRiveFilePath (and their Dark variants),
 *      CYLTabBarRiveSize, CYLTabBarRiveDarkColors, then the generic animation keys when the file is a .riv.
 * [CN] Tab 的 Rive 图标，没有时返回 null：先读 CYLTabBarRiveURL / CYLTabBarRiveFilePath（及其 Dark 版本）、
 *      CYLTabBarRiveSize、CYLTabBarRiveDarkColors，再读文件为 .riv 的通用动画键。
 */
function cylRive(attributes, environment) {
  return cylAnimationIcon(attributes, environment, 'Rive', /\.riv(\.bin)?(\?|#|$)/i)
}

/**
 * [EN] FIX: issue #415. The SVGA icon of a tab, or null: CYLTabBarSVGAURL / CYLTabBarSVGAFilePath (and their Dark
 *      variants), CYLTabBarSVGASize, then the generic animation keys when the file is a .svga (a package copy ends in
 *      .svga.bin). Played by cyl-animated-item-svga-miniprogram through the `cyl-svga-view` generic.
 * [CN] FIX: issue #415。Tab 的 SVGA 图标，没有时返回 null：先读 CYLTabBarSVGAURL / CYLTabBarSVGAFilePath（及其 Dark 版本）、
 *      CYLTabBarSVGASize，再读文件为 .svga 的通用动画键（包内副本以 .svga.bin 结尾）。由 cyl-animated-item-svga-miniprogram 通过泛型
 *      `cyl-svga-view` 播放。
 */
function cylSVGA(attributes, environment) {
  return cylAnimationIcon(attributes, environment, 'SVGA', /\.svga(\.bin)?(\?|#|$)/i)
}

/**
 * [EN] A percent-decoded fragment value; a value that cannot be decoded (a stray "%") is kept as written, so one bad value never
 *      throws out of the configuration reader.
 * [CN] 百分号解码后的 fragment 值；无法解码的值（例如单独的 "%"）保持原样，一个坏值不会让配置读取抛出异常。
 */
function cylDecodeFragmentValue(value) {
  try {
    return decodeURIComponent(value)
  } catch {
    return value
  }
}

/**
 * [EN] The options of an animation route: its fragment, plus CYLTabBarAnimationOptions (option name -> string; numbers
 *      become strings; not a dictionary: ignored, B28), as "name=value&…"; '' without any.
 * [CN] 动画路由的选项：其 fragment，加上 CYLTabBarAnimationOptions（选项名 -> 字符串；数字转为字符串；不是字典时忽略，
 *      B28），写成 "name=value&…"；没有时返回 ''。
 */
function cylAnimationFragment(route, extra) {
  const options = {}
  const index = String(route).indexOf('#')
  if (index >= 0) {
    String(route).slice(index + 1).split('&').forEach((pair) => {
      const [key, value] = pair.split('=')
      if (key && value !== undefined) {
        options[key] = cylDecodeFragmentValue(value)
      }
    })
  }
  if (extra && typeof extra === 'object' && !Array.isArray(extra)) {
    Object.keys(extra).forEach((key) => {
      if (typeof extra[key] === 'string' || typeof extra[key] === 'number') {
        options[key] = String(extra[key])
      }
    })
  }
  return Object.keys(options).map((key) => `${key}=${encodeURIComponent(options[key])}`).join('&')
}

/**
 * [EN] A "name=value&…" fragment as an object (values decoded); {} for ''.
 * [CN] 把 "name=value&…" fragment 转为对象（值已解码）；'' 时返回 {}。
 */
function cylFragmentOptions(fragment) {
  const options = {}
  String(fragment || '').split('&').forEach((pair) => {
    const [key, value] = pair.split('=')
    if (key && value !== undefined) {
      options[key] = cylDecodeFragmentValue(value)
    }
  })
  return options
}

/**
 * [EN] A `tint` option: "title" (when allowed) or a color as cylColor reads it; '' otherwise.
 * [CN] `tint` 选项："title"（允许时）或 cylColor 能读取的颜色；否则返回 ''。
 */
function cylTintOption(value, allowsTitle) {
  const text = String(value === undefined || value === null ? '' : value).trim()
  // [EN] "title" is case-sensitive, as on every platform. [CN] "title" 区分大小写，各平台相同。
  if (allowsTitle && text === 'title') {
    return 'title'
  }
  return cylColor(text) || ''
}

/**
 * [EN] The animated icon of one library: its own keys (CYLTabBar<Library>URL / FilePath / DarkURL / DarkFilePath /
 *      Size / DarkColors; Lottie also LoopsWhenUnselected), then the generic CYLTabBarAnimation… keys whose file has
 *      the library's file type.
 * [CN] 某个动画库的动画图标：先读它自己的键（CYLTabBar<库>URL / FilePath / DarkURL / DarkFilePath / Size / DarkColors；
 *      Lottie 另有 LoopsWhenUnselected），再读文件类型属于该库的通用 CYLTabBarAnimation… 键。
 */
function cylAnimationIcon(attributes, environment, library, pattern) {
  const ofType = (route) => typeof route === 'string' && pattern.test(route.trim())
  const own = (suffix) => attributes[`CYLTabBar${library}${suffix}`]
  const generic = [attributes.CYLTabBarAnimationURL, attributes.CYLTabBarAnimationFilePath].find(ofType)
  const path = cylAnimationPath(own('URL'), environment) || cylAnimationPath(own('FilePath'), environment)
    || cylAnimationPath(generic, environment)
  if (!path) {
    return null
  }
  const genericDark = [attributes.CYLTabBarAnimationDarkURL, attributes.CYLTabBarAnimationDarkFilePath].find(ofType)
  const size = cylSize(own('Size')) || cylSize(attributes.CYLTabBarAnimationSize)
  // [EN] Rive reads its options (artboard, state machine, input…) from the fragment, as CYLTabBarAnimationURLWithOptions()
  //      writes them on iOS; CYLTabBarAnimationOptions adds to them. [CN] Rive 从 fragment 读取选项（画板、状态机、输入…），
  //      与 iOS 的 CYLTabBarAnimationURLWithOptions() 写入方式相同；CYLTabBarAnimationOptions 会补充这些选项。
  const route = [own('URL'), own('FilePath'), generic].find((value) => typeof value === 'string' && value.trim() !== '') || ''
  const fragment = cylAnimationFragment(route, attributes.CYLTabBarAnimationOptions)
  // [EN] `tint` ("title" or a color) and `darkTint` (a color for a dark bar), from the fragment or CYLTabBarAnimationOptions,
  //      as on iOS (CYLTabBarAnimationOptionTint) and HarmonyOS; cyl-tab-bar-item resolves "title" per state.
  // [CN] `tint`（"title" 或颜色）与 `darkTint`（深色 TabBar 的颜色），来自 fragment 或 CYLTabBarAnimationOptions，与 iOS
  //      （CYLTabBarAnimationOptionTint）和鸿蒙一致；"title" 由 cyl-tab-bar-item 按状态解析。
  const tintOptions = cylFragmentOptions(fragment)
  const tint = cylTintOption(tintOptions.tint, true)
  const darkTint = cylTintOption(tintOptions.darkTint, false)
  // [EN] The `renderingMode` option (automatic | alwaysTemplate | alwaysOriginal, case-insensitive), '' when absent or unknown. [CN] `renderingMode` 选项，缺失或未知时为 ''。
  const renderingMode = { automatic: 'automatic', alwaystemplate: 'alwaysTemplate', alwaysoriginal: 'alwaysOriginal' }[String(tintOptions.renderingMode || '').trim().toLowerCase()] || ''
  return {
    library: library.toLowerCase(),
    renderingMode,
    tint,
    darkTint,
    path: library === 'Rive' && fragment ? `${path}#${fragment}` : path,
    darkPath: cylAnimationPath(own('DarkURL'), environment) || cylAnimationPath(own('DarkFilePath'), environment)
      || cylAnimationPath(genericDark, environment),
    width: size ? size.width : 28,
    height: size ? size.height : 28,
    colors: cylColorMap(attributes.CYLTabBarAnimationColors),
    darkColors: cylColorMap(own('DarkColors')) || cylColorMap(attributes.CYLTabBarAnimationDarkColors),
    loopsWhenUnselected: cylBool(attributes.CYLTabBarLottieLoopsWhenUnselected, false),
  }
}

/**
 * [EN] The GIF icon of a tab (CYLTabBarGIFURL / CYLTabBarGIFFilePath and their Dark variants, or a generic animation
 *      key with a .gif file), shown while the tab is selected; '' without one.
 * [CN] Tab 的 GIF 图标（CYLTabBarGIFURL / CYLTabBarGIFFilePath 及其 Dark 版本，或文件为 .gif 的通用动画键），在 Tab
 *      选中时显示；没有时返回 ''。
 */
function cylGIF(attributes, environment, isDark) {
  const isGIF = (route) => typeof route === 'string' && /\.gif(\?|#|$)/i.test(route.trim())
  const light = [attributes.CYLTabBarGIFURL, attributes.CYLTabBarGIFFilePath, attributes.CYLTabBarAnimationURL,
    attributes.CYLTabBarAnimationFilePath].find(isGIF)
  const dark = [attributes.CYLTabBarGIFDarkURL, attributes.CYLTabBarGIFDarkFilePath, attributes.CYLTabBarAnimationDarkURL,
    attributes.CYLTabBarAnimationDarkFilePath].find(isGIF)
  return cylAnimationPath(isDark && dark ? dark : light, environment)
}

const CYL_FONT_WEIGHTS = {
  ultralight: 100, thin: 200, light: 300, regular: 400, medium: 500, semibold: 600, bold: 700, heavy: 800, black: 900,
};

/**
 * [EN] The {name, size, weight} of a CYLTabBarItemTitleFont value (size NaN when there is none).
 * [CN] CYLTabBarItemTitleFont 值的 {name, size, weight}（没有字号时 size 为 NaN）。
 */
function cylFontParts(value) {
  let name = '';
  let size = Number.NaN;
  let weight = '';
  if (typeof value === 'number' || (typeof value === 'string' && /^\s*\d+(\.\d+)?\s*$/.test(value))) {
    size = Number(value);
  } else if (typeof value === 'string' && value.includes(':')) {
    const index = value.lastIndexOf(':');
    const head = value.slice(0, index).trim();
    size = Number(value.slice(index + 1));
    if (CYL_FONT_WEIGHTS[head.toLowerCase()]) {
      weight = head.toLowerCase();
    } else {
      name = head;
    }
  } else if (value && typeof value === 'object') {
    name = typeof value.name === 'string' ? value.name : '';
    size = Number(value.size);
    weight = typeof value.weight === 'string' ? value.weight.toLowerCase() : '';
  }
  return { name, size, weight };
}

/**
 * [EN] CYLTabBarItemTitleFont as CSS: a number (size), "bold:15" (a weight and a size), "Menlo-Regular:12" (a font name
 *      and a size) or {name, size, weight}; size 1–200; '' when invalid (B20).
 * [CN] 把 CYLTabBarItemTitleFont 转为 CSS：数字（字号）、"bold:15"（字重与字号）、"Menlo-Regular:12"（字体名与字号）或
 *      {name, size, weight}；字号 1–200；无效时返回 ''（B20）。
 */
function cylFont(value) {
  const { name, size, weight } = cylFontParts(value);
  if (!Number.isFinite(size) || size < 1 || size > 200) {
    return '';
  }
  return `font-size: ${size}px; line-height: ${Math.round(size * 1.2)}px;`
    + (CYL_FONT_WEIGHTS[weight] ? ` font-weight: ${CYL_FONT_WEIGHTS[weight]};` : '')
    + (name ? ` font-family: "${name.replaceAll('"', '')}";` : '');
}

/**
 * [EN] CYLTabBarItemIconRenderingMode / CYLTabBarControllerIconRenderingMode: "template", "original" or "automatic"
 *      (case-insensitive); '' when missing or invalid.
 * [CN] CYLTabBarItemIconRenderingMode / CYLTabBarControllerIconRenderingMode："template"、"original" 或 "automatic"
 *      （不区分大小写）；缺失或无效时返回 ''。
 */
function cylRenderingMode(value) {
  const mode = String(value || '').trim().toLowerCase();
  return ['template', 'original', 'automatic'].includes(mode) ? mode : '';
}

/**
 * [EN] The text of a badge value: a string as it is, a whole number without a fraction (5 and 5.0 -> "5"), anything else "".
 * [CN] 角标值的文字：字符串原样使用，整数不带小数（5 与 5.0 -> "5"），其他为 ""。
 */
function cylBadgeValueText(value) {
  if (typeof value === 'string') return value;
  if (typeof value === 'number' && Number.isFinite(value)) return Number.isInteger(value) ? String(Math.trunc(value)) : String(value);
  return '';
}

/**
 * [EN] The badge a tab or plus button map sets at initialization (docs/Configuration-File.md, "Badges in a configuration"):
 *      `CYLTabBarItemBadgeValue` ("" none, "dot" a red dot, else the text; a number becomes its text) and `CYLTabBarItemBadgeAttributes`
 *      (the `CYLBadgeAttributeKey` keys; the value wins over its `value`). `animation`: `CYLTabBarControllerBadgeAnimationType`, used when the
 *      style has none (never for a dot). null when the map sets neither key. Returns {value, attributes}, the arguments of `cylShowBadgeValue`.
 * [CN] Tab 或 PlusButton map 在初始化时设置的角标（docs/Configuration-File.md，“配置中的角标”）：`CYLTabBarItemBadgeValue`（"" 无，"dot" 红点，
 *      其他为文字；数字转为文字）与 `CYLTabBarItemBadgeAttributes`（`CYLBadgeAttributeKey` 的键；前者优先于其中的 `value`）。`animation`：
 *      `CYLTabBarControllerBadgeAnimationType`，样式中没有动画时使用（红点除外）。两个键都没有时为 null。返回 {value, attributes}，即 `cylShowBadgeValue` 的参数。
 */
function cylConfigurationBadge(attributes, animation) {
  if (!attributes || typeof attributes !== 'object') return null;
  const value = attributes.CYLTabBarItemBadgeValue;
  const map = attributes.CYLTabBarItemBadgeAttributes;
  const hasValue = value !== undefined && value !== null;
  const hasMap = map && typeof map === 'object' && !Array.isArray(map);
  if (!hasValue && !hasMap) return null;
  const style = hasMap ? { ...map } : {};
  const text = cylBadgeValueText(hasValue ? value : style.value);
  delete style.value;
  // [EN] A dot animates only with an animation of its own, as on iOS and Android. [CN] 红点仅在自身指定动画时播放，与 iOS、Android 相同。
  if (style.animation === undefined && text !== 'dot' && typeof animation === 'string' && animation) style.animation = animation;
  return { value: text === 'dot' ? '•' : text, attributes: style };
}

/**
 * [EN] An offset "{x, y}" from "{x, y}", [x, y] or {horizontal, vertical}; '' when it is none of them.
 * [CN] 由 "{x, y}"、[x, y] 或 {horizontal, vertical} 得到 "{x, y}"；都不是时为 ''。
 */
function cylOffsetText(value) {
  const numbers = value === undefined || value === null ? null : cylNumbers(value, ['horizontal', 'vertical']);
  return numbers ? `{${numbers[0]}, ${numbers[1]}}` : '';
}

/**
 * [EN] The rows of the long press card of a tab or the plus button (key `CYLTabBarItemLongPressItems`, the alias `longPressItems` is also read and the
 *      key wins when both are set; docs/Tab-Card.md "Item model"): the plain objects with an identifier and a title (strings, empty ones too), in order; a row lacking either is dropped. The title is localized as a tab's, the image resolved as a tab's; `kind` is 'create' or else 'normal'; `enabled` is
 *      true unless false. Anything that is no list leaves no row (an index-keyed object counts as a list, as the base library hands nested arrays over).
 * [CN] Tab 或 PlusButton 的长按卡片的行（键为 `CYLTabBarItemLongPressItems`，别名 `longPressItems` 同样会被读取，两者同时设置时以键为准；docs/Tab-Card.md「Item model」）：带 identifier 与 title 的普通对象（字符串，空字符串也算），按顺序保留，缺少其一的行被丢弃。标题与 Tab 一样本地化，
 *      图片与 Tab 一样解析；`kind` 为 'create' 否则为 'normal'；除非为 false，`enabled` 为 true。不是列表的值不产生任何行（以索引为键的对象算作列表，基础库会这样传递嵌套数组）。
 */
function cylLongPressItems(value, environment) {
  const list = cylArray(value);
  if (!list) {
    return [];
  }
  return list
    .filter((entry) => entry && typeof entry === 'object' && !Array.isArray(entry) && typeof entry.title === 'string' && typeof entry.identifier === 'string')
    .map((entry) => ({
      identifier: entry.identifier,
      title: cylLocalizedTitle(entry.title, environment),
      image: cylImagePath(entry.image, environment),
      showsUnreadDot: entry.showsUnreadDot === true,
      kind: entry.kind === 'create' ? 'create' : 'normal',
      enabled: entry.enabled !== false,
    }));
}

/**
 * [EN] One tab, or the plus button, as render data.
 * [CN] 一个 Tab 或 PlusButton 的渲染数据。
 */
function cylItem(attributes, environment, theme, defaults) {
  const identifier = String(attributes.CYLTabBarItemIdentifier || '');
  const pageIdentifier = String(attributes.CYLTabBarItemPageIdentifier || '') || identifier;
  const title = cylLocalizedTitle(attributes.CYLTabBarItemTitle, environment);
  const selectedTitle = cylLocalizedTitle(attributes.CYLTabBarItemSelectedTitle, environment) || title;
  // [EN] While the bar is dark, `CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage` replace the images, as on iOS and Android.
  // [CN] TabBar 为深色时，`CYLTabBarItemDarkImage` / `CYLTabBarItemSelectedDarkImage` 替换图片，与 iOS、Android 一致。
  const styled = (light, dark) => cylImagePath((environment.isDark && attributes[dark]) || attributes[light], environment);
  const image = styled('CYLTabBarItemImage', 'CYLTabBarItemDarkImage');
  const imageInsets = attributes.CYLTabBarItemImageInsets === undefined
    ? defaults.imageInsets
    : cylInsets(attributes.CYLTabBarItemImageInsets);
  const titleOffset = attributes.CYLTabBarItemTitlePositionAdjustment === undefined
    ? defaults.titleOffset
    : cylOffset(attributes.CYLTabBarItemTitlePositionAdjustment);
  return {
    identifier,
    pageIdentifier,
    pageParameters: attributes.CYLTabBarItemPageParameters && typeof attributes.CYLTabBarItemPageParameters === 'object'
      ? attributes.CYLTabBarItemPageParameters
      : null,
    title,
    selectedTitle,
    longPressItems: cylLongPressItems(attributes.CYLTabBarItemLongPressItems !== undefined ? attributes.CYLTabBarItemLongPressItems : attributes.longPressItems, environment),
    image,
    selectedImage: styled('CYLTabBarItemSelectedImage', 'CYLTabBarItemSelectedDarkImage') || image,
    titleColor: cylColor(attributes.CYLTabBarItemTitleColor) || cylColor(theme.CYLTabBarItemTitleColor),
    selectedTitleColor: cylColor(attributes.CYLTabBarItemSelectedTitleColor)
      || cylColor(theme.CYLTabBarItemSelectedTitleColor),
    backgroundColor: cylColor(attributes.CYLTabBarItemBackgroundColor) || cylColor(theme.CYLTabBarItemBackgroundColor),
    selectedBackgroundColor: cylColor(attributes.CYLTabBarItemSelectedBackgroundColor)
      || cylColor(theme.CYLTabBarItemSelectedBackgroundColor),
    imageInsets,
    titleOffset,
    imageStyle: cylTranslateStyle((imageInsets.left - imageInsets.right) / 2, (imageInsets.top - imageInsets.bottom) / 2),
    titleStyle: cylTranslateStyle(titleOffset.horizontal, titleOffset.vertical),
    accessibilityLabel: String(attributes.CYLTabBarItemAccessibilityLabel || '') || title || identifier,
    accessibilityHint: String(attributes.CYLTabBarItemAccessibilityHint || ''),
    accessibilityIdentifier: String(attributes.CYLTabBarItemAccessibilityIdentifier || '') || identifier,
    lottie: cylLottie(attributes, environment) || cylPAG(attributes, environment) || cylRive(attributes, environment)
      || cylSVGA(attributes, environment),
    gif: cylGIF(attributes, environment, Boolean(environment.isDark)),
    titleFontStyle: cylFont(attributes.CYLTabBarItemTitleFont),
    selectedTitleFontStyle: cylFont(attributes.CYLTabBarItemSelectedTitleFont) || cylFont(attributes.CYLTabBarItemTitleFont),
    imageSize: cylSize(attributes.CYLTabBarItemImageURLSize),
    // [EN] The badge of the file, shown once per configuration by the component. [CN] 文件中的角标，由组件对每份配置显示一次。
    configurationBadge: cylConfigurationBadge(attributes, defaults.badgeAnimationType),
    ...cylIconTint(attributes, environment, theme, defaults),
  };
}

/**
 * [EN] The icon colors of a tab (#787): with "template" the image is tinted with the state's color, with "original"
 *      it keeps its colors, with "automatic" (or nothing) only a "system:" image (a template image on iOS) is a
 *      template. An image from a URL is never tinted. Each state is decided by the image it shows (the dark one while
 *      the bar is dark; the selected state falls back to the unselected image). A template without a color takes the bar
 *      tint (`templateIcon` / `selectedTemplateIcon`, applied by the tab bar). Colors: the tab's
 *      CYLTabBarItemIconColor / CYLTabBarItemSelectedIconColor, then CYLTabBarControllerIconColor /
 *      CYLTabBarControllerSelectedIconColor, then the skin's values.
 * [CN] Tab 的图标颜色（#787）："template" 用当前状态的颜色给图片着色，"original" 保持原色，"automatic"（或未设置）
 *      只把 "system:" 图片（iOS 上的模板图片）当作模板。网络图片从不着色。每种状态按其实际显示的图片判定（TabBar 为深色时取深色图片；
 *      选中状态没有图片时用未选中图片）。没有颜色的模板图标取 TabBar 着色（`templateIcon` / `selectedTemplateIcon`，由 TabBar 处理）。颜色依次取 Tab 的 CYLTabBarItemIconColor / CYLTabBarItemSelectedIconColor，
 *      CYLTabBarControllerIconColor / CYLTabBarControllerSelectedIconColor，以及皮肤中的值。
 */
function cylIconTint(attributes, environment, theme, defaults) {
  const mode = cylRenderingMode(attributes.CYLTabBarItemIconRenderingMode) || defaults.iconRenderingMode || 'automatic';
  const iconColor = cylColor(attributes.CYLTabBarItemIconColor) || defaults.iconColor || cylColor(theme.CYLTabBarItemIconColor);
  const selectedIconColor = cylColor(attributes.CYLTabBarItemSelectedIconColor) || defaults.selectedIconColor
    || cylColor(theme.CYLTabBarItemSelectedIconColor);
  // [EN] "automatic" tints only what iOS draws as a template: SF Symbols ("system:" images). iOS keeps a URL icon original.
  // [CN] "automatic" 只给 iOS 按模板绘制的图片着色：SF Symbol（"system:" 图片）。iOS 的网络图标保持原图。
  const source = (light, dark) => String((environment.isDark && attributes[dark]) || attributes[light] || '').trim();
  const image = source('CYLTabBarItemImage', 'CYLTabBarItemDarkImage');
  const selectedImage = source('CYLTabBarItemSelectedImage', 'CYLTabBarItemSelectedDarkImage') || image;
  const isTemplate = (name) => !/^[a-z][a-z0-9+.-]*:\/\//i.test(name)
    && (mode === 'template' || (mode === 'automatic' && name.startsWith('system:')));
  const templateIcon = isTemplate(image);
  const selectedTemplateIcon = isTemplate(selectedImage);
  return {
    iconRenderingMode: mode,
    templateIcon,
    selectedTemplateIcon,
    iconTint: templateIcon ? iconColor : '',
    // [EN] As iOS: without a selected color the selected state takes the bar tint, not the unselected color.
    // [CN] 与 iOS 一致：没有选中颜色时，选中状态取 TabBar 着色，而不是未选中的颜色。
    selectedIconTint: selectedTemplateIcon ? selectedIconColor : '',
    // [EN] The icon colors in every rendering mode, for the placeholder. [CN] 任何渲染模式下的图标颜色，供占位图使用。
    placeholderTint: iconColor,
    selectedPlaceholderTint: selectedIconColor,
  };
}

/**
 * [EN] A CSS transform that moves a view by (x, y) points; '' when both are 0. Image insets move the image the way
 *      UIEdgeInsets move a tab image (half of top − bottom down, half of left − right to the right); a title offset
 *      moves the title by its value.
 * [CN] 把视图移动 (x, y) 点的 CSS transform；两者都为 0 时返回 ''。图片 insets 的移动方式与 UIEdgeInsets 移动 Tab 图片
 *      相同（向下移动 top − bottom 的一半，向右移动 left − right 的一半）；标题偏移按其数值移动标题。
 */
function cylTranslateStyle(x, y) {
  return x === 0 && y === 0 ? '' : `transform: translate(${x}px, ${y}px);`;
}

/**
 * [EN] The plus button of `CYLTabBarControllerPlusButton`, or null when there is none. Its `index` is the output of the layout function
 *      (cyl_plus_layout.js): while `CYLPlusButtonKeepsItemsSymmetric` is true (the default, also for an invalid value) no custom
 *      `CYLPlusButtonIndexInTabBar` acts, and the index is the middle of the shown items for `tabCount` tabs; with false it is the previous
 *      release's: the custom index when it is a whole number from 0 to `tabCount`, else floor(tabCount / 2).
 * [CN] `CYLTabBarControllerPlusButton` 中的 PlusButton；没有时返回 null。其 `index` 是布局函数（cyl_plus_layout.js）的输出：
 *      `CYLPlusButtonKeepsItemsSymmetric` 为 true（默认，值无效时也是）时，`CYLPlusButtonIndexInTabBar` 不会生效，索引是 `tabCount` 个
 *      Tab 的显示项的中间；为 false 时与上一个版本相同：自定义索引是 0 至 `tabCount` 的整数时取它，否则为 floor(tabCount / 2)。
 */
function cylPlusButton(configuration, environment, theme, defaults, tabCount) {
  const attributes = configuration.CYLTabBarControllerPlusButton;
  if (!attributes || typeof attributes !== 'object' || Array.isArray(attributes)) {
    return null;
  }
  const item = cylItem(attributes, environment, theme, defaults);
  const requestedIndex = Number.parseInt(attributes.CYLPlusButtonIndexInTabBar, 10);
  const keepsItemsSymmetric = cylBool(attributes.CYLPlusButtonKeepsItemsSymmetric, true);
  const hasPage = Boolean(String(attributes.CYLTabBarItemPageIdentifier || ''));
  const size = cylSize(attributes.CYLPlusButtonSize);
  const imageSize = cylSize(attributes.CYLPlusButtonImageSize);
  const multiplier = Number(attributes.CYLPlusButtonCenterYMultiplier);
  const offset = Number(attributes.CYLPlusButtonCenterYOffset);
  return Object.assign(item, {
    isPlusButton: true,
    hasPage,
    backgroundImage: cylImagePath(attributes.CYLPlusButtonBackgroundImage, environment),
    index: resolvePlusLayout(tabCount, CYL_MINIPROGRAM_STYLE_ROW, hasPage, requestedIndex, keepsItemsSymmetric).plusIndex,
    // [EN] Where the button is without the symmetric layout: the scrollable mode's index (rule F1). [CN] 不使用对称布局时按钮的位置：可滚动模式的索引（规则 F1）。
    ownIndex: resolvePlusLayout(tabCount, CYL_MINIPROGRAM_STYLE_ROW, hasPage, requestedIndex, false).plusIndex,
    // [EN] CYLPlusButtonKeepsItemsSymmetric (default true): the plus button in the middle, tabs that do not fit in pairs fold into "More". [CN] 默认 true：PlusButton 居中，
    //      凑不成对的 Tab 折叠进「More」。
    keepsItemsSymmetric,
    width: size ? size.width : 0,
    height: size ? size.height : 0,
    imageWidth: imageSize ? imageSize.width : 0,
    imageHeight: imageSize ? imageSize.height : 0,
    centerYMultiplier: Number.isFinite(multiplier) && multiplier >= 0 && multiplier <= 1 ? multiplier : 0.3,
    centerYOffset: Number.isFinite(offset) ? offset : 0,
    alignsTitle: cylBool(attributes.CYLPlusButtonAlignsTitle, Boolean(item.title) && !attributes.CYLPlusButtonBackgroundImage),
    keepsTitleVisible: cylBool(attributes.CYLPlusButtonKeepsTitleVisible, true),
    showsSelection: cylBool(attributes.CYLPlusButtonShowsSelection, false),
    // [EN] CYLPlusButton showsTouchableArea / touchableAreaScale (issue #91): the touchable area in translucent red, and
    //      the area multiplied (1 to 3). [CN] 以半透明红色显示可点击区域，并按倍数扩大（1 到 3）（issue #91）。
    showsTouchableArea: cylBool(attributes.CYLPlusButtonShowsTouchableArea, false),
    touchableAreaScale: Math.min(3, Math.max(1, Number(attributes.CYLPlusButtonTouchableAreaScale) || 1)),
  });
}

/**
 * [EN] A positive number of seconds, or `fallback`. [CN] 正的秒数，否则为 `fallback`。
 */
function cylPositive(value, fallback) {
  const number = Number(value);
  return Number.isFinite(number) && number > 0 ? number : fallback;
}

/**
 * [EN] The whole configuration as render data. `environment`: {systemTheme, appVersion, strings, symbols,
 *      imageBasePath, themeIdentifier} (all optional).
 * [CN] 把整个配置转为渲染数据。`environment`：{systemTheme, appVersion, strings, symbols, imageBasePath,
 *      themeIdentifier}（都可选）。
 */
function cylReadConfiguration(configuration, environment) {
  const source = configuration && typeof configuration === 'object' ? configuration : {};
  const env = environment || {};
  const themes = cylThemes(source.CYLTabBarControllerThemes);
  const followsDark = cylIsDark(source, env.systemTheme);
  const themeIdentifier = cylActiveThemeIdentifier(source, themes, followsDark, env.themeIdentifier);
  const glassValue = source.CYLTabBarControllerStyleType;
  const onGlass = (typeof glassValue === 'number' ? CYL_STYLE_TYPES[glassValue] : glassValue) === 'liquidGlass';
  // [EN] Like iOS, a skin's style has no effect on Liquid Glass: the system decides. [CN] 与 iOS 相同，皮肤的样式对液态玻璃不生效，由系统决定。
  const skinStyle = onGlass ? '' : cylSkinUserInterfaceStyle(source, themes, themeIdentifier);
  const isDark = skinStyle ? skinStyle === 'dark' : followsDark;
  const theme = themes[themeIdentifier] || {};
  const themedEnvironment = {
    ...env,
    isDark,
    symbols: (env.symbolsByTheme && (env.symbolsByTheme[themeIdentifier] || env.symbolsByTheme.default)) || env.symbols,
  };
  const defaults = {
    imageInsets: cylInsets(source.CYLTabBarControllerImageInsets),
    titleOffset: cylOffset(source.CYLTabBarControllerTitlePositionAdjustment),
    iconRenderingMode: cylRenderingMode(source.CYLTabBarControllerIconRenderingMode),
    iconColor: cylColor(source.CYLTabBarControllerIconColor),
    selectedIconColor: cylColor(source.CYLTabBarControllerSelectedIconColor),
    badgeAnimationType: typeof source.CYLTabBarControllerBadgeAnimationType === 'string' ? source.CYLTabBarControllerBadgeAnimationType : '',
  };
  const attributesList = cylArray(source.CYLTabBarControllerTabBarItemsAttributes) || [];
  const items = attributesList
    .filter((attributes) => attributes && typeof attributes === 'object' && cylIsItemEligible(attributes, env))
    .map((attributes) => Object.assign(cylItem(attributes, themedEnvironment, theme, defaults), {
      // [EN] viewController.cyl_tabButtonAnimation: this tab's own tap animation. [CN] 本 Tab 自己的点击动画。
      tapAnimation: CYL_TAP_ANIMATIONS.has(attributes.CYLTabBarItemTabButtonTapAnimation) ? attributes.CYLTabBarItemTabButtonTapAnimation : '',
    }));
  const styleValue = source.CYLTabBarControllerStyleType;
  const styleType = typeof styleValue === 'number' ? CYL_STYLE_TYPES[styleValue] : styleValue;
  const tapAnimation = source.CYLTabBarControllerTabButtonTapAnimation;
  const speed = Number(source.CYLTabBarControllerTabBarItemAnimationSpeed);
  const themeValues = {};
  CYL_THEME_KEYS.forEach((key) => {
    themeValues[key] = cylColor(theme[key]);
  });
  return {
    context: typeof source.CYLTabBarControllerContext === 'string' ? source.CYLTabBarControllerContext : '',
    items,
    plusButton: cylPlusButton(source, themedEnvironment, theme, defaults, items.length),
    styleType: CYL_STYLE_TYPES.includes(styleType) ? styleType : 'default',
    tapAnimation: CYL_TAP_ANIMATIONS.has(tapAnimation) ? tapAnimation : 'none',
    // [EN] CYLTabButtonAnimation.duration: 0.5 s by default (CYLTabBarControllerTabButtonTapAnimationDuration).
    // [CN] CYLTabButtonAnimation.duration：默认 0.5 秒（CYLTabBarControllerTabButtonTapAnimationDuration）。
    animationDuration: Math.round(cylPositive(source.CYLTabBarControllerTabButtonTapAnimationDuration, 0.5) * 1000
      / (Number.isFinite(speed) && speed > 0 ? speed : 1)),
    // [EN] Fireworks after the animation (playsFireworks; on for bounceWithFireworks and frames), optionally an image
    //      (fireworksImage), and the flip direction (1 left, 2 right, 3 top, 4 bottom, 5 curl up, 6 curl down).
    // [CN] 动画后的烟花（playsFireworks；bounceWithFireworks 与 frames 默认开启），可选图片（fireworksImage），以及翻转方向
    //      （1 左、2 右、3 上、4 下、5 向上卷页、6 向下卷页）。
    playsFireworks: cylBool(source.CYLTabBarControllerTabButtonPlaysFireworks, tapAnimation === 'bounceWithFireworks' || tapAnimation === 'frames'),
    fireworksImage: cylImagePath(source.CYLTabBarControllerTabButtonFireworksImage, env),
    flipDirection: Math.min(6, Math.max(1, Number.parseInt(source.CYLTabBarControllerTabButtonFlipDirection, 10) || 1)),
    // [EN] cyl_tabButtonTapSoundURL and the haptic style (light, medium, heavy) of a tab tap (issue #535).
    // [CN] Tab 点击的声音文件（cyl_tabButtonTapSoundURL）与触感风格（light、medium、heavy）（issue #535）。
    tapSoundURL: cylImagePath(source.CYLTabBarControllerTabButtonTapSoundURL, env),
    tapHapticStyle: ['light', 'medium', 'heavy'].includes(source.CYLTabBarControllerTabButtonTapHapticStyle) ? source.CYLTabBarControllerTabButtonTapHapticStyle : '',
    swipeToSwitchTab: cylBool(source.CYLTabBarControllerSwipeToSwitchTab, false),
    // [EN] cyl_tabBarItemLongPressDuration (0.5 s) and cyl_tabBarItemDoubleTapInterval (0.35 s), issue #535 / #152.
    // [CN] 长按时长（0.5 秒）与双击间隔（0.35 秒），issue #535 / #152。
    longPressDuration: cylPositive(source.CYLTabBarControllerTabBarItemLongPressDuration, 0.5),
    doubleTapInterval: cylPositive(source.CYLTabBarControllerTabBarItemDoubleTapInterval, 0.35),
    loginRequiredIdentifiers: cylStringList(source.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers),
    isDark,
    // [EN] What the card follows: the system theme and the app-wide style, never a skin's own style (docs/Tab-Card.md: skins and bar styles do not change the card). [CN] 卡片所跟随的：系统主题与应用全局样式，绝不跟随皮肤自己的样式（docs/Tab-Card.md：皮肤与 TabBar 样式不改变卡片）。
    cardIsDark: followsDark,
    themeIdentifier,
    themeIdentifiers: Object.keys(themes).sort((a, b) => String(a).localeCompare(String(b))),
    backgroundColor: themeValues.CYLTabBarBackgroundColor,
    shadowColor: themeValues.CYLTabBarShadowColor,
    // [EN] The skin's value, else the top level's, as on Android and HarmonyOS. [CN] 先取皮肤的值，否则取顶层的值，与 Android、HarmonyOS 相同。
    badgeBackgroundColor: themeValues.CYLTabBarItemBadgeBackgroundColor || cylColor(source.CYLTabBarItemBadgeBackgroundColor),
    // [EN] UITabBarItemStateAppearance badgePositionAdjustment, "{x, y}" (also [x, y]). [CN] 角标偏移，"{x, y}"（也接受 [x, y]）。
    badgePositionAdjustment: cylOffsetText(theme.CYLTabBarItemBadgePositionAdjustment) || cylOffsetText(source.CYLTabBarItemBadgePositionAdjustment),
    badgeAnimationType: defaults.badgeAnimationType,
  };
}

module.exports = {
  CYLTabBarItemStyle: require('./cyl_tab_bar_item_style').CYLTabBarItemStyle,
  CYLGlassLensStyle: require('./cyl_tab_bar_item_style').CYLGlassLensStyle,
  cylReadConfiguration,
  cylConfigurationBadge,
  cylBadgeValueText,
  cylAnimationFragment,
  cylPAG,
  cylRive,
  cylSVGA,
  cylFont,
  cylRenderingMode,
  cylLottie,
  cylGIF,
  cylAnimationPath,
  cylArray,
  cylColor,
  cylInsets,
  cylOffset,
  cylSize,
  cylStringList,
  cylBool,
  cylCompareVersions,
  cylIsItemEligible,
  cylImagePath,
  cylThemes,
  cylActiveThemeIdentifier,
};
