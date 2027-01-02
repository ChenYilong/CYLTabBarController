/**
 * [EN] The data of the scrolling tabs demo (pages/tab-scroll, docs/Tab-Bar-Scroll.md): eight tabs "Tab A" to "Tab H" in the scrollable mode, a raised
 *      plus button in the middle with or without a page, Liquid Glass or FlatDesign, and long press rows on the first and the sixth tab. No `wx` here.
 * [CN] 滚动 Tab 演示（pages/tab-scroll，docs/Tab-Bar-Scroll.md）的数据：可滚动模式下的八个 Tab「Tab A」至「Tab H」、位于中间的凸起 PlusButton（有或没有页面）、
 *      液态玻璃或 FlatDesign，以及第一个和第六个 Tab 上的长按行。这里不使用 `wx`。
 */
const CYL_SYMBOLS = ['house', 'message', 'safari', 'person'];

/**
 * [EN] The configuration of the demo bar. [CN] 演示 TabBar 的配置。
 */
function cylTabScrollConfiguration({ liquidGlass, plusHasPage }) {
  const items = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'].map((letter, index) => {
    const symbol = CYL_SYMBOLS[index % CYL_SYMBOLS.length];
    return {
      CYLTabBarItemTitle: `Tab ${letter}`,
      CYLTabBarItemImage: `system:${symbol}`,
      CYLTabBarItemSelectedImage: `system:${symbol}.fill`,
      CYLTabBarItemIdentifier: `tab${letter}`,
      ...(index === 0 || index === 5 ? { CYLTabBarItemLongPressItems: [{ identifier: 'row1', title: 'Row 1' }, { identifier: 'row2', title: 'Row 2' }] } : {}),
    };
  });
  return {
    CYLTabBarControllerStyleType: liquidGlass ? 'liquidGlass' : 'flatDesign',
    CYLTabBarControllerScrollMode: 'scrollable',
    CYLTabBarControllerIconColor: '#8E8E93',
    CYLTabBarControllerSelectedIconColor: '#007AFF',
    CYLTabBarControllerTabBarItemsAttributes: items,
    CYLTabBarControllerPlusButton: {
      CYLTabBarItemTitle: 'Plus',
      CYLTabBarItemIdentifier: 'plus',
      CYLTabBarItemImage: 'system:plus.circle',
      CYLTabBarItemSelectedImage: 'system:plus.circle.fill',
      CYLPlusButtonIndexInTabBar: items.length / 2,
      CYLPlusButtonCenterYMultiplier: 0.2,
      ...(plusHasPage ? { CYLTabBarItemPageIdentifier: 'tab-scroll-plus' } : {}),
    },
  };
}

module.exports = { cylTabScrollConfiguration };
