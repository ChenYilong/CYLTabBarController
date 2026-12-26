/**
 * [EN] Written statically on Windows on 2026-12-09 and NOT yet built with hvigor nor run on a device (the pure part ran under node:
 *      entry/test/CYLRemoteConfigSkinLogic.test.mjs). The Android twin, verified on an emulator, is Example-Android/example-remoteconfig.
 * [CN] 2026-12-09 在 Windows 上静态编写，尚未用 hvigor 编译、也未在设备上运行（纯逻辑部分已在 node 下运行：entry/test/CYLRemoteConfigSkinLogic.test.mjs）。
 *      已在模拟器上验证的 Android 版本为 Example-Android/example-remoteconfig。
 *
 * [EN] The Remote Config SKIN demo for HarmonyOS (docs/Remote-Config-Example.md; handover docs/todo/20261207, section 0): Remote Config changes
 *      how the app looks without a release. The skins are the example's 17 (demo/DemoThemes.ets, the iOS list); the remote parameter
 *      `CYLTabBarControllerThemeIdentifier` names the one to show, `CYLDemoThemeFollowsSystem` makes dark mode pick "Dark", and `campaign` is a
 *      skin the app never shipped, made from the colors of the remote `CYLTabBarControllerThemes`. There is no skin picker: the lower half of
 *      the page is a FAKE CONSOLE that only publishes to a fake server on the device (CYLFakeRemoteConfigBackend); the app changes when it
 *      FETCHES and ACTIVATES. Three ways: A. at launch the last activated values decide the skin before the first frame; B. live ("Fetch & apply
 *      now", or a real-time update) without a new tab bar; C. "Fetch, apply at next launch". Badges: the remote tabs'
 *      `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` by identifier: at launch through the configuration
 *      (`CYLTabBarConfiguration.resultWithConfiguration(...).badges`), live by updating the same `CYLBadge` objects.
 *      hilog tag CYLRemoteConfigDemo (also on the page):
 *      `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>` and
 *      `badges=<tab>:<value> ...`. Launch parameters (EntryAbility): CYLFakePublish, CYLFakeFollows, CYLFakeOffline, CYLFakeBadge,
 *      CYLRemoteConfigMode (live | pending).
 *      Firebase: with rawfile RemoteConfigDemo/cyl_firebase_web_config.json (a Web app of the Firebase project, never committed) the fetch goes to
 *      Firebase Remote Config over REST (demo/remoteconfig/CYLFirebaseRest.ts; source FirebaseRest; Firebase has no HarmonyOS SDK) instead of the
 *      fake server. Not run against the real project yet.
 * [CN] 鸿蒙的 Remote Config 皮肤演示（docs/Remote-Config-Example.md；交接文档 docs/todo/20261207 第 0 节）：Remote Config 不发版就改变 App 的外观。
 *      皮肤是示例的 17 个（demo/DemoThemes.ets，即 iOS 列表）；远程参数 `CYLTabBarControllerThemeIdentifier` 指定显示哪一个，`CYLDemoThemeFollowsSystem`
 *      使深色模式选用 "Dark"，`campaign` 是 App 从未随包的皮肤，由远程 `CYLTabBarControllerThemes` 的颜色生成。没有换肤选择器：页面下半部分是 fake 控制台，
 *      只向设备上的 fake 服务器发布（CYLFakeRemoteConfigBackend）；App 在「拉取」并「激活」后才变化。三种方式：A. 启动时最近一次激活的值在第一帧之前决定皮肤；
 *      B. 实时（「Fetch & apply now」或实时更新），不创建新的 TabBar；C. 「Fetch, apply at next launch」。角标：按标识取远程 Tab 的
 *      `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes`：启动时通过配置（`CYLTabBarConfiguration.resultWithConfiguration(...).badges`），
 *      实时则原地更新同一批 `CYLBadge` 对象。hilog tag CYLRemoteConfigDemo（页面上也显示），格式见上。启动参数见上（EntryAbility）。
 *      Firebase：存在 rawfile RemoteConfigDemo/cyl_firebase_web_config.json（Firebase 项目的 Web 应用，从不提交）时，拉取改为通过 REST 访问 Firebase
 *      Remote Config（demo/remoteconfig/CYLFirebaseRest.ts；来源 FirebaseRest；Firebase 没有 HarmonyOS SDK），不再使用 fake 服务器。尚未对真实项目运行。
 */
import { hilog } from '@kit.PerformanceAnalysisKit';
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import {
  CYL_FIREBASE_WEB_CONFIG_FILE,
  CYLFirebaseFetchRequest,
  CYLFirebaseWebConfig,
  cylFirebaseFetchRequest,
  cylFirebaseWebConfigOf,
  cylRandomInstanceId,
  cylValuesFromFetchAnswer,
} from '../demo/remoteconfig/CYLFirebaseRest';
import {
  CYLTabBarController, CYLTabBarConfiguration, CYLTabBarItemAttributes, CYLBadge, CYLTabBarStyleType
} from 'cyl-tab-bar-controller';
import { CYLTagListView } from 'cyl-collection-view-classify-menu';
import { DemoTheme, DEMO_THEMES } from '../demo/DemoThemes';
import { DemoRow, DemoSection } from '../demo/DemoRows';
import { DemoTagLists } from '../demo/DemoTagList';
import { CYLFakeRemoteConfigBackend, CYLFakeFetch, CYLSkinStore } from '../demo/remoteconfig/CYLFakeRemoteConfig';
import {
  CYLSkinOverlay, CYLTabBadge, cylBadgesLine, cylChosenSkin, cylEmptyOverlay, cylIsThrottled, cylOverlayOf, cylPlateColors,
  cylRemoteSkinColors, cylRemoteSkinNames, cylStatusLine, cylTextOn, cylValuesFromTemplate, CYL_DEFAULT_SKIN, CYL_REMOTE_ONLY_SKIN
} from '../demo/remoteconfig/CYLRemoteConfigSkinLogic';

const CYL_TAG: string = 'CYLRemoteConfigDemo';
const CYL_TAB_IDENTIFIERS: string[] = ['home', 'message', 'me'];
const CYL_TAB_TITLES: string[] = ['Local Home', 'Local Message', 'Local Me'];
const CYL_NETWORK_TITLES: string[] = ['Home', 'Message', 'Me'];
const CYL_TAB_IMAGES: Resource[] = [$r('app.media.home_normal'), $r('app.media.message_normal'), $r('app.media.account_normal')];
const CYL_TAB_SELECTED_IMAGES: Resource[] = [$r('app.media.home_highlight'), $r('app.media.message_highlight'), $r('app.media.account_highlight')];

enum CYLFetchMode {
  Live,
  Pending,
}

/** [EN] The defaults with each tab's badge keys from the activated values (titles stay local). [CN] 默认值，并加上已激活值中每个 Tab 的角标键（标题保持本地）。 */
function cylConfiguration(badges: Record<string, CYLTabBadge>): Record<string, Object> {
  const items: Record<string, Object>[] = CYL_TAB_IDENTIFIERS.map((identifier: string, index: number) => {
    const item: Record<string, Object> = {};
    item['CYLTabBarItemTitle'] = CYL_TAB_TITLES[index];
    item['CYLTabBarItemIdentifier'] = identifier;
    const badge = badges[identifier];
    if (badge !== undefined) {
      Object.keys(badge).forEach((key: string) => {
        item[key] = badge[key];
      });
    }
    return item;
  });
  const configuration: Record<string, Object> = {};
  configuration['CYLTabBarControllerTabBarItemsAttributes'] = items;
  return configuration;
}

/** [EN] Shows `source`'s badge on `target`, a badge the tab bar already observes (as RemoteConfigDemo.ets). [CN] 在 TabBar 已在观察的 `target` 上显示 `source` 的角标。 */
function cylShowBadge(target: CYLBadge, source: CYLBadge): void {
  target.resetBadgeAppearance();
  target.backgroundColor = source.backgroundColor;
  target.textColor = source.textColor;
  target.fontSize = source.fontSize;
  target.centerOffset = source.centerOffset;
  target.radius = source.radius;
  target.maximumBadgeNumber = source.maximumBadgeNumber;
  target.borderColor = source.borderColor;
  target.borderWidth = source.borderWidth;
  const value: string | null = source.value;
  if (value === null) {
    target.clearBadge();
  } else if (value !== target.value) {
    target.showBadgeValue(value, source.animationType);
  }
}

@Entry
@Component
struct RemoteConfigSkinDemo {
  @State selectedIndex: number = 0;
  @State tabs: CYLTabBarItemAttributes[] = [];
  @State skin: DemoTheme = DEMO_THEMES[0];
  @State statusLine: string = '';
  @State badgesText: string = 'badges=none';
  @State serverText: string = '';
  @State styleType: CYLTabBarStyleType = CYLTabBarStyleType.LiquidGlass;
  /** [EN] Bumped to rebuild the tag lists' sections (switch titles, the server line). [CN] 递增以重建 TagList 的分组（开关标题、服务器行）。 */
  @State revision: number = 0;
  @StorageProp('cyl_colorMode') @Watch('cylOnColorModeChange') colorMode: string = 'light';
  private store?: CYLSkinStore;
  private activeOverlay: CYLSkinOverlay = cylEmptyOverlay();
  private lastFetch: number = 0;
  /** [EN] The Firebase Web app of rawfile cyl_firebase_web_config.json; undefined without the file (the fake server is used). [CN] rawfile cyl_firebase_web_config.json 中的 Firebase Web 应用；没有该文件时为 undefined（使用 fake 服务器）。 */
  private firebase?: CYLFirebaseWebConfig;
  private instanceId: string = cylRandomInstanceId();
  /** [EN] The tab bar's badges, given once; a live apply updates them in place. [CN] TabBar 的角标，只传入一次；实时应用时原地更新。 */
  private tabBadges: CYLBadge[] = [new CYLBadge(), new CYLBadge(), new CYLBadge()];
  private tagLists: DemoTagLists = new DemoTagLists();
  private realtimeListener: (version: number) => void = (version: number): void => {
    if (this.store?.realtime === true) {
      this.fetch(CYLFetchMode.Live, true);
    } else {
      this.refreshServer();
    }
  };

  aboutToAppear(): void {
    const context = getContext(this);
    this.store = new CYLSkinStore(context);
    try {
      this.firebase = cylFirebaseWebConfigOf(util.TextDecoder.create('utf-8').decodeToString(context.resourceManager.getRawFileContentSync(CYL_FIREBASE_WEB_CONFIG_FILE)));
    } catch (error) {
      // [EN] No file: the fake server. [CN] 没有该文件：使用 fake 服务器。
      this.firebase = undefined;
    }
    // [EN] The scripts' hand on the fake server, before anything reads it (EntryAbility, once). [CN] 脚本对 fake 服务器的操作，在任何读取之前（EntryAbility，一次）。
    const options = (AppStorage.get<string>('cylRemoteConfigSkinOptions') ?? '').split('|');
    AppStorage.setOrCreate('cylRemoteConfigSkinOptions', '');
    const option = (index: number): string => index < options.length ? options[index] : '';
    if (option(2).length > 0) {
      CYLFakeRemoteConfigBackend.setOffline(context, option(2) === 'true');
    }
    if (option(0).length > 0) {
      CYLFakeRemoteConfigBackend.publish(context, option(0), option(1).length > 0 ? option(1) === 'true' : undefined);
    }
    if (option(3).length > 0) {
      CYLFakeRemoteConfigBackend.publishBadge(context, 'message', option(3) === 'none' ? '' : option(3));
    }
    // [EN] A. at launch: a cold start activates what an earlier session fetched for it; the activated values decide the first frame.
    // [CN] A. 启动时：冷启动激活之前会话为它拉取的内容；已激活的值决定第一帧。
    this.store.promotePending();
    const active = this.store.active();
    this.activeOverlay = active ?? cylEmptyOverlay();
    CYLTabBarConfiguration.imageResolver = (name: string) => name;
    const result = CYLTabBarConfiguration.resultWithConfiguration(cylConfiguration(this.activeOverlay.badges), '1.0.0', false);
    result.badges.forEach((badge: CYLBadge, index: number) => {
      if (index < this.tabBadges.length) {
        cylShowBadge(this.tabBadges[index], badge);
      }
    });
    this.applySkin();
    this.report(active === undefined ? 'Bundled' : 'Activated', active !== undefined, 'launch', undefined);
    CYLFakeRemoteConfigBackend.subscribe(this.realtimeListener);
    const mode = option(4).toLowerCase();
    if (mode === 'live' || mode === 'pending') {
      this.fetch(mode === 'live' ? CYLFetchMode.Live : CYLFetchMode.Pending, false);
    }
  }

  aboutToDisappear(): void {
    CYLFakeRemoteConfigBackend.unsubscribe(this.realtimeListener);
  }

  cylOnColorModeChange(): void {
    this.applySkin();
  }

  /** [EN] The skins the app knows now: its 17 and the remote ones of the activated values. [CN] App 当前认识的皮肤：自己的 17 个与已激活值中的远程皮肤。 */
  private skinNames(): string[] {
    const names = DEMO_THEMES.map((theme: DemoTheme) => theme.name);
    cylRemoteSkinNames(this.activeOverlay.themes).forEach((name: string) => {
      if (names.indexOf(name) < 0) {
        names.push(name);
      }
    });
    return names;
  }

  /** [EN] The skin of `name`: a built-in one, else one made from the remote colors. [CN] 名为 `name` 的皮肤：内置的，否则由远程颜色生成。 */
  private theme(name: string): DemoTheme {
    const builtIn = DEMO_THEMES.find((theme: DemoTheme) => theme.name === name);
    if (builtIn !== undefined) {
      return builtIn;
    }
    const colors = cylRemoteSkinColors(this.activeOverlay.themes, name);
    return colors !== undefined ? new DemoTheme(name, colors.tint, colors.bar, colors.normal) : DEMO_THEMES[0];
  }

  /** [EN] Applies the activated skin to the tab bar and the page (Skins.kt `apply`), without a new tab bar. [CN] 把已激活的皮肤应用到 TabBar 与页面，不创建新的 TabBar。 */
  private applySkin(): void {
    const name = cylChosenSkin(this.activeOverlay.skin ?? CYL_DEFAULT_SKIN, this.skinNames(), this.activeOverlay.follows === true, this.colorMode === 'dark');
    const skin = this.theme(name);
    this.skin = skin;
    this.tabs = CYL_TAB_IDENTIFIERS.map((identifier: string, index: number) => {
      const icon: ResourceStr | undefined = skin.icons.length > 0 ? $rawfile(skin.iconPath(skin.icons[index % skin.icons.length])) : undefined;
      const item: CYLTabBarItemAttributes = {
        title: skin.titlePrefix !== undefined ? `${skin.titlePrefix} ${CYL_NETWORK_TITLES[index]}` : CYL_TAB_TITLES[index],
        image: icon ?? CYL_TAB_IMAGES[index],
        selectedImage: icon ?? CYL_TAB_SELECTED_IMAGES[index],
        identifier: identifier,
        imageURL: skin.iconURLs.length > 0 ? skin.iconURLs[index % skin.iconURLs.length][0] : undefined,
        selectedImageURL: skin.iconURLs.length > 0 ? skin.iconURLs[index % skin.iconURLs.length][1] : undefined,
      };
      return item;
    });
    this.refreshServer();
  }

  private refreshServer(): void {
    const context = getContext(this);
    const offline = CYLFakeRemoteConfigBackend.isOffline(context) ? ' (offline)' : '';
    const badge = CYLFakeRemoteConfigBackend.badge(context, 'message');
    this.serverText = `server v${CYLFakeRemoteConfigBackend.version(context)} skin=${CYLFakeRemoteConfigBackend.skin(context)}${offline}` +
      ` | app v${this.activeOverlay.version} skin=${this.skin.name} | server badge message=${badge.length > 0 ? badge : 'none'}`;
    this.revision += 1;
  }

  /** [EN] Asks the fake server for its values and activates them now (live) or at the next launch (pending). [CN] 向 fake 服务器请求值，立即（live）或下次启动时（pending）激活。 */
  private fetch(mode: CYLFetchMode, viaRealtime: boolean): void {
    const source = this.firebase !== undefined ? 'FirebaseRest' : 'FakeServer';
    const now = Date.now();
    if (cylIsThrottled(now, this.lastFetch, viaRealtime)) {
      this.report(source, false, 'throttled', 'Throttled: the minimum fetch interval is 3s.');
      return;
    }
    this.lastFetch = now;
    this.fetchOverlay().then((overlay: CYLSkinOverlay) => {
      if (mode === CYLFetchMode.Pending) {
        this.store?.savePending(overlay);
        this.report(source, true, 'pending', undefined, overlay.skin ?? CYL_DEFAULT_SKIN, overlay.version);
        return;
      }
      this.store?.saveActive(overlay);
      this.activeOverlay = overlay;
      this.applySkin();
      this.applyBadges(overlay.badges);
      hilog.info(0x0000, CYL_TAG, '%{public}s', 'rebuilt=false');
      this.report(source, true, 'live', undefined);
    }).catch((error: Error) => {
      this.report(source, false, 'none', error.message);
    });
  }

  /** [EN] The overlay of the values Firebase (REST) or the fake server delivers. [CN] Firebase（REST）或 fake 服务器下发的值所对应的覆盖层。 */
  private async fetchOverlay(): Promise<CYLSkinOverlay> {
    const firebase = this.firebase;
    if (firebase === undefined) {
      const result: CYLFakeFetch = await CYLFakeRemoteConfigBackend.fetch(getContext(this));
      return cylOverlayOf(cylValuesFromTemplate(result.template), result.version);
    }
    const request: CYLFirebaseFetchRequest = cylFirebaseFetchRequest(firebase, this.instanceId);
    const client = http.createHttp();
    try {
      const response = await client.request(request.url, {
        method: http.RequestMethod.POST,
        header: request.headers,
        extraData: request.body,
        connectTimeout: 15000,
        readTimeout: 30000,
        expectDataType: http.HttpDataType.STRING,
      });
      return cylOverlayOf(cylValuesFromFetchAnswer(response.responseCode, String(response.result)), this.activeOverlay.version + 1);
    } finally {
      client.destroy();
    }
  }

  /** [EN] B. live: the tab badges become the fetched ones, in place; a tab without one is cleared. [CN] B. 实时：Tab 角标原地变为拉取到的角标；没有角标的 Tab 被清除。 */
  private applyBadges(badges: Record<string, CYLTabBadge>): void {
    const result = CYLTabBarConfiguration.resultWithConfiguration(cylConfiguration(badges), '1.0.0', false);
    this.tabBadges.forEach((badge: CYLBadge, index: number) => cylShowBadge(badge, result.badges[index] ?? new CYLBadge()));
  }

  /** [EN] Forgets everything fetched; the server keeps what it published. [CN] 忘记所有已拉取的内容；服务器保留已发布的内容。 */
  private reset(): void {
    this.store?.clear();
    this.activeOverlay = cylEmptyOverlay();
    this.applySkin();
    this.applyBadges({});
    this.report('Bundled', false, 'reset', undefined);
  }

  private report(source: string, remote: boolean, applied: string, error: string | undefined, skin?: string, version?: number): void {
    this.statusLine = cylStatusLine(source, remote, skin ?? this.skin.name, version ?? this.activeOverlay.version, applied, error);
    this.badgesText = cylBadgesLine(CYL_TAB_IDENTIFIERS, this.tabBadges.map((badge: CYLBadge) => badge.value));
    hilog.info(0x0000, CYL_TAG, '%{public}s', this.statusLine);
    hilog.info(0x0000, CYL_TAG, '%{public}s', this.badgesText);
    this.refreshServer();
  }

  private row(id: string, title: string, subtitle: string, action: () => void): DemoRow {
    const item: DemoRow = { id: id, title: title, subtitle: subtitle, action: action };
    return item;
  }

  /** [EN] The client (the app) and the fake console (the server), as the Android page's sections. [CN] 客户端（App）与 fake 控制台（服务器），与 Android 页面的分组相同。 */
  private sections(): DemoSection[] {
    const context = getContext(this);
    const realtime = this.store?.realtime === true;
    const follows = this.store?.publishFollows === true;
    const client: DemoSection = { title: 'Client (the app)', rows: [
      this.row('fetch-live', 'Fetch & apply now', 'Live: the values are activated at once, no restart, no new tab bar.', () => this.fetch(CYLFetchMode.Live, false)),
      this.row('fetch-pending', 'Fetch, apply at next launch', 'Pending: stored now, activated at the next cold start; this screen does not change.',
        () => this.fetch(CYLFetchMode.Pending, false)),
      this.row('reset', 'Reset', 'Forget everything fetched and go back to the app\'s own look. The server keeps what it published.', () => this.reset()),
      this.row('realtime', `Real-time: ${realtime ? 'on' : 'off'}`, 'On: the server tells the app after a publish, which fetches and activates at once.', () => {
        if (this.store !== undefined) {
          this.store.realtime = !realtime;
        }
        this.refreshServer();
      }),
      this.row('style', `Tab bar: ${this.styleType === CYLTabBarStyleType.LiquidGlass ? 'Liquid Glass' : 'Flat Design'}`,
        'Liquid Glass by default (docs/instructions/examples.md); tap for FlatDesign.', () => {
          this.styleType = this.styleType === CYLTabBarStyleType.LiquidGlass ? CYLTabBarStyleType.FlatDesign : CYLTabBarStyleType.LiquidGlass;
          this.refreshServer();
        }),
    ] };
    const server: DemoSection = { title: 'Fake console (the server)', rows: [
      this.row('offline', `Server offline: ${CYLFakeRemoteConfigBackend.isOffline(context) ? 'on' : 'off'}`, 'On: every fetch fails and the app keeps its last skin.', () => {
        CYLFakeRemoteConfigBackend.setOffline(context, !CYLFakeRemoteConfigBackend.isOffline(context));
        this.refreshServer();
      }),
      this.row('follows', `Follow system: ${follows ? 'on' : 'off'}`, 'On: a publish also carries CYLDemoThemeFollowsSystem, so dark mode picks Dark.', () => {
        if (this.store !== undefined) {
          this.store.publishFollows = !follows;
        }
        this.refreshServer();
      }),
    ] };
    const skinNames = DEMO_THEMES.map((theme: DemoTheme) => theme.name);
    skinNames.push(CYL_REMOTE_ONLY_SKIN);
    const skins: DemoSection = { title: 'Publish a skin (the app changes only when it fetches)', rows: skinNames.map((name: string) =>
      this.row(`publish-${name}`, name, `Publishes ${name} to the fake server as a new template version.`, () => {
        CYLFakeRemoteConfigBackend.publish(context, name, this.store?.publishFollows === true);
        this.refreshServer();
      })) };
    const badges: DemoSection = { title: 'Publish a badge on Message (CYLTabBarItemBadgeValue)', rows: ['NEW', 'dot', '12', 'none'].map((value: string) =>
      this.row(`badge-${value}`, `Badge: ${value}`, `Publishes CYLTabBarItemBadgeValue = "${value === 'none' ? '' : value}" for the Message tab; the app shows it after a fetch.`, () => {
        CYLFakeRemoteConfigBackend.publishBadge(context, 'message', value === 'none' ? '' : value);
        this.refreshServer();
      })) };
    return [client, server, skins, badges];
  }

  @Builder
  cylPage(index: number, identifier: string) {
    Stack() {
      // [EN] The plate behind the glass takes the skin's colors (Skins.kt plateColors). [CN] 玻璃背后的背板取用皮肤的颜色。
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({ angle: 135, colors: cylPlateColors(this.skin.bar, this.skin.tint, this.colorMode === 'dark').map((color: string, i: number): [ResourceColor, number] => [color, i / 2]) })
      Scroll() {
        Column({ space: 6 }) {
          Text(`${CYL_TAB_TITLES[index] ?? identifier} · skin ${this.skin.name}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(cylTextOn(cylPlateColors(this.skin.bar, this.skin.tint, this.colorMode === 'dark')))
          Text(`${this.statusLine}\n${this.badgesText}`)
            .fontSize(12)
            .fontColor(cylTextOn(cylPlateColors(this.skin.bar, this.skin.tint, this.colorMode === 'dark')))
            .id(`cyl-remote-config-status-${identifier}`)
          Text(this.serverText)
            .fontSize(12)
            .fontColor(cylTextOn(cylPlateColors(this.skin.bar, this.skin.tint, this.colorMode === 'dark')))
          // [EN] `revision` in the key rebuilds the sections when a switch or the server changed. [CN] key 中的 `revision` 使开关或服务器变化后重建分组。
          ForEach([this.revision], (revision: number) => {
            CYLTagListView({ tagList: this.tagLists.listFor(identifier, this.sections()) })
          }, (revision: number) => `${identifier}-${revision}`)
        }
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 20, right: 20, top: 24, bottom: 120 })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Column() {
      CYLTabBarController({
        tabBarStyleType: this.styleType,
        barTintColor: this.skin.bar,
        tabBarItemsAttributes: this.tabs,
        badges: this.tabBadges,
        selectedIndex: $selectedIndex,
        userInterfaceStyle: this.skin.userInterfaceStyle,
        tabBarBackgroundColor: this.skin.bar ?? '',
        unselectedColor: this.skin.normal ?? '#808080',
        tintColor: this.skin.tint ?? '#007AFF',
        pageBuilder: (index: number, identifier: string) => {
          this.cylPage(index, identifier)
        },
      })
        .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
