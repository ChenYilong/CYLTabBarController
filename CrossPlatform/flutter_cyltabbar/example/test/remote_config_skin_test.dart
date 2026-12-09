// Tests of the Remote Config skin demo's pure logic (lib/remote_config_skin.dart), the cases of the Android demo's FakeRemoteConfigTest:
// the fake server (publish, version, offline, badges), the client store (pending, throttle), the skins (catalog, Dark when following the
// system, the remote-only campaign) and the configuration handed to the tab bar (local titles, remote badges). Run:
// `flutter test test/remote_config_skin_test.dart`.
// Remote Config 换肤演示纯逻辑的测试，对应 Android 演示的 FakeRemoteConfigTest：fake 服务器（发布、版本、离线、角标）、客户端存储（待生效、限流）、
// 皮肤（目录、跟随系统时的 Dark、仅远程的 campaign）以及交给 TabBar 的配置（本地标题、远程角标）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/remote_config_demo.dart';
import '../lib/remote_config_skin.dart';

void main() {
  final bundled = File('assets/remote_config_demo/template.json').readAsStringSync();

  test('the console offers the 17 skins and campaign, with the Android names', () {
    expect(consoleSkins.length, 18);
    expect(consoleSkins.first, 'Default');
    expect(consoleSkins, contains('Network'));
    expect(consoleSkins.last, 'campaign');
  });

  test('a publish raises the version and changes the skin only; a badge publish changes one tab', () async {
    final server = FakeRemoteConfigServer(bundled);
    expect(server.version, 1);
    expect(server.skin, 'campaign');
    expect(server.badge('message'), 'NEW');
    expect(server.badge('me'), 'dot');
    expect(server.publish('Christmas'), 2);
    expect(server.skin, 'Christmas');
    expect(server.publishBadge('message', '12'), 3);
    expect(server.badge('message'), '12');
    expect(server.badge('me'), 'dot');
    expect(server.skin, 'Christmas');
    final (version, _) = await server.fetch(latency: Duration.zero);
    expect(version, 3);
  });

  test('an offline server fails the fetch', () async {
    final server = FakeRemoteConfigServer(bundled)..offline = true;
    expect(() => server.fetch(latency: Duration.zero), throwsA(isA<FakeServerOfflineException>()));
  });

  test('a fetched template becomes the overlay: skin, themes, badges by tab, version', () {
    final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(FakeRemoteConfigServer.withPublished(bundled, 'Ocean', followsSystem: true)));
    final overlay = overlayOf(merged, 4);
    expect(overlay[kThemeIdentifier], 'Ocean');
    expect(overlay[kFollowsSystem], 'true');
    expect(overlayBadges(overlay), {
      'message': {kBadgeValue: 'NEW'},
      'me': {kBadgeValue: 'dot'},
    });
    expect(overlay[kFetchedVersion], 4);
    expect(badgesLine(overlayBadges(overlay)), 'badges=message:NEW me:dot');
    expect(badgesLine({}), 'badges=none');
  });

  test('following the system picks Dark in dark mode; an unknown skin is Default; campaign needs its remote colors', () {
    expect(shownSkin({kThemeIdentifier: 'Ocean', kFollowsSystem: 'true'}, dark: true), 'Dark');
    expect(shownSkin({kThemeIdentifier: 'Ocean', kFollowsSystem: 'true'}, dark: false), 'Ocean');
    expect(shownSkin({kThemeIdentifier: 'Ocean'}, dark: true), 'Ocean');
    expect(shownSkin({kThemeIdentifier: 'Nope'}, dark: false), 'Default');
    expect(shownSkin({kThemeIdentifier: 'campaign'}, dark: false), 'Default');
    final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(bundled));
    expect(shownSkin(overlayOf(merged, 1), dark: false), 'campaign');
  });

  test('the tab bar configuration keeps the local titles, adds the remote badges and the skin', () {
    final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(FakeRemoteConfigServer.withPublished(bundled, 'Christmas')));
    final configuration = tabBarConfiguration(overlayOf(merged, 2), dark: false);
    expect(configuration[kThemeIdentifier], 'Christmas');
    final items = (configuration[kItems] as List).cast<Map<String, Object?>>();
    expect(items.map((item) => item['CYLTabBarItemTitle']), ['Local Home', 'Local Message', 'Local Me']);
    expect(items[1][kBadgeValue], 'NEW');
    expect(items[2][kBadgeValue], 'dot');
    expect(items[0].containsKey(kBadgeValue), isFalse);
    expect('${items[0]['CYLTabBarItemImage']}', startsWith('flutter-asset:assets/theme/'));
    final themes = configuration[kThemes] as Map;
    expect((themes['Christmas'] as Map)['CYLTabBarBackgroundColor'], '#166534');
    expect(themes['Default'], isEmpty);
  });

  test('the remote-only campaign skin is added from its remote colors', () {
    final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(bundled));
    final configuration = tabBarConfiguration(overlayOf(merged, 1), dark: false);
    expect(configuration[kThemeIdentifier], 'campaign');
    final campaign = (configuration[kThemes] as Map)['campaign'] as Map;
    expect(campaign['CYLTabBarBackgroundColor'], '#004D40');
    // [EN] Its white tint would hide the badge's white text: the badge keeps its red. [CN] 其白色强调色会使角标的白色文字看不见：角标保持红色。
    expect(campaign.containsKey('CYLTabBarItemBadgeBackgroundColor'), isFalse);
    expect(isLightColor('#FFFFFF'), isTrue);
    expect(isLightColor('#FF3B30'), isFalse);
    expect(isLightColor('white'), isFalse);
    expect(isLightColor(null), isFalse);
  });

  test('bundled tab images replace the symbols (Android); the badges and the holiday icons stay', () {
    List<Map<String, Object?>> items(String template) {
      final merged = remoteConfigMerge(remoteConfigDefaults(), remoteConfigValuesFromTemplate(template));
      return (tabBarConfiguration(overlayOf(merged, 1), dark: false, tabImages: kBundledTabImages)[kItems] as List).cast<Map<String, Object?>>();
    }

    final campaign = items(bundled);
    expect(campaign[1]['CYLTabBarItemImage'], 'flutter-asset:assets/message_normal.png');
    expect(campaign[1][kBadgeValue], 'NEW');
    expect('${items(FakeRemoteConfigServer.withPublished(bundled, 'Christmas'))[0]['CYLTabBarItemImage']}', startsWith('flutter-asset:assets/theme/'));
    for (final images in kBundledTabImages.values) {
      for (final image in images.values) {
        expect(File('$image'.replaceFirst('flutter-asset:', '')).existsSync(), isTrue, reason: '$image');
      }
    }
  });

  test('the client: pending becomes active at the next launch, button fetches are throttled for 3 s', () {
    final store = SkinClientStore();
    expect(store.promotePending(), isFalse);
    store.pending = {kThemeIdentifier: 'Space'};
    expect(store.promotePending(), isTrue);
    expect(store.active?[kThemeIdentifier], 'Space');
    expect(store.pending, isNull);
    store.lastFetchMillis = 10000;
    expect(store.throttled(12000, viaRealtime: false), isTrue);
    expect(store.throttled(12000, viaRealtime: true), isFalse);
    expect(store.throttled(13000, viaRealtime: false), isFalse);
  });

  test('the status line', () {
    expect(statusLine(source: 'FakeServer', remote: true, skin: 'Christmas', version: 2, applied: 'live'),
        'source=FakeServer remote=true skin=Christmas version=2 applied=live error=null');
  });
}
