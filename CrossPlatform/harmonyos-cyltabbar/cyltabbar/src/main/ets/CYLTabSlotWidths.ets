/**
 * [EN] Tab slot widths by title width, after the iOS Liquid Glass tab bar: UIKit gives long titles more room, and when they still do not fit,
 *      CYLTabBar cuts the longest first (`cylCutOverflowingTabTitlesIfNeeded`). ArkUI sizes nothing by title here, so the library does both.
 * [CN] 按标题宽度分配 Tab 槽位，参照 iOS 液态玻璃 TabBar：UIKit 给长标题更多空间，仍放不下时 CYLTabBar 从最长的标题开始截断
 *      （`cylCutOverflowingTabTitlesIfNeeded`）。ArkUI 不会按标题分配，因此两步都由本库完成。
 */

/** [EN] The room around a title: iOS keeps at least 2 pt between two titles. [CN] 标题两侧留白：iOS 两个标题之间至少 2 pt。 */
const CYL_TITLE_SLOT_GAP: number = 4;

/** [EN] A slot that gives room away keeps at least this width (vp), the touch target. [CN] 让出空间的槽位至少保留的宽度（触摸目标）。 */
const CYL_MIN_TAB_SLOT_WIDTH: number = 44;

/** [EN] As iOS `cylTitleWidthCapRemovingWidth`: the width to cap the longest of `widths` at, so that `width` is freed. [CN] 与 iOS 相同：为让出 `width`，最长的几项应截到的宽度上限。 */
function cylWidthCapRemovingWidth(widths: number[], width: number): number {
  const sorted = widths.slice().sort((a: number, b: number) => b - a);
  let sum = 0;
  for (let count = 1; count <= sorted.length; count++) {
    sum += sorted[count - 1];
    const next = count < sorted.length ? sorted[count] : 0;
    const cap = (sum - width) / count;
    if (cap >= next) {
      return Math.max(0, cap);
    }
  }
  return 0;
}

/** [EN] Cuts `needs` by `excess`, the longest first; one that reaches its floor stays there and the others give the rest. [CN] 从最长的开始把 `needs` 共削减 `excess`；到达下限的固定在下限，其余承担剩下部分。 */
function cylCapNeeds(needs: number[], floors: number[], excess: number): void {
  let free: number[] = needs.map((_need: number, i: number) => i);
  let left = excess;
  while (left > 0 && free.length > 0) {
    const cap = cylWidthCapRemovingWidth(free.map((i: number) => needs[i]), left);
    const stuck = free.filter((i: number) => floors[i] > cap);
    if (stuck.length === 0) {
      free.forEach((i: number) => {
        needs[i] = Math.min(needs[i], cap);
      });
      return;
    }
    stuck.forEach((i: number) => {
      left -= needs[i] - floors[i];
      needs[i] = floors[i];
    });
    free = free.filter((i: number) => stuck.indexOf(i) < 0);
  }
}

/**
 * [EN] The widths (vp) of the slots of a row `available` wide. `titleWidths` has one entry per slot: the title's width on one line, or a negative
 *      number for the plus button's slot; `iconWidths` has the width of each slot's icon, which a slot that gives room away keeps. Equal while every title fits its equal share. Otherwise the plus slot keeps that share, long titles get
 *      the room short slots can spare, and if that is not enough the longest are capped first (their titles end with an ellipsis).
 * [CN] 宽度为 `available` 的一行中各槽位的宽度（vp）。`titleWidths` 每个槽位一项：标题单行宽度，加号按钮槽位为负数；`iconWidths` 为各槽位图标宽度，
 *      让出空间的槽位保留该宽度。所有标题都放得下时等分。
 *      否则加号槽位保持等分宽度，长标题使用短槽位让出的空间；仍不够时从最长的开始限制宽度（标题以省略号结尾）。
 */
export function cylTabSlotWidths(titleWidths: number[], iconWidths: number[], available: number): number[] {
  const share = available / Math.max(1, titleWidths.length);
  const widths: number[] = titleWidths.map((_title: number) => share);
  if (titleWidths.every((title: number) => title < 0 || title + CYL_TITLE_SLOT_GAP <= share)) {
    return widths;
  }
  const tabs: number[] = [];
  const needs: number[] = [];
  const floors: number[] = [];
  titleWidths.forEach((title: number, position: number) => {
    if (title >= 0) {
      tabs.push(position);
      // [EN] A floor is at most the equal share, so the floors always fit the row. [CN] 下限不超过等分宽度，因此下限总能放下。
      const floor = Math.min(share, Math.max(CYL_MIN_TAB_SLOT_WIDTH, (iconWidths[position] ?? 0) + CYL_TITLE_SLOT_GAP));
      floors.push(floor);
      needs.push(Math.max(title + CYL_TITLE_SLOT_GAP, floor));
    }
  });
  const excess = needs.reduce((sum: number, need: number) => sum + need, 0) - share * tabs.length;
  if (excess > 0) {
    cylCapNeeds(needs, floors, excess);
  }
  const demand = needs.reduce((sum: number, need: number) => sum + Math.max(0, need - share), 0);
  // [EN] Short slots give in proportion to what they can spare above their floor or title. [CN] 短槽位按各自可让出的空间等比让出。
  const spare = needs.reduce((sum: number, need: number) => sum + Math.max(0, share - need), 0);
  tabs.forEach((position: number, i: number) => {
    widths[position] = needs[i] >= share ? needs[i] : share - (spare > 0 ? demand * (share - needs[i]) / spare : 0);
  });
  return widths;
}
