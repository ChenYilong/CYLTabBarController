/**
 * Verified on 2026-12-08 on the Android x86_64 emulator: skin classic -> campaign (page, bar, titles); not run on iOS. The skin scenario is the one of
 * Example-Android/example-remoteconfig (docs/Remote-Config-Example.md). The page starts on the bundled skin "classic"; the buttons ask a source.
 *
 * The standalone Remote Config demo for React Native (docs/Remote-Config-Example.md). The tab bar first comes from the defaults in this
 * file (titles "Local ..."); the two buttons then ask a source for its values: the template in the app (RemoteConfigDemo/template.json, no
 * network, source BundledTemplate) or a template at an https URL (source TemplateUrl: this repository's branch on raw.githubusercontent.com).
 * Valid values replace the defaults key by key and the tab bar is made again through `configuration` (titles "Remote ..."); otherwise the
 * defaults stay. The result is one line on the screen and in the console: `source=<name> remote=<true|false> error=<message|null>`.
 * No Firebase REST source here: the secrets would have to be in the JS bundle. The iOS and Android demos read them at run time instead.
 * Run it on Android with `react-native run-android --main-component CYLRemoteConfigDemo` (the component is registered in index.js).
 *
 * Remote Config 的 React Native 独立演示（docs/Remote-Config-Example.md）。TabBar 先使用本文件的默认值（标题为 “Local ...”）；两个按钮随后向来源请求值：
 * App 内的模板（RemoteConfigDemo/template.json，无需网络，来源 BundledTemplate）或 https URL 上的模板（来源 TemplateUrl：本仓库分支在 raw.githubusercontent.com 上的文件）。
 * 值有效时按 key 覆盖默认值，并通过 `configuration` 重新创建 TabBar（标题为 “Remote ...”）；否则保留默认值。结果以一行显示在屏幕上并输出到控制台：
 * `source=<名称> remote=<true|false> error=<信息|null>`。这里没有 Firebase REST 来源：密钥会进入 JS 包，iOS 与 Android 演示改为在运行时读取密钥。
 * 在 Android 上运行：`react-native run-android --main-component CYLRemoteConfigDemo`（组件已在 index.js 中注册）。
 */
import { useCallback, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { CYLTabBar } from 'react-native-cyltabbar';

const TEMPLATE_URL =
  'https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/feat/firebase-remote-config/' +
  'Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json';

type Source = 'BundledTemplate' | 'TemplateUrl';
type Configuration = Record<string, unknown>;

/** The skins shipped in the app (same values as the Android demo's default_configuration.json). 随 App 发布的皮肤（与 Android 演示相同）。 */
const BUNDLED_SKINS = {
  classic: { CYLTabBarBackgroundColor: '#F9F9F9', CYLTabBarItemTitleColor: '#8E8E93', CYLTabBarItemSelectedTitleColor: '#007AFF', CYLTabBarItemIconColor: '#8E8E93', CYLTabBarItemSelectedIconColor: '#007AFF', CYLTabBarUserInterfaceStyle: 'light', accent: '#007AFF', pageBackground: '#FFFFFF', pageText: '#1C1C1E' },
  festival: { CYLTabBarBackgroundColor: '#B71C1C', CYLTabBarItemTitleColor: '#FFCDD2', CYLTabBarItemSelectedTitleColor: '#FFD54F', CYLTabBarItemIconColor: '#FFCDD2', CYLTabBarItemSelectedIconColor: '#FFD54F', CYLTabBarUserInterfaceStyle: 'dark', accent: '#C62828', pageBackground: '#FFEBEE', pageText: '#7F0000' },
  night: { CYLTabBarBackgroundColor: '#1C1C1E', CYLTabBarItemTitleColor: '#8E8E93', CYLTabBarItemSelectedTitleColor: '#0A84FF', CYLTabBarItemIconColor: '#8E8E93', CYLTabBarItemSelectedIconColor: '#0A84FF', CYLTabBarUserInterfaceStyle: 'dark', accent: '#0A84FF', pageBackground: '#000000', pageText: '#F2F2F7' },
};

/** The chosen skin's id and one of its named values. 所选皮肤的 id 及其命名值。 */
export function skinOf(configuration: Configuration): string {
  const id = configuration.CYLTabBarControllerThemeIdentifier;
  return typeof id === 'string' ? id : 'none';
}

export function skinColor(configuration: Configuration, name: string, fallback: string): string {
  const skins = configuration.CYLTabBarControllerThemes as Record<string, Record<string, unknown>> | undefined;
  const value = skins?.[skinOf(configuration)]?.[name];
  return typeof value === 'string' && /^#[0-9A-Fa-f]{6}$/.test(value) ? value : fallback;
}

function tab(title: string, image: string, identifier: string): Configuration {
  return {
    CYLTabBarItemTitle: title,
    CYLTabBarItemImage: `system:${image}`,
    CYLTabBarItemSelectedImage: `system:${image}.fill`,
    CYLTabBarItemIdentifier: identifier,
  };
}

/** The defaults: the same three tabs as the template, with local titles. 默认值：与模板相同的三个 Tab，标题为本地标题。 */
const DEFAULTS: Configuration = {
  CYLTabBarControllerThemeIdentifier: 'classic',
  CYLTabBarControllerThemes: BUNDLED_SKINS,
  CYLTabBarControllerTabBarItemsAttributes: [tab('Local Home', 'house', 'home'), tab('Local Message', 'message', 'message'), tab('Local Me', 'person', 'me')],
};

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

async function readTemplate(source: Source): Promise<string> {
  if (source === 'BundledTemplate') {
    return JSON.stringify(require('./RemoteConfigDemo/template.json'));
  }
  const response = await fetch(TEMPLATE_URL);
  const text = await response.text();
  if (!response.ok) throw new Error(`HTTP ${response.status}: ${text.slice(0, 300)}`);
  return text;
}

export function RemoteConfigDemo() {
  const [configuration, setConfiguration] = useState<Configuration>(DEFAULTS);
  const [selected, setSelected] = useState(0);
  const [status, setStatus] = useState('source=Defaults remote=false skin=classic error=null');

  const load = useCallback(async (source: Source) => {
    let line: string;
    try {
      const merged = merge(DEFAULTS, valuesFromTemplate(await readTemplate(source)));
      setConfiguration(merged);
      line = `source=${source} remote=true skin=${skinOf(merged)} error=null`;
    } catch (error) {
      setConfiguration(DEFAULTS);
      line = `source=${source} remote=false skin=${skinOf(DEFAULTS)} error=${error instanceof Error ? error.message : String(error)}`;
    }
    setStatus(line);
    console.info(`CYLRemoteConfigDemo: ${line}`);
  }, []);

  const items = (configuration.CYLTabBarControllerTabBarItemsAttributes as Configuration[] | undefined) ?? [];
  const pageText = skinColor(configuration, 'pageText', '#000000');
  const title = (items[selected]?.CYLTabBarItemTitle as string | undefined) ?? '';

  return (
    <View style={[styles.screen, { backgroundColor: skinColor(configuration, 'pageBackground', '#ffffff') }]}>
      <View style={styles.body}>
        <Text style={[styles.title, { color: pageText }]}>{title} · skin {skinOf(configuration)}</Text>
        <View style={{ height: 48, width: 160, marginTop: 16, backgroundColor: skinColor(configuration, 'accent', '#007AFF') }} />
        <Text style={[styles.status, { color: pageText }]} testID="cyl-remote-config-status">{status}</Text>
        <View style={styles.buttons}>
          <Pressable style={styles.button} onPress={() => void load('BundledTemplate')}><Text>Apply bundled template</Text></Pressable>
          <Pressable style={styles.button} onPress={() => void load('TemplateUrl')}><Text>Apply https template</Text></Pressable>
        </View>
      </View>
      <CYLTabBar
        style={styles.tabBar}
        configuration={configuration}
        selectedIndex={selected}
        onTabSelect={(index) => setSelected(index)}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#ffffff' },
  body: { flex: 1, padding: 24, paddingTop: 96 },
  title: { fontSize: 24, fontWeight: '500' },
  status: { marginTop: 16, fontSize: 13, color: '#666666' },
  buttons: { flexDirection: 'row', gap: 12, marginTop: 24 },
  button: { paddingVertical: 10, paddingHorizontal: 14, borderRadius: 8, borderWidth: StyleSheet.hairlineWidth, borderColor: '#999999' },
  tabBar: { width: '100%' },
});
