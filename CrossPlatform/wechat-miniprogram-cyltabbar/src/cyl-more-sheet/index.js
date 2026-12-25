/**
 * [EN] cyl-more-sheet (docs/More-Sheet.md): the page-sheet list of the library's "More": a grabber, the title,
 *      Done on the trailing side and Restore on the leading side only while the order differs from the app's own, an explainer, then the rows
 *      in the order of `items`: the locked first row (lock and "Pinned", no grip), the rows that take the bar's slots, the divider row "Not in the bar"
 *      (a header: it cannot be moved or chosen) and the folded rows. It is always in edit mode: a grip on each movable row, dragged with a hand-written
 *      touch handler (the grip's touchmove) driven by the model's `target`, because a Mini Program has no list that reorders by itself. With no unique
 *      identifiers, or with reordering off (`reorderable` false) it is a plain list of the folded tabs: no grip, no divider, no explainer, no Restore.
 *      The component keeps no order of its own: the owner sets `items`, `slots`, `locked`, and gets `reorder` ({from, to}, row positions with
 *      the divider counted), `restore`, `close` ({route}: 'done', 'dismiss' or 'choose') and, after `close`, `choose` ({identifier, position}: the place of the tab in `items`, which tells tabs with no or a repeated identifier apart).
 *      E19: it is an ordinary view: in the simulator a `canvas` with `type="2d"` draws above it (a phone is not checked) and the native navigation bar is not covered.
 *      Two heights (detents): it opens medium; a tap on the grabber or a swipe up on the head makes it large, a tap again or a swipe down makes it medium again, and a swipe down
 *      on the medium sheet dismisses it. While a row is held within 48 px of the list's top or bottom edge, in the direction the finger has moved, the list scrolls by itself, and the
 *      rows between the old and the new place make room. Each movable row has two reader steps (after the row, at its place): move earlier and move later, across the divider, by the model's
 *      `moveStep` rules. They are clipped to one pixel; while `wx.checkIsOpenAccessibility` (base library 2.13.0) says a screen reader is on, they are two buttons in place of the grip. The grip is a drag handle only (a tap on it does nothing, a reader uses the steps). Every control (veil, grabber, Restore, Done, rows, steps) recovers a tap
 *      that WeChat swallowed under a host `bind:longpress`, as the card does (`CylTapRecovery`). A drag and a head swipe follow the finger that began them (the touch `identifier`); a second
 *      finger is ignored. The rows are keyed by tab, and the drag survives a refresh of the same rows (a badge). The text size (`fontScale`) scales the texts and the row heights, and the
 *      drag arithmetic uses the same heights. Run in the WeChat DevTools simulator, unverified on a device.
 * [CN] cyl-more-sheet（docs/More-Sheet.md）：库内「More」的页面弹层列表：抓手、标题、尾侧的「完成」、只在顺序与 App 自己的不同时才显示的
 *      首侧「还原」、说明文字，然后按 `items` 的顺序列出各行：固定的第一行（锁与「Pinned」，没有拖动柄）、占用栏位的行、分隔行「Not in the bar」
 *      （标题行：不能移动也不能选择）与折叠行。它始终处于编辑状态：每个可移动行有拖动柄，用手写的触摸处理拖动（拖动柄的 touchmove），由模型的 `target`
 *      计算目标，因为小程序没有会自行排序的列表。没有唯一标识，或关闭排序（`reorderable` 为 false）时，它是只含折叠 Tab 的普通列表：没有拖动柄、
 *      分隔行、说明与「还原」。组件自己不保存顺序：所有者设置 `items`、`slots`、`locked`，并收到 `reorder`（{from, to}，行位置，分隔行计入）、
 *      `restore`、`close`（{route}：'done'、'dismiss' 或 'choose'），以及 `close` 之后的 `choose`（{identifier, position}：Tab 在 `items` 中的位置，用来区分没有标识或标识重复的 Tab）。
 *      E19：它是普通视图：在模拟器中 `type="2d"` 的 `canvas` 绘制在它之上（未在真机上检查），原生导航栏不会被覆盖。
 *      两种高度（detent）：打开时为中；点击抓手或在头部上滑变为大，再次点击或下滑回到中，在中等高度下滑则关闭。按住的行位于列表上下边缘 48 px 以内、且手指正朝该方向移动时，列表自动滚动；原位置与新位置之间的各行让位。
 *      每个可移动行有两个读屏步进操作（位于该行之后、该行所在处）：前移与后移，可越过分隔行，规则同模型的 `moveStep`。它们裁剪为一像素；
 *      当 `wx.checkIsOpenAccessibility`（基础库 2.13.0）表明读屏已开启时，它们是代替拖动柄的两个按钮。拖动柄只用于拖动（点击它什么也不做，读屏使用步进）。每个控件（遮罩、抓手、「还原」、「完成」、行、步进）都会像卡片一样补回宿主 `bind:longpress` 下被微信吞掉的 tap
 *      （`CylTapRecovery`）。拖动与头部滑动跟随开始它们的那根手指（触摸的 `identifier`），第二根手指被忽略。各行以 Tab 为 key，同样的行刷新（例如角标）时拖动不会中断。文字大小（`fontScale`）缩放文字与行高，
 *      拖动计算使用相同的行高。已在微信开发者工具模拟器中运行，尚未在真机上验证。
 */
const { rows, move, sameOrder, target, effectiveLocked } = require('../cyl-utils/cyl_more_sheet_order');
const { cardTheme } = require('../cyl-tab-card/cyl_tab_card');
const { CylTapRecovery, touchId } = require('../cyl-utils/cyl_tap_recovery');

// [EN] A swipe on the head counts from this many px. [CN] 头部滑动达到这个距离（px）才算一次滑动。
const SWIPE_PX = 40;
// [EN] The least row and divider heights in px: the sheet draws rows of the heights in its data (they grow with the text size), and the drag places a row by the same numbers.
//      The key of the divider row is reserved. [CN] 行与分隔行的最小高度（px）：面板按其数据中的高度绘制各行（高度随文字大小增长），拖动也按相同的数值放置行。分隔行的 key 是保留的。
const ROW_HEIGHT = 56;
const DIVIDER_HEIGHT = 44;
const DIVIDER_KEY = 'cyl-sheet-divider';
// [EN] Auto scroll while a row is held (as on Android): the band at each end of the list, the step and its interval, and the move of the finger that counts as a direction. [CN] 按住某行时的自动滚动（与 Android 一致）：列表两端的区域、步长与间隔，以及算作有方向的手指移动距离。
const EDGE_PX = 48;
const SCROLL_STEP_PX = 8;
const SCROLL_INTERVAL_MS = 16;
const SLOP_PX = 8;

// [EN] The text size of the user over the standard: only a positive number counts. [CN] 用户文字大小相对标准的倍数：只有正数有效。
const cylScale = (value) => (Number(value) > 0 ? Number(value) : 1);

// [EN] The touch of `list` (touches or changedTouches) with this identifier; with no identifier (an event that has none) the first touch. [CN] `list`（touches 或 changedTouches）中带该 identifier 的触摸；没有 identifier（事件不带）时取第一个触摸。
function cylFindTouch(list, id) {
  if (!list || list.length === 0) {
    return undefined;
  }
  if (id === undefined) {
    return list[0];
  }
  for (const entry of list) {
    if (entry.identifier === id) {
      return entry;
    }
  }
  return undefined;
}

Component({
  options: { addGlobalClass: false, multipleSlots: false },

  properties: {
    /** [EN] Whether the sheet is up. [CN] 面板是否打开。 */
    open: { type: Boolean, value: false },
    /** [EN] The tabs in the order to show: {identifier, title, image, showsDot, accessibilityLabel}. [CN] 按显示顺序的 Tab。 */
    items: { type: Array, value: [] },
    /** [EN] The tabs with a bar slot, and the locked first tabs. [CN] 占有栏位的 Tab 数与固定的前几个 Tab。 */
    slots: { type: Number, value: 0 },
    locked: { type: Number, value: 1 },
    /** [EN] False: a plain list of the folded tabs. [CN] 为 false 时是只含折叠 Tab 的普通列表。 */
    reorderable: { type: Boolean, value: true },
    /** [EN] Whether the order differs from the app's own (Restore is shown). [CN] 顺序是否与 App 自己的不同（显示「还原」）。 */
    canRestore: { type: Boolean, value: false },
    /** [EN] The localised texts. [CN] 本地化文字。 */
    strings: { type: Object, value: { Expand: 'Expand', Collapse: 'Collapse', MoveUp: 'Move up', MoveDown: 'Move down', More: 'More', Done: 'Done', Restore: 'Restore order', Pinned: 'Pinned', Divider: 'Not in the bar', Explainer: 'Drag the handles to change the order. Rows above the line take the bar\'s slots.' } },
    isDark: { type: Boolean, value: false },
    /** [EN] The user's text size over the standard (1 when missing): the texts and the row heights grow with it. [CN] 用户文字大小相对标准的倍数（缺失时为 1）：文字与行高随之增长。 */
    fontScale: { type: Number, value: 1 },
  },

  data: {
    detent: 'medium',
    list: [],
    dragFrom: -1,
    dragTo: -1,
    dragOffset: 0,
    rowHeight: ROW_HEIGHT,
    dividerHeight: DIVIDER_HEIGHT,
    scaleStyle: '',
    scrollTop: 0,
    reader: false,
  },

  observers: {
    'items, slots, locked, reorderable, isDark, fontScale': function () {
      this.cylBuild();
    },
    // [EN] Every opening starts at the medium height. Opening and closing end every touch that was held (a drag, a head swipe, a tap waiting to be recovered), so a touchend that
    //      never came cannot lock the sheet. [CN] 每次打开都从中等高度开始。打开与关闭都会结束正在进行的触摸（拖动、头部滑动、等待补回的 tap），因此一直没有到来的 touchend 不会锁住面板。
    open(open) {
      this.cylStopDrag();
      // [EN] A new list starts at its top. [CN] 新的列表从顶部开始。
      this.cylScrollTop = 0;
      this.cylHead = null;
      if (this.cylTapRecovery) {
        this.cylTapRecovery.abort();
      }
      this.setData(open ? { detent: 'medium', dragFrom: -1, dragTo: -1, dragOffset: 0, scrollTop: 0 } : { dragFrom: -1, dragTo: -1, dragOffset: 0 });
      if (open) {
        this.cylReadReader();
      }
    },
  },

  lifetimes: {
    attached() {
      this.cylDetached = false;
      // [EN] The recovery of a tap WeChat swallowed on a control of the sheet: the module the bar and the card use. A sheet that is down, or gone, takes nothing. [CN] 面板控件上被微信吞掉的 tap 的补回：与 TabBar、卡片共用同一模块。已关闭或已消失的面板不接受任何输入。
      this.cylTapRecovery = new CylTapRecovery((control) => this.cylRecoveredTap(control), () => !this.cylDetached && Boolean(this.data.open));
      this.cylBuild();
    },
    detached() {
      this.cylDetached = true;
      this.cylStopDrag();
      this.cylHead = null;
      if (this.cylTapRecovery) {
        this.cylTapRecovery.dispose();
      }
    },
  },

  methods: {
    // [EN] The rows to draw. A plain list has the folded tabs only. The same rows again (the same kind and key in each place: a badge, a title) while a drag is held only refresh the list and keep the
    //      drag; any other change ends it. [CN] 要绘制的行。普通列表只有折叠 Tab。相同的行（每个位置的类型与 key 都相同：角标、标题变化）在拖动期间只刷新列表并保持拖动；其他任何变化都会结束拖动。
    cylBuild() {
      const items = this.data.items || [];
      // [EN] The model lays the rows out by position, so tabs with a missing or repeated identifier keep their own rows. [CN] 模型按位置排列各行，因此标识缺失或重复的 Tab 仍各有自己的一行。
      const ids = items.map((item, position) => String(position));
      const slots = Math.max(0, Math.min(this.data.slots, items.length));
      const lockedCount = effectiveLocked(this.data.locked, slots, items.length);
      const scale = cylScale(this.data.fontScale);
      const rowHeight = Math.max(ROW_HEIGHT, Math.ceil(22 * scale + 24));
      const dividerHeight = Math.max(DIVIDER_HEIGHT, Math.ceil(16 * scale + 28));
      const tint = `filter: drop-shadow(${cardTheme({ isDark: Boolean(this.data.isDark) }).rowIcon} 200px 0);`;
      // [EN] A row is keyed by its tab (the identifier the owner gives, the bar's own unique key); a missing or repeated one falls back to the position, and nothing takes the divider's key. [CN] 各行以其 Tab 为 key（所有者给出的标识，即 TabBar 自己的唯一 key）；缺失或重复时退回位置，且没有任何行使用分隔行的 key。
      const used = new Set([DIVIDER_KEY]);
      const keyOf = (item, position) => {
        let key = typeof item.identifier === 'string' && item.identifier && !used.has(item.identifier) ? item.identifier : `cyl-row-${position}`;
        while (used.has(key)) {
          key = `${key}-${position}`;
        }
        used.add(key);
        return key;
      };
      // [EN] `selected` (the bar's selected tab) is what a row says to a screen reader with `aria-selected`, as the bar's own items and the card's rows do; it is data of the row, so a selection or new tabs while the sheet is open reach it with the rest. [CN] `selected`（栏上选中的 Tab）通过 `aria-selected` 告诉读屏，与栏自己的项和卡片的行一致；它是行的数据，因此面板打开期间的选中或新的 Tab 会与其余数据一同到达。
      let list = rows(ids, slots, lockedCount).map((row) => {
        if (row === 'split') {
          return { kind: 'split', key: DIVIDER_KEY, id: '' };
        }
        const colon = row.indexOf(':');
        const position = Number(row.slice(colon + 1));
        const item = items[position];
        const kind = row.slice(0, colon);
        return {
          kind, position, key: keyOf(item, position), id: item.identifier, title: item.title, image: item.image || '', tintStyle: tint, showsDot: Boolean(item.showsDot), selected: Boolean(item.selected),
          label: item.accessibilityLabel || item.title, movable: this.data.reorderable && kind !== 'locked',
          // [EN] Whether a reader step has a place to go: not above the first movable place, not below the last. [CN] 读屏步进是否有可去之处：不高于第一个可移动位置，不低于最后位置。
          canMoveUp: position > lockedCount, canMoveDown: position < items.length - 1,
        };
      });
      if (!this.data.reorderable) {
        list = list.filter((row) => row.kind === 'folded').map((row) => ({ ...row, movable: false }));
      }
      const signature = JSON.stringify([list.map((row) => [row.kind, row.key, row.movable]), rowHeight, dividerHeight]);
      const keepsDrag = Boolean(this.cylDrag) && signature === this.cylBuildSignature;
      this.cylBuildSignature = signature;
      const look = { rowHeight, dividerHeight, scaleStyle: `--cyl-sheet-text: ${scale * 17}px; --cyl-sheet-small: ${scale * 13}px; --cyl-sheet-scale: ${scale};` };
      if (keepsDrag) {
        this.setData({ list, ...look });
        return;
      }
      this.cylStopDrag();
      this.setData({ list, dragFrom: -1, dragTo: -1, dragOffset: 0, ...look });
    },

    // [EN] Does nothing: a control that must swallow a tap or a touchmove (`catchtap`, `catchtouchmove`). [CN] 什么也不做：必须吞掉 tap 或 touchmove 的控件（`catchtap`、`catchtouchmove`）。
    cylNoop() {},

    /**
     * [EN] A real tap arrived: its touch needs no recovery. True when it follows a recovery that already acted, so it must do nothing.
     * [CN] 真实的 tap 到了：这次触摸无需补回。若它紧跟在已执行的补回之后，则返回 true，此时它不做任何事。
     */
    cylRealTapIsNoop(event) {
      return Boolean(event?.type === 'tap' && !event.recovered && this.cylTapRecovery?.tap(this.cylControl(event)));
    },

    /**
     * [EN] What the recovery calls a control: `<role>:<key>` from `data-role` and `data-key` (the veil, the grabber, Restore, Done, a row, a step up or down), so two controls never share a name.
     * [CN] 补回机制对控件的称呼：由 `data-role` 与 `data-key` 组成的 `<role>:<key>`（遮罩、抓手、「还原」、「完成」、行、上移或下移步进），因此两个控件不会同名。
     */
    cylControl(event) {
      const dataset = event?.currentTarget?.dataset;
      return dataset?.role ? `${dataset.role}:${dataset.key}` : undefined;
    },

    /** [EN] The recovered tap of a control: the same handler as the real tap, with a synthetic event. [CN] 补回的控件的 tap：与真实 tap 相同的处理函数，传入合成事件。 */
    cylRecoveredTap(control) {
      const split = control.indexOf(':');
      const role = control.slice(0, split);
      const key = control.slice(split + 1);
      // [EN] A row and its steps are named by their tab's key (the list may have changed since the touch began): the row is found again by it, and a row that is gone does nothing. [CN] 行及其步进以所属 Tab 的 key 命名（自触摸开始后列表可能已变）：按它重新找到该行，已不存在的行什么也不做。
      let index = key;
      if (role === 'row' || role === 'up' || role === 'down') {
        index = this.data.list.findIndex((row) => row.key === key);
        if (index < 0) {
          return;
        }
      }
      const event = { type: 'tap', recovered: true, currentTarget: { dataset: { role, key, index, step: role === 'up' ? -1 : 1 } } };
      const handlers = { veil: 'cylDismiss', grabber: 'cylGrabberTap', restore: 'cylRestore', done: 'cylDone', row: 'cylRowTap', up: 'cylStep', down: 'cylStep' };
      if (handlers[role]) {
        this[handlers[role]](event);
      }
    },

    /** [EN] A touch begins on a control of the sheet. [CN] 触摸在面板的控件上开始。 */
    cylOnTouchStart(event) {
      if (!this.cylDetached && this.cylTapRecovery) {
        this.cylTapRecovery.begin(this.cylControl(event), touchId(event));
      }
    },

    /** [EN] The touch ends on the control it began on. [CN] 触摸在它开始的控件上结束。 */
    cylOnTouchEnd(event) {
      if (!this.cylDetached && this.cylTapRecovery) {
        this.cylTapRecovery.end(event?.currentTarget ? this.cylControl(event) : undefined, touchId(event));
      }
    },

    /** [EN] The finger moves: no tap, no recovery. On the veil the same handler keeps the page behind from scrolling (`catchtouchmove`). [CN] 手指移动：没有 tap，也没有补回。在遮罩上同一个处理函数使后面的页面不滚动（`catchtouchmove`）。 */
    cylOnTouchMove() {
      if (this.cylTapRecovery) {
        this.cylTapRecovery.move();
      }
    },

    /** [EN] The system cancelled the touch. [CN] 系统取消了触摸。 */
    cylOnTouchCancel() {
      if (this.cylTapRecovery) {
        this.cylTapRecovery.cancel();
      }
    },

    // [EN] The two heights. A tap on the grabber switches; a swipe on the head (the grabber and the title bar) moves one step: up makes the medium sheet large, down
    //      makes the large one medium and dismisses the medium one. [CN] 两种高度。点击抓手切换；在头部（抓手与标题栏）滑动一步：上滑把中等高度变为大，下滑把大变为中，并关闭中等高度。
    cylGrabberTap(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      this.setData({ detent: this.data.detent === 'large' ? 'medium' : 'large' });
    },

    // [EN] The head swipe follows the finger that began it; a second finger that begins meanwhile is ignored. [CN] 头部滑动跟随开始它的那根手指；其间开始的第二根手指被忽略。
    cylHeadStart(event) {
      const touch = event.changedTouches?.[0];
      // [EN] A swipe that is held blocks a new one only while its finger is still down: Restore can go (and the touch with it) while it is held. [CN] 尚未结束的滑动只在其手指仍按着时才阻止新的滑动：按着时「还原」可能消失（触摸随之消失）。
      const held = this.cylHead;
      if (held && (!touch || (touch.identifier !== held.id && (!event.touches || cylFindTouch(event.touches, held.id))))) {
        return;
      }
      this.cylHead = touch ? { id: touch.identifier, y: touch.clientY } : null;
    },

    cylHeadEnd(event) {
      const head = this.cylHead;
      if (!head) {
        return;
      }
      const touch = cylFindTouch(event.changedTouches, head.id);
      if (!touch) {
        return;
      }
      this.cylHead = null;
      const dy = touch.clientY - head.y;
      if (Math.abs(dy) < SWIPE_PX) {
        return;
      }
      if (dy < 0) {
        this.setData({ detent: 'large' });
      } else if (this.data.detent === 'large') {
        this.setData({ detent: 'medium' });
      } else {
        this.triggerEvent('close', { route: 'dismiss' });
      }
    },

    // [EN] The system cancelled the head touch: no swipe. [CN] 系统取消了头部的触摸：没有滑动。
    cylHeadCancel(event) {
      const head = this.cylHead;
      if (head && cylFindTouch(event?.changedTouches, head.id)) {
        this.cylHead = null;
      }
    },

    cylDone(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      this.triggerEvent('close', { route: 'done' });
    },
    cylDismiss(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      this.triggerEvent('close', { route: 'dismiss' });
    },
    cylRestore(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      // [EN] A Restore ends a drag that is held (the list is about to change). [CN] 「还原」会结束正在进行的拖动（列表即将变化）。
      this.cylStopDrag();
      this.setData({ dragFrom: -1, dragTo: -1, dragOffset: 0 });
      this.triggerEvent('restore', {});
    },

    // [EN] A tapped row: the sheet closes first, then the owner selects the tab. The divider does nothing here; the locked row is a tab like the others: the sheet closes and the tab is selected
    //      (as on iOS). [CN] 点击某行：先关闭面板，再由所有者选择该 Tab。分隔行不响应；固定行与其他行一样是一个 Tab：面板关闭并选中该 Tab（与 iOS 相同）。
    cylRowTap(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      const index = Number(event.currentTarget.dataset.index);
      const row = this.data.list[index];
      if (!row || row.kind === 'split' || this.data.dragFrom >= 0) {
        return;
      }
      this.triggerEvent('close', { route: 'choose' });
      this.triggerEvent('choose', { identifier: row.id, position: row.position });
    },

    // [EN] The drag of a grip. The dragged row follows the finger that began on the grip (a second finger is ignored); the drop place comes from the model's `target`. [CN] 拖动柄的拖动：被拖动行跟随在拖动柄上开始的那根手指（第二根手指被忽略）；落点由模型的 `target` 给出。
    cylGripStart(event) {
      const touch = event.changedTouches?.[0];
      // [EN] A drag that is held blocks a new one only while its finger is still down (as the head swipe): a lost touchend must not leave the list dead. [CN] 尚未结束的拖动只在其手指仍按着时才阻止新的拖动（与头部滑动相同）：丢失的 touchend 不能让列表失效。
      const held = this.cylDrag;
      if (held) {
        if (!touch || (touch.identifier !== held.id && (!event.touches || cylFindTouch(event.touches, held.id)))) {
          return;
        }
        this.cylStopDrag();
        this.setData({ dragFrom: -1, dragTo: -1, dragOffset: 0 });
      }
      const index = Number(event.currentTarget.dataset.index);
      const row = this.data.list[index];
      if (!row?.movable) {
        return;
      }
      const startY = touch ? touch.clientY : 0;
      const scroll = this.cylScrollTop || 0;
      this.cylDrag = { index, id: touch ? touch.identifier : undefined, startY, lastY: startY, scroll, startScroll: scroll };
      // [EN] `scrollTop` is written only to scroll: here it is brought up to where the user left the list. [CN] `scrollTop` 只为滚动而写入：这里把它同步到用户停留的位置。
      this.setData({ dragFrom: index, dragTo: index, dragOffset: 0, scrollTop: scroll });
      this.cylMeasureList(this.cylDrag);
    },

    cylGripMove(event) {
      const drag = this.cylDrag;
      const touch = drag ? cylFindTouch(event.touches, drag.id) : undefined;
      if (!drag || !touch) {
        return;
      }
      drag.lastY = touch.clientY;
      this.cylDragRow();
      this.cylAutoScroll();
    },

    // [EN] Places the held row by the finger's way plus the way the list has scrolled. [CN] 按手指移动距离加上列表滚动距离放置被按住的行。
    cylDragRow() {
      const drag = this.cylDrag;
      const offset = drag.lastY - drag.startY + drag.scroll - drag.startScroll;
      const heights = this.cylHeights();
      const top = heights.slice(0, drag.index).reduce((sum, h) => sum + h, 0) + offset;
      const split = this.data.list.findIndex((row) => row.kind === 'split');
      const lockedCount = this.data.list.filter((row) => row.kind === 'locked').length;
      this.setData({ dragOffset: offset, dragTo: target(heights, split < 0 ? null : split, lockedCount, drag.index, top) });
    },

    // [EN] The heights of the data, the numbers the template draws. [CN] 数据中的高度，即模板绘制所用的数值。
    cylHeights() {
      return this.data.list.map((row) => (row.kind === 'split' ? this.data.dividerHeight : this.data.rowHeight));
    },

    // [EN] The list's frame and how far it can scroll (the rows and the safe area over its height), for the drag. [CN] 列表的 frame 与可滚动距离（各行加安全区减去其高度），供拖动使用。
    cylMeasureList(drag) {
      if (typeof this.createSelectorQuery !== 'function') {
        return;
      }
      const query = this.createSelectorQuery();
      query.select('.cyl-sheet-list').boundingClientRect();
      query.select('.cyl-sheet-safe').boundingClientRect();
      query.exec((result) => {
        const list = result?.[0];
        if (this.cylDrag !== drag || !list) {
          return;
        }
        const content = this.cylHeights().reduce((sum, h) => sum + h, 0) + (result[1]?.height || 0);
        drag.view = { top: list.top, bottom: list.top + list.height, max: Math.max(0, content - list.height) };
        this.cylAutoScroll();
      });
    },

    // [EN] The next scroll of the list under a held row, 0 for none: only at an edge, only the way the finger has moved (a still press scrolls nothing), and only as far as the list goes. [CN] 按住行时列表的下一步滚动量，0 表示不滚动：只在边缘、只沿手指移动的方向（静止按压不滚动），且不超过列表的范围。
    cylScrollDelta(drag) {
      const view = drag.view;
      if (!view) {
        return 0;
      }
      let step = 0;
      if (drag.lastY < drag.startY - SLOP_PX && drag.lastY < view.top + EDGE_PX) {
        step = -SCROLL_STEP_PX;
      } else if (drag.lastY > drag.startY + SLOP_PX && drag.lastY > view.bottom - EDGE_PX) {
        step = SCROLL_STEP_PX;
      }
      return step ? Math.min(Math.max(drag.scroll + step, 0), view.max) - drag.scroll : 0;
    },

    // [EN] Scrolls on a timer while there is somewhere to scroll; a finger that rests sends no touchmove. [CN] 只要还有可滚动之处就按定时器滚动；静止的手指不会发出 touchmove。
    cylAutoScroll() {
      const drag = this.cylDrag;
      if (!drag || drag.timer || !this.cylScrollDelta(drag)) {
        return;
      }
      drag.timer = setTimeout(() => {
        drag.timer = undefined;
        if (this.cylDrag !== drag) {
          return;
        }
        const delta = this.cylScrollDelta(drag);
        if (delta) {
          drag.scroll += delta;
          this.setData({ scrollTop: drag.scroll });
          this.cylDragRow();
          this.cylAutoScroll();
        }
      }, SCROLL_INTERVAL_MS);
    },

    // [EN] The one end of a held drag, whatever ends it: its timer stops and the list's place is kept. [CN] 结束拖动的唯一步骤，无论因何结束：停止定时器并记住列表位置。
    cylStopDrag() {
      const drag = this.cylDrag;
      if (drag) {
        clearTimeout(drag.timer);
        this.cylScrollTop = drag.scroll;
      }
      this.cylDrag = null;
    },

    // [EN] Where the user left the list; while a row is held the drag's own number counts. [CN] 用户让列表停留的位置；按住某行时以拖动自己的数值为准。
    cylOnScroll(event) {
      if (!this.cylDrag) {
        this.cylScrollTop = event.detail?.scrollTop || 0;
      }
    },

    // [EN] Asks whether a screen reader is on (base library 2.13.0); an older one, or a failure, keeps the grips. [CN] 查询读屏是否开启（基础库 2.13.0）；更低版本或查询失败时保留拖动柄。
    cylReadReader() {
      if (typeof wx === 'undefined' || typeof wx.checkIsOpenAccessibility !== 'function') {
        return;
      }
      const answer = (on) => {
        if (!this.cylDetached && this.data.open) {
          this.setData({ reader: on });
        }
      };
      wx.checkIsOpenAccessibility({ success: (result) => answer(Boolean(result?.open)), fail: () => answer(false) });
    },

    cylGripEnd(event) {
      const drag = this.cylDrag;
      if (!drag || !cylFindTouch(event?.changedTouches, drag.id)) {
        return;
      }
      this.cylStopDrag();
      const { dragTo } = this.data;
      this.setData({ dragFrom: -1, dragTo: -1, dragOffset: 0 });
      this.cylReport(drag.index, dragTo);
    },

    // [EN] The system cancelled the touch of the drag: the row goes back, nothing is reported or saved (a drop is a lift). A cancel that names no touch ends the drag too. [CN] 系统取消了拖动的触摸：该行回到原处，不报告也不保存（放下是指抬起）。不带任何触摸的取消同样结束拖动。
    cylGripCancel(event) {
      const drag = this.cylDrag;
      const touches = event?.changedTouches;
      if (!drag || (touches?.length && !cylFindTouch(touches, drag.id))) {
        return;
      }
      this.cylStopDrag();
      this.setData({ dragFrom: -1, dragTo: -1, dragOffset: 0 });
    },

    // [EN] Reports a move of row `from` to row `to` when the model allows it and the order changes (a drop that the model puts back where it was reports nothing). [CN] 模型允许且确有变化时，报告把 `from` 行移到 `to` 行。
    cylReport(from, to) {
      const ids = this.data.items.map((item, position) => String(position));
      const slots = Math.max(0, Math.min(this.data.slots, ids.length));
      const next = from !== to ? move(ids, from, to, slots, effectiveLocked(this.data.locked, slots, ids.length)) : null;
      if (next && !sameOrder(next, ids)) {
        this.triggerEvent('reorder', { from, to });
      }
    },

    // [EN] A reader step: the row moves one place earlier (`data-step` -1) or later (1), across the divider (the divider is no place). [CN] 读屏步进：该行前移（`data-step` 为 -1）或后移（1）一个位置，可越过分隔行（分隔行不算位置）。
    cylStep(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      const index = Number(event.currentTarget.dataset.index);
      const step = Number(event.currentTarget.dataset.step);
      const row = this.data.list[index];
      if (!row?.movable || (step !== -1 && step !== 1) || this.data.dragFrom >= 0) {
        return;
      }
      let to = index + step;
      if (this.data.list[to]?.kind === 'split') {
        to += step;
      }
      this.cylReport(index, to);
    },
  },
});
