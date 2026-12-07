// Verified on 2026-12-07 on the Android x86_64 emulator: skin classic -> campaign (page, bar colors, titles) after "Apply bundled template"; not run on iOS. The skin scenario is the one of Example-Android/example-remoteconfig (docs/Remote-Config-Example.md). The page starts on the bundled skin "classic"; the buttons ask a source and the bar follows ThemeIdentifier.
//
// The standalone Remote Config demo for Flutter (docs/Remote-Config-Example.md). Run it with
// `flutter run -t lib/remote_config_demo.dart`. The tab bar first comes from the defaults in this file (titles "Local ..."); the two
// buttons then ask a source for its values: the template in the app (assets/remote_config_demo/template.json, no network, source
// BundledTemplate) or a template at an https URL (source TemplateUrl: this repository's branch on raw.githubusercontent.com). Valid values
// replace the defaults key by key and the tab bar is made again through `configuration` (titles "Remote ..."); otherwise the defaults
// stay. The result is one line on the screen and in the console: `source=<name> remote=<true|false> error=<message|null>`.
// No Firebase REST source here: the secrets would have to be compiled in. The iOS and Android demos read them at run time instead.
//
// Remote Config 的 Flutter 独立演示（docs/Remote-Config-Example.md）。运行：`flutter run -t lib/remote_config_demo.dart`。TabBar 先使用本文件的默认值
// （标题为 “Local ...”）；两个按钮随后向来源请求值：App 内的模板（assets/remote_config_demo/template.json，无需网络，来源 BundledTemplate）或
// https URL 上的模板（来源 TemplateUrl：本仓库分支在 raw.githubusercontent.com 上的文件）。值有效时按 key 覆盖默认值，并通过 `configuration`
// 重新创建 TabBar（标题为 “Remote ...”）；否则保留默认值。结果以一行显示在屏幕上并输出到控制台：
// `source=<名称> remote=<true|false> error=<信息|null>`。这里没有 Firebase REST 来源：密钥会被编译进 App，iOS 与 Android 演示改为在运行时读取密钥。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cyltabbar/flutter_cyltabbar.dart';

const String _templateUrl = 'https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/feat/firebase-remote-config/'
    'Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json';

enum RemoteConfigSource { bundledTemplate, templateUrl }

String _sourceName(RemoteConfigSource source) =>
    source == RemoteConfigSource.bundledTemplate ? 'BundledTemplate' : 'TemplateUrl';

/// The skins shipped in the app (same values as the Android demo's default_configuration.json). 随 App 发布的皮肤（与 Android 演示相同）。
const String _bundledSkins = '''
{"classic":{"CYLTabBarBackgroundColor":"#F9F9F9","CYLTabBarItemTitleColor":"#8E8E93","CYLTabBarItemSelectedTitleColor":"#007AFF","CYLTabBarItemIconColor":"#8E8E93","CYLTabBarItemSelectedIconColor":"#007AFF","CYLTabBarUserInterfaceStyle":"light","accent":"#007AFF","pageBackground":"#FFFFFF","pageText":"#1C1C1E"},
"festival":{"CYLTabBarBackgroundColor":"#B71C1C","CYLTabBarItemTitleColor":"#FFCDD2","CYLTabBarItemSelectedTitleColor":"#FFD54F","CYLTabBarItemIconColor":"#FFCDD2","CYLTabBarItemSelectedIconColor":"#FFD54F","CYLTabBarUserInterfaceStyle":"dark","accent":"#C62828","pageBackground":"#FFEBEE","pageText":"#7F0000"},
"night":{"CYLTabBarBackgroundColor":"#1C1C1E","CYLTabBarItemTitleColor":"#8E8E93","CYLTabBarItemSelectedTitleColor":"#0A84FF","CYLTabBarItemIconColor":"#8E8E93","CYLTabBarItemSelectedIconColor":"#0A84FF","CYLTabBarUserInterfaceStyle":"dark","accent":"#0A84FF","pageBackground":"#000000","pageText":"#F2F2F7"}}
''';

/// The chosen skin's id and one of its named values. 所选皮肤的 id 及其命名值。
String skinOf(Map<String, Object?> configuration) => '${configuration['CYLTabBarControllerThemeIdentifier'] ?? 'none'}';

Color skinColor(Map<String, Object?> configuration, String name, Color fallback) {
  final themes = configuration['CYLTabBarControllerThemes'];
  final skin = themes is Map ? themes[skinOf(configuration)] : null;
  final text = skin is Map ? skin[name] : null;
  if (text is! String || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(text)) return fallback;
  return Color(0xFF000000 | int.parse(text.substring(1), radix: 16));
}

Map<String, Object?> _tab(String title, String image, String identifier) => {
      'CYLTabBarItemTitle': title,
      'CYLTabBarItemImage': 'system:$image',
      'CYLTabBarItemSelectedImage': 'system:$image.fill',
      'CYLTabBarItemIdentifier': identifier,
    };

/// The defaults: the same three tabs as the template, with local titles. 默认值：与模板相同的三个 Tab，标题为本地标题。
Map<String, Object?> remoteConfigDefaults() => {
      'CYLTabBarControllerThemeIdentifier': 'classic',
      'CYLTabBarControllerThemes': jsonDecode(_bundledSkins),
      'CYLTabBarControllerTabBarItemsAttributes': [
        _tab('Local Home', 'house', 'home'),
        _tab('Local Message', 'message', 'message'),
        _tab('Local Me', 'person', 'me'),
      ],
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

Future<String> _readTemplate(RemoteConfigSource source) async {
  if (source == RemoteConfigSource.bundledTemplate) {
    return rootBundle.loadString('assets/remote_config_demo/template.json');
  }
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: RemoteConfigDemoPage()));
}

class RemoteConfigDemoPage extends StatefulWidget {
  const RemoteConfigDemoPage({super.key});

  @override
  State<RemoteConfigDemoPage> createState() => _RemoteConfigDemoPageState();
}

class _RemoteConfigDemoPageState extends State<RemoteConfigDemoPage> {
  Map<String, Object?> _configuration = remoteConfigDefaults();
  int _selected = 0;
  String _status = 'source=Defaults remote=false skin=classic error=null';

  Future<void> _load(RemoteConfigSource source) async {
    String line;
    Map<String, Object?> configuration;
    try {
      configuration = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(await _readTemplate(source)));
      line = 'source=${_sourceName(source)} remote=true skin=${skinOf(configuration)} error=null';
    } catch (error) {
      configuration = remoteConfigDefaults();
      line = 'source=${_sourceName(source)} remote=false skin=${skinOf(configuration)} error=$error';
    }
    debugPrint('CYLRemoteConfigDemo: $line');
    if (!mounted) return;
    setState(() {
      _configuration = configuration;
      _status = line;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _configuration['CYLTabBarControllerTabBarItemsAttributes'] as List<Object?>? ?? const [];
    final tab = _selected < items.length ? items[_selected] as Map<String, Object?> : const <String, Object?>{};
    final pageText = skinColor(_configuration, 'pageText', Colors.black);
    return Scaffold(
      backgroundColor: skinColor(_configuration, 'pageBackground', Colors.white),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              Text('${tab['CYLTabBarItemTitle'] ?? ''} · skin ${skinOf(_configuration)}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: pageText)),
              const SizedBox(height: 16),
              Container(height: 48, width: 160, color: skinColor(_configuration, 'accent', Colors.blue)),
              const SizedBox(height: 16),
              Text(_status, key: const Key('cyl-remote-config-status'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: pageText)),
              const SizedBox(height: 24),
              Wrap(spacing: 12, children: [
                OutlinedButton(onPressed: () => _load(RemoteConfigSource.bundledTemplate), child: const Text('Apply bundled template')),
                OutlinedButton(onPressed: () => _load(RemoteConfigSource.templateUrl), child: const Text('Apply https template')),
              ]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CYLTabBar(
        configuration: _configuration,
        selectedIndex: _selected,
        onTabSelect: (index, identifier) => setState(() => _selected = index),
      ),
    );
  }
}
