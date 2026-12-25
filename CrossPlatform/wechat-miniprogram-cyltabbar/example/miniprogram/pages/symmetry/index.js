/**
 * [EN] The symmetry demo (docs/PlusButton-Symmetry.md, "A demo page per platform, not on the first tab"): a page with its own cyl-tab-bar, driven by `setData`.
 *      Controls: the number of tabs, the requested index of the plus button (first, middle, last), symmetry on and off, the plus button with and without a page.
 *      An odd number of 3 or more tabs with symmetry on folds exactly 2 tabs into "More"; its card lists them. The long press rows are on tab 1 (one row), tab 2 (two),
 *      tab 3 (five) and the plus button (two). The page keeps
 *      its own selection: a folded tab chosen from "More" is selected here, no page is opened (a Mini Program has at most 5 pages in `tabBar.list`).
 *      Data functions: utils/cyl_symmetry_demo.js.
 * [CN] 对称演示（docs/PlusButton-Symmetry.md「每个平台一个演示页，不放在第一个 Tab 上」）：带有自己 cyl-tab-bar 的页面，由 `setData` 驱动。
 *      控件：Tab 数量、PlusButton 请求的位置（第一、中间、最后）、对称开与关、PlusButton 有无页面。开启对称且 Tab 数为不小于 3 的奇数时，恰好 2 个 Tab 折叠进「More」，其卡片列出它们
 *      （长按行在 Tab 1（一行）、Tab 2（两行）、Tab 3（五行）和 PlusButton（两行）上）。页面有自己的选中状态：从「More」选中的折叠 Tab 在此处被选中，不会打开页面（小程序的 `tabBar.list` 最多 5 个页面）。
 *      数据函数：utils/cyl_symmetry_demo.js。
 */
const { t, cylConfigurationTable, cylIsRightToLeft } = require('../../utils/cyl_demo_localization');
const { cylSheetStrings } = require('../../utils/cyl_sheet_strings');
const { cylSymmetryConfiguration } = require('../../utils/cyl_symmetry_demo');
const cylSymbols = require('../../shared/symbols');

// [EN] The words of the controls: those of the iOS demo ("Tabs", "Index", "Symmetric", "PlusButton page"). [CN] 控件的文字：与 iOS 演示相同（"Tabs"、"Index"、"Symmetric"、"PlusButton page"）。
const CYL_TEXT_KEYS = ['Symmetry and More', 'Tabs', 'Index', 'First', 'Middle', 'Last', 'Symmetric', 'PlusButton page', 'Chosen'];
// [EN] The titles the demo configuration uses besides "Tab N" (N up to 12), looked up in the bar's `strings`. [CN] 演示配置除「Tab N」（N 最大为 12）之外使用的标题，在 TabBar 的 `strings` 中查找。
const CYL_TITLE_KEYS = ['Plus', 'More', 'Close', 'Row 1', 'Row 2', 'Row 3', 'Row 4', 'New item'];
const CYL_MAX_TABS = 12;

Page({
  data: {
    texts: {},
    strings: {},
    rtl: false,
    tabs: 5,
    counts: [0, 1, 2, 3, 4, 5, 6, 7, 8, 12],
    plusPosition: 'middle',
    positions: [{ value: 'first', label: 'First' }, { value: 'middle', label: 'Middle' }, { value: 'last', label: 'Last' }],
    symmetry: true,
    plusHasPage: true,
    configuration: {},
    symbolsByTheme: cylSymbols,
    selected: 'tab1',
    chosen: '',
  },

  onLoad() {
    const texts = {};
    CYL_TEXT_KEYS.forEach((key) => {
      texts[key] = t(key);
    });
    // [EN] The bar's own words, as custom-tab-bar passes them: the configuration's table, then the titles of this page in the example's language. [CN] TabBar 自己的文字，与 custom-tab-bar 的传法相同：先是配置的本地化表，再是本页标题在示例语言下的文字。
    const strings = { ...cylConfigurationTable(), ...cylSheetStrings() };
    CYL_TITLE_KEYS.forEach((key) => {
      strings[key] = t(key);
    });
    for (let tab = 1; tab <= CYL_MAX_TABS; tab += 1) {
      strings[`Tab ${tab}`] = `${t('Tab')} ${tab}`;
    }
    wx.setNavigationBarTitle({ title: t('Symmetry and More') });
    this.setData({ texts, strings, rtl: cylIsRightToLeft(), positions: this.data.positions.map((position) => ({ ...position, text: t(position.label) })) });
    this.cylRebuild({});
  },

  /**
   * [EN] Applies a change of the controls: rebuilds the configuration, and keeps the selection while that tab still exists.
   * [CN] 应用控件的变化：重建配置，所选 Tab 仍存在时保持选中。
   */
  cylRebuild(change) {
    const state = { tabs: this.data.tabs, plusPosition: this.data.plusPosition, symmetry: this.data.symmetry, plusHasPage: this.data.plusHasPage, ...change };
    const exists = Number(/^tab(\d+)$/.exec(this.data.selected)?.[1]) <= state.tabs;
    this.setData({ ...change, configuration: cylSymmetryConfiguration(state), selected: exists ? this.data.selected : 'tab1' });
  },

  cylSetTabs(event) {
    this.cylRebuild({ tabs: Number(event.currentTarget.dataset.value) });
  },

  cylSetPlus(event) {
    this.cylRebuild({ plusPosition: event.currentTarget.dataset.value });
  },

  cylToggleSymmetry(event) {
    this.cylRebuild({ symmetry: Boolean(event.detail.value) });
  },

  cylTogglePage(event) {
    this.cylRebuild({ plusHasPage: Boolean(event.detail.value) });
  },

  /**
   * [EN] A tab, a folded tab chosen from "More", or the plus button (with a page it emits `select` and, on the next tap, `reselect`; without one `plustap`).
   *      The plus button selects no page here: the selection is written again so the bar returns to the tab the page keeps.
   * [CN] 点击 Tab、从「More」选中的折叠 Tab 或 PlusButton（有页面时发出 `select`，再次点击发出 `reselect`；没有页面时发出 `plustap`）。
   *      PlusButton 在这里不选中页面：选中状态会被再次写入，使 TabBar 回到页面保留的 Tab。
   */
  cylOnSelect(event) {
    if (event.detail.isPlusButton) {
      this.cylOnPlusTap();
      this.setData({ selected: this.data.selected });
      return;
    }
    this.setData({ selected: event.detail.identifier });
  },

  cylOnPlusTap() {
    wx.showToast({ title: t('Plus'), icon: 'none' });
  },

  /**
   * [EN] A row of a long press card was chosen: `longpressitem` carries the tab (`title`, localized) and the row's `itemIdentifier`; the readout names both.
   * [CN] 选择了长按卡片的一行：`longpressitem` 带有 Tab（`title`，已本地化）和该行的 `itemIdentifier`；显示文字同时写出两者。
   */
  cylOnLongPressItem(event) {
    const title = `${event.detail.title}: ${event.detail.itemIdentifier}`;
    this.setData({ chosen: title });
    wx.showToast({ title, icon: 'none' });
  },
});
