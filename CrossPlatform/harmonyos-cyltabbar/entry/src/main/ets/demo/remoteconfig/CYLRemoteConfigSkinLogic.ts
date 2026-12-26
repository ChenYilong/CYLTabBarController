/*
 * CYLRemoteConfigSkinLogic.ts
 * entry (HarmonyOS example)
 *
 * Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
 *
 * [EN] Written statically on Windows on 2026-12-09 and NOT yet built with hvigor nor run on a device; only `node --test` ran it
 *      (entry/test/CYLRemoteConfigSkinLogic.test.mjs).
 * [CN] 2026-12-09 在 Windows 上静态编写，尚未用 hvigor 编译、也未在设备上运行；只用 `node --test` 运行过（entry/test/CYLRemoteConfigSkinLogic.test.mjs）。
 */

/**
 * [EN] The pure part of the HarmonyOS Remote Config skin demo, ported from the Android demo (Example-Android/example-remoteconfig:
 *      FakeRemoteConfig.kt `withPublished` / `withBadge` / `publishedValue`, SkinStore.kt `overlayOf` / `badgesOf`, Skins.kt `apply` /
 *      `plateColors` / `textOn`, MainActivity.kt's throttle and result lines). Plain TypeScript with no ArkUI import, so `node --test` runs it.
 * [CN] 鸿蒙 Remote Config 皮肤演示的纯逻辑部分，移植自 Android 演示（Example-Android/example-remoteconfig：FakeRemoteConfig.kt 的 `withPublished` /
 *      `withBadge` / `publishedValue`，SkinStore.kt 的 `overlayOf` / `badgesOf`，Skins.kt 的 `apply` / `plateColors` / `textOn`，MainActivity.kt 的
 *      限频与结果行）。不导入 ArkUI 的纯 TypeScript，因此可以用 `node --test` 运行。
 */

export const CYL_SKIN_KEY: string = 'CYLTabBarControllerThemeIdentifier';
export const CYL_THEMES_KEY: string = 'CYLTabBarControllerThemes';
export const CYL_FOLLOWS_SYSTEM_KEY: string = 'CYLDemoThemeFollowsSystem';
export const CYL_ITEMS_KEY: string = 'CYLTabBarControllerTabBarItemsAttributes';
export const CYL_BADGE_VALUE_KEY: string = 'CYLTabBarItemBadgeValue';
export const CYL_BADGE_ATTRIBUTES_KEY: string = 'CYLTabBarItemBadgeAttributes';
/** [EN] Not a parameter: the badges of the remote tabs, by identifier. [CN] 不是参数：远程 Tab 的角标，按标识保存。 */
export const CYL_BADGES_KEY: string = 'CYLDemoTabBadges';
/** [EN] Not a parameter: the server version the values came from. [CN] 不是参数：值所属的服务器版本。 */
export const CYL_FETCHED_VERSION_KEY: string = 'CYLDemoFetchedVersion';
export const CYL_DEFAULT_SKIN: string = 'Default';
export const CYL_DARK_SKIN: string = 'Dark';
export const CYL_REMOTE_ONLY_SKIN: string = 'campaign';
/** [EN] The simulated network time of a fetch (ms). [CN] 一次拉取模拟的网络耗时（毫秒）。 */
export const CYL_FAKE_LATENCY_MILLIS: number = 600;
/** [EN] Firebase's minimum fetch interval for a fetch the app asks for (ms). [CN] App 主动拉取的最小间隔（毫秒）。 */
export const CYL_MIN_FETCH_MILLIS: number = 3000;

/** [EN] The badge keys of one tab. [CN] 一个 Tab 的角标键。 */
export type CYLTabBadge = Record<string, Object>;

/**
 * [EN] What the demo keeps of the remote values (the "overlay"): the skin, the skins themselves (JSON text), the follow-system switch, the tab
 *      badges by identifier, and the version they came from. The tab titles stay the bundled ones.
 * [CN] 演示从远程值中保留的内容（overlay）：皮肤、皮肤本身（JSON 文本）、跟随系统开关、按标识保存的 Tab 角标，以及它们所属的版本。Tab 标题保持内置的。
 */
export interface CYLSkinOverlay {
  skin?: string;
  themes?: string;
  follows?: boolean;
  badges: Record<string, CYLTabBadge>;
  version: number;
}

/** [EN] The colors of a skin, all optional ("#RRGGBB"). [CN] 皮肤的颜色，都可选（"#RRGGBB"）。 */
export interface CYLSkinColors {
  tint?: string;
  bar?: string;
  normal?: string;
}

function cylParameters(template: string): Record<string, Object> {
  const root = JSON.parse(template) as Record<string, Object>;
  const parameters = root['parameters'];
  if (parameters === undefined || parameters === null || typeof parameters !== 'object') {
    throw new Error('The template has no "parameters" object.');
  }
  return parameters as Record<string, Object>;
}

/**
 * [EN] A Remote Config template (`{"parameters": {...}}`) as values; a parameter that uses the in-app default is left out.
 * [CN] 把 Remote Config 模板转换为值；使用 App 内默认值的参数会被忽略。
 */
export function cylValuesFromTemplate(template: string): Record<string, string> {
  const parameters = cylParameters(template);
  const values: Record<string, string> = {};
  Object.keys(parameters).forEach((key: string) => {
    const parameter = parameters[key] as Record<string, Object>;
    const defaultValue = parameter?.['defaultValue'] as Record<string, Object> | undefined;
    if (defaultValue === undefined || defaultValue === null || defaultValue['useInAppDefault'] === true) {
      return;
    }
    const value = defaultValue['value'];
    if (typeof value === 'string') {
      values[key] = value;
    }
  });
  return values;
}

/** [EN] One published parameter's value, or undefined. [CN] 一个已发布参数的值，没有时为 undefined。 */
export function cylPublishedValue(template: string, key: string): string | undefined {
  return cylValuesFromTemplate(template)[key];
}

function cylSetParameter(parameters: Record<string, Object>, key: string, value: string, valueType: string): void {
  const defaultValue: Record<string, Object> = {};
  defaultValue['value'] = value;
  const parameter: Record<string, Object> = {};
  parameter['defaultValue'] = defaultValue;
  parameter['valueType'] = valueType;
  parameters[key] = parameter;
}

/**
 * [EN] The console's Publish: the template with the skin parameter set (and the follow-system one, a BOOLEAN, when given).
 * [CN] 控制台的发布：设置了皮肤参数（以及给出时的跟随系统参数，BOOLEAN）的模板。
 */
export function cylWithPublished(template: string, skin: string, followsSystem?: boolean): string {
  const root = JSON.parse(template) as Record<string, Object>;
  const parameters = root['parameters'] as Record<string, Object>;
  cylSetParameter(parameters, CYL_SKIN_KEY, skin, 'STRING');
  if (followsSystem !== undefined) {
    cylSetParameter(parameters, CYL_FOLLOWS_SYSTEM_KEY, `${followsSystem}`, 'BOOLEAN');
  }
  return JSON.stringify(root, null, 2);
}

/**
 * [EN] The console's "Publish a badge": the template whose tab `identifier` has `CYLTabBarItemBadgeValue` = `value` in the items parameter
 *      (a JSON string). Unchanged when the template has no items parameter.
 * [CN] 控制台的“发布角标”：条目参数（JSON 字符串）中标识为 `identifier` 的 Tab 的 `CYLTabBarItemBadgeValue` 为 `value` 的模板。模板没有条目参数时不变。
 */
export function cylWithBadge(template: string, identifier: string, value: string): string {
  const root = JSON.parse(template) as Record<string, Object>;
  const parameters = root['parameters'] as Record<string, Object>;
  const parameter = parameters[CYL_ITEMS_KEY] as Record<string, Object> | undefined;
  if (parameter === undefined) {
    return template;
  }
  const defaultValue = parameter['defaultValue'] as Record<string, Object>;
  const items = JSON.parse(defaultValue['value'] as string) as Record<string, Object>[];
  items.forEach((item: Record<string, Object>) => {
    if (item['CYLTabBarItemIdentifier'] === identifier) {
      item[CYL_BADGE_VALUE_KEY] = value;
    }
  });
  defaultValue['value'] = JSON.stringify(items);
  return JSON.stringify(root, null, 2);
}

/** [EN] The published badge of a tab, or undefined. [CN] 已发布的某个 Tab 的角标，没有时为 undefined。 */
export function cylPublishedBadge(template: string, identifier: string): string | undefined {
  const items = cylPublishedValue(template, CYL_ITEMS_KEY);
  if (items === undefined) {
    return undefined;
  }
  const list = JSON.parse(items) as Record<string, Object>[];
  const item = list.find((entry: Record<string, Object>) => entry['CYLTabBarItemIdentifier'] === identifier);
  const value = item?.[CYL_BADGE_VALUE_KEY];
  return typeof value === 'string' ? value : undefined;
}

/** [EN] Tab identifier -> its badge keys, for the remote tabs that have one (items as JSON text). [CN] Tab 标识 -> 其角标键，只含有角标的远程 Tab（条目为 JSON 文本）。 */
export function cylBadgesOf(itemsJSON: string | undefined): Record<string, CYLTabBadge> {
  const badges: Record<string, CYLTabBadge> = {};
  if (itemsJSON === undefined || itemsJSON.trim().length === 0) {
    return badges;
  }
  const list = JSON.parse(itemsJSON) as Object[];
  if (!Array.isArray(list)) {
    return badges;
  }
  list.forEach((entry: Object) => {
    if (entry === null || typeof entry !== 'object') {
      return;
    }
    const item = entry as Record<string, Object>;
    const identifier = item['CYLTabBarItemIdentifier'];
    if (typeof identifier !== 'string') {
      return;
    }
    const badge: CYLTabBadge = {};
    [CYL_BADGE_VALUE_KEY, CYL_BADGE_ATTRIBUTES_KEY].forEach((key: string) => {
      if (item[key] !== undefined && item[key] !== null) {
        badge[key] = item[key];
      }
    });
    if (Object.keys(badge).length > 0) {
      badges[identifier] = badge;
    }
  });
  return badges;
}

/** [EN] The overlay of fetched values (see CYLSkinOverlay). [CN] 拉取到的值的 overlay（见 CYLSkinOverlay）。 */
export function cylOverlayOf(values: Record<string, string>, version: number): CYLSkinOverlay {
  const follows = values[CYL_FOLLOWS_SYSTEM_KEY];
  const overlay: CYLSkinOverlay = {
    skin: values[CYL_SKIN_KEY],
    themes: values[CYL_THEMES_KEY],
    follows: follows === undefined ? undefined : follows.trim().toLowerCase() === 'true',
    badges: cylBadgesOf(values[CYL_ITEMS_KEY]),
    version: version,
  };
  return overlay;
}

/** [EN] The empty overlay: the app's own look. [CN] 空 overlay：App 自己的外观。 */
export function cylEmptyOverlay(): CYLSkinOverlay {
  const overlay: CYLSkinOverlay = { badges: {}, version: 0 };
  return overlay;
}

/** [EN] An overlay read back from its JSON text; undefined when unreadable. [CN] 从 JSON 文本读回的 overlay；无法读取时为 undefined。 */
export function cylOverlayFromJSON(text: string | undefined): CYLSkinOverlay | undefined {
  if (text === undefined || text.length === 0) {
    return undefined;
  }
  try {
    const record = JSON.parse(text) as Record<string, Object>;
    const badges = record['badges'];
    const overlay: CYLSkinOverlay = {
      skin: typeof record['skin'] === 'string' ? record['skin'] as string : undefined,
      themes: typeof record['themes'] === 'string' ? record['themes'] as string : undefined,
      follows: typeof record['follows'] === 'boolean' ? record['follows'] as boolean : undefined,
      badges: badges !== undefined && badges !== null && typeof badges === 'object' ? badges as Record<string, CYLTabBadge> : {},
      version: typeof record['version'] === 'number' ? record['version'] as number : 0,
    };
    return overlay;
  } catch {
    // [EN] A stored overlay that is not JSON counts as none (the bundled look). [CN] 不是 JSON 的已保存覆盖层视为没有（使用内置外观）。
    return undefined;
  }
}

/**
 * [EN] The colors of a skin that a remote `CYLTabBarControllerThemes` (JSON text: id -> named values) brings, e.g. `campaign`; undefined when it
 *      does not have it.
 * [CN] 远程 `CYLTabBarControllerThemes`（JSON 文本：id -> 命名值）带来的皮肤（例如 `campaign`）的颜色；没有该皮肤时为 undefined。
 */
export function cylRemoteSkinColors(themesJSON: string | undefined, name: string): CYLSkinColors | undefined {
  if (themesJSON === undefined) {
    return undefined;
  }
  try {
    const themes = JSON.parse(themesJSON) as Record<string, Object>;
    const values = themes[name];
    if (values === undefined || values === null || typeof values !== 'object') {
      return undefined;
    }
    const record = values as Record<string, Object>;
    const color = (key: string): string | undefined => typeof record[key] === 'string' ? record[key] as string : undefined;
    const colors: CYLSkinColors = {
      tint: color('CYLTabBarItemSelectedTitleColor'),
      bar: color('CYLTabBarBackgroundColor'),
      normal: color('CYLTabBarItemTitleColor'),
    };
    return colors;
  } catch {
    // [EN] Remote skins that are not JSON give no colors: the skin falls back to the default. [CN] 不是 JSON 的远程皮肤没有颜色：皮肤退回到默认。
    return undefined;
  }
}

/** [EN] The skin names of a remote `CYLTabBarControllerThemes` (JSON text). [CN] 远程 `CYLTabBarControllerThemes`（JSON 文本）中的皮肤名称。 */
export function cylRemoteSkinNames(themesJSON: string | undefined): string[] {
  if (themesJSON === undefined) {
    return [];
  }
  try {
    return Object.keys(JSON.parse(themesJSON) as Record<string, Object>);
  } catch (error) {
    return [];
  }
}

/**
 * [EN] The skin to show, as Skins.kt `apply`: an unknown name is "Default"; with `followsSystem` dark mode chooses "Dark".
 * [CN] 要显示的皮肤，与 Skins.kt 的 `apply` 相同：未知名称为 "Default"；`followsSystem` 时深色模式选用 "Dark"。
 */
export function cylChosenSkin(name: string | undefined, available: string[], followsSystem: boolean, dark: boolean): string {
  const chosen = name !== undefined && available.includes(name) ? name : CYL_DEFAULT_SKIN;
  return followsSystem && dark ? CYL_DARK_SKIN : chosen;
}

/** [EN] Whether a button fetch is refused by the minimum fetch interval (a real-time fetch never is). [CN] 按钮拉取是否因最小间隔被拒绝（实时拉取从不）。 */
export function cylIsThrottled(now: number, lastFetch: number, viaRealtime: boolean): boolean {
  return !viaRealtime && lastFetch > 0 && now - lastFetch < CYL_MIN_FETCH_MILLIS;
}

/** [EN] The result line, the same as Android and iOS. [CN] 结果行，与 Android、iOS 相同。 */
export function cylStatusLine(source: string, remote: boolean, skin: string, version: number, applied: string, error: string | undefined): string {
  return `source=${source} remote=${remote} skin=${skin} version=${version} applied=${applied} error=${error ?? 'null'}`;
}

/**
 * [EN] `badges=<tab>:<value> ...` of the shown badges (a dot reads "dot"; `none` when there is none), as Android logs it. `shown`: identifier ->
 *      value, null for no badge, "" for a dot.
 * [CN] 已显示角标的 `badges=<Tab>:<值> ...`（红点写作 "dot"；没有时为 `none`），与 Android 相同。`shown`：标识 -> 值，null 表示无角标，"" 表示红点。
 */
export function cylBadgesLine(identifiers: string[], values: (string | null)[]): string {
  const shown: string[] = [];
  identifiers.forEach((identifier: string, index: number) => {
    const value = values[index];
    if (value !== null && value !== undefined) {
      shown.push(`${identifier}:${value.length === 0 ? 'dot' : value}`);
    }
  });
  return `badges=${shown.length > 0 ? shown.join(' ') : 'none'}`;
}

/** [EN] "#RRGGBB" to its channels; undefined when it is not one. [CN] "#RRGGBB" 转为通道值；不是时为 undefined。 */
function cylChannels(color: string): number[] | undefined {
  const match = /^#?([0-9a-fA-F]{6})$/.exec(color.trim());
  if (match === null) {
    return undefined;
  }
  const value = Number.parseInt(match[1], 16);
  return [(value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF];
}

function cylHex(channels: number[]): string {
  return `#${channels.map((channel: number) => Math.round(channel).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
}

/** [EN] `color` moved `amount` (0...1) toward `other`. [CN] `color` 向 `other` 移动 `amount`（0...1）。 */
export function cylMix(color: string, other: string, amount: number): string {
  const a = cylChannels(color);
  const b = cylChannels(other);
  if (a === undefined || b === undefined) {
    return color;
  }
  return cylHex(a.map((channel: number, index: number) => channel * (1 - amount) + b[index] * amount));
}

/**
 * [EN] The page plate behind the glass, as Skins.kt `plateColors`: from the skin's bar color toward its tint; a skin without colors gets the demo's
 *      mint-gray gradient, or the dark one of the other example pages when `dark` (`cyl_plate_*` of resources/dark).
 * [CN] 玻璃背后的页面背板，与 Skins.kt 的 `plateColors` 相同：由皮肤的 TabBar 色向强调色渐变；没有颜色的皮肤使用演示的薄荷灰渐变，`dark` 时使用其他示例页面的
 *      深色渐变（resources/dark 中的 `cyl_plate_*`）。
 */
export function cylPlateColors(bar: string | undefined, tint: string | undefined, dark: boolean = false): string[] {
  if (bar === undefined || cylChannels(bar) === undefined) {
    return dark ? ['#00033F', '#002F55', '#005B6B'] : ['#A6FFE8', '#AFDCD9', '#B8B8C9'];
  }
  const to = tint !== undefined && cylChannels(tint) !== undefined ? tint : bar;
  return [cylHex(cylChannels(bar) as number[]), cylMix(bar, to, 0.45), cylMix(bar, to, 0.8)];
}

/** [EN] Black-ish or white text, whichever reads better on the plate. [CN] 在背板上更易读的深色或白色文字。 */
export function cylTextOn(plate: string[]): string {
  const values = plate.map((color: string) => cylChannels(color)).filter((channels: number[] | undefined) => channels !== undefined) as number[][];
  if (values.length === 0) {
    return '#1C1C1E';
  }
  const luminance = values.map((c: number[]) => (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255)
    .reduce((sum: number, value: number) => sum + value, 0) / values.length;
  return luminance < 0.55 ? '#FFFFFF' : '#1C1C1E';
}
