/**
 * [EN] The scrolling tabs demo (docs/Tab-Bar-Scroll.md): a page with its own cyl-tab-bar of eight tabs in the scrollable mode. Controls: Liquid Glass or
 *      FlatDesign, the space between items, the plus button with and without a page, right to left. The page keeps its own selection and opens no page.
 *      It has no swipe behaviour: a swipe belongs to the row. Data: utils/cyl_tab_scroll_demo.js.
 * [CN] 滚动 Tab 演示（docs/Tab-Bar-Scroll.md）：页面带有自己的 cyl-tab-bar，可滚动模式下有八个 Tab。控件：液态玻璃或 FlatDesign、Item 间距、PlusButton 有无页面、
 *      从右到左。页面保存自己的选中状态，不打开页面。页面没有滑动切换行为：滑动属于该行。数据：utils/cyl_tab_scroll_demo.js。
 */
const { t, cylConfigurationTable, cylIsRightToLeft } = require('../../utils/cyl_demo_localization');
const { cylSheetStrings } = require('../../utils/cyl_sheet_strings');
const { cylTabScrollConfiguration } = require('../../utils/cyl_tab_scroll_demo');
const cylSymbols = require('../../shared/symbols');

const CYL_TEXT_KEYS = ['Scrolling tabs', 'Liquid Glass', 'Item space', 'PlusButton page', 'Right to left', 'Chosen'];
const CYL_TITLE_KEYS = ['Plus', 'Close', 'Row 1', 'Row 2'];

Page({
  data: {
    texts: {},
    strings: {},
    rtl: false,
    // [EN] The bar reads its direction when it is made: a change of direction makes it again. [CN] TabBar 在创建时读取方向：方向变化时重新创建。
    barShown: true,
    liquidGlass: true,
    spaces: [0, 8, 24, 48],
    space: 24,
    plusHasPage: true,
    configuration: {},
    symbolsByTheme: cylSymbols,
    selected: 'tabA',
    chosen: '',
  },

  onLoad() {
    const texts = {};
    CYL_TEXT_KEYS.forEach((key) => {
      texts[key] = t(key);
    });
    const strings = { ...cylConfigurationTable(), ...cylSheetStrings() };
    CYL_TITLE_KEYS.forEach((key) => {
      strings[key] = t(key);
    });
    wx.setNavigationBarTitle({ title: t('Scrolling tabs') });
    this.setData({ texts, strings, rtl: cylIsRightToLeft() });
    this.cylRebuild({});
  },

  cylRebuild(change) {
    const state = { liquidGlass: this.data.liquidGlass, plusHasPage: this.data.plusHasPage, ...change };
    const selected = !state.plusHasPage && this.data.selected === 'plus' ? 'tabA' : this.data.selected;
    this.setData({ ...change, selected, configuration: cylTabScrollConfiguration(state) });
  },

  cylToggleStyle(event) {
    this.cylRebuild({ liquidGlass: Boolean(event.detail.value) });
  },

  cylTogglePage(event) {
    this.cylRebuild({ plusHasPage: Boolean(event.detail.value) });
  },

  cylSetSpace(event) {
    this.setData({ space: Number(event.currentTarget.dataset.value) });
  },

  cylToggleDirection(event) {
    this.setData({ rtl: Boolean(event.detail.value), barShown: false }, () => this.setData({ barShown: true }));
  },

  cylOnSelect(event) {
    this.setData({ selected: event.detail.identifier, chosen: event.detail.title });
  },

  cylOnPlusTap() {
    this.setData({ chosen: t('Plus') });
    wx.showToast({ title: t('Plus'), icon: 'none' });
  },

  cylOnLongPressItem(event) {
    this.setData({ chosen: `${event.detail.title}: ${event.detail.itemIdentifier}` });
  },
});
