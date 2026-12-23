/**
 * [EN] The data of the symmetry demo page (pages/symmetry, docs/PlusButton-Symmetry.md, "A demo page per platform"): the configuration of a bar with N
 *      tabs, the plus button at the requested place (first, middle, last), symmetry on or off, the plus button with or without a page, and the demo rows
 *      of the long press card (tab 1 one row; tab 2 two rows, one with a dot; tab 3 five rows, one without an icon and a create row; the plus button
 *      two rows). Titles are generic. No `wx` here: the functions are plain data.
 * [CN] 对称演示页（pages/symmetry，docs/PlusButton-Symmetry.md「每个平台一个演示页」）的数据：有 N 个 Tab、PlusButton 位于所请求位置（第一、中间、最后）、
 *      对称开或关、PlusButton 有或没有页面的 TabBar 配置，以及长按卡片的演示行（Tab 1 一行；Tab 2 两行、其中一行有圆点；Tab 3 五行、一行没有图标、一行 create；
 *      PlusButton 两行）。标题都是通用的。这里不使用 `wx`：函数都是纯数据。
 */
const CYL_SYMMETRY_SYMBOLS = ['house', 'message', 'safari', 'person'];

/**
 * [EN] The index the plus button is requested at, for `tabs` tabs: first 0, middle `floor(tabs / 2)`, last `tabs`.
 * [CN] 为 `tabs` 个 Tab 请求的 PlusButton 位置：第一为 0，中间为 `floor(tabs / 2)`，最后为 `tabs`。
 */
function cylSymmetryPlusIndex(plusPosition, tabs) {
  if (plusPosition === 'first') {
    return 0;
  }
  return plusPosition === 'last' ? tabs : Math.floor(tabs / 2);
}

function cylSymmetryRow(identifier, title, image, extra) {
  return { identifier, title, ...(image ? { image: `system:${image}` } : {}), ...extra };
}

/**
 * [EN] The demo rows of the control `index` (0-based tab index), or of the plus button (`'plus'`).
 * [CN] 控件 `index`（从 0 起的 Tab 序号）或 PlusButton（`'plus'`）的演示行。
 */
function cylSymmetryRows(index) {
  if (index === 'plus') {
    return [cylSymmetryRow('row1', 'Row 1', 'house'), cylSymmetryRow('create', 'New item', '', { kind: 'create' })];
  }
  if (index === 0) {
    return [cylSymmetryRow('row1', 'Row 1', 'house')];
  }
  if (index === 1) {
    return [cylSymmetryRow('row1', 'Row 1', 'house', { showsUnreadDot: true }), cylSymmetryRow('row2', 'Row 2', 'message')];
  }
  if (index === 2) {
    return [
      cylSymmetryRow('row1', 'Row 1', 'house'),
      cylSymmetryRow('row2', 'Row 2', ''),
      cylSymmetryRow('row3', 'Row 3', 'message', { showsUnreadDot: true }),
      cylSymmetryRow('row4', 'Row 4', 'safari'),
      cylSymmetryRow('create', 'New item', '', { kind: 'create' }),
    ];
  }
  return [];
}

/**
 * [EN] The configuration of the demo bar.
 * [CN] 演示 TabBar 的配置。
 */
function cylSymmetryConfiguration({ tabs, plusPosition, symmetry, plusHasPage }) {
  const items = [];
  for (let index = 0; index < tabs; index += 1) {
    const symbol = CYL_SYMMETRY_SYMBOLS[index % CYL_SYMMETRY_SYMBOLS.length];
    const rows = cylSymmetryRows(index);
    items.push({
      CYLTabBarItemTitle: `Tab ${index + 1}`,
      CYLTabBarItemImage: `system:${symbol}`,
      CYLTabBarItemSelectedImage: `system:${symbol}.fill`,
      CYLTabBarItemIdentifier: `tab${index + 1}`,
      ...(rows.length ? { CYLTabBarItemLongPressItems: rows } : {}),
    });
  }
  return {
    // [EN] The icons are `system:` images drawn from the light image set in every mode: an icon colour tints them, one that reads on a white and on a black bar (the system gray and blue). [CN] 图标是 `system:` 图片，在所有模式下都取自浅色图片集：图标颜色给它们着色，该颜色在白色与黑色 TabBar 上都清晰（系统灰与系统蓝）。
    CYLTabBarControllerIconColor: '#8E8E93',
    CYLTabBarControllerSelectedIconColor: '#007AFF',
    CYLTabBarControllerTabBarItemsAttributes: items,
    CYLTabBarControllerPlusButton: {
      CYLTabBarItemTitle: 'Plus',
      CYLTabBarItemIdentifier: 'plus',
      CYLTabBarItemImage: 'system:plus.circle',
      CYLTabBarItemSelectedImage: 'system:plus.circle.fill',
      CYLPlusButtonIndexInTabBar: cylSymmetryPlusIndex(plusPosition, tabs),
      CYLPlusButtonKeepsItemsSymmetric: Boolean(symmetry),
      CYLTabBarItemLongPressItems: cylSymmetryRows('plus'),
      ...(plusHasPage ? { CYLTabBarItemPageIdentifier: 'symmetry-plus' } : {}),
    },
  };
}

module.exports = { cylSymmetryPlusIndex, cylSymmetryRows, cylSymmetryConfiguration };
