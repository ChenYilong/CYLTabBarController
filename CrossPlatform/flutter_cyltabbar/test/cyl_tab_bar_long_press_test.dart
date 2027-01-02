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
}
