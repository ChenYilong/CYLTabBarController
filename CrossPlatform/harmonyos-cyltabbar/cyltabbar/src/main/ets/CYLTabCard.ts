/**
 * [EN] The arithmetic of the long-press card (docs/Tab-Card.md, "Layout"), without ArkUI; the cases are the "card" part of
 *      docs/PlusButton-Symmetry-Cases.json. All lengths are vp.
 * [CN] 长按卡片的几何计算（docs/Tab-Card.md「Layout」），不依赖 ArkUI；用例为 docs/PlusButton-Symmetry-Cases.json 的 "card" 部分。单位均为 vp。
 */

export const CYL_CARD_MAX_WIDTH: number = 300;
export const CYL_CARD_WINDOW_INSET: number = 40;
export const CYL_CARD_SIDE_MARGIN: number = 20;
export const CYL_CARD_GAP: number = 10;
export const CYL_CARD_ROW_HEIGHT: number = 63.3;
export const CYL_CARD_PADDING: number = 8.5;
export const CYL_CARD_MAX_RADIUS: number = 36;
export const CYL_CARD_TOP_MARGIN: number = 8;

/** [EN] The window and its safe insets. [CN] 窗口与安全区边距。 */
export interface CYLCardSpace {
  width: number;
  safeLeft: number;
  safeRight: number;
  safeTop: number;
}

/** [EN] The frame of the pressed control. [CN] 被长按控件的位置。 */
export interface CYLCardAnchor {
  x: number;
  y: number;
  width: number;
}

/** [EN] The card: `height` is what shows; with more rows than that it scrolls. [CN] 卡片：`height` 为可见高度，行数超出时滚动。 */
export interface CYLCardFrame {
  x: number;
  y: number;
  width: number;
  height: number;
  radius: number;
  scrolls: boolean;
  /** [EN] The open animation scales from the bottom right corner, else the bottom left. [CN] 打开动画从右下角缩放，否则从左下角。 */
  fromRight: boolean;
}

/** [EN] A row's height for a title line height. [CN] 按标题行高计算行高。 */
export function cylCardRowHeight(titleLineHeight: number): number {
  return Math.max(CYL_CARD_ROW_HEIGHT, titleLineHeight + 16);
}

/** [EN] The card above the anchor, or undefined: no rows, or no room. [CN] 锚点上方的卡片；没有行或没有空间时为 undefined。 */
export function cylCardFrame(space: CYLCardSpace, anchor: CYLCardAnchor, rows: number, rowHeight: number): CYLCardFrame | undefined {
  const bottom = anchor.y - CYL_CARD_GAP;
  const room = bottom - space.safeTop - CYL_CARD_TOP_MARGIN;
  if (rows <= 0 || room <= 0) {
    return undefined;
  }
  const width = Math.max(0, Math.min(CYL_CARD_MAX_WIDTH, space.width - space.safeLeft - space.safeRight - CYL_CARD_WINDOW_INSET));
  const middle = anchor.x + anchor.width / 2;
  const x = Math.min(Math.max(middle - width / 2, space.safeLeft + CYL_CARD_SIDE_MARGIN),
    space.width - space.safeRight - CYL_CARD_SIDE_MARGIN - width);
  const full = CYL_CARD_PADDING * 2 + rows * rowHeight;
  const height = Math.min(full, room);
  return {
    x: x, y: bottom - height, width: width, height: height, radius: Math.min(CYL_CARD_MAX_RADIUS, height / 2),
    scrolls: full > room, fromRight: middle > x + width / 2,
  };
}

/** [EN] A rectangle. [CN] 矩形。 */
export interface CYLCardRect {
  x: number;
  y: number;
  width: number;
  height: number;
}

/** [EN] The insets of an avoid area. [CN] 避让区域的边距。 */
export interface CYLCardInsets {
  left: number;
  right: number;
  top: number;
}

/** [EN] The card's room in the window: on each side the larger of the system bars and the display cutout. [CN] 窗口中卡片的可用空间：每侧取系统栏与屏幕挖孔中较大者。 */
export function cylCardSpace(width: number, system: CYLCardInsets, cutout: CYLCardInsets): CYLCardSpace {
  return {
    width: width,
    safeLeft: Math.max(system.left, cutout.left),
    safeRight: Math.max(system.right, cutout.right),
    safeTop: Math.max(system.top, cutout.top),
  };
}

/** [EN] The veil of a `width` x `height` layer: everything but the holes (the bar and the raised PlusButton). [CN] `width` x `height` 图层的蒙层：挖去 TabBar 与凸起的 PlusButton 之外的全部区域。 */
export function cylVeilRects(width: number, height: number, holes: CYLCardRect[]): CYLCardRect[] {
  const clamp = (value: number, most: number) => Math.min(Math.max(value, 0), most);
  const edges: number[] = [0, height];
  for (const hole of holes) {
    edges.push(clamp(hole.y, height), clamp(hole.y + hole.height, height));
  }
  edges.sort((a: number, b: number) => a - b);
  const rects: CYLCardRect[] = [];
  for (let i = 0; i + 1 < edges.length; i++) {
    const top = edges[i];
    const bottom = edges[i + 1];
    if (bottom <= top) {
      continue;
    }
    const cuts = holes.filter((hole: CYLCardRect) => hole.y < bottom && hole.y + hole.height > top)
      .sort((a: CYLCardRect, b: CYLCardRect) => a.x - b.x);
    let left = 0;
    for (const hole of cuts) {
      const start = clamp(hole.x, width);
      if (start > left) {
        rects.push({ x: left, y: top, width: start - left, height: bottom - top });
      }
      left = Math.max(left, clamp(hole.x + hole.width, width));
    }
    if (width > left) {
      rects.push({ x: left, y: top, width: width - left, height: bottom - top });
    }
  }
  return rects;
}

/** [EN] An avoid area's rectangle in the window, in px. [CN] 避让区域在窗口中的矩形（px）。 */
export interface CYLAvoidRect {
  left: number;
  top: number;
  width: number;
  height: number;
}

/**
 * [EN] The insets an avoid area takes from the window's edges: up to its far side, as a display cutout need not touch the edge;
 *      nothing for an empty rectangle.
 * [CN] 避让区域从窗口边缘占去的边距：算到其远端（屏幕挖孔不一定贴边）；空矩形为 0。
 */
export function cylAvoidEdges(left: CYLAvoidRect, right: CYLAvoidRect, top: CYLAvoidRect, windowWidth: number): CYLCardInsets {
  return {
    left: left.width > 0 ? left.left + left.width : 0,
    right: right.width > 0 ? Math.max(0, windowWidth - right.left) : 0,
    top: top.height > 0 ? top.top + top.height : 0,
  };
}

/**
 * [EN] How far this controller's stored places are off the pressed `control`, whose area is of the current layout (the card is
 *      placed by it) and whose top is the row's. 0 for a minimized ball, whose control says nothing about its row.
 * [CN] 本控制器保存的位置与被按下的 `control` 的偏差：控件区域来自当前布局（卡片按它定位），其顶部即行的顶部。缩小成球时控件区域
 *      不代表行的位置，为 0。
 */
export function cylBarShift(row: CYLCardRect, control: CYLCardRect, minimized: boolean): number {
  return minimized ? 0 : control.y - row.y;
}

/**
 * [EN] The shift that still holds: it was measured against the row's place at `openedY`, expanded or minimized. Another state, or a
 *      place reported anew, needs none.
 * [CN] 仍然有效的偏差：它是按行在 `openedY` 处、展开或缩小状态下测得的。状态改变或位置重新上报后不再偏移。
 */
export function cylCardShift(shift: number, openedMinimized: boolean, minimized: boolean, openedY: number, rowY: number): number {
  return openedMinimized === minimized && openedY === rowY ? shift : 0;
}

/** [EN] `rect` moved down by `shift`. [CN] 将 `rect` 下移 `shift`。 */
export function cylBarMoved(rect: CYLCardRect, shift: number): CYLCardRect {
  return { x: rect.x, y: rect.y + shift, width: rect.width, height: rect.height };
}

/**
 * [EN] How far a raised PlusButton stands above the bar (`overhang`), or above the minimized ball of height `ball`: there the
 *      image is moved down by `sink`. An image right above an aligned title stands that much less high; otherwise the image
 *      (of size `image`, moved by `offset`) is centred in the ball.
 * [CN] 凸起的 PlusButton 高出 TabBar 的高度（`overhang`），或高出高度为 `ball` 的缩小球的高度：球内图片下移 `sink`。紧贴对齐标题上方的图片凸起
 *      相应减小；否则图片（尺寸 `image`，偏移 `offset`）在球内居中。
 */
export function cylBallOverhang(overhang: number, minimized: boolean, alignsTitle: boolean, ball: number, image: number,
  offset: number, sink: number): number {
  if (!minimized) {
    return overhang;
  }
  return Math.max(0, alignsTitle ? overhang - sink : -((ball - image) / 2 + offset + sink));
}

/** [EN] What the veil leaves clear depends on. [CN] 决定蒙层挖空区域的输入。 */
export interface CYLVeilBar {
  /** [EN] The bar's container, and the row inside it, in window vp. [CN] TabBar 容器与其中的行（窗口 vp）。 */
  container: CYLCardRect;
  row: CYLCardRect;
  /** [EN] Liquid Glass: the capsule's side margin and height; 0 and 0 for the other styles. [CN] 液态玻璃胶囊的两侧边距与高度；其他样式为 0。 */
  side: number;
  capsuleHeight: number;
  /** [EN] Minimized into a ball: the row is what shows, wherever the layout direction put it. [CN] 缩小成球：以行的实际位置为准（与布局方向无关）。 */
  minimized: boolean;
  plus: CYLCardRect;
  /** [EN] The raised part of a PlusButton that is shown; 0 without one. [CN] 所显示 PlusButton 的凸起高度；没有为 0。 */
  overhang: number;
}

/** [EN] The visible bar and the part of the PlusButton above it. [CN] 可见的 TabBar 与 PlusButton 凸起部分。 */
export function cylBarHoles(bar: CYLVeilBar): CYLCardRect[] {
  let shown: CYLCardRect = bar.row;
  if (!bar.minimized) {
    // [EN] The classic and FlatDesign bar colors run down to the window's end. [CN] 经典与扁平样式的颜色延伸到窗口底部。
    shown = {
      x: bar.container.x + bar.side, y: bar.container.y, width: bar.container.width - 2 * bar.side,
      height: bar.capsuleHeight > 0 ? bar.capsuleHeight : 10000,
    };
  }
  const holes: CYLCardRect[] = [shown];
  if (bar.overhang > 0) {
    // [EN] The ball's slot is moved to its middle by a translation the PlusButton's area does not include. [CN] 球内的槽位由平移移到球心，PlusButton 的区域不含平移。
    const x = bar.minimized ? bar.row.x + bar.row.width / 2 - bar.plus.width / 2 : bar.plus.x;
    holes.push({ x: x, y: shown.y - bar.overhang, width: bar.plus.width, height: bar.overhang });
  }
  return holes;
}
