// The Firebase SDK source of the Remote Config demo (lib/remote_config_demo.dart): firebase_core and firebase_remote_config, in this example
// only (the flutter_cyltabbar package never depends on Firebase; scripts/check-core-without-firebase.py checks it). Firebase is configured by
// android/app/google-services.json, which is never committed (.gitignore); without it, or without the plugin (flutter test), there is no
// source and the demo uses its fake server. Not run on a device yet (no google-services.json on the Windows machine).
//
// Remote Config 演示（lib/remote_config_demo.dart）的 Firebase SDK 来源：firebase_core 与 firebase_remote_config，只在本示例中（flutter_cyltabbar 包
// 从不依赖 Firebase；scripts/check-core-without-firebase.py 负责检查）。Firebase 由 android/app/google-services.json 配置，该文件从不提交
// （.gitignore）；没有它或没有插件（flutter test）时没有该来源，演示使用 fake 服务器。尚未在设备上运行（Windows 机器上没有 google-services.json）。
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// [EN] The values the server sent (remote values only, as text), as `remoteConfigMerge` takes them. Nothing published is an error, so the
///      defaults stay (the same rule as the Android and iOS demos).
/// [CN] 服务器下发的值（只取远程值，均为文本），即 `remoteConfigMerge` 接受的形式。没有发布任何内容时抛出错误，使默认值保持不变（与 Android、iOS 演示相同）。
Map<String, String> remoteValuesOf(Map<String, ({String text, bool remote})> all) {
  final values = <String, String>{for (final entry in all.entries) if (entry.value.remote) entry.key: entry.value.text};
  if (values.isEmpty) throw StateError('Remote Config returned no values (nothing published).');
  return values;
}

/// [EN] Firebase Remote Config through the SDK: `fetchAndActivate`, then the remote values; `updates` fires when the console publishes
///      (real-time Remote Config). The SDK keeps the throttling, the installation and the cache.
/// [CN] 通过 SDK 访问 Firebase Remote Config：`fetchAndActivate` 后取远程值；控制台发布时 `updates` 触发（实时 Remote Config）。限流、installation 与缓存由 SDK 负责。
class FirebaseRemoteConfigSource {
  FirebaseRemoteConfigSource._(this._remoteConfig);

  final FirebaseRemoteConfig _remoteConfig;

  /// [EN] The source when Firebase is configured, else null (no google-services.json, or no plugin). [CN] 已配置 Firebase 时返回该来源，否则为 null（没有 google-services.json 或没有插件）。
  static Future<FirebaseRemoteConfigSource?> ifConfigured() async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final remoteConfig = FirebaseRemoteConfig.instance;
      // [EN] 0 lets the demo's button fetch at once in debug builds; Firebase recommends an hour or more in a released app. [CN] debug 构建中为 0，让按钮立即拉取；Firebase 建议正式 App 使用一小时或以上。
      await remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 30),
        minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 1),
      ));
      return FirebaseRemoteConfigSource._(remoteConfig);
    } catch (error) {
      debugPrint('CYLRemoteConfigDemo: no Firebase SDK source ($error)');
      return null;
    }
  }

  /// [EN] Fetches, activates and returns the remote values. [CN] 拉取、激活并返回远程值。
  Future<Map<String, String>> fetch() async {
    await _remoteConfig.fetchAndActivate();
    return remoteValuesOf({
      for (final entry in _remoteConfig.getAll().entries)
        entry.key: (text: entry.value.asString(), remote: entry.value.source == ValueSource.valueRemote),
    });
  }

  /// [EN] One event per version published in the console. [CN] 控制台每发布一个版本触发一次。
  Stream<RemoteConfigUpdate> get updates => _remoteConfig.onConfigUpdated;
}
