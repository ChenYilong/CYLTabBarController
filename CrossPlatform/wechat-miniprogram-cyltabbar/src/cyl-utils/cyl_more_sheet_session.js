/**
 * [EN] The state of the tab order of the More sheet, with no wx and no component (docs/More-Sheet.md, "Saving and applying"):
 *      the order is read from the store when the tabs are set, never written by a read; a move that changes the order saves it
 *      (the app's own order is stored as nothing) and reports it once; the order shows in the bar only after the sheet is gone; a tab keeps
 *      its own data (title, icon, badge, animation) because tabs are paired by identifier; the finishing step of the sheet runs once.
 *      `storage` is `{ get(key), set(key, text), remove(key) }` (on the Mini Program the wx storage, synchronously); an empty `key`
 *      stores nothing. The default key of the component is `cyl.tabOrder.cyl-tab-bar` and the report callback sends the event `reorder`
 *      (README, docs/More-Sheet.md). Run in the WeChat DevTools simulator, unverified on a device.
 * [CN] 「更多」面板的 Tab 顺序状态，不依赖 wx 与组件（docs/More-Sheet.md「Saving and applying」）：设置 Tab 时从存储读取顺序，读取从不写入；
 *      改变顺序的移动会保存（App 自己的顺序存为「无」）并只报告一次；顺序只在面板消失之后才显示在栏上；Tab 按标识配对，因此保留自己的数据
 *      （标题、图标、角标、动画）；面板的收尾步骤只执行一次。`storage` 为 `{ get(key), set(key, text), remove(key) }`（小程序里是同步的 wx 存储）；
 *      `key` 为空则不存储。组件的默认键是 `cyl.tabOrder.cyl-tab-bar`，报告回调发出事件 `reorder`（README、docs/More-Sheet.md）。已在微信开发者工具模拟器中运行，尚未在真机上验证。
 */
'use strict';

const order = require('./cyl_more_sheet_order');

// [EN] The default storage key of the component (README, docs/More-Sheet.md). [CN] 组件的默认存储键（README、docs/More-Sheet.md）。
const DEFAULT_ORDER_KEY = 'cyl.tabOrder.cyl-tab-bar';

function createOrderSession(options) {
  const { storage, enabled = true, locked = 1, onReorder, onFinish } = options;
  let key = options.key === undefined ? DEFAULT_ORDER_KEY : options.key;
  let tabs = [];            // [EN] the app's tabs, in the app's order. [CN] App 的 Tab，按 App 的顺序。
  let slots = 0;            // [EN] the tabs with a bar slot (from the installed More). [CN] 占有栏位的 Tab 数（来自已安装的 More）。
  let pending = null;       // [EN] the order of the list while the sheet is up, or null. [CN] 面板打开期间列表的顺序，或 null。
  let applied = [];         // [EN] the order of the bar. [CN] 栏上的顺序。
  let plain = true;         // [EN] no drag: a plain list. [CN] 不可拖动：普通列表。
  let opened = false;

  const current = () => tabs.map((tab) => tab.identifier);
  const lockedCount = () => order.effectiveLocked(locked, slots, tabs.length);
  const byIdentifier = (id) => tabs.find((tab) => tab.identifier === id);
  const stored = () => (key && storage ? storage.get(key) : undefined);
  const shownFor = (list) => list.map(byIdentifier);

  // [EN] Whether the store holds a readable saved order: a text that parses to a list. [CN] 存储中是否有可读的已保存顺序：能解析为列表的文本。
  function savedOrderExists() {
    const text = stored();
    if (typeof text !== 'string' || !text) {
      return false;
    }
    try {
      return Array.isArray(JSON.parse(text));
    } catch (error) {
      return false;
    }
  }

  // [EN] Saves a changed order, or removes the text when it is the app's own order. [CN] 保存改变后的顺序；就是 App 自己的顺序时删除文本。
  function save(list) {
    if (!key || !storage) {
      return;
    }
    if (order.isDefault(list, current())) {
      storage.remove(key);
    } else {
      storage.set(key, JSON.stringify(list));
    }
  }

  // [EN] The app sets its tabs (also again while the sheet is up). Returns the tabs of the bar. A sheet that is up closes first, whatever the new tabs are (one
  //      finishing step, also for a plain list). The stored order applies only when a tab folds: with no "More" there is no sheet to restore it from, and the text
  //      stays in storage, unused. With no key the order the sheet reported is dropped. [CN] App 设置 Tab（面板打开时也可能再次设置）。返回栏上的 Tab。打开的面板先关闭，
  //      无论新的 Tab 是什么（一次收尾步骤，普通列表也一样）。存储的顺序只在有 Tab 折叠时应用：没有「More」就没有可以还原的面板，文本留在存储中，不被使用。没有键时，面板已报告的顺序被丢弃。
  function setTabs(next, slotCount) {
    const wasOpen = opened;
    tabs = next.slice();
    slots = slotCount;
    plain = !enabled || !order.eligible(tabs.map((tab) => tab.identifier));
    opened = false;
    pending = null;
    const now = current();
    applied = !plain && key && slots < tabs.length ? order.decodeRaw(stored(), now, lockedCount()) : now.slice();
    if (wasOpen && onFinish) {
      onFinish('tabsSet');
    }
    return shown();
  }

  const shown = () => (plain ? tabs : shownFor(applied));
  const reorderable = () => !plain;
  // [EN] Why the list is plain: '' when it is not, 'off' with reordering off, else 'identifiers' (a tab without its own explicit identifier). [CN] 列表为何是普通列表：不是时为 ''，关闭排序为 'off'，否则为 'identifiers'（有 Tab 没有自己的显式标识）。
  const plainReason = () => {
    if (!plain) {
      return '';
    }
    return enabled ? 'identifiers' : 'off';
  };
  const isOpen = () => opened;

  // [EN] The sheet opens unless it is open or a card or a dialog is up. [CN] 面板打开，除非已经打开，或有卡片或对话框。
  function open(state) {
    if (opened || state?.blocked) {
      return false;
    }
    opened = true;
    pending = plain ? null : applied.slice();
    return true;
  }

  // [EN] A move of row `from` to row `to` of the list; false when it is not allowed or changes nothing (no save, no report).
  // [CN] 把列表的 `from` 行移到 `to` 行；不允许或没有变化时返回 false（不保存，不报告）。
  function moveRow(from, to) {
    if (!opened || plain || !pending) {
      return false;
    }
    const next = order.move(pending, from, to, slots, lockedCount());
    if (!next || order.sameOrder(next, pending)) {
      return false;
    }
    pending = next;
    save(next);
    if (onReorder) {
      onReorder(next.slice());
    }
    return true;
  }

  // [EN] The one finishing step, whatever way the sheet ends: it applies the order to the bar and runs once. Returns the tabs of the bar, or null
  //      when the sheet was not up. [CN] 唯一的收尾步骤，无论面板以何种方式结束：把顺序应用到栏上，只执行一次。返回栏上的 Tab；面板未打开时返回 null。
  function finish(route) {
    if (!opened) {
      return null;
    }
    opened = false;
    if (!plain && pending) {
      applied = pending;
    }
    pending = null;
    if (onFinish) {
      onFinish(route);
    }
    return shown();
  }

  // [EN] Restore: clears the stored order and shows the app's own order; reports once, and only when the order changed. With the sheet up the bar
  //      follows after it is gone. [CN] 还原：清除存储的顺序并显示 App 自己的顺序；只在顺序改变时报告一次。面板打开时，栏在面板消失后跟随。
  function reset() {
    // [EN] A saved order that existed counts as a change, also when the bar already shows the app's own order; text that is no list is no saved order.
    //      The saved text goes whatever the switch and the identifiers are (an explicit reset clears it; a plain list shows the app's order anyway). [CN] 存在过已保存的顺序就算有变化，
    //      即使栏上已经显示 App 自己的顺序；不是列表的文本不算已保存的顺序。无论开关与标识如何，保存的文本都会被清除（显式还原会清除它；普通列表本来就显示 App 的顺序）。
    const hadSaved = savedOrderExists();
    if (key && storage) {
      storage.remove(key);
    }
    // [EN] With no tabs yet (a bar before its configuration) there is no order to report. [CN] 还没有 Tab（配置到达之前的 TabBar）时没有可报告的顺序。
    if (!tabs.length || !order.eligible(current())) {
      return false;
    }
    const app = order.reset(current(), lockedCount());
    const before = opened && pending ? pending : applied;
    if (!plain) {
      if (opened) {
        pending = app;
      } else {
        applied = app;
      }
    }
    if (!hadSaved && order.sameOrder(before, app)) {
      return false;
    }
    if (onReorder) {
      onReorder(app.slice());
    }
    return true;
  }

  // [EN] The key became empty while the bar shows an order: nothing is read or written from now on, and the order stays until the tabs are set again (the text stays under the old key).
  //      [CN] 键变成了空键，而栏正显示着某个顺序：此后不再读取也不写入，顺序保持到再次设置 Tab 为止（文本留在旧键之下）。
  function stopStoring() {
    key = '';
  }

  // [EN] The bar position of the tab `id` (by identity), or -1. [CN] 标识为 `id` 的 Tab 在栏上的位置（按标识），没有时为 -1。
  function selectedPosition(id) {
    return shown().findIndex((tab) => tab.identifier === id);
  }

  // [EN] The app's tabs again with the same identifiers and slots (a new copy, a changed title or badge): each tab's data is replaced and nothing
  //      else moves: the sheet stays up, the order stays. Returns the tabs of the bar. [CN] App 再次给出相同标识与栏位的 Tab（新的副本、改变的标题或角标）：
  //      各 Tab 的数据被替换，其他都不动：面板保持打开，顺序不变。返回栏上的 Tab。
  function refresh(next) {
    tabs = next.slice();
    return shown();
  }

  // [EN] The tabs of the sheet's list in their order: the order being edited while the sheet is up, else the bar's. [CN] 面板列表中的 Tab（按其顺序）：面板打开时是正在编辑的顺序，否则是栏上的顺序。
  function listTabs() {
    return plain || !opened || !pending ? shown() : shownFor(pending);
  }

  // [EN] Whether "Restore" shows: the list's order differs from the app's own. [CN] 是否显示「还原」：列表的顺序与 App 自己的不同。
  function canRestore() {
    return !plain && !order.isDefault(opened && pending ? pending : applied, current());
  }

  // [EN] The tabs with a bar slot, as the owner gave them. [CN] 占有栏位的 Tab 数，即所有者给出的数字。
  const slotCount = () => slots;

  return { setTabs, refresh, shown, listTabs, canRestore, slotCount, reorderable, plainReason, isOpen, open, moveRow, finish, reset, stopStoring, selectedPosition };
}

module.exports = { createOrderSession, DEFAULT_ORDER_KEY };
