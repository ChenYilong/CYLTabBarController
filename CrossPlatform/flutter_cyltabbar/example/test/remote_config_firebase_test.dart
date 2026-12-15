// The Firebase SDK source of the Remote Config demo: only remote values count, nothing published keeps the defaults, and without a
// configured Firebase (no google-services.json, no plugin in `flutter test`) there is no source, so the demo uses its fake server.
// Remote Config 演示的 Firebase SDK 来源：只计远程值，没有发布内容时保留默认值；未配置 Firebase（没有 google-services.json，`flutter test` 中没有插件）
// 时没有该来源，演示使用 fake 服务器。
import 'package:flutter_cyltabbar_example/remote_config_demo.dart';
import 'package:flutter_cyltabbar_example/remote_config_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('only the values the server sent are taken', () {
    final values = remoteValuesOf({
      'CYLTabBarControllerThemeIdentifier': (text: 'Dark', remote: true),
      'CYLDemoInAppDefault': (text: 'x', remote: false),
    });
    expect(values, {'CYLTabBarControllerThemeIdentifier': 'Dark'});
    expect(remoteConfigMerge(remoteConfigDefaults(), values)['CYLTabBarControllerThemeIdentifier'], 'Dark');
  });

  test('nothing published is an error, so the defaults stay', () {
    expect(() => remoteValuesOf({'a': (text: '', remote: false)}), throwsStateError);
  });

  test('without a configured Firebase there is no source', () async {
    expect(await FirebaseRemoteConfigSource.ifConfigured(), isNull);
  });
}
