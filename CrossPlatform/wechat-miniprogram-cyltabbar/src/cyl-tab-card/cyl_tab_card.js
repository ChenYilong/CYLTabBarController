/**
 * [EN] The tab card (docs/Tab-Card.md): the popup of a long press on a tab and of "More". This module is its geometry and its colours, with
 *      no `wx`, so a node test checks them against the `card` cases of docs/PlusButton-Symmetry-Cases.json. All lengths are px of the window.
 * [CN] 标签卡片（docs/Tab-Card.md）：长按 Tab 与「More」的弹出层。本模块是它的几何与颜色，不含 `wx`，因此 node 测试可以对照
 *      docs/PlusButton-Symmetry-Cases.json 的 `card` 用例检查。所有长度均为窗口的 px。
 */

/** [EN] The numbers of the doc's tables. [CN] 文档表格中的数值。 */
const CARD = Object.freeze({
  maxWidth: 300,
  windowInset: 40,
  sideMargin: 20,
  gap: 10,
  rowPitch: 63.3,
  padding: 8.5,
  maxRadius: 40,
  topMargin: 8,
  openMs: 200,
  closeMs: 150,
  openScale: 0.96,
});

/**
 * [EN] Where the card goes. `controlRect` is the pressed control's frame in the window ({x, y, width, height}); the window and the safe area
 *      are in px. The card is as wide as `min(300, safe width - 40)`, centred on the control and clamped into the safe area plus the side margin,
 *      with its bottom edge 10 above the control's top. `rows` is a count (63.3 each) or `rowHeights` the real heights of rows that grew with
 *      the text. Its height is at most the room above the control (it scrolls beyond that). Returns null for no rows. Coordinates stay
 *      physical for right to left: the caller passes the control as it is on the screen, and `rtl` only says how the rows run.
 * [CN] 卡片的位置。`controlRect` 是被按控件在窗口中的 frame（{x, y, width, height}）；窗口与安全区单位为 px。卡片宽度为 `min(300, 安全区宽度 - 40)`，
 *      以控件为中心，限制在安全区加侧边距之内，下边缘位于控件顶部之上 10。`rows` 为行数（每行 63.3），`rowHeights` 为随文字增高后的实际行高。
 *      高度最多为控件上方的空间（超出则滚动）。没有行时返回 null。从右到左时坐标仍为物理坐标：调用者按控件在屏幕上的位置传入，
 *      `rtl` 只说明行的排列方向。
 */
function cardLayout({ windowWidth, windowHeight, safeLeft = 0, safeRight = 0, safeTop = 0, controlRect, rows, rowHeights, rtl = false }) {
  const count = rowHeights ? rowHeights.length : rows;
  if (!count) {
    return null;
  }
  const width = Math.min(CARD.maxWidth, windowWidth - safeLeft - safeRight - CARD.windowInset);
  const centre = controlRect.x + controlRect.width / 2;
  const x = Math.min(Math.max(centre - width / 2, safeLeft + CARD.sideMargin), windowWidth - safeRight - CARD.sideMargin - width);
  const bottom = controlRect.y - CARD.gap;
  const natural = 2 * CARD.padding + (rowHeights ? rowHeights.reduce((sum, height) => sum + height, 0) : count * CARD.rowPitch);
  const maxHeight = Math.max(0, bottom - safeTop - CARD.topMargin);
  const height = Math.min(natural, maxHeight);
  return {
    x,
    y: bottom - height,
    width,
    height,
    bottom,
    // [EN] The distance from the window's bottom edge: the card is placed by `bottom`, so rows that grow upward need no second pass. [CN] 距窗口下边缘的距离：卡片按 `bottom` 定位，因此向上增高的行不需要第二遍计算。
    bottomInset: windowHeight - bottom,
    maxHeight,
    // [EN] False when there is no room at all (a bar at the top): no card opens. [CN] 完全没有空间（TabBar 在顶部）时为 false：不打开卡片。
    hasRoom: height > 0,
    scrolls: natural > maxHeight,
    radius: Math.min(CARD.maxRadius, height / 2),
    // [EN] The corner nearest the control, as the offset from the card's left edge: the open animation grows from there. [CN] 离控件最近的角，以距卡片左边缘的偏移表示：打开动画从那里展开。
    originX: Math.min(Math.max(centre - x, 0), width),
    rtl: Boolean(rtl),
  };
}

/**
 * [EN] The colours of the card, from the style and the mode only: never the tab titles' (a skin may have white titles on a blue bar, and the
 *      card has its own fill). The veil is the style's background colour at 76 %: white in light mode, the dark bar's #1c1c1e in dark mode.
 *      Liquid Glass keeps a glass surface for the card; the other styles a plain one.
 * [CN] 卡片的颜色，只取决于样式与模式：绝不使用 Tab 标题的颜色（皮肤可能在蓝色 TabBar 上使用白色标题，而卡片有自己的底色）。遮罩是样式背景色的
 *      76 %：浅色模式为白色，深色模式为深色 TabBar 的 #1c1c1e。液态玻璃下卡片保持玻璃表面，其他样式为普通表面。
 */
function cardTheme({ styleType, isDark }) {
  const glass = styleType === 'liquidGlass';
  if (isDark) {
    return {
      glass,
      fill: glass ? 'rgba(44, 44, 46, 0.72)' : '#2c2c2e',
      border: 'rgba(255, 255, 255, 0.18)',
      text: '#f2f2f7',
      plus: '#1c1c1e',
      dot: '#0a84ff',
      veil: 'rgba(28, 28, 30, 0.76)',
      shadow: 'rgba(0, 0, 0, 0.5)',
    };
  }
  return {
    glass,
    fill: glass ? 'rgba(250, 250, 250, 0.72)' : '#ffffff',
    border: '#c7c7cc',
    text: '#1c1c1e',
    plus: '#ffffff',
    dot: '#007aff',
    veil: 'rgba(255, 255, 255, 0.76)',
    shadow: 'rgba(0, 0, 0, 0.18)',
  };
}

module.exports = { CARD, cardLayout, cardTheme };
