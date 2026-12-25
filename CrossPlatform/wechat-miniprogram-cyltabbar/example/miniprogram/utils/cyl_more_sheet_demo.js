/**
 * [EN] The data of the More sheet demo page (pages/more-sheet, docs/More-Sheet.md): the configuration of a bar with 3 to 8 tabs titled Tab A to Tab H, each with its
 *      own explicit identifier (the sheet reorders only then), a plus button in the middle with symmetry on (so an odd number of 3 or more tabs folds exactly 2 tabs into
 *      "More"), and the long press rows of the symmetry demo (Row 1 ...). Titles are generic. No `wx` here: the functions are plain data. Run through the page in the WeChat DevTools simulator, unverified on a
 *      device.
 * [CN] More 面板演示页（pages/more-sheet，docs/More-Sheet.md）的数据：有 3 到 8 个标题为 Tab A 到 Tab H 的 Tab 的 TabBar 配置，每个 Tab 有自己的显式标识（面板只在这时才允许排序）、
 *      位于中间且对称开启的 PlusButton（因此不少于 3 的奇数个 Tab 恰好把 2 个 Tab 折叠进「More」），以及对称演示的长按行（Row 1 ……）。标题都是通用的。这里不使用 `wx`：函数都是纯数据。
 *      通过页面已在微信开发者工具模拟器中运行，尚未在真机上验证。
 */
const { cylSymmetryRows } = require('./cyl_symmetry_demo');

const CYL_MORE_SHEET_MAX_TABS = 8;
// [EN] The storage key the demo gives its bar (an app gives each bar its own). [CN] 演示给它的 TabBar 的存储键（App 为每个 TabBar 使用各自的键）。
const CYL_MORE_SHEET_STORAGE_KEY = 'cyl-example.more-sheet.order';
const CYL_MORE_SHEET_SYMBOLS = ['house', 'message', 'safari', 'person'];

/**
 * [EN] The letter of tab `index` (0-based): A for 0 up to H for 7.
 * [CN] 第 `index` 个 Tab（从 0 起）的字母：0 为 A，7 为 H。
 */
const cylMoreSheetLetter = (index) => String.fromCodePoint(65 + index);

/**
 * [EN] The configuration of the demo bar with `tabs` tabs (0 to 8).
 * [CN] 有 `tabs` 个 Tab（0 到 8）的演示 TabBar 配置。
 */
function cylMoreSheetConfiguration({ tabs }) {
  const count = Math.max(0, Math.min(CYL_MORE_SHEET_MAX_TABS, tabs));
  const items = [];
  for (let index = 0; index < count; index += 1) {
    const symbol = CYL_MORE_SHEET_SYMBOLS[index % CYL_MORE_SHEET_SYMBOLS.length];
    const rows = cylSymmetryRows(index);
    items.push({
      CYLTabBarItemTitle: `Tab ${cylMoreSheetLetter(index)}`,
      CYLTabBarItemImage: `system:${symbol}`,
      CYLTabBarItemSelectedImage: `system:${symbol}.fill`,
      CYLTabBarItemIdentifier: `tab${cylMoreSheetLetter(index)}`,
      ...(rows.length ? { CYLTabBarItemLongPressItems: rows } : {}),
    });
  }
  return {
    CYLTabBarControllerIconColor: '#8E8E93',
    CYLTabBarControllerSelectedIconColor: '#007AFF',
    CYLTabBarControllerTabBarItemsAttributes: items,
    CYLTabBarControllerPlusButton: {
      CYLTabBarItemTitle: 'Plus',
      CYLTabBarItemIdentifier: 'plus',
      CYLTabBarItemImage: 'system:plus.circle',
      CYLTabBarItemSelectedImage: 'system:plus.circle.fill',
      CYLPlusButtonIndexInTabBar: Math.floor(count / 2),
      CYLPlusButtonKeepsItemsSymmetric: true,
      CYLTabBarItemLongPressItems: cylSymmetryRows('plus'),
    },
  };
}

module.exports = { CYL_MORE_SHEET_MAX_TABS, CYL_MORE_SHEET_STORAGE_KEY, cylMoreSheetLetter, cylMoreSheetConfiguration };
