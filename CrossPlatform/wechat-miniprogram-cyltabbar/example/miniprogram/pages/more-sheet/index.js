/**
 * [EN] The More sheet demo (docs/More-Sheet.md; steps MP3, MP10 and MP15: run in the WeChat DevTools simulator, unverified on a device): a page with its own cyl-tab-bar of Tab A to Tab H and a
 *      plus button in the middle, driven by `setData`. Controls: the number of tabs (an odd number of 3 or more folds exactly 2 tabs into "More", whose tap opens the sheet and whose
 *      long press opens the card of the folded tabs), the reordering switch (`moreSheetReorderingEnabled`), whether the order is saved (`tabOrderStorageKey`: the demo's own key, or
 *      an empty one that stores nothing), and a button that clears the saved order (`resetTabOrder()` through `selectComponent`). The page shows the order the sheet last reported.
 *      The page keeps its own selection: a folded tab chosen in the sheet is selected here, no page is opened. Data functions: utils/cyl_more_sheet_demo.js.
 * [CN] More 面板演示（docs/More-Sheet.md；步骤 MP3、MP10、MP15：已在微信开发者工具模拟器中运行，尚未在真机上验证）：带有自己 cyl-tab-bar 的页面，有 Tab A 到 Tab H 和位于中间的 PlusButton，由 `setData` 驱动。
 *      控件：Tab 数量（不少于 3 的奇数恰好把 2 个 Tab 折叠进「More」，点击它打开面板，长按它打开折叠 Tab 的卡片）、排序开关（`moreSheetReorderingEnabled`）、是否保存顺序
 *      （`tabOrderStorageKey`：演示自己的键，或不存储的空键），以及清除保存顺序的按钮（经 `selectComponent` 调用 `resetTabOrder()`）。页面显示面板最近一次报告的顺序。
 *      页面有自己的选中状态：在面板中选择的折叠 Tab 在此处被选中，不打开页面。数据函数：utils/cyl_more_sheet_demo.js。
 */
const { t, cylConfigurationTable, cylIsRightToLeft } = require('../../utils/cyl_demo_localization');
const { cylMoreSheetConfiguration, cylMoreSheetLetter, CYL_MORE_SHEET_MAX_TABS, CYL_MORE_SHEET_STORAGE_KEY } = require('../../utils/cyl_more_sheet_demo');
const { cylSheetStrings } = require('../../utils/cyl_sheet_strings');
const cylSymbols = require('../../shared/symbols');

// [EN] The words of the controls. [CN] 控件的文字。
const CYL_TEXT_KEYS = ['More sheet', 'Tabs', 'Reordering', 'Save the order', 'Reset order', 'Order', 'Chosen'];
// [EN] The titles the demo configuration uses besides "Tab A" to "Tab H", looked up in the bar's `strings`. [CN] 演示配置除「Tab A」到「Tab H」之外使用的标题，在 TabBar 的 `strings` 中查找。
const CYL_TITLE_KEYS = ['Plus', 'More', 'Close', 'Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item'];

Page({
  data: {
    texts: {},
    strings: {},
    rtl: false,
    tabs: 7,
    counts: [3, 4, 5, 6, 7, 8],
    reordering: true,
    saving: true,
    storageKey: CYL_MORE_SHEET_STORAGE_KEY,
    configuration: {},
    symbolsByTheme: cylSymbols,
    selected: 'tabA',
    order: '',
    chosen: '',
  },

  onLoad() {
    const texts = {};
    CYL_TEXT_KEYS.forEach((key) => {
      texts[key] = t(key);
    });
    // [EN] The bar's own words: the configuration's table, then the titles of this page and the texts of the sheet in the example's language. [CN] TabBar 自己的文字：配置的表，然后是本页的标题与面板的文字（示例的语言）。
    const strings = { ...cylConfigurationTable() };
    CYL_TITLE_KEYS.forEach((key) => {
      strings[key] = t(key);
    });
    Object.assign(strings, cylSheetStrings());
    for (let tab = 0; tab < CYL_MORE_SHEET_MAX_TABS; tab += 1) {
      strings[`Tab ${cylMoreSheetLetter(tab)}`] = `${t('Tab')} ${cylMoreSheetLetter(tab)}`;
    }
    wx.setNavigationBarTitle({ title: t('More sheet') });
    this.setData({ texts, strings, rtl: cylIsRightToLeft() });
    this.cylRebuild({});
  },

  /**
   * [EN] Applies a change of the number of tabs: rebuilds the configuration, and keeps the selection while that tab still exists.
   * [CN] 应用 Tab 数量的变化：重建配置，所选 Tab 仍存在时保持选中。
   */
  cylRebuild(change) {
    const tabs = change.tabs === undefined ? this.data.tabs : change.tabs;
    const letter = /^tab([A-H])$/.exec(this.data.selected);
    const exists = Boolean(letter) && letter[1].codePointAt(0) - 64 <= tabs;
    this.setData({ ...change, configuration: cylMoreSheetConfiguration({ tabs }), selected: exists ? this.data.selected : 'tabA' });
  },

  cylSetTabs(event) {
    this.cylRebuild({ tabs: Number(event.currentTarget.dataset.value) });
  },

  cylToggleReordering(event) {
    this.setData({ reordering: Boolean(event.detail.value) });
  },

  // [EN] Saving on: the demo's own key; off: an empty key, which stores nothing. [CN] 保存开启：演示自己的键；关闭：空键，不存储。
  cylToggleSaving(event) {
    const saving = Boolean(event.detail.value);
    this.setData({ saving, storageKey: saving ? CYL_MORE_SHEET_STORAGE_KEY : '' });
  },

  /**
   * [EN] Clears the saved order of the bar (`resetTabOrder()` through `selectComponent`) and says whether the order changed.
   * [CN] 清除 TabBar 保存的顺序（经 `selectComponent` 调用 `resetTabOrder()`），并说明顺序是否有变化。
   */
  cylReset() {
    // [EN] With saving off the bar has no key and cannot reach the saved text: the page clears it itself, so it does not come back when saving goes on. [CN] 关闭保存时 TabBar 没有键，无法触及已保存的文本：页面自己清除它，这样重新开启保存时它不会回来。
    if (!this.data.saving) {
      wx.removeStorageSync(CYL_MORE_SHEET_STORAGE_KEY);
    }
    const bar = this.selectComponent('#cyl-more-sheet-tab-bar');
    const changed = bar && typeof bar.resetTabOrder === 'function' ? bar.resetTabOrder() : false;
    wx.showToast({ title: `${t('Reset order')}: ${changed ? '✓' : '–'}`, icon: 'none' });
  },

  /**
   * [EN] The event `reorder` of the bar: the order of every tab after a change, written out.
   * [CN] TabBar 的事件 `reorder`：每次改变之后所有 Tab 的顺序，写出来。
   */
  cylOnReorder(event) {
    this.setData({ order: (event.detail.identifiers || []).join(', ') });
  },

  /**
   * [EN] A tab, or a folded tab chosen in the sheet or the card. The page selects no page: the selection is kept here.
   * [CN] 点击 Tab，或在面板、卡片中选择折叠 Tab。页面不选中任何页面：选中状态保存在这里。
   */
  cylOnSelect(event) {
    if (event.detail.isPlusButton) {
      return;
    }
    this.setData({ selected: event.detail.identifier });
  },

  cylOnPlusTap() {
    wx.showToast({ title: t('Plus'), icon: 'none' });
    this.setData({ selected: this.data.selected });
  },

  /**
   * [EN] A row of a long press card was chosen: the readout names the tab and the row.
   * [CN] 选择了长按卡片的一行：显示文字写出 Tab 与该行。
   */
  cylOnLongPressItem(event) {
    const title = `${event.detail.title}: ${event.detail.itemIdentifier}`;
    this.setData({ chosen: title });
    wx.showToast({ title, icon: 'none' });
  },
});
