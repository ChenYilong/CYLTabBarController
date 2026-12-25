/**
 * [EN] The tab order rules of docs/More-Sheet.md ("Order model") as pure functions over tab identifiers, with no wx and no
 *      component: the cases are in docs/More-Sheet-Cases.json (shared by every platform), the iOS reference is
 *      `CYLTabOrder.swift`. `slots` is the number of tabs that have a bar slot, `locked` the number of first tabs that do not move.
 *      A position is a row position of `rows`, the divider row counted. Run in the WeChat DevTools simulator through the More sheet (MP3, MP10), unverified on a device.
 * [CN] docs/More-Sheet.md「Order model」的 Tab 顺序规则：只处理 Tab 标识的纯函数，不依赖 wx 与组件；用例见 docs/More-Sheet-Cases.json
 *      （各平台共享），iOS 参考实现是 `CYLTabOrder.swift`。`slots` 是占有栏位的 Tab 数，`locked` 是固定不动的前若干个 Tab。
 *      位置是 `rows` 中的行位置，分隔行计入。已通过 More 面板在微信开发者工具模拟器中运行（MP3、MP10），尚未在真机上验证。
 */
'use strict';

// [EN] Keeps `value` between `low` and `high`. [CN] 把 `value` 限制在 `low` 与 `high` 之间。
const clamp = (value, low, high) => Math.min(Math.max(value, low), high);

// [EN] The layout of the symmetric bar (docs/PlusButton-Symmetry.md): which tabs are shown and which fold into "More".
//      `capacity` is how many items fit, or null when there is no limit. Fewer than two tabs or room for fewer than two items
//      never folds; an even count that fits is shown whole; otherwise the shown count is even and "More" takes the place of the last one.
// [CN] 对称栏的布局：哪些 Tab 显示、哪些折叠进「More」。`capacity` 是能放下的项数，没有限制时为 null。
//      少于两个 Tab 或放不下两项时不折叠；放得下的偶数个全部显示；否则显示的数量为偶数，且「More」占用最后一项的位置。
function layout(count, capacity) {
  const all = Array.from({ length: count }, (_, i) => i);
  if (count < 2 || (capacity !== null && capacity !== undefined && capacity < 2)) {
    return { visible: all, folded: [] };
  }
  const fits = capacity === null || capacity === undefined ? count : Math.min(count, capacity);
  if (count % 2 === 0 && fits === count) {
    return { visible: all, folded: [] };
  }
  const shown = fits - (fits % 2);
  return { visible: all.slice(0, shown - 1), folded: all.slice(shown - 1) };
}

// [EN] The number of tabs with a bar slot, whether "More" exists, and how many tabs it holds, for `count` tabs and the item capacity.
// [CN] `count` 个 Tab、在给定栏容量下：占有栏位的 Tab 数、是否有「More」、「More」里有几个 Tab。
function slotsFor(count, capacity) {
  const { visible, folded } = layout(count, capacity);
  return { slots: visible.length, hasMore: folded.length > 0, folded: folded.length };
}

// [EN] How many of the first tabs really stay put: never more than the slots, never more than the tabs. [CN] 真正固定的前几个 Tab 数：不超过栏位数，也不超过 Tab 数。
function effectiveLocked(locked, slots, count) {
  return clamp(locked, 0, Math.min(Math.max(slots, 0), count));
}

// [EN] Whether every tab has a non-empty string identifier and none repeats (the case of a sheet with a drag; otherwise a plain list).
// [CN] 是否每个 Tab 都有非空的字符串标识且互不重复（满足时面板才可拖动，否则是普通列表）。
function eligible(current) {
  const ids = current.filter((id) => typeof id === 'string' && id.length > 0);
  return ids.length === current.length && new Set(ids).size === ids.length;
}

// [EN] The order to show: the locked tabs of `current`, then the entries of `saved` that are still tabs (each once, in the saved
//      order), then every other tab in the app's order. `saved` is whatever was stored: anything but an array is the app's order, and
//      entries that are not strings are skipped. It never writes anything.
// [CN] 要显示的顺序：`current` 中固定的 Tab，然后是 `saved` 中仍然存在的项（各一次，按保存的顺序），最后是其余 Tab（按 App 的顺序）。
//      `saved` 是存储的任意内容：不是数组时就是 App 自己的顺序，非字符串项被跳过。本函数不写入任何东西。
function decode(saved, current, locked) {
  const order = current.slice(0, clamp(locked, 0, current.length));
  const placed = new Set(order);
  const known = new Set(current);
  const entries = Array.isArray(saved) ? saved.filter((id) => typeof id === 'string') : [];
  for (const id of entries.concat(current)) {
    if (known.has(id) && !placed.has(id)) {
      order.push(id);
      placed.add(id);
    }
  }
  return order;
}

// [EN] `decode` for the stored text: text that is no JSON, or that is missing, gives the app's order. [CN] 对存储文本的 `decode`：不是 JSON 或没有文本时得到 App 自己的顺序。
function decodeRaw(raw, current, locked) {
  let saved = null;
  if (typeof raw === 'string') {
    try {
      saved = JSON.parse(raw);
    } catch (error) {
      saved = null;
    }
  }
  return decode(saved, current, locked);
}

// [EN] The app's own order, the one "Restore" shows. [CN] App 自己的顺序，即「还原」所显示的顺序。
function reset(current, locked) {
  return decode(null, current, locked);
}

// [EN] The rows of the list: `locked:id` for the first tabs, `bar:id` for the other tabs with a slot, one `split` row (the divider)
//      where the slots end when some tab is folded, then `folded:id`. [CN] 列表的行：前几个 Tab 为 `locked:id`，其余有栏位的为 `bar:id`，
//      有折叠 Tab 时在栏位结束处有一行 `split`（分隔行），之后是 `folded:id`。
function rows(order, slots, locked) {
  const bar = clamp(slots, 0, order.length);
  const pinned = clamp(locked, 0, bar);
  const list = [];
  order.forEach((id, index) => {
    if (index === bar) {
      list.push('split');
    }
    let zone = 'folded';
    if (index < pinned) {
      zone = 'locked';
    } else if (index < bar) {
      zone = 'bar';
    }
    list.push(`${zone}:${id}`);
  });
  return list;
}

// [EN] The order after the row at `from` takes the place of the row at `to` (row positions, the divider counted); null when the move is
//      not allowed: a position out of range, the divider moved or dropped on, or a locked row moved. A drop above the locked rows goes to the
//      first place after them. [CN] `from` 行取得 `to` 行位置后的顺序（行位置，分隔行计入）；不允许时返回 null：位置越界、移动分隔行或落在分隔行上、
//      移动固定行。落在固定行之上时放到固定行之后的第一个位置。
function move(order, from, to, slots, locked) {
  const bar = clamp(slots, 0, order.length);
  const pinned = clamp(locked, 0, bar);
  const divider = bar < order.length;
  const length = order.length + (divider ? 1 : 0);
  const inRange = (p) => Number.isInteger(p) && p >= 0 && p < length;
  if (!inRange(from) || !inRange(to) || (divider && (from === bar || to === bar))) {
    return null;
  }
  const indexOf = (p) => (divider && p > bar ? p - 1 : p);
  const source = indexOf(from);
  if (source < pinned) {
    return null;
  }
  const next = order.slice();
  const [moved] = next.splice(source, 1);
  next.splice(Math.max(indexOf(to), pinned), 0, moved);
  return next;
}

// [EN] One place earlier (-1) or later (1) in the order, across the divider too; null when not allowed. For a step action of a screen reader.
// [CN] 在顺序中前移（-1）或后移（1）一位，可越过分隔行；不允许时返回 null。供读屏的步进操作使用。
function moveStep(order, index, delta, locked) {
  const pinned = clamp(locked, 0, order.length);
  const to = index + delta;
  if (!Number.isInteger(index) || index < pinned || index >= order.length || Math.abs(delta) !== 1 || to < pinned || to >= order.length) {
    return null;
  }
  const next = order.slice();
  next[index] = order[to];
  next[to] = order[index];
  return next;
}

// [EN] `move` for a reorder control that shifts the divider while dragging: a drop on the divider's own place is the move across it.
// [CN] 供拖动时会让分隔行移位的排序控件使用的 `move`：落在分隔行原位置即表示越过分隔行。
function moveNative(order, from, to, slots, locked) {
  const bar = clamp(slots, 0, order.length);
  const across = bar < order.length && to === bar && from !== bar;
  let drop = to;
  if (across) {
    drop = from < bar ? bar + 1 : bar - 1;
  }
  return move(order, from, drop, slots, locked);
}

// [EN] The row a dragged row takes, from the row heights (`heights` has the divider row too, at `splitIndex`, or null without one):
//      the dragged row (its top at `top`) passes a row when its edge crosses that row's middle; the locked rows and the divider are never taken.
//      For a drag written by hand. [CN] 被拖动行应占的行，按行高计算（`heights` 含分隔行，位于 `splitIndex`，没有时为 null）：被拖动行（顶部在 `top`）
//      的边缘越过某行的中线就越过该行；固定行与分隔行不会被占用。供手写拖动使用。
function target(heights, splitIndex, locked, from, top) {
  let edge = 0;
  let best = from;
  heights.forEach((height, index) => {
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

// [EN] Whether two orders are the same list. [CN] 两个顺序是否是同一个列表。
function sameOrder(a, b) {
  return a.length === b.length && a.every((id, index) => id === b[index]);
}

// [EN] Whether `order` is the app's own order (then "Restore" is hidden and nothing is stored). [CN] `order` 是否就是 App 自己的顺序（此时不显示「还原」，也不存储）。
function isDefault(order, current) {
  return sameOrder(order, current);
}

// [EN] Whether the tab `id` is in the order and has no bar slot (is folded into "More"). [CN] 标识为 `id` 的 Tab 是否在顺序中且没有栏位（折叠进了「More」）。
function isFolded(order, id, slots) {
  const index = order.indexOf(id);
  return index >= 0 && index >= clamp(slots, 0, order.length);
}

// [EN] The badge the folded tabs add up to: none, a dot when any badge is not a number, otherwise the sum of the counts above zero.
//      (Only the shared case file uses it: the bar of the Mini Program shows a dot on "More" for any folded badge.)
// [CN] 折叠 Tab 的角标合计：无；只要有一个角标不是数字就是圆点；否则是大于 0 的数字之和。（只有共用的用例文件使用它：小程序的 TabBar 对任何折叠的角标都在「More」上显示圆点。）
function moreBadge(order, slots, badges) {
  let sum = 0;
  let dot = false;
  let any = false;
  order.slice(clamp(slots, 0, order.length)).forEach((id) => {
    const badge = Object.prototype.hasOwnProperty.call(badges, id) ? badges[id] : undefined;
    if (badge === undefined || badge === null) {
      return;
    }
    if (/^\d+$/.test(badge)) {
      const count = Number.parseInt(badge, 10);
      if (count > 0) {
        sum += count;
        any = true;
      }
    } else {
      dot = true;
      any = true;
    }
  });
  if (!any) {
    return { kind: 'none' };
  }
  return dot ? { kind: 'dot' } : { kind: 'number', value: sum };
}

module.exports = {
  slotsFor,
  effectiveLocked,
  eligible,
  decode,
  decodeRaw,
  reset,
  rows,
  move,
  moveStep,
  moveNative,
  target,
  sameOrder,
  isDefault,
  isFolded,
  moreBadge
};
