/**
 * [EN] PlusButton symmetry (docs/PlusButton-Symmetry.md, rules 0 to 3): which tabs the bar shows beside the plus button, which fold into
 *      "More", and the plus button's index. Pure functions without any wx API, tested in Node against docs/PlusButton-Symmetry-Cases.json
 *      (test/cyl_plus_layout.test.js).
 *      `N` is the number of tabs, without the plus button; `C` is the number of items the bar can show beside it ("More" counts as one,
 *      null: no limit). The plus button's index is the number of items to its left, tabs and "More" counted; "More" is the last item.
 * [CN] PlusButton 对称（docs/PlusButton-Symmetry.md，规则 0 至 3）：TabBar 在 PlusButton 两侧显示哪些 Tab、哪些折叠进「More」，以及
 *      PlusButton 的索引。纯函数，不调用 wx API，在 Node 中对照 docs/PlusButton-Symmetry-Cases.json 测试
 *      （test/cyl_plus_layout.test.js）。`N` 是 Tab 数（不含 PlusButton）；`C` 是 TabBar 在其旁边能显示的项数（「More」算一项，
 *      null 表示没有限制）。PlusButton 的索引是其左侧的项数（Tab 与「More」都计入）；「More」始终是最后一项。
 */

/**
 * [EN] The style row of the Mini Program (the case table's `miniprogram`): the bar draws every tab, so there is no limit (`C` null).
 * [CN] Mini Program 的样式行（用例表中的 `miniprogram`）：TabBar 绘制所有 Tab，因此没有限制（`C` 为 null）。
 */
const CYL_MINIPROGRAM_STYLE_ROW = Object.freeze({ id: 'miniprogram', capacity: null });

const range = (from, to) => Array.from({ length: Math.max(0, to - from) }, (unused, index) => from + index);

/**
 * [EN] Rules 0 to 3. `{visible, more, plusIndex}`: the tab positions (0 to n - 1, in the app's order, without the plus button) that show and
 *      that fold into "More", and the plus button's index.
 *      0. `C` below 2: no symmetry and no folding, the plus button at floor(N / 2). 1. `N` below 2: the same.
 *      2. `N` even and `N <= C`: every tab shows, the plus button at N / 2.
 *      3. Otherwise `V` is the largest even number not above min(N, C): the first V - 1 tabs show, "More" holds the rest (two tabs or
 *      more) and the plus button is at V / 2.
 * [CN] 规则 0 至 3。`{visible, more, plusIndex}`：显示的 Tab 与折叠进「More」的 Tab 的位置（0 至 n - 1，按 App 的顺序，不含 PlusButton），
 *      以及 PlusButton 的索引。0. `C` 小于 2：不对称、不折叠，PlusButton 位于 floor(N / 2)。1. `N` 小于 2：同上。
 *      2. `N` 为偶数且 `N <= C`：所有 Tab 显示，PlusButton 位于 N / 2。3. 其他情况：`V` 为不超过 min(N, C) 的最大偶数：前 V - 1 个 Tab
 *      显示，「More」容纳其余（至少两个），PlusButton 位于 V / 2。
 */
function layout(n, capacity) {
  const limited = typeof capacity === 'number' && Number.isFinite(capacity);
  if (n < 2 || (limited && capacity < 2)) {
    return { visible: range(0, n), more: [], plusIndex: Math.floor(n / 2) };
  }
  const limit = limited ? Math.min(n, capacity) : n;
  if (n % 2 === 0 && limit === n) {
    return { visible: range(0, n), more: [], plusIndex: n / 2 };
  }
  const v = limit - (limit % 2);
  return { visible: range(0, v - 1), more: range(v - 1, n), plusIndex: v / 2 };
}

/**
 * [EN] The layout of a bar: `symmetric` false is the previous release (every tab shows, the plus button at the requested index when it
 *      is a whole number from 0 to N, else at floor(N / 2)); anything else (true, 'notImplemented', not given) is `layout` for the style
 *      row's capacity, and then no custom index acts, whatever `requestedIndex` and `plusPage` are.
 * [CN] TabBar 的布局：`symmetric` 为 false 时是上一个版本（所有 Tab 显示，请求的索引是 0 至 N 的整数时 PlusButton 位于该索引，否则位于
 *      floor(N / 2)）；其他值（true、'notImplemented'、未给出）是该样式行容量下的 `layout`，此时无论 `requestedIndex` 与 `plusPage` 为何，
 *      都不会有自定义索引生效。
 */
function resolvePlusLayout(n, styleRow, plusPage, requestedIndex, symmetric) {
  if (symmetric === false) {
    const valid = Number.isInteger(requestedIndex) && requestedIndex >= 0 && requestedIndex <= n;
    return { visible: range(0, n), more: [], plusIndex: valid ? requestedIndex : Math.floor(n / 2) };
  }
  return layout(n, styleRow ? styleRow.capacity : null);
}

module.exports = { layout, resolvePlusLayout, CYL_MINIPROGRAM_STYLE_ROW };
