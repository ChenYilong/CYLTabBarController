/**
 * The Remote Config SKIN demo for React Native, the twin of Example-Android/example-remoteconfig (docs/Remote-Config-Example.md). Run it on
 * Android with `react-native run-android --main-component CYLRemoteConfigDemo` (registered in index.js). What Remote Config is for is changing
 * how the app looks without a release: the remote parameter `CYLTabBarControllerThemeIdentifier` names one of the 17 skins of src/CYLSkins.ts
 * ("Network" is the catalog's "Network icons"), or `campaign`, a skin the app never shipped, made from the colors in the remote
 * `CYLTabBarControllerThemes`; `CYLDemoThemeFollowsSystem` makes dark mode pick "Dark". There is no skin picker in the app: the lower half is a
 * FAKE CONSOLE that only publishes to a fake server (RemoteConfigSkin.ts), and the app changes when it FETCHES and ACTIVATES:
 *   A. at launch: the last activated values decide the skin of the first frame;
 *   B. live: "Fetch & apply now", or a real-time update (the server tells the app after a publish);
 *   C. "Fetch, apply at next launch": stored, activated at the next start of this screen ("Simulate next launch": the example has no storage
 *      library, so the server and the client live in memory and a JS reload starts both again; the Android demo keeps them on disk).
 * Badges: only `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` of the remote tabs are taken, by identifier, and added to the `items`
 * given to `CYLTabBar` (extra item attributes go into the configuration); the titles stay local. A live change hands NEW items: CYLTabBar sends
 * the new configuration and the native view builds the bar again, so the Android core shows the badges as at launch (the Android demo keeps its
 * tab bar and uses `updateTabBarItemAtIndex`). The badgeValues / badgeStyles props stay unset on purpose: a prop value would win over the file.
 * Lines on the screen and in the console (prefix CYLRemoteConfigDemo):
 *   `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`,
 *   `badges=<tab>:<value> ...`, and `server v<n> skin=... | app v<m> skin=...`.
 * "Fetch https template" reads the template on this repository's branch instead of the fake server (source TemplateUrl). With
 * android/app/google-services.json built in, React Native Firebase (RemoteConfigFirebase.ts) replaces the fake server (source FirebaseSdk), and a
 * version published in the Firebase console arrives as a real-time update; without it the fake server is used.
 * Run on 2026-12-09 (Windows): Jest (pure logic) and `tsc`; NOT run on a device or emulator yet (the earlier 3-skin version was, on 2026-12-08).
 *
 * React Native 的 Remote Config 换肤演示，对应 Example-Android/example-remoteconfig（docs/Remote-Config-Example.md）。Android 上运行：
 * `react-native run-android --main-component CYLRemoteConfigDemo`（已在 index.js 注册）。Remote Config 的用途是不发版就改变 App 的外观：远程参数
 * `CYLTabBarControllerThemeIdentifier` 指定 src/CYLSkins.ts 的 17 个皮肤之一（"Network" 即目录中的 "Network icons"），或 App 从未随包的 `campaign`
 * （由远程 `CYLTabBarControllerThemes` 的颜色生成）；`CYLDemoThemeFollowsSystem` 使深色模式选用 "Dark"。App 里没有换肤选择器：下半部分是 fake 控制台，
 * 只向 fake 服务器（RemoteConfigSkin.ts）发布，App 在「拉取」并「激活」后才变化：A. 启动时；B. 实时（按钮或实时更新）；C. 下次启动（“Simulate next
 * launch”：示例没有存储库，服务器与客户端都在内存中，重新加载 JS 后两者都重新开始；Android 演示保存在磁盘上）。角标：只按标识取远程 Tab 的
 * `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes`，加入交给 `CYLTabBar` 的 `items`（item 的额外属性会进入配置）；标题保持本地的。实时变化时交给
 * 新的 items：CYLTabBar 发送新配置，原生视图重新创建 TabBar，Android 核心与启动时一样显示角标（Android 演示保留 TabBar 并使用 `updateTabBarItemAtIndex`）。
 * badgeValues / badgeStyles 属性特意不设置：属性的值会优先于文件。屏幕与控制台中的行见上。“Fetch https template” 改为读取本仓库分支上的模板（来源
 * TemplateUrl）。构建时带有 android/app/google-services.json 时，React Native Firebase（RemoteConfigFirebase.ts）取代 fake 服务器（来源 FirebaseSdk），
 * Firebase 控制台发布的版本以实时更新到达；没有该文件时使用 fake 服务器。2026-12-09（Windows）已运行：Jest（纯逻辑）与 `tsc`；尚未在设备或模拟器上运行（之前的 3 皮肤版本已于
 * 2026-12-08 运行）。
 */
import { useCallback, useEffect, useReducer, useRef, useState } from 'react';
import { Platform, Pressable, ScrollView, StyleSheet, Text, useColorScheme, View } from 'react-native';
import { CYLTabBar } from 'cyl-tab-bar-controller-react-native';

import {
  CONSOLE_SKINS,
  FakeRemoteConfigServer,
  FETCHED_VERSION,
  MIN_FETCH_MILLIS,
  SkinClientStore,
  THEMES,
  badgesLine,
  overlayBadges,
  overlayOf,
  plateColors,
  shownSkin,
  skinNamed,
  statusLine,
  tabBarConfiguration,
  tabBarItems,
  textOn,
  type Configuration,
} from './RemoteConfigSkin';
import type { LocalTabImages } from './RemoteConfigSkin';
import { firebaseSourceIfConfigured } from './RemoteConfigFirebase';

const TEMPLATE_URL =
  'https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/feat/firebase-remote-config/' +
  'Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json';

/** A Remote Config template (`{"parameters": {...}}`) as values; a parameter that uses the in-app default is left out. 把模板转换为值，使用 App 内默认值的参数会被忽略。 */
export function valuesFromTemplate(text: string): Record<string, string> {
  const root = JSON.parse(text) as { parameters?: Record<string, { defaultValue?: { value?: unknown; useInAppDefault?: boolean } }> };
  if (!root.parameters || typeof root.parameters !== 'object') {
    throw new Error('The template has no "parameters" object.');
  }
  const values: Record<string, string> = {};
  for (const [key, parameter] of Object.entries(root.parameters)) {
    const defaultValue = parameter?.defaultValue;
    if (!defaultValue || defaultValue.useInAppDefault === true) continue;
    if (typeof defaultValue.value === 'string') values[key] = defaultValue.value;
  }
  return values;
}

/**
 * The defaults with the "CYL…" values on top, key by key: a value that starts with "{" or "[" is a JSON parameter, anything else stays text.
 * Throws when no parameter has a value, so the caller keeps its defaults (the iOS reader does the same).
 * 在默认值之上按 key 覆盖 “CYL…” 的值：以 "{" 或 "[" 开头的值是 JSON 参数，其余保持文本。没有任何参数有值时抛出错误，调用方因此保留默认值。
 */
export function merge(defaults: Configuration, values: Record<string, string>): Configuration {
  const merged: Configuration = { ...defaults };
  let count = 0;
  for (const key of Object.keys(values).sort((a, b) => a.localeCompare(b))) {
    if (!key.startsWith('CYL')) continue;
    const text = values[key]!.trim();
    if (!text) continue;
    merged[key] = text.startsWith('{') || text.startsWith('[') ? (JSON.parse(text) as unknown) : text;
    count += 1;
  }
  if (count === 0) throw new Error('Remote Config: no CYL parameter with a value.');
  return merged;
}

async function readUrlTemplate(): Promise<string> {
  const response = await fetch(TEMPLATE_URL);
  const text = await response.text();
  if (!response.ok) throw new Error(`HTTP ${response.status}: ${text.slice(0, 300)}`);
  return text;
}

/** [EN] The fake server and the client store of this JS session (see the header). [CN] 本 JS 会话的 fake 服务器与客户端存储（见文件头）。 */
const server = new FakeRemoteConfigServer(JSON.stringify(require('./RemoteConfigDemo/template.json')));
const store = new SkinClientStore();
/** [EN] The Firebase SDK source, looked up once: undefined without google-services.json. [CN] Firebase SDK 来源，只查找一次：没有 google-services.json 时为 undefined。 */
const firebase = firebaseSourceIfConfigured();
/**
 * [EN] Android draws no `system:` symbol, and a tab without an icon shows no badge: the bundled images of the main demo (App.tsx) there.
 * [CN] Android 不绘制 `system:` 符号，没有图标的 Tab 也不显示角标：在 Android 上使用主演示（App.tsx）内置的图片。
 */
const LOCAL_IMAGES: LocalTabImages | undefined = Platform.OS === 'android'
  ? {
      home: { image: require('../assets/home_normal.png'), selectedImage: require('../assets/home_highlight.png') },
      message: { image: require('../assets/message_normal.png'), selectedImage: require('../assets/message_highlight.png') },
      me: { image: require('../assets/account_normal.png'), selectedImage: require('../assets/account_highlight.png') },
    }
  : undefined;

type Mode = 'live' | 'pending';

function Tag({ label, onPress }: Readonly<{ label: string; onPress: () => void }>) {
  return (
    <Pressable style={styles.tag} onPress={onPress}>
      <Text style={styles.tagText}>{label}</Text>
    </Pressable>
  );
}

function SkinScreen({ onRelaunch, fetchAtLaunch = false }: Readonly<{ onRelaunch: () => void; fetchAtLaunch?: boolean }>) {
  const dark = useColorScheme() === 'dark';
  // [EN] A. at launch: a "cold start" activates the pending values first. [CN] A. 启动时：「冷启动」先激活待生效的值。
  const [overlay, setOverlay] = useState<Configuration>(() => {
    store.promotePending();
    return { ...store.active };
  });
  const [selected, setSelected] = useState(0);
  const [status, setStatus] = useState('');
  // [EN] Redraws after a change of the fake server, which is not React state. [CN] fake 服务器（不是 React 状态）变化后重绘。
  const [, refresh] = useReducer((tick: number) => tick + 1, 0);
  const overlayRef = useRef(overlay);
  overlayRef.current = overlay;

  const activeVersion = Number(overlay[FETCHED_VERSION] ?? 0);
  const skin = shownSkin(overlay, dark);

  const report = useCallback(
    (source: string, remote: boolean, applied: string, error?: string, shown?: string, version?: number) => {
      const current = overlayRef.current;
      const line = statusLine(source, remote, shown ?? shownSkin(current, dark), version ?? Number(current[FETCHED_VERSION] ?? 0), applied, error);
      // [EN] Remote values are part of the line, so line breaks are removed before logging: one result is one log line.
      // [CN] 行中含有远程的值，因此记录前去掉换行：一个结果就是一行日志。
      console.info(`CYLRemoteConfigDemo: ${line.replace(/[\r\n]+/g, ' ')}`);
      console.info(`CYLRemoteConfigDemo: ${badgesLine(overlayBadges(current)).replace(/[\r\n]+/g, ' ')}`);
      setStatus(line);
    },
    [dark],
  );

  /** [EN] Asks the source for its values and activates them now (live) or at the next launch (pending). [CN] 向来源请求值，并立即或在下次启动时激活。 */
  const fetchValues = useCallback(
    async (mode: Mode, viaRealtime = false, fromUrl = false) => {
      const sdk = fromUrl ? undefined : firebase;
      let source = 'FakeServer';
      if (fromUrl) source = 'TemplateUrl';
      else if (sdk) source = 'FirebaseSdk';
      const now = Date.now();
      // [EN] The SDK throttles on its own. [CN] SDK 自己限流。
      if (!fromUrl && !sdk && store.throttled(now, viaRealtime)) {
        report(source, false, 'throttled', `Throttled: the minimum fetch interval is ${MIN_FETCH_MILLIS / 1000}s.`);
        return;
      }
      store.lastFetchMillis = now;
      let next: Configuration;
      try {
        if (sdk) {
          next = overlayOf(merge({}, await sdk.fetch()), Number(overlayRef.current[FETCHED_VERSION] ?? 0) + 1);
        } else {
          const [version, template] = fromUrl ? [0, await readUrlTemplate()] : await server.fetch();
          next = overlayOf(merge({}, valuesFromTemplate(template)), version);
        }
      } catch (error) {
        report(source, false, 'none', error instanceof Error ? error.message : String(error));
        return;
      }
      if (mode === 'pending') {
        store.pending = next;
        report(source, true, 'pending', undefined, shownSkin(next, dark), Number(next[FETCHED_VERSION]));
        return;
      }
      store.active = next;
      overlayRef.current = next;
      setOverlay(next);
      report(source, true, 'live');
    },
    [dark, report],
  );

  useEffect(() => {
    report(store.active ? 'Activated' : 'Bundled', store.active !== undefined, 'launch');
    // [EN] The check on an emulator (scripts/remote-config-example-check-react-native.sh) waits for this fetch's line. [CN] 模拟器上的检查等待这次拉取的结果行。
    if (fetchAtLaunch) void fetchValues('live');
    const realtime = () => {
      if (store.realtime) void fetchValues('live', true);
    };
    const unsubscribeFirebase = firebase?.listen(realtime);
    const unsubscribeServer = server.subscribe(realtime);
    return () => {
      unsubscribeFirebase?.();
      unsubscribeServer();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const reset = () => {
    store.clear();
    overlayRef.current = {};
    setOverlay({});
    report('Bundled', false, 'reset');
  };

  const plate = plateColors(skinNamed(skin, overlay[THEMES]));
  const text = textOn(plate);
  const serverBadge = server.badge('message');
  const serverLine =
    `server v${server.version} skin=${server.skin}${server.offline ? ' (offline)' : ''} | app v${activeVersion} skin=${skin}` +
    ` | server badge message=${serverBadge || 'none'}`;
  const items = tabBarItems(overlay, dark, LOCAL_IMAGES);

  return (
    <View style={[styles.screen, { backgroundColor: plate[1] }]}>
      <ScrollView contentContainerStyle={styles.body}>
        <Text style={[styles.title, { color: text }]}>{items[selected]?.title ?? ''} · skin {skin}</Text>
        <Text style={[styles.status, { color: text }]} testID="cyl-remote-config-status">{`${status}\n${badgesLine(overlayBadges(overlay))}`}</Text>
        <Text style={[styles.status, { color: text }]}>{serverLine}</Text>
        <Text style={[styles.section, { color: text }]}>Client (the app)</Text>
        <View style={styles.tags}>
          <Tag label="Fetch & apply now" onPress={() => void fetchValues('live')} />
          <Tag label="Fetch, apply at next launch" onPress={() => void fetchValues('pending')} />
          <Tag label="Simulate next launch" onPress={onRelaunch} />
          <Tag label="Reset" onPress={reset} />
          <Tag label={`Real-time: ${store.realtime ? 'on' : 'off'}`} onPress={() => { store.realtime = !store.realtime; refresh(); }} />
          <Tag label="Fetch https template" onPress={() => void fetchValues('live', false, true)} />
        </View>
        <Text style={[styles.section, { color: text }]}>Fake console (the server)</Text>
        <View style={styles.tags}>
          <Tag label={`Server offline: ${server.offline ? 'on' : 'off'}`} onPress={() => { server.offline = !server.offline; refresh(); }} />
          <Tag label={`Follow system: ${store.publishFollows ? 'on' : 'off'}`} onPress={() => { store.publishFollows = !store.publishFollows; refresh(); }} />
        </View>
        <Text style={[styles.section, { color: text }]}>Publish a skin (the app changes only when it fetches)</Text>
        <View style={styles.tags}>
          {CONSOLE_SKINS.map((name) => (
            <Tag key={name} label={name} onPress={() => { server.publish(name, store.publishFollows); refresh(); }} />
          ))}
        </View>
        <Text style={[styles.section, { color: text }]}>Publish a badge on Message (CYLTabBarItemBadgeValue)</Text>
        <View style={styles.tags}>
          {['NEW', 'dot', '12', 'none'].map((value) => (
            <Tag key={value} label={`Badge: ${value}`} onPress={() => { server.publishBadge('message', value === 'none' ? '' : value); refresh(); }} />
          ))}
        </View>
      </ScrollView>
      <CYLTabBar
        style={styles.tabBar}
        items={items}
        configuration={tabBarConfiguration(overlay, dark)}
        selectedIndex={selected}
        onTabSelect={(index) => setSelected(index)}
      />
    </View>
  );
}

/** [EN] Restarts the screen for "Simulate next launch" (the pending values are activated as at a cold start). [CN] 为“Simulate next launch”重启界面。 */
export function RemoteConfigDemo({ fetchAtLaunch = false }: Readonly<{ fetchAtLaunch?: boolean }>) {
  const [launch, setLaunch] = useState(0);
  // [EN] Only the first screen fetches at launch; "Simulate next launch" activates the pending values instead. [CN] 只有第一个界面在启动时拉取；“Simulate next launch”改为激活待生效的值。
  return <SkinScreen key={launch} fetchAtLaunch={fetchAtLaunch && launch === 0} onRelaunch={() => setLaunch((value) => value + 1)} />;
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#ffffff' },
  body: { padding: 20, paddingTop: 72, paddingBottom: 24 },
  title: { fontSize: 24, fontWeight: '600' },
  status: { marginTop: 8, fontSize: 12 },
  section: { marginTop: 16, fontSize: 14, fontWeight: '600' },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, marginTop: 6 },
  tag: { paddingVertical: 8, paddingHorizontal: 12, borderRadius: 16, backgroundColor: 'rgba(255,255,255,0.55)' },
  tagText: { fontSize: 13, color: '#1C1C1E' },
  tabBar: { width: '100%' },
});
