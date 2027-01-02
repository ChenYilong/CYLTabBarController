/**
 * [EN] Home: the table of the Objective-C example's first tab (Example/Classes/Module/Home/CYLHomeViewController), as
 *      AGENTS.md "Demo table rows" asks: the shared demo sections (UIViewController+CYLSettingsSection), the Tab Bar
 *      Gallery row and the badge rows, in the same order, from Example-Shared/DemoList/demo-list.json (shared/demo_list.js,
 *      made by scripts/cyl_sync_shared.js). Rows the mini program supports act on the app's tab bar state; the others
 *      say they are only in the iOS example.
 * [CN] 首页：Objective-C 示例第一个 Tab 的表格（Example/Classes/Module/Home/CYLHomeViewController），遵循 AGENTS.md
 *      「Demo table rows」：共用的演示 section（UIViewController+CYLSettingsSection）、Tab Bar Gallery 行与角标行，顺序相同，
 *      数据来自 Example-Shared/DemoList/demo-list.json（shared/demo_list.js，由 scripts/cyl_sync_shared.js 生成）。小程序支持的
 *      行会修改 App 的 TabBar 状态；其他行提示仅 iOS 示例提供。
 */
const cylTabPage = require('../../utils/cyl_tab_page');
const { cylPageScrolled } = require('../../utils/cyl_scroll_pause');
const { cylLanguage, cylMoreTable, cylSetLanguage, cylChosen, cylSystemLanguage } = require('../../utils/cyl_demo_localization');

/**
 * [EN] The languages of the Objective-C picker (CYLLocalization.swift), each with its flag and its own name.
 * [CN] Objective-C 语言选择器中的语言（CYLLocalization.swift），各带国旗与自身语言中的名字。
 */
const CYL_LANGUAGES = [['en', '🇺🇸', 'English'], ['zh-Hans', '🇨🇳', '简体中文'], ['hi', '🇮🇳', 'हिन्दी'], ['es', '🇪🇸', 'Español'], ['ar', '🇸🇦', 'العربية']];

function cylFlaggedName(language) {
  const entry = CYL_LANGUAGES.find(([code]) => code === language)
    || CYL_LANGUAGES.find(([code]) => code === language.split('-')[0]);
  return entry ? `${entry[1]} ${entry[2]}` : `🌐 ${language}`;
}
const { cylDemoConfiguration } = require('../../utils/cyl_demo_configuration');
const cylDemoList = require('../../shared/demo_list');
const { cylHomeAction, CYL_TAP_STEPS, CYL_SOUND_STEPS } = require('../../utils/cyl_home_actions');
const cylTeardown = require('../../utils/cyl_demo_teardown');
const { cylSectionIsTags, cylTagConfiguration } = require('../../utils/cyl_demo_tags');
const CYL_PAGE_SIZE = 5;
const { cylNextTabKey, cylDemoSelection } = require('../../utils/cyl_next_tab');
const { CYL_DEMO_SKINS, cylEffectiveSkin, cylSkinSummary, cylSkinPreview } = require('../../utils/cyl_demo_skins');

// [EN] UIColor.cyl_randomColor. [CN] 随机颜色。
const cylRandomColor = () => `#${Math.floor(Math.random() * 0xffffff).toString(16).padStart(6, '0')}`;

/**
 * [EN] The navigation bar's frame: below the status bar, as tall as the capsule plus its margins, the capsule's room
 *      kept free on the right; the menu's height leaves the tab bar free.
 * [CN] 导航栏的位置：位于状态栏下方，高度为胶囊按钮加上下边距，右侧留出胶囊按钮的位置；菜单高度不遮住 TabBar。
 */
function cylNavigationFrame() {
  try {
    const window = typeof wx.getWindowInfo === 'function' ? wx.getWindowInfo() : wx.getSystemInfoSync();
    const capsule = wx.getMenuButtonBoundingClientRect();
    const top = window.statusBarHeight || 20;
    const height = capsule.height + (capsule.top - top) * 2;
    return { top, height, right: window.windowWidth - capsule.left + 8, menuHeight: window.windowHeight - top - height - 150 };
  } catch {
    return { top: 20, height: 44, right: 100, menuHeight: 400 };
  }
}

// [EN] Badge animations drawn in CSS (index.wxss); the others show a still badge. [CN] 用 CSS 绘制的角标动画（index.wxss）；其他为静止角标。
const CYL_BADGE_ANIMATIONS = ['scale', 'shake', 'bounce', 'breathe', 'rotation'];

/**
 * [EN] A demo-list text in the current language (the example's languages; English otherwise).
 * [CN] 演示列表文字的当前语言版本（示例支持的语言；否则为英文）。
 */
function cylListText(text) {
  // [EN] The demo list's own tables (zh-Hans, zh-Hant), else the library's (hi, es, ar). [CN] 演示列表自己的表（zh-Hans、zh-Hant），否则为库的表（hi、es、ar）。
  const table = cylDemoList.strings[cylLanguage(cylDemoList.strings)] || cylMoreTable();
  return table[text] || text;
}

/**
 * [EN] `text` with every {name} filled from `values` ("—" for the ones the mini program does not have).
 * [CN] 用 `values` 填入 `text` 中的每个 {name}（小程序没有的值显示为「—」）。
 */
function cylFill(text, values) {
  return text.replace(/\{(\w+)\}/g, (match, name) => (values[name] !== undefined ? String(values[name]) : '—'));
}

/** [EN] A row's accessory: a check mark for the switches in `on`, else the list's own. [CN] 行的附件：`on` 中的开关显示勾选状态，否则使用列表自身的。 */
function cylRowAccessory(row, on) {
  if (!(row.id in on)) {
    return row.accessory;
  }
  return on[row.id] ? 'check' : 'none';
}

Component({
  behaviors: [cylTabPage],
  data: { sections: [], nav: { top: 20, height: 44, right: 100, menuHeight: 400, dots: [] }, navigationTitle: '', skinMenu: null },
  lifetimes: {
    attached() {
      // [EN] -[CYLHomeViewController viewDidLoad]: dots in random colors on "Flat Design" and "Liquid Glass".
      // [CN] 「Flat Design」与「Liquid Glass」按钮上的随机颜色红点。
      this.setData({ nav: Object.assign(cylNavigationFrame(), { dots: [cylRandomColor(), cylRandomColor()] }) });
      this.cylUnsubscribe = getApp().cyl_subscribe(() => this.cylRender());
    },
    detached() {
      if (this.cylUnsubscribe) {
        this.cylUnsubscribe();
      }
    },
  },
  pageLifetimes: {
    show() {
      this.cylRender();
    },
  },
  methods: {
    /**
     * [EN] The values of the {name} parts, from the app's tab bar state and its configuration.
     * [CN] {name} 部分的取值，来自 App 的 TabBar 状态及其配置。
     */
    cyl_values(state, configuration) {
      const items = configuration.CYLTabBarControllerTabBarItemsAttributes || [];
      // [EN] Item 13: the bar's titlePositionAdjustment, "(%g, %g)". [CN] 第 13 项：TabBar 的 titlePositionAdjustment，「(%g, %g)」。
      const offset = /\{\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\}/.exec(String(configuration.CYLTabBarControllerTitlePositionAdjustment || '{0, 0}'));
      const loginTabs = items.filter((item) => (configuration.CYLTabBarControllerLoginRequiredTabBarItemIdentifiers || [])
        .includes(item.CYLTabBarItemIdentifier)).map((item) => this.t(item.CYLTabBarItemTitle));
      const bar = this.cyl_tabBar();
      const slots = bar ? bar.data.cylSlots : [];
      // [EN] Item 28: the bar's own `selectedIndex` (the position in the tab order, the plus button counted, also for a tab folded into "More"). [CN] 第 28 项：TabBar 自己的 `selectedIndex`（Tab 顺序中的位置，PlusButton 计入，折叠进「More」的 Tab 也适用）。
      const selection = cylDemoSelection(slots, bar ? bar.data.selectedIndex : -1);
      return {
        titleOffset: offset ? `(${Number(offset[1])}, ${Number(offset[2])})` : '(0, 0)',
        // [EN] Item 14: the standardAppearance theme's name. [CN] 第 14 项：standardAppearance 主题名。
        appearance: this.t(state.overrides?.cylDemoAppearance || 'Original'),
        // [EN] Item 16: the code name, not translated, as iOS. [CN] 第 16 项：代码名，与 iOS 一样不翻译。
        scrollBehavior: state.scrollBehavior || 'Automatic',
        // [EN] Items 30, 35, 37. [CN] 第 30、35、37 项。
        touchScale: Number(state.overrides?.cylDemoTouchableArea?.scale || 1).toFixed(1),
        longPress: String(configuration.CYLTabBarControllerTabBarItemLongPressDuration || 0.5),
        doubleTap: String(configuration.CYLTabBarControllerTabBarItemDoubleTapInterval || 0.35),
        adjacent: state.adjacentResult || '-',
        // [EN] cyl_themeSettingsCell: the skin, " · Follow the system Dark Mode" when it does. [CN] 当前皮肤；跟随系统时加上「 · 跟随系统深色模式」。
        skin: this.t(cylEffectiveSkin(state).name) + (state.skinFollowsSystem ? ` · ${this.t('Follow the system Dark Mode')}` : ''),
        login: this.t(state.loggedIn ? 'Logged in' : 'Logged out'),
        loginTabs: loginTabs.join(', ') || '—',
        // [EN] Item 33: the names of the current steps. [CN] 第 33 项：当前步骤的名字。
        tapAnimation: this.t(CYL_TAP_STEPS[state.overrides?.cylDemoTapStep || 0].name),
        tapSound: this.t(CYL_SOUND_STEPS[state.overrides?.cylDemoSoundStep || 0].name),
        indexWithoutPlus: selection.indexWithoutPlus,
        selectedIndex: selection.selectedIndex,
        selectedTitle: selection.title,
      };
    },

    /**
     * [EN] The "Release the tab bar controller (in 3 s)" row: arms a dealloc callback on the cyl-tab-bar of every loaded tab page,
     *      counts 3 s down (the row's status follows), then wx.reLaunch destroys the tab pages and their bars and shows the released
     *      page (utils/cyl_demo_teardown.js).
     * [CN] 「Release the tab bar controller (in 3 s)」行：在每个已加载 Tab 页面的 cyl-tab-bar 上登记 dealloc 回调，倒计时 3 秒（该行状态
     *      随之更新），然后 wx.reLaunch 销毁 Tab 页面及其 TabBar，并显示释放后的页面（utils/cyl_demo_teardown.js）。
     */
    cyl_releaseTabBars() {
      const pages = getApp().cylLoadedTabPages || {};
      const bars = Object.keys(pages).map((route) => {
        const page = pages[route];
        const host = typeof page.getTabBar === 'function' ? page.getTabBar() : null;
        return { bar: host ? host.selectComponent('#cyl-tab-bar') : null, name: route };
      });
      cylTeardown.cylStart(bars, () => this.cylRender(), () => wx.reLaunch({ url: '/pages/released/index' }));
    },

    cyl_tabBar() {
      const tabBar = typeof this.getTabBar === 'function' ? this.getTabBar() : null;
      return tabBar ? tabBar.selectComponent('#cyl-tab-bar') : null;
    },

    cylRender() {
      const state = getApp().globalData.cylTabBarState;
      const skin = cylEffectiveSkin(state);
      const configuration = cylDemoConfiguration(state.overrides, skin);
      const values = this.cyl_values(state, configuration);
      const sections = cylDemoList.sections.map((section) => {
        // [EN] Issue #216: every skin, one row each (cyl_themeListCell): name, what it changes, icon or swatch, a check on the current one.
        // [CN] Issue #216：所有皮肤，每行一个（cyl_themeListCell）：名字、修改的内容、图标或色块，当前皮肤带勾号。
        const rows = section.skins
          ? CYL_DEMO_SKINS.map((candidate) => ({
            id: `skin:${candidate.name}`,
            title: this.t(candidate.name),
            subtitle: this.t(cylSkinSummary(candidate)),
            preview: cylSkinPreview(candidate),
            accessory: candidate.name === skin.name ? 'check' : 'none',
          }))
          : section.rows.map((row) => this.cyl_row(row, values, state, configuration));
        const title = section.skins
          ? this.t('Skins: holidays and colors (%@)').replace('%@', String(CYL_DEMO_SKINS.length)) : cylListText(section.title);
        const shown = { id: section.id, title, rows };
        // [EN] A section of plain rows is one tag list (utils/cyl_demo_tags.js); the others keep their rows. [CN] 只含普通行的分组是一个 TagList（utils/cyl_demo_tags.js），其余分组保持为行。
        return cylSectionIsTags(shown) ? { ...shown, tagConfiguration: cylTagConfiguration(shown) } : shown;
      });
      // [EN] The teardown row (iOS CYLDemoReleaseRow, docs/Lifecycle-Library.md step 21): releases the tab bars after 3 s and the
      //      released page shows how many dealloc callbacks ran. [CN] 销毁行（对应 iOS 的 CYLDemoReleaseRow）：3 秒后释放 TabBar，
      //      释放后的页面显示执行了多少个 dealloc 回调。
      sections.push({
        id: 'teardown',
        title: this.t('Playback'),
        rows: [{ id: 'releaseTabBar', title: this.t('Release the tab bar controller (in 3 s)'), subtitle: cylTeardown.cylStatus(), accessory: 'none' }],
      });
      // [EN] The badge rows of CYLHomeViewController, after the demo sections. [CN] CYLHomeViewController 的角标行，在演示 section 之后。
      // [EN] The badge samples are tags like every other section: the main title, the long press callout (docs/instructions/examples.md). [CN] 角标样例与其他分组一样是 Tag：主标题，长按弹出浮框。
      const badgeSection = {
        id: 'badges',
        title: this.t('Badges'),
        rows: cylDemoList.badgeSamples.map((sample, index) => ({ id: `badge:${index}`, title: cylListText(sample.title), accessory: 'none' })),
      };
      sections.push({ ...badgeSection, tagConfiguration: cylTagConfiguration(badgeSection) });
      // [EN] MainTabBarController: the first page's title gets " (Liquid)" on Liquid Glass; a badge row sets "Home (N)".
      // [CN] MainTabBarController：液态玻璃下第一个页面的标题加上「 (Liquid)」；角标行设为「首页(N)」。
      const liquidGlass = state.itemStyle ? state.itemStyle === 'liquidGlass' : configuration.CYLTabBarControllerStyleType === 'liquidGlass';
      const navigationTitle = this.cylBadgeTitle || (liquidGlass ? `${this.t('Home')} (Liquid)` : this.t('Home'));
      // [EN] Starts with 5 sections; onReachBottom and viewport filling add the rest. [CN] 初始显示 5 个分组；触底或视口补齐时加载其余分组。
      this.cylAllSections = sections;
      this.cylShownSections = Math.max(this.cylShownSections || 0, CYL_PAGE_SIZE);
      this.setData({ sections: sections.slice(0, Math.min(this.cylShownSections, sections.length)), navigationTitle, skinMenu: this.data.skinMenu ? this.cyl_skinMenuRows(state) : null, ...this.cylRefreshTexts(this.cylShownSections, sections.length) }, () => this.cylFillViewport());
    },

    /**
     * [EN] The refresh header and load-more footer texts (CYLRefreshNormalHeader, CYLRefreshAutoNormalFooter): the footer
     *      reads "Loading more…" while sections remain and "No more data" after the last page.
     * [CN] 刷新头与上拉加载尾部的文字（CYLRefreshNormalHeader、CYLRefreshAutoNormalFooter）：还有分组时为「正在加载更多…」，最后一页后为「没有更多数据」。
     */
    cylRefreshTexts(shown, total) {
      return {
        cylRefreshingText: this.t('Refreshing…'),
        cylFooterText: this.t(shown >= total ? 'No more data' : 'Loading more…'),
      };
    },

    /**
     * [EN] Pull down to refresh (page `enablePullDownRefresh`): back to the first page, the rows read again, then the
     *      header closes; the next pages load again on scrolling.
     * [CN] 下拉刷新（页面 `enablePullDownRefresh`）：回到第一页并重新读取各行，然后收起刷新头；后续分组在滚动时再加载。
     */
    onPullDownRefresh() {
      this.cylShownSections = CYL_PAGE_SIZE;
      this.setData({ cylRefreshing: true });
      this.cylRender();
      setTimeout(() => {
        this.setData({ cylRefreshing: false });
        wx.stopPullDownRefresh();
        this.cylFillViewport();
      }, 800);
    },

    // [EN] -[CYLHomeViewController flatDesignTabBar:]. [CN] 用新的扁平样式 TabBar 替换当前 TabBar。
    cyl_onFlatDesign() {
      this.cylBadgeTitle = '';
      getApp().cyl_rebuildTabBar('flatDesign');
    },

    // [EN] -[CYLHomeViewController refreshTabBar:]. [CN] 重新创建液态玻璃 TabBar。
    cyl_onLiquidGlass() {
      this.cylBadgeTitle = '';
      getApp().cyl_rebuildTabBar('liquidGlass');
    },

    // [EN] -[CYLHomeViewController showThemePicker:]. [CN] 打开换肤菜单。
    cyl_onSkinButton() {
      this.setData({ skinMenu: this.cyl_skinMenuRows(getApp().globalData.cylTabBarState) });
    },

    cyl_closeSkinMenu() {
      this.setData({ skinMenu: null });
    },

    /**
     * [EN] The menu rows (cyl_themeMenuElements): every skin with its icon or swatch, a check on the current one (none
     *      while following the system), then "Follow the system Dark Mode".
     * [CN] 菜单行（cyl_themeMenuElements）：每个皮肤及其图标或色块，当前皮肤带勾号（跟随系统时不带），然后是「跟随系统深色模式」。
     */
    cyl_skinMenuRows(state) {
      const current = cylEffectiveSkin(state).name;
      return CYL_DEMO_SKINS.map((skin) => ({
        id: skin.name,
        title: this.t(skin.name),
        preview: cylSkinPreview(skin),
        checked: !state.skinFollowsSystem && skin.name === current,
      })).concat([{ id: 'system', title: this.t('Follow the system Dark Mode'), preview: { swatch: '#8E8E93', glyph: '◐' }, checked: Boolean(state.skinFollowsSystem) }]);
    },

    cyl_onSkinMenuRow(event) {
      const id = event.currentTarget.dataset.id;
      const app = getApp();
      this.setData({ skinMenu: null });
      if (id === 'system') {
        app.cyl_setSkinFollowsSystem(!app.globalData.cylTabBarState.skinFollowsSystem);
      } else {
        app.cyl_setSkin(id);
      }
    },

    /**
     * [EN] A demo row: its texts with the current values, a checkmark on the update rows that are on
     *      (UIViewController+CYLTabBarItemUpdate.swift), and the FlatDesign-only rows dimmed with their note outside
     *      FlatDesign (CYLFlatDesignTableViewController).
     * [CN] 演示行：带当前值的文字；已开启的更新行带勾号（UIViewController+CYLTabBarItemUpdate.swift）；非扁平样式下，
     *      仅扁平样式支持的行变灰并显示说明（CYLFlatDesignTableViewController）。
     */
    cyl_row(row, values, state, configuration) {
      const updates = state.overrides?.cylDemoUpdates || {};
      const on = {
        changeTabTitle: updates.changeTabTitle,
        switchTabIcon: updates.homeIcon === 'custom',
        downloadNetworkIcon: updates.homeIcon === 'network',
        gifIcon: updates.homeIcon === 'gif',
        allNetworkIcons: updates.allIcons === 'network',
        allLocalIcons: updates.allIcons === 'local',
        allTitles: updates.allTitles,
        replaceNeighbors: Boolean(state.overrides?.cylDemoReplaced),
      };
      const flatOnly = row.id === 'flatBackground';
      const unsupported = flatOnly && configuration.CYLTabBarControllerStyleType !== 'flatDesign';
      // [EN] Item 11: "🌐 Language：<flag> <name>"; the subtitle stays in WeChat's language (CYLLocalizedStringForLanguage nil).
      // [CN] 第 11 项：「🌐 语言：<国旗> <名字>」；副标题保持微信语言（CYLLocalizedStringForLanguage nil）。
      if (row.id === 'language') {
        return {
          id: row.id,
          title: `🌐 ${this.t('Language')}：${cylFlaggedName(cylChosen() || cylSystemLanguage())}`,
          subtitle: this.cyl_systemText('Tap to change the language'),
          accessory: row.accessory,
          checked: false,
        };
      }
      return {
        id: row.id,
        title: cylFill(cylListText(row.title), values),
        subtitle: flatOnly && !unsupported ? '' : cylFill(cylListText(row.subtitle), values),
        accessory: cylRowAccessory(row, on),
        checked: this.cyl_isOn(row.id, state),
        dimmed: unsupported,
        // [EN] Item 30: the slider of touchableAreaScale (1 to 3). [CN] 第 30 项：touchableAreaScale 滑块（1 到 3）。
        slider: row.id === 'touchableArea' ? Number(values.touchScale) : null,
      };
    },

    /**
     * [EN] A text in WeChat's language, whatever language is chosen. [CN] 无论选择了哪种语言，都使用微信语言的文字。
     */
    cyl_systemText(key) {
      const chosen = cylChosen();
      cylSetLanguage(null);
      const text = this.t(key);
      cylSetLanguage(chosen);
      return text;
    },

    /**
     * [EN] Item 11 (CYLLocalization.swift): the five languages and "Follow system"; a choice builds every page again in
     *      it (wx.reLaunch, as -[UIWindow cyl_setRootViewControllerProvider:]); Arabic lays the pages and the bar out
     *      right to left.
     * [CN] 第 11 项（CYLLocalization.swift）：五种语言与「跟随系统」；选择后用该语言重新创建所有页面（wx.reLaunch，对应
     *      -[UIWindow cyl_setRootViewControllerProvider:]）；阿拉伯语从右到左布局页面与 TabBar。
     */
    cyl_chooseLanguage() {
      wx.showActionSheet({
        alertText: this.t('Language'),
        itemList: CYL_LANGUAGES.map(([code]) => cylFlaggedName(code)).concat([this.t('Follow system')]),
        success: (result) => {
          const entry = CYL_LANGUAGES[result.tapIndex];
          this.cyl_setLanguage(entry ? entry[0] : null);
        },
      });
    },

    cyl_setLanguage(language) {
      cylSetLanguage(language);
      getApp().globalData.cylLanguage = language;
      wx.reLaunch({ url: '/pages/home/index' });
    },

    // [EN] Switch rows that the mini program has. [CN] 小程序支持的开关行。
    cyl_isOn(id, state) {
      if (id === 'login') {
        return Boolean(state.loggedIn);
      }
      if (id === 'swipe') {
        return Boolean(state.overrides?.CYLTabBarControllerSwipeToSwitchTab);
      }
      if (id === 'touchableArea') {
        return Boolean(state.overrides?.cylDemoTouchableArea?.shows);
      }
      if (id === 'longPress') {
        return Boolean(state.longPressEnabled);
      }
      return false;
    },

    cyl_badgeText(sample) {
      const maximum = sample.maximum || 99;
      const number = Number(sample.value);
      return Number.isFinite(number) && sample.value !== '' && number > maximum ? `${maximum}+` : sample.value;
    },

    cyl_badgeStyle(sample) {
      let style = '';
      if (sample.color) {
        style += `background-color: ${sample.color};`;
      }
      if (sample.textColor) {
        style += `color: ${sample.textColor};`;
      }
      if (sample.italic) {
        style += 'font-style: italic;';
      }
      if (sample.fontSize) {
        style += `font-size: ${sample.fontSize}px;`;
      }
      if (sample.borderWidth) {
        style += `border: ${sample.borderWidth}px solid ${sample.borderColor === 'dynamic' ? 'var(--cyl-background, #ffffff)' : sample.borderColor};`;
      }
      if (sample.radius) {
        style += `width: ${sample.radius * 2}px; height: ${sample.radius * 2}px;`;
      }
      if (sample.margin) {
        style += `padding: 0 ${sample.margin / 2}px;`;
      }
      if (sample.cornerRadius) {
        style += `border-radius: ${sample.cornerRadius}px;`;
      }
      return style;
    },

    cylUpdate(change) {
      getApp().cyl_updateTabBarState(change);
    },

    cyl_override(change) {
      this.cylUpdate({ overrides: { ...getApp().globalData.cylTabBarState.overrides, ...change } });
    },

    // [EN] A tap on a tag does what a tap on its row did: `tagtap` {section: 0, item}, from the tag list of the section `data-section`.
    // [CN] 点击 Tag 与点击对应行效果相同：`tagtap` {section: 0, item}，来自 `data-section` 分组的 TagList。
    cyl_onTag(event) {
      const section = this.data.sections.find((candidate) => candidate.id === event.currentTarget.dataset.section);
      const row = section?.rows[event.detail.item];
      if (row) {
        this.cyl_onRow({ currentTarget: { dataset: { id: row.id } } });
      }
    },

    cyl_onRow(event) {
      const id = event.currentTarget.dataset.id;
      const state = getApp().globalData.cylTabBarState;
      if (id.startsWith('badge:')) {
        this.cyl_onBadge({ currentTarget: { dataset: { index: id.slice('badge:'.length) } } });
        return;
      }
      if (id.startsWith('skin:')) {
        getApp().cyl_setSkin(id.slice('skin:'.length));
        return;
      }
      const actions = {
        language: () => this.cyl_chooseLanguage(),
        // [EN] cyl_presentThemePickerFromView:completion: (issue #216). [CN] 打开换肤菜单（issue #216）。
        skin: () => this.cyl_onSkinButton(),
        // [EN] Item 28: cyl_selectedIndexIgnoringPlusButton = (current + 1) % count: the next tab without the plus
        //      button, back to the first after the last. [CN] 第 28 项：选中不含 PlusButton 的下一个 Tab，最后一个之后回到第一个。
        selectedIndex: () => {
          const bar = this.cyl_tabBar();
          if (!bar) {
            return;
          }
          bar.cylOnTap({ currentTarget: { dataset: { key: cylNextTabKey(bar.data.cylSlots) } } });
        },
        gallery: () => wx.navigateTo({ url: '/pages/glass/index' }),
        releaseTabBar: () => this.cyl_releaseTabBars(),
        login: () => this.cylUpdate({ loggedIn: !state.loggedIn }),
        swipe: () => this.cyl_override({ CYLTabBarControllerSwipeToSwitchTab: !state.overrides?.CYLTabBarControllerSwipeToSwitchTab }),
      };
      if (actions[id]) {
        actions[id]();
      } else {
        cylHomeAction(id)(this.cyl_actionContext(id));
      }
    },

    /**
     * [EN] What the actions of utils/cyl_home_actions.js may use.
     * [CN] utils/cyl_home_actions.js 中各行为可以使用的接口。
     */
    cyl_actionContext(id) {
      const app = getApp();
      const row = this.data.sections.reduce((found, section) => found
        || (section.rows || []).find((candidate) => candidate.id === id), null) || { title: id, subtitle: '' };
      return {
        state: () => app.globalData.cylTabBarState,
        overrides: () => app.globalData.cylTabBarState.overrides || {},
        configuration: () => cylDemoConfiguration(app.globalData.cylTabBarState.overrides, cylEffectiveSkin(app.globalData.cylTabBarState)),
        update: (change) => this.cylUpdate(change),
        override: (change) => this.cyl_override(change),
        tabBar: () => this.cyl_tabBar(),
        toast: (title) => wx.showToast({ title, icon: 'none' }),
        open: (caseId) => wx.navigateTo({
          url: `/pages/demo/index?id=${encodeURIComponent(caseId)}&title=${encodeURIComponent(row.title)}&subtitle=${encodeURIComponent(row.subtitle || '')}`,
        }),
      };
    },

    /**
     * [EN] A badge row: shows its sample badge on the Discover tab (tap again to remove it).
     * [CN] 角标行：在「发现」Tab 上显示该示例角标（再次点击移除）。
     */
    // [EN] CYLHomeViewController: the navigation title becomes "Home (N)", then an orange page without navigation bar is pushed.
    // [CN] CYLHomeViewController：导航标题变为「首页(N)」，然后 push 一个无导航栏的橙色页面。
    cyl_onBadge(event) {
      const index = Number(event.currentTarget.dataset.index);
      this.cylBadgeTitle = this.t('Home (%@)').replace('%@', index);
      this.setData({ navigationTitle: this.cylBadgeTitle });
      wx.navigateTo({ url: `/pages/pushed/index?color=orange&note=${encodeURIComponent('Pushed by Home: the navigation bar is hidden')}` });
    },

    /**
     * [EN] Adds sections until the page extends past the viewport.
     * [CN] 继续加载分组，直到页面超出窗口。
     */
    cylFillViewport() {
      const all = this.cylAllSections || [];
      if (this.cylShownSections >= all.length) return;
      if (this.cylFillingViewport) { this.cylFillPending = true; return; }
      this.cylFillingViewport = true;
      this.createSelectorQuery().select('.cyl-page').boundingClientRect().exec((result) => {
        this.cylFillingViewport = false;
        const rerun = this.cylFillPending;
        this.cylFillPending = false;
        const page = result && result[0];
        const windowInfo = typeof wx.getWindowInfo === 'function' ? wx.getWindowInfo() : wx.getSystemInfoSync();
        const current = this.cylAllSections || [];
        if (!page && (this.cylFillRetries || 0) < 3 && this.cylShownSections < current.length) {
          // [EN] The page node is not rendered yet: retry shortly instead of stopping with a short list.
          // [CN] 页面节点尚未渲染：稍后重试，避免列表过短时停止加载。
          if (rerun) this.cylFillPending = true;
          this.cylFillRetries = (this.cylFillRetries || 0) + 1;
          setTimeout(() => this.cylFillViewport(), 100);
          return;
        }
        this.cylFillRetries = 0;
        if (!page || page.bottom > windowInfo.windowHeight || this.cylShownSections >= current.length) {
          if (rerun) this.cylFillViewport();
          return;
        }
        this.cylShownSections += CYL_PAGE_SIZE;
        this.setData({ sections: current.slice(0, this.cylShownSections), ...this.cylRefreshTexts(this.cylShownSections, current.length) }, () => this.cylFillViewport());
      });
    },

    onReachBottom() {
      const all = this.cylAllSections || [];
      const shown = this.cylShownSections || CYL_PAGE_SIZE;
      if (shown >= all.length) return;
      this.cylShownSections = shown + CYL_PAGE_SIZE;
      this.setData({ sections: all.slice(0, this.cylShownSections), ...this.cylRefreshTexts(this.cylShownSections, all.length) }, () => this.cylFillViewport());
    },

    /**
     * [EN] The Home row "Minimize / hide the TabBar on scroll": down hides the bar, up shows it.
     * [CN] 首页「滚动时隐藏 TabBar」行：向下滚动隐藏，向上显示。
     */
    onPageScroll(event) {
      cylPageScrolled(this, event);
      const state = getApp().globalData.cylTabBarState;
      const top = event.scrollTop;
      const last = this.cylLastScrollTop || 0;
      this.cylLastScrollTop = top;
      // [EN] Item 16: OnScrollDown hides on a scroll down and shows on a scroll up, OnScrollUp the other way; Automatic
      //      and Never leave the bar (on iOS Liquid Glass the system minimizes the bar instead of hiding it).
      // [CN] 第 16 项：OnScrollDown 向下滚动隐藏、向上显示，OnScrollUp 相反；Automatic 与 Never 不改变 TabBar（iOS 液态
      //      玻璃下由系统缩小 TabBar 而不是隐藏）。
      const behavior = state.scrollBehavior || 'Automatic';
      if ((behavior !== 'OnScrollDown' && behavior !== 'OnScrollUp') || Math.abs(top - last) < 8) {
        return;
      }
      const down = top > last && top > 60;
      const hidden = behavior === 'OnScrollDown' ? down : !down && top > 60;
      if (hidden !== Boolean(state.tabBarHidden)) {
        this.cylUpdate({ tabBarHidden: hidden });
      }
    },

    /**
     * [EN] Item 37: the ◀︎ / ▶︎ arrows call cylSwitchToAdjacentTab(-1 / 1); the row shows the result (YES / NO).
     * [CN] 第 37 项：◀︎ / ▶︎ 箭头调用 cylSwitchToAdjacentTab(-1 / 1)；该行显示结果（YES / NO）。
     */
    cyl_onArrow(event) {
      const bar = this.cyl_tabBar();
      const result = bar ? bar.cylSwitchToAdjacentTab(Number(event.currentTarget.dataset.step)) : false;
      this.cylUpdate({ adjacentResult: result ? 'YES' : 'NO' });
    },

    /**
     * [EN] Item 30: the switch shows the touchable area, the slider multiplies it (steps of 0.1).
     * [CN] 第 30 项：开关显示可点击区域，滑块按倍数扩大（步长 0.1）。
     */
    cyl_touchableArea(change) {
      const current = getApp().globalData.cylTabBarState.overrides?.cylDemoTouchableArea || { shows: false, scale: 1 };
      this.cyl_override({ cylDemoTouchableArea: { ...current, ...change } });
    },

    cyl_onTouchSlider(event) {
      this.cyl_touchableArea({ scale: Math.round(Number(event.detail.value) * 10) / 10 });
    },

    // [EN] A tap on a switch stays on the switch (its change event acts). [CN] 点击开关不传给所在行（由其 change 事件处理）。
    cylNoop() {},

    // [EN] A switch was flipped: the same as tapping its row. [CN] 拨动开关：与点击该行相同。
    cyl_onSwitch(event) {
      if (event.currentTarget.dataset.id === 'touchableArea') {
        this.cyl_touchableArea({ shows: Boolean(event.detail.value) });
        return;
      }
      this.cyl_onRow(event);
    },
  },
});
