/**
 * [EN] The two values of the scrollable mode (rules V1 and V2 of docs/Tab-Bar-Scroll.md): the mode, "fixed" (default) or "scrollable", and the space
 *      between the tabs of a scrollable row in px (default 24). The mode is accepted in any letter case, with or without the prefix
 *      `CYLTabBarScrollMode`, or as the number 0 or 1; the space is a finite number of 0 or more, also as text. A set property wins over the
 *      configuration key; '' , null and undefined mean "not set". A wrong value is logged once and the default is used.
 * [CN] 可滚动模式的两个取值（docs/Tab-Bar-Scroll.md 规则 V1、V2）：模式，"fixed"（默认）或 "scrollable"；可滚动行中 Tab 之间的间距（px，默认 24）。
 *      模式不区分大小写，可带或不带前缀 `CYLTabBarScrollMode`，也可用数字 0 或 1；间距是不小于 0 的有限数字，也可写成文字。
 *      已设置的属性优先于配置中的键；''、null、undefined 表示“未设置”。错误的值记录一次日志并使用默认值。
 */
const CYL_SCROLL_MODES = ['fixed', 'scrollable'];
const CYL_DEFAULT_ITEM_SPACE = 24;
const cylWarned = new Set();

const cylUnset = (value) => value === undefined || value === null || value === '';

function cylWarnOnce(name, value) {
  const message = `[CYLTabBarController] ${name}: ${JSON.stringify(value)} is not a valid value, the default is used`;
  if (!cylWarned.has(message)) {
    cylWarned.add(message);
    console.warn(message);
  }
}

function cylParseScrollMode(value) {
  if (value === 0 || value === 1) {
    return CYL_SCROLL_MODES[value];
  }
  if (typeof value !== 'string') {
    return undefined;
  }
  const name = value.trim().toLowerCase().replace(/^cyltabbarscrollmode/, '');
  if (name === '0' || name === '1') {
    return CYL_SCROLL_MODES[Number(name)];
  }
  return CYL_SCROLL_MODES.includes(name) ? name : undefined;
}

function cylParseItemSpace(value) {
  const number = typeof value === 'number' || (typeof value === 'string' && value.trim() !== '') ? Number(value) : Number.NaN;
  return Number.isFinite(number) && number >= 0 ? number : undefined;
}

function cylResolve(name, property, configured, parse, fallback) {
  const value = cylUnset(property) ? configured : property;
  if (cylUnset(value)) {
    return fallback;
  }
  const parsed = parse(value);
  if (parsed === undefined) {
    cylWarnOnce(name, value);
    return fallback;
  }
  return parsed;
}

/**
 * [EN] {scrollable, space} of a bar: `properties` are the component's `scrollMode` and `itemSpaceInScrollMode`, `configuration` the two keys as
 *      the configuration writes them.
 * [CN] TabBar 的 {scrollable, space}：`properties` 是组件的 `scrollMode` 与 `itemSpaceInScrollMode`，`configuration` 是配置中写出的两个键。
 */
function cylScrollSettings(properties, configuration) {
  const source = configuration && typeof configuration === 'object' ? configuration : {};
  return {
    scrollable: cylResolve('CYLTabBarControllerScrollMode', properties.scrollMode, source.CYLTabBarControllerScrollMode, cylParseScrollMode, 'fixed') === 'scrollable',
    space: cylResolve('CYLTabBarControllerItemSpaceInScrollMode', properties.itemSpaceInScrollMode, source.CYLTabBarControllerItemSpaceInScrollMode,
      cylParseItemSpace, CYL_DEFAULT_ITEM_SPACE),
  };
}

module.exports = { cylScrollSettings, CYL_DEFAULT_ITEM_SPACE };
