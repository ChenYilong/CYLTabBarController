/**
 * [EN] The layout rules of docs/PlusButton-Symmetry.md (rules 0 to 3) as pure functions without ArkUI; the cases are in
 *      docs/PlusButton-Symmetry-Cases.json. Tab indexes never count the PlusButton. A reorder changes only the order in which
 *      the bar shows the tabs: every index here is the app's own tab index.
 * [CN] docs/PlusButton-Symmetry.md 的布局规则（规则 0 至 3），不依赖 ArkUI 的纯函数；用例见 docs/PlusButton-Symmetry-Cases.json。
 *      Tab 下标不含 PlusButton。重排只改变 TabBar 的显示顺序：这里的下标都是 App 自己的 Tab 下标。
 */

/** [EN] The slot of the PlusButton, as `CYLPlusButtonPageIndex`. [CN] PlusButton 的槽位，同 `CYLPlusButtonPageIndex`。 */
export const CYL_PLUS_SLOT: number = -1;

/** [EN] The slot of the library's "More". -2 already means "no tab" in the controller. [CN] 库的「更多」槽位；控制器中 -2 已表示「无 Tab」。 */
export const CYL_MORE_SLOT: number = -3;

/** [EN] `plusIndex` is the number of items left of the PlusButton, tabs and "More" counted. [CN] `plusIndex` 为 PlusButton 左侧的项目数。 */
export interface CYLPlusLayout {
  visible: number[];
  more: number[];
  plusIndex: number;
}

/** [EN] What the bar draws, left to right, and the tabs under "More". [CN] TabBar 从左到右绘制的槽位与「更多」下的 Tab。 */
export interface CYLBarSlots {
  slots: number[];
  folded: number[];
}

/** [EN] 0 to n - 1. [CN] 0 到 n - 1。 */
export function cylTabIndexes(count: number): number[] {
  const all: number[] = [];
  for (let i = 0; i < count; i++) {
    all.push(i);
  }
  return all;
}

/** [EN] Rules 0 to 3 for `count` tabs when `capacity` items fit beside the PlusButton (null: no limit). [CN] 规则 0 至 3；`capacity` 为 null 表示无限制。 */
export function cylPlusSymmetryLayout(count: number, capacity: number | null): CYLPlusLayout {
  const n = Math.max(count, 0);
  const all: CYLPlusLayout = { visible: cylTabIndexes(n), more: [], plusIndex: Math.floor(n / 2) };
  if (n < 2 || (capacity !== null && capacity < 2)) {
    return all;
  }
  const limit = capacity === null ? n : Math.min(n, capacity);
  if (n % 2 === 0 && limit === n) {
    return all;
  }
  const items = limit - (limit % 2);
  return { visible: cylTabIndexes(items - 1), more: cylTabIndexes(n).slice(items - 1), plusIndex: items / 2 };
}

/** [EN] The previous release's slot of the PlusButton: the requested index clamped to 0...count, else the middle. [CN] 以前版本的 PlusButton 位置。 */
export function cylPreviousPlusIndex(count: number, requested: number | undefined): number {
  return Math.max(0, Math.min(requested ?? Math.floor(count / 2), count));
}

/**
 * [EN] The bar of the HarmonyOS library (every tab is drawn: no capacity limit). `order` holds the tab indexes in the order
 *      shown. Without a PlusButton, or with `symmetric` false, this is the previous release: the app's order, no "More".
 * [CN] 鸿蒙库的 TabBar（所有 Tab 都绘制，无容量限制）。`order` 为显示顺序中的 Tab 下标。没有 PlusButton 或 `symmetric` 为 false 时与
 *      以前版本相同：App 顺序，没有「更多」。
 */
export function cylBarSlots(order: number[], hasPlusButton: boolean, symmetric: boolean, requested: number | undefined): CYLBarSlots {
  const count = order.length;
  if (!hasPlusButton || !symmetric) {
    const slots = cylTabIndexes(count);
    if (hasPlusButton) {
      slots.splice(cylPreviousPlusIndex(count, requested), 0, CYL_PLUS_SLOT);
    }
    return { slots: slots, folded: [] };
  }
  const layout = cylPlusSymmetryLayout(count, null);
  const slots = layout.visible.map((position: number) => order[position]);
  if (layout.more.length > 0) {
    slots.push(CYL_MORE_SLOT);
  }
  slots.splice(layout.plusIndex, 0, CYL_PLUS_SLOT);
  return { slots: slots, folded: layout.more.map((position: number) => order[position]) };
}

/** [EN] The slot that looks selected: "More" while the selected tab is folded. [CN] 显示为选中的槽位：选中 Tab 被折叠时为「更多」。 */
export function cylShownSelection(selected: number, folded: number[]): number {
  return folded.includes(selected) ? CYL_MORE_SLOT : selected;
}

/**
 * [EN] Mirrors a per-slot width input, slot i with slot n - 1 - i, the larger of the two, when the PlusButton is in the middle
 *      (docs/PlusButton-Symmetry.md, "Centering"); the list as it is otherwise.
 * [CN] PlusButton 居中时镜像每个槽位的宽度输入（第 i 与第 n - 1 - i 个取较大值）；否则原样返回。
 */
export function cylMirroredInputs(values: number[], slots: number[]): number[] {
  if (!cylPlusCentered(slots)) {
    return values;
  }
  return values.map((value: number, i: number) => Math.max(value, values[values.length - 1 - i]));
}

/**
 * [EN] The tab a row stands for: the one at its index while that still has its identifier, else the first with the identifier
 *      (the tabs changed meanwhile); -1: gone. So rows with a repeated or empty identifier choose their own tab.
 * [CN] 行对应的 Tab：其下标处标识未变时即为该 Tab，否则取第一个同标识的 Tab（期间 Tab 已变化）；-1 表示已不存在。因此标识重复或为空的行选中自己的 Tab。
 */
export function cylFindTab(identifiers: string[], index: number, identifier: string): number {
  if (index >= 0 && index < identifiers.length && identifiers[index] === identifier) {
    return index;
  }
  return identifier.length > 0 ? identifiers.indexOf(identifier) : -1;
}

/**
 * [EN] The step of a page swipe: a swipe that moves the content left (`offsetX` below zero) goes to the next tab, and a swipe
 *      to the right to the previous one. In right to left the two change places, as iOS does.
 * [CN] 页面滑动的步长：内容向左（`offsetX` 小于零）切换到下一个 Tab，向右切换到上一个。右到左布局时两者对调，与 iOS 一致。
 */
export function cylSwipeStep(offsetX: number, rightToLeft: boolean): number {
  return (offsetX < 0) !== rightToLeft ? 1 : -1;
}

/**
 * [EN] The tab a page swipe goes to: the next one in `step`'s direction that can be selected, wrapping at the ends; -1 when
 *      there is no other. `order` holds the tab indexes as shown; a `selected` that is not in it (the PlusButton's page) steps as
 *      the first does, and may reach every tab, the first included.
 * [CN] 页面滑动要切换到的 Tab：沿 `step` 方向的下一个可选中 Tab，两端循环；没有其他可选 Tab 时返回 -1。`order` 为按显示顺序排列
 *      的 Tab 下标；`selected` 不在其中时（PlusButton 页面）按第一个的位置移动，且可到达包括第一个在内的所有 Tab。
 */
export function cylSwipeTarget(order: number[], selected: number, step: number, canSelect: (index: number) => boolean): number {
  const count = order.length;
  const at = order.indexOf(selected);
  const from = Math.max(0, at);
  const most = at < 0 ? count : count - 1;
  for (let moved = 1; moved <= most; moved++) {
    const index = order[((from + step * moved) % count + count) % count];
    if (canSelect(index)) {
      return index;
    }
  }
  return -1;
}

/** [EN] The PlusButton's slot is in the middle of `slots`. [CN] PlusButton 的槽位位于 `slots` 正中。 */
export function cylPlusCentered(slots: number[]): boolean {
  return slots.indexOf(CYL_PLUS_SLOT) * 2 === slots.length - 1;
}

/**
 * [EN] The `gifFilePath` tabs whose first frame a row needs: only a bar that folds has rows, and the reorderable sheet lists
 *      every tab.
 * [CN] 行图标需要首帧的 `gifFilePath` Tab：只有折叠的 TabBar 才有行，可重排的面板列出所有 Tab。
 */
export function cylRowStillPaths(gifFilePaths: (string | undefined)[], folds: boolean): string[] {
  const paths: string[] = [];
  for (const path of gifFilePaths) {
    if (folds && path !== undefined && !paths.includes(path)) {
      paths.push(path);
    }
  }
  return paths;
}
