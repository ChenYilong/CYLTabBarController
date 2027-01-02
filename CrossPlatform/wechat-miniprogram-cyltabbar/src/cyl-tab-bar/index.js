/**
 * [EN] cyl-tab-bar: CYLTabBarController for WeChat Mini Program. A custom tab bar component that takes a
 *      CYLTabBarController configuration (the same keys as the iOS and Android libraries, docs/Configuration-File.md)
 *      and renders the tabs, a raised plus button, badges, skins and the style types. Use it inside the mini program's
 *      `custom-tab-bar` (app.json: "tabBar": {"custom": true}). Events: `select`, `reselect`, `plustap`,
 *      `loginrequired`, `longpress`, `doubletap`, `longpressitem`, `reorder`; methods: `resetTabOrder`, `cylSelectIdentifier`, `cylShowBadgeValue`, `cylShowBadge`, `cylClearBadge`,
 *      `cylSetThemeIdentifier`, `cylSetHiddenIdentifiers`, `cylSetTabBarHidden`.
 * [CN] cyl-tab-bar：微信小程序版 CYLTabBarController。自定义 TabBar 组件，接收 CYLTabBarController 配置（与 iOS、Android
 *      库相同的键，见 docs/Configuration-File.md），渲染 Tab、凸起的 PlusButton、角标、皮肤与样式。在小程序的
 *      `custom-tab-bar` 中使用（app.json："tabBar": {"custom": true}）。事件：`select`、`reselect`、`plustap`、
 *      `loginrequired`、`longpress`、`doubletap`、`longpressitem`、`reorder`；方法：`resetTabOrder`、`cylSelectIdentifier`、`cylShowBadgeValue`、`cylShowBadge`、`cylClearBadge`、
 *      `cylSetThemeIdentifier`、`cylSetHiddenIdentifiers`、`cylSetTabBarHidden`。
 */
const { cylReadConfiguration } = require('./cyl_configuration');
const { resolvePlusLayout, CYL_MINIPROGRAM_STYLE_ROW } = require('./cyl_plus_layout');
const { cylBadgeAnimationClass } = require('./cyl_debug');
const { cylBadgeBoxStyle, cylBadgeParseAttributes } = require('../cyl-badge/cyl_badge_model');
const { cardLayout, CARD } = require('../cyl-tab-card/cyl_tab_card');
const CARD_CLOSE_MS = CARD.closeMs;
const { cylTabBarItemStyle, cylTabBarItemStyleForStyleType, cylGlassLensStyle } = require('./cyl_tab_bar_item_style');
// Pending: replace the vendored copy with the npm package after the library is published (owner's OK): see ../cyl-dealloc-block-executor/VENDORED.md.
const { LifecycleController } = require('../cyl-utils/index');
const { BadgeEvents } = require('./cyl_badge_events');
const { cylLensTravelOffset, cylLensTravelDuration } = require('./cyl_lens_travel');
const { CylTapRecovery, touchId } = require('../cyl-utils/cyl_tap_recovery');
const { createOrderSession, DEFAULT_ORDER_KEY } = require('../cyl-utils/cyl_more_sheet_session');
const { createWxOrderStorage } = require('../cyl-utils/cyl_order_storage');
const { CYL_MORE_SHEET_DEBUG, cylMoreSheetPlainMessage } = require('../cyl-more-sheet/cyl_more_sheet_debug');

/**
 * [EN] Heights in px from the stylesheets: the bar (index.wxss `.cyl-tab`, Liquid Glass `.cyl-style-liquidGlass .cyl-tab`),
 *      a tab's default icon and its title (cyl-tab-bar-item: 2 gap + 12 line) and the plus title (2 gap + 12 line).
 * [CN] 来自样式表的高度（px）：TabBar（index.wxss `.cyl-tab`，液态玻璃 `.cyl-style-liquidGlass .cyl-tab`）、Tab 的默认图标
 *      及其标题（cyl-tab-bar-item：间距 2 + 行 12）以及 PlusButton 标题（间距 2 + 行 12）。
 */
/**
 * [EN] The default bar height when the app sets no `tabBarHeight`: 48 px, the WeChat native tab bar's height (measured in
 *      WeChat DevTools 3.17.6, iPhone 12/13 Pro: a page is 82 px shorter with the native tab bar, minus the 34 px safe
 *      area), so the bar matches the system tab bar as on iOS, Android and HarmonyOS. It was 50 px before 2026-11-22.
 * [CN] App 未设置 `tabBarHeight` 时的默认高度：48 px，即微信原生 tabBar 的高度（微信开发者工具 3.17.6、iPhone 12/13 Pro 实测：有原生 tabBar 时
 *      页面矮 82 px，减去 34 px 安全区），与 iOS、Android、鸿蒙一样与系统 TabBar 等高。2026-11-22 之前为 50 px。
 */
const CYL_BAR_HEIGHT = 48;
const CYL_LIQUID_GLASS_BAR_HEIGHT = 62;
const CYL_ITEM_ICON_HEIGHT = 28;
const CYL_ITEM_TITLE_HEIGHT = 14;
const CYL_PLUS_TITLE_HEIGHT = 14;
// [EN] The glass tab titles' move down to the iOS height (35.7 pt; master placed them 2.2 pt higher). [CN] 玻璃上 Tab 标题下移至 iOS 高度（35.7 pt；master 的位置高 2.2 pt）。
const CYL_GLASS_TITLE_SHIFT = 2.2;
// [EN] The 10 pt of end padding the first glass slot carries (index.wxss; the same 10 pt overhang at every end). [CN] 首个玻璃槽位带有的 10 pt 端部内边距（index.wxss；两端同为 10 pt 的 overhang）。
const CYL_GLASS_END_SPACE = 10;

/**
 * [EN] The line of the tab titles, from the first tab: its icon height (animation or image size, else 28 px, as
 *      cyl-tab-bar-item draws it) and the vertical offset of its title (CYLTabBarItemTitlePositionAdjustment). Glass tab
 *      titles move down by CYL_GLASS_TITLE_SHIFT (2.2 pt) to the iOS reference (35.7 pt), added to their own offset in cylSlot.
 *      The PlusButton title follows the same line.
 * [CN] Tab 标题所在的行，取自第一个 Tab：其图标高度（动画或图片尺寸，否则 28 px，与 cyl-tab-bar-item 的绘制一致）与其标题的垂直偏移
 *      （CYLTabBarItemTitlePositionAdjustment）。玻璃上的 Tab 标题下移 CYL_GLASS_TITLE_SHIFT（2.2 pt）至 iOS 参考（35.7 pt），
 *      在 cylSlot 中加到其自身偏移上。PlusButton 标题跟随同一行。
 */
/**
 * [EN] The classic bar's height: `tabBarHeight` when the app sets one (more than 0), else the system tab bar's 48 px.
 * [CN] 经典 TabBar 的高度：App 设置了 `tabBarHeight`（大于 0）时使用它，否则为系统 tabBar 的 48 px。
 */
function cylBarHeight(tabBarHeight) {
  const value = Number(tabBarHeight);
  return Number.isFinite(value) && value > 0 ? value : CYL_BAR_HEIGHT;
}

/**
 * [EN] The height of the catcher over the bar: the bar (classic: its height and the bottom safe area; Liquid Glass: the capsule and the gap under it)
 *      plus the part of the raised plus button and of its enlarged touchable area (CYLPlusButtonTouchableAreaScale) above the bar (docs/Tab-Card.md: "the overlay catches every touch, the bar's included").
 * [CN] TabBar 之上捕获层的高度：TabBar 本身（经典：其高度加底部安全区；液态玻璃：胶囊及其下方的间隙）加上凸起的 PlusButton 及其放大的可点击区域
 *      （CYLPlusButtonTouchableAreaScale）位于 TabBar 之上的部分（docs/Tab-Card.md：“遮罩捕获每一次触摸，包括 TabBar 上的”）。
 */
function cylCatcherStyle(glass, tabBarHeight, slots) {
  const plus = (slots || []).find((slot) => slot.isPlusButton);
  const top = plus ? Number(/top:\s*(-?[\d.]+)px/.exec(plus.buttonStyle || '')?.[1]) : 0;
  const height = plus ? Number(/(?:^|;\s*)height:\s*([\d.]+)px/.exec(plus.buttonStyle || '')?.[1]) : 0;
  const hitTop = plus ? Number(/(?:^|;\s*)top:\s*(-?[\d.]+)%/.exec(plus.hitStyle || '')?.[1] || 0) : 0;
  // [EN] The higher of the button's top and its touchable area's top (a percentage of the button's height). [CN] 按钮顶部与其可点击区域顶部（按钮高度的百分比）中更高的那个。
  const raise = Math.max(0, -top || 0, -(top + (height * hitTop) / 100) || 0);
  return glass
    ? `height: calc(${CYL_LIQUID_GLASS_BAR_HEIGHT}px + max(8px, env(safe-area-inset-bottom)) + ${raise}px);`
    : `height: calc(${cylBarHeight(tabBarHeight)}px + env(safe-area-inset-bottom) + ${raise}px);`;
}

/**
 * [EN] A glass tab's title offset: its own offset with CYL_GLASS_TITLE_SHIFT added to the vertical part.
 * [CN] 玻璃 Tab 的标题偏移：自身偏移，其垂直分量加上 CYL_GLASS_TITLE_SHIFT。
 */
function cylGlassTitleOffset(offset) {
  const own = offset || {};
  return { horizontal: own.horizontal || 0, vertical: (own.vertical || 0) + CYL_GLASS_TITLE_SHIFT };
}

function cylTitleLine(slots) {
  const slot = slots.find((candidate) => candidate.item);
  const size = slot ? (slot.item.animationSize || slot.item.imageSize) : null;
  const match = /,\s*([\d.]+)\s*\}/.exec(size || '');
  const offset = slot?.item.titlePositionAdjustment ? Number(slot.item.titlePositionAdjustment.vertical) : 0;
  return {
    iconHeight: match ? Number(match[1]) : CYL_ITEM_ICON_HEIGHT,
    titleOffset: Number.isFinite(offset) ? offset : 0,
  };
}

/**
 * [EN] The badge text shown for a value: numbers above 99 read "99+"; '' means no badge.
 * [CN] 角标显示的文字：大于 99 的数字显示 "99+"；'' 表示没有角标。
 */
/**
 * [EN] The selected icon playback of every tab bar of the app. A mini program gives each tab page its own tab bar, so
 *      the tapped bar starts the icon at once and records when; the bar of the page that appears continues from that
 *      moment instead of starting again (before, the animation started 100-300 ms late on a new bar, half over).
 * [CN] App 中所有 TabBar 共享的选中图标播放记录。小程序中每个 Tab 页面都有自己的 TabBar，因此被点击的 TabBar 立即
 *      开始播放并记录时间；出现的页面的 TabBar 从该时刻继续，而不是重新开始（之前动画在新 TabBar 上晚 100-300 ms
 *      才开始，已过一半）。
 */
const cylPlayback = { key: '', startedAt: 0 };
const CYL_PLAYBACK_WINDOW = 3000;

/**
 * [EN] The tab tapped last, shared by every bar of the app (each tab page has its own bar). A page shown by the tap draws
 *      this selection at once, instead of its own stale one (the lens sat on the previous tab for a moment, then jumped).
 * [CN] 最后被点击的 Tab，App 中所有 TabBar 共享（每个 Tab 页面都有自己的 TabBar）。被点击而显示的页面立即绘制这个选中项，
 *      而不是自己过期的选中项（之前透镜先停在上一个 Tab，随后才跳过去）。
 */
const cylLastSelection = { context: '', key: '', time: 0, from: '', lefts: null, leftKeys: null };

/**
 * [EN] Every attached bar of the app. A tap selects the tab in each bar of the same configuration context at once, so
 *      the page that wx.switchTab shows next, often a cached page drawn before any of its JavaScript runs, already has
 *      the new selection: pageLifetimes.show and the page's onShow come at least one frame too late, and the previous
 *      tab flashed first.
 * [CN] App 中所有已挂载的 TabBar。点击会立即在同一配置上下文的每个 TabBar 中选中该 Tab，因此 wx.switchTab 接下来显示的
 *      页面（通常是在其 JavaScript 运行前就已绘制的缓存页面）已带有新的选中项：pageLifetimes.show 与页面的 onShow
 *      至少晚一帧，之前会先闪现上一个 Tab。
 */
const cylLiveBars = new Set();

/**
 * [EN] A copy of the page parameters of an item for an event: a host that edits the detail it receives changes neither the model nor a later event.
 * [CN] 事件所带的 Tab 页面参数的副本：宿主修改收到的 detail，既不会改变模型，也不会改变之后的事件。
 */
function cylCopyParameters(value) {
  if (Array.isArray(value)) {
    return value.map(cylCopyParameters);
  }
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.entries(value).map(([name, entry]) => [name, cylCopyParameters(entry)]));
  }
  return value;
}

// [EN] How long the tap that follows the lift of a finished long press may still be swallowed. [CN] 已完成长按的抬起之后的 tap 仍会被吞掉的时长。
const CYL_SWALLOW_MS = 500;

// [EN] The distance in px that a finger may move from where it began, on both axes, and still hold a long press (iOS allows 10 pt). [CN] 手指相对起点可以移动、且长按仍然有效的距离（px，两个方向）（iOS 允许 10 pt）。
const CYL_MOVE_PX = 10;

function cylRecentSelection(context) {
  const recent = cylLastSelection.key && cylLastSelection.context === context
    && Date.now() - cylLastSelection.time < CYL_PLAYBACK_WINDOW;
  return recent ? cylLastSelection.key : '';
}

function cylBadgeText(value) {
  if (value === undefined || value === null || value === '') {
    return '';
  }
  const number = Number(value);
  return Number.isFinite(number) && number > 99 ? '99+' : String(value);
}

/**
 * [EN] The spoken label of a tab or the plus button, as iOS: its own label, then the badge. The badge is read as its text (a dot adds
 *      nothing); the badge style key `accessibilityDescription` replaces that, and '' says nothing about the badge. No badge adds nothing.
 * [CN] Tab 或加号按钮的朗读标签，与 iOS 相同：自身标签，然后是角标。角标朗读其文字（红点不朗读）；角标样式键 `accessibilityDescription` 取代它，
 *      '' 表示不朗读角标。没有角标时不追加内容。
 */
function cylSpokenLabel(label, badge, attributes) {
  if (!badge) return label;
  const custom = cylBadgeParseAttributes(attributes).accessibilityDescription;
  const spoken = custom !== undefined ? custom : badge === '•' ? '' : badge;
  return spoken ? `${label}, ${spoken}` : label;
}

/**
 * [EN] The system theme ("light" or "dark") from the base library.
 * [CN] 从基础库读取系统主题（"light" 或 "dark"）。
 */
function cylSystemTheme() {
  try {
    const info = typeof wx.getAppBaseInfo === 'function' ? wx.getAppBaseInfo() : wx.getSystemInfoSync();
    return info.theme === 'dark' ? 'dark' : 'light';
  } catch {
    return 'light';
  }
}

/**
 * [EN] The selection a render settles on: the requested key when it is one of the tabs (or a plus button with a page), or when there are no tabs yet; else the first tab.
 * [CN] 一次渲染最终采用的选中项：所请求的 key 是某个 Tab（或带页面的 PlusButton）、或还没有任何 Tab 时取该 key；否则取第一个 Tab。
 */
function cylResolveSelection(model, requested, order) {
  return (order.includes(requested) && !cylIsPagelessPlus(model, requested)) || order.length === 0 ? requested : cylFirstIdentifier(model);
}

/** [EN] Whether the key is the plus button's and the plus button has no page: it can never be selected. [CN] 该 key 是否是没有页面的 PlusButton 的 key：它永远不能被选中。 */
function cylIsPagelessPlus(model, key) {
  return Boolean(model.plusButton && !model.plusButton.hasPage && key === model.plusButton.key);
}

/**
 * [EN] The device info of the runtime: `wx.getDeviceInfo()`, else the system info, else nothing (also when the call throws).
 * [CN] 运行环境的设备信息：先取 `wx.getDeviceInfo()`，否则取系统信息，否则为 null（调用抛出异常时同样为 null）。
 */
function cylReadDeviceInfo() {
  try {
    if (typeof wx.getDeviceInfo === 'function') {
      return wx.getDeviceInfo();
    }
    return typeof wx.getSystemInfoSync === 'function' ? wx.getSystemInfoSync() : null;
  } catch {
    return null;
  }
}

/**
 * [EN] The text size of the user as a factor of the standard (17 on iOS, 16 elsewhere: the WeChat font size setting `fontSizeSetting` of `wx.getAppBaseInfo()` counts in the
 *      system's own standard, the elderly design page of WeChat):
 *      the card's title follows it (docs/Tab-Card.md, "follows the system text size"). A missing or bad value is the standard; the factor has no limit.
 * [CN] 用户文字大小相对标准（iOS 为 17，其他平台为 16：微信字体大小设置，即 `wx.getAppBaseInfo()` 的 `fontSizeSetting`，按系统自己的标准计数，见微信的长辈模式设计页）的倍数：卡片标题跟随它（docs/Tab-Card.md「follows the system text
 *      size」）。缺失或无效的值按标准处理；倍数没有上下限。
 */
function cylFontScale() {
  try {
    // [EN] Like the theme and the window: the app info, else the system info (it reports fontSizeSetting too). [CN] 与主题、窗口一样：先取应用信息，否则取系统信息（它同样报告 fontSizeSetting）。
    const info = typeof wx.getAppBaseInfo === 'function' ? wx.getAppBaseInfo() : wx.getSystemInfoSync();
    const setting = info ? info.fontSizeSetting : undefined;
    // [EN] The standard is 17 on iOS and 16 elsewhere (also in the simulator). [CN] 标准在 iOS 上为 17，其他平台为 16（模拟器中同样如此）。
    const device = cylReadDeviceInfo();
    const standard = device?.platform === 'ios' ? 17 : 16;
    return Number.isFinite(setting) && setting > 0 ? setting / standard : 1;
  } catch {
    return 1;
  }
}

/**
 * [EN] The window and its safe area for the tab card, px: `wx.getWindowInfo` (base library 2.20.1), else the system info (no safe area then).
 *      The control's frame is measured in the page's viewport, but `safeArea` is in screen coordinates and a native navigation bar pushes the
 *      viewport down by `screenTop`: the safe top is taken in the viewport, `max(0, safeArea.top - screenTop)`. Without `screenTop` the screen
 *      coordinate stays as it is (the cautious side: a little less room, never a card under the status bar).
 * [CN] 供标签卡片使用的窗口及其安全区，px：`wx.getWindowInfo`（基础库 2.20.1），否则取系统信息（此时没有安全区）。控件的 frame 在页面视口中测量，
 *      而 `safeArea` 是屏幕坐标，原生导航栏会使视口下移 `screenTop`：安全区顶部按视口取，即 `max(0, safeArea.top - screenTop)`。没有 `screenTop` 时
 *      保持屏幕坐标不变（偏保守：空间略少，但卡片绝不会进入状态栏之下）。
 */
function cylWindowMetrics() {
  let info;
  try {
    info = (typeof wx.getWindowInfo === 'function' ? wx.getWindowInfo() : wx.getSystemInfoSync()) || {};
  } catch {
    // [EN] No window, no placement: the caller opens no card (and stays unlocked). [CN] 没有窗口就无法定位：调用者不打开卡片（也不保持锁定）。
    return null;
  }
  const width = Number(info.windowWidth) || 0;
  const area = info.safeArea;
  const offset = Number.isFinite(info.screenTop) ? Math.max(0, info.screenTop) : 0;
  return {
    windowWidth: width,
    windowHeight: Number(info.windowHeight) || 0,
    safeLeft: area ? Math.max(0, Number(area.left) || 0) : 0,
    safeRight: area ? Math.max(0, width - (Number(area.right) || width)) : 0,
    safeTop: area ? Math.max(0, (Number(area.top) || 0) - offset) : 0,
    fontScale: cylFontScale(),
  };
}

/**
 * [EN] What a card is anchored to: the tabs the bar shows, in order, and the plus button with its place (the More slot follows from them). A card
 *      open or being asked for is stale when this changes under it.
 * [CN] 卡片所锚定的内容：TabBar 显示的各个 Tab（按顺序），以及 PlusButton 及其位置（More 槽位由它们决定）。此内容在卡片打开或被请求期间变化，则卡片已过期。
 */
function cylSlotsSignature(model) {
  const plus = model.plusButton;
  return JSON.stringify([model.items.slice(0, model.visibleCount).map((item) => item.key), plus ? [plus.key, plus.index] : null]);
}

/**
 * [EN] What the card of "More" lists: the folded tabs by key, identifier and title. A change of any of them makes the rows stale; a badge or a selection does not.
 * [CN] 「More」卡片所列内容：折叠的 Tab 的 key、identifier 与 title。其中任何一项变化都使各行过期；角标或选中状态则不会。
 */
function cylMoreRowsSignature(model) {
  return JSON.stringify(model.items.slice(model.visibleCount).map((item) => [item.key, item.identifier, item.title]));
}

/**
 * [EN] A CSS font weight as its CYLTabBarItemTitleFont name.
 * [CN] 把 CSS 字重转为 CYLTabBarItemTitleFont 的名称。
 */
function cylWeightName(weight) {
  return { 100: 'ultralight', 200: 'thin', 300: 'light', 400: 'regular', 500: 'medium', 600: 'semibold', 700: 'bold',
    800: 'heavy', 900: 'black' }[weight] || '';
}

/**
 * [EN] One CSS declaration, "name: value;", or '' without a value. [CN] 一条 CSS 声明「name: value;」，没有值时为 ''。
 */
function cylDeclaration(name, value) {
  return value ? `${name}: ${value};` : '';
}

/**
 * [EN] The identifiers of `hiddenIdentifiers` (an array, or an object's values) as strings.
 * [CN] `hiddenIdentifiers`（数组，或对象的值）中的标识，转为字符串。
 */
function cylHiddenIdentifiers(value) {
  if (Array.isArray(value)) {
    return value.map(String);
  }
  if (value && typeof value === 'object') {
    return Object.keys(value).map((key) => value[key]).map(String);
  }
  return [];
}

/**
 * [EN] Leaves the hidden tabs out of the model. The plus button's place counts the tabs before it; hidden ones no longer
 *      take a place. [CN] 从模型中去掉隐藏的 Tab。PlusButton 的位置按其前面的 Tab 计算；隐藏的 Tab 不再占位。
 */
function cylHideItems(model, hidden) {
  if (model.plusButton) {
    const hiddenBefore = model.items.slice(0, model.plusButton.index).filter((item) => hidden.includes(item.identifier)).length;
    model.plusButton = hidden.includes(model.plusButton.identifier)
      ? null : { ...model.plusButton, index: model.plusButton.index - hiddenBefore };
  }
  model.items = model.items.filter((item) => !hidden.includes(item.identifier));
}

/**
 * [EN] PlusButton symmetry (docs/PlusButton-Symmetry.md): with a plus button whose `CYLPlusButtonKeepsItemsSymmetric` is true (the default) the
 *      plus button's index comes from the layout of the shown tabs (cyl_plus_layout.js), never from the custom index, and tabs that do not fit
 *      in pairs fold into "More". `model.items` keeps every tab in the app's order here (the saved order is applied after this, by `cylApplyOrder`); `model.visibleCount` of them are drawn, the rest are
 *      folded, and `model.more` ({key}) is the "More" slot, last in the bar. With false, or without a plus button, nothing folds and the
 *      plus button's index is the previous release's (the reader's, after `cylHideItems`).
 * [CN] PlusButton 对称（docs/PlusButton-Symmetry.md）：PlusButton 的 `CYLPlusButtonKeepsItemsSymmetric` 为 true（默认）时，PlusButton 的索引
 *      来自显示 Tab 的布局（cyl_plus_layout.js），不再取自自定义索引，凑不成对的 Tab 折叠进「More」。`model.items` 此处按 App 的顺序保留所有 Tab（保存的顺序随后由 `cylApplyOrder` 应用）；
 *      其中 `model.visibleCount` 个被绘制，其余折叠，`model.more`（{key}）是「More」槽位，位于 TabBar 最后。为 false 或没有 PlusButton 时不折叠，
 *      PlusButton 的索引与上一个版本相同（读取器的结果，经过 `cylHideItems`）。
 */
function cylFoldItems(model) {
  model.visibleCount = model.items.length;
  model.more = null;
  const plus = model.plusButton;
  if (!plus?.keepsItemsSymmetric) {
    return;
  }
  const result = resolvePlusLayout(model.items.length, CYL_MINIPROGRAM_STYLE_ROW, plus.hasPage, undefined, true);
  plus.index = result.plusIndex;
  if (result.more.length > 0) {
    model.visibleCount = result.visible.length;
    model.more = { key: '' };
  }
}

/** [EN] The first tab's key, '' without tabs. [CN] 第一个 Tab 的 key，没有 Tab 时为 ''。 */
function cylFirstIdentifier(model) {
  return model.items[0] ? model.items[0].key : '';
}

/**
 * [EN] Gives every tab and the plus button a `key` that is unique in the bar: its identifier when no other one has it,
 *      else `cyl-tab-<position>`, the tab's place among the app's tabs (the plus button is not counted, so a tab keeps its
 *      key when a reload changes the tab count and moves the plus button). Tabs without identifier or title, repeated
 *      identifiers, and an identifier that differs from the page identifier are all told apart by position, as iOS
 *      selects by index.
 * [CN] 为每个 Tab 与 PlusButton 生成在 TabBar 中唯一的 `key`：没有其他项使用其标识时用标识，否则用 `cyl-tab-<位置>`，即 Tab 在 App 的
 *      Tab 中的位置（不计 PlusButton，因此重新加载改变 Tab 数并移动 PlusButton 时 Tab 的 key 不变）。没有标识或标题、标识重复、标识与页面
 *      标识不同的 Tab 都按位置区分，与 iOS 按 index 选中一致。
 */
function cylAssignKeys(model) {
  const used = new Set();
  const unique = (wanted, position) => {
    let key = wanted && !used.has(wanted) ? wanted : `cyl-tab-${position}`;
    while (used.has(key)) {
      key = `${key}-${position}`;
    }
    used.add(key);
    return key;
  };
  const plus = model.plusButton;
  let position = 0;
  // [EN] The tabs take their keys first and the plus button last (it still counts at its place): a tab's key never depends on its side of the plus button, so a tab that shares the
  //      plus button's identifier keeps its key when the More sheet moves it across. [CN] 先给各 Tab 生成 key，最后才给 PlusButton（它仍按其位置计数）：Tab 的 key 不依赖它在 PlusButton 的哪一侧，
  //      因此与 PlusButton 同标识的 Tab 被 More 面板移到另一侧时 key 不变。
  let plusPosition = -1;
  model.items.forEach((item, index) => {
    if (plus && plus.index === index) {
      plusPosition = position;
      position += 1;
    }
    item.key = unique(item.identifier, index);
    position += 1;
  });
  if (plus) {
    if (plusPosition < 0) {
      plusPosition = position;
      position += 1;
    }
    plus.key = unique(plus.identifier || 'cyl-plus-button', plusPosition);
  }
  if (model.more) {
    model.more.key = unique('cyl-more', position);
  }
}

/**
 * [EN] Every tab and the plus button in the order the bar shows (the app's until the user reorders the tabs), the plus button at its place and the folded tabs after the shown ones: the keys a
 *      selection can name, and a tab's `index` in events. Without folding it is the bar's slots.
 * [CN] 按 TabBar 显示的顺序（在用户重新排序之前即 App 的顺序）排列的所有 Tab 与 PlusButton，PlusButton 在其位置，折叠的 Tab 在显示的 Tab 之后：选中项可以使用的 key，也是事件中 Tab 的
 *      `index`。没有折叠时就是 TabBar 的槽位。
 */
function cylTabOrder(model) {
  const keys = model.items.map((item) => item.key);
  if (model.plusButton) {
    keys.splice(Math.min(model.plusButton.index, keys.length), 0, model.plusButton.key);
  }
  return keys;
}

/** [EN] Whether the tab with this key is folded into "More". [CN] 该 key 的 Tab 是否已折叠进「More」。 */
function cylIsFolded(model, key) {
  return model.items.slice(model.visibleCount).some((item) => item.key === key);
}

/** [EN] The key of the tab (or plus button) with this identifier, '' without one. [CN] 该标识的 Tab（或 PlusButton）的 key，没有时为 ''。 */
function cylKeyOfIdentifier(model, identifier) {
  if (!identifier) {
    return '';
  }
  const item = model.items.find((candidate) => candidate.identifier === identifier);
  if (item) {
    return item.key;
  }
  return model.plusButton && model.plusButton.identifier === identifier ? model.plusButton.key : '';
}

/**
 * [EN] The bar's style type: the item style decides the glass capsule too. [CN] TabBar 的样式类型：Item 样式同时决定玻璃胶囊。
 */
/**
 * [EN] The static icon tint of one state. The placeholder (an animation tab that shows no static image in that state) is a template in every
 *      style and rendering mode, as on iOS: the tab's icon color, else the bar tint (that state's title color). A static image keeps the tab's
 *      icon color; a template without one takes the bar tint; an original gets ''.
 * [CN] 某一状态的静态图标着色。占位图（该状态没有静态图片的动画 Tab）在任何样式、任何渲染模式下都是模板图，与 iOS 一致：取 Tab 的图标颜色，没有时取
 *      TabBar 着色（该状态的标题颜色）。静态图片沿用 Tab 的图标颜色；没有颜色的模板图标取 TabBar 着色；原图为 ''。
 */
function cylStateIconTint(item, selected, isDark) {
  const state = selected
    ? { image: item.gif || item.selectedImage || item.image, own: item.selectedIconTint, template: item.selectedTemplateIcon,
      placeholder: item.selectedPlaceholderTint, title: item.selectedTitleColor, bar: isDark ? '#0A84FF' : '#007AFF' }
    : { image: item.image, own: item.iconTint, template: item.templateIcon,
      placeholder: item.placeholderTint, title: item.titleColor, bar: '#8E8E93' };
  const showsPlaceholder = Boolean(item.lottie) && !state.image;
  const color = showsPlaceholder ? state.placeholder : state.own;
  if (color || !(showsPlaceholder || state.template)) {
    return color;
  }
  return state.title || state.bar;
}

function cylBarStyleType(itemStyle, styleType) {
  if (itemStyle === 'liquidGlass') {
    return 'liquidGlass';
  }
  return styleType === 'liquidGlass' ? 'default' : styleType;
}

/** [EN] A title font style as a cyl-tab-bar-item font ({name, size, weight}). [CN] 把标题字体样式转为 cyl-tab-bar-item 的字体（{name, size, weight}）。 */
function cylTitleFont(fontStyle) {
  const size = /font-size: ([\d.]+)px/.exec(fontStyle || '');
  const weight = /font-weight: (\d+)/.exec(fontStyle || '');
  const family = /font-family: "([^"]+)"/.exec(fontStyle || '');
  if (!size) {
    return undefined;
  }
  return { name: family ? family[1] : '', size: Number(size[1]), weight: weight ? cylWeightName(Number(weight[1])) : '' };
}

/**
 * [EN] The animation properties of a tab for cyl-tab-bar-item; a dark bar takes the dark path, colors and tint when set.
 * [CN] Tab 的动画属性，供 cyl-tab-bar-item 使用；深色 TabBar 有深色路径、颜色与着色时使用它们。
 */
function cylAnimationProperties(lottie, isDarkBar) {
  if (!lottie) {
    return { animationPath: '', animationSize: null, animationColors: null, loopsWhenUnselected: false, animationTint: '', animationDarkTint: '', animationRenderingMode: '' };
  }
  return {
    animationPath: (isDarkBar && lottie.darkPath) || lottie.path,
    animationSize: `{${lottie.width}, ${lottie.height}}`,
    animationColors: (isDarkBar && lottie.darkColors) || lottie.colors,
    loopsWhenUnselected: Boolean(lottie.loopsWhenUnselected),
    // [EN] The `tint` and `darkTint` options as configured; cyl-animated-item resolves them. [CN] 按配置传递的 `tint` 与 `darkTint`
    //      选项；由 cyl-animated-item 解析。
    animationTint: lottie.tint || '',
    animationDarkTint: lottie.darkTint || '',
    // [EN] Owner decision (2026-11-27, as iOS and Android): without options the item's `automatic` applies (a one-colour Lottie / GIF follows the tab
    //      color); an explicit `renderingMode` option wins. [CN] 负责人决定（2026-11-27，与 iOS、Android 一致）：没有选项时使用条目的 `automatic`（单色 Lottie / GIF
    //      跟随 Tab 颜色）；显式的 `renderingMode` 选项优先。
    animationRenderingMode: lottie.renderingMode || '',
  };
}

/** [EN] A tab's image: the GIF, then the selected image, when selected. [CN] Tab 的图片：选中时先取 GIF，再取选中图片。 */
function cylSlotImage(item, selected) {
  if (selected && item.gif) {
    return item.gif;
  }
  return selected ? item.selectedImage : item.image;
}

/** [EN] The plus button's title: '' unless it keeps its title visible. [CN] PlusButton 的标题：不保持标题可见时为 ''。 */
function cylPlusTitle(plus, selected) {
  if (!plus.keepsTitleVisible) {
    return '';
  }
  return selected ? plus.selectedTitle : plus.title;
}

/**
 * [EN] The touchable area around the plus button, multiplied by touchableAreaScale, red when shown (issue #91).
 * [CN] PlusButton 周围的可点击区域，按 touchableAreaScale 放大，显示时为红色（issue #91）。
 */
function cylPlusHitStyle(plus) {
  if (!(plus.touchableAreaScale > 1 || plus.showsTouchableArea)) {
    return '';
  }
  const shown = plus.showsTouchableArea ? ' background-color: rgba(255, 59, 48, 0.35);' : '';
  return `width: ${plus.touchableAreaScale * 100}%; height: ${plus.touchableAreaScale * 100}%; left: ${(1 - plus.touchableAreaScale) * 50}%; top: ${(1 - plus.touchableAreaScale) * 50}%;${shown}`;
}

/**
 * [EN] A tap for `doubletap`. A row chosen from the sheet or the card is no tap of the bar: it counts for none and ends one begun.
 * [CN] 记录用于 `doubletap` 的点击。从面板或卡片中选择的行不是 TabBar 的点击：不计入双击，并结束已开始的双击。
 */
function cylNoteTap(bar, key, isRow) {
  if (isRow) {
    bar.cylLastTap = null;
  } else {
    bar.cylRecordTap(key);
  }
}

/**
 * [EN] Select and play at once on the tapped bar; the page's own bar continues the playback (cylPlayback). The lens travels from `from`
 *      (the tab selected before the tap) on the tapped bar and, on the other bars, from the same place.
 * [CN] 在被点击的 TabBar 上立即选中并播放；页面自己的 TabBar 继续该播放（cylPlayback）。透镜从点击前选中的 `from` 移动；其他 TabBar
 *      从同一位置移动。
 */
function cylSelectTapped(tapped, context, key, from) {
  cylLastSelection.context = context;
  cylLastSelection.key = key;
  cylLastSelection.time = Date.now();
  cylLastSelection.from = from;
  cylLastSelection.lefts = tapped.cylSlotLefts || null;
  cylLastSelection.leftKeys = tapped.cylSlotLeftKeys || null;
  tapped.cylSelect(key, true);
  cylLiveBars.forEach((bar) => {
    if (bar !== tapped) {
      bar.cylFollowSelection(context, key);
    }
  });
}

Component({
  options: {
    addGlobalClass: false,
    multipleSlots: false,
  },

  properties: {
    /**
     * [EN] The CYLTabBarController configuration (a parsed JSON object).
     * [CN] CYLTabBarController 配置（已解析的 JSON 对象）。
     */
    configuration: { type: Object, value: {} },
    /**
     * [EN] The bar's height in px (`tabBarHeight`); 0 or less: the default, the WeChat native tab bar's 48 px. Not used by
     *      the Liquid Glass style, whose capsule has its own height.
     * [CN] TabBar 高度（px，`tabBarHeight`）；0 或更小：默认值，即微信原生 tabBar 的 48 px。液态玻璃样式不使用，其胶囊有自己的高度。
     */
    tabBarHeight: { type: Number, value: 0 },
    /**
     * [EN] The localization table of the configuration for the current language (title -> translation).
     * [CN] 当前语言的配置本地化表（标题 -> 译文）。
     */
    strings: { type: Object, value: {} },
    /**
     * [EN] "system:<name>" image routes per skin: {themeIdentifier: {name: path}}, with "default" as the fallback.
     * [CN] 每个皮肤的 "system:<名称>" 图片路由：{皮肤标识: {名称: 路径}}，"default" 为兜底。
     */
    symbolsByTheme: { type: Object, value: {} },
    /**
     * [EN] The folder of image names and relative image paths of the configuration.
     * [CN] 配置中图片名称与相对图片路径所在的文件夹。
     */
    imageBasePath: { type: String, value: '' },
    /**
     * [EN] The folder of animation file names (CYLTabBarLottieURL "tab_home.json"), like the iOS main bundle.
     * [CN] 动画文件名（CYLTabBarLottieURL "tab_home.json"）所在的文件夹，相当于 iOS 的 main bundle。
     */
    animationBasePath: { type: String, value: '' },
    /**
     * [EN] CYLTabBarItemStyle (cyl_tab_bar_item_style.js) of every item at initialization: "flat" or "liquidGlass"
     *      (also its number, 0 or 1). Empty: from CYLTabBarControllerStyleType ("liquidGlass" gives liquidGlass). With
     *      liquidGlass the bar is a floating glass capsule. cylSetItemStyle() switches it later.
     * [CN] 初始化时每个 Item 的 CYLTabBarItemStyle（cyl_tab_bar_item_style.js）："flat" 或 "liquidGlass"（也可用其数字
     *      0 或 1）。为空时由 CYLTabBarControllerStyleType 推出（"liquidGlass" 对应 liquidGlass）。liquidGlass 时 TabBar
     *      为悬浮的玻璃胶囊。之后用 cylSetItemStyle() 切换。
     */
    itemStyle: { type: null, value: '' },
    /**
     * [EN] CYLGlassLensStyle (cyl_tab_bar_item_style.js) of the Liquid Glass lens, for tabs and the plus button:
     *      "regular" (default, nearly opaque, the same on any bar) or "skeuomorphic" (see-through, like real glass); also
     *      its number, 0 or 1. Used with the liquidGlass item style only. cylSetGlassLensStyle() switches it later.
     * [CN] 液态玻璃透镜的 CYLGlassLensStyle（cyl_tab_bar_item_style.js），Tab 与 PlusButton 共用："regular"（默认，
     *      接近不透明，在任何 TabBar 上一致）或 "skeuomorphic"（半透明，像真实的玻璃）；也可用其数字 0 或 1。仅在
     *      liquidGlass Item 样式下使用。之后用 cylSetGlassLensStyle() 切换。
     */
    glassLensStyle: { type: null, value: '' },
    /**
     * [EN] Playback speed of every tab icon animation (Lottie, PAG, Rive), above 0, applied live; GIF has none.
     * [CN] 所有 Tab 图标动画（Lottie、PAG、Rive）的播放速度，大于 0，实时生效；GIF 不支持。
     */
    animationSpeed: { type: Number, value: 1 },
    /**
     * [EN] Repeats the tab icon animations until turned off (off: they play once and stop), applied live.
     * [CN] 重复播放 Tab 图标动画直到关闭（关闭时播放一次后停止），实时生效。
     */
    animationLoop: { type: Boolean, value: false },
    /**
     * [EN] The identifier of the selected tab (CYLTabBarItemIdentifier).
     * [CN] 选中 Tab 的标识（CYLTabBarItemIdentifier）。
     */
    selectedIdentifier: { type: String, value: '' },
    /**
     * [EN] The position of the selected tab, the plus button counted (iOS selectedIndex); -1 leaves the selection to
     *      `selectedIdentifier`. A tab folded into "More" (PlusButton symmetry) keeps the position it would have unfolded, the same as the
     *      `index` of its events. Wins when it changes.
     * [CN] 选中 Tab 的位置，PlusButton 也计入（iOS selectedIndex）；-1 表示由 `selectedIdentifier` 决定。折叠进「More」（PlusButton 对称）的 Tab
     *      保持其未折叠时的位置，与其事件的 `index` 相同。变化时优先。
     */
    selectedIndex: { type: Number, value: -1 },
    /**
     * [EN] Whether the user is logged in; tabs in CYLTabBarControllerLoginRequiredTabBarItemIdentifiers need it.
     * [CN] 用户是否已登录；CYLTabBarControllerLoginRequiredTabBarItemIdentifiers 中的 Tab 需要登录。
     */
    loggedIn: { type: Boolean, value: false },
    /**
     * [EN] The app version compared with CYLTabBarItemMinimumAppVersion; '' skips the check.
     * [CN] 与 CYLTabBarItemMinimumAppVersion 比较的 App 版本；'' 表示不检查。
     */
    appVersion: { type: String, value: '' },
    /**
     * [EN] Identifiers (CYLTabBarItemIdentifier, or the plus button's) left out of the bar, e.g. tabs the user's role
     *      may not see. Their pages stay in app.json; the bar only stops showing them. A hidden selected tab selects the
     *      first shown one.
     * [CN] 不在 TabBar 中显示的标识（CYLTabBarItemIdentifier 或 PlusButton 的标识），例如用户角色无权看到的 Tab。其页面仍在
     *      app.json 中，只是 TabBar 不再显示。隐藏选中的 Tab 时选中第一个显示的 Tab。
     */
    // [EN] `type: null`: an array made in another JavaScript context (a test driver, a worker) is not an Array for
    //      WeChat: `type: Array` turns it into [], and here it arrives as an object ({0: 'a'}), which cylRender reads too.
    // [CN] `type: null`：其他 JavaScript 上下文（测试驱动、worker）创建的数组在微信看来不是 Array：`type: Array` 会把它
    //      变成 []，在这里则以对象（{0: 'a'}）到达，cylRender 同样能读取。
    hiddenIdentifiers: { type: null, value: [] },
    /**
     * [EN] Hides the whole bar (iOS -setTabBarHidden:); each tab page has its own bar, so it hides it on that page only.
     * [CN] 隐藏整个 TabBar（iOS -setTabBarHidden:）；每个 Tab 页面有自己的 TabBar，因此只在该页面隐藏。
     */
    tabBarHidden: { type: Boolean, value: false },
    /**
     * [EN] Whether the More sheet lets the user reorder the tabs (docs/More-Sheet.md). False: the sheet is a plain list of the folded tabs, the bar shows the
     *      app's order, and nothing is read from or written to storage. Applied live.
     * [CN] More 面板是否允许用户重新排序 Tab（docs/More-Sheet.md）。false：面板是折叠 Tab 的普通列表，栏显示 App 的顺序，不读取也不写入存储。实时生效。
     */
    moreSheetReorderingEnabled: { type: Boolean, value: true },
    /**
     * [EN] The `wx` storage key of the saved tab order (a JSON text of identifiers). Default: set by the library. An empty key stores nothing: the bar holds
     *      the order until the tabs are set again, and the app saves what the order report gives. Give each different tab bar of one app its own key; the bars that the tab pages create from one custom-tab-bar must share one key. Applied live.
     * [CN] 保存的 Tab 顺序（标识的 JSON 文本）所用的 `wx` 存储键。默认值由库设置。空字符串表示不存储：顺序只保存在栏上，直到再次设置 Tab，App 自己保存顺序报告给出的内容。
     *      同一 App 中不同的 TabBar 请使用各自的键；各 Tab 页面由同一个 custom-tab-bar 创建的 TabBar 必须共用一个键。实时生效。
     */
    tabOrderStorageKey: { type: String, value: DEFAULT_ORDER_KEY },
  },

  data: {
    cylSlots: [],
    // [EN] The card of "More" (cyl-tab-card): open or not, the rows (the folded tabs), and where it is placed: the More slot's frame, the window
    //      with its safe area, and whether the bar runs right to left, all measured when it opens. [CN] 「More」的卡片（cyl-tab-card）：是否打开、各行（折叠的 Tab），
    //      以及它的位置：More 槽位的 frame、窗口及其安全区、TabBar 是否从右到左，均在打开时测量。
    cylMoreOpen: false,
    cylMoreRows: [],
    cylCardAnchor: null,
    cylCardMetrics: null,
    cylCardRtl: false,
    // [EN] The bar reads right to left (its computed direction, cylMeasureDirection): the glass end spaces are mirrored (index.wxss, cyl-rtl).
    // [CN] TabBar 是否从右到左（其计算方向，cylMeasureDirection）：玻璃的端部空白镜像（index.wxss，cyl-rtl）。
    cylRtl: false,
    // [EN] The long press card (the same cyl-tab-card): open or not, its rows, and which rows the card shows ('more' or 'press'; kept while the card fades out).
    // [CN] 长按卡片（同一个 cyl-tab-card）：是否打开、各行，以及卡片显示哪一组行（'more' 或 'press'；淡出期间保持不变）。
    cylPressOpen: false,
    cylPressRows: [],
    cylCardSource: 'more',
    // [EN] The one list the card draws: the More rows while More is the source, the long press rows while that is. Chosen here, not in the template: a
    //      ternary binding handed the card an empty list in simulator version 2.02 (base library 3.18.1). [CN] 卡片绘制的唯一列表：来源是 More 时为 More 的行，来源是长按时为长按的行。
    //      在此选择而不是在模板中：三元表达式绑定在模拟器版本 2.02（基础库 3.18.1）中给卡片传了空列表。
    cylCardRows: [],
    // [EN] The More sheet (cyl-more-sheet, docs/More-Sheet.md): open or not, the list in the order being edited, the slots, whether it drags, whether
    //      Restore shows, and its texts. [CN] 「More」面板（cyl-more-sheet，docs/More-Sheet.md）：是否打开、按正在编辑的顺序排列的列表、栏位数、是否可拖动、
    //      是否显示「还原」，以及它的文字。
    cylSheetOpen: false,
    cylSheetItems: [],
    cylSheetSlots: 0,
    cylSheetReorderable: false,
    cylSheetCanRestore: false,
    cylSheetFontScale: 1,
    cylSheetStrings: { More: 'More', Done: 'Done', Expand: 'Expand', Collapse: 'Collapse', MoveUp: 'Move up', MoveDown: 'Move down', Restore: 'Restore order', Pinned: 'Pinned', Divider: 'Not in the bar', Explainer: 'Drag the handles to change the order. Rows above the line take the bar\'s slots.' },
    cylCloseLabel: 'Close',
    cylStyleType: 'default',
    cylItemStyle: 'flat',
    cylGlassLensStyle: 'regular',
    cylIsDark: false,
    // [EN] The card's mode: the system's, never a skin's (see cardIsDark of the configuration). [CN] 卡片的模式：跟随系统，不跟随皮肤（见配置的 cardIsDark）。
    cylCardIsDark: false,
    cylBarStyle: '',
    // [EN] The catcher over the bar: up while a card is open and while it fades out (see cylCatchPatch). [CN] TabBar 之上的捕获层：卡片打开及淡出期间存在（见 cylCatchPatch）。
    cylCatching: false,
    cylCatcherStyle: '',
    cylThemeIdentifier: '',
    cylAnimatingIdentifier: '',
    // [EN] Whether the glass lens springs in: only for a tap on this very instance (see cylSelect). A bar shown by a page
    //      switch draws its lens at once. [CN] 玻璃透镜是否弹入：只在本实例上的点击时（见 cylSelect）。页面切换后显示的 TabBar
    //      立即绘制透镜。
    cylLensAnimated: false,
    // [EN] The tab a tap travels its lens to, and the px offset it starts from (0 = no travel). [CN] 点击移动透镜到达的 Tab，以及透镜开始的 px 偏移（0 = 不移动）。
    cylLensTravelKey: '',
    cylLensTravelX: 0,
    cylLensTravelMs: 0,
    // [EN] The key of the tab or plus button a touch holds, '' when none: the lens moves to it (cyl-tab-bar-item `lens-on`). [CN] 被触摸按住的 Tab 或 PlusButton 的 key，没有时为 ''：透镜移到它上面（cyl-tab-bar-item 的 `lens-on`）。
    cylHeldKey: '',
    cylTapAnimation: 'none',
    cylAnimationStyle: '',
  },

  observers: {
    'configuration, strings, symbolsByTheme, imageBasePath, animationBasePath, selectedIdentifier, appVersion, itemStyle, glassLensStyle, hiddenIdentifiers, tabBarHeight, selectedIndex, moreSheetReorderingEnabled, tabOrderStorageKey': function () {
      // [EN] The bar's own write of the mirrored `selectedIdentifier` / `selectedIndex` is not a new input: no second render.
      // [CN] TabBar 自己写入的 `selectedIdentifier` / `selectedIndex` 镜像值不是新的输入：不再渲染第二次。
      if (this.cylWritingMirror) {
        return;
      }
      this.cylRender();
    },
    // [EN] A hidden bar takes the card of "More" with it, whether the app set the property or called cylSetTabBarHidden; showing the bar
    //      again must not bring the card back. [CN] 隐藏的 TabBar 连同「More」的卡片一起隐藏，无论 App 设置属性还是调用 cylSetTabBarHidden；
    //      再次显示 TabBar 时卡片不能重新出现。
    tabBarHidden(hidden) {
      if (hidden) {
        this.cylCloseMore();
      }
    },
  },

  pageLifetimes: {
    /**
     * [EN] A cached tab page is shown again with the selection it had: follow the tab that was just tapped before its own
     *      onShow syncs the route.
     * [CN] 被缓存的 Tab 页面再次显示时带着旧的选中项：在页面自己的 onShow 同步路由之前，先跟随刚被点击的 Tab。
     */
    show() {
      // [EN] A card left open when the page went away (`hide` did not reach the bar in a real custom-tab-bar) must not be there on return. [CN] 页面离开时留下的打开的卡片（在真实的 custom-tab-bar 中 `hide` 没有传到 TabBar），返回时不能还在。
      this.cylCloseMore();
      this.cylReloadOrder();
      const recent = this.cylModel ? cylRecentSelection(this.cylModel.context || '') : '';
      if (recent && recent !== this.cylSelectedKey) {
        this.cylSelect(recent);
      }
    },
    /**
     * [EN] The page goes away (another tab, a pushed page): its bar's card closes.
     * [CN] 页面离开（切换到其他 Tab、打开新页面）：其 TabBar 的卡片关闭。
     */
    hide() {
      this.cylAbortTouch();
      this.cylCloseMore();
    },
    /**
     * [EN] A page resize (rotation, a resizable window) reaches the lifecycle library: `viewWillTransition` with the new size.
     * [CN] 页面尺寸变化（旋转、可调整大小的窗口）转发给生命周期库：带新尺寸的 `viewWillTransition`。
     */
    resize(size) {
      // [EN] The card was placed for the old window. [CN] 卡片是按旧窗口定位的。
      this.cylCloseMore();
      this.cylRemeasureSlots();
      if (this.cylLifecycle) this.cylLifecycle.onResize(size);
    },
  },

  lifetimes: {
    attached() {
      this.cylBadges = {};
      this.cylBadgeAttributes = {};
      this.cylCovers = {};
      this.cylOrdering();
      this.cylSystemTheme = cylSystemTheme();
      this.cylRequestedTheme = '';
      // [EN] CYLDeallocBlockExecutor: each resource registers its own cleanup, keyed, where it is created; `detached` runs them.
      // [CN] CYLDeallocBlockExecutor：每个资源在创建处注册各自带 key 的清理；`detached` 时运行。
      this.cylLifecycle = new LifecycleController(this);
      // [EN] The recovery of a tap WeChat swallowed: the same module the card uses (cyl_tap_recovery.js). [CN] 被微信吞掉的 tap 的补回：与卡片共用同一模块（cyl_tap_recovery.js）。
      this.cylTapRecovery = new CylTapRecovery(
        (key) => this.cylOnTap({ type: 'tap', recovered: true, currentTarget: { dataset: { key } } }),
        () => Boolean(this.cylModel) && !this.cylIsDetached()
      );
      // [EN] The same recovery on the catcher over the bar: a hold on it (it binds catchlongpress, so WeChat sends no tap after the longpress) closes the card. [CN] 同一补回用于 TabBar 之上的捕获层：在其上按住（它绑定了 catchlongpress，微信在 longpress 之后不再发出 tap）会关闭卡片。
      this.cylCatcherRecovery = new CylTapRecovery(
        () => this.cylOnCatcherTap({ type: 'tap', recovered: true }),
        () => Boolean(this.data.cylCatching) && !this.cylIsDetached()
      );
      this.cylLifecycle.onLoad();
      // [EN] The lifecycle library compares each theme with the last one it saw: the current one first, which fires nothing.
      // [CN] 生命周期库把每次的主题与上一次比较：先告知当前主题，此次不触发任何事件。
      this.cylLifecycle.themeChanged(this.cylSystemTheme);
      this.cylThemeListener = (result) => {
        this.cylSystemTheme = result.theme === 'dark' ? 'dark' : 'light';
        this.cylLifecycle.themeChanged(this.cylSystemTheme);
        this.cylRender();
      };
      if (typeof wx.onThemeChange === 'function') {
        wx.onThemeChange(this.cylThemeListener);
        this.cylLifecycle.registry.addDeallocCallback((bar) => {
          if (typeof wx.offThemeChange === 'function') {
            wx.offThemeChange(bar.cylThemeListener);
          }
        }, { key: 'cyl.core.themeListener' });
      }
      // [EN] A system memory warning: `didReceiveMemoryWarning`. [CN] 系统内存警告：`didReceiveMemoryWarning`。
      if (typeof wx.onMemoryWarning === 'function') {
        this.cylMemoryWarningListener = () => this.cylLifecycle.memoryWarning();
        wx.onMemoryWarning(this.cylMemoryWarningListener);
        this.cylLifecycle.registry.addDeallocCallback((bar) => {
          if (typeof wx.offMemoryWarning === 'function') {
            wx.offMemoryWarning(bar.cylMemoryWarningListener);
          }
        }, { key: 'cyl.core.memoryWarningListener' });
      }
      // [EN] The app going to the background closes the card (docs/Tab-Card.md, "While the card is open"). [CN] App 进入后台时关闭卡片（docs/Tab-Card.md「While the card is open」）。
      if (typeof wx.onAppHide === 'function') {
        this.cylAppHideListener = () => { this.cylAbortTouch(); this.cylCloseMore(); };
        wx.onAppHide(this.cylAppHideListener);
        this.cylLifecycle.registry.addDeallocCallback((bar) => {
          if (typeof wx.offAppHide === 'function') {
            wx.offAppHide(bar.cylAppHideListener);
          }
        }, { key: 'cyl.core.appHideListener' });
      }
      // [EN] A route change closes the card too: in a real custom-tab-bar the page's hide and show did not reach the bar (simulator version 2.02, base
      //      library 3.18.1), while wx.onAppRoute fires for a switchTab. [CN] 路由变化同样关闭卡片：在真实的 custom-tab-bar 中，页面的 hide 与 show 没有传到
      //      TabBar（模拟器版本 2.02、基础库 3.18.1），而 wx.onAppRoute 会在 switchTab 时触发。
      if (typeof wx.onAppRoute === 'function') {
        this.cylAppRouteListener = () => { this.cylAbortTouch(); this.cylCloseMore(); };
        wx.onAppRoute(this.cylAppRouteListener);
        this.cylLifecycle.registry.addDeallocCallback((bar) => {
          if (typeof wx.offAppRoute === 'function') {
            wx.offAppRoute(bar.cylAppRouteListener);
          }
        }, { key: 'cyl.core.appRouteListener' });
      }
      // [EN] A window resize or a rotation closes the card too: the page's own `resize` is a lifetime of the page, and a bar inside a custom-tab-bar
      //      does not get it, so the bar listens to the window itself. [CN] 窗口尺寸变化或旋转同样关闭卡片：页面自己的 `resize` 是页面的生命周期，
      //      custom-tab-bar 内的 TabBar 收不到它，因此 TabBar 自己监听窗口。
      if (typeof wx.onWindowResize === 'function') {
        this.cylWindowResizeListener = () => {
          this.cylCloseMore();
          this.cylRemeasureSlots();
        };
        wx.onWindowResize(this.cylWindowResizeListener);
        this.cylLifecycle.registry.addDeallocCallback((bar) => {
          if (typeof wx.offWindowResize === 'function') {
            wx.offWindowResize(bar.cylWindowResizeListener);
          }
        }, { key: 'cyl.core.windowResizeListener' });
      }
      cylLiveBars.add(this);
      this.cylLifecycle.registry.addDeallocCallback((bar) => cylLiveBars.delete(bar), { key: 'cyl.core.liveBar' });
      this.cylRender();
    },
    detached() {
      try {
        // [EN] A choice already made is delivered once, also when the bar goes in the middle of the fade. It runs the app's handler: the cleanup below runs even when that throws. [CN] 已做出的选择即使在淡出中途 TabBar 被移除，也会送达一次。它会运行 App 的处理函数：即使它抛出异常，下面的清理也会执行。
        this.cylFlushChoice();
      } finally {
        // [EN] A request being measured and a touch being held die with the bar: no event, card or haptic from a bar that is gone. [CN] 正在测量的请求与正在进行的按压随 TabBar 一起终止：已移除的 TabBar 不再发出事件、打开卡片或触感。
        this.cylCancelCardRequest();
        if (this.cylCatcherTimer) {
          clearTimeout(this.cylCatcherTimer);
        }
        if (this.cylLongPressTimer) {
          clearTimeout(this.cylLongPressTimer);
        }
        // [EN] A press waiting to be recovered dies with the bar. [CN] 等待补回的按压随 TabBar 一起消失。
        this.cylAbortTouch();
        if (this.cylSwallowTimer) {
          clearTimeout(this.cylSwallowTimer);
        }
        this.cylLongPressed = false;
        this.cylTapRecovery.dispose();
        this.cylCatcherRecovery.dispose();
        this.cylLifecycle.onUnload();
        // [EN] A sheet still up goes with the bar: its one finishing step runs, with nothing drawn. [CN] 仍打开的面板随 TabBar 一起消失：执行唯一的收尾步骤，不再绘制。
        if (this.cylOrder) {
          this.cylOrdering().finish('removed');
        }
      }
    },

  },

  methods: {
    /**
     * [EN] The badges of the configuration (`CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` of each tab and of the plus button),
     *      shown once per configuration object: a skin, a dark mode switch or `hiddenIdentifiers` renders again without bringing a file badge
     *      back, and a badge the app showed itself (cylShowBadgeValue) wins. A new configuration (Remote Config) is applied as a new tab bar
     *      would be: its badges replace the ones the previous configuration gave. docs/Configuration-File.md, "Badges in a configuration".
     * [CN] 配置中的角标（每个 Tab 与 PlusButton 的 `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes`），每个配置对象只显示一次：换肤、深色模式切换
     *      或 `hiddenIdentifiers` 引起的重新渲染不会恢复文件中的角标，App 自己显示的角标（cylShowBadgeValue）优先。新的配置（Remote Config）按新的 TabBar
     *      处理：其角标替换上一份配置给出的角标。见 docs/Configuration-File.md，“配置中的角标”。
     */
    cylApplyConfigurationBadges(model) {
      const entries = model.items.map((item) => [item.identifier, item.configurationBadge]);
      if (model.plusButton) entries.push([model.plusButton.identifier || 'cyl-plus-button', model.plusButton.configurationBadge]);
      // [EN] By content, not by object: a page's setData hands the component a copy of the same configuration. [CN] 按内容而非对象比较：页面的 setData 会把同一配置的副本交给组件。
      const signature = JSON.stringify(entries);
      if (signature === this.cylBadgeSignature) return;
      this.cylBadgeSignature = signature;
      if (!this.cylConfigurationBadgeIdentifiers) this.cylConfigurationBadgeIdentifiers = new Set();
      const fromFile = this.cylConfigurationBadgeIdentifiers;
      entries.forEach(([identifier, badge]) => {
        if (!identifier || !badge) return;
        const shown = this.cylBadges[identifier] !== undefined && this.cylBadges[identifier] !== null && this.cylBadges[identifier] !== '';
        // [EN] A badge the app set wins. [CN] App 设置的角标优先。
        if (shown && !fromFile.has(identifier)) return;
        if (badge.value === '') {
          delete this.cylBadges[identifier];
          delete this.cylBadgeAttributes[identifier];
          fromFile.delete(identifier);
          return;
        }
        this.cylBadges[identifier] = badge.value;
        this.cylBadgeAttributes[identifier] = { ...badge.attributes };
        fromFile.add(identifier);
      });
    },
    /**
     * [EN] A plus button that shares its identifier with a tab keeps its selection when the tabs are set again: its key is made from its place, which
     *      may have moved, so the selected key follows it to the new model. [CN] 与某个 Tab 共用标识的 PlusButton 在 Tab 再次设置时保持选中：其 key 由位置生成，位置可能已变，所以选中的 key 随之转到新模型。
     */
    cylKeepPlusSelection(model) {
      const plusBefore = this.cylModel?.plusButton;
      if (plusBefore && model.plusButton && this.cylSelectedKey === plusBefore.key && model.plusButton.identifier === plusBefore.identifier) {
        this.cylSelectedKey = model.plusButton.key;
      }
    },

    /**
     * [EN] Rebuilds the render data from the configuration, the badges and the skin.
     * [CN] 根据配置、角标与皮肤重新生成渲染数据。
     */
    cylRender() {
      if (!this.cylBadges) {
        return;
      }
      const model = cylReadConfiguration(this.data.configuration, {
        systemTheme: this.cylSystemTheme,
        appVersion: this.data.appVersion,
        strings: this.data.strings,
        symbolsByTheme: this.data.symbolsByTheme,
        imageBasePath: this.data.imageBasePath,
        animationBasePath: this.data.animationBasePath,
        themeIdentifier: this.cylRequestedTheme,
      });
      // [EN] Before hiding: a hidden tab keeps its badge for when it comes back. [CN] 在隐藏之前：被隐藏的 Tab 保留角标，供其恢复时使用。
      this.cylApplyConfigurationBadges(model);
      const hidden = cylHiddenIdentifiers(this.data.hiddenIdentifiers);
      if (hidden.length > 0) {
        cylHideItems(model, hidden);
      }
      cylFoldItems(model);
      // [EN] A render that the order session starts (a reset that waited for the sheet runs the app's handler, which may set the tabs) is nested: it has drawn the newest data, so this one stops. [CN] 顺序会话引发的渲染（等待面板的还原会运行 App 的处理函数，后者可能设置 Tab）是嵌套的：它已绘制最新的数据，因此这一次到此为止。
      const turn = (this.cylRenderTurn || 0) + 1;
      this.cylRenderTurn = turn;
      this.cylApplyOrder(model);
      if (turn !== this.cylRenderTurn) {
        return;
      }
      cylAssignKeys(model);
      // [EN] A plus button that shares its identifier with a tab keeps its selection when the tabs are set again (its key is made from its place, which may have moved). [CN] 与某个 Tab 共用标识的 PlusButton，在 Tab 被再次设置后保持选中（它的 key 由其位置生成，位置可能已变）。
      this.cylKeepPlusSelection(model);
      this.cylModel = model;
      const recent = this.cylRendered ? '' : cylRecentSelection(model.context || '');
      this.cylRendered = true;
      // [EN] The first render of a bar follows the tab just tapped, and keeps it as its selection. Selection is held as a
      //      key (a position in effect); `selectedIndex` and `selectedIdentifier` are converted at this edge when they
      //      changed since the last render.
      // [CN] TabBar 的首次渲染跟随刚被点击的 Tab，并把它保存为自己的选中项。选中项以 key（实质是位置）保存；`selectedIndex` 与
      //      `selectedIdentifier` 自上次渲染以来变化时，在这里转换。
      const order = cylTabOrder(model);
      const requested = this.cylRequestedKey(model, recent, order);
      // [EN] A bar rendered before its configuration arrives (the example's custom-tab-bar passes {} first) has no tabs to
      //      choose from: it keeps the requested key, so the render with the real configuration still draws the tapped
      //      tab, not the first one for a frame.
      // [CN] 配置到达之前就渲染的 TabBar（示例的 custom-tab-bar 先传入 {}）没有可选的 Tab：保留所请求的 key，这样带真实配置的
      //      渲染仍然绘制被点击的 Tab，而不是先闪现第一个 Tab。
      const selected = cylResolveSelection(model, requested, order);
      // [EN] A selection that changes here (first render, a parent property) is not a tap on this instance: no lens spring-in.
      // [CN] 在这里发生变化的选中项（首次渲染、父组件属性）不是本实例上的点击：透镜不弹入。
      const lensPatch = selected === this.cylSelectedKey ? {} : { cylLensAnimated: false };
      // [EN] A selection the app made (a property) changes what a card being asked for was asked over. [CN] App 做出的选中（属性）使正在请求的卡片失效。
      if (selected !== this.cylSelectedKey) {
        this.cylCancelCardRequest();
      }
      this.cylSelectedKey = selected;
      const bar = this.cylBarData(model, selected);
      // [EN] One enum for the bar and its items: the item style decides the glass capsule too.
      // [CN] TabBar 与 Item 共用一个枚举：Item 样式同时决定玻璃胶囊。
      const itemStyle = this.cylTabBarItemStyle(model);
      const styleType = cylBarStyleType(itemStyle, model.styleType);
      this.cylWriteData(this.cylChangedData({
        // [EN] With no tabs yet the mirror is not written, so a `selectedIndex` or `selectedIdentifier` given before the configuration still counts. [CN] 还没有 Tab 时不写回镜像，因此在配置之前给出的 `selectedIndex` 或 `selectedIdentifier` 仍然有效。
        ...(model.items.length ? this.cylSelectionMirror(model, selected) : {}),
        ...lensPatch,
        ...bar,
        // [EN] A "More" that is gone (tabs added or hidden, the key turned off) takes its card with it. [CN] 不再存在的「More」连同其卡片一起消失（Tab 增减或隐藏、键被关闭）。
        ...(model.more ? {} : { cylMoreOpen: false }),
        cylItemStyle: itemStyle,
        cylGlassLensStyle: cylGlassLensStyle(this.cylRequestedGlassLensStyle !== undefined
          ? this.cylRequestedGlassLensStyle : this.data.glassLensStyle),
        cylStyleType: styleType,
        cylIsDark: model.isDark,
        cylCardIsDark: model.cardIsDark,
        cylCloseLabel: this.data.strings?.Close || 'Close',
        cylSheetStrings: this.cylSheetStrings(),
        cylCatcherStyle: cylCatcherStyle(itemStyle === 'liquidGlass', this.data.tabBarHeight, bar.cylSlots),
        cylBarStyle: (itemStyle === 'liquidGlass' ? '' : `--cyl-bar-height: ${cylBarHeight(this.data.tabBarHeight)}px;`)
          + (model.backgroundColor ? `background-color: ${model.backgroundColor};` : '')
          + (model.shadowColor ? `border-top-color: ${model.shadowColor};` : ''),
        cylThemeIdentifier: model.themeIdentifier,
        cylTapAnimation: model.tapAnimation,
        cylFlipDirection: model.flipDirection,
        cylAnimationStyle: `animation-duration: ${model.animationDuration}ms;`,
        cylAnimationDuration: model.animationDuration,
      }), () => {
        this.cylSyncLottie(selected);
        this.cylMeasureSlots();
      });
      // [EN] A sheet that is up follows the tabs (a badge, a title) without moving anything. [CN] 打开的面板跟随 Tab 的变化（角标、标题），但不移动任何东西。
      if (this.cylOrdering().isOpen()) {
        this.cylWriteData(this.cylChangedData(this.cylSheetData()));
      }
      this.cylCloseStaleCard(model);
    },

    /**
     * [EN] The lens patch of a tap from one tab to another: the new tab's lens starts where the previous one was (the offset of
     *      cyl_lens_travel.js) and travels to its own place. The plus button does not travel, and nothing travels before the slots are measured.
     * [CN] 从一个 Tab 点击到另一个 Tab 时的透镜数据：新 Tab 的透镜从上一个透镜的位置开始（cyl_lens_travel.js 的偏移），移动到自己的位置。
     *      PlusButton 不移动；槽位未测量前也不移动。
     */
    cylTravelPatch(fromKey, toKey, source) {
      const slots = this.data.cylSlots || [];
      const isPlus = (key) => slots.some((slot) => slot.key === key && slot.isPlusButton);
      const leftKeys = source ? source.leftKeys : this.cylSlotLeftKeys;
      const lefts = source ? source.lefts : this.cylSlotLefts;
      const keys = leftKeys || [];
      // [EN] A followed travel's origin was mapped where its tap was made (cylOnTap), so only a local origin is mapped here.
      // [CN] 被跟随的移动，其起点已在点击处映射（cylOnTap），因此这里只映射本 TabBar 的起点。
      const origin = source ? fromKey : this.cylLensOrigin(fromKey);
      const x = isPlus(fromKey) || isPlus(toKey)
        ? 0
        : cylLensTravelOffset(lefts, keys.indexOf(origin), keys.indexOf(toKey));
      if (x) {
        return { cylLensTravelKey: toKey, cylLensTravelX: x, cylLensTravelMs: cylLensTravelDuration(Math.abs(keys.indexOf(origin) - keys.indexOf(toKey))) };
      }
      return this.data.cylLensTravelX ? { cylLensTravelX: 0 } : {};
    },

    /**
     * [EN] Where a lens starts when its selected tab is `key`: a tab folded into "More" has no slot of its own, so its lens starts at the "More"
     *      slot, where the folded tab's selected look is drawn. Any other key is its own origin.
     * [CN] 选中 Tab 为 `key` 时透镜的起点：折叠进「More」的 Tab 没有自己的槽位，因此其透镜从「More」槽位开始，折叠 Tab 的选中外观绘制在那里。
     *      其他 key 就是它自己的起点。
     */
    cylLensOrigin(key) {
      const keys = this.cylSlotLeftKeys || [];
      if (!key || keys.includes(key)) return key;
      const more = (this.data.cylSlots || []).find((slot) => slot.isMore);
      return more && keys.includes(more.key) ? more.key : key;
    },

    /**
     * [EN] A resize changes every left edge: the slots are measured again now, not at the next render.
     * [CN] 尺寸变化会改变每个左边缘：槽位立即重新测量，而不是等到下一次渲染。
     */
    cylRemeasureSlots() {
      this.cylMeasuredSignature = null;
      this.cylSlotLefts = null;
      this.cylSlotLeftKeys = null;
      this.cylMeasureLayoutGen = (this.cylMeasureLayoutGen || 0) + 1;
      this.cylMeasureSlots();
    },

    /**
     * [EN] Measures the left edge of every rendered slot, in slot order, for the travel of the next tap.
     * [CN] 渲染之后按槽位顺序测量每个已渲染槽位的左边缘，供下一次点击的移动使用。
     */
    cylMeasureSlots() {
      const keys = (this.data.cylSlots || []).map((slot) => slot.key);
      // [EN] Only a mounted component can query its layout (the tests and a bar before attach have no query). [CN] 只有已挂载的组件能查询布局（测试与挂载前的 TabBar 没有查询）。
      if (keys.length === 0 || typeof this.createSelectorQuery !== 'function') {
        return;
      }
      // [EN] The left edges depend on the keys, on the style (its margins move every slot) and on the bar's width (a resize clears
      //      cylMeasuredSignature), so a render with the same keys and style asks nothing new.
      // [CN] 左边缘取决于 key、样式（其边距移动每个槽位）与 TabBar 宽度（尺寸变化会清空 cylMeasuredSignature），因此 key 与样式都不变的渲染不再发起测量。
      // [EN] The titles join the signature: a language change keeps the keys but changes the direction (cyl-rtl), so it measures again. [CN] 标题计入签名：切换语言保持 key 不变，但会改变方向（cyl-rtl），因此需要重新测量。
      const signature = `${this.data.cylStyleType || ''}\n${keys.join('\n')}\n${(this.data.cylSlots || []).map((slot) => slot.title || '').join('\n')}`;
      if (this.cylMeasuredSignature === signature) {
        return;
      }
      this.cylMeasureGen = (this.cylMeasureGen || 0) + 1;
      const generation = this.cylMeasureGen;
      const layoutGeneration = this.cylMeasureLayoutGen || 0;
      const query = this.createSelectorQuery();
      query.selectAll('.cyl-tab').boundingClientRect();
      // [EN] The bar's direction comes with the slots (one query): right to left the glass end spaces change sides. [CN] 方向与槽位一起查询（同一次查询）：从右到左时玻璃的端部空白换边。
      query.select('.cyl-tab-bar').fields({ computedStyle: ['direction'] });
      query.exec((result) => {
        const currentKeys = (this.data.cylSlots || []).map((slot) => slot.key);
        const currentSignature = `${this.data.cylStyleType || ''}\n${currentKeys.join('\n')}\n${(this.data.cylSlots || []).map((slot) => slot.title || '').join('\n')}`;
        if (layoutGeneration !== (this.cylMeasureLayoutGen || 0) || signature !== currentSignature) {
          return;
        }
        const directionResult = result?.[1];
        const rtl = directionResult && directionResult.direction
          ? directionResult.direction === 'rtl'
          : Boolean(this.data.cylRtl);
        if (rtl !== Boolean(this.data.cylRtl)) {
          // [EN] The class is drawn by setData: the slots are measured again after it, with the mirrored end spaces. [CN] 类由 setData 绘制：之后用镜像的端部空白重新测量槽位。
          this.setData({ cylRtl: rtl }, () => {
            this.cylMeasuredSignature = null;
            this.cylMeasureSlots();
          });
          return;
        }
        const rects = result?.[0];
        if (Array.isArray(rects) && rects.length === keys.length && generation >= (this.cylMeasuredGen || 0)) {
          this.cylMeasuredGen = generation;
          this.cylMeasuredSignature = signature;
          this.cylSlotLeftKeys = keys;
          // [EN] On glass the first slot carries 10 pt of end padding (index.wxss): its icon starts 10 pt in, so its content edge is the measured left plus 10.
          // [CN] 玻璃样式下首个槽位带有 10 pt 的端部内边距（index.wxss）：其图标从左侧 10 pt 处开始，因此内容边缘是测得的左边缘加 10。
          const endSpace = this.data.cylStyleType === "liquidGlass" ? CYL_GLASS_END_SPACE : 0;
          // [EN] Right to left the first slot on the left is the last one (cyl-rtl): its end space is there. [CN] 从右到左时左侧的第一个槽位是最后一个（cyl-rtl）：其端部空白在那里。
          const padded = this.data.cylRtl ? rects.length - 1 : 0;
          this.cylSlotLefts = rects.map((rect, index) => rect.left + (index === padded ? endSpace : 0));
        }
      });
    },

    /**
     * [EN] The rows of the long press card of the tab or plus button `key` as a string to compare, `null` when the control is no longer there.
     * [CN] Tab 或 PlusButton `key` 的长按卡片行，以字符串形式便于比较；控件不存在时为 `null`。
     */
    cylPressedRows(model, key) {
      const plus = model.plusButton;
      const item = plus && key === plus.key ? plus : model.items.find((candidate) => candidate.key === key);
      return item ? JSON.stringify(item.longPressItems) : null;
    },

    /**
     * [EN] An open card whose tabs changed under it (a tab hidden or added, More moved or gone, a folded tab renamed or replaced, the pressed tab
     *      gone or its rows changed) is closed: its anchor or its rows are stale. A badge, or the same configuration handed in again as a copy,
     *      changes nothing.
     * [CN] 打开的卡片若其 Tab 在其下发生变化（Tab 被隐藏或新增、More 移动或消失、折叠的 Tab 被改名或替换、被按的 Tab 消失或其行改变）则关闭：其锚点或行已过期。
     *      角标，或以副本再次传入的同一配置，不会改变任何东西。
     */
    cylCloseStaleCard(model) {
      if (!this.data.cylMoreOpen && !this.data.cylPressOpen) {
        return;
      }
      let stale = cylSlotsSignature(model) !== this.cylCardSlots;
      if (this.data.cylPressOpen && !stale) {
        stale = this.cylPressedRows(model, this.cylPressKey) !== this.cylPressSignature;
      }
      if (this.data.cylMoreOpen && !stale) {
        stale = cylMoreRowsSignature(model) !== this.cylMoreRowsSignature;
      }
      if (stale) {
        this.cylCloseMore();
      }
    },

    /** [EN] Render data of every slot in order, the plus button included. [CN] 按顺序生成所有槽位（含 PlusButton）的渲染数据。 */
    cylBuildSlots(model, selected, open = this.data.cylMoreOpen, expanded = this.data.cylMoreOpen) {
      const slots = model.items.slice(0, model.visibleCount).map((item) => this.cylSlot(item, selected));
      if (model.plusButton) {
        const glass = this.cylTabBarItemStyle(model) === 'liquidGlass';
        slots.splice(model.plusButton.index, 0, this.cylPlusSlot(model.plusButton, selected,
          glass ? CYL_LIQUID_GLASS_BAR_HEIGHT : cylBarHeight(this.data.tabBarHeight),
          cylTitleLine(slots)));
      }
      if (model.more) {
        slots.push(this.cylMoreSlot(model, selected, open, expanded, cylTitleLine(slots)));
      }
      // [EN] Every slot but "More" looks selected when it is selected. [CN] 除「More」外，每个槽位选中时即呈选中外观。
      slots.forEach((slot) => {
        if (slot.looksSelected === undefined) {
          slot.looksSelected = Boolean(slot.selected);
        }
      });
      slots.forEach((slot, index) => {
        if (slot.item) {
          slot.item.index = index;
        }
      });
      return slots;
    },

    /**
     * [EN] The bar's slots and the rows of the "More" card for this selection (the two always change together).
     * [CN] 本次选中状态下 TabBar 的槽位与「More」卡片的行（两者总是一起变化）。
     */
    cylBarData(model, selected, open = this.data.cylMoreOpen || Boolean(this.cylMoreLookHeld) || Boolean(this.data.cylSheetOpen), expanded = this.data.cylMoreOpen || Boolean(this.data.cylSheetOpen)) {
      const slots = this.cylBuildSlots(model, selected, open, expanded);
      const more = slots.find((slot) => slot.isMore);
      const rows = more ? more.rows : [];
      return { cylSlots: slots, cylMoreRows: rows, ...(this.data.cylCardSource === 'press' ? {} : { cylCardRows: rows }) };
    },

    /**
     * [EN] The "More" slot of a bar whose tabs fold (PlusButton symmetry): the last slot, one item. Selected while a folded tab is selected,
     *      a dot while any folded tab has a badge, and the folded tabs as `rows` for the card. The title is "More" from the localization
     *      table of the configuration (`strings`). It is drawn in the first tab's colors, with three dots as its icon.
     * [CN] TabBar 的 Tab 折叠时（PlusButton 对称）的「More」槽位：最后一个槽位，算一项。折叠的 Tab 被选中时为选中状态，任一折叠 Tab 有角标时
     *      显示红点，折叠的 Tab 以 `rows` 提供给卡片。标题为配置本地化表（`strings`）中的「More」。使用第一个 Tab 的颜色，图标为三个点。
     */
    cylMoreSlot(model, selectedKey, open, expanded = open, titleLine = cylTitleLine([])) {
      const rows = model.items.slice(model.visibleCount).map((item) => this.cylMoreRow(item, selectedKey));
      const selected = rows.some((row) => row.checked);
      // [EN] While its card is open "More" looks selected (and the current tab keeps its look), though nothing is selected. [CN] 卡片打开时「More」呈选中外观（当前 Tab 保持其外观），尽管没有选中任何项。
      const looksSelected = selected || Boolean(open);
      const strings = this.data.strings;
      const title = strings?.More || 'More';
      // [EN] "More" is drawn like its neighbours: the first tab's color, title offset, title font, background and icon line. [CN] 「More」与相邻项画法一致：第一个 Tab 的颜色、标题偏移、标题字体、背景与图标行。
      const first = model.items[0];
      let color = '';
      let fontStyle = '';
      let background = '';
      if (first) {
        color = looksSelected ? first.selectedTitleColor : first.titleColor;
        fontStyle = looksSelected ? first.selectedTitleFontStyle : first.titleFontStyle;
        background = looksSelected ? first.selectedBackgroundColor : first.backgroundColor;
      }
      const badged = model.items.slice(model.visibleCount).find((item) => cylBadgeText(this.cylBadges[item.identifier]) !== '');
      return {
        key: model.more.key,
        isPlusButton: false,
        isMore: true,
        selected,
        looksSelected,
        // [EN] `aria-expanded`: the card is open, from its first moment to the first moment of its fade (the held look `open` lasts 150 ms longer). [CN] `aria-expanded`：卡片处于打开状态，从打开的第一刻到淡出的第一刻（保持的外观 `open` 会再持续 150 ms）。
        expanded: Boolean(expanded),
        // [EN] The held open look (drawn until the card is gone). [CN] 保持的打开外观（绘制到卡片消失为止）。
        open: Boolean(open),
        title,
        titleStyle: `${first?.titleStyle || ''}${cylDeclaration('color', color)}${fontStyle || ''}`,
        contentStyle: cylDeclaration('background-color', background),
        iconStyle: `height: ${titleLine.iconHeight}px;`,
        dotStyle: cylDeclaration('background-color', color),
        showsDot: rows.some((row) => row.showsUnreadDot),
        // [EN] The badge dot takes the color a badge of that tab has. [CN] 角标圆点使用该 Tab 角标的颜色。
        badgeDotStyle: badged ? cylDeclaration('background-color', this.cylBadgeItem(badged.identifier, true).color) : '',
        rows,
        accessibilityLabel: title,
        accessibilityIdentifier: model.more.key,
      };
    },

    /**
     * [EN] One folded tab as an item of the tab card (docs/Tab-Card.md): its unselected image (the card tints it), its title, a trailing dot
     *      while the tab has any badge, a check mark while it is the current tab, and the labels of the bar's own tab. No colour of the tab:
     *      the card's text and fill come from the style (a skin's white title would be white on the card's white).
     * [CN] 一个折叠的 Tab，作为标签卡片的条目（docs/Tab-Card.md）：未选中的图片（卡片负责着色）、标题、Tab 有任何角标时的尾部圆点、
     *      当前 Tab 的勾选标记，以及 TabBar 中该 Tab 的标签。不带 Tab 的任何颜色：卡片的文字与底色取决于样式（皮肤的白色标题在卡片的白底上会看不见）。
     */
    cylMoreRow(item, selectedKey) {
      const badge = cylBadgeText(this.cylBadges[item.identifier]);
      return {
        key: item.key,
        identifier: item.identifier,
        // [EN] The folded tab's title, else its identifier, else empty (docs/Tab-Card.md, "Item model"). [CN] 折叠 Tab 的标题，否则为其 identifier，否则为空（docs/Tab-Card.md「Item model」）。
        title: item.title || item.identifier || '',
        image: cylSlotImage(item, false),
        kind: 'normal',
        enabled: true,
        checked: item.key === selectedKey,
        showsUnreadDot: badge !== '',
        accessibilityLabel: cylSpokenLabel(item.accessibilityLabel, badge, this.cylBadgeAttributes[item.identifier]),
        accessibilityIdentifier: item.accessibilityIdentifier,
      };
    },

    /**
     * [EN] The part of `patch` that differs from the current data, tab by tab for `cylSlots`. Writing equal data again redraws
     *      the bar (it flickered: one tap made the app give the same badges and cover again, each a full redraw).
     * [CN] `patch` 中与当前数据不同的部分，`cylSlots` 逐个 Tab 比较。重复写入相同数据会重绘 TabBar（出现闪动：一次点击使应用把
     *      相同的角标与封面又设置一遍，每次都整体重绘）。
     */
    cylChangedData(patch) {
      const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
      const changed = {};
      Object.keys(patch).forEach((name) => {
        const value = patch[name];
        const old = this.data[name];
        if (same(value, old)) {
          return;
        }
        if (name === 'cylSlots' && Array.isArray(old) && old.length === value.length
          && value.every((slot, index) => slot.key === old[index].key)) {
          value.forEach((slot, index) => {
            if (!same(slot, old[index])) {
              changed[`cylSlots[${index}]`] = slot;
            }
          });
          return;
        }
        changed[name] = value;
      });
      return changed;
    },

    /**
     * [EN] The key a render asks for: the tab just tapped, else the changed `selectedIndex`, else the changed
     *      `selectedIdentifier`, else the current selection.
     * [CN] 渲染所请求的 key：刚被点击的 Tab，否则是变化了的 `selectedIndex`，再否则是变化了的 `selectedIdentifier`，最后是当前选中项。
     */
    cylRequestedKey(model, recent, order) {
      const indexSet = this.data.selectedIndex;
      let requested = recent;
      // [EN] An index or identifier that names a plus button without a page asks for nothing: the current selection stays. [CN] 指向没有页面的 PlusButton 的下标或标识不请求任何东西：保持当前选中项。
      const selectable = (key) => (cylIsPagelessPlus(model, key) ? '' : key);
      if (!requested && indexSet >= 0 && indexSet !== this.cylIndexMirror && order[indexSet]) {
        requested = selectable(order[indexSet]);
      }
      if (!requested && this.data.selectedIdentifier !== this.cylIdentifierMirror) {
        requested = selectable(cylKeyOfIdentifier(model, this.data.selectedIdentifier));
      }
      return requested || this.cylSelectedKey;
    },

    /**
     * [EN] Plays the Lottie icon of a tab that just became selected (once, staying on its last frame), and rests or
     *      loops (CYLTabBarLottieLoopsWhenUnselected) the others.
     * [CN] 播放刚被选中的 Tab 的 Lottie 图标（播放一次，停在最后一帧），其他 Tab 停在首帧或循环播放
     *      （CYLTabBarLottieLoopsWhenUnselected）。
     */
    cylSyncLottie(selected) {
      const previous = this.cylLottieSelected;
      this.cylLottieSelected = selected;
      if (previous !== undefined && previous !== selected) {
        // [EN] The iOS contract: a switch stops and resets every other tab first, then the selected one plays, so a tab tapped
        //      mid-animation never keeps playing next to the new one (and exactly one tab looks selected).
        // [CN] iOS 约定：切换时先停止并重置其他所有 Tab，再播放选中的 Tab，因此动画途中被切走的 Tab 不会与新 Tab 同时播放
        //      （且只有一个 Tab 看起来是选中的）。
        this.cylStopOtherAnimations(selected);
        this.cylPlayLottie(selected);
      }
    },

    /**
     * [EN] Stops every tab except `selected` and shows its resting frame; a tab that loops while unselected
     *      (CYLTabBarLottieLoopsWhenUnselected) keeps looping.
     * [CN] 停止除 `selected` 以外的所有 Tab 并显示其静止帧；未选中时循环的 Tab（CYLTabBarLottieLoopsWhenUnselected）继续循环。
     */
    cylStopOtherAnimations(selected) {
      const model = this.cylModel;
      if (!model) {
        return;
      }
      const keys = model.items.filter((item) => !item.lottie?.loopsWhenUnselected).map((item) => item.key);
      keys.filter((key) => key !== selected).forEach((key) => {
        const item = this.selectComponent(`#cyl-item-${key}`);
        if (item && typeof item.cylStopAnimation === 'function') {
          item.cylStopAnimation();
        }
      });
    },

    /**
     * [EN] Plays the Lottie icon of the tab with this identifier from its first frame (default: the selected tab);
     *      a page shown with switchTab calls it, because each tab page has its own tab bar instance.
     * [CN] 从首帧播放该标识的 Tab 的 Lottie 图标（默认：选中的 Tab）；通过 switchTab 显示的页面会调用它，因为每个
     *      Tab 页面都有自己的 TabBar 实例。
     */
    cylPlayLottie(identifier) {
      const key = (this.cylModel && cylKeyOfIdentifier(this.cylModel, identifier)) || identifier || this.cylLottieSelected;
      const item = this.selectComponent(`#cyl-item-${key}`);
      if (!item) {
        return;
      }
      const recordKey = `${this.cylModel?.context || ''}/${key}`;
      const elapsed = Date.now() - cylPlayback.startedAt;
      if (cylPlayback.key === recordKey && elapsed < CYL_PLAYBACK_WINDOW) {
        item.cylPlayAnimation(elapsed / 1000);
        return;
      }
      cylPlayback.key = recordKey;
      cylPlayback.startedAt = Date.now();
      item.cylPlayAnimation(0);
    },

    /**
     * [EN] Render data of one tab: the state's image, title and colors, the badge, and its accessibility label
     *      (the badge is read as part of the tab, e.g. "Message, 3").
     * [CN] 一个 Tab 的渲染数据：当前状态的图片、标题与颜色、角标，以及无障碍标签（角标作为 Tab 的一部分朗读，
     *      例如 "Message, 3"）。
     */
    cylSlot(item, selectedKey) {
      const selected = item.key === selectedKey;
      const badge = cylBadgeText(this.cylBadges[item.identifier]);
      const isDot = badge === '•';
      const color = selected ? item.selectedTitleColor : item.titleColor;
      const lottie = item.lottie;
      const isDarkBar = this.cylModel ? this.cylModel.isDark : false;
      // [EN] The iOS Liquid Glass colors (docs/iOS-Liquid-Glass-Look.md) are written inline, because the animated icons are tinted
      //      with the title colors; flat keeps its own. [CN] 液态玻璃写入 iOS 的颜色（docs/iOS-Liquid-Glass-Look.md），因为动画图标
      //      用标题颜色着色；扁平样式保持原值。
      const glass = Boolean(this.cylModel) && this.cylTabBarItemStyle(this.cylModel) === 'liquidGlass';
      const normalColor = glass ? (isDarkBar ? '#FFFFFF' : '#000000') : '#8E8E93';
      let selectedColor = isDarkBar ? '#0A84FF' : '#007AFF';
      if (glass) selectedColor = isDarkBar ? '#0091FF' : '#0088FF';
      // [EN] A static template icon without its own color takes the title color the tab shows (the glass one on glass).
      // [CN] 没有自身颜色的静态模板图标取 Tab 所显示的标题颜色（玻璃样式取玻璃颜色）。
      const iconTitles = { ...item, titleColor: item.titleColor || normalColor, selectedTitleColor: item.selectedTitleColor || selectedColor };
      const iconTint = cylStateIconTint(iconTitles, false, isDarkBar);
      const selectedIconTint = cylStateIconTint(iconTitles, true, isDarkBar);
      // [EN] The tab is drawn by cyl-tab-bar-item, with the iOS CYLFlatDesignTabBarItem property names.
      // [CN] Tab 由 cyl-tab-bar-item 绘制，使用 iOS CYLFlatDesignTabBarItem 的属性名。
      const itemProperties = {
        index: 0,
        title: selected ? item.selectedTitle : item.title,
        image: item.image,
        selectedImage: item.gif || item.selectedImage,
        selected,
        ...cylAnimationProperties(lottie, isDarkBar),
        imageSize: item.imageSize ? `{${item.imageSize.width}, ${item.imageSize.height}}` : null,
        imageInsets: item.imageInsets,
        // [EN] Glass titles move down by CYL_GLASS_TITLE_SHIFT to the iOS height; the PlusButton title follows (cylTitleLine reads this offset).
        // [CN] 玻璃上的标题下移 CYL_GLASS_TITLE_SHIFT 至 iOS 高度；PlusButton 标题随之（cylTitleLine 读取此偏移）。
        titlePositionAdjustment: glass ? cylGlassTitleOffset(item.titleOffset) : item.titleOffset,
        iconTint,
        selectedIconTint,
        backgroundColor: item.backgroundColor,
        selectedBackgroundColor: item.selectedBackgroundColor,
        titleTextAttributes: {
          normal: { color: item.titleColor || normalColor, font: cylTitleFont(item.titleFontStyle) },
          selected: { color: item.selectedTitleColor || selectedColor, font: cylTitleFont(item.selectedTitleFontStyle) },
        },
      };
      return {
        key: item.key,
        isPlusButton: false,
        selected,
        item: itemProperties,
        title: selected ? item.selectedTitle : item.title,
        image: cylSlotImage(item, selected),
        imageStyle: item.imageStyle,
        imageSizeStyle: item.imageSize ? `width: ${item.imageSize.width}px; height: ${item.imageSize.height}px;` : '',
        tint: selected ? selectedIconTint : iconTint,
        titleStyle: `${item.titleStyle}${cylDeclaration('color', color)}${selected ? item.selectedTitleFontStyle : item.titleFontStyle}`,
        // [EN] cyl-tab-bar-item draws the background. [CN] 背景由 cyl-tab-bar-item 绘制。
        itemStyle: '',
        badge: isDot ? '' : badge,
        showsDot: isDot,
        badgeItem: this.cylBadgeItem(item.identifier, isDot),
        cover: this.cylCovers[item.identifier] ? this.cylCover(this.cylCovers[item.identifier]) : null,
        accessibilityLabel: cylSpokenLabel(item.accessibilityLabel, badge, this.cylBadgeAttributes[item.identifier]),
        accessibilityIdentifier: item.accessibilityIdentifier,
      };
    },

    /**
     * [EN] The badge attributes of cylShowBadgeValue for cyl-tab-bar-item: `color`, `animation` (CYLBadgeAnimationType
     *      name), `radius` (of a dot) and `centerOffset` ([x, y], from the default place).
     * [CN] cylShowBadgeValue 的角标属性，供 cyl-tab-bar-item 使用：`color`、`animation`（CYLBadgeAnimationType 名称）、
     *      `radius`（小红点半径）与 `centerOffset`（[x, y]，相对默认位置）。
     */
    cylBadgeItem(identifier, isDot) {
      const attributes = this.cylBadgeAttributes[identifier] || {};
      const offset = Array.isArray(attributes.centerOffset) ? attributes.centerOffset : null;
      const radius = Number(attributes.radius);
      const model = this.cylModel || {};
      // [EN] The skin's badge color and offset apply to badges without their own (UITabBarAppearance). [CN] 皮肤的角标颜色与偏移用于没有自定值的角标。
      return {
        color: attributes.color || model.badgeBackgroundColor || '',
        animation: attributes.animation || '',
        size: isDot && radius > 0 ? `{${radius * 2}, ${radius * 2}}` : null,
        positionAdjustment: offset ? `{${Number(offset[0]) || 0}, ${Number(offset[1]) || 0}}` : (model.badgePositionAdjustment || null),
        // [EN] `minimumSize` and `contentInsets` of a text badge, sized as cyl-badge does; a dot ignores both. [CN] 文字角标的 `minimumSize` 与 `contentInsets`，尺寸算法同 cyl-badge；红点两者都忽略。
        box: isDot ? '' : cylBadgeBoxStyle(cylBadgeParseAttributes(attributes)),
      };
    },

    /** [EN] Render data of a cover (cylSetCoverImage). [CN] 封面（cylSetCoverImage）的渲染数据。 */
    cylCover(cover) {
      const match = /\{\s*([\d.]+)\s*,\s*([\d.]+)\s*\}/.exec(cover.size);
      const width = match ? Number(match[1]) : 37;
      const height = match ? Number(match[2]) : 37;
      const image = (this.cylModel?.isDark && cover.darkImage) || cover.image;
      return { image, style: `width: ${width}px; height: ${height}px; margin: ${-height / 2}px 0 0 ${-width / 2}px;` };
    },

    /**
     * [EN] Render data of the plus button's badge (cylShowBadgeValue with the plus button's identifier), at the top
     *      right of its image, as the tabs' badges; with a title only, on the title (`badgeOnTitle`).
     * [CN] PlusButton 角标（使用 PlusButton 标识调用 cylShowBadgeValue）的渲染数据，位于其图片右上角，与 Tab 的角标相同；
     *      只有标题时位于标题上（`badgeOnTitle`）。
     */
    cylPlusBadge(identifier) {
      const text = cylBadgeText(this.cylBadges[identifier]);
      if (!text) {
        return null;
      }
      const isDot = text === '•';
      const badge = this.cylBadgeItem(identifier, isDot);
      const offset = /\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}/.exec(badge.positionAdjustment || '');
      const size = /\{\s*([\d.]+)\s*,/.exec(badge.size || '');
      return {
        text: isDot ? '' : text,
        isDot,
        className: cylBadgeAnimationClass(badge.animation),
        style: (badge.color ? `background-color: ${badge.color};` : '')
          + (offset ? ` margin-left: ${offset[1]}px; margin-top: ${offset[2]}px;` : '')
          + (size ? ` width: ${size[1]}px; height: ${size[1]}px; border-radius: ${Number(size[1]) / 2}px;` : '')
          + (badge.box ? ` ${badge.box}` : ''),
      };
    },

    /**
     * [EN] Render data of the plus button: raised by CYLPlusButtonCenterYMultiplier (of a 50 pt bar) and
     *      CYLPlusButtonCenterYOffset, sized by CYLPlusButtonSize / CYLPlusButtonImageSize.
     * [CN] PlusButton 的渲染数据：按 CYLPlusButtonCenterYMultiplier（50 pt 高的 TabBar）与 CYLPlusButtonCenterYOffset
     *      凸起，尺寸由 CYLPlusButtonSize / CYLPlusButtonImageSize 决定。
     */
    cylPlusSlot(plus, selectedKey, barHeight = CYL_BAR_HEIGHT, tabTitleLine = null) {
      const titleLine = tabTitleLine || { iconHeight: CYL_ITEM_ICON_HEIGHT, titleOffset: 0 };
      const selected = plus.hasPage && plus.key === selectedKey;
      const imageWidth = plus.imageWidth || plus.width || 56;
      const imageHeight = plus.imageHeight || plus.height || 56;
      const image = selected ? plus.selectedImage : plus.image;
      // [EN] The image box exists only while an image is shown (index.wxml): without one the title is the first thing in the button.
      // [CN] 只有显示图片时才有图片位（index.wxml）：没有图片时，标题就是按钮中的第一项。
      const shownImageHeight = image ? imageHeight : 0;
      const titleHeight = plus.title && plus.keepsTitleVisible ? 16 : 0;
      const height = plus.height || imageHeight + titleHeight;
      const centerY = 50 * plus.centerYMultiplier + plus.centerYOffset;
      // [EN] CYLPlusButtonAlignsTitle (default: a title and no background image): the title on the same line as the tab
      //      titles. A tab centers its icon and title in the bar, so its title ends half of (icon + title) below the
      //      bar's middle, moved by its title offset; the plus title ends CYL_PLUS_TITLE_HEIGHT below the plus image.
      // [CN] CYLPlusButtonAlignsTitle（默认：有标题且没有背景图）：标题与 Tab 标题在同一行。Tab 的图标与标题在 TabBar
      //      中居中，因此其标题底边位于 TabBar 中线下方（图标 + 标题）的一半处，再加上其标题偏移；PlusButton 标题底边位于其图片下方
      //      CYL_PLUS_TITLE_HEIGHT。
      // [EN] On glass the image keeps iOS's place, so this title sits below the tab titles (see cylTitleLine).
      // [CN] 玻璃上图片保持 iOS 的位置，因此此标题低于 Tab 标题（见 cylTitleLine）。
      const alignedTop = barHeight / 2 + (titleLine.iconHeight + CYL_ITEM_TITLE_HEIGHT) / 2 + titleLine.titleOffset
        - CYL_PLUS_TITLE_HEIGHT - shownImageHeight;
      const top = plus.alignsTitle && titleHeight ? alignedTop : centerY - imageHeight / 2;
      const color = selected ? plus.selectedTitleColor : plus.titleColor;
      const widthStyle = plus.width ? ` width: ${plus.width}px;` : ` max-width: max(100%, ${imageWidth}px);`;
      const title = cylPlusTitle(plus, selected);
      const badge = this.cylPlusBadge(plus.identifier || 'cyl-plus-button');
      return {
        key: plus.key,
        isPlusButton: true,
        selected,
        showsSelection: selected && plus.showsSelection,
        title,
        image,
        backgroundImage: plus.backgroundImage,
        // [EN] Without CYLPlusButtonSize the button is as wide as its content, at most the slot (or its image), so a long title ends in an ellipsis. [CN] 没有 CYLPlusButtonSize 时按钮与内容同宽，最宽为槽位（或其图片），因此长标题以省略号结束。
        buttonStyle: `top: ${top}px; height: ${height}px;${widthStyle}`,
        hitStyle: cylPlusHitStyle(plus),
        imageStyle: `width: ${imageWidth}px; height: ${imageHeight}px;`,
        titleStyle: `${cylDeclaration('color', color)}${(selected ? plus.selectedTitleFontStyle : plus.titleFontStyle) || ''}`,
        badge,
        // [EN] The one badge rule: with a title and neither an image nor a background image, the badge sits on the title.
        // [CN] 单一角标规则：只有标题、没有图片也没有背景图时，角标位于标题上。
        badgeOnTitle: !!(badge && title && !image && !plus.backgroundImage),
        accessibilityLabel: cylSpokenLabel(plus.accessibilityLabel, cylBadgeText(this.cylBadges[plus.identifier || 'cyl-plus-button']),
          this.cylBadgeAttributes[plus.identifier || 'cyl-plus-button']),
        accessibilityIdentifier: plus.accessibilityIdentifier,
      };
    },

    /**
     * [EN] A tap on a tab or the plus button: checks login, plays the tap animation and emits the event.
     * [CN] 点击 Tab 或 PlusButton：检查登录、播放点击动画并发出事件。
     */
    /**
     * [EN] Long press and double tap (issue #535 / #152): a touch held for cyl_tabBarItemLongPressDuration emits
     *      `longpress` instead of the tap; two taps within cyl_tabBarItemDoubleTapInterval emit `doubletap` after the
     *      second tap.
     * [CN] 长按与双击（issue #535 / #152）：按住达到长按时长时发出 `longpress`，代替点击；双击间隔内的两次点击在第二次
     *      点击后发出 `doubletap`。
     */
    cylOnTouchStart(event) {
      // [EN] A detached bar takes no touch. [CN] 已 detached 的 TabBar 不再接受触摸。
      if (this.cylIsDetached()) {
        return;
      }
      const key = event.currentTarget.dataset.key;
      const model = this.cylModel;
      // [EN] More is not a tab: a press on it holds no lens, so the selected tab keeps its lens. [CN] More 不是 Tab：按住它不持有透镜，选中的 Tab 保留其透镜。
      const holds = !(model && model.more && key === model.more.key);
      // [EN] A hold on another tab ends the last lens travel: its lens is gone, so the held tab's lens must not replay that travel on release. [CN] 按住另一个 Tab 会结束上一次透镜移动：那个透镜已不在，因此松开时被按住 Tab 的透镜不得重放该移动。
      if (holds && key !== this.data.cylHeldKey) {
        this.setData(key === this.data.cylLensTravelKey ? { cylHeldKey: key } : { cylHeldKey: key, cylLensTravelX: 0 });
      }
      clearTimeout(this.cylLongPressTimer);
      // [EN] A finished long press is still held by the finger that made it: a second finger that lands on another item (the first is still down) leaves its flag and its swallow timer, so the lift of the first finger is still the lift of a long press. [CN] 已完成的长按仍由做出它的手指持有：第二根手指落在另一个项上（第一根仍按着）时保留它的标记与吞掉计时器，因此第一根手指的抬起仍是长按的抬起。
      const held = this.cylLongPressed && this.cylLongPressKey !== undefined && key !== this.cylLongPressKey && Boolean(event.touches) && event.touches.length > 1;
      if (!held) {
        clearTimeout(this.cylSwallowTimer);
        this.cylLongPressed = false;
      }
      // [EN] Where the finger began: a move of less than `CYL_MOVE_PX` from here keeps the long press (a finger is never perfectly still). [CN] 手指开始的位置：从这里起移动不足 `CYL_MOVE_PX` 时长按保持有效（手指不可能完全不动）。
      const point = event.changedTouches?.[0] || event.touches?.[0];
      this.cylTouchOrigin = point && Number.isFinite(point.clientX) && Number.isFinite(point.clientY) ? { x: point.clientX, y: point.clientY, id: point.identifier } : null;
      // [EN] A press that still waits to be recovered acts first (a new touch is another tap); then the hold that WeChat may answer with a native longpress and no tap begins (see `cylOnTouchEnd`). [CN] 仍在等待补回的按压先执行（新的触摸是另一次点击）；然后开始微信可能以原生 longpress 回应、且不再发出 tap 的按住（见 `cylOnTouchEnd`）。
      // [EN] The host handler of a recovery that runs here may throw or detach the bar: the long press of this touch is armed all the same, and only a bar that is still attached arms it. [CN] 此处执行的补回会运行宿主处理函数，它可能抛出异常或使 TabBar detached：这次触摸的长按照常设置，但只有仍未 detached 的 TabBar 才设置。
      try {
        this.cylTapRecovery.begin(key, touchId(event));
      } finally {
        if (!this.cylIsDetached()) {
          this.cylArmLongPress(key, model);
        }
      }
    },

    /**
     * [EN] Whether this tap is the tap that follows the lift of a finished long press: the flag is set and the tap is on the item that was long pressed (a tap on another item is its own). [CN] 这次 tap 是否是已完成长按的抬起之后的那个 tap：标记已设置，且 tap 在被长按的那个项上（在其他项上的 tap 是它自己的）。
     */
    cylSwallowsTap(key, event) {
      return Boolean(this.cylLongPressed) && event.type === 'tap' && (this.cylLongPressKey === undefined || this.cylLongPressKey === key);
    },

    /**
     * [EN] Arms the long press timer of the touch that began on `key`. [CN] 为在 `key` 上开始的触摸设置长按计时器。
     */
    cylArmLongPress(key, model) {
      if (!model) {
        return;
      }
      const isMore = Boolean(model.more) && key === model.more.key;
      // [EN] A touch that begins while a card is open or a choice fades belongs to the card for good, also after the card is gone. [CN] 在卡片打开或选择淡出期间开始的触摸始终属于卡片，即使卡片消失之后也一样。
      const cardOwns = Boolean(this.data.cylMoreOpen || this.data.cylPressOpen || this.cylCardChoice || this.cylOrdering().isOpen());
      this.cylLongPressTimer = setTimeout(() => {
        // [EN] The hold passed the long press duration: it is no tap any more, with a card or without one. [CN] 按住已超过长按时长：无论有无卡片，它都不再是点击。
        this.cylTapRecovery.exceed();
        // [EN] While a card is open or a choice settles, the card owns the touch: no long press starts, and the flag that swallows the lift tap stays off
        //      (a choice made meanwhile must act). [CN] 卡片打开或选择尚未完成时触摸归卡片所有：不开始长按，吞掉抬起 tap 的标记保持关闭（其间做出的选择必须执行）。
        // [EN] The sheet may have opened during the hold (a tap of another finger on More): the sheet owns the touch too. [CN] 按住期间面板可能已打开（另一根手指点击了 More）：触摸同样归面板所有。
        if (cardOwns || this.data.cylMoreOpen || this.data.cylPressOpen || this.cylCardChoice || this.cylOrdering().isOpen()) {
          return;
        }
        // [EN] A long press on More fires `longpress` and then opens the card of the folded tabs (docs/Tab-Card.md, Behavior); it selects nothing and opens no sheet, and its lift opens none. [CN] 长按 More 先触发 `longpress`，然后打开折叠 Tab 的卡片（docs/Tab-Card.md，Behavior）；它不选中任何项，不打开面板，其抬起也不会打开。
        if (isMore) {
          // [EN] "More" went away during the hold (the tabs were set again or one was hidden): no event for an item that is gone, as for a plain tab. [CN] 按住期间「More」消失（Tab 被重新设置或有 Tab 被隐藏）：与普通 Tab 一样，不为已消失的项发出事件。
          if (!this.cylModel?.more) {
            return;
          }
          this.cylLongPressed = true;
          this.cylLongPressKey = key;
          this.triggerEvent('longpress', this.cylMoreDetail());
          this.cylToggleMore();
          return;
        }
        // [EN] The pressed tab went away during the hold: no event with a null detail. [CN] 被按的 Tab 在按住期间消失：不发出详情为 null 的事件。
        const detail = this.cylDetail(key);
        if (!detail) {
          return;
        }
        this.cylLongPressed = true;
        this.cylLongPressKey = key;
        // [EN] The event comes first and unchanged; the card is asked for with a copy made before the event, so a host that edits the event's detail cannot change the later longpressitem. [CN] 事件先发出且保持不变；用事件之前做好的副本询问卡片内容，因此宿主修改事件的 detail 不会改变之后的 longpressitem。
        const cardDetail = { ...detail, pageParameters: cylCopyParameters(detail.pageParameters) };
        this.triggerEvent('longpress', detail);
        this.cylOpenPressCard(key, cardDetail);
      }, model.longPressDuration * 1000);
    },

    /**
     * [EN] The touch ends. A host that binds `bind:longpress` on the bar makes WeChat fire its own native longpress at about 350 ms and send no
     *      `tap` after it, while the long press timer of the bar has not fired: a press held that long gave no select, no longpress. When the touch
     *      ends unmoved after at least 340 ms, before the long press duration, and no tap has come since its touchstart, the bar waits 60 ms for the
     *      tap and, if none came, acts as a tap once (`CylTapRecovery.run`).
     * [CN] 触摸结束。宿主在 TabBar 上绑定 `bind:longpress` 时，微信在约 350 ms 触发自己的原生 longpress 且之后不再发出 `tap`，而 TabBar 的长按计时器尚未触发：
     *      按住这么久既没有 select 也没有 longpress。触摸未移动、按住至少 340 ms、不足长按时长就结束，且自 touchstart 起没有 tap 时，TabBar 等待 60 ms，
     *      仍没有 tap 就按点击处理一次（`CylTapRecovery.run`）。
     */
    cylOnTouchEnd(event) {
      if (this.cylIsDetached()) {
        return;
      }
      clearTimeout(this.cylLongPressTimer);
      // [EN] The lift gives a held tab's lens back to the selected tab (cylReleaseHold). [CN] 抬起把被按住的 Tab 的透镜交还给选中的 Tab（cylReleaseHold）。
      this.cylReleaseHold();
      // [EN] The lift belongs to the finger that lifted: its own tab, not the tab of the last touchstart (two fingers). [CN] 抬起属于抬起的那根手指：它自己的 Tab，而不是最后一次 touchstart 的 Tab（双指）。
      const target = event?.currentTarget?.dataset;
      this.cylTapRecovery.end(target?.key, touchId(event));
      // [EN] The tap that follows the lift of a finished long press comes at once: the flag lives a short while, not until the next touch. [CN] 已完成长按的抬起之后的 tap 紧接着到来：该标记只存活片刻，而不是直到下一次触摸。
      // [EN] The swallow timer starts for the lift of the finger that made the long press only. [CN] 吞掉计时器只为做出长按的那根手指的抬起而启动。
      if (this.cylLongPressed && (target?.key === undefined || this.cylLongPressKey === undefined || target.key === this.cylLongPressKey)) {
        clearTimeout(this.cylSwallowTimer);
        this.cylSwallowTimer = setTimeout(() => { this.cylLongPressed = false; }, CYL_SWALLOW_MS);
      }
    },

    /**
     * [EN] Ends the touch in progress: its long press timer, the hold and the recovery that waits for its tap. A route change, a page or the app hiding, another
     *      bar's card and a detach all end it (the long press and the recovery stop, so no card or haptic comes from a page that left; the real tap of a lift still acts, and nobody has shown that WeChat sends it to a page that was left). The flag that swallows the lift tap of a long press that already
     *      fired stays until the lift of that long press, or the next touchstart (its own short timer ends it; a detach clears it): that lift is still the lift of that long press.
     * [CN] 结束正在进行的触摸：其长按计时器、按住计时与等待 tap 的补回。路由变化、页面或 App 隐藏、其他 TabBar 的卡片与 detached 都会结束它
     *      （长按与补回随之停止，因此已离开的页面不再有卡片或触感；抬起时真实的 tap 仍会执行，而微信是否还会把它送到已离开的页面，尚无人证实）。吞掉已触发长按的抬起 tap 的标记保留到该长按的抬起或下一次 touchstart（其自身的短计时器会结束它；detached 时清除）：那次抬起仍是该长按的抬起。
     */
    cylAbortTouch() {
      if (this.cylLongPressTimer) {
        clearTimeout(this.cylLongPressTimer);
      }
      this.cylTapRecovery.abort();
      this.cylCatcherRecovery.abort();
      // [EN] The hold ends with the touch: the lens goes back to the selected tab even when no touch end reaches this page. A detached bar takes no setData.
      // [CN] 按住随触摸结束：即使没有触摸结束事件到达此页面，透镜也交还给选中的 Tab。已 detached 的 TabBar 不再 setData。
      if (!this.cylIsDetached()) this.cylReleaseHold();
    },

    /** [EN] Whether the bar was detached (no touch, tap or recovery then). [CN] TabBar 是否已 detached（此后不再处理触摸、tap 或补回）。 */
    cylIsDetached() {
      return Boolean(this.cylLifecycle?.isDetached);
    },

    /**
     * [EN] The finger moves: the touch is no press any more, so the long press and any recovery are off.
     * [CN] 手指移动：触摸不再是按压，长按与任何补回都取消。
     */
    cylOnTouchMove(event) {
      // [EN] Any touchmove ends the recovery of a swallowed tap (a moved touch is no tap); the long press survives a move of less than CYL_MOVE_PX on both axes from where the finger began (iOS allows 10 pt), so a held finger
      //      that slides a pixel still opens the card and its lift opens no sheet. A call with no event cancels as before. [CN] 任何 touchmove 都会结束被吞掉的 tap 的补回（移动过的触摸不是点击）；长按在手指相对起点于两个方向上都移动不足 CYL_MOVE_PX
      //      时仍然有效（iOS 允许 10 pt），因此手指按住时滑动一个像素仍会打开卡片，其抬起也不会打开面板。不带事件的调用与以前一样取消。
      this.cylTapRecovery.move();
      const origin = this.cylTouchOrigin;
      const touches = event?.touches;
      let point;
      if (origin && touches?.length) {
        point = Array.prototype.find.call(touches, (touch) => touch.identifier === origin.id) || (origin.id === undefined ? touches[0] : undefined);
      }
      if (point && Math.abs(point.clientX - origin.x) < CYL_MOVE_PX && Math.abs(point.clientY - origin.y) < CYL_MOVE_PX) {
        return;
      }
      clearTimeout(this.cylLongPressTimer);
    },

    /**
     * [EN] A cancelled touch (a system gesture took it) ends no tap: it clears the long press flag too. A touch that only ends or moves
     *      keeps it, because the tap of a finished long press follows and must be swallowed.
     * [CN] 被取消的触摸（系统手势接管）不会产生 tap：同时清除长按标记。仅结束或移动的触摸保留标记，因为已完成的长按之后还会有 tap，必须吞掉。
     */
    cylOnTouchCancel() {
      clearTimeout(this.cylLongPressTimer);
      this.cylTapRecovery.cancel();
      this.cylLongPressed = false;
      this.cylReleaseHold();
    },

    /**
     * [EN] The touch ends or is cancelled: the held tab gives the lens back to the selected tab. A move keeps the hold (cylOnTouchMove).
     * [CN] 触摸结束或被取消：被按住的 Tab 把透镜交还给选中的 Tab。移动不结束按住（cylOnTouchMove）。
     */
    cylReleaseHold() {
      if (this.data.cylHeldKey) this.setData({ cylHeldKey: '' });
    },

    /**
     * [EN] The event detail of the tab or plus button `key`. [CN] Tab 或 PlusButton `key` 的事件详情。
     */
    cylDetail(key) {
      const model = this.cylModel;
      const plus = model.plusButton;
      const isPlusButton = Boolean(plus) && key === plus.key;
      const item = isPlusButton ? plus : model.items.find((candidate) => candidate.key === key);
      return item ? {
        index: cylTabOrder(model).indexOf(key),
        identifier: item.identifier,
        title: item.title,
        pageIdentifier: item.pageIdentifier,
        pageParameters: cylCopyParameters(item.pageParameters),
        context: model.context,
        isPlusButton,
      } : null;
    },

    /**
     * [EN] The event detail of a long press on More: the fields of a tab's detail, `isMore` true, no index (-1) and no identifier, the More title.
     * [CN] 长按 More 的事件详情：与 Tab 详情相同的字段，`isMore` 为 true，没有 index（-1）与 identifier，标题为 More 的标题。
     */
    cylMoreDetail() {
      const strings = this.data.strings;
      return {
        index: -1,
        identifier: '',
        title: strings?.More || 'More',
        pageIdentifier: '',
        pageParameters: null,
        context: this.cylModel.context,
        isPlusButton: false,
        isMore: true,
      };
    },

    /**
     * [EN] Records a tap; the second tap on the same key within the double tap interval emits `doubletap`.
     * [CN] 记录一次点击；在双击间隔内对同一项的第二次点击发出 `doubletap`。
     */
    cylRecordTap(key) {
      const now = Date.now();
      const last = this.cylLastTap || {};
      if (last.key === key && now - last.time <= this.cylModel.doubleTapInterval * 1000) {
        this.cylLastTap = null;
        const doubleTapDetail = this.cylDetail(key);
        setTimeout(() => this.triggerEvent('doubletap', doubleTapDetail), 0);
      } else {
        this.cylLastTap = { key, time: now };
      }
    },

    /**
     * [EN] A tap on "More" while no sheet is up: the lift of a long press on it is swallowed, a card that is open is closed, else the sheet opens.
     * [CN] 没有面板打开时点击「More」：长按它之后的抬起被吞掉，已打开的卡片被关闭，否则打开面板。
     */
    cylTapOnMore(key, event) {
      // [EN] The lift of a long press on More: no sheet, no second card. A new touch resets the flag. [CN] 长按 More 之后的抬起：不打开面板，也不再开第二张卡片。新的触摸会重置该标记。
      if (this.cylSwallowsTap(key, event)) {
        this.cylLongPressed = false;
        return;
      }
      // [EN] With a card open (the folded tabs' or a tab's) a tap on More only closes it. [CN] 卡片（折叠 Tab 的或某个 Tab 的）打开时，点击 More 只会关闭它。
      if (this.data.cylPressOpen || this.data.cylMoreOpen) {
        this.cylCloseMore();
        return;
      }
      this.cylOpenSheet();
    },

    /**
     * [EN] A tap on the bar while a card, a card choice or the sheet is up, or the lift of a long press: true when it was handled here (a pop-up closed or a
     *      lift swallowed), false when it is a tap for the bar to select. Called by `cylOnTap` after the touch recovery.
     * [CN] 卡片、卡片选择或面板打开时 TabBar 上的点击，或长按的抬起：在此处理完毕（关闭了弹出层或吞掉了抬起）时为 true，是 TabBar 要选中的点击时为 false。在触摸补回之后由 `cylOnTap` 调用。
     */
    cylHandlePopupTap(key, event) {
      // [EN] A row was chosen and the card is fading: the bar is quiet until the choice has acted, so nothing selects first. [CN] 已选择某一行且卡片正在淡出：在选择执行之前 TabBar 不响应，因此不会有别的项先被选中。
      if (this.cylCardChoice) {
        return true;
      }
      // [EN] The sheet is up and a tap reached the bar: whichever item it is (another tab, the current tab, More, the plus button) the tap only closes the sheet, by its one
      //      finishing step, and selects nothing (no `select`, `reselect`, `plustap` or `loginrequired`); a tap on More does not open it again. The order of the moves already
      //      dropped is kept; a drag that was not dropped is no move. [CN] 面板打开期间点击到达了 TabBar：无论点的是哪一项（另一个 Tab、当前 Tab、More、PlusButton），
      //      这次点击都只通过其唯一的收尾步骤关闭面板，不选中任何项（没有 `select`、`reselect`、`plustap` 或 `loginrequired`）；点击 More 不会再次打开面板。已放下的移动所得顺序保持；没有放下的拖动不算移动。
      if (this.cylOrdering().isOpen()) {
        // [EN] A swipe of the page (`cylSelectAdjacent`, `cylSwitchToAdjacentTab`) is no tap: it does nothing, as before. [CN] 页面上的滑动（`cylSelectAdjacent`、`cylSwitchToAdjacentTab`）不是点击：与以前一样不起作用。
        if (event.type === 'tap') {
          this.cylFinishSheet('dismiss');
        }
        return true;
      }
      // [EN] "More" is no tab: a tap opens the More sheet (or closes a card that is open) and selects nothing. [CN] 「More」不是 Tab：点击打开 More 面板（或关闭已打开的卡片），不选中任何项。
      if (this.cylModel?.more && key === this.cylModel.more.key) {
        this.cylTapOnMore(key, event);
        return true;
      }
      // [EN] The lift of the long press that opened the long press card: no selection, the card stays. A new touch resets the flag, so only that lift
      //      meets it. [CN] 打开长按卡片的那次长按的抬起：不选中，卡片保持。新的触摸会重置该标记，所以只有那次抬起会遇到它。
      if (this.data.cylPressOpen && this.cylSwallowsTap(key, event)) {
        this.cylLongPressed = false;
        return true;
      }
      // [EN] With a card open a tap on another item (the bar is above the veil) dismisses the card and is no selection. [CN] 卡片打开时，点击其他项（TabBar 位于遮罩之上）只会关闭卡片，不是选中。
      if (this.data.cylMoreOpen || this.data.cylPressOpen) {
        this.cylCloseMore();
        return true;
      }
      if (this.cylSwallowsTap(key, event)) {
        // [EN] The touch was a long press. [CN] 本次触摸是长按。
        this.cylLongPressed = false;
        return true;
      }
      return false;
    },

    cylOnTap(event) {
      if (this.cylIsDetached()) {
        return;
      }
      const key = event.currentTarget.dataset.key;
      // [EN] A real tap arrived: the touch needs no recovery, and the tap that follows a recovery already done is a no-op. A row of the card is no touch of the bar. [CN] 真实的 tap 到了：这次触摸无需补回；补回已完成之后才到的 tap 不再生效。卡片的行不是 TabBar 的触摸。
      if (event.type === 'tap' && !event.recovered && !event.synthetic && this.cylTapRecovery.tap(key)) {
        return;
      }
      if (this.cylHandlePopupTap(key, event)) {
        return;
      }
      if (event.type === 'tap' && this.cylModel) {
        cylNoteTap(this, key, event.synthetic);
      }
      const model = this.cylModel;
      const detail = this.cylDetail(key);
      if (!detail) {
        return;
      }
      const isPlusButton = detail.isPlusButton;
      // [EN] A tap that selects nothing still changes the page's state: a card being asked for is not opened afterwards (a selection bumps the token itself). [CN] 不选中任何项的点击同样改变页面状态：正在请求的卡片之后不再打开（选中会自己使令牌递增）。
      if (model.loginRequiredIdentifiers.includes(detail.identifier) && !this.data.loggedIn) {
        this.cylCancelCardRequest();
        this.triggerEvent('loginrequired', detail);
        return;
      }
      this.cylPlayTapAnimation(key);
      this.cylPlayTabButtonTapFeedback();
      if (isPlusButton && !model.plusButton.hasPage) {
        this.cylCancelCardRequest();
        this.triggerEvent('plustap', detail);
        return;
      }
      const currentKey = this.cylSelectedKey || cylFirstIdentifier(model);
      if (key === currentKey) {
        this.cylCancelCardRequest();
        this.triggerEvent('reselect', detail);
        return;
      }
      // [EN] The lens travels from `currentKey` on this bar and, on the other bars, from the same place (their own page may be shown next).
      // [CN] 透镜从本 TabBar 的 `currentKey` 移动；其他 TabBar（之后可能显示的页面）从同一位置移动。
      cylSelectTapped(this, model.context || '', key, this.cylLensOrigin(currentKey));
      this.triggerEvent('select', detail);
    },

    /**
     * [EN] Selects a tab tapped on another bar of the same context (see cylLiveBars), when this bar shows it.
     * [CN] 选中同一上下文中另一个 TabBar 上被点击的 Tab（见 cylLiveBars），前提是本 TabBar 显示该 Tab。
     */
    cylFollowSelection(context, key) {
      const model = this.cylModel;
      if (!model || (model.context || '') !== context || key === this.cylSelectedKey) {
        return;
      }
      if (cylTabOrder(model).includes(key)) {
        // [EN] A followed tap draws no spring-in, but its lens travels from the tapped bar's previous tab (cylLastSelection).
        // [CN] 被跟随的点击不弹入，但透镜从被点击 TabBar 的上一个 Tab 移动过来（cylLastSelection）。
        const followed = cylLastSelection.key === key && cylLastSelection.context === context && cylLastSelection.from
          && Date.now() - cylLastSelection.time < CYL_PLAYBACK_WINDOW ? cylLastSelection : null;
        this.cylSelect(key, false, followed);
      }
    },

    /**
     * [EN] The session of the tab order (docs/More-Sheet.md): the order of the bar, the order being edited while the sheet is up, the store and the one
     *      finishing step. The store is the `wx` storage under `tabOrderStorageKey`; an empty key stores nothing (cyl_order_storage.js). [CN] Tab 顺序的会话（docs/More-Sheet.md）：栏上的顺序、面板打开时正在编辑的顺序、存储与唯一的收尾步骤。
     *      存储是 `tabOrderStorageKey` 下的 `wx` 存储；空键不存储（cyl_order_storage.js）。
     */
    cylOrdering() {
      if (!this.cylOrder) {
        this.cylOrder = this.cylMakeOrder();
      }
      return this.cylOrder;
    },

    /**
     * [EN] The order session of this bar, made from the two properties as they are now (so a bar made before `attached` by an early render has them too):
     *      the `wx` storage under `tabOrderStorageKey` (an empty key stores nothing) and `moreSheetReorderingEnabled`. The report goes out as the event
     *      `reorder`. [CN] 本 TabBar 的顺序会话，按两个属性当前的值创建（因此在 `attached` 之前被较早的渲染创建时也带有它们）：
     *      `tabOrderStorageKey` 下的 `wx` 存储（空键不存储）与 `moreSheetReorderingEnabled`。报告以事件 `reorder` 发出。
     */
    cylMakeOrder() {
      this.cylOrderKey = this.data.tabOrderStorageKey;
      this.cylOrderEnabled = this.data.moreSheetReorderingEnabled !== false;
      return createOrderSession({
        key: this.cylOrderKey,
        storage: createWxOrderStorage(),
        enabled: this.cylOrderEnabled,
        locked: 1,
        // [EN] The event `reorder` (README, docs/More-Sheet.md): `detail.identifiers`, once for each finished change of the order. [CN] 事件 `reorder`（README、docs/More-Sheet.md）：`detail.identifiers`，顺序每完成一次改变就发出一次。
        onReorder: (identifiers) => {
          // [EN] This bar's own change of the order is newer than a push that waited for its sheet. [CN] 本 TabBar 自己对顺序的改动比等待面板的推送更新。
          this.cylReloadPending = false;
          // [EN] The store is written (or cleared): the other live bars of the same key follow at once, before the detached check (a reset that ran as the bar went also changed the store). [CN] 存储已写入（或已清除）：使用同一个键的其他存活 TabBar 立即跟随，先于 detached 检查（TabBar 消失时执行的还原同样改变了存储）。
          this.cylFollowOrder();
          if (!this.cylIsDetached()) {
            this.triggerEvent('reorder', { identifiers });
          }
        },
        onFinish: () => this.cylOnSheetFinished(),
      });
    },

    /**
     * [EN] Every other live bar that saves its order under the same key reads the store again: a tab page that was mounted before the change (each page has its own bar, and `show`
     *      does not reach a bar in a real custom-tab-bar) shows the new order, and its next move does not overwrite it. An empty key stores nothing, so there is nothing to follow.
     *      The read is not repeated on a route change: it would undo an order whose write failed. [CN] 使用同一个键保存顺序的其他存活 TabBar 重新读取存储：在变化之前就已挂载的 Tab 页面
     *      （每个页面有自己的 TabBar，在真实的 custom-tab-bar 中 `show` 不会传到 TabBar）显示新的顺序，其下一次移动也不会覆盖它。空键不存储，因此没有可跟随的内容。
     *      路由变化时不重复读取：那会撤销一次写入失败的顺序。
     */
    cylFollowOrder() {
      const key = this.cylOrderKey;
      if (!key) {
        return;
      }
      cylLiveBars.forEach((bar) => {
        if (bar !== this && bar.data.tabOrderStorageKey === key) {
          bar.cylReloadOrder();
        }
      });
    },

    /**
     * [EN] Whether the key or the switch changed since the tab order was set up.
     * [CN] 自 Tab 顺序建立以来键或开关是否已变。
     */
    cylOrderSessionIsStale() {
      return this.cylOrderKey !== this.data.tabOrderStorageKey || this.cylOrderEnabled !== (this.data.moreSheetReorderingEnabled !== false);
    },

    /**
     * [EN] Ends the stale tab order (a sheet that was up goes) and starts the next one; true when a render that the end of the sheet started has drawn the
     *      newest data, so the render in hand stops. [CN] 结束过期的 Tab 顺序（打开的面板随之消失）并开始下一个；若面板的结束引发的渲染已绘制最新数据则为 true，手头的渲染随之停止。
     */
    cylRestartOrderSession(model) {
      const turn = this.cylRenderTurn;
      // [EN] A reset that waits for the sheet reports the tabs of this render: the session gets them before it ends (setTabs ends the sheet, and the reset runs then). [CN] 等待面板的还原报告本次渲染的 Tab：会话在结束前先拿到它们（setTabs 会结束面板，还原随之执行）。
      if (this.cylResetPending && JSON.stringify([model.items.map((item) => item.identifier), model.visibleCount]) !== this.cylOrderSignature) {
        this.cylOrder.setTabs(model.items, model.more ? model.visibleCount : model.items.length);
      }
      this.cylOrder.finish('removed');
      // [EN] A render that the end of the sheet started (the app's handler of a report) has drawn the newest data: this one stops. [CN] 面板的结束引发了一次渲染（App 对报告的处理）：它已绘制最新的数据，本次到此为止。
      if (turn !== this.cylRenderTurn) {
        return true;
      }
      if (this.cylOrderEnabled === (this.data.moreSheetReorderingEnabled !== false) && !this.data.tabOrderStorageKey) {
        // [EN] Only the key changed, to an empty one: the session stops storing and the bar keeps the order it shows until the tabs are set again (docs/More-Sheet.md; the text stays under the old key). [CN] 只有键变了，变成了空键：会话不再存储，栏保持当前显示的顺序，直到再次设置 Tab（docs/More-Sheet.md；文本留在旧键之下）。
        this.cylOrder.stopStoring();
        this.cylOrderKey = '';
      } else {
        this.cylOrder = null;
        this.cylOrderSignature = '';
      }
      return false;
    },

    /**
     * [EN] Applies the order of the tab order session to the model, before the keys are made: the tabs keep their own data and take the order of the
     *      bar. Only with a "More" (symmetry on, a PlusButton, a layout that folds); without one nothing is read and a sheet that was up goes. The same
     *      tabs again (same identifiers and slots) refresh the data and move nothing. [CN] 在生成 key 之前，把顺序会话的顺序应用到模型：Tab 保留自己的数据，
     *      按栏上的顺序排列。只在有「More」时（打开对称、有 PlusButton、布局会折叠）；没有时不读取任何东西，打开的面板随之消失。相同的 Tab（标识与栏位相同）只刷新数据，不移动。
     */
    cylApplyOrder(model) {
      // [EN] The key or the switch changed since the session was made: a sheet that is up goes. A new key or a changed switch gets a new session that reads its own order
      //      (a switch that is off shows the app's order); when only the key became empty, the bar keeps the order it shows (below).
      //      [CN] 自会话创建以来键或开关已变：打开的面板随之消失。新的键或改变的开关由新的会话读取自己的顺序（关闭的开关显示 App 的顺序）；只有键变成空键时，栏保持当前显示的顺序（见下）。
      if (this.cylOrder && this.cylOrderSessionIsStale() && this.cylRestartOrderSession(model)) {
        return;
      }
      const session = this.cylOrdering();
      if (!model.more) {
        // [EN] No tab folds: nothing is read and no sheet can come, but the session still gets the current tabs (instead of only ending a sheet that was up: setTabs ends it too), so a reset reports the
        //      tabs the bar has now, also one that waited for a sheet. [CN] 没有 Tab 折叠：不读取任何东西，也不会有面板，但会话仍拿到当前的 Tab（而不是只结束打开的面板：setTabs 同样会结束它），因此还原报告的是栏现在的 Tab，等待面板的还原也是如此。
        this.cylOrderSignature = '';
        this.cylOrderConfiguration = null;
        model.items = session.setTabs(model.items, model.items.length);
        return;
      }
      const signature = JSON.stringify([model.items.map((item) => item.identifier), model.visibleCount]);
      // [EN] The app set the tabs again (a new configuration) or the tabs changed: a sheet that was up goes, whatever the order. Any other render (a badge, a selection) only refreshes. [CN] App 再次设置了 Tab（新的配置）或 Tab 变了：打开的面板随之消失，无论顺序如何。其他渲染（角标、选中）只刷新数据。
      const configuration = this.data.configuration;
      const same = signature === this.cylOrderSignature && configuration === this.cylOrderConfiguration;
      this.cylOrderSignature = signature;
      this.cylOrderConfiguration = configuration;
      model.items = same ? session.refresh(model.items) : session.setTabs(model.items, model.visibleCount);
    },

    /** [EN] The texts of the sheet: the localization table, else the English of docs/More-Sheet.md. [CN] 面板的文字：本地化表，否则为 docs/More-Sheet.md 的英文。 */
    cylSheetStrings() {
      const strings = this.data.strings || {};
      return {
        More: strings.More || 'More',
        Done: strings.Done || 'Done',
        Expand: strings.ExpandSheet || 'Expand',
        Collapse: strings.CollapseSheet || 'Collapse',
        MoveUp: strings.MoveUp || 'Move up',
        MoveDown: strings.MoveDown || 'Move down',
        Restore: strings.RestoreOrder || 'Restore order',
        Pinned: strings.Pinned || 'Pinned',
        Divider: strings.NotInTheBar || 'Not in the bar',
        Explainer: strings.MoreSheetExplainer || 'Drag the handles to change the order. Rows above the line take the bar\'s slots.',
      };
    },

    /**
     * [EN] What the sheet draws: the tabs in the order being edited, each as a row of the card (its image, title, dot, spoken label and whether it is the selected tab) with the tab's key
     *      as its identifier, the slots, whether it drags and whether Restore shows. [CN] 面板绘制的内容：按正在编辑的顺序排列的 Tab，每个为卡片的一行（图片、标题、圆点、朗读标签与是否为选中的 Tab），
     *      以 Tab 的 key 作为标识；以及栏位数、是否可拖动、是否显示「还原」。
     */
    cylSheetData() {
      const session = this.cylOrdering();
      return {
        cylSheetItems: session.listTabs().map((item) => {
          const row = this.cylMoreRow(item, this.cylSelectedKey);
          return { identifier: item.key, title: row.title, image: row.image, showsDot: row.showsUnreadDot, accessibilityLabel: row.accessibilityLabel, selected: row.checked };
        }),
        cylSheetSlots: session.slotCount(),
        cylSheetReorderable: session.reorderable(),
        cylSheetCanRestore: session.canRestore(),
        // [EN] The user's text size at the moment of the call: the sheet grows its texts and rows with it. [CN] 调用时用户的文字大小：面板的文字与行高随之增长。
        cylSheetFontScale: cylFontScale(),
      };
    },

    /**
     * [EN] A tap on "More": the sheet opens, once. Nothing is selected and no event is sent; a second request while it is up, and a request while a
     *      card is up or a choice settles, do nothing. [CN] 点击「More」：面板打开，只一次。不选中任何项，不发出任何事件；面板打开期间的第二次请求，以及卡片打开或选择尚未完成时的请求，
     *      都不起作用。
     */
    cylOpenSheet() {
      const model = this.cylModel;
      if (!model?.more || this.data.tabBarHidden) {
        return;
      }
      // [EN] A card being asked for is no more. [CN] 正在请求的卡片到此为止。
      this.cylCancelCardRequest();
      const blocked = Boolean(this.data.cylMoreOpen || this.data.cylPressOpen || this.cylCardChoice);
      if (!this.cylOrdering().open({ blocked })) {
        return;
      }
      this.cylReloadPending = false;
      // [EN] "More" looks selected while the sheet is up, though nothing is selected. [CN] 面板打开期间「More」呈选中外观，尽管没有选中任何项。
      this.cylWriteData({ cylSheetOpen: true, ...this.cylSheetData(), ...this.cylChangedData(this.cylBarData(model, this.cylSelectedKey, true, true)) });
      // [EN] A plain list says why in a debug build (the switch is off in the source). [CN] 调试构建中，普通列表会说明原因（源码中的开关为关闭）。
      if (CYL_MORE_SHEET_DEBUG.log) {
        const message = cylMoreSheetPlainMessage(this.cylOrdering().plainReason());
        if (message) {
          console.log(message);
        }
      }
    },

    /**
     * [EN] The one finishing step of the sheet, whatever way it ends (Done, the veil, a chosen row, removal): the order of the sheet applies to the bar
     *      now that the sheet is gone. It runs once; a second way out finds nothing. [CN] 面板唯一的收尾步骤，无论以何种方式结束（完成、遮罩、选择某一行、移除）：面板已消失，
     *      其顺序此时应用到栏上。只执行一次；第二种结束方式什么也找不到。
     */
    cylFinishSheet(route) {
      if (!this.cylOrder || !this.cylOrdering().isOpen()) {
        return false;
      }
      this.cylOrdering().finish(route);
      // [EN] The order another bar saved while this sheet was up is read now (a move made in this sheet reported first and cleared the request). [CN] 此面板打开期间其他 TabBar 保存的顺序此刻读取（在此面板中所做的移动先报告并清除了该请求）。
      if (this.cylReloadPending) {
        this.cylReloadPending = false;
        this.cylOrderSignature = '';
      }
      if (!this.cylIsDetached()) {
        this.cylRender();
      }
      return true;
    },

    /** [EN] The session's finishing step ran (also for tabs set again): the sheet is drawn away. [CN] 会话的收尾步骤已执行（Tab 被再次设置时同样如此）：面板不再绘制。 */
    cylOnSheetFinished() {
      // [EN] A reset asked for while the sheet was up happens now that it is gone, also when the bar goes with it: the saved order is cleared as promised (a detached bar reports nothing). [CN] 面板打开期间请求的还原，在面板消失后的此刻执行，TabBar 随之消失时同样如此：保存的顺序按承诺被清除（已 detached 的 TabBar 不报告）。
      if (this.cylResetPending) {
        this.cylResetPending = false;
        if (!this.cylOrdering().reset()) {
          this.cylFollowOrder();
        }
      }
      if (this.cylIsDetached() || !this.data.cylSheetOpen) {
        return;
      }
      const model = this.cylModel;
      const look = model ? this.cylChangedData(this.cylBarData(model, this.cylSelectedKey, Boolean(this.data.cylMoreOpen || this.cylMoreLookHeld), Boolean(this.data.cylMoreOpen))) : {};
      this.cylWriteData({ cylSheetOpen: false, cylSheetItems: [], ...look });
    },

    /** [EN] `close` of the sheet: Done, the veil or a chosen row. [CN] 面板的 `close`：完成、遮罩或选择某一行。 */
    cylOnSheetClose(event) {
      this.cylFinishSheet(event.detail?.route || 'dismiss');
    },

    /**
     * [EN] `choose` of the sheet (after its `close`): the tab is selected by the path of a folded tab, now that the sheet is gone: the login check, the
     *      `select` event (a custom action is the app's answer to it). The current tab's row only dismisses (docs/More-Sheet.md, S13). [CN] 面板的 `choose`（在其 `close` 之后）：
     *      面板已消失，按折叠 Tab 的路径选中该 Tab：登录检查、`select` 事件（自定义动作是 App 对该事件的响应）。当前 Tab 的行只关闭面板（docs/More-Sheet.md，S13）。
     */
    cylOnSheetChoose(event) {
      const key = event.detail?.identifier;
      const model = this.cylModel;
      if (!model || !key || !cylTabOrder(model).includes(key) || key === this.cylSelectedKey) {
        return;
      }
      this.cylLongPressed = false;
      this.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key } } });
    },

    /** [EN] `reorder` of the sheet: a drop of row `from` on row `to`. [CN] 面板的 `reorder`：把 `from` 行放到 `to` 行。 */
    cylOnSheetReorder(event) {
      const detail = event.detail || {};
      if (this.cylOrdering().moveRow(detail.from, detail.to)) {
        this.cylWriteData(this.cylChangedData(this.cylSheetData()));
      }
    },

    /**
     * [EN] `resetTabOrder()` (through `selectComponent`): clears the saved order and shows the app's own. Reports once (the event `reorder`) and only when a
     *      saved order existed or the bar showed another order; returns whether it reported. With the sheet up it waits until the sheet is gone and returns
     *      false now. It clears the saved text also when reordering is off (it reports when a saved order existed) or the tabs have no explicit identifiers (nothing is reported then).
     * [CN] `resetTabOrder()`（经 `selectComponent`）：清除保存的顺序并显示 App 自己的顺序。只在存在已保存的顺序或栏上显示着另一种顺序时报告一次（事件 `reorder`），
     *      返回是否报告。面板打开时等到面板消失后再执行，此刻返回 false。关闭排序时同样会清除保存的文本（存在已保存的顺序时报告），Tab 没有显式标识时也会清除（此时不报告）。
     */
    resetTabOrder() {
      if (this.cylIsDetached()) {
        return false;
      }
      if (this.cylOrdering().isOpen()) {
        this.cylResetPending = true;
        return false;
      }
      const reported = this.cylOrdering().reset();
      // [EN] A reset that reported nothing still tells the other bars: a tab without an identifier clears the text there too. [CN] 没有报告的还原同样通知其他 TabBar：没有标识的 Tab 也会清除那里的文本。
      if (!reported) {
        this.cylFollowOrder();
      }
      this.cylRender();
      return reported;
    },

    /**
     * [EN] The saved order is read again for a page that shows its bar again (each page has its own bar, and another one may have saved since): with a key and no
     *      sheet up. An empty key keeps the bar's own order. [CN] 重新显示 TabBar 的页面再读取一次保存的顺序（每个页面有自己的 TabBar，别的 TabBar 可能已保存过）：
     *      有键且没有打开的面板时。空键保持栏自己的顺序。
     */
    cylReloadOrder() {
      if (!this.cylModel?.more || !this.data.tabOrderStorageKey) {
        return;
      }
      // [EN] A push that meets an open sheet is made up when the sheet closes (cylFinishSheet), unless the user moves a row in it first (that move wins). [CN] 遇到打开的面板时，推送在面板关闭时补上（cylFinishSheet），除非用户先在面板中移动了某一行（该移动优先）。
      if (this.cylOrdering().isOpen()) {
        this.cylReloadPending = true;
        return;
      }
      this.cylOrderSignature = '';
      this.cylRender();
    },

    /** [EN] `restore` of the sheet: the app's own order. [CN] 面板的 `restore`：App 自己的顺序。 */
    cylOnSheetRestore() {
      // [EN] A plain list has no Restore: a stray event of one does not clear the saved order (only resetTabOrder() does). [CN] 普通列表没有「还原」：它的零散事件不会清除保存的顺序（只有 resetTabOrder() 会）。
      if (!this.cylOrdering().isOpen() || !this.cylOrdering().reorderable()) {
        return;
      }
      this.cylOrdering().reset();
      this.cylWriteData(this.cylChangedData(this.cylSheetData()));
    },

    /**
     * [EN] The card of the folded tabs (cyl-tab-card), opened by a long press on "More" (docs/Tab-Card.md, Behavior), closed by a tap on "More", on the veil,
     *      by a choice, by a tap on any other item, when the bar hides, on a resize and when the page goes away. Choosing a row is a tap on that tab: the same events
     *      (`select`, `reselect`, `loginrequired`), so the app switches to it as it does for a shown tab. A tap on "More" opens the More sheet instead.
     * [CN] 折叠 Tab 的卡片（cyl-tab-card）：长按「More」打开（docs/Tab-Card.md，Behavior），点击「More」、点击遮罩、选择某一行、点击其他项、TabBar 隐藏、尺寸变化、页面离开时关闭。
     *      选择某一行等同于点击该 Tab：触发相同的事件（`select`、`reselect`、`loginrequired`），App 像切换显示的 Tab 一样切换到它。点击「More」打开的是 More 面板。
     */
    cylToggleMore() {
      if (this.data.cylMoreOpen) {
        this.cylCloseMore();
        return;
      }
      if (!this.cylModel?.more || this.cylMeasuring) {
        return;
      }
      // [EN] The newest request wins: whatever was being measured is cancelled. [CN] 最新的请求优先：正在测量的请求被取消。
      this.cylCancelCardRequest();
      this.cylMeasuring = true;
      const token = this.cylCardToken;
      const slotsAtAsk = cylSlotsSignature(this.cylModel);
      const rowsAtAsk = cylMoreRowsSignature(this.cylModel);
      // [EN] A query that is never answered (a page being torn down) must not lock "More" for good. [CN] 一直得不到应答的查询（页面正在销毁）不能让「More」永久锁住。
      const unlock = setTimeout(() => { this.cylMeasuring = false; }, 1000);
      this.cylMeasureMore((placement) => {
        clearTimeout(unlock);
        // [EN] A close, a selection, a hide, a resize, a newer request or a detach cancelled it while the frame was measured. [CN] 测量期间的关闭、选中、隐藏、尺寸变化、更新的请求或 detached 已将其取消。
        if (token !== this.cylCardToken) {
          return;
        }
        this.cylMeasuring = false;
        // [EN] The tabs or the plus button changed while the frame was measured: the frame is stale, no card. [CN] 测量期间 Tab 或 PlusButton 已变化：frame 已过期，不打开卡片。
        const stillFits = () => Boolean(this.cylModel?.more && !this.data.tabBarHidden && cylSlotsSignature(this.cylModel) === slotsAtAsk
          && cylMoreRowsSignature(this.cylModel) === rowsAtAsk && this.cylCardFits(placement, this.data.cylMoreRows.length));
        if (stillFits()) {
          // [EN] Taking the card over from another bar ends its sheet, which may push an order into this bar: close first, then check again. [CN] 从其他 TabBar 接管卡片会结束它的面板，那可能把顺序推送到本 TabBar：先关闭，再检查一次。
          this.cylCloseOtherCards();
          if (!stillFits()) {
            return;
          }
          this.cylCardSlots = slotsAtAsk;
          this.cylMoreRowsSignature = rowsAtAsk;
          this.cylSetMoreOpen(true, placement);
          this.cylCardHaptic();
        }
      });
    },

    /**
     * [EN] Measures what the card is placed from: the More slot's frame, the window with its safe area and the bar's direction.
     * [CN] 测量卡片定位所依据的数据：More 槽位的 frame、窗口及其安全区，以及 TabBar 的方向。
     */
    cylMeasureMore(done) {
      const query = this.createSelectorQuery();
      query.select('.cyl-more-slot').boundingClientRect();
      query.select('.cyl-tab-bar').fields({ computedStyle: ['direction'] });
      query.exec((result) => {
        const rect = result?.[0];
        if (!rect) {
          this.cylMeasuring = false;
          return;
        }
        const metrics = cylWindowMetrics();
        if (!metrics) {
          done(null);
          return;
        }
        done({
          cylCardAnchor: { x: rect.left, y: rect.top, width: rect.width, height: rect.height },
          cylCardMetrics: metrics,
          cylCardRtl: Boolean(result[1]) && result[1].direction === 'rtl',
        });
      });
    },

    /**
     * [EN] Opens or closes the card and redraws "More" with it (it looks selected while the card is open).
     * [CN] 打开或关闭卡片，并同时重绘「More」（卡片打开时它呈选中外观）。
     */
    cylSetMoreOpen(open, extra) {
      const model = this.cylModel;
      // [EN] More keeps its open look while its card fades out (for a choice and for a close alike) until the card reports `closed`
      //      (`cylReleaseMoreLook`), so the old tab does not come back for the fade. [CN] 卡片淡出期间（选择与关闭都一样）More 保持打开时的外观，直到卡片报告 `closed`（`cylReleaseMoreLook`），因此淡出期间旧 Tab 不会回来。
      if (open) {
        this.cylMoreLookHeld = false;
      } else if (this.data.cylMoreOpen) {
        this.cylMoreLookHeld = true;
      }
      const slots = model && this.cylRendered && this.data.cylSlots?.length
        ? this.cylChangedData(this.cylBarData(model, this.cylSelectedKey, open || Boolean(this.cylMoreLookHeld), open)) : {};
      this.cylWriteData({ cylMoreOpen: open, ...(open ? { cylPressOpen: false, cylCardSource: 'more', cylCardRows: slots.cylMoreRows || this.data.cylMoreRows } : {}), ...extra, ...slots });
    },

    /**
     * [EN] Closes whichever card is open: the card of "More" or the long press card (the veil, a choice, a second long press, the page going away,
     *      a resize and a hidden bar all end here).
     * [CN] 关闭当前打开的卡片，无论是「More」的卡片还是长按卡片（遮罩、选择、再次长按、页面离开、尺寸变化、TabBar 隐藏都归结到这里）。
     */
    cylCloseMore() {
      // [EN] A card still being measured is cancelled with it. [CN] 仍在测量的卡片随之取消。
      this.cylCancelCardRequest();
      // [EN] The touch on the catcher belongs to the card that closes: it and its recovery end, so a late lift cannot close the next card. [CN] 拦截层上的触摸属于正在关闭的卡片：该触摸及其补回随之结束，迟到的抬起不能关闭下一张卡片。
      if (this.cylCatcherRecovery) {
        this.cylCatcherRecovery.abort();
      }
      if (this.data.cylMoreOpen) {
        this.cylSetMoreOpen(false);
      }
      if (this.data.cylPressOpen) {
        this.cylWriteData({ cylPressOpen: false });
      }
      // [EN] Every route that removes a card (the app hiding, a route change, a resize, a hidden bar) removes the sheet too, by its one finishing step. [CN] 所有移除卡片的途径（App 隐藏、路由变化、尺寸变化、TabBar 隐藏）同样移除面板，走它唯一的收尾步骤。
      this.cylFinishSheet('removed');
    },

    /**
     * [EN] Cancels the card being asked for: one token for More and the long press card, bumped by every close, selection and new request;
     *      the answer of a measurement carries the token it was asked with and is dropped when it no longer matches.
     * [CN] 取消正在请求的卡片：More 与长按卡片共用一个令牌，每次关闭、选中与新请求都会使其递增；测量的应答带着请求时的令牌，不再匹配时被丢弃。
     */
    cylCancelCardRequest() {
      this.cylCardToken = (this.cylCardToken || 0) + 1;
      this.cylMeasuring = false;
    },

    /**
     * [EN] Closes the card of every other bar: a page left behind may still hold an open one (see `show`), and two cards never show together.
     * [CN] 关闭其他所有 TabBar 的卡片：被留下的页面可能仍保留着打开的卡片（见 `show`），而两张卡片不会同时显示。
     */
    cylCloseOtherCards() {
      cylLiveBars.forEach((bar) => {
        if (bar !== this) {
          bar.cylAbortTouch();
          bar.cylCloseMore();
        }
      });
    },

    /**
     * [EN] The long press of the tab or plus button `key` (after its `longpress` event): its `longPressItems` of the configuration (docs/Tab-Card.md)
     *      become the card on that control. A tab or plus button without rows, a card already open, or a bar that hides does nothing more.
     * [CN] Tab 或 PlusButton `key` 的长按（在其 `longpress` 事件之后）：配置中它的 `longPressItems`（docs/Tab-Card.md）成为该控件上的卡片。没有行的
     *      Tab 或 PlusButton、卡片已打开、TabBar 隐藏时不再做其他事。
     */
    cylOpenPressCard(key, detail) {
      const model = this.cylModel;
      const plus = model?.plusButton;
      const item = model && (plus && key === plus.key ? plus : model.items.find((candidate) => candidate.key === key));
      const list = item?.longPressItems;
      if (!list?.length || !detail || this.data.cylMoreOpen || this.data.cylPressOpen || this.cylCardChoice) {
        return;
      }
      const rows = list.map((entry, index) => ({
        key: `press-${index}`,
        identifier: entry.identifier,
        title: entry.title,
        image: entry.image,
        kind: entry.kind,
        enabled: entry.enabled,
        checked: false,
        showsUnreadDot: entry.showsUnreadDot,
        accessibilityLabel: entry.title,
        accessibilityIdentifier: entry.identifier,
      }));
      // [EN] The newest request wins: whatever was being measured is cancelled. [CN] 最新的请求优先：正在测量的请求被取消。
      this.cylCancelCardRequest();
      const token = this.cylCardToken;
      const slotsAtAsk = cylSlotsSignature(model);
      const rowsAtAsk = JSON.stringify(list);
      this.cylMeasureControl(key, (placement) => {
        // [EN] The page may have gone, the bar hidden, the selection changed, another card opened, or the tabs, the plus button or this tab's rows
        //      changed while the frame was measured. [CN] 测量期间页面可能已离开、TabBar 可能已隐藏、选中项可能已变化、其他卡片已打开，或 Tab、PlusButton、本 Tab 的行已变化。
        if (!placement || token !== this.cylCardToken || this.data.cylMoreOpen || this.data.tabBarHidden || !this.cylModel
          || cylSlotsSignature(this.cylModel) !== slotsAtAsk || this.cylPressedRows(this.cylModel, key) !== rowsAtAsk
          || !this.cylCardFits(placement, rows.length)) {
          return;
        }
        // [EN] Taking the card over from another bar ends its sheet, which may push an order into this bar: close first, then check again. [CN] 从其他 TabBar 接管卡片会结束它的面板，那可能把顺序推送到本 TabBar：先关闭，再检查一次。
        this.cylCloseOtherCards();
        if (cylSlotsSignature(this.cylModel) !== slotsAtAsk || this.cylPressedRows(this.cylModel, key) !== rowsAtAsk) {
          return;
        }
        this.cylPressControl = { ...detail, pageParameters: cylCopyParameters(detail.pageParameters) };
        this.cylPressKey = key;
        this.cylPressSignature = rowsAtAsk;
        this.cylCardSlots = slotsAtAsk;
        this.cylWriteData({ cylPressOpen: true, cylPressRows: rows, cylCardSource: 'press', cylCardRows: rows, ...placement });
        this.cylCardHaptic();
      });
    },

    /**
     * [EN] Whether a card of `rowCount` rows has room above the measured control (the same `cardLayout` the card places itself with): a card that
     *      cannot show opens nothing, changes no state and gives no haptic.
     * [CN] `rowCount` 行的卡片在被测控件上方是否有空间（与卡片自身定位用的 `cardLayout` 相同）：不能显示的卡片什么都不打开、不改变状态、也没有触感。
     */
    cylCardFits(placement, rowCount) {
      const anchor = placement?.cylCardAnchor;
      const metrics = placement?.cylCardMetrics;
      if (!anchor || !metrics || !rowCount) {
        return false;
      }
      const layout = cardLayout({ ...metrics, controlRect: anchor, rows: rowCount, rtl: placement.cylCardRtl });
      return Boolean(layout?.hasRoom);
    },

    /**
     * [EN] The haptic on open, one gate for More and the long press card: only when the app turned the library's tab haptics on, and with that
     *      style. [CN] 打开时的触感，More 与长按卡片共用一道关卡：只有 App 打开了库的 Tab 触感时才有，且使用该样式。
     */
    cylCardHaptic() {
      const model = this.cylModel;
      if (model?.tapHapticStyle && typeof wx.vibrateShort === 'function') {
        wx.vibrateShort({ type: model.tapHapticStyle });
      }
    },

    /**
     * [EN] Measures what a card on the tab or plus button `key` is placed from: its frame, the window with its safe area and the bar's direction.
     * [CN] 测量 Tab 或 PlusButton `key` 上的卡片定位所依据的数据：其 frame、窗口及其安全区，以及 TabBar 的方向。
     */
    cylMeasureControl(key, done) {
      const plus = this.cylModel?.plusButton;
      const isPlusButton = Boolean(plus) && key === plus.key;
      const query = this.createSelectorQuery();
      if (isPlusButton) {
        query.select('.cyl-plus-button').boundingClientRect();
      } else {
        query.selectAll('.cyl-tab').fields({ dataset: true, rect: true, size: true });
      }
      query.select('.cyl-tab-bar').fields({ computedStyle: ['direction'] });
      query.exec((result) => {
        const first = result?.[0];
        let rect = null;
        if (isPlusButton) {
          rect = first;
        } else if (Array.isArray(first)) {
          rect = first.find((slot) => slot?.dataset?.key === key);
        }
        const metrics = rect ? cylWindowMetrics() : null;
        if (!rect || !metrics) {
          done(null);
          return;
        }
        done({
          cylCardAnchor: { x: rect.left, y: rect.top, width: rect.width, height: rect.height },
          cylCardMetrics: metrics,
          cylCardRtl: Boolean(result[1]) && result[1].direction === 'rtl',
        });
      });
    },

    /**
     * [EN] A row of the card was chosen (`choose` of cyl-tab-card): it is a tap on that tab once the card is closed. A row has no touchstart of
     *      its own: a long press on a shown tab that ended without a tap (the finger slid off) left its flag set, and it would swallow this tap.
     * [CN] 选择了卡片中的一行（cyl-tab-card 的 `choose`）：卡片关闭后即等同于点击该 Tab。行没有自己的 touchstart：在显示的 Tab 上的一次长按若没有以
     *      tap 结束（手指滑出），会留下标记，并吞掉这次点击。
     */
    cylOnCardChoose(event) {
      const key = event.detail.key;
      // [EN] Only a row of the open card's own list: a shown tab, a key of the other card or a stale key goes nowhere (a card that is closing is no open card, so a choice is made once). [CN] 只能是打开的卡片自己列表中的行：显示的 Tab、另一张卡片的 key 或过期的 key 都不会生效（正在关闭的卡片不算打开，因此一次选择只做一次）。
      let action = null;
      if (this.data.cylPressOpen) {
        // [EN] A row of the long press card is no tab: `longpressitem` once the card is gone. [CN] 长按卡片的行不是 Tab：卡片消失后报告 `longpressitem`。
        const row = this.data.cylPressRows.find((candidate) => candidate.key === key);
        const pressed = this.cylPressControl;
        if (!row?.enabled || !pressed) {
          return;
        }
        this.cylPressControl = null;
        const detail = { ...pressed, itemIdentifier: row.identifier };
        action = () => this.triggerEvent('longpressitem', detail);
      } else if (this.data.cylMoreOpen && this.data.cylMoreRows.some((candidate) => candidate.key === key)) {
        // [EN] A row of More is a tap on that tab, once the card is gone. [CN] More 的行等同于点击该 Tab，在卡片消失之后。
        action = () => this.cylOnTap({ type: 'tap', synthetic: true, currentTarget: { dataset: { key } } });
      } else {
        return;
      }
      // [EN] A row has no touchstart of its own: a long press that ended without a tap left its flag set, and it would swallow this tap. [CN] 行没有自己的 touchstart：没有以 tap 结束的长按会留下标记，并吞掉这次点击。
      this.cylLongPressed = false;
      this.cylCardChoice = action;
      this.cylCloseMore();
    },

    /**
     * [EN] The card is gone (`closed` of cyl-tab-card): the chosen row acts now, once. A route change, a hide or a resize in the middle of the
     *      fade close the card again and leave the choice alone; a detach acts on it at once, because the card goes with the bar.
     * [CN] 卡片已消失（cyl-tab-card 的 `closed`）：被选择的行此时执行，且只执行一次。淡出中途的路由变化、隐藏或尺寸变化只会再次关闭卡片，不会动这次选择；
     *      detached 时立即执行，因为卡片随 TabBar 一起消失。
     */
    cylOnCardClosed() {
      this.cylReleaseCatcher();
      this.cylReleaseMoreLook();
      this.cylFlushChoice();
    },

    /**
     * [EN] The card is gone: More gives its open look back, once, before a chosen row acts (the choice then selects its tab, or, ending in
     *      `loginrequired`, leaves the old tab selected).
     * [CN] 卡片已消失：More 交还其打开时的外观，只一次，在选中的行执行之前（该选择随后选中其 Tab；若以 `loginrequired` 结束，则保持旧 Tab 选中）。
     */
    cylReleaseMoreLook() {
      if (!this.cylMoreLookHeld) {
        return;
      }
      this.cylMoreLookHeld = false;
      const model = this.cylModel;
      if (model && this.cylRendered && this.data.cylSlots?.length) {
        this.cylWriteData(this.cylChangedData(this.cylBarData(model, this.cylSelectedKey, this.data.cylMoreOpen)));
      }
    },

    /**
     * [EN] The catcher follows the card: up when a card opens, kept up while it fades (a tap in the fade must not reach the bar), and taken
     *      down by 'closed', or by a backstop a little after the fade when no card is mounted to say so (no room).
     * [CN] 捕获层跟随卡片：卡片打开时出现，淡出期间保持（淡出中的点击不得到达 TabBar），在 closed 时撤下；若没有已挂载的卡片可报告（无空间），则由略晚于淡出的保底计时撤下。
     */
    cylCatchPatch(patch) {
      if (!('cylMoreOpen' in patch) && !('cylPressOpen' in patch)) {
        return {};
      }
      const wasOpen = Boolean(this.data.cylMoreOpen || this.data.cylPressOpen);
      const isOpen = Boolean((patch.cylMoreOpen === undefined ? this.data.cylMoreOpen : patch.cylMoreOpen)
        || (patch.cylPressOpen === undefined ? this.data.cylPressOpen : patch.cylPressOpen));
      if (isOpen) {
        clearTimeout(this.cylCatcherTimer);
        this.cylCatcherTimer = null;
        return { cylCatching: true };
      }
      if (wasOpen && !this.cylCatcherTimer) {
        this.cylCatcherTimer = setTimeout(() => {
          this.cylCatcherTimer = null;
          this.cylReleaseCatcher();
        }, CARD_CLOSE_MS + 100);
      }
      return {};
    },

    cylReleaseCatcher() {
      clearTimeout(this.cylCatcherTimer);
      this.cylCatcherTimer = null;
      if (this.data.cylCatching && !this.data.cylMoreOpen && !this.data.cylPressOpen) {
        this.cylWriteData({ cylCatching: false });
      }
    },

    /**
     * [EN] A tap on the catcher, or the recovered tap of a hold on it, closes the card and goes no further (no event). A real tap that comes after a recovery does nothing.
     * [CN] 点击捕获层，或在其上按住后补回的 tap，关闭卡片，不再继续（不触发任何事件）。补回之后才到的真实 tap 什么也不做。
     */
    cylOnCatcherTap(event) {
      if (event?.type === 'tap' && !event.recovered && this.cylCatcherRecovery.tap('catcher')) {
        return;
      }
      this.cylCloseMore();
    },

    /** [EN] A touch begins on the catcher; it stops there. [CN] 触摸在捕获层上开始；到此为止。 */
    cylOnCatcherTouchStart(event) {
      if (!this.cylIsDetached()) {
        this.cylCatcherRecovery.begin('catcher', touchId(event));
      }
    },

    /** [EN] The touch on the catcher ends. [CN] 捕获层上的触摸结束。 */
    cylOnCatcherTouchEnd(event) {
      if (!this.cylIsDetached()) {
        this.cylCatcherRecovery.end('catcher', touchId(event));
      }
    },

    /** [EN] The finger moves on the catcher: a swipe, no hold. [CN] 手指在捕获层上移动：滑动，不是按住。 */
    cylOnCatcherTouchMove() {
      this.cylCatcherRecovery.move();
    },

    /** [EN] The system cancelled the touch on the catcher. [CN] 系统取消了捕获层上的触摸。 */
    cylOnCatcherTouchCancel() {
      this.cylCatcherRecovery.cancel();
    },

    /** [EN] Catches a touch and does nothing. [CN] 截住一次触摸，不做任何事。 */
    cylNoop() {},

    cylFlushChoice() {
      const action = this.cylCardChoice;
      this.cylCardChoice = null;
      if (action) {
        action();
      }
    },

    /**
     * [EN] Plays CYLTabBarControllerTabButtonTapAnimation on the tapped item.
     * [CN] 在被点击的项上播放 CYLTabBarControllerTabButtonTapAnimation。
     */
    cylPlayTapAnimation(key) {
      const model = this.cylModel;
      if (!model || cylIsFolded(model, key)) {
        return;
      }
      const item = model.items.find((candidate) => candidate.key === key);
      // [EN] A tab's own animation wins (viewController.cyl_tabButtonAnimation). [CN] Tab 自己的动画优先。
      const name = item?.tapAnimation || model.tapAnimation;
      if (!name || name === 'none') {
        return;
      }
      clearTimeout(this.cylAnimationTimer);
      const fireworks = model.playsFireworks && !item?.tapAnimation ? this.cylTabBarFireworks(key) : null;
      this.setData({ cylAnimatingIdentifier: '', cylFireworks: null }, () => {
        // [EN] The bar may have detached before the callback: no write and no timer then. [CN] 回调之前 TabBar 可能已 detached：此时不写数据，也不建定时器。
        if (this.cylIsDetached()) {
          return;
        }
        this.setData({ cylAnimatingIdentifier: key, cylAnimatingName: name, cylFireworks: fireworks });
        this.cylAnimationTimer = setTimeout(() => this.setData({ cylAnimatingIdentifier: '', cylFireworks: null }),
          model.animationDuration + (fireworks ? 900 : 100));
        // [EN] The timer is a resource of its own: cleared when the bar detaches (the keyed callback is replaced per timer).
        // [CN] 定时器是独立的资源：TabBar detached 时清除（每个定时器替换同 key 的回调）。
        if (this.cylLifecycle && !this.cylLifecycle.isDetached) {
          this.cylLifecycle.registry.addDeallocCallback((bar) => clearTimeout(bar.cylAnimationTimer), { key: 'cyl.core.animationTimer' });
        }
      });
    },

    /**
     * [EN] Plays the tap animation once on the selected tab (the Home row plays a new animation this way).
     * [CN] 在选中的 Tab 上播放一次点击动画（首页行以此展示新的动画）。
     */
    cylPlaySelectedTapAnimation() {
      const model = this.cylModel;
      const key = this.cylSelectedKey || (model?.items[0] ? model.items[0].key : '');
      this.cylPlayTapAnimation(key);
    },

    /**
     * [EN] The fireworks of CYLTabButtonAnimation (playsFireworks): 10 particles in the icon's selected color (or the
     *      fireworks image) that gather on the icon after the animation, then burst out.
     * [CN] CYLTabButtonAnimation 的烟花（playsFireworks）：10 个使用图标选中颜色（或烟花图片）的粒子，动画后聚到图标上，然后散开。
     */
    cylTabBarFireworks(key) {
      const model = this.cylModel;
      const plus = model.plusButton;
      const item = plus && key === plus.key ? plus : model.items.find((candidate) => candidate.key === key);
      const color = (item && (item.selectedIconTint || item.selectedTitleColor)) || '#FF9500';
      const delay = model.animationDuration;
      const background = model.fireworksImage ? '' : ` background-color: ${color};`;
      return {
        key,
        image: model.fireworksImage,
        particles: Array.from({ length: 10 }, (unused, index) => {
          const angle = (index / 10) * Math.PI * 2;
          const dx = Math.round(Math.cos(angle) * 26);
          const dy = Math.round(Math.sin(angle) * 26);
          return { index, style: `--cyl-dx: ${dx}px; --cyl-dy: ${dy}px; animation-delay: ${delay}ms;${background}` };
        }),
      };
    },

    /**
     * [EN] cylPlayTabButtonTapFeedback: the tap sound (CYLTabBarControllerTabButtonTapSoundURL) and the haptic
     *      (CYLTabBarControllerTabButtonTapHapticStyle; a phone vibrates, DevTools does not).
     * [CN] cylPlayTabButtonTapFeedback：点击声音（CYLTabBarControllerTabButtonTapSoundURL）与触感
     *      （CYLTabBarControllerTabButtonTapHapticStyle；真机振动，开发者工具不振动）。
     */
    cylPlayTabButtonTapFeedback() {
      const model = this.cylModel;
      if (!model) {
        return;
      }
      if (model.tapHapticStyle && typeof wx.vibrateShort === 'function') {
        wx.vibrateShort({ type: model.tapHapticStyle });
      }
      if (model.tapSoundURL && typeof wx.createInnerAudioContext === 'function') {
        if (!this.cylTapSound || this.cylTapSoundURL !== model.tapSoundURL) {
          if (this.cylTapSound) {
            this.cylTapSound.destroy();
          }
          this.cylTapSound = wx.createInnerAudioContext();
          this.cylTapSound.src = model.tapSoundURL;
          this.cylTapSoundURL = model.tapSoundURL;
        }
        this.cylTapSound.stop();
        this.cylTapSound.play();
      }
    },

    /**
     * [EN] CYLTabBarControllerSwipeToSwitchTab: selects the tab next to the selected one (step 1 = the next one,
     *      -1 = the previous one), skipping the plus button, by emitting `select` like a tap; does nothing when the
     *      key is off or at either end. Pages call it from a horizontal swipe (cyl_swipe_behavior.js).
     * [CN] CYLTabBarControllerSwipeToSwitchTab：选中与当前 Tab 相邻的 Tab（1 为下一个，-1 为上一个），跳过 PlusButton，
     *      像点击一样发出 `select`；该键关闭或已到两端时不做任何事。页面在水平滑动时调用（cyl_swipe_behavior.js）。
     */
    /**
     * [EN] cyl_switchToAdjacentTabWithStep: (issue #535): selects the next (1) or previous (-1) tab, the plus button
     *      included when it has a page, like a tap: a tab that needs login starts the login (`loginrequired`) and
     *      returns false; at either end it returns false (no wrapping). Swipe or not.
     * [CN] cyl_switchToAdjacentTabWithStep:（issue #535）：像点击一样选中下一个（1）或上一个（-1）Tab；PlusButton 有页面时
     *      也算在内；需要登录的 Tab 开始登录（`loginrequired`）并返回 false；到两端时返回 false（不循环）。与是否开启滑动无关。
     */
    cylSwitchToAdjacentTab(step) {
      const model = this.cylModel;
      if (!model) {
        return false;
      }
      const plus = model.plusButton;
      // [EN] The tabs in the order the bar shows: the folded ones follow the last shown tab, "More" is no stop. [CN] 按 TabBar 显示的顺序排列的 Tab：折叠的紧跟最后一个显示的 Tab，「More」不是一站。
      const keys = cylTabOrder(model).filter((candidate) => !plus || candidate !== plus.key || plus.hasPage);
      const current = this.cylSelectedKey || (model.items[0] ? model.items[0].key : '');
      const index = keys.indexOf(current);
      const next = keys[index + (step > 0 ? 1 : -1)];
      if (index < 0 || !next) {
        return false;
      }
      const item = plus && next === plus.key ? plus : model.items.find((candidate) => candidate.key === next);
      const needsLogin = item && model.loginRequiredIdentifiers.includes(item.identifier) && !this.data.loggedIn;
      this.cylOnTap({ currentTarget: { dataset: { key: next } } });
      // [EN] True only when the tab is selected now: a tap that only closes a card, or comes while a choice settles, selects nothing. [CN] 仅当该 Tab 现已选中时为 true：只关闭卡片的点击，或在选择尚未结束时的点击，都不选中任何项。
      return !needsLogin && this.cylSelectedKey === next;
    },

    cylSelectAdjacent(step) {
      const model = this.cylModel;
      if (!model?.swipeToSwitchTab) {
        return false;
      }
      const current = this.cylSelectedKey || (model.items[0] ? model.items[0].key : '');
      const index = model.items.findIndex((item) => item.key === current);
      const next = model.items[index + (step > 0 ? 1 : -1)];
      if (index < 0 || !next) {
        return false;
      }
      this.cylOnTap({ currentTarget: { dataset: { key: next.key } } });
      return this.cylSelectedKey === next.key;
    },

    /**
     * [EN] Selects a tab by its identifier, as `selectedIdentifier` does.
     * [CN] 按标识选中 Tab，与 `selectedIdentifier` 相同。
     */
    cylSelectIdentifier(identifier) {
      this.setData({ selectedIdentifier: identifier || '' });
    },

    /**
     * [EN] Selects a tab by its position, the plus button counted, as `selectedIndex` does (iOS selectedIndex).
     * [CN] 按位置选中 Tab（PlusButton 也计入），与 `selectedIndex` 相同（iOS selectedIndex）。
     */
    cylSelectIndex(index) {
      this.setData({ selectedIndex: Number.isInteger(index) ? index : -1 });
    },

    /**
     * [EN] Selects the tab (or plus button) whose page is `pageIdentifier` by its position in this bar and plays its
     *      Lottie icon: the route to index conversion for tab pages (iOS selects by index too). Returns whether the bar
     *      has such a tab; a bar without configuration yet leaves the selection to the tap that is in flight.
     * [CN] 按位置选中页面为 `pageIdentifier` 的 Tab（或 PlusButton）并播放其 Lottie 图标：Tab 页面的路由到 index 转换
     *      （iOS 同样按 index 选中）。返回本 TabBar 是否有这样的 Tab；尚无配置的 TabBar 把选中交给正在进行的点击。
     */
    cylSelectPage(pageIdentifier) {
      const model = this.cylModel;
      const keys = model ? cylTabOrder(model) : [];
      const index = keys.findIndex((key) => {
        const item = model.items.find((candidate) => candidate.key === key)
          || (model.plusButton && model.plusButton.key === key ? model.plusButton : null);
        return item && item.pageIdentifier === pageIdentifier;
      });
      if (index < 0) {
        return false;
      }
      // [EN] The page of a tap that was just made on another bar is shown with its lens travelling from the previous tab: the
      //      bar already has this tab selected (its own page), so only the travel starts here, when the page is visible.
      // [CN] 刚在另一个 TabBar 上点击的页面显示时，透镜从上一个 Tab 移动过来：本 TabBar 已选中该 Tab（它自己的页面），
      //      因此只在页面可见时开始移动。
      const followed = cylLastSelection.key === keys[index] && cylLastSelection.context === (model.context || '')
        && cylLastSelection.from && Date.now() - cylLastSelection.time < CYL_PLAYBACK_WINDOW ? cylLastSelection : null;
      // [EN] A route sync is the truth now: a tap remembered for the other bars must not be applied over it by a later `show`.
      // [CN] 路由同步此刻就是事实：为其他 TabBar 记住的点击不能再被之后的 `show` 覆盖在它上面。
      if (cylLastSelection.key && cylLastSelection.context === (model.context || '') && cylLastSelection.key !== keys[index]) {
        cylLastSelection.key = keys[index];
        cylLastSelection.time = Date.now();
        cylLastSelection.from = '';
        cylLastSelection.lefts = null;
        cylLastSelection.leftKeys = null;
      }
      this.cylSelect(keys[index], false, followed);
      this.cylPlayLottie(keys[index]);
      return true;
    },

    /**
     * [EN] Selects the tab with this key on this bar at once, and mirrors it to the public properties.
     * [CN] 在本 TabBar 上立即选中该 key 的 Tab，并同步到公开属性。
     */
    cylSelect(key, animateLens, followed) {
      const model = this.cylModel;
      const fromKey = this.cylSelectedKey;
      // [EN] A selection changes what the card was asked for over. [CN] 选中项变化使正在请求的卡片失效。
      this.cylCancelCardRequest();
      this.cylSelectedKey = key;
      // [EN] A tab chosen while More holds its look for the fade wins: only one slot looks selected. [CN] More 为淡出保持其外观期间选中了某个 Tab：该 Tab 优先，只有一个槽位呈选中外观。
      this.cylMoreLookHeld = false;
      if (model) {
        // [EN] The lens springs in only for a tap on this instance (animateLens); every other selection (a followed tap, show,
        //      route sync) draws it in its final state. [CN] 只有本实例上的点击（animateLens）让透镜弹入；其他选中（被跟随的点击、
        //      show、路由同步）都以最终状态绘制。
        // [EN] The selected look of the two tabs that change is written with it: the template draws `slot.selected`, and a mirrored
        //      write does not render again, so without this the tap showed only after the app gave new data. Then the icon plays.
        // [CN] 同时写入两个发生变化的 Tab 的选中外观：模板按 `slot.selected` 绘制，而镜像写入不会再次渲染，否则要等应用给出新数据
        //      才能看到点击结果。随后播放图标。
        const slots = this.cylRendered && this.data.cylSlots?.length
          ? this.cylChangedData(this.cylBarData(model, key)) : null;
        // [EN] A tap on this instance travels the lens from the previous tab (cylTravelPatch); any other selection stops a travel.
        // [CN] 本实例上的点击让透镜从上一个 Tab 移动过来（cylTravelPatch）；其他选中会停止移动。
        const travel = animateLens === true
          ? this.cylTravelPatch(fromKey, key)
          : (followed ? this.cylTravelPatch(followed.from, key, followed)
            // [EN] A route sync or show of the travelling tab itself keeps its travel; any other selection stops it.
            // [CN] 正在移动的 Tab 自己的路由同步或 show 保留其移动；其他选中则停止移动。
            : (this.data.cylLensTravelX && key !== this.data.cylLensTravelKey ? { cylLensTravelX: 0 } : {}));
        this.cylWriteData({ ...this.cylSelectionMirror(model, key), cylLensAnimated: animateLens === true || Boolean(travel.cylLensTravelX), ...travel, ...slots },
          () => {
            if (slots) {
              this.cylSyncLottie(key);
            }
            this.cylMeasureSlots();
          });
        // [EN] A sheet that is up marks the row of the newly selected tab as selected for a screen reader (the app may select while it is open). [CN] 打开的面板把新选中 Tab 的行标记为已选中，供读屏使用（面板打开期间 App 也可能选中某个 Tab）。
        if (this.data.cylSheetOpen && this.cylOrdering().isOpen()) {
          this.cylWriteData(this.cylChangedData(this.cylSheetData()));
        }
      }
    },

    /**
     * [EN] setData of the bar's own state: the observer of the public properties does not render again for the mirrored
     *      `selectedIdentifier` / `selectedIndex` in it (the observer runs inside setData).
     * [CN] 写入 TabBar 自己的状态：其中镜像的 `selectedIdentifier` / `selectedIndex` 不会让公开属性的 observer 再次渲染
     *      （observer 在 setData 内运行）。
     */
    cylWriteData(patch, callback) {
      // [EN] A detached bar draws nothing: the app may remove it inside its `reorder` handler. [CN] 已 detached 的 TabBar 不再绘制：App 可能在自己的 `reorder` 处理中移除它。
      if (this.cylIsDetached()) {
        return;
      }
      if (Object.keys(patch).length === 0) {
        if (callback) {
          callback();
        }
        return;
      }
      patch = { ...patch, ...this.cylCatchPatch(patch) };
      this.cylWritingMirror = true;
      try {
        this.setData(patch, callback);
      } finally {
        this.cylWritingMirror = false;
      }
    },

    /**
     * [EN] The public properties (`selectedIdentifier`, `selectedIndex`) that differ from the selected key, as a setData
     *      patch: only what differs, because setting a property runs the observer again.
     * [CN] 与选中 key 不一致的公开属性（`selectedIdentifier`、`selectedIndex`），作为 setData 补丁：只含不同的部分，
     *      因为设置属性会再次触发 observer。
     */
    cylSelectionMirror(model, key) {
      const item = model.items.find((candidate) => candidate.key === key)
        || (model.plusButton && model.plusButton.key === key ? model.plusButton : null);
      this.cylIdentifierMirror = item ? item.identifier : '';
      this.cylIndexMirror = cylTabOrder(model).indexOf(key);
      const mirror = {};
      if (this.data.selectedIdentifier !== this.cylIdentifierMirror) {
        mirror.selectedIdentifier = this.cylIdentifierMirror;
      }
      if (this.data.selectedIndex !== this.cylIndexMirror) {
        mirror.selectedIndex = this.cylIndexMirror;
      }
      return mirror;
    },

    /**
     * [EN] Shows a badge with a number or a text on the tab with this identifier; "" or null removes it.
     * [CN] 在该标识的 Tab 上显示数字或文字角标；"" 或 null 移除角标。
     */
    cylShowBadgeValue(identifier, value, attributes) {
      this.cylBadges[identifier] = value;
      // [EN] From now on the app owns this badge: a later configuration does not replace it. [CN] 此后该角标归 App 所有：之后的配置不会替换它。
      if (this.cylConfigurationBadgeIdentifiers) this.cylConfigurationBadgeIdentifiers.delete(identifier);
      // [EN] As iOS, attributes set before cylShowBadgeValue stay until the badge is removed: pass them to change them.
      // [CN] 与 iOS 一样，在 cylShowBadgeValue 之前设置的属性一直保留到角标被移除：传入属性以修改。
      if (attributes) {
        this.cylBadgeAttributes[identifier] = { ...attributes };
      }
      this.cylRender();
      // [EN] The badge moment through CYLDeallocBlockExecutor: `registry.addCustomCallback(BadgeEvents.didShow, …)` on the bar, or
      //      `LifecycleCenter.addCustomCallback` for every bar. A mini program badge is drawn by `setData`, so there is no separate `didBecomeReady`.
      // [CN] 通过 CYLDeallocBlockExecutor 发出角标时机：在 TabBar 的 `registry` 或用 `LifecycleCenter` 监听。小程序角标由 `setData` 绘制，因此没有单独的 `didBecomeReady`。
      this.cylPostBadgeEvent(BadgeEvents.didShow, { identifier, value });
    },

    cylPostBadgeEvent(name, userInfo) {
      if (this.cylLifecycle && !this.cylLifecycle.isDetached) this.cylLifecycle.registry.postLifecycleEvent(name, userInfo);
    },

    /**
     * [EN] The badge value of the tab or plus button with this identifier ("•" for a dot), or '' when it has none,
     *      as -cyl_isShowBadge / -cyl_badgeValue.
     * [CN] 该标识的 Tab 或 PlusButton 的角标值（小红点为 "•"），没有角标时为 ''，对应 -cyl_isShowBadge / -cyl_badgeValue。
     */
    cylBadgeValue(identifier) {
      const value = this.cylBadges[identifier];
      return value === undefined || value === null ? '' : String(value);
    },

    /**
     * [EN] Covers the tab with this identifier with an image (-cyl_coverVisiableTabImageViewOrTabButton:, the cover of
     *      the iOS example's first tab): the image, at `size` ("{w, h}", default 37 x 37), centered on the tab, which
     *      it hides; it stays in any selected state. '' or null removes it. `darkImage` is drawn while the bar is dark: the
     *      skin's `CYLTabBarUserInterfaceStyle` first, else the system. Without it, `image` is drawn in both.
     * [CN] 用图片覆盖该标识的 Tab（-cyl_coverVisiableTabImageViewOrTabButton:，iOS 示例第一个 Tab 的封面）：图片按 `size`
     *      （"{w, h}"，默认 37 x 37）居中显示在 Tab 上并遮住该 Tab；在任何选中状态下都保持。'' 或 null 移除封面。TabBar 为深色时绘制 `darkImage`：
     *      先看皮肤的 `CYLTabBarUserInterfaceStyle`，否则看系统。没有时两种外观都绘制 `image`。
     */
    cylSetCoverImage(identifier, image, size, darkImage) {
      if (image) {
        this.cylCovers[identifier] = { image, darkImage: darkImage || '', size: size || '{37, 37}' };
      } else {
        delete this.cylCovers[identifier];
      }
      this.cylRender();
    },

    /**
     * [EN] Shows a dot badge on the tab with this identifier.
     * [CN] 在该标识的 Tab 上显示小红点。
     */
    cylShowBadge(identifier) {
      this.cylShowBadgeValue(identifier, '•');
    },

    /**
     * [EN] Removes the badge of the tab with this identifier.
     * [CN] 移除该标识的 Tab 的角标。
     */
    cylClearBadge(identifier) {
      if (this.cylConfigurationBadgeIdentifiers) this.cylConfigurationBadgeIdentifiers.delete(identifier);
      const had = this.cylBadges[identifier] !== undefined && this.cylBadges[identifier] !== null;
      delete this.cylBadges[identifier];
      delete this.cylBadgeAttributes[identifier];
      this.cylRender();
      if (had) this.cylPostBadgeEvent(BadgeEvents.didClear, { identifier });
    },

    /**
     * [EN] The item style in use: the one set by cylSetItemStyle(), else the `itemStyle` property, else the one
     *      CYLTabBarControllerStyleType implies.
     * [CN] 当前使用的 Item 样式：cylSetItemStyle() 设置的，否则为 `itemStyle` 属性，否则由 CYLTabBarControllerStyleType
     *      推出。
     */
    cylTabBarItemStyle(model) {
      const requested = this.cylRequestedItemStyle !== undefined ? this.cylRequestedItemStyle : this.data.itemStyle;
      if (requested !== '' && requested !== null && requested !== undefined) {
        return cylTabBarItemStyle(requested);
      }
      return cylTabBarItemStyleForStyleType((model || this.cylModel)?.styleType);
    },

    /**
     * [EN] Plays every tab icon animation once from progress 0 (with `animationLoop`, they repeat). The playback
     *      controls of the examples call it ("Play all").
     * [CN] 让所有 Tab 图标动画从进度 0 播放一次（开启 `animationLoop` 时重复）。示例的播放控件调用它（"Play all"）。
     */
    cylTabBarPlayAll() {
      (this.data.cylSlots || []).forEach((slot) => {
        const item = slot.item ? this.selectComponent(`#cyl-item-${slot.key}`) : null;
        if (item && typeof item.cylPlayAnimation === 'function') {
          item.cylPlayAnimation(0);
        }
      });
    },

    /**
     * [EN] Sets `hiddenIdentifiers` at run time: the tabs (or the plus button) to leave out of the bar.
     * [CN] 在运行时设置 `hiddenIdentifiers`：不在 TabBar 中显示的 Tab（或 PlusButton）。
     */
    cylSetHiddenIdentifiers(identifiers) {
      this.setData({ hiddenIdentifiers: Array.isArray(identifiers) ? identifiers.slice() : [] });
    },

    /**
     * [EN] Hides or shows the whole bar at run time (iOS -setTabBarHidden:).
     * [CN] 在运行时隐藏或显示整个 TabBar（iOS -setTabBarHidden:）。
     */
    cylSetTabBarHidden(hidden) {
      this.setData({ tabBarHidden: Boolean(hidden) });
    },

    /** [EN] Sets `animationSpeed` at run time. [CN] 在运行时设置 `animationSpeed`。 */
    cylSetAnimationSpeed(speed) {
      if (Number(speed) > 0) {
        this.setData({ animationSpeed: Number(speed) });
      }
    },

    /** [EN] Sets `animationLoop` at run time. [CN] 在运行时设置 `animationLoop`。 */
    cylSetAnimationLoop(loop) {
      this.setData({ animationLoop: Boolean(loop) });
    },

    /**
     * [EN] Switches every item to a CYLTabBarItemStyle at run time ("flat" or "liquidGlass"); '' goes back to the
     *      initial style.
     * [CN] 在运行时把所有 Item 切换为某个 CYLTabBarItemStyle（"flat" 或 "liquidGlass"）；'' 恢复初始样式。
     */
    cylSetItemStyle(style) {
      this.cylRequestedItemStyle = style === '' || style === null ? undefined : cylTabBarItemStyle(style);
      this.cylRender();
    },

    /**
     * [EN] Switches the Liquid Glass lens to a CYLGlassLensStyle at run time ("regular" or "skeuomorphic"); '' goes back
     *      to the `glassLensStyle` property.
     * [CN] 在运行时把液态玻璃透镜切换为某个 CYLGlassLensStyle（"regular" 或 "skeuomorphic"）；'' 恢复 `glassLensStyle`
     *      属性。
     */
    cylSetGlassLensStyle(style) {
      this.cylRequestedGlassLensStyle = style === '' || style === null ? undefined : cylGlassLensStyle(style);
      this.cylRender();
    },

    /**
     * [EN] Switches to a skin of CYLTabBarControllerThemes; '' goes back to the configured skin (and Dark Mode).
     * [CN] 切换到 CYLTabBarControllerThemes 中的皮肤；'' 恢复配置的皮肤（以及深色模式）。
     */
    cylSetThemeIdentifier(identifier) {
      this.cylRequestedTheme = identifier || '';
      this.cylRender();
    },

    /**
     * [EN] The skin in use and every skin of the configuration.
     * [CN] 当前使用的皮肤与配置中的所有皮肤。
     */
    cylThemeIdentifiers() {
      return {
        current: this.cylModel ? this.cylModel.themeIdentifier : '',
        all: this.cylModel ? this.cylModel.themeIdentifiers : [],
      };
    },
  },
});
