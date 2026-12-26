import { CYLTabBarStyleType, CYLTabButtonTapAnimationType, cyl_localizationKey } from 'cyl-tab-bar-controller';

/**
 * [EN] Item 49: the tab bar gallery (iOS CYLTabBarGalleryViewController, Android DemoGallery.kt): every scene is a tab bar
 *      built with the public API. A scene is data here; pages/GalleryScene builds it. Scenes that need a UIKit-only
 *      feature keep their row with the reason (as the Android gallery does).
 * [CN] 第 49 项：TabBar 场景展示：每个场景都是用公开 API 构建的 TabBar。场景在此为数据，由 pages/GalleryScene 构建。依赖 UIKit 专有功能的
 *      场景保留其行并说明原因（与 Android 相同）。
 *      [EN] `title`, `subtitle` and `unavailable` are localization keys (the English text); the pages show them through `CYLLocalizedString`.
 *      [CN] `title`、`subtitle` 与 `unavailable` 是本地化 key（即英文文本），页面通过 `CYLLocalizedString` 显示。
 */
export interface DemoGalleryScene {
  id: string;
  title: string;
  subtitle: string;
  /** [EN] Why it cannot be shown on HarmonyOS; undefined when it can. [CN] 鸿蒙上无法展示的原因。 */
  unavailable?: string;
  /** [EN] 'system' opens the ArkUI Tabs page instead of a CYLTabBarController. [CN] 'system' 打开 ArkUI Tabs 页面。 */
  system?: boolean;
  tabs?: number;
  style?: CYLTabBarStyleType;
  selected?: number;
  /** [EN] Badge per tab: '' dot, text, or undefined. [CN] 每个 Tab 的角标。 */
  badges?: (string | undefined)[];
  badgeColor?: string;
  /** [EN] Badge color per tab; wins over `badgeColor`. [CN] 每个 Tab 的角标颜色；优先于 `badgeColor`。 */
  badgeColors?: (string | undefined)[];
  tapAnimation?: CYLTabButtonTapAnimationType;
  /** [EN] Per-tab title colors (selected). [CN] 每个 Tab 的选中标题颜色。 */
  colors?: string[];
  backgrounds?: boolean;
  plus?: boolean;
  /** [EN] Per-tab suffix of the Lottie file path: the URL options "#tint=title", "#tint=#RRGGBBAA&darkTint=#RRGGBBAA". [CN] 每个 Tab 的 Lottie 路径后缀：URL 选项。 */
  lottieSuffixes?: string[];
  /** [EN] The plus button opens a menu instead of a page. [CN] 加号按钮打开菜单。 */
  plusMenu?: boolean;
  /** [EN] The identifier of a tab that opens a dialog instead of its page (cyl_customActionTabBarItemIdentifiers). [CN] 打开弹窗的 Tab。 */
  customAction?: string;
  insets?: number;
  lottie?: boolean;
  /** [EN] The middle tab pulses every 3 s until it is selected. [CN] 中间 Tab 每 3 秒跳动一次，直到被选中。 */
  suggest?: boolean;
  /** [EN] The fifth tab opens a menu of the other pages (issue #472). [CN] 第五个 Tab 打开其余页面的菜单。 */
  more?: boolean;
}

const LG = CYLTabBarStyleType.LiquidGlass;
const FD = CYLTabBarStyleType.FlatDesign;
const B = CYLTabButtonTapAnimationType.Bounce;

export interface DemoGallerySection {
  title: string;
  scenes: DemoGalleryScene[];
}

export const DEMO_GALLERY: DemoGallerySection[] = [
  { title: cyl_localizationKey('Basic'), scenes: [
    { id: 'system-3', title: cyl_localizationKey('System tab bar style'), subtitle: cyl_localizationKey('ArkUI Tabs, the system tab bar, for comparison'), system: true },
    { id: 'like-system', title: cyl_localizationKey('CYLTabBarController like system style'), subtitle: cyl_localizationKey('Three tabs; full width'), tabs: 3 },
    { id: 'mix', title: cyl_localizationKey('Mix styled and system items'), subtitle: cyl_localizationKey('Every tab bounces when tapped'), tabs: 5, tapAnimation: B },
    { id: 'liquid-photo', title: cyl_localizationKey('CYLTabBarController with Liquid Glass'), subtitle: cyl_localizationKey('"Photo" opens a dialog (cyl_customActionTabBarItemIdentifiers)'), tabs: 5, style: LG, customAction: 'photo' },
    { id: 'more-8', title: cyl_localizationKey('CYLTabBarController with 8 tabs'), subtitle: cyl_localizationKey('Eight tabs, full width'), tabs: 8 },
    { id: 'mix-8', title: cyl_localizationKey('Mix styled and system items with 8 tabs'), subtitle: cyl_localizationKey('Eight tabs that bounce'), tabs: 8, tapAnimation: B },
    { id: 'liquid-8', title: cyl_localizationKey('Liquid Glass with 8 tabs'), subtitle: cyl_localizationKey('Eight tabs with Liquid Glass'), tabs: 8, style: LG },
    { id: 'index-2', title: cyl_localizationKey('CYLTabBarController with non-zero default index'), subtitle: cyl_localizationKey('selectedIndex = 2 after presenting'), tabs: 5, selected: 2 },
    { id: 'flat-photo', title: cyl_localizationKey('Classic design on every system'), subtitle: cyl_localizationKey('CYLTabBarStyleTypeFlatDesign; "Photo" opens a dialog'), tabs: 5, style: FD, customAction: 'photo' },
    { id: 'liquid-badges', title: cyl_localizationKey('Liquid Glass with badges'), subtitle: cyl_localizationKey('New, 99+, a blue 1, a dot, none'), tabs: 5, style: LG, badges: ['new', '100', '1', '', undefined], badgeColors: [undefined, undefined, '#0000FF'] },
    { id: 'system-more', title: cyl_localizationKey('System tab bar with "More"'), subtitle: cyl_localizationKey('UIKit\'s "More" controller'), unavailable: cyl_localizationKey('n/a on HarmonyOS: ArkUI Tabs has no automatic "More" tab; see "8 tabs without the system More"') },
  ] },
  { title: cyl_localizationKey('Embed'), scenes: [
    { id: 'nav-embeds', title: cyl_localizationKey('A navigation bar above the tab bar controller'), subtitle: cyl_localizationKey('One navigation bar for all tabs'), tabs: 4 },
    { id: 'embeds-nav', title: cyl_localizationKey('CYLTabBarController embeds navigation stacks'), subtitle: cyl_localizationKey('A navigation stack in every tab (cyl_pushViewController)'), tabs: 4 },
  ] },
  { title: cyl_localizationKey('Animation'), scenes: [
    { id: 'colors', title: cyl_localizationKey('Customize the selected color'), subtitle: cyl_localizationKey('CYLTabBarItemSelectedTitleColor per tab'), tabs: 4, colors: ['#FF3B30', '#34C759', '#007AFF', '#AF52DE'] },
    { id: 'spring', title: cyl_localizationKey('Spring animation'), subtitle: cyl_localizationKey('A bounce on select and reselect'), tabs: 4, tapAnimation: B },
    { id: 'backgrounds', title: cyl_localizationKey('Background color change'), subtitle: cyl_localizationKey('CYLTabBarItemBackgroundColor / SelectedBackgroundColor'), tabs: 4, backgrounds: true },
    { id: 'pressed', title: cyl_localizationKey('With a pressed effect'), subtitle: cyl_localizationKey('Icons shrink and grow back on a tap'), tabs: 4, tapAnimation: CYLTabButtonTapAnimationType.Scale },
    { id: 'suggest', title: cyl_localizationKey('Suggest a click'), subtitle: cyl_localizationKey('The middle tab pulses every 3 s until it is selected'), tabs: 5, suggest: true },
  ] },
  { title: cyl_localizationKey('Irregular'), scenes: [
    { id: 'big-plus', title: cyl_localizationKey('A larger button in the middle'), subtitle: cyl_localizationKey('A raised round CYLPlusButton'), tabs: 4, plus: true },
  ] },
  { title: cyl_localizationKey('Customize click'), scenes: [
    { id: 'plus-menu', title: cyl_localizationKey('Custom action for the button click'), subtitle: cyl_localizationKey('The center button shows a menu instead of a page'), tabs: 4, plus: true, plusMenu: true },
    { id: 'bubble', title: cyl_localizationKey('Add a special reminder bubble'), subtitle: cyl_localizationKey('A NEW bubble above "Me"; "Photo" opens a dialog'), tabs: 5, badges: [undefined, undefined, undefined, undefined, 'NEW'], customAction: 'photo' },
  ] },
  { title: cyl_localizationKey('Remind'), scenes: [
    { id: 'system-remind', title: cyl_localizationKey('System remind style'), subtitle: cyl_localizationKey('Badges on the ArkUI system tab bar'), system: true },
    { id: 'imitate-remind', title: cyl_localizationKey('Imitate system remind style'), subtitle: cyl_localizationKey('The same badges on CYLTabBarController'), tabs: 4, badges: ['3', '', '100', undefined] },
    { id: 'remind-anim', title: cyl_localizationKey('Remind with animation'), subtitle: cyl_localizationKey('The icon jumps when tapped and the badge bounces'), tabs: 4, badges: ['3', undefined, '1', undefined], tapAnimation: B },
    { id: 'remind-gray', title: cyl_localizationKey('Customize remind style'), subtitle: cyl_localizationKey('A gray bubble instead of the red badge'), tabs: 4, badges: ['8', undefined, 'hot', undefined], badgeColor: '#8E8E93' },
  ] },
  { title: cyl_localizationKey('Lottie'), scenes: [
    { id: 'lottie', title: cyl_localizationKey('Lottie'), subtitle: cyl_localizationKey('Lottie tab icons that play on select'), tabs: 4, lottie: true },
    // [EN] The tint URL options (docs/Animated-Item.md, "Tint"): tab 1 "#tint=title" (the title color), tab 2 a fixed color with a dark one
    //      (8 digits are #RRGGBBAA: #FF3B3080 is red at half alpha, read as #AARRGGBB it would be an opaque dark purple), tab 3 none, tab 4 a fixed blue.
    // [CN] 着色 URL 选项（docs/Animated-Item.md，“Tint”）：Tab 1 "#tint=title"（标题颜色），Tab 2 固定颜色加深色模式颜色（8 位为 #RRGGBBAA：
    //      #FF3B3080 是半透明红色，按 #AARRGGBB 读则是不透明的深紫色），Tab 3 无，Tab 4 固定蓝色。
    { id: 'lottie-tint', title: cyl_localizationKey('Lottie tint URLs'), subtitle: cyl_localizationKey('#tint=title and a fixed #tint=#RRGGBBAA&darkTint=#RRGGBBAA tab icon'), tabs: 4, lottie: true,
      lottieSuffixes: ['#tint=title', '#tint=#FF3B3080&darkTint=#34C75980', '', '#tint=#007AFFFF'] },
  ] },
  { title: cyl_localizationKey('New APIs'), scenes: [
    { id: 'custom-action', title: cyl_localizationKey('Custom action on a regular tab'), subtitle: cyl_localizationKey('cyl_customActionTabBarItemIdentifiers'), tabs: 5, customAction: 'video' },
    { id: 'per-tab', title: cyl_localizationKey('Per-tab colors and backgrounds'), subtitle: cyl_localizationKey('Every tab has its own title color and background'), tabs: 4, colors: ['#FF9500', '#5856D6', '#FF2D55', '#34C759'], backgrounds: true },
    { id: 'accessibility', title: cyl_localizationKey('Accessibility identifiers'), subtitle: cyl_localizationKey('Each tab has an id cyl-tab-<identifier> and a screen reader label'), tabs: 5 },
    { id: 'centered-plus', title: cyl_localizationKey('Centered tabs around a plus button'), subtitle: cyl_localizationKey('cyl_itemEdgeInsets packs the tabs around the plus button'), tabs: 4, plus: true, insets: 30 },
    { id: 'insets', title: cyl_localizationKey('Edge insets'), subtitle: cyl_localizationKey('cyl_itemEdgeInsets 16 vp at each end'), tabs: 4, insets: 16 },
    { id: 'icon-rendering', title: cyl_localizationKey('Icon rendering mode (#787)'), subtitle: cyl_localizationKey('Template / original icons'), unavailable: cyl_localizationKey('n/a on HarmonyOS yet: tab icons are drawn as they are (no template tint)') },
  ] },
  { title: cyl_localizationKey('Liquid Glass robustness'), scenes: [
    { id: 'plus-stand-in', title: cyl_localizationKey('Plus stand-in after an item image changes'), subtitle: cyl_localizationKey('Liquid Glass only'), unavailable: cyl_localizationKey('n/a on HarmonyOS: the stand-in exists because UIKit rebuilds the Liquid Glass tab bar; ArkUI updates the plus button in place') },
    { id: 'more-editing', title: cyl_localizationKey('More editing with 8 tabs'), subtitle: cyl_localizationKey('UIKit\'s "More" editor'), unavailable: cyl_localizationKey('n/a on HarmonyOS: the "More" editor (Edit, drag, Done) is UIKit API') },
  ] },
  { title: cyl_localizationKey('More than five tabs'), scenes: [
    { id: 'more-menu', title: cyl_localizationKey('8 tabs without the system "More"'), subtitle: cyl_localizationKey('Issue #472: the fifth tab opens a menu of the other pages'), tabs: 5, more: true },
  ] },
];
