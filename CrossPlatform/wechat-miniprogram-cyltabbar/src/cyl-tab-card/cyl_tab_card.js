/**
 * [EN] The tab card (docs/Tab-Card.md): the card of a long press on a tab and of "More". This module is its geometry and its colours, with
 *      no `wx`, so a node test checks them against the `card` cases of docs/PlusButton-Symmetry-Cases.json. All lengths are px of the window.
 * [CN] 标签卡片（docs/Tab-Card.md）：长按 Tab 与「More」的卡片。本模块是它的几何与颜色，不含 `wx`，因此 node 测试可以对照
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
  // [EN] The doc's continuous-curve radius (not drawn here). [CN] 文档中连续曲线的圆角半径（此处不绘制）。
  maxRadius: 40,
  // [EN] The radius drawn: CSS corners are circular arcs, so the Mini Program uses the circular 36 (the case file's radiusCircular). [CN] 实际绘制的圆角半径：CSS 圆角是圆弧，因此小程序使用圆形圆角的 36（用例文件的 radiusCircular）。
  circularRadius: 36,
  topMargin: 8,
  // [EN] The title: Title 2, 22 px with a line height of 28 at the standard text size (17 on iOS and 16 elsewhere in the WeChat font size setting). [CN] 标题：Title 2，标准文字大小（微信字体大小设置中，iOS 为 17，其他平台为 16）下为 22 px、行高 28。
  titleSize: 22,
  titleLine: 28,
  openMs: 200,
  closeMs: 150,
  openScale: 0.96,
});

/**
 * [EN] The height of one row at a text size (the user's size over the standard): the title line plus 16 (8 above and 8 below), at least the
 *      pitch of 63.3. The stylesheet draws exactly this (min-height 63.3, padding 8, a title line of 28 times the scale).
 * [CN] 某一文字大小下一行的高度（用户文字大小相对标准的倍数）：标题行高加 16（上下各 8），不小于 63.3 的行距。样式表绘制的正是这个高度
 *      （min-height 63.3、padding 8、标题行高为 28 乘以倍数）。
 */
function rowHeight(scale = 1) {
  return Math.max(CARD.rowPitch, CARD.titleLine * scale + 16);
}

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
  // [EN] Never below 0 (docs/Tab-Card.md, "Width"). [CN] 不会小于 0（docs/Tab-Card.md「Width」）。
  const width = Math.max(0, Math.min(CARD.maxWidth, windowWidth - safeLeft - safeRight - CARD.windowInset));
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
    // [EN] False when there is no room at all (a bar at the top, or a window narrower than the insets): no card opens. [CN] 完全没有空间（TabBar 在顶部，或窗口窄于边距）时为 false：不打开卡片。
    hasRoom: height > 0 && width > 0,
    scrolls: natural > maxHeight,
    radius: Math.min(CARD.circularRadius, height / 2),
    // [EN] The bottom corner the open animation grows from, as the offset from the card's left edge: the right one when the middle of the control
    //      is right of the card's middle, else the left one (no bottom middle). [CN] 打开动画展开的下角，以距卡片左边缘的偏移表示：控件中点在卡片中线右侧时为右下角，
    //      否则为左下角（没有下边缘中点）。
    originX: centre > x + width / 2 ? width : 0,
    rtl: Boolean(rtl),
  };
}

/**
 * [EN] The colours of the card (docs/Tab-Card.md, "Colors and surface"), from the mode only: the card is opaque in every style (the frosted
 *      glass recipe, a fill at alpha 0.78 over a blur of 15 px, is kept in the stylesheet as a comment), and it never takes a tab title's
 *      colour (a skin may have white titles on a blue bar). The veil is white or black at 76 %. The title, the check mark and the icon of a
 *      create row share one colour; the plus of that icon is the card's fill; the row icons have a gray of their own.
 * [CN] 卡片的颜色（docs/Tab-Card.md「Colors and surface」），只取决于模式：卡片在所有样式下都是不透明的（毛玻璃配方：透明度 0.78 的底色加 15 px 模糊，
 *      作为注释保留在样式表中），绝不使用 Tab 标题的颜色（皮肤可能在蓝色 TabBar 上使用白色标题）。遮罩是 76 % 的白色或黑色。标题、勾选标记与
 *      create 行的图标共用一种颜色；该图标的加号是卡片的底色；行图标有自己的灰色。
 */
function cardTheme({ isDark }) {
  if (isDark) {
    return {
      fill: '#1c1c1e',
      border: '#38383a',
      text: '#ffffff',
      plus: '#1c1c1e',
      rowIcon: '#a9a9aa',
      dot: '#0a84ff',
      veil: 'rgba(0, 0, 0, 0.76)',
      shadow: 'rgba(0, 0, 0, 0.18)',
      pressed: 'rgba(120, 120, 128, 0.36)',
    };
  }
  return {
    fill: '#ffffff',
    border: '#c6c6c8',
    text: '#000000',
    plus: '#ffffff',
    rowIcon: '#616161',
    dot: '#007aff',
    veil: 'rgba(255, 255, 255, 0.76)',
    shadow: 'rgba(0, 0, 0, 0.18)',
    pressed: 'rgba(120, 120, 128, 0.20)',
  };
}

module.exports = { CARD, cardLayout, cardTheme, rowHeight };
