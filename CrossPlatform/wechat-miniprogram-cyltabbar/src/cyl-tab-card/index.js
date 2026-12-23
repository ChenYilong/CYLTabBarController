/**
 * [EN] cyl-tab-card: the one card of the library (docs/Tab-Card.md), shown for a long press on a tab or the plus button and for a long press on "More" (a tap on "More" opens the More sheet). It draws a
 *      veil over the page (below the bar, which stays crisp) and a card of rows above the bar, placed by `cardLayout` from the pressed
 *      control's rectangle: centred on it, clamped into the margins, its bottom edge 10 above the control. It has no state of its own about
 *      the app: the owner sets `open`, `anchor`, `metrics` and `items`, and gets `choose` ({key}) and `close`. On close it stays mounted for
 *      the 150 ms fade and then reports `closed`. The colours come from the mode (`cardTheme`; the card is opaque in every style), never from the tab titles. Reduce Motion cannot be
 *      read in a Mini Program, so the open animation always scales (0.96 to 1) and fades.
 * [CN] cyl-tab-card：库内唯一的卡片（docs/Tab-Card.md），用于长按 Tab 或 PlusButton，以及长按「More」（点击「More」打开的是 More 面板）。它在页面上绘制遮罩（位于 TabBar 之下，TabBar
 *      保持清晰），并在 TabBar 之上绘制行卡片，按 `cardLayout` 根据被按控件的矩形定位：以控件为中心、限制在边距之内、下边缘位于控件之上 10。
 *      它自己不保存应用状态：所有者设置 `open`、`anchor`、`metrics` 与 `items`，并收到 `choose`（{key}）与 `close`。关闭时保持挂载 150 ms 以完成淡出。
 *      颜色来自模式（`cardTheme`；卡片在所有样式下都不透明），绝不来自 Tab 标题。小程序无法读取「减弱动态效果」，因此打开动画始终是缩放（0.96 到 1）加淡入。
 */
const { CARD, cardLayout, cardTheme, rowHeight } = require('./cyl_tab_card');
const { CylTapRecovery, touchId } = require('../cyl-utils/cyl_tap_recovery');

/** [EN] A length in px with at most two decimals. [CN] 最多两位小数的 px 长度。 */
const px = (value) => Number(value.toFixed(2));

Component({
  options: {
    addGlobalClass: false,
    multipleSlots: false,
  },

  properties: {
    /** [EN] Whether the card is open. [CN] 卡片是否打开。 */
    open: { type: Boolean, value: false },
    /**
     * [EN] The pressed control's frame in the window, px: {x, y, width, height}. No frame, no card.
     * [CN] 被按控件在窗口中的 frame，px：{x, y, width, height}。没有 frame 就没有卡片。
     */
    anchor: { type: Object, value: null },
    /**
     * [EN] The window and its safe area, px: {windowWidth, windowHeight, safeLeft, safeRight, safeTop}, and `fontScale` (the user's text size over the
     *      standard, 1 when missing) for the title.
     * [CN] 窗口及其安全区，px：{windowWidth, windowHeight, safeLeft, safeRight, safeTop}，以及供标题使用的 `fontScale`（用户文字大小相对标准的倍数，缺失时为 1）。
     */
    metrics: { type: Object, value: null },
    /**
     * [EN] The rows, in order: {key, title, image, kind: 'normal' | 'create', enabled, checked, showsUnreadDot, count, accessibilityLabel,
     *      accessibilityIdentifier, identifier}. `checked` draws a check mark in place of the dot; a `create` row draws its own icon and no dot. An
     *      empty list is no card.
     * [CN] 各行，按顺序：{key, title, image, kind: 'normal' | 'create', enabled, checked, showsUnreadDot, count, accessibilityLabel,
     *      accessibilityIdentifier, identifier}。`checked` 以勾选标记代替圆点；`create` 行绘制自己的图标，没有圆点。空列表即没有卡片。
     */
    items: { type: Array, value: [] },
    /** [EN] The page runs right to left: rows mirror, the geometry stays physical. [CN] 页面从右到左：行镜像，几何保持物理坐标。 */
    rtl: { type: Boolean, value: false },
    /** [EN] Dark mode of the card: the system theme or the app-wide forced style, never a skin's own style. [CN] 卡片的深色模式：系统主题或全局强制样式，从不取皮肤自己的样式。 */
    isDark: { type: Boolean, value: false },
    /** [EN] The name of the Close button that only a screen reader reaches (the localised "Close"). [CN] 只有读屏能触及的关闭按钮的名称（本地化的「Close」）。 */
    closeLabel: { type: String, value: 'Close' },
  },

  data: {
    // [EN] Mounted: drawn, also while it fades out. Closing: the fade-out is playing. [CN] mounted：已绘制，淡出期间同样如此。closing：正在播放淡出。
    mounted: false,
    closing: false,
    frame: null,
    cardStyle: '',
    themeStyle: '',
    veilStyle: '',
    rows: [],
  },

  observers: {
    'open, anchor, metrics, items, rtl, isDark': function () {
      this.cylSync();
    },
  },

  lifetimes: {
    attached() {
      this.cylDetached = false;
      // [EN] The recovery of a tap WeChat swallowed on a row, the veil or Close: the same module the bar uses. A card that is fading, or gone, takes nothing. [CN] 行、遮罩或 Close 上被微信吞掉的 tap 的补回：与 TabBar 共用同一模块。正在淡出或已消失的卡片不接受任何输入。
      this.cylTapRecovery = new CylTapRecovery(
        (key) => this.cylRecoveredTap(key),
        () => !this.cylDetached && Boolean(this.data.mounted) && !this.data.closing
      );
      this.cylSync();
    },
    detached() {
      this.cylDetached = true;
      clearTimeout(this.cylCloseTimer);
      this.cylTapRecovery.dispose();
    },
  },

  methods: {
    /**
     * [EN] Opens, re-places or starts closing the card to match the properties.
     * [CN] 按属性打开、重新定位或开始关闭卡片。
     */
    cylSync() {
      const { open, anchor, metrics, items } = this.data;
      const placed = open && anchor && metrics && items && items.length ? this.cylPlace() : null;
      if (placed) {
        clearTimeout(this.cylCloseTimer);
        this.setData(placed);
      } else if (open && anchor && metrics && items && items.length) {
        // [EN] No room at all (a bar at the top): no card opens; the owner is told so it drops its open state. [CN] 完全没有空间（TabBar 在顶部）：不打开卡片，并通知所有者放弃打开状态。
        this.triggerEvent('close', {});
      } else if (this.data.mounted && !this.data.closing) {
        // [EN] A touch that was on this card ends with it: a lift that reaches the card when it opens again belongs to no touch of it. [CN] 在此卡片上的触摸随它一起结束：卡片再次打开时到达的抬起不属于它的任何触摸。
        this.cylTapRecovery.abort();
        this.setData({ closing: true });
        // [EN] Gone: the owner acts on a choice only now (docs/Tab-Card.md, "the card closes, then the row acts"). [CN] 已消失：所有者此时才执行所做的选择（docs/Tab-Card.md「the card closes, then the row acts」）。
        this.cylCloseTimer = setTimeout(() => {
          this.setData({ mounted: false, closing: false });
          this.triggerEvent('closed', {});
        }, CARD.closeMs);
      }
    },

    /**
     * [EN] The data of an open card: its frame by `cardLayout`, the style strings and the rows.
     * [CN] 打开状态下卡片的数据：由 `cardLayout` 得到的 frame、样式字符串与各行。
     */
    cylPlace() {
      const { anchor, metrics, items, rtl, isDark } = this.data;
      // [EN] The text size of the user over the standard: only a positive number counts, there is no upper limit. [CN] 用户文字大小相对标准的倍数：只有正数有效，没有上限。
      const scale = Number(metrics.fontScale) > 0 ? Number(metrics.fontScale) : 1;
      const layout = cardLayout({
        windowWidth: metrics.windowWidth,
        windowHeight: metrics.windowHeight,
        safeLeft: metrics.safeLeft,
        safeRight: metrics.safeRight,
        safeTop: metrics.safeTop,
        controlRect: anchor,
        // [EN] The real row heights: a row grows with the text, so the frame states the card the screen draws. [CN] 实际行高：行随文字增高，因此 frame 描述的是屏幕上绘制的卡片。
        rowHeights: items.map(() => rowHeight(scale)),
        rtl,
      });
      if (!layout.hasRoom) {
        return null;
      }
      const theme = cardTheme({ isDark });
      const frame = {
        x: px(layout.x), y: px(layout.y), width: px(layout.width), height: px(layout.height), maxHeight: px(layout.maxHeight), radius: px(layout.radius),
        bottomInset: px(layout.bottomInset), originX: px(layout.originX), scrolls: layout.scrolls,
      };
      return {
        mounted: true,
        closing: false,
        frame,
        cardStyle: `left: ${frame.x}px; bottom: ${frame.bottomInset}px; width: ${frame.width}px; max-height: ${frame.maxHeight}px; `
          + `border-radius: ${CARD.circularRadius}px; transform-origin: ${frame.originX}px 100%; direction: ${rtl ? 'rtl' : 'ltr'};`,
        themeStyle: `--cyl-card-text: ${theme.text}; --cyl-card-fill: ${theme.fill}; --cyl-card-border: ${theme.border}; `
          + `--cyl-card-dot: ${theme.dot}; --cyl-card-plus: ${theme.plus}; --cyl-card-shadow: ${theme.shadow}; --cyl-card-pressed: ${theme.pressed}; `
          + `--cyl-card-title-size: ${px(CARD.titleSize * scale)}px; --cyl-card-title-line: ${px(CARD.titleLine * scale)}px;`,
        veilStyle: `background-color: ${theme.veil};`,
        rows: items.map((item) => this.cylRow(item, theme)),
      };
    },

    /**
     * [EN] One row as the template draws it: an icon column only with an image or for a create row, the accessory (a dot for an unread
     *      mark or a count, a check mark for the current row, nothing for a create row).
     * [CN] 模板绘制的一行：只有带图片或 create 行才有图标列；附件（未读标记或计数对应圆点、当前行对应勾选标记、create 行没有）。
     */
    cylRow(item, theme) {
      const isCreate = item.kind === 'create';
      const unread = Boolean(item.showsUnreadDot) || Number(item.count) > 0;
      const accessory = isCreate ? 'none' : item.checked ? 'check' : unread ? 'dot' : 'none';
      return {
        key: item.key,
        title: item.title || '',
        image: isCreate ? '' : item.image || '',
        hasIcon: isCreate || Boolean(item.image),
        isCreate,
        accessory,
        enabled: item.enabled !== false,
        // [EN] The row of the current folded tab, read as selected. [CN] 当前折叠 Tab 所在的行，读作已选中。
        checked: Boolean(item.checked),
        label: item.accessibilityLabel || item.title || '',
        // [EN] For UI tests, the `data-id` `cyl.tabCard.row.<identifier>` (docs/Tab-Card.md, "Accessibility": a `data-` attribute in the Mini Program, never part of the label); a row without an identifier has none. [CN] 供 UI 测试使用的 `data-id` `cyl.tabCard.row.<identifier>`（docs/Tab-Card.md「Accessibility」：小程序中为 `data-` 属性，绝不属于朗读标签）；没有 identifier 的行没有该属性。
        testId: item.identifier ? `cyl.tabCard.row.${item.identifier}` : '',
        // [EN] The icon is tinted with the row icon gray: drawn outside the clipped box, its drop shadow lands in place (as the tab icons). [CN] 图标以行图标的灰色着色：图片画在裁剪框之外，投影落在原位（与 Tab 图标相同）。
        tintStyle: `filter: drop-shadow(${theme.rowIcon} 200px 0);`,
      };
    },

    /** [EN] A tap on the veil closes the card; it selects nothing. [CN] 点击遮罩关闭卡片，不选中任何项。 */
    cylOnVeil(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      if (this.data.closing || !this.data.mounted) {
        return;
      }
      this.triggerEvent('close', {});
    },

    /** [EN] A tap on an enabled row chooses it; the owner closes the card. [CN] 点击可用的行即选择该行；由所有者关闭卡片。 */
    cylOnRow(event) {
      if (this.cylRealTapIsNoop(event)) {
        return;
      }
      // [EN] A fading card takes no input: a choice is made once. [CN] 淡出中的卡片不接受输入：一次选择只做一次。
      if (this.data.closing || !this.data.mounted) {
        return;
      }
      const key = event.currentTarget.dataset.key;
      const row = this.data.rows.find((candidate) => candidate.key === key);
      if (row && row.enabled) {
        this.triggerEvent('choose', { key });
      }
    },

    /**
     * [EN] A real tap arrived: its touch needs no recovery. True when it follows a recovery that already acted, so it must do nothing.
     * [CN] 真实的 tap 到了：这次触摸无需补回。若它紧跟在已执行的补回之后，则返回 true，此时它不做任何事。
     */
    cylRealTapIsNoop(event) {
      return Boolean(event && event.type === 'tap' && !event.recovered && this.cylTapRecovery && this.cylTapRecovery.tap(this.cylControl(event)));
    },

    /**
     * [EN] What the recovery calls a control: `<role>:<key>`, the role (`veil`, `close` or `row`) from `data-role` and the key from `data-key`, so a row named like the
     *      veil is still a row. [CN] 补回机制对控件的称呼：`<role>:<key>`，角色（`veil`、`close` 或 `row`）取自 `data-role`，key 取自 `data-key`，因此与遮罩同名的行仍是行。
     */
    cylControl(event) {
      const dataset = event && event.currentTarget && event.currentTarget.dataset;
      return dataset ? `${dataset.role || 'row'}:${dataset.key}` : undefined;
    },

    /** [EN] The recovered tap of a control: the veil and Close close the card, a row is chosen. [CN] 补回的控件的 tap：遮罩与 Close 关闭卡片，行被选择。 */
    cylRecoveredTap(control) {
      const split = control.indexOf(':');
      const role = control.slice(0, split);
      const event = { type: 'tap', recovered: true, currentTarget: { dataset: { role, key: control.slice(split + 1) } } };
      if (role === 'row') {
        this.cylOnRow(event);
      } else {
        this.cylOnVeil(event);
      }
    },

    /** [EN] A touch begins on a control of the card. [CN] 触摸在卡片的控件上开始。 */
    cylOnTouchStart(event) {
      if (!this.cylDetached && this.cylTapRecovery) {
        this.cylTapRecovery.begin(this.cylControl(event), touchId(event));
      }
    },

    /** [EN] The touch ends on the control it began on. [CN] 触摸在它开始的控件上结束。 */
    cylOnTouchEnd(event) {
      if (!this.cylDetached && this.cylTapRecovery) {
        this.cylTapRecovery.end(event && event.currentTarget ? this.cylControl(event) : undefined, touchId(event));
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
  },
});
