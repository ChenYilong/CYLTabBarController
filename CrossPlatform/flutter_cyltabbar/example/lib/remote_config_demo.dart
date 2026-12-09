// The Remote Config SKIN demo for Flutter, the twin of Example-Android/example-remoteconfig (docs/Remote-Config-Example.md). Run it with
// `flutter run -t lib/remote_config_demo.dart`. What Remote Config is for is changing how the app looks without a release: the remote
// parameter `CYLTabBarControllerThemeIdentifier` names one of the 17 skins of lib/cyl_skins.dart ("Network" is the catalog's "Network
// icons"), or `campaign`, a skin the app never shipped, made from the colors in the remote `CYLTabBarControllerThemes`;
// `CYLDemoThemeFollowsSystem` makes dark mode pick "Dark". There is no skin picker in the app: the lower half is a FAKE CONSOLE that only
// publishes to a fake server (lib/remote_config_skin.dart), and the app changes when it FETCHES and ACTIVATES:
//   A. at launch: the last activated values decide the skin of the first frame;
//   B. live: "Fetch & apply now", or a real-time update (the server tells the app after a publish);
//   C. "Fetch, apply at next launch": stored, activated at the next start of this page ("Simulate next launch": the example has no storage
//      plugin, so the server and the client live in memory and an app restart starts both again; the Android demo keeps them on disk).
// Badges: only `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` of the remote tabs are taken, by identifier, and written into the
// tabs of the configuration given to `CYLTabBar`; the tab titles stay the local ones. A live change hands a NEW configuration: CYLTabBar sends
// `setConfiguration` and the native view builds the bar again, so the Android core shows the badges as at launch (unlike the Android demo,
// which keeps its tab bar and uses `updateTabBarItemAtIndex`). The badgeValues / badgeStyles props are left empty on purpose: a prop value
// would win over the file. Lines on the screen and in the console (tag CYLRemoteConfigDemo):
//   `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`,
//   `badges=<tab>:<value> ...`, and `server v<n> skin=... | app v<m> skin=...`.
// "Fetch https template" reads the template on this repository's branch instead of the fake server (source TemplateUrl). With
// android/app/google-services.json built in, the Firebase SDK (lib/remote_config_firebase.dart) replaces the fake server (source FirebaseSdk),
// and a version published in the Firebase console arrives as a real-time update; without it the fake server is used.
// Run on 2026-12-09 (Windows): `flutter test` of the pure logic and `flutter analyze`; NOT run on a device or emulator yet (the earlier
// 3-skin version was, on 2026-12-07).
//
// Flutter 的 Remote Config 换肤演示，对应 Example-Android/example-remoteconfig（docs/Remote-Config-Example.md）。运行：
// `flutter run -t lib/remote_config_demo.dart`。Remote Config 的用途是不发版就改变 App 的外观：远程参数 `CYLTabBarControllerThemeIdentifier`
// 指定 lib/cyl_skins.dart 的 17 个皮肤之一（"Network" 即目录中的 "Network icons"），或 App 从未随包的 `campaign`（由远程
// `CYLTabBarControllerThemes` 的颜色生成）；`CYLDemoThemeFollowsSystem` 使深色模式选用 "Dark"。App 里没有换肤选择器：下半部分是 fake 控制台，
// 只向 fake 服务器（lib/remote_config_skin.dart）发布，App 在「拉取」并「激活」后才变化：A. 启动时：最近一次激活的值决定第一帧的皮肤；
// B. 实时：“Fetch & apply now”或实时更新；C. “Fetch, apply at next launch”：保存，在本页面下次启动时激活（“Simulate next launch”：示例没有存储插件，
// 服务器与客户端都在内存中，App 重启后两者都重新开始；Android 演示保存在磁盘上）。角标：只按标识取远程 Tab 的 `CYLTabBarItemBadgeValue` /
// `CYLTabBarItemBadgeAttributes`，写入交给 `CYLTabBar` 的配置中的 Tab；Tab 标题保持本地的。实时变化时交给新的配置：CYLTabBar 发送
// `setConfiguration`，原生视图重新创建 TabBar，Android 核心与启动时一样显示角标（与 Android 演示不同，后者保留 TabBar 并使用
// `updateTabBarItemAtIndex`）。badgeValues / badgeStyles 属性特意留空：属性的值会优先于文件。屏幕与控制台中的行（tag CYLRemoteConfigDemo）见上。
// “Fetch https template” 改为读取本仓库分支上的模板（来源 TemplateUrl）。构建时带有 android/app/google-services.json 时，Firebase SDK
// （lib/remote_config_firebase.dart）取代 fake 服务器（来源 FirebaseSdk），Firebase 控制台发布的版本以实时更新到达；没有该文件时使用 fake 服务器。
// 2026-12-09（Windows）已运行：纯逻辑的 `flutter test` 与 `flutter analyze`；尚未在设备或模拟器上运行（之前的 3 皮肤版本已于 2026-12-07 运行）。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';

import 'remote_config_firebase.dart';
import 'remote_config_skin.dart';

const String _templateUrl = 'https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/feat/firebase-remote-config/'
    'Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json';

/// The defaults: the same three tabs as the template, with local titles, and the Default skin. 默认值：与模板相同的三个 Tab（本地标题）与 Default 皮肤。
Map<String, Object?> remoteConfigDefaults() => {
      kThemeIdentifier: kDefaultSkin,
      kItems: localTabs(),
    };


/// A Remote Config template (`{"parameters": {...}}`) as values; a parameter that uses the in-app default is left out.
/// 把 Remote Config 模板转换为值；使用 App 内默认值的参数会被忽略。
Map<String, String> remoteConfigValuesFromTemplate(String text) {
  final root = jsonDecode(text);
  final parameters = root is Map ? root['parameters'] : null;
  if (parameters is! Map) {
    throw const FormatException('The template has no "parameters" object.');
  }
  final values = <String, String>{};
  parameters.forEach((key, parameter) {
    final defaultValue = parameter is Map ? parameter['defaultValue'] : null;
    if (defaultValue is! Map || defaultValue['useInAppDefault'] == true) return;
    final value = defaultValue['value'];
    if (value is String) values[key as String] = value;
  });
  return values;
}

/// The defaults with the "CYL…" values on top, key by key: a value that starts with "{" or "[" is a JSON parameter, anything else stays
/// text. Throws when no parameter has a value, so the caller keeps its defaults (the iOS reader does the same).
/// 在默认值之上按 key 覆盖 “CYL…” 的值：以 "{" 或 "[" 开头的值是 JSON 参数，其余保持文本。没有任何参数有值时抛出错误，调用方因此保留默认值。
Map<String, Object?> remoteConfigMerge(Map<String, Object?> defaults, Map<String, String> values) {
  final merged = Map<String, Object?>.of(defaults);
  var count = 0;
  for (final key in (values.keys.toList()..sort())) {
    if (!key.startsWith('CYL')) continue;
    final text = values[key]!.trim();
    if (text.isEmpty) continue;
    merged[key] = (text.startsWith('{') || text.startsWith('[')) ? jsonDecode(text) : text;
    count++;
  }
  if (count == 0) throw const FormatException('Remote Config: no CYL parameter with a value.');
  return merged;
}


Future<String> _readUrlTemplate() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(Uri.parse(_templateUrl));
    final response = await request.close().timeout(const Duration(seconds: 30));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}: ${text.length > 300 ? text.substring(0, 300) : text}');
    }
    return text;
  } finally {
    client.close();
  }
}

/// [EN] The fake server and the client store of this app process (see the header). [CN] 本 App 进程的 fake 服务器与客户端存储（见文件头）。
FakeRemoteConfigServer? _server;
final SkinClientStore _store = SkinClientStore();
/// [EN] The Firebase SDK source, looked up once: null without google-services.json. [CN] Firebase SDK 来源，只查找一次：没有 google-services.json 时为 null。
final Future<FirebaseRemoteConfigSource?> _firebase = FirebaseRemoteConfigSource.ifConfigured();
/// [EN] `--dart-define=CYL_REMOTE_CONFIG_MODE=live` (or `pending`): one fetch right after launch, for the CI check (the Android demo's
///      launch extra `CYLRemoteConfigMode`). [CN] `--dart-define=CYL_REMOTE_CONFIG_MODE=live`（或 `pending`）：启动后立即拉取一次，供 CI 检查（即 Android 演示的启动 extra `CYLRemoteConfigMode`）。
const String _launchMode = String.fromEnvironment('CYL_REMOTE_CONFIG_MODE');
bool _launchFetched = false;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: RemoteConfigDemoHost()));
}

/// [EN] Restarts the page for "Simulate next launch" (a new State: the pending values are activated as at a cold start). [CN] 为“Simulate next launch”重启页面（新的 State：待生效的值与冷启动时一样被激活）。
class RemoteConfigDemoHost extends StatefulWidget {
  const RemoteConfigDemoHost({super.key});

  @override
  State<RemoteConfigDemoHost> createState() => _RemoteConfigDemoHostState();
}

class _RemoteConfigDemoHostState extends State<RemoteConfigDemoHost> {
  int _launch = 0;

  @override
  Widget build(BuildContext context) =>
      RemoteConfigDemoPage(key: ValueKey(_launch), onRelaunch: () => setState(() => _launch += 1));
}

class RemoteConfigDemoPage extends StatefulWidget {
  const RemoteConfigDemoPage({super.key, required this.onRelaunch});

  final VoidCallback onRelaunch;

  @override
  State<RemoteConfigDemoPage> createState() => _RemoteConfigDemoPageState();
}

enum _Mode { live, pending }

class _RemoteConfigDemoPageState extends State<RemoteConfigDemoPage> {
  Map<String, Object?> _overlay = {};
  int _selected = 0;
  String _status = '';
  FirebaseRemoteConfigSource? _firebaseSource;
  StreamSubscription<Object?>? _firebaseUpdates;
  void _realtime(int version) {
    if (_store.realtime) _fetch(_Mode.live, viaRealtime: true);
  }

  int get _activeVersion => (_overlay[kFetchedVersion] as num?)?.toInt() ?? 0;

  bool get _dark => MediaQuery.platformBrightnessOf(context) == Brightness.dark;

  String get _skin => shownSkin(_overlay, dark: _dark);

  @override
  void initState() {
    super.initState();
    // [EN] A. at launch: a "cold start" activates the pending values first. [CN] A. 启动时：「冷启动」先激活待生效的值。
    _store.promotePending();
    _overlay = Map<String, Object?>.of(_store.active ?? const {});
    // [EN] After the first frame: the report reads the platform brightness (MediaQuery). [CN] 第一帧之后：报告会读取系统明暗（MediaQuery）。
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureServer());
  }

  Future<void> _ensureServer() async {
    _server ??= FakeRemoteConfigServer(await rootBundle.loadString('assets/remote_config_demo/template.json'));
    if (!mounted) return;
    _server!.subscribe(_realtime);
    _firebaseSource = await _firebase;
    if (!mounted) return;
    _firebaseUpdates = _firebaseSource?.updates.listen((_) => _realtime(0), onError: (Object error) => debugPrint('CYLRemoteConfigDemo: real-time $error'));
    if (!_launchFetched && (_launchMode == 'live' || _launchMode == 'pending')) {
      _launchFetched = true;
      _fetch(_launchMode == 'live' ? _Mode.live : _Mode.pending);
    }
    _report(_store.active == null ? 'Bundled' : 'Activated', remote: _store.active != null, applied: 'launch');
  }

  @override
  void dispose() {
    _server?.unsubscribe(_realtime);
    _firebaseUpdates?.cancel();
    super.dispose();
  }

  void _report(String source, {required bool remote, required String applied, String? error, String? skin, int? version}) {
    final line = statusLine(source: source, remote: remote, skin: skin ?? _skin, version: version ?? _activeVersion, applied: applied, error: error);
    debugPrint('CYLRemoteConfigDemo: $line');
    debugPrint('CYLRemoteConfigDemo: ${badgesLine(overlayBadges(_overlay))}');
    if (mounted) setState(() => _status = line);
  }

  /// [EN] Asks the source for its values and activates them now (live) or at the next launch (pending). [CN] 向来源请求值，并立即（live）或在下次启动时（pending）激活。
  Future<void> _fetch(_Mode mode, {bool viaRealtime = false, bool fromUrl = false}) async {
    final server = _server;
    if (server == null) return;
    final firebase = fromUrl ? null : _firebaseSource;
    final source = fromUrl ? 'TemplateUrl' : (firebase != null ? 'FirebaseSdk' : 'FakeServer');
    final now = DateTime.now().millisecondsSinceEpoch;
    // [EN] The SDK throttles on its own. [CN] SDK 自己限流。
    if (!fromUrl && firebase == null && _store.throttled(now, viaRealtime: viaRealtime)) {
      _report(source, remote: false, applied: 'throttled', error: 'Throttled: the minimum fetch interval is ${kMinFetchMillis ~/ 1000}s.');
      return;
    }
    _store.lastFetchMillis = now;
    Map<String, Object?> overlay;
    try {
      if (firebase != null) {
        overlay = overlayOf(remoteConfigMerge(remoteConfigDefaults(), await firebase.fetch()), _activeVersion + 1);
      } else {
        final (version, template) = fromUrl ? (0, await _readUrlTemplate()) : await server.fetch();
        final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(template));
        overlay = overlayOf(merged, version);
      }
    } catch (error) {
      _report(source, remote: false, applied: 'none', error: '$error');
      return;
    }
    if (!mounted) return;
    if (mode == _Mode.pending) {
      _store.pending = overlay;
      _report(source, remote: true, applied: 'pending', skin: shownSkin(overlay, dark: _dark), version: (overlay[kFetchedVersion] as num).toInt());
      return;
    }
    _store.active = overlay;
    setState(() => _overlay = overlay);
    _report(source, remote: true, applied: 'live');
  }

  void _reset() {
    _store.clear();
    setState(() => _overlay = {});
    _report('Bundled', remote: false, applied: 'reset');
  }

  Widget _section(String title, List<Widget> children, Color text) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ]),
      );

  Widget _tag(String label, VoidCallback onTap) => ActionChip(label: Text(label), onPressed: onTap);

  @override
  Widget build(BuildContext context) {
    final server = _server;
    final skin = skinNamed(_skin, _overlay[kThemes]);
    final plate = plateColors(skin);
    final text = Color(textOn(plate));
    final badges = overlayBadges(_overlay);
    final serverLine = server == null
        ? 'server loading'
        : 'server v${server.version} skin=${server.skin}${server.offline ? ' (offline)' : ''} | app v$_activeVersion skin=$_skin'
            ' | server badge message=${(server.badge('message') ?? '').isEmpty ? 'none' : server.badge('message')}';
    final tabs = localTabs();
    void publishSkin(String name) {
      server?.publish(name, followsSystem: _store.publishFollows);
      setState(() {});
    }

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(colors: [for (final c in plate) Color(c)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text('${tabs[_selected.clamp(0, tabs.length - 1)]['CYLTabBarItemTitle']} · skin $_skin',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: text)),
              const SizedBox(height: 6),
              Text('$_status\n${badgesLine(badges)}', key: const Key('cyl-remote-config-status'), style: TextStyle(color: text, fontSize: 12)),
              const SizedBox(height: 4),
              Text(serverLine, style: TextStyle(color: text, fontSize: 12)),
              _section('Client (the app)', [
                _tag('Fetch & apply now', () => _fetch(_Mode.live)),
                _tag('Fetch, apply at next launch', () => _fetch(_Mode.pending)),
                _tag('Simulate next launch', widget.onRelaunch),
                _tag('Reset', _reset),
                _tag('Real-time: ${_store.realtime ? 'on' : 'off'}', () => setState(() => _store.realtime = !_store.realtime)),
                _tag('Fetch https template', () => _fetch(_Mode.live, fromUrl: true)),
              ], text),
              _section('Fake console (the server)', [
                _tag('Server offline: ${server?.offline == true ? 'on' : 'off'}', () => setState(() { if (server != null) server.offline = !server.offline; })),
                _tag('Follow system: ${_store.publishFollows ? 'on' : 'off'}', () => setState(() => _store.publishFollows = !_store.publishFollows)),
              ], text),
              _section('Publish a skin (the app changes only when it fetches)', [for (final name in consoleSkins) _tag(name, () => publishSkin(name))], text),
              _section('Publish a badge on Message (CYLTabBarItemBadgeValue)', [
                for (final value in const ['NEW', 'dot', '12', 'none'])
                  _tag('Badge: $value', () {
                    server?.publishBadge('message', value == 'none' ? '' : value);
                    setState(() {});
                  }),
              ], text),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CYLTabBar(
        configuration: tabBarConfiguration(_overlay, dark: _dark, tabImages: Platform.isAndroid ? kBundledTabImages : null),
        selectedIndex: _selected,
        onTabSelect: (index, identifier) => setState(() => _selected = index),
      ),
    );
  }
}
