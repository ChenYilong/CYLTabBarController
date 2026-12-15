// Tests of the Remote Config demo's pure functions (lib/remote_config_demo.dart): the template becomes values, the values merge over
// the defaults key by key, and nothing usable throws so the caller keeps its defaults. Run: `flutter test test/remote_config_demo_test.dart`.
// Remote Config 演示中纯函数的测试：模板转换为值，值按 key 覆盖默认值，没有可用内容时抛出错误，调用方因此保留默认值。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/remote_config_demo.dart';

void main() {
  final bundled = File('assets/remote_config_demo/template.json').readAsStringSync();

  test('the bundled template makes the three Remote tabs over the defaults', () {
    final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(bundled));
    final items = merged['CYLTabBarControllerTabBarItemsAttributes'] as List<Object?>;
    expect(items.map((item) => (item as Map)['CYLTabBarItemTitle']), ['Remote Home', 'Remote Message', 'Remote Me']);
    expect(merged['CYLTabBarControllerThemeIdentifier'], 'campaign');
  });

  test('the defaults are three Local tabs', () {
    final items = remoteConfigDefaults()['CYLTabBarControllerTabBarItemsAttributes'] as List<Object?>;
    expect(items.map((item) => (item as Map)['CYLTabBarItemTitle']), ['Local Home', 'Local Message', 'Local Me']);
  });

  test('a parameter that uses the in-app default, or is not a CYL one, gives nothing', () {
    final values = remoteConfigValuesFromTemplate(jsonEncode({
      'parameters': {
        'CYLTabBarControllerThemeIdentifier': {'defaultValue': {'useInAppDefault': true}},
        'Other': {'defaultValue': {'value': 'x'}},
      },
    }));
    expect(values.keys, ['Other']);
    expect(() => remoteConfigMerge(remoteConfigDefaults(), values), throwsFormatException);
  });

  test('a template that is not JSON or has no parameters throws', () {
    expect(() => remoteConfigValuesFromTemplate('{}'), throwsFormatException);
    expect(() => remoteConfigValuesFromTemplate('not json'), throwsFormatException);
  });

  test('a JSON value is decoded and a plain value stays text', () {
    final merged = remoteConfigMerge(remoteConfigDefaults(), {'CYLTabBarControllerTabBarItemsAttributes': '[{"CYLTabBarItemTitle": "A"}]', 'CYLTabBarControllerContext': ' 2024 '});
    expect((merged['CYLTabBarControllerTabBarItemsAttributes'] as List).length, 1);
    expect(merged['CYLTabBarControllerContext'], '2024');
  });
}
