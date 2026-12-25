/**
 * [EN] The tab order rules of docs/More-Sheet.md ("Order model") as pure functions over tab identifiers, without ArkUI; the
 *      cases are in docs/More-Sheet-Cases.json. `slots` is the number of tabs with a bar slot, `locked` the number of first
 *      tabs that do not move. Positions are row positions of `cylMoreSheetRows`, the divider counted. The PlusButton is
 *      never in a list. No function changes a list it is given.
 * [CN] docs/More-Sheet.md「Order model」的 Tab 顺序规则：只处理 Tab 标识的纯函数，不依赖 ArkUI；用例见 docs/More-Sheet-Cases.json。
 *      `slots` 是占有栏位的 Tab 数，`locked` 是固定不动的前若干个 Tab。位置是 `cylMoreSheetRows` 中的行位置，分隔行计入。
 *      列表中不含 PlusButton。任何函数都不修改传入的列表。
 */

/** [EN] The bar of a symmetric layout: tabs with a slot, whether there is "More", tabs in it. [CN] 对称布局的栏：占栏位的 Tab 数、是否有「更多」、折叠的 Tab 数。 */
export interface CYLMoreSheetSlots {
  slots: number;
  hasMore: boolean;
  folded: number;
}

/** [EN] One row of the sheet's list; `split` is the divider and has no identifier. [CN] 面板列表的一行；`split` 为分隔行，没有标识。 */
export interface CYLMoreSheetRow {
  kind: 'locked' | 'bar' | 'split' | 'folded';
  identifier: string;
}

/** [EN] What "More" would show for the folded badges; reference only, see `cylMoreSheetBadge`. [CN] 折叠 Tab 角标在「更多」上的汇总；仅作参考。 */
export interface CYLMoreSheetBadge {
  kind: 'none' | 'dot' | 'number';
  value?: number;
}

function cylClamp(value: number, low: number, high: number): number {
  return Math.min(Math.max(value, low), high);
}

/**
 * [EN] Rules 0 to 3 of docs/PlusButton-Symmetry.md for `count` tabs when `capacity` items fit beside the PlusButton (null:
 *      no limit, the HarmonyOS bar today). Only the count; the layout is CYLPlusSymmetry.ts.
 * [CN] docs/PlusButton-Symmetry.md 的规则 0 至 3：`count` 个 Tab、PlusButton 之外可显示 `capacity` 项（null 表示无限制，即目前的
 *      鸿蒙栏）。这里只计算数量；布局见 CYLPlusSymmetry.ts。
 */
export function cylMoreSheetSlotsFor(count: number, capacity: number | null): CYLMoreSheetSlots {
  const n = Math.max(count, 0);
  const all: CYLMoreSheetSlots = { slots: n, hasMore: false, folded: 0 };
  if (n < 2 || (capacity !== null && capacity < 2)) {
    return all;
  }
  const limit = capacity === null ? n : Math.min(n, capacity);
  if (n % 2 === 0 && limit === n) {
    return all;
  }
  const slots = limit - (limit % 2) - 1;
  return { slots: slots, hasMore: true, folded: n - slots };
}

export function cylMoreSheetEffectiveLocked(locked: number, slots: number, count: number): number {
  return cylClamp(locked, 0, Math.min(Math.max(slots, 0), count));
}

/**
 * [EN] Whether every tab has a non-empty identifier and none repeats (case-sensitive). Pass the explicit
 *      CYLTabBarItemIdentifier of each tab: not `cyl_tabBarItemIdentifiers`, which fills in the position.
 * [CN] 是否每个 Tab 都有非空且不重复（区分大小写）的标识。应传入各 Tab 显式设置的 CYLTabBarItemIdentifier，不要传
 *      `cyl_tabBarItemIdentifiers`（它会用位置补齐）。
 */
export function cylMoreSheetEligible(current: Array<string | null | undefined>): boolean {
  const seen = new Set<string>();
  for (const identifier of current) {
    if (typeof identifier !== 'string' || identifier.length === 0 || seen.has(identifier)) {
      return false;
    }
    seen.add(identifier);
  }
  return true;
}

/**
 * [EN] The order to show: the locked tabs of `current`, then the entries of `saved` that are still tabs, then every other
 *      tab. Anything but an array gives `current`; entries that are not tabs, and repeats, are dropped. Restore is
 *      `cylMoreSheetDecode(null, …)`.
 * [CN] 要显示的顺序：`current` 中固定的 Tab，然后是 `saved` 中仍然存在的项，最后是其余 Tab。不是数组时得到 `current`；非 Tab 项与重复项
 *      被丢弃。还原即 `cylMoreSheetDecode(null, …)`。
 */
export function cylMoreSheetDecode(saved: Object | null | undefined, current: string[], locked: number): string[] {
  const result: string[] = current.slice(0, cylClamp(locked, 0, current.length));
  const seen = new Set<string>(result);
  const known = new Set<string>(current);
  const entries: Object[] = Array.isArray(saved) ? saved as Object[] : [];
  for (const entry of entries.concat(current)) {
    if (typeof entry === 'string' && known.has(entry) && !seen.has(entry)) {
      result.push(entry);
      seen.add(entry);
    }
  }
  return result;
}

/** [EN] The stored text as a value; null when there is none or it is not JSON. [CN] 存储文本解析出的值；没有或不是 JSON 时为 null。 */
export function cylMoreSheetParse(raw: string | null | undefined): Object | null {
  if (raw === null || raw === undefined) {
    return null;
  }
  try {
    return JSON.parse(raw) as Object | null;
  } catch (e) {
    return null;
  }
}

export function cylMoreSheetDecodeRaw(raw: string | null | undefined, current: string[], locked: number): string[] {
  return cylMoreSheetDecode(cylMoreSheetParse(raw), current, locked);
}

export function cylMoreSheetRows(order: string[], slots: number, locked: number): CYLMoreSheetRow[] {
  const barCount = cylClamp(slots, 0, order.length);
  const lockedCount = cylClamp(locked, 0, barCount);
  const rows: CYLMoreSheetRow[] = [];
  order.forEach((identifier: string, index: number) => {
    if (index === barCount) {
      rows.push({ kind: 'split', identifier: '' });
    }
    const unlocked = index < barCount ? 'bar' : 'folded';
    rows.push({ kind: index < lockedCount ? 'locked' : unlocked, identifier: identifier });
  });
  return rows;
}

/** [EN] The order after the row at `from` takes the place of the row at `to`; null when that move is not allowed. [CN] `from` 行取得 `to` 行位置后的顺序；不允许时为 null。 */
export function cylMoreSheetMove(order: string[], from: number, to: number, slots: number, locked: number): string[] | null {
  const barCount = cylClamp(slots, 0, order.length);
  const lockedCount = cylClamp(locked, 0, barCount);
  const hasSplit = barCount < order.length;
  const length = order.length + (hasSplit ? 1 : 0);
  const inList = (position: number): boolean => Number.isInteger(position) && position >= 0 && position < length;
  if (!inList(from) || !inList(to) || (hasSplit && (from === barCount || to === barCount))) {
    return null;
  }
  const orderIndex = (position: number): number => hasSplit && position > barCount ? position - 1 : position;
  const source = orderIndex(from);
  if (source < lockedCount) {
    return null;
  }
  const next = order.slice();
  const held = next.splice(source, 1)[0];
  next.splice(Math.max(orderIndex(to), lockedCount), 0, held);
  return next;
}

/**
 * [EN] `cylMoreSheetMove` for a platform reorder, such as a List's `onMove`, which moves the divider row aside: a row that
 *      ends on the divider's own place has moved across it.
 * [CN] 供系统拖动排序（如 List 的 `onMove`）使用的 `cylMoreSheetMove`：拖动时分隔行会让位，行落在分隔行原位置即表示越过了它。
 */
export function cylMoreSheetMoveNative(order: string[], from: number, to: number, slots: number, locked: number): string[] | null {
  const barCount = cylClamp(slots, 0, order.length);
  let target = to;
  if (barCount < order.length && to === barCount && from !== barCount) {
    target = from < barCount ? barCount + 1 : barCount - 1;
  }
  return cylMoreSheetMove(order, from, target, slots, locked);
}

export function cylMoreSheetIsDefault(order: string[], current: string[]): boolean {
  return order.length === current.length && order.every((identifier: string, i: number) => identifier === current[i]);
}

/** [EN] Whether `identifier` is a tab without a bar slot. [CN] `identifier` 是否是没有栏位的 Tab。 */
export function cylMoreSheetIsFolded(order: string[], identifier: string, slots: number): boolean {
  const index = order.indexOf(identifier);
  return index >= 0 && index >= cylClamp(slots, 0, order.length);
}

// [EN] The sheet drags with the List's own drag and steps with `cylMoreSheetMoveStep` for the screen reader; "More" keeps a dot,
//      as on iOS, so `cylMoreSheetTarget` and `cylMoreSheetBadge` are here for the shared cases only.
// [CN] 面板使用 List 自带的拖动排序，屏幕朗读时用 `cylMoreSheetMoveStep` 逐步移动；「更多」与 iOS 一样只显示圆点，因此
//      `cylMoreSheetTarget` 与 `cylMoreSheetBadge` 仅供共享用例使用。

/** [EN] One place earlier (-1) or later (1), across the divider too. [CN] 前移（-1）或后移（1）一位，可越过分隔行。 */
export function cylMoreSheetMoveStep(order: string[], index: number, delta: number, locked: number): string[] | null {
  const lockedCount = cylClamp(locked, 0, order.length);
  const target = index + delta;
  if (!Number.isInteger(index) || Math.abs(delta) !== 1 || index < lockedCount || index >= order.length
    || target < lockedCount || target >= order.length) {
    return null;
  }
  const next = order.slice();
  next[index] = order[target];
  next[target] = order[index];
  return next;
}

/** [EN] The row a hand-dragged row (its top at `top`) takes, from the row heights. [CN] 按行高计算手动拖动行（顶部在 `top`）应占的行。 */
export function cylMoreSheetTarget(heights: number[], splitIndex: number | null, locked: number, from: number, top: number): number {
  let edge = 0;
  let best = from;
  heights.forEach((height: number, index: number) => {
    const middle = edge + height / 2;
    edge += height;
    if (index === from || index === splitIndex || index < locked) {
      return;
    }
    if (index < from && top < middle) {
      best = Math.min(best, index);
    }
    if (index > from && top + heights[from] > middle) {
      best = Math.max(best, index);
    }
  });
  return best;
}

export function cylMoreSheetBadge(order: string[], slots: number, badges: Record<string, string>): CYLMoreSheetBadge {
  const badged = Object.keys(badges);
  let sum = 0;
  let dot = false;
  for (const identifier of order.slice(cylClamp(slots, 0, order.length))) {
    if (!badged.includes(identifier)) {
      continue;
    }
    const value = badges[identifier];
    if (/^\d+$/.test(value)) {
      sum += Number.parseInt(value, 10);
    } else {
      dot = true;
    }
  }
  if (dot) {
    return { kind: 'dot' };
  }
  return sum > 0 ? { kind: 'number', value: sum } : { kind: 'none' };
}

/** [EN] What a sheet row shows of its tab; a change of any of it draws the row again. [CN] 面板行显示的 Tab 内容；任一变化都会重绘该行。 */
export function cylSheetRowState(title: string, spokenName: string, image: string, dot: boolean, badge: string,
  enabled: boolean): string {
  return JSON.stringify([title, spokenName, image, dot, badge, enabled]);
}
