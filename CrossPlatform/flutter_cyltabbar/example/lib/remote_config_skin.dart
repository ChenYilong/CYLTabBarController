// The pure logic of the Flutter Remote Config SKIN demo (lib/remote_config_demo.dart), the twin of Example-Android/example-remoteconfig
// (FakeRemoteConfig.kt, SkinStore.kt, Skins.kt): a fake Remote Config server, the client's activated / pending values, the 17 skins of
// lib/cyl_skins.dart plus the remote-only `campaign`, the badges of the remote tabs, and the result lines. No widget, no plugin, so
// `flutter test test/remote_config_skin_test.dart` runs it. Run on 2026-12-09 (Windows): those unit tests only; not run on a device.
//
// Flutter Remote Config 换肤演示（lib/remote_config_demo.dart）的纯逻辑，对应 Example-Android/example-remoteconfig（FakeRemoteConfig.kt、
// SkinStore.kt、Skins.kt）：fake Remote Config 服务器、客户端已激活 / 待生效的值、lib/cyl_skins.dart 的 17 个皮肤加上仅远程的 `campaign`、
// 远程 Tab 的角标，以及结果行。不含 widget 与插件，因此可用 `flutter test test/remote_config_skin_test.dart` 运行。
// 2026-12-09（Windows）只运行了这些单元测试；未在设备上运行。
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'cyl_skins.dart';

const String kThemeIdentifier = 'CYLTabBarControllerThemeIdentifier';
const String kThemes = 'CYLTabBarControllerThemes';
const String kItems = 'CYLTabBarControllerTabBarItemsAttributes';
const String kBadgeValue = 'CYLTabBarItemBadgeValue';
const String kBadgeAttributes = 'CYLTabBarItemBadgeAttributes';

/// [EN] Parameter of the follow-system switch (a BOOLEAN). [CN] 跟随系统开关的参数（BOOLEAN）。
const String kFollowsSystem = 'CYLDemoThemeFollowsSystem';

/// [EN] Not parameters: the badges of the remote tabs by identifier, and the server version the values came from. [CN] 不是参数：按标识保存的远程 Tab 角标，以及值所属的服务器版本。
const String kBadges = 'CYLDemoTabBadges';
const String kFetchedVersion = 'CYLDemoFetchedVersion';

const String kDefaultSkin = 'Default';
const String kDarkSkin = 'Dark';
const String kRemoteOnlySkin = 'campaign';

/// [EN] The 3 s minimum fetch interval of a button fetch (Firebase's), and the simulated network time. [CN] 按钮拉取的 3 秒最小间隔（同 Firebase），以及模拟的网络耗时。
const int kMinFetchMillis = 3000;
const Duration kFetchLatency = Duration(milliseconds: 600);

/// [EN] The skin id the Android and iOS demos use for a catalog skin ("Network icons" is "Network" there). [CN] Android 与 iOS 演示中目录皮肤的标识（"Network icons" 在那里叫 "Network"）。
String skinId(CYLSkin skin) => skin.name == 'Network icons' ? 'Network' : skin.name;

/// [EN] The skins the fake console offers: the app's own 17 and the remote-only one. [CN] fake 控制台提供的皮肤：App 自己的 17 个与仅远程的一个。
final List<String> consoleSkins = [for (final skin in skins) skinId(skin), kRemoteOnlySkin];

/// [EN] The skin a remote `CYLTabBarControllerThemes` entry describes (the app never shipped it). [CN] 远程 `CYLTabBarControllerThemes` 条目描述的皮肤（App 从未随包）。
CYLSkin? remoteSkin(String id, Object? themes) {
  final values = themes is Map ? themes[id] : null;
  if (values is! Map) return null;
  String? color(String key) => values[key] is String ? values[key] as String : null;
  return CYLSkin(id, tint: color('CYLTabBarItemSelectedTitleColor'), bar: color('CYLTabBarBackgroundColor'), normal: color('CYLTabBarItemTitleColor'));
}

/// [EN] The skin named `id`: a catalog skin, else one from the remote themes, else Default. [CN] 名为 `id` 的皮肤：目录中的皮肤，否则远程主题中的，否则 Default。
CYLSkin skinNamed(String id, Object? remoteThemes) {
  for (final skin in skins) {
    if (skinId(skin) == id) return skin;
  }
  return remoteSkin(id, remoteThemes) ?? skins.first;
}

/// [EN] The skin shown: `id`, or Dark while the system is dark and the remote values follow the system (the iOS example's "follow system").
/// [CN] 显示的皮肤：`id`，或在系统为深色且远程值跟随系统时为 Dark（即 iOS 示例的“跟随系统”）。
String shownSkin(Map<String, Object?> overlay, {required bool dark}) {
  final id = overlay[kThemeIdentifier]?.toString() ?? kDefaultSkin;
  final follows = overlay[kFollowsSystem]?.toString() == 'true';
  if (follows && dark) return kDarkSkin;
  final known = consoleSkins.contains(id) && (id != kRemoteOnlySkin || remoteSkin(id, overlay[kThemes]) != null);
  return known ? id : kDefaultSkin;
}

/// [EN] A skin's bar colors as configuration skin values (`cyl_tabBarAppearanceForTabBarController:`). Default: none (the app's look).
/// [CN] 皮肤的 TabBar 颜色，作为配置中的皮肤值。Default：无（App 自己的外观）。
Map<String, Object?> skinValues(CYLSkin skin) {
  if (skin.tint == null) return const {};
  final normal = skin.normal ?? '#8E8E93';
  return {
    if (skin.bar != null) 'CYLTabBarBackgroundColor': skin.bar,
    if (skin.name == kDarkSkin) 'CYLTabBarUserInterfaceStyle': 'dark',
    'CYLTabBarItemTitleColor': normal,
    'CYLTabBarItemSelectedTitleColor': skin.tint,
    // [EN] The tint is also the badges' color, as in the iOS example, unless it is too light for the badge's white text (campaign's white tint
    //      hid "NEW"); then the badge keeps its red. [CN] 强调色也是角标颜色，与 iOS 示例相同；但强调色太浅、角标的白色文字看不清时除外（campaign 的
    //      白色强调色使 "NEW" 看不见），此时角标保持红色。
    if (!isLightColor(skin.tint)) 'CYLTabBarItemBadgeBackgroundColor': skin.tint,
    if (skin.icons == null && skin.network == null) ...{
      'CYLTabBarItemIconColor': normal,
      'CYLTabBarItemSelectedIconColor': skin.tint,
    },
  };
}

/// [EN] Whether white text is hard to read on `color` (`#RRGGBB`; relative luminance above 0.6). Other forms count as dark. As in the React Native demo.
/// [CN] `color`（`#RRGGBB`）上的白色文字是否难以看清（相对亮度大于 0.6）。其他格式视为深色。与 React Native 演示相同。
bool isLightColor(String? color) {
  final value = _hex(color);
  if (value == null) return false;
  double linear(int shift) {
    final channel = ((value >> shift) & 0xFF) / 255;
    return channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0) > 0.6;
}

Map<String, Object?> _tab(String title, String image, String identifier) => {
      'CYLTabBarItemTitle': title,
      'CYLTabBarItemImage': 'system:$image',
      'CYLTabBarItemSelectedImage': 'system:$image.fill',
      'CYLTabBarItemIdentifier': identifier,
    };

/// [EN] The bundled tabs: their titles stay local whatever Remote Config says. [CN] 内置的 Tab：无论 Remote Config 如何，标题都保持本地的。
List<Map<String, Object?>> localTabs() => [
      _tab('Local Home', 'house', 'home'),
      _tab('Local Message', 'message', 'message'),
      _tab('Local Me', 'person', 'me'),
    ];

/// [EN] Bundled images of the local tabs, for Android: only iOS draws the `system:` symbols, and a tab without an icon has its badge on the title.
/// [CN] 本地 Tab 的内置图片，供 Android 使用：只有 iOS 能绘制 `system:` 符号，没有图标的 Tab 的角标会落在标题上。
const Map<String, Map<String, Object?>> kBundledTabImages = {
  'home': {'CYLTabBarItemImage': 'flutter-asset:assets/home_normal.png', 'CYLTabBarItemSelectedImage': 'flutter-asset:assets/home_highlight.png'},
  'message': {'CYLTabBarItemImage': 'flutter-asset:assets/message_normal.png', 'CYLTabBarItemSelectedImage': 'flutter-asset:assets/message_highlight.png'},
  'me': {'CYLTabBarItemImage': 'flutter-asset:assets/account_normal.png', 'CYLTabBarItemSelectedImage': 'flutter-asset:assets/account_highlight.png'},
};

/// [EN] A tab in a skin: holiday icons (faded when unselected), or network icons with the title prefix. [CN] 皮肤中的 Tab：节日图标（未选中时半透明），或网络图标与标题前缀。
Map<String, Object?> skinnedTab(CYLSkin skin, int index, Map<String, Object?> tab) {
  final icons = skin.icons;
  if (icons != null) {
    final name = icons[index % icons.length];
    return {
      ...tab,
      'CYLTabBarItemImage': 'flutter-asset:${themeIcon(name, faded: true)}',
      'CYLTabBarItemSelectedImage': 'flutter-asset:${themeIcon(name)}',
    };
  }
  final network = skin.network;
  if (network != null) {
    return {
      ...tab,
      'CYLTabBarItemTitle': '${network.titlePrefix} ${tab['CYLTabBarItemTitle']}',
      'CYLTabBarItemImageURL': network.tabs[index % network.tabs.length][0],
      'CYLTabBarItemSelectedImageURL': network.tabs[index % network.tabs.length][1],
      'CYLTabBarItemImageURLSize': [24, 24],
    };
  }
  return tab;
}

/// [EN] Tab identifier -> its badge keys, for the remote tabs that have one (the remote titles are not taken). [CN] Tab 标识 -> 其角标键，只含有角标的远程 Tab（不取远程标题）。
Map<String, Map<String, Object?>> badgesOf(Map<String, Object?> configuration) {
  final items = configuration[kItems];
  final badges = <String, Map<String, Object?>>{};
  if (items is! List) return badges;
  for (final item in items) {
    if (item is! Map) continue;
    final identifier = item['CYLTabBarItemIdentifier'];
    if (identifier is! String) continue;
    final badge = <String, Object?>{
      if (item.containsKey(kBadgeValue)) kBadgeValue: item[kBadgeValue],
      if (item.containsKey(kBadgeAttributes)) kBadgeAttributes: item[kBadgeAttributes],
    };
    if (badge.isNotEmpty) badges[identifier] = badge;
  }
  return badges;
}

/// [EN] The skin parameters and the tab badges of a loaded configuration (what the client stores). [CN] 已加载配置中的皮肤参数与 Tab 角标（客户端保存的内容）。
Map<String, Object?> overlayOf(Map<String, Object?> configuration, int version) => {
      for (final key in [kThemeIdentifier, kThemes, kFollowsSystem])
        if (configuration[key] != null) key: configuration[key],
      kBadges: badgesOf(configuration),
      kFetchedVersion: version,
    };

Map<String, Map<String, Object?>> overlayBadges(Map<String, Object?> overlay) {
  final badges = overlay[kBadges];
  if (badges is! Map) return {};
  return {
    for (final entry in badges.entries)
      if (entry.value is Map) '${entry.key}': Map<String, Object?>.from(entry.value as Map),
  };
}

/// [EN] The configuration handed to the native tab bar: all skins as configuration skins, the shown one chosen, the local tabs in that skin, and
///      each tab's remote badge keys. A change of it makes the native view build the bar again (CYLTabBar sends `setConfiguration`), so the
///      Android core shows the badges from `CYLTabBarItemBadgeValue` as at launch. `tabImages` (kBundledTabImages) replaces the local tabs' images.
/// [CN] 交给原生 TabBar 的配置：所有皮肤作为配置皮肤，选中显示的那个，处于该皮肤中的本地 Tab，以及每个 Tab 的远程角标键。它的变化会让原生视图重新创建
///      TabBar（CYLTabBar 发送 `setConfiguration`），因此 Android 核心与启动时一样根据 `CYLTabBarItemBadgeValue` 显示角标。`tabImages`（kBundledTabImages）替换本地 Tab 的图片。
Map<String, Object?> tabBarConfiguration(Map<String, Object?> overlay, {required bool dark, Map<String, Map<String, Object?>>? tabImages}) {
  final remoteThemes = overlay[kThemes];
  final shown = shownSkin(overlay, dark: dark);
  final skin = skinNamed(shown, remoteThemes);
  final badges = overlayBadges(overlay);
  final themes = <String, Object?>{for (final catalog in skins) skinId(catalog): skinValues(catalog)};
  if (!themes.containsKey(shown)) themes[shown] = skinValues(skin);
  return {
    kThemeIdentifier: shown,
    kThemes: themes,
    kItems: [
      for (final (index, tab) in localTabs().indexed)
        {...skinnedTab(skin, index, {...tab, ...?tabImages?[tab['CYLTabBarItemIdentifier']]}), ...?badges['${tab['CYLTabBarItemIdentifier']}']},
    ],
  };
}

/// [EN] `badges=<tab>:<value> ...`, `none` when there is none (the Android demo's line). [CN] `badges=<Tab>:<值> ...`，没有时为 `none`（与 Android 演示相同）。
String badgesLine(Map<String, Map<String, Object?>> badges) {
  final shown = [
    for (final entry in badges.entries)
      if ('${entry.value[kBadgeValue] ?? ''}'.isNotEmpty) '${entry.key}:${entry.value[kBadgeValue]}',
  ];
  return 'badges=${shown.isEmpty ? 'none' : shown.join(' ')}';
}

String statusLine({required String source, required bool remote, required String skin, required int version, required String applied, String? error}) =>
    'source=$source remote=$remote skin=$skin version=$version applied=$applied error=${error ?? 'null'}';

/// [EN] A fake Remote Config SERVER, in memory (the example has no storage plugin, so it starts again with each app process): the "published"
///      template, seeded from the bundled template.json; a version; an offline switch; listeners told after a publish (real-time Remote Config).
///      The app reads it only through [fetch], like a network.
/// [CN] 内存中的 fake Remote Config「服务器」（示例没有存储插件，因此每个 App 进程重新开始）：「已发布」的模板，以内置 template.json 为初始内容；版本号；
///      离线开关；发布后通知监听者（实时 Remote Config）。App 只通过 [fetch] 读取它，就像走网络一样。
class FakeRemoteConfigServer {
  FakeRemoteConfigServer(this.template);

  String template;
  int version = 1;
  bool offline = false;
  final List<void Function(int version)> _listeners = [];

  void subscribe(void Function(int version) listener) => _listeners.add(listener);
  void unsubscribe(void Function(int version) listener) => _listeners.remove(listener);

  String get skin => publishedValue(template, kThemeIdentifier) ?? '';

  /// [EN] The console's "Publish a skin" (and the follow-system switch when given). [CN] 控制台的“发布皮肤”（给出时也包括跟随系统开关）。
  int publish(String skin, {bool? followsSystem}) => _publish(withPublished(template, skin, followsSystem: followsSystem));

  /// [EN] The console's "Publish a badge": `CYLTabBarItemBadgeValue` of one tab. [CN] 控制台的“发布角标”：某个 Tab 的 `CYLTabBarItemBadgeValue`。
  int publishBadge(String identifier, String value) => _publish(withBadge(template, identifier, value));

  int _publish(String next) {
    template = next;
    version += 1;
    final published = version;
    for (final listener in List.of(_listeners)) {
      scheduleMicrotask(() => listener(published));
    }
    return published;
  }

  /// [EN] The published badge of a tab, or null. [CN] 已发布的某个 Tab 的角标，没有时为 null。
  String? badge(String identifier) {
    final items = publishedValue(template, kItems);
    if (items == null) return null;
    final list = jsonDecode(items);
    if (list is! List) return null;
    for (final item in list) {
      if (item is Map && item['CYLTabBarItemIdentifier'] == identifier) return item[kBadgeValue]?.toString();
    }
    return null;
  }

  /// [EN] A fetch: [kFetchLatency], then (version, template); fails while offline. [CN] 一次拉取：等待 [kFetchLatency] 后返回（版本，模板）；离线时失败。
  Future<(int, String)> fetch({Duration latency = kFetchLatency}) async {
    await Future<void>.delayed(latency);
    if (offline) throw const FakeServerOfflineException();
    return (version, template);
  }

  static String withPublished(String template, String skin, {bool? followsSystem}) {
    final root = jsonDecode(template) as Map<String, Object?>;
    final parameters = Map<String, Object?>.from(root['parameters'] as Map);
    parameters[kThemeIdentifier] = {'defaultValue': {'value': skin}, 'valueType': 'STRING'};
    if (followsSystem != null) {
      parameters[kFollowsSystem] = {'defaultValue': {'value': '$followsSystem'}, 'valueType': 'BOOLEAN'};
    }
    return const JsonEncoder.withIndent('  ').convert({...root, 'parameters': parameters});
  }

  static String withBadge(String template, String identifier, String value) {
    final root = jsonDecode(template) as Map<String, Object?>;
    final parameters = Map<String, Object?>.from(root['parameters'] as Map);
    final parameter = parameters[kItems];
    if (parameter is! Map) return template;
    final defaultValue = Map<String, Object?>.from(parameter['defaultValue'] as Map);
    final items = [
      for (final item in jsonDecode(defaultValue['value'] as String) as List)
        if (item is Map && item['CYLTabBarItemIdentifier'] == identifier) {...item, kBadgeValue: value} else item,
    ];
    defaultValue['value'] = jsonEncode(items);
    parameters[kItems] = {...parameter, 'defaultValue': defaultValue};
    return const JsonEncoder.withIndent('  ').convert({...root, 'parameters': parameters});
  }

  static String? publishedValue(String template, String key) {
    final root = jsonDecode(template);
    final parameter = root is Map && root['parameters'] is Map ? (root['parameters'] as Map)[key] : null;
    final defaultValue = parameter is Map ? parameter['defaultValue'] : null;
    return defaultValue is Map ? defaultValue['value']?.toString() : null;
  }
}

class FakeServerOfflineException implements Exception {
  const FakeServerOfflineException();
  @override
  String toString() => 'The fake server is offline.';
}

/// [EN] What the client keeps: the ACTIVATED values (the tab bar starts from them) and the ones FETCHED for the next launch (pending), plus the
///      switches. In memory, so "next launch" is the next start of the demo page in the same app process ("Simulate next launch").
/// [CN] 客户端保存的内容：已「激活」的值（TabBar 从它开始）、为下次启动「已拉取」的值（待生效），以及开关。保存在内存中，因此“下次启动”是同一 App 进程中
///      演示页面的下一次启动（“Simulate next launch”）。
class SkinClientStore {
  Map<String, Object?>? active;
  Map<String, Object?>? pending;
  bool realtime = true;
  bool publishFollows = false;
  int lastFetchMillis = -kMinFetchMillis;

  /// [EN] A cold start activates what an earlier session fetched for it. [CN] 冷启动激活之前会话为它拉取的内容。
  bool promotePending() {
    final next = pending;
    if (next == null) return false;
    active = next;
    pending = null;
    return true;
  }

  /// [EN] Whether a button fetch at `nowMillis` is refused by the minimum fetch interval (a real-time fetch never is). [CN] 在 `nowMillis` 的按钮拉取是否被最小拉取间隔拒绝（实时拉取从不被拒绝）。
  bool throttled(int nowMillis, {required bool viaRealtime}) => !viaRealtime && nowMillis - lastFetchMillis < kMinFetchMillis;

  void clear() {
    active = null;
    pending = null;
  }
}

/// [EN] The page plate behind the content: from the skin's bar color toward its tint; the demo's mint-gray gradient for a skin without colors
///      (Skins.plateColors of the Android demo). ARGB ints. [CN] 内容背后的背板：由皮肤的 TabBar 色向强调色渐变；没有颜色的皮肤使用演示的薄荷灰渐变。ARGB 整数。
List<int> plateColors(CYLSkin skin) {
  final bar = _hex(skin.bar);
  if (bar == null) return const [0xFFA6FFE8, 0xFFAFDCD9, 0xFFB8B8C9];
  final tint = _hex(skin.tint) ?? bar;
  return [bar, _mix(bar, tint, 0.45), _mix(bar, tint, 0.8)];
}

/// [EN] White or near-black text, whichever reads better on the plate. [CN] 在背板上更易读的白色或近黑色文字。
int textOn(List<int> plate) {
  final luminance = plate
          .map((c) => (0.299 * ((c >> 16) & 0xFF) + 0.587 * ((c >> 8) & 0xFF) + 0.114 * (c & 0xFF)) / 255)
          .reduce((a, b) => a + b) /
      plate.length;
  return luminance < 0.55 ? 0xFFFFFFFF : 0xFF1C1C1E;
}

int? _hex(String? text) {
  if (text == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(text)) return null;
  return 0xFF000000 | int.parse(text.substring(1), radix: 16);
}

int _mix(int color, int other, double amount) {
  int channel(int shift) => ((((color >> shift) & 0xFF) * (1 - amount)) + (((other >> shift) & 0xFF) * amount)).toInt();
  return 0xFF000000 | (channel(16) << 16) | (channel(8) << 8) | channel(0);
}
