/**
 * UNVERIFIED: written statically on 2026-12-09, not yet run in WeChat DevTools (Windows session). The logic is in
 * utils/cyl_remote_config_skin.js and tested under node (test/remote_config_skin_demo.test.js). The Android twin is
 * Example-Android/example-remoteconfig (verified on the emulator on 2026-12-08).
 *
 * [EN] The Remote Config SKIN demo for the mini program (docs/Remote-Config-Example.md, "The skin scenario"): Remote Config changes how the app
 *      looks without a release. The skin on screen is named by the remote parameter `CYLTabBarControllerThemeIdentifier` (one of the example's 17
 *      skins, or `campaign`, a skin the app never shipped, made from the remote `CYLTabBarControllerThemes`); `CYLDemoThemeFollowsSystem` makes
 *      dark mode pick Dark. There is no skin picker: the lower half of the page is a FAKE CONSOLE that only publishes to a fake server kept in
 *      wx storage (seeded from ../remote-config/template.json); the app changes when it FETCHES and ACTIVATES:
 *      A. at launch: the last activated values (pending ones first) decide the skin of the first render;
 *      B. live: "Fetch & apply now", or a real-time update after a publish (the switch is on the page);
 *      C. "Fetch, apply at next launch": stored, activated at the next cold start of this page.
 *      Badges: the remote tabs' `CYLTabBarItemBadgeValue` / `…Attributes` are put on the local tabs of the configuration; the cyl-tab-bar core shows
 *      them once per configuration content. Lines in the console (prefix "CYLRemoteConfigDemo: ") and on the page:
 *      `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`, then
 *      `badges=<tab>:<value> ...`. Page options for scripts: `fakePublish=<skin>`, `fakeFollows=true|false`, `fakeOffline=true|false`,
 *      `fakeBadge=NEW|dot|12|none`, `mode=live|pending`. Open it from DevTools: compile mode, page `pages/remote-config-skin/index`.
 * [CN] 小程序的 Remote Config「换肤」演示（docs/Remote-Config-Example.md，“换肤场景”）：Remote Config 不发版就改变 App 的外观。屏幕上的皮肤由远程参数
 *      `CYLTabBarControllerThemeIdentifier` 指定（示例的 17 个皮肤之一，或 `campaign`：App 从未随包、由远程 `CYLTabBarControllerThemes` 生成的皮肤）；
 *      `CYLDemoThemeFollowsSystem` 使深色模式选用 Dark。页面没有换肤选择器：页面下半部分是 fake 控制台，只向保存在 wx 存储中的 fake 服务器发布
 *      （初始内容为 ../remote-config/template.json）；App 在「拉取」并「激活」之后才变化：
 *      A. 启动时：最近一次已激活的值（待生效的先激活）决定首次渲染的皮肤；B. 实时：“Fetch & apply now”，或发布后的实时更新（开关在页面上）；
 *      C. “Fetch, apply at next launch”：保存，在本页面下次冷启动时激活。
 *      角标：远程 Tab 的 `CYLTabBarItemBadgeValue` / `…Attributes` 放到配置中的本地 Tab 上；cyl-tab-bar 核心对每份配置内容只显示一次。控制台（前缀
 *      "CYLRemoteConfigDemo: "）与页面上的行见上。供脚本使用的页面参数：`fakePublish=<皮肤>`、`fakeFollows=true|false`、`fakeOffline=true|false`、
 *      `fakeBadge=NEW|dot|12|none`、`mode=live|pending`。在开发者工具中打开：编译模式，页面 `pages/remote-config-skin/index`。
 */
const cylSymbols = require('../../shared/symbols');
const { cylTagConfiguration } = require('../../utils/cyl_demo_tags');
const skinDemo = require('../../utils/cyl_remote_config_skin');
const firebaseRest = require('../../utils/cyl_firebase_rest');

/**
 * [EN] The Firebase Web app of utils/cyl_firebase_web_config.js (never committed), or null without the file: then the fake server is used.
 * [CN] utils/cyl_firebase_web_config.js（从不提交）中的 Firebase Web 应用；没有该文件时为 null，此时使用 fake 服务器。
 */
function cylFirebaseWebConfig() {
  try {
    return firebaseRest.cylFirebaseWebConfigOf(require('../../utils/cyl_firebase_web_config'));
  } catch (error) {
    // [EN] No settings file (it is never committed): the fake server is used. [CN] 没有设置文件（从不提交）：使用 fake 服务器。
    return null;
  }
}

const CYL_TEMPLATE_FILE = '/pages/remote-config/template.json';
const CYL_TAG = 'CYLRemoteConfigDemo';

function cylTab(title, image, identifier) {
  return {
    CYLTabBarItemTitle: title,
    CYLTabBarItemImage: `system:${image}`,
    CYLTabBarItemSelectedImage: `system:${image}.fill`,
    CYLTabBarItemIdentifier: identifier,
  };
}

/** [EN] The local tabs; the bar is Liquid Glass first (docs/instructions/examples.md). [CN] 本地 Tab；TabBar 默认为液态玻璃。 */
function cylDefaults(flat) {
  return {
    CYLTabBarControllerStyleType: flat ? 'flatDesign' : 'liquidGlass',
    CYLTabBarControllerTabBarItemsAttributes: [cylTab('Local Home', 'house', 'home'), cylTab('Local Message', 'message', 'message'), cylTab('Local Me', 'person', 'me')],
  };
}

/** [EN] wx storage as the module's storage. [CN] 把 wx 存储作为模块的存储。 */
const cylStorage = {
  get: (key) => {
    try {
      const value = wx.getStorageSync(key);
      return value === '' ? undefined : value;
    } catch (error) {
      // [EN] Storage that cannot be read counts as empty: the demo starts from the bundled look. [CN] 无法读取的存储视为空：演示从内置外观开始。
      return undefined;
    }
  },
  set: (key, value) => wx.setStorageSync(key, value),
  remove: (key) => wx.removeStorageSync(key),
};

function cylSystemTheme() {
  const info = typeof wx.getAppBaseInfo === 'function' ? wx.getAppBaseInfo() : wx.getSystemInfoSync();
  return info?.theme === 'dark' ? 'dark' : 'light';
}

Page({
  data: {
    configuration: cylDefaults(false),
    symbolsByTheme: cylSymbols,
    selected: 'home',
    title: '',
    status: '',
    badges: '',
    server: '',
    plate: '',
    textColor: '#1C1C1E',
    sections: [],
  },

  onLoad(options) {
    this.cylFlat = false;
    this.cylTheme = cylSystemTheme();
    this.cylBackend = skinDemo.cylFakeBackend(cylStorage, () => wx.getFileSystemManager().readFileSync(CYL_TEMPLATE_FILE, 'utf-8'),
      (fn, ms) => setTimeout(fn, ms));
    this.cylStore = skinDemo.cylSkinStore(cylStorage);
    // [EN] With a Firebase Web app the fetches go to Firebase Remote Config over REST (source FirebaseRest); the console still drives the fake server.
    // [CN] 有 Firebase Web 应用时，拉取改为通过 REST 访问 Firebase Remote Config（来源 FirebaseRest）；控制台仍驱动 fake 服务器。
    const firebase = cylFirebaseWebConfig();
    this.cylClient = skinDemo.cylSkinClient({
      backend: firebase
        ? firebaseRest.cylFirebaseRestBackend(firebase, wx.request, () => (Number(this.cylClient.activeOverlay[skinDemo.CYL_FETCHED_VERSION]) || 0) + 1)
        : this.cylBackend,
      sourceName: firebase ? 'FirebaseRest' : 'FakeServer',
      store: this.cylStore,
      now: () => Date.now(),
      systemTheme: () => this.cylTheme,
      onChange: (result) => {
        console.info(`${CYL_TAG}: ${result.status}`);
        console.info(`${CYL_TAG}: ${result.badges}`);
        this.cylRefresh();
      },
    });
    // [EN] The scripts' hand on the fake server, before anything reads it. [CN] 脚本对 fake 服务器的操作，在任何读取之前。
    const query = options || {};
    if (query.fakeOffline !== undefined) this.cylBackend.setOffline(query.fakeOffline === 'true');
    if (query.fakePublish) {
      const follows = query.fakeFollows === undefined ? undefined : query.fakeFollows === 'true';
      this.cylBackend.publish(decodeURIComponent(query.fakePublish), follows);
    }
    if (query.fakeBadge) this.cylBackend.publishBadge('message', query.fakeBadge === 'none' ? '' : decodeURIComponent(query.fakeBadge));
    this.cylRealtime = () => {
      if (this.cylStore.realtime()) this.cylClient.fetch('live', true);
      else this.cylRefresh();
    };
    skinDemo.cylSubscribe(this.cylRealtime);
    if (wx.onThemeChange) {
      this.cylThemeListener = (result) => {
        this.cylTheme = result.theme === 'dark' ? 'dark' : 'light';
        this.cylRefresh();
      };
      wx.onThemeChange(this.cylThemeListener);
    }
    // [EN] A page load is this demo's cold start. [CN] 页面加载即本演示的冷启动。
    this.cylClient.launch(true);
    if (query.mode === 'live' || query.mode === 'pending') this.cylClient.fetch(query.mode, false);
  },

  onUnload() {
    skinDemo.cylUnsubscribe(this.cylRealtime);
    if (this.cylThemeListener && wx.offThemeChange) wx.offThemeChange(this.cylThemeListener);
  },

  /** [EN] Redraws the tab bar, the lines and the console from the client's state. [CN] 根据客户端状态重绘 TabBar、各行与控制台。 */
  cylRefresh() {
    const client = this.cylClient;
    const overlay = client.activeOverlay;
    const skin = skinDemo.cylSkinOf(overlay, this.cylTheme);
    const plate = skinDemo.cylPlate(skin);
    const tab = this.data.selected;
    this.setData({
      configuration: skinDemo.cylSkinConfiguration(cylDefaults(this.cylFlat), overlay, this.cylTheme, client.previousBadges),
      title: `${tab.charAt(0).toUpperCase()}${tab.slice(1)} · skin ${skinDemo.cylSkinName(overlay, this.cylTheme)}`,
      status: client.status,
      badges: skinDemo.cylBadgesLine(overlay),
      server: `${skinDemo.cylServerLine(this.cylBackend, overlay, this.cylTheme)} | server badge message=${this.cylBackend.badge('message') || 'none'}`,
      plate: plate.background,
      textColor: plate.text,
      sections: this.cylSections(),
    });
  },

  /** [EN] The tag list sections; `cylActions` maps "<section>:<index>" to what a tap does. [CN] TagList 的分组；`cylActions` 把 "<分组>:<下标>" 映射到点击的动作。 */
  cylSections() {
    const backend = this.cylBackend;
    const store = this.cylStore;
    const client = this.cylClient;
    const publishFollows = store.publishFollows();
    const sections = [
      { id: 'client', title: 'Client (the app)', rows: [
        { title: 'Fetch & apply now', subtitle: 'Live: the values are activated at once, no restart, no new tab bar.', action: () => client.fetch('live', false) },
        { title: 'Fetch, apply at next launch', subtitle: 'Pending: stored now, activated at the next cold start; this screen does not change.', action: () => client.fetch('pending', false) },
        { title: 'Reset', subtitle: "Forget everything fetched and go back to the app's own look. The server keeps what it published.", action: () => client.reset() },
        { title: `Real-time: ${store.realtime() ? 'on' : 'off'}`, subtitle: 'On: the server tells the app after a publish, which fetches and activates at once (Firebase real-time Remote Config).', action: () => { store.setRealtime(!store.realtime()); this.cylRefresh(); } },
        { title: `Flat Design: ${this.cylFlat ? 'on' : 'off'}`, subtitle: 'The tab bar is Liquid Glass by default; on: FlatDesign.', action: () => { this.cylFlat = !this.cylFlat; this.cylRefresh(); } },
      ] },
      { id: 'server', title: 'Fake console (the server)', rows: [
        { title: `Server offline: ${backend.isOffline() ? 'on' : 'off'}`, subtitle: 'On: every fetch fails and the app keeps its last skin.', action: () => { backend.setOffline(!backend.isOffline()); this.cylRefresh(); } },
        { title: `Follow system: ${publishFollows ? 'on' : 'off'}`, subtitle: 'On: a publish also carries CYLDemoThemeFollowsSystem, so dark mode picks Dark.', action: () => { store.setPublishFollows(!publishFollows); this.cylRefresh(); } },
      ] },
      { id: 'skins', title: 'Publish a skin (the app changes only when it fetches)', rows: skinDemo.CYL_CONSOLE_SKINS.map((name) => (
        { title: name, subtitle: `Publishes ${name} to the fake server as a new template version.`, action: () => { backend.publish(name, store.publishFollows()); this.cylRefresh(); } }
      )) },
      // [EN] A fixed badge, the kind Remote Config suits (not a live count). [CN] 适合 Remote Config 的固定角标（不是实时计数）。
      { id: 'badges', title: 'Publish a badge on Message (CYLTabBarItemBadgeValue)', rows: ['NEW', 'dot', '12', 'none'].map((value) => {
        const published = value === 'none' ? '""' : '"' + value + '"';
        return { title: `Badge: ${value}`, subtitle: `Publishes CYLTabBarItemBadgeValue = ${published} for the Message tab; the app shows it after a fetch.`, action: () => { backend.publishBadge('message', value === 'none' ? '' : value); this.cylRefresh(); } };
      }) },
    ];
    this.cylActions = {};
    return sections.map((section) => {
      const rows = section.rows.map((row, index) => {
        this.cylActions[`${section.id}:${index}`] = row.action;
        return { id: `${section.id}-${index}`, title: row.title, subtitle: row.subtitle };
      });
      return { id: section.id, tagConfiguration: cylTagConfiguration({ title: section.title, rows }) };
    });
  },

  /** [EN] `tagtap` {section: 0, item} from the tag list of the section `data-section`. [CN] 来自 `data-section` 分组 TagList 的 `tagtap`。 */
  cylOnTag(event) {
    const action = this.cylActions?.[`${event.currentTarget.dataset.section}:${event.detail.item}`];
    if (action) action();
  },

  cylOnSelect(event) {
    this.setData({ selected: event.detail.identifier });
    this.cylRefresh();
  },
});
