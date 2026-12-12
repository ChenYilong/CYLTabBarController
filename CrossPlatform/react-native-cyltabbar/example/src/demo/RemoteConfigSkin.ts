/**
 * The pure logic of the React Native Remote Config SKIN demo (RemoteConfigDemo.tsx), the twin of Example-Android/example-remoteconfig
 * (FakeRemoteConfig.kt, SkinStore.kt, Skins.kt): a fake Remote Config server, the client's activated / pending values, the 17 skins of
 * src/CYLSkins.ts plus the remote-only `campaign`, the badges of the remote tabs, and the result lines. No React, so Jest runs it
 * (__tests__/RemoteConfigSkin.test.ts). Run on 2026-12-09 (Windows): those Jest tests and `tsc`; not run on a device.
 *
 * React Native Remote Config 换肤演示（RemoteConfigDemo.tsx）的纯逻辑，对应 Example-Android/example-remoteconfig（FakeRemoteConfig.kt、SkinStore.kt、
 * Skins.kt）：fake Remote Config 服务器、客户端已激活 / 待生效的值、src/CYLSkins.ts 的 17 个皮肤加上仅远程的 `campaign`、远程 Tab 的角标，以及结果行。
 * 不含 React，因此 Jest 可以运行（__tests__/RemoteConfigSkin.test.ts）。2026-12-09（Windows）只运行了这些 Jest 测试与 `tsc`；未在设备上运行。
 */
import type { CYLTabBarItem } from 'cyl-tab-bar-controller-react-native';

import { SKINS, THEME_ICONS, type CYLSkin } from '../CYLSkins';

export type Configuration = Record<string, unknown>;
export type Badges = Record<string, Record<string, unknown>>;

/** [EN] A remote value as text: a string as it is, a number or boolean as written, anything else as JSON. [CN] 远程值的文本：字符串原样，数字与布尔值按字面，其他转为 JSON。 */
export function asText(value: unknown): string {
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return `${value}`;
  return JSON.stringify(value) ?? '';
}

export const THEME_IDENTIFIER = 'CYLTabBarControllerThemeIdentifier';
export const THEMES = 'CYLTabBarControllerThemes';
export const ITEMS = 'CYLTabBarControllerTabBarItemsAttributes';
export const BADGE_VALUE = 'CYLTabBarItemBadgeValue';
export const BADGE_ATTRIBUTES = 'CYLTabBarItemBadgeAttributes';
/** [EN] Parameter of the follow-system switch (a BOOLEAN). [CN] 跟随系统开关的参数（BOOLEAN）。 */
export const FOLLOWS_SYSTEM = 'CYLDemoThemeFollowsSystem';
/** [EN] Not parameters: the badges of the remote tabs by identifier, and the server version the values came from. [CN] 不是参数：按标识保存的远程 Tab 角标，以及值所属的服务器版本。 */
export const BADGES = 'CYLDemoTabBadges';
export const FETCHED_VERSION = 'CYLDemoFetchedVersion';

export const DEFAULT_SKIN = 'Default';
export const DARK_SKIN = 'Dark';
export const REMOTE_ONLY_SKIN = 'campaign';
/** [EN] The 3 s minimum fetch interval of a button fetch, and the simulated network time. [CN] 按钮拉取的 3 秒最小间隔，以及模拟的网络耗时。 */
export const MIN_FETCH_MILLIS = 3000;
export const FETCH_LATENCY_MILLIS = 600;

/** [EN] The skin id of the Android and iOS demos ("Network icons" is "Network" there). [CN] Android 与 iOS 演示中的皮肤标识（"Network icons" 在那里叫 "Network"）。 */
export function skinId(skin: CYLSkin): string {
  return skin.name === 'Network icons' ? 'Network' : skin.name;
}

/** [EN] The skins the fake console offers: the app's own 17 and the remote-only one. [CN] fake 控制台提供的皮肤：App 自己的 17 个与仅远程的一个。 */
export const CONSOLE_SKINS: string[] = [...SKINS.map(skinId), REMOTE_ONLY_SKIN];

/** [EN] The skin a remote `CYLTabBarControllerThemes` entry describes (the app never shipped it). [CN] 远程 `CYLTabBarControllerThemes` 条目描述的皮肤。 */
export function remoteSkin(id: string, themes: unknown): CYLSkin | undefined {
  const values = (themes as Record<string, unknown> | undefined)?.[id];
  if (!values || typeof values !== 'object') return undefined;
  const map = values as Record<string, unknown>;
  const color = (key: string) => (typeof map[key] === 'string' ? (map[key] as string) : undefined);
  return { name: id, tint: color('CYLTabBarItemSelectedTitleColor'), bar: color('CYLTabBarBackgroundColor'), normal: color('CYLTabBarItemTitleColor') };
}

/** [EN] A catalog skin, else one of the remote themes, else Default. [CN] 目录中的皮肤，否则远程主题中的，否则 Default。 */
export function skinNamed(id: string, remoteThemes: unknown): CYLSkin {
  return SKINS.find((skin) => skinId(skin) === id) ?? remoteSkin(id, remoteThemes) ?? SKINS[0]!;
}

/** [EN] The skin shown: the remote one, or Dark while the system is dark and the values follow the system. [CN] 显示的皮肤：远程指定的，或系统为深色且跟随系统时为 Dark。 */
export function shownSkin(overlay: Configuration, dark: boolean): string {
  const id = typeof overlay[THEME_IDENTIFIER] === 'string' ? (overlay[THEME_IDENTIFIER] as string) : DEFAULT_SKIN;
  if (String(overlay[FOLLOWS_SYSTEM]) === 'true' && dark) return DARK_SKIN;
  const known = CONSOLE_SKINS.includes(id) && (id !== REMOTE_ONLY_SKIN || remoteSkin(id, overlay[THEMES]) !== undefined);
  return known ? id : DEFAULT_SKIN;
}

/**
 * [EN] Whether white text is hard to read on `color` (`#RGB` or `#RRGGBB`; relative luminance above 0.6). Other forms count as dark.
 * [CN] `color`（`#RGB` 或 `#RRGGBB`）上的白色文字是否难以看清（相对亮度大于 0.6）。其他格式视为深色。
 */
export function isLightColor(color: string): boolean {
  const match = /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.exec(color.trim());
  if (!match) return false;
  const hex = match[1]!.length === 3 ? [...match[1]!].map((digit) => digit + digit).join('') : match[1]!;
  const [red, green, blue] = [0, 2, 4].map((start) => {
    const channel = Number.parseInt(hex.slice(start, start + 2), 16) / 255;
    return channel <= 0.03928 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * red! + 0.7152 * green! + 0.0722 * blue! > 0.6;
}

/** [EN] A skin's bar colors as configuration skin values; Default: none (the app's look). [CN] 皮肤的 TabBar 颜色，作为配置中的皮肤值；Default：无。 */
export function skinValues(skin: CYLSkin): Configuration {
  if (!skin.tint) return {};
  const normal = skin.normal ?? '#8E8E93';
  const values: Configuration = {
    CYLTabBarItemTitleColor: normal,
    CYLTabBarItemSelectedTitleColor: skin.tint,
  };
  // [EN] The tint is also the badges' color, as in the iOS example, unless it is too light for the badge's white text (campaign's white tint
  //      hid "NEW"); then the badge keeps its red. [CN] 强调色也是角标颜色，与 iOS 示例相同；但强调色太浅、角标的白色文字看不清时除外（campaign 的白色
  //      强调色使 "NEW" 看不见），此时角标保持红色。
  if (!isLightColor(skin.tint)) values.CYLTabBarItemBadgeBackgroundColor = skin.tint;
  if (skin.bar) values.CYLTabBarBackgroundColor = skin.bar;
  if (skin.name === DARK_SKIN) values.CYLTabBarUserInterfaceStyle = 'dark';
  if (!skin.icons && !skin.network) {
    values.CYLTabBarItemIconColor = normal;
    values.CYLTabBarItemSelectedIconColor = skin.tint;
  }
  return values;
}

const LOCAL_TABS: Array<{ title: string; image: string; identifier: string }> = [
  { title: 'Local Home', image: 'house', identifier: 'home' },
  { title: 'Local Message', image: 'message', identifier: 'message' },
  { title: 'Local Me', image: 'person', identifier: 'me' },
];

/** [EN] The bundled tabs as configuration attributes: their titles stay local whatever Remote Config says. [CN] 内置的 Tab（配置属性）：标题始终是本地的。 */
export function localTabAttributes(): Configuration[] {
  return LOCAL_TABS.map((tab) => ({
    CYLTabBarItemTitle: tab.title,
    CYLTabBarItemImage: `system:${tab.image}`,
    CYLTabBarItemSelectedImage: `system:${tab.image}.fill`,
    CYLTabBarItemIdentifier: tab.identifier,
  }));
}

/** [EN] Tab identifier -> its badge keys, for the remote tabs that have one (the remote titles are not taken). [CN] Tab 标识 -> 其角标键（不取远程标题）。 */
export function badgesOf(configuration: Configuration): Badges {
  const badges: Badges = {};
  const items = configuration[ITEMS];
  if (!Array.isArray(items)) return badges;
  for (const item of items as Array<Record<string, unknown>>) {
    const identifier = item?.CYLTabBarItemIdentifier;
    if (typeof identifier !== 'string') continue;
    const badge: Record<string, unknown> = {};
    if (BADGE_VALUE in item) badge[BADGE_VALUE] = item[BADGE_VALUE];
    if (BADGE_ATTRIBUTES in item) badge[BADGE_ATTRIBUTES] = item[BADGE_ATTRIBUTES];
    if (Object.keys(badge).length > 0) badges[identifier] = badge;
  }
  return badges;
}

/** [EN] The skin parameters and the tab badges of a loaded configuration (what the client stores). [CN] 已加载配置中的皮肤参数与 Tab 角标（客户端保存的内容）。 */
export function overlayOf(configuration: Configuration, version: number): Configuration {
  const overlay: Configuration = {};
  for (const key of [THEME_IDENTIFIER, THEMES, FOLLOWS_SYSTEM]) {
    if (configuration[key] != null) overlay[key] = configuration[key];
  }
  overlay[BADGES] = badgesOf(configuration);
  overlay[FETCHED_VERSION] = version;
  return overlay;
}

export function overlayBadges(overlay: Configuration): Badges {
  const badges = overlay[BADGES];
  return badges && typeof badges === 'object' ? (badges as Badges) : {};
}

/**
 * [EN] The tabs handed to `CYLTabBar` (`items`): the local tabs in the skin (holiday icons, faded when unselected, or network icons with the
 *      title prefix) with each tab's remote badge keys as extra attributes, so the Android core shows them from `CYLTabBarItemBadgeValue`.
 * [CN] 交给 `CYLTabBar` 的 Tab（`items`）：处于皮肤中的本地 Tab（节日图标，未选中时半透明；或网络图标与标题前缀），每个 Tab 的远程角标键作为额外属性，
 *      因此 Android 核心根据 `CYLTabBarItemBadgeValue` 显示角标。
 */
/** [EN] A tab's own images, by identifier (`image`, `selectedImage`), used instead of the system symbol names. [CN] 按标识给出的 Tab 自有图片，替代系统符号名。 */
export type LocalTabImages = Record<string, Pick<CYLTabBarItem, 'image' | 'selectedImage'>>;

/**
 * [EN] The tabs of the bar. `localImages` replaces the `system:` symbol names, which only iOS draws: on Android a tab without an icon
 *      also has no badge, because the badge sits on the icon (so the fetched NEW and dot did not show, 2026-12-09).
 * [CN] TabBar 的 Tab。`localImages` 替代只有 iOS 能绘制的 `system:` 符号名：在 Android 上没有图标的 Tab 也没有角标，因为角标位于图标上
 *      （因此拉取到的 NEW 与红点没有显示，2026-12-09）。
 */
export function tabBarItems(overlay: Configuration, dark: boolean, localImages?: LocalTabImages): CYLTabBarItem[] {
  const skin = skinNamed(shownSkin(overlay, dark), overlay[THEMES]);
  const badges = overlayBadges(overlay);
  return LOCAL_TABS.map((tab, index) => {
    const item: CYLTabBarItem = { title: tab.title, identifier: tab.identifier, image: `system:${tab.image}`, selectedImage: `system:${tab.image}.fill`, ...localImages?.[tab.identifier] };
    const icons = skin.icons;
    if (icons) {
      const icon = THEME_ICONS[icons[index % icons.length]!];
      if (icon) {
        item.image = icon.faded;
        item.selectedImage = icon.image;
      }
    } else if (skin.network) {
      const urls = skin.network.tabs[index % skin.network.tabs.length]!;
      item.title = `${skin.network.titlePrefix} ${tab.title}`;
      item.CYLTabBarItemImageURL = urls[0];
      item.CYLTabBarItemSelectedImageURL = urls[1];
      item.CYLTabBarItemImageURLSize = [24, 24];
    }
    return { ...item, ...badges[tab.identifier] };
  });
}

/**
 * [EN] The configuration handed to `CYLTabBar` next to `items`: every skin as a configuration skin and the shown one chosen. A change of
 *      `items` or of this makes the native view build the bar again, so the Android core shows the badges as at launch.
 * [CN] 与 `items` 一起交给 `CYLTabBar` 的配置：所有皮肤作为配置皮肤，并选中显示的那个。`items` 或它的变化会让原生视图重新创建 TabBar，因此 Android 核心与启动时一样显示角标。
 */
export function tabBarConfiguration(overlay: Configuration, dark: boolean): Configuration {
  const shown = shownSkin(overlay, dark);
  const themes: Configuration = {};
  for (const skin of SKINS) themes[skinId(skin)] = skinValues(skin);
  if (!(shown in themes)) themes[shown] = skinValues(skinNamed(shown, overlay[THEMES]));
  return { [THEME_IDENTIFIER]: shown, [THEMES]: themes };
}

/** [EN] `badges=<tab>:<value> ...`, `none` when there is none. [CN] `badges=<Tab>:<值> ...`，没有时为 `none`。 */
export function badgesLine(badges: Badges): string {
  const shown = Object.entries(badges)
    .filter(([, badge]) => asText(badge[BADGE_VALUE] ?? '') !== '')
    .map(([tab, badge]) => `${tab}:${asText(badge[BADGE_VALUE])}`);
  return `badges=${shown.length > 0 ? shown.join(' ') : 'none'}`;
}

export function statusLine(source: string, remote: boolean, skin: string, version: number, applied: string, error?: string): string {
  return `source=${source} remote=${remote} skin=${skin} version=${version} applied=${applied} error=${error ?? 'null'}`;
}

function publishedParameters(template: string): Record<string, { defaultValue?: { value?: unknown }; valueType?: string }> {
  const root = JSON.parse(template) as { parameters?: Record<string, { defaultValue?: { value?: unknown } }> };
  return root.parameters ?? {};
}

export function publishedValue(template: string, key: string): string | undefined {
  const value = publishedParameters(template)[key]?.defaultValue?.value;
  return value == null ? undefined : asText(value);
}

export function withPublished(template: string, skin: string, followsSystem?: boolean): string {
  const root = JSON.parse(template) as { parameters: Record<string, unknown> };
  root.parameters[THEME_IDENTIFIER] = { defaultValue: { value: skin }, valueType: 'STRING' };
  if (followsSystem !== undefined) root.parameters[FOLLOWS_SYSTEM] = { defaultValue: { value: String(followsSystem) }, valueType: 'BOOLEAN' };
  return JSON.stringify(root, null, 2);
}

export function withBadge(template: string, identifier: string, value: string): string {
  const root = JSON.parse(template) as { parameters: Record<string, { defaultValue: { value: string } }> };
  const parameter = root.parameters[ITEMS];
  if (!parameter) return template;
  const items = (JSON.parse(parameter.defaultValue.value) as Array<Record<string, unknown>>).map((item) =>
    item.CYLTabBarItemIdentifier === identifier ? { ...item, [BADGE_VALUE]: value } : item,
  );
  parameter.defaultValue.value = JSON.stringify(items);
  return JSON.stringify(root, null, 2);
}

/**
 * [EN] A fake Remote Config SERVER, in memory (the example has no storage library, so it starts again with each JS reload): the "published"
 *      template seeded from the bundled template.json, a version, an offline switch, and listeners told after a publish (real-time).
 * [CN] 内存中的 fake Remote Config「服务器」（示例没有存储库，因此每次重新加载 JS 都重新开始）：以内置 template.json 为初始内容的「已发布」模板、版本号、
 *      离线开关，以及发布后被通知的监听者（实时）。
 */
export class FakeRemoteConfigServer {
  version = 1;
  offline = false;
  private readonly listeners = new Set<(version: number) => void>();

  constructor(public template: string) {}

  get skin(): string {
    return publishedValue(this.template, THEME_IDENTIFIER) ?? '';
  }

  subscribe(listener: (version: number) => void): () => void {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  publish(skin: string, followsSystem?: boolean): number {
    return this.commit(withPublished(this.template, skin, followsSystem));
  }

  publishBadge(identifier: string, value: string): number {
    return this.commit(withBadge(this.template, identifier, value));
  }

  badge(identifier: string): string | undefined {
    const items = publishedValue(this.template, ITEMS);
    if (!items) return undefined;
    const item = (JSON.parse(items) as Array<Record<string, unknown>>).find((entry) => entry.CYLTabBarItemIdentifier === identifier);
    const value = item?.[BADGE_VALUE];
    return value == null ? undefined : asText(value);
  }

  /** [EN] A fetch: the latency, then [version, template]; fails while offline. [CN] 一次拉取：等待后返回 [版本, 模板]；离线时失败。 */
  async fetch(latencyMillis: number = FETCH_LATENCY_MILLIS): Promise<[number, string]> {
    await new Promise((resolve) => setTimeout(resolve, latencyMillis));
    if (this.offline) throw new Error('The fake server is offline.');
    return [this.version, this.template];
  }

  private commit(template: string): number {
    this.template = template;
    this.version += 1;
    const version = this.version;
    for (const listener of this.listeners) setTimeout(() => listener(version), 0);
    return version;
  }
}

/**
 * [EN] What the client keeps: the ACTIVATED values and the ones FETCHED for the next launch, plus the switches. In memory: "next launch" is the
 *      next start of the demo screen in the same JS session ("Simulate next launch").
 * [CN] 客户端保存的内容：已「激活」的值、为下次启动「已拉取」的值，以及开关。保存在内存中：“下次启动”是同一 JS 会话中演示界面的下一次启动（“Simulate next launch”）。
 */
export class SkinClientStore {
  active: Configuration | undefined;
  pending: Configuration | undefined;
  realtime = true;
  publishFollows = false;
  lastFetchMillis = -MIN_FETCH_MILLIS;

  promotePending(): boolean {
    if (!this.pending) return false;
    this.active = this.pending;
    this.pending = undefined;
    return true;
  }

  throttled(nowMillis: number, viaRealtime: boolean): boolean {
    return !viaRealtime && nowMillis - this.lastFetchMillis < MIN_FETCH_MILLIS;
  }

  clear(): void {
    this.active = undefined;
    this.pending = undefined;
  }
}

/** [EN] The page plate: from the skin's bar color toward its tint; the demo's mint-gray gradient without colors. [CN] 页面背板：由皮肤的 TabBar 色向强调色；没有颜色时为薄荷灰。 */
export function plateColors(skin: CYLSkin): string[] {
  const bar = skin.bar;
  if (!bar) return ['#A6FFE8', '#AFDCD9', '#B8B8C9'];
  const tint = skin.tint ?? bar;
  return [bar, mix(bar, tint, 0.45), mix(bar, tint, 0.8)];
}

/** [EN] White or near-black text, whichever reads better on the plate. [CN] 在背板上更易读的白色或近黑色文字。 */
export function textOn(plate: string[]): string {
  const luminance =
    plate.map((hex) => {
      const value = Number.parseInt(hex.slice(1), 16);
      return (0.299 * ((value >> 16) & 0xff) + 0.587 * ((value >> 8) & 0xff) + 0.114 * (value & 0xff)) / 255;
    }).reduce((a, b) => a + b, 0) / plate.length;
  return luminance < 0.55 ? '#FFFFFF' : '#1C1C1E';
}

function mix(color: string, other: string, amount: number): string {
  const a = Number.parseInt(color.slice(1), 16);
  const b = Number.parseInt(other.slice(1), 16);
  const channel = (shift: number) => Math.trunc(((a >> shift) & 0xff) * (1 - amount) + ((b >> shift) & 0xff) * amount);
  return `#${[16, 8, 0].map((shift) => channel(shift).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
}
