import 'dart:convert';
import 'dart:io';

import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // [EN] The native view sends `onTabLongPressItemSelect` on the channel of its platform view id, with the fields
  //      index, identifier, itemIdentifier and title. [CN] 原生视图在其 platform view id 的 channel 上发送 `onTabLongPressItemSelect`。
  testWidgets('onTabLongPressItemSelect receives the native row choice', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int? viewId;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') viewId = (call.arguments as Map)['id'] as int;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform_views, null));

    final chosen = <List<Object>>[];
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: CYLTabBar(
        items: const [CYLTabBarItem(title: 'Home', identifier: 'home')],
        onTabLongPressItemSelect: (index, identifier, itemIdentifier, title) =>
            chosen.add([index, identifier, itemIdentifier, title]),
      ),
    ));
    await tester.pumpAndSettle();

    // [EN] The channel of the platform view is named after the view type and its id. [CN] 该 channel 以 view type 与 id 命名。
    expect(viewId, isNotNull);
    final channel = 'flutter_cyltabbar/CYLTabBar/$viewId';
    final codec = const StandardMethodCodec();
    await messenger.handlePlatformMessage(
      channel,
      codec.encodeMethodCall(const MethodCall('onTabLongPressItemSelect', {
        'index': 1,
        'identifier': 'shop',
        'itemIdentifier': 'row-2',
        'title': 'Shop',
      })),
      (_) {},
    );
    expect(chosen, [
      [1, 'shop', 'row-2', 'Shop'],
    ]);
  });

  // [EN] Rows of a tab and of the plus button become CYLTabBarItemLongPressItems in the configuration.
  // [CN] 标签与加号按钮的行在配置中成为 CYLTabBarItemLongPressItems。
  test('longPressItems of a tab and of the plus button become CYLTabBarItemLongPressItems', () {
    final bar = CYLTabBar(
      items: const [
        CYLTabBarItem(title: 'Home', longPressItems: [CYLTabBarLongPressItem(identifier: 'a', title: 'A')]),
      ],
      plusButton: CYLTabBarPlusButton(
        image: CYLTabBarImage.name('post_normal'),
        longPressItems: const [CYLTabBarLongPressItem(identifier: 'p', title: 'P')],
      ),
    );
    final configuration = bar.buildConfiguration();
    expect((configuration['CYLTabBarControllerTabBarItemsAttributes'] as List)[0], {
      'CYLTabBarItemTitle': 'Home',
      'CYLTabBarItemLongPressItems': [
        {'identifier': 'a', 'title': 'A'},
      ],
    });
    expect((configuration['CYLTabBarControllerPlusButton'] as Map)['CYLTabBarItemLongPressItems'], [
      {'identifier': 'p', 'title': 'P'},
    ]);
  });

  // [EN] The first row of the card is skipped by the host; the chosen row is the second one and is reported by its identifier.
  // [CN] 卡片的第一行被宿主跳过；被选中的是第二行，按其标识上报。
  testWidgets('onTabLongPressItemSelect reports the chosen row identifier when an earlier row was skipped', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int? viewId;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') viewId = (call.arguments as Map)['id'] as int;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform_views, null));

    final chosen = <List<Object>>[];
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: CYLTabBar(
        items: const [
          CYLTabBarItem(title: 'Home', identifier: 'home', longPressItems: [
            CYLTabBarLongPressItem(identifier: '', title: 'Skipped'),
            CYLTabBarLongPressItem(identifier: 'chosen', title: 'Chosen'),
          ]),
        ],
        onTabLongPressItemSelect: (index, identifier, itemIdentifier, title) =>
            chosen.add([index, identifier, itemIdentifier, title]),
      ),
    ));
    await tester.pumpAndSettle();

    final channel = 'flutter_cyltabbar/CYLTabBar/$viewId';
    await messenger.handlePlatformMessage(
      channel,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('onTabLongPressItemSelect', {
        'index': 0,
        'identifier': 'home',
        'itemIdentifier': 'chosen',
        'title': 'Home',
      })),
      (_) {},
    );
    expect(chosen, [
      [0, 'home', 'chosen', 'Home'],
    ]);
  });

  // [EN] Both cases of wrapper-fixtures/long_press_items.json: the rows written for each tab and for the plus button.
  // [CN] wrapper-fixtures/long_press_items.json 的两个场景：每个 Tab 与加号按钮写入的行。
  test('the rows of the shared fixture match what the wrapper writes', () {
    final fixture = jsonDecode(File('../wrapper-fixtures/long_press_items.json').readAsStringSync()) as Map<String, Object?>;
    final cases = (fixture['cases']! as List<Object?>).cast<Map<String, Object?>>();
    expect(cases.map((row) => row['name']), ['rows_on_tab_and_plus', 'no_rows']);
    for (final row in cases) {
      final tabs = (row['tabs']! as List<Object?>).cast<Map<String, Object?>>();
      final plus = row['plusButton']! as Map<String, Object?>;
      final bar = CYLTabBar(
        items: [
          for (final tab in tabs)
            CYLTabBarItem(
              title: tab['title'] as String?,
              identifier: tab['identifier'] as String?,
              longPressItems: _rowsOf(tab['longPressItems']),
            ),
        ],
        plusButton: CYLTabBarPlusButton(
          image: CYLTabBarImage.name(plus['image']! as String),
          longPressItems: _rowsOf(plus['longPressItems']),
        ),
      );
      final configuration = bar.buildConfiguration();
      final attributes = (configuration['CYLTabBarControllerTabBarItemsAttributes']! as List<Object?>).cast<Map<String, Object?>>();
      final expectedTabRows = (row['expectedTabRows']! as List<Object?>);
      expect(attributes.length, tabs.length, reason: '${row['name']} tab count');
      expect(expectedTabRows.length, tabs.length, reason: '${row['name']} expected rows count');
      for (var index = 0; index < expectedTabRows.length; index++) {
        if (expectedTabRows[index] == null) {
          expect(attributes[index].containsKey('CYLTabBarItemLongPressItems'), isFalse, reason: '${row['name']} tab $index');
        } else {
          expect(attributes[index]['CYLTabBarItemLongPressItems'], expectedTabRows[index], reason: '${row['name']} tab $index');
        }
      }
      final plusConfiguration = configuration['CYLTabBarControllerPlusButton']! as Map<String, Object?>;
      expect(plusConfiguration['CYLTabBarItemLongPressItems'], row['expectedPlusRows'], reason: '${row['name']} plus button');
    }
  });

  // [EN] No Android unit test runs here: this reads the Kotlin source, so a view that does not forward the event fails the test.
  // [CN] 这里没有 Android 单元测试：本测试读取 Kotlin 源码，未转发该事件的视图会使测试失败。
  test('Android forwards a chosen long press row to onTabLongPressItemSelect', () {
    final source = File('android/src/main/kotlin/com/cyl/tabbar/flutter_cyltabbar/CYLFlutterTabBarView.kt').readAsStringSync();
    expect(source, contains('hostView.didSelectLongPressItem = '));
    expect(source, contains('"onTabLongPressItemSelect"'));
  });
}

List<CYLTabBarLongPressItem>? _rowsOf(Object? rows) {
  if (rows == null) return null;
  return [
    for (final row in (rows as List<Object?>).cast<Map<String, Object?>>())
      CYLTabBarLongPressItem(
        identifier: row['identifier']! as String,
        title: row['title']! as String,
        kind: row['kind'] as String?,
        showsUnreadDot: row['showsUnreadDot'] as bool?,
      ),
  ];
}
