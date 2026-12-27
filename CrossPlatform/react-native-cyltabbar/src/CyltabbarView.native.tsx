import { useEffect, useMemo, useState } from 'react';
import { Image, type ImageSourcePropType, type ViewProps } from 'react-native';
import NativeCyltabbarView from './CyltabbarViewNativeComponent';

/**
 * A tab image: a name ("home", "system:house.fill"), or an image required from JS (`require('./home.png')`).
 */
export type CYLTabBarImage = string | ImageSourcePropType;

/**
 * [EN] A row of the long-press card of a tab or the plus button (docs/Tab-Card.md, "Item model"). `identifier` and `title` are
 *      required; `showsUnreadDot` (default false), `enabled` (default true) and `kind` (`'normal'` by default, or `'create'`, a "New item" row with a plus sign) are optional. A chosen
 *      row is reported by `onTabLongPressItemSelect`.
 * [CN] Tab 或 PlusButton 长按卡片的一行（docs/Tab-Card.md「Item model」）。`identifier` 与 `title` 必填；`showsUnreadDot`（默认 false）、
 *      `enabled`（默认 true）与 `kind`（`'normal'` 为默认，或 `'create'`，带加号的「新建」行）可选。选中的行由 `onTabLongPressItemSelect` 报告。
 */
export type CYLTabCardItem = {
  readonly identifier: string;
  readonly title: string;
  image?: CYLTabBarImage;
  showsUnreadDot?: boolean;
  enabled?: boolean;
  kind?: 'normal' | 'create';
};

export type CYLTabBarItem = {
  title?: string;
  image?: CYLTabBarImage;
  selectedImage?: CYLTabBarImage;
  identifier?: string;
  /**
   * Issue #787: "template" (one image, tinted with `iconColor` / `selectedIconColor`, else the bar's tint), "original"
   * (keeps its colors) or "automatic". Wins over the tab bar's `iconRenderingMode`.
   */
  iconRenderingMode?: CYLTabBarIconRenderingMode;
  /**
   * Icon colors such as "#8E8E93", unselected and selected.
   */
  iconColor?: string;
  selectedIconColor?: string;
  /**
   * The rows of the long-press card of this tab (docs/Tab-Card.md). Written to `CYLTabBarItemLongPressItems`.
   * [CN] 本 Tab 长按卡片的行（docs/Tab-Card.md），写入 `CYLTabBarItemLongPressItems`。
   */
  longPressItems?: CYLTabCardItem[];
  /**
   * Any other key of the configuration file, e.g. CYLTabBarItemTitlePositionAdjustment.
   */
  [key: string]: unknown;
};

/**
 * How a tab icon takes its colors (issue #787).
 */
export type CYLTabBarIconRenderingMode = 'template' | 'original' | 'automatic';

export type CYLTabBarPlusButton = {
  /**
   * The rows of the long-press card of the plus button (docs/Tab-Card.md). Written to `CYLTabBarItemLongPressItems`.
   * [CN] PlusButton 长按卡片的行（docs/Tab-Card.md），写入 `CYLTabBarItemLongPressItems`。
   */
  longPressItems?: CYLTabCardItem[];
  title?: string;
  /**
   * The button's image; or `backgroundImage`, a picture with the title drawn on it.
   */
  image?: CYLTabBarImage;
  /**
   * The image while it is selected or touched.
   */
  selectedImage?: CYLTabBarImage;
  backgroundImage?: CYLTabBarImage;
  /**
   * Its size in points / dp, `[width, height]` (default: its image and title).
   */
  size?: [number, number];
  /**
   * The size its images are drawn at, aspect fit, `[width, height]` (e.g. a 512 px network image).
   */
  imageSize?: [number, number];
  titleColor?: string;
  selectedTitleColor?: string;
  /**
   * A font as in a configuration file: a size (15), "bold:15", "Menlo-Regular:12".
   */
  titleFont?: string | number;
  /**
   * Its place among the tabs. It acts only when `keepsItemsSymmetric` is false: while that is true (the default) the
   * index is ignored and the button sits in the middle.
   * 仅在 `keepsItemsSymmetric` 为 false 时生效：为 true（默认）时忽略该索引，按钮位于正中。
   */
  index?: number;
  /**
   * Its vertical center: `multiplier * tabBarHeight + offset`.
   */
  centerYMultiplier?: number;
  centerYOffset?: number;
  /**
   * Whether the title lines up with the tab titles (default: with a title and no background image).
   */
  alignsTitle?: boolean;
  /**
   * Keeps the bar symmetric around the plus button: as many items on each side, extra tabs folding into "More" (default: true).
   * While it is true `index` is ignored; only false lets it act, as in the previous release.
   * 让 TabBar 围绕加号按钮左右对称：两侧项目数相同，多余的 Tab 折叠进「更多」（默认 true）。为 true 时忽略 `index`，只有 false 才让它生效，与上一版本相同。
   */
  keepsItemsSymmetric?: boolean;
  /**
   * Keeps the title visible on Liquid Glass.
   */
  keepsTitleVisible?: boolean;
  /**
   * Liquid Glass: the selection stays under the button while its own page is selected (Android always shows it).
   */
  showsSelection?: boolean;
  identifier?: string;
  /**
   * The plus button selects a page of its own: `onTabSelect(-1, identifier)`.
   */
  pageIdentifier?: string;
};

/**
 * Names of `CYLBadgeAnimationType`.
 */
export type CYLTabBarBadgeAnimation =
  | 'none' | 'scale' | 'shake' | 'bounce' | 'breathe' | 'leftRightOnce' | 'rightLeftOnce' | 'fadeInOnce' | 'rollingOnce' | 'scaleOnce';

const BADGE_ANIMATIONS: CYLTabBarBadgeAnimation[] = [
  'none', 'scale', 'shake', 'bounce', 'breathe', 'leftRightOnce', 'rightLeftOnce', 'fadeInOnce', 'rollingOnce', 'scaleOnce',
];

/**
 * A badge with a style (`CYLTabBarHostView.badgeAttributes`).
 */
export type CYLTabBarBadge = {
  /**
   * "" none, "dot" a red dot, anything else a number or text.
   */
  value: string;
  /**
   * A color such as "#AF52DE".
   */
  color?: string;
  animation?: CYLTabBarBadgeAnimation;
  /**
   * The dot's radius.
   */
  radius?: number;
  /**
   * Moves the badge from the icon's top-right corner, `[x, y]`.
   */
  centerOffset?: [number, number];
};

export type CYLTabBarProps = ViewProps & {
  /**
   * The tabs. They become CYLTabBarControllerTabBarItemsAttributes.
   */
  items?: CYLTabBarItem[];
  /**
   * "default" | "system" | "flatDesign" | "liquidGlass".
   */
  styleType?: string;
  /**
   * "light" | "dark" | "system": the tab bar's appearance (iOS).
   */
  userInterfaceStyle?: 'light' | 'dark' | 'system';
  /**
   * The tap animation of the tab buttons: "bounce", "scale", "zoomIn", "rotation", "flip", "fume"...
   */
  tapAnimation?: string;
  /**
   * Swiping on the tab bar switches tabs.
   */
  swipeToSwitchTab?: boolean;
  /**
   * The playback speed of the animated tab icons (1: the file's own).
   */
  animationSpeed?: number;
  /**
   * Issue #787: the icon rendering mode of every tab without its own.
   */
  iconRenderingMode?: CYLTabBarIconRenderingMode;
  /**
   * The icon colors of every tab without its own, such as "#8E8E93", unselected and selected.
   */
  iconColor?: string;
  selectedIconColor?: string;
  plusButton?: CYLTabBarPlusButton;
  /**
   * A resource route to a configuration file built into the app or in its sandbox (docs/Resource-Routes.md), e.g.
   * "bundle:Configurations?name=tabbar" or "sandbox:Caches/tabbar?name=tabbar&theme=dark". The file is read first;
   * the other props and `configuration` win over its keys.
   */
  configurationRoute?: string;
  /**
   * A resource route to a tab bar manifest (docs/Configuration-Manifest.md): tabs, plus button, themes and their images,
   * version, platforms. The manifest is read first; the other props and `configuration` win over it.
   */
  manifestRoute?: string;
  /**
   * The URL of a tab bar manifest to download (docs/Configuration-Manifest.md); the manifest is downloaded, and its
   * configuration is applied under the configuration of the other props, which win over it. A failed download falls back to
   * the cached or the embedded manifest, and `onManifestFail` says why.
   */
  manifestURL?: string;
  /**
   * The manifest was applied; the source is "remote", "cache" or "embedded".
   */
  onManifestApply?: (source: string) => void;
  /**
   * An animation (`cyl.animation.didStart` / `didPause` / `didResume` / `didStop`) or badge (`cyl.badge.didShow` /
   * `didClear` / `didBecomeReady` / `animationDidStart` / `animationDidStop`) moment of any tab view, with the info the
   * poster passed. Names match `AnimationEvents` and `BadgeEvents` of the CYLDeallocBlockExecutor library.
   */
  onLifecycleEvent?: (name: string, userInfo: Record<string, string>) => void;
  /**
   * The manifest could not be downloaded; the message says why, and another source was used if there was one.
   */
  onManifestFail?: (message: string) => void;
  /**
   * Any other key of the configuration file (docs/Configuration-File.md); it wins over the props above.
   */
  configuration?: Record<string, unknown>;
  selectedIndex?: number;
  badgeValues?: string[];
  /**
   * The plus button's badge: "" none, "dot" a red dot, anything else a text.
   */
  plusButtonBadgeValue?: string;
  badgeAnimation?: CYLTabBarBadgeAnimation;
  /**
   * Badges with a style, one per tab (null leaves the tab to `badgeValues`).
   */
  badgeStyles?: (CYLTabBarBadge | null)[];
  /**
   * The plus button's badge with a style; wins over `plusButtonBadgeValue`.
   */
  plusButtonBadge?: CYLTabBarBadge;
  /**
   * An image covering each tab's icon in both states, null for none.
   */
  tabCoverImages?: (CYLTabBarImage | null)[];
  /**
   * The covers while the tab bar is dark (the skin's interface style first, else the system), by the same index as
   * `tabCoverImages`. Without an entry the light cover shows in both; an entry without a light one shows no cover.
   */
  tabCoverDarkImages?: (CYLTabBarImage | null)[];
  /**
   * A tab was tapped; the plus button's own page (`plusButton.pageIdentifier`) gives index -1.
   */
  onTabSelect?: (index: number, identifier: string) => void;
  onPlusButtonPress?: () => void;
  /**
   * A long press on a tab (its index) or the plus button (-1), with the title it shows. On Android the plus button reports only when some tab or the button has long press rows.
   */
  onTabLongPress?: (index: number, identifier: string, title: string) => void;
  /**
   * A row of a long-press card was chosen; the card is gone when this runs. The tab is given by its index (-1 for the plus button),
   * identifier and title; `itemIdentifier` is the row.
   * [CN] 选中了长按卡片的一行；运行时卡片已经消失。Tab 由下标（PlusButton 为 -1）、标识与标题给出；`itemIdentifier` 为该行。
   */
  onTabLongPressItemSelect?: (index: number, identifier: string, itemIdentifier: string, title: string) => void;
  /**
   * Login (issue #19): whether the user is logged in. While logged out, tapping a tab listed in the configuration's
   * `CYLTabBarControllerLoginRequiredTabBarItemIdentifiers` calls `onLoginRequest` instead of selecting it; show your
   * login screen, then set `loggedIn` and `selectedIndex`. Left undefined, the tab bar uses the state the library cached
   * (kept across launches) and reports it with `onLoginStateChange`.
   */
  loggedIn?: boolean;
  onLoginRequest?: (index: number, identifier: string, title: string) => void;
  /**
   * The login state the tab bar uses, sent once it is built: start from it to keep the login across launches.
   */
  onLoginStateChange?: (loggedIn: boolean) => void;
  /**
   * The language of the library's own texts (badge and plus button accessibility texts) and of the layout direction: a
   * language code such as 'ar' or 'zh-Hans'; undefined for the device language. A right-to-left language lays the tab bar
   * out right to left. The tab titles come from `items`: translate them there.
   */
  language?: string;
  /**
   * Hides or shows the tab bar, animated, in every style (`-[CYLTabBarController setTabBarHidden:animated:]`). A hidden
   * tab bar takes no touches: the page under it gets them.
   */
  tabBarHidden?: boolean;
  /**
   * [EN] UNVERIFIED (static, 2026-12-05). Called with `bottomOverlayInset`: how much of the page the bar covers (its height,
   *      safe area included; 0 while `tabBarHidden`). Use it as the bottom padding of a list's content, not of the page.
   * [CN] 未验证（静态编写，2026-12-05）。回调 `bottomOverlayInset`：TabBar 覆盖页面的高度（含安全区；`tabBarHidden` 时为 0）。
   *      用作列表内容的底部内边距，而不是页面的内边距。
   */
  onBottomOverlayInsetChange?: (bottomOverlayInset: number) => void;
  /**
   * Issue #426: each increase simulates a memory warning once (`+[CYLTabBarController cyl_simulateMemoryWarningForTabBarController:]`);
   * `onMemoryWarning` then reports what happened to each tab, one line per tab, in the library's language. The
   * configuration decides what is unloaded (`CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning`,
   * `CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers`).
   */
  memoryWarningRequest?: number;
  onMemoryWarning?: (report: string) => void;
  /**
   * The playback speed of every tab icon animation (`tabBarItemAnimationSpeed`), e.g. 0.25 to 3; undefined or 0 or less:
   * the library's default. Applies to the animations already playing (`animationSpeed` is the speed in the
   * configuration: it is read when the tab bar is built).
   */
  playbackSpeed?: number;
  /**
   * Whether the tab icon animations repeat until this is false (`tabBarItemAnimationLoops`); applies to the animations
   * already playing.
   */
  playbackLoops?: boolean;
  /**
   * Each increase plays every tab icon animation again from progress 0, with `playbackSpeed` and `playbackLoops`
   * ("Play all", `-[CYLTabBarController cyl_playAllTabBarItemAnimations]`).
   */
  playAllRequest?: number;
  /**
   * True pauses every playing tab icon animation, false resumes them (the events `cyl.animation.didPause` / `didResume` follow).
   * Drive it from scroll events, for example with `LifecycleCenter.whileUserScrolls` and `useLifecycle().scrollHandlers`.
   */
  animationsPaused?: boolean;
  /**
   * The title offset of every tab, [horizontal, vertical], set at runtime (`-[CYLTabBarController setTitlePositionAdjustment:]`)
   * without building the tab bar again; it wins over `CYLTabBarControllerTitlePositionAdjustment` of the configuration. A
   * plus button that aligns its title follows. Undefined keeps the configuration's.
   */
  titlePositionAdjustment?: [number, number];
};

/**
 * A required image becomes its URL (Metro serves it over http in debug, a file in release); the native view loads it into
 * an image before it builds the tab bar.
 */
function addImage(target: Record<string, unknown>, key: string, image?: CYLTabBarImage) {
  if (image == null) {
    return;
  }
  if (typeof image === 'string') {
    target[key] = image;
    return;
  }
  const source = Image.resolveAssetSource(image);
  if (source?.uri) {
    target[key] = source.uri;
  }
}

/**
 * A required image's URL, or a name / URL string as it is; "" for none.
 */
function imageValue(image?: CYLTabBarImage | null): string {
  if (image == null) return '';
  if (typeof image === 'string') return image;
  return Image.resolveAssetSource(image)?.uri ?? '';
}

/**
 * [EN] How a prop is copied: when truthy, or when not null. [CN] 属性的复制条件：为真值时，或不为 null 时。
 */
type CYLKeyRule = 'truthy' | 'defined';
type CYLKeyMap = ReadonlyArray<readonly [prop: string, key: string, rule: CYLKeyRule]>;

const CONTROLLER_KEYS: CYLKeyMap = [
  ['styleType', 'CYLTabBarControllerStyleType', 'truthy'],
  ['userInterfaceStyle', 'CYLTabBarControllerUserInterfaceStyle', 'truthy'],
  ['tapAnimation', 'CYLTabBarControllerTabButtonTapAnimation', 'truthy'],
  ['swipeToSwitchTab', 'CYLTabBarControllerSwipeToSwitchTab', 'defined'],
  ['animationSpeed', 'CYLTabBarControllerTabBarItemAnimationSpeed', 'defined'],
  ['iconRenderingMode', 'CYLTabBarControllerIconRenderingMode', 'truthy'],
  ['iconColor', 'CYLTabBarControllerIconColor', 'truthy'],
  ['selectedIconColor', 'CYLTabBarControllerSelectedIconColor', 'truthy'],
];

const ITEM_KEYS: CYLKeyMap = [
  ['title', 'CYLTabBarItemTitle', 'defined'],
  ['identifier', 'CYLTabBarItemIdentifier', 'defined'],
  ['iconRenderingMode', 'CYLTabBarItemIconRenderingMode', 'truthy'],
  ['iconColor', 'CYLTabBarItemIconColor', 'truthy'],
  ['selectedIconColor', 'CYLTabBarItemSelectedIconColor', 'truthy'],
];

const PLUS_BUTTON_KEYS: CYLKeyMap = [
  ['title', 'CYLTabBarItemTitle', 'defined'],
  ['titleColor', 'CYLTabBarItemTitleColor', 'truthy'],
  ['selectedTitleColor', 'CYLTabBarItemSelectedTitleColor', 'truthy'],
  ['titleFont', 'CYLTabBarItemTitleFont', 'defined'],
  ['index', 'CYLPlusButtonIndexInTabBar', 'defined'],
  ['centerYMultiplier', 'CYLPlusButtonCenterYMultiplier', 'defined'],
  ['centerYOffset', 'CYLPlusButtonCenterYOffset', 'defined'],
  ['alignsTitle', 'CYLPlusButtonAlignsTitle', 'defined'],
  ['keepsItemsSymmetric', 'CYLPlusButtonKeepsItemsSymmetric', 'defined'],
  ['keepsTitleVisible', 'CYLPlusButtonKeepsTitleVisible', 'defined'],
  ['showsSelection', 'CYLPlusButtonShowsSelection', 'defined'],
  ['identifier', 'CYLTabBarItemIdentifier', 'truthy'],
  ['pageIdentifier', 'CYLTabBarItemPageIdentifier', 'truthy'],
  ['size', 'CYLPlusButtonSize', 'truthy'],
  ['imageSize', 'CYLPlusButtonImageSize', 'truthy'],
];

/**
 * [EN] Copies the props of `source` that pass their rule into `target`, under their keys. [CN] 把 `source` 中满足条件的属性按 key 复制到 `target`。
 */
function copyKeys(target: Record<string, unknown>, source: object, keys: CYLKeyMap): void {
  const values = source as Record<string, unknown>;
  for (const [prop, key, rule] of keys) {
    const value = values[prop];
    if (rule === 'truthy' ? Boolean(value) : value != null) {
      target[key] = value;
    }
  }
}

/**
 * [EN] The rows of a long-press card as configuration dictionaries (`CYLTabBarItemLongPressItems`): `kind` defaults to `normal`,
 *      the image is written as a tab image is, and the other fields are written only when they are set.
 * [CN] 长按卡片的行写成配置字典（`CYLTabBarItemLongPressItems`）：`kind` 默认为 `normal`；图片的写法与 Tab 图片相同；其他字段仅在设置时写入。
 */
function cardRows(items: CYLTabCardItem[]): Record<string, unknown>[] {
  return items.map((item) => {
    const row: Record<string, unknown> = { identifier: item.identifier, title: item.title, kind: item.kind ?? 'normal' };
    if (item.showsUnreadDot != null) {
      row.showsUnreadDot = item.showsUnreadDot;
    }
    if (item.enabled != null) {
      row.enabled = item.enabled;
    }
    addImage(row, 'image', item.image);
    return row;
  });
}

function itemAttributes({ title, image, selectedImage, identifier, iconRenderingMode, iconColor, selectedIconColor, longPressItems, ...rest }: CYLTabBarItem): Record<string, unknown> {
  const item: Record<string, unknown> = { ...rest };
  copyKeys(item, { title, identifier, iconRenderingMode, iconColor, selectedIconColor }, ITEM_KEYS);
  addImage(item, 'CYLTabBarItemImage', image);
  addImage(item, 'CYLTabBarItemSelectedImage', selectedImage);
  if (longPressItems != null) {
    item.CYLTabBarItemLongPressItems = cardRows(longPressItems);
  }
  return item;
}

function plusButtonAttributes(plusButton: CYLTabBarPlusButton): Record<string, unknown> {
  const plus: Record<string, unknown> = {};
  copyKeys(plus, plusButton, PLUS_BUTTON_KEYS);
  addImage(plus, 'CYLTabBarItemImage', plusButton.image);
  addImage(plus, 'CYLTabBarItemSelectedImage', plusButton.selectedImage);
  addImage(plus, 'CYLPlusButtonBackgroundImage', plusButton.backgroundImage);
  if (plusButton.longPressItems != null) {
    plus.CYLTabBarItemLongPressItems = cardRows(plusButton.longPressItems);
  }
  return plus;
}

export function buildConfiguration(props: CYLTabBarProps): Record<string, unknown> {
  const configuration: Record<string, unknown> = {};
  if (props.configurationRoute) {
    configuration.CYLTabBarControllerConfigurationRoute = props.configurationRoute;
  }
  if (props.manifestRoute) {
    configuration.CYLTabBarControllerManifestRoute = props.manifestRoute;
  }
  copyKeys(configuration, props, CONTROLLER_KEYS);
  if (props.items) {
    configuration.CYLTabBarControllerTabBarItemsAttributes = props.items.map(itemAttributes);
  }
  if (props.plusButton) {
    configuration.CYLTabBarControllerPlusButton = plusButtonAttributes(props.plusButton);
  }
  return { ...configuration, ...props.configuration };
}

/**
 * [EN] The native login state: -1 unknown (the library's cached state is used), 1 logged in, 0 logged out. [CN] 原生登录状态：-1 未知（使用库缓存的状态），1 已登录，0 未登录。
 */
function loginStateValue(loggedIn: boolean | undefined): number {
  if (loggedIn === undefined) {
    return -1;
  }
  return loggedIn ? 1 : 0;
}

/**
 * The native tab bar of CYLTabBarController (iOS) and its Android port. It draws only the bar: render the pages yourself
 * and switch them in `onTabSelect`. Put it at the bottom of the screen; it takes the bar's height, safe area included.
 */
export function CYLTabBar(props: CYLTabBarProps) {
  const {
    style,
    items: _items,
    styleType: _styleType,
    plusButton: _plusButton,
    configuration: _configuration,
    userInterfaceStyle: _userInterfaceStyle,
    tapAnimation: _tapAnimation,
    swipeToSwitchTab: _swipeToSwitchTab,
    animationSpeed: _animationSpeed,
    iconRenderingMode: _iconRenderingMode,
    iconColor: _iconColor,
    selectedIconColor: _selectedIconColor,
    onTabSelect,
    onPlusButtonPress,
    onTabLongPress,
    onTabLongPressItemSelect,
    onLoginRequest,
    onLoginStateChange,
    loggedIn,
    language,
    tabBarHidden,
    memoryWarningRequest,
    playbackSpeed,
    playbackLoops,
    playAllRequest,
    animationsPaused,
    onMemoryWarning,
    titlePositionAdjustment,
    manifestURL,
    onManifestApply,
    onLifecycleEvent,
    onManifestFail,
    selectedIndex,
    badgeValues,
    plusButtonBadgeValue,
    badgeAnimation,
    badgeStyles,
    plusButtonBadge,
    tabCoverImages,
    tabCoverDarkImages,
    onBottomOverlayInsetChange,
    ...rest
  } = props;
  const [height, setHeight] = useState<number | undefined>(undefined);
  useEffect(() => {
    if (height !== undefined) {
      onBottomOverlayInsetChange?.(tabBarHidden ? 0 : height);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [height, tabBarHidden]);
  const configuration = useMemo(
    () => JSON.stringify(buildConfiguration(props)),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [props.items, props.styleType, props.plusButton, props.configuration, props.configurationRoute, props.manifestRoute, props.userInterfaceStyle, props.tapAnimation,
      props.swipeToSwitchTab, props.animationSpeed, props.iconRenderingMode, props.iconColor, props.selectedIconColor]
  );
  return (
    <NativeCyltabbarView
      {...rest}
      style={[{ height: height ?? 83 }, style]}
      configuration={configuration}
      selectedIndex={selectedIndex ?? -1}
      badgeValues={badgeValues ?? []}
      plusButtonBadgeValue={plusButtonBadgeValue ?? ''}
      badgeAnimation={Math.max(0, BADGE_ANIMATIONS.indexOf(badgeAnimation ?? 'none'))}
      badgeStyles={badgeStyles ? JSON.stringify(badgeStyles) : ''}
      plusButtonBadgeStyle={plusButtonBadge ? JSON.stringify(plusButtonBadge) : ''}
      tabCoverImages={(tabCoverImages ?? []).map(imageValue)}
      tabCoverDarkImages={(tabCoverDarkImages ?? []).map(imageValue)}
      loginState={loginStateValue(loggedIn)}
      language={language ?? ''}
      tabBarHidden={tabBarHidden ?? false}
      memoryWarningRequest={memoryWarningRequest ?? 0}
      playbackSpeed={playbackSpeed ?? 0}
      playbackLoops={playbackLoops ?? false}
      playAllRequest={playAllRequest ?? 0}
      animationsPaused={animationsPaused ?? false}
      titlePositionAdjustment={titlePositionAdjustment ?? []}
      manifestURL={manifestURL ?? ''}
      onManifestApply={(event) => onManifestApply?.(event.nativeEvent.source)}
      onLifecycleEvent={(event) => {
        let info: Record<string, string> = {};
        try {
          info = JSON.parse(event.nativeEvent.userInfo) as Record<string, string>;
        } catch {
          // A malformed payload still reports the moment. 载荷无效时仍报告该时机。
        }
        onLifecycleEvent?.(event.nativeEvent.name, info);
      }}
      onManifestFail={(event) => onManifestFail?.(event.nativeEvent.message)}
      onMemoryWarning={(event) => onMemoryWarning?.(event.nativeEvent.report)}
      onLoginStateChange={(event) => onLoginStateChange?.(event.nativeEvent.loggedIn)}
      onLoginRequest={(event) =>
        onLoginRequest?.(event.nativeEvent.index, event.nativeEvent.identifier, event.nativeEvent.title)
      }
      onTabLongPress={(event) =>
        onTabLongPress?.(event.nativeEvent.index, event.nativeEvent.identifier, event.nativeEvent.title)
      }
      onTabLongPressItemSelect={(event) =>
        onTabLongPressItemSelect?.(
          event.nativeEvent.index,
          event.nativeEvent.identifier,
          event.nativeEvent.itemIdentifier,
          event.nativeEvent.title,
        )
      }
      onTabSelect={(event) => onTabSelect?.(event.nativeEvent.index, event.nativeEvent.identifier)}
      onPlusButtonPress={() => onPlusButtonPress?.()}
      onTabBarLayout={(event) => {
        const next = event.nativeEvent.height;
        if (next > 0 && next !== height) setHeight(next);
      }}
    />
  );
}
