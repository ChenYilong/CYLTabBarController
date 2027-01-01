/**
 * [EN] Me: the demo rows (not on the first tab, AGENTS.md "Demo table rows"). Each row changes the app's tab bar
 *      state, and every tab bar instance follows it: badges, skins, the style type, the tap animation and a
 *      login-required tab.
 * [CN] 我的：演示行（不在第一个 Tab 上，见 AGENTS.md「Demo table rows」）。每一行都会修改 App 的 TabBar 状态，
 *      所有 TabBar 实例都会跟随：角标、皮肤、样式、点击动画与需要登录的 Tab。
 */
const cylTabPage = require('../../utils/cyl_tab_page');
const { cylFeedRows } = require('../../utils/cyl_feed_rows');
const { cylPlayAll, cylRestartSelected, cylSetSpeed, cylSetLoops } = require('../../utils/cyl_item_players');
const { cylDemoConfiguration, cylInstalledAnimation, cylAvailableAnimationFiles } = require('../../utils/cyl_demo_configuration');

// [EN] Row titles of the animation packages. [CN] 动画包的行标题。
const CYL_ANIMATION_LABELS = { lottie: 'Lottie', pag: 'PAG', rive: 'Rive', gif: 'GIF' };

// [EN] The core's CYLTabBarItemStyle enum, shared by cyl-tab-bar and cyl-tab-bar-item. [CN] 核心层的 CYLTabBarItemStyle 枚举，cyl-tab-bar 与 cyl-tab-bar-item 共用。
const { CYLTabBarItemStyle, CYLGlassLensStyle } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_tab_bar_item_style');

// [EN] Row titles of the CYLGlassLensStyle values. [CN] CYLGlassLensStyle 各值的行标题。
const CYL_GLASS_LENS_LABELS = { regular: 'Liquid', skeuomorphic: 'Skeuomorphic liquid' };

const CYL_STYLE_TYPES = ['default', 'flatDesign', 'liquidGlass'];
const CYL_TAP_ANIMATIONS = [['none', 'None'], ['bounce', 'Bounce'], ['rotation', 'Rotation'], ['scale', 'Scale']];

Component({
  behaviors: [cylTabPage],
  data: {
    feedRows: [],
    skins: [],
    styleTypes: CYL_STYLE_TYPES,
    itemStyles: [''].concat(Object.values(CYLTabBarItemStyle)),
    currentItemStyle: '',
    glassLensStyles: [],
    currentGlassLensStyle: 'regular',
    animationSpeed: 1,
    animationLoop: false,
    tapAnimations: [],
    state: {},
    currentStyleType: '',
    currentTapAnimation: '',
    icons: 'lottie',
    installed: 'lottie',
    installedLabel: 'Lottie',
    animationAvailable: true,
  },
  lifetimes: {
    attached() {
      const themes = Object.keys(cylDemoConfiguration().CYLTabBarControllerThemes || {}).sort((a, b) => String(a).localeCompare(String(b)));
      this.setData({
        feedRows: cylFeedRows(),
        skins: [''].concat(themes),
        glassLensStyles: Object.values(CYLGlassLensStyle).map((value) => ({
          value, label: `${this.t(CYL_GLASS_LENS_LABELS[value])} · ${value}`,
        })),
        tapAnimations: CYL_TAP_ANIMATIONS.map(([value, key]) => ({ value, label: this.t(key) })),
      });
      this.cylUnsubscribe = getApp().cyl_subscribe((state) => this.cyl_showState(state));
      this.cyl_showState(getApp().globalData.cylTabBarState);
    },
    detached() {
      if (this.cylUnsubscribe) {
        this.cylUnsubscribe();
      }
    },
  },
  methods: {
    cyl_showState(state) {
      const configuration = cylDemoConfiguration(state.overrides);
      this.setData({
        state,
        currentStyleType: configuration.CYLTabBarControllerStyleType,
        currentItemStyle: state.itemStyle || '',
        currentGlassLensStyle: state.glassLensStyle || 'regular',
        animationSpeed: state.animationSpeed || 1,
        animationLoop: Boolean(state.animationLoop),
        currentTapAnimation: configuration.CYLTabBarControllerTabButtonTapAnimation,
        icons: state.overrides?.cylDemoIcons === 'images' || state.overrides?.cylDemoLottie === false
          ? 'images' : cylInstalledAnimation(),
        installed: cylInstalledAnimation(),
        installedLabel: this.t(CYL_ANIMATION_LABELS[cylInstalledAnimation()]),
        animationAvailable: cylInstalledAnimation() === 'lottie' || cylAvailableAnimationFiles().length > 0,
      });
    },
    cylUpdate(change) {
      getApp().cyl_updateTabBarState(change);
    },
    cyl_override(change) {
      this.cylUpdate({ overrides: { ...getApp().globalData.cylTabBarState.overrides, ...change } });
    },
    cyl_badge(event) {
      const value = event.currentTarget.dataset.value;
      const badges = { ...getApp().globalData.cylTabBarState.badges };
      if (value === 'clear') {
        Object.keys(badges).forEach((identifier) => {
          badges[identifier] = '';
        });
      } else {
        badges[event.currentTarget.dataset.identifier] = value;
      }
      this.cylUpdate({ badges });
    },
    // [EN] CYLMineViewController: shows the row number as Me's badge, then pushes a red page with the pop gesture off.
    // [CN] CYLMineViewController：把行号显示为「我的」的角标，然后 push 一个关闭返回手势的红色页面。
    cyl_onFeedRow(event) {
      const badges = { ...getApp().globalData.cylTabBarState.badges, me: String(event.currentTarget.dataset.index) };
      this.cylUpdate({ badges });
      wx.navigateTo({ url: `/pages/pushed/locked?color=red&note=${encodeURIComponent('Pushed by Me: the pop gesture is off')}` });
    },
    cyl_skin(event) {
      this.cylUpdate({ themeIdentifier: event.currentTarget.dataset.value });
    },
    // [EN] The tab bar of this page, whose icons the playback controls play through cylAnimatedItemPlayer() (utils/cyl_item_players.js).
    // [CN] 本页面的 TabBar，播放控件通过 cylAnimatedItemPlayer() 播放其图标（utils/cyl_item_players.js）。
    cyl_tabBar() {
      // [EN] No optional call `?.(`: WeChat DevTools may fail to compile it (test/cyl_syntax_guard.test.js). [CN] 不用可选调用 `?.(`：微信开发者工具可能无法编译（见 test/cyl_syntax_guard.test.js）。
      const tabBar = typeof this.getTabBar === 'function' ? this.getTabBar() : null;
      return tabBar ? tabBar.selectComponent('#cyl-tab-bar') : null;
    },
    cylTabBarPlayAll() {
      cylPlayAll(this.cyl_tabBar());
    },
    cyl_restart() {
      cylRestartSelected(this.cyl_tabBar());
    },
    cyl_speed(event) {
      const speed = Number(event.detail.value);
      if (speed !== getApp().globalData.cylTabBarState.animationSpeed) {
        cylSetSpeed(this.cyl_tabBar(), speed);
        this.cylUpdate({ animationSpeed: speed });
      }
    },
    cyl_loop(event) {
      cylSetLoops(this.cyl_tabBar(), event.detail.value);
      this.cylUpdate({ animationLoop: event.detail.value });
    },
    cylTabBarItemStyle(event) {
      this.cylUpdate({ itemStyle: event.currentTarget.dataset.value });
    },
    cyl_glassLensStyle(event) {
      this.cylUpdate({ glassLensStyle: event.currentTarget.dataset.value });
    },
    cyl_style(event) {
      this.cyl_override({ CYLTabBarControllerStyleType: event.currentTarget.dataset.value });
    },
    cyl_tapAnimation(event) {
      this.cyl_override({ CYLTabBarControllerTabButtonTapAnimation: event.currentTarget.dataset.value });
    },
    cyl_openBadgeTags() {
      wx.navigateTo({ url: '/pages/badge-tags/index' });
    },
    cyl_openTabScroll() {
      wx.navigateTo({ url: '/pages/tab-scroll/index' });
    },
    cyl_openSymmetry() {
      wx.navigateTo({ url: '/pages/symmetry/index' });
    },
    cyl_openMoreSheet() {
      wx.navigateTo({ url: '/pages/more-sheet/index' });
    },
    cyl_openItemPlayground() {
      wx.navigateTo({ url: '/pages/item/index' });
    },
    cyl_openPlayground() {
      wx.navigateTo({ url: '/pages/lottie/index' });
    },
    cyl_icons(event) {
      const icons = event.currentTarget.dataset.value;
      if (icons !== 'images' && !this.data.animationAvailable) {
        wx.showToast({ title: this.t('Run the PAG download first'), icon: 'none' });
        return;
      }
      const state = getApp().globalData.cylTabBarState;
      const change = { overrides: { ...state.overrides, cylDemoIcons: icons, cylDemoLottie: icons !== 'images' } };
      // [EN] The Rive icons (the iOS examples' icons.riv) are white strokes: like Example-Rive and Example-SwiftUI-Rive,
      //      which run in dark mode, Rive mode picks the dark skin when no other skin was chosen.
      // [CN] Rive 图标（iOS 示例的 icons.riv）是白色线条：与运行在深色模式下的 Example-Rive、Example-SwiftUI-Rive 一样，
      //      未选择其他皮肤时，Rive 模式使用深色皮肤。
      if (icons === 'rive' && (!state.themeIdentifier || state.themeIdentifier === 'light')) {
        change.themeIdentifier = 'dark';
      }
      this.cylUpdate(change);
    },
    cyl_swipeOption(event) {
      this.cyl_override({ CYLTabBarControllerSwipeToSwitchTab: event.detail.value });
    },
    cyl_boldTitles(event) {
      this.cyl_override({ cylDemoBoldTitles: event.detail.value });
    },
    cyl_loginRequired(event) {
      this.cyl_override({ CYLTabBarControllerLoginRequiredTabBarItemIdentifiers: event.detail.value ? ['CYLMineViewController'] : [] });
      this.cylUpdate({ loggedIn: !event.detail.value });
    },
  },
});
