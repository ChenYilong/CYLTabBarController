import 'dart:convert';
import 'dart:io';

import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds the configuration keys of the native libraries', () {
    const bar = CYLTabBar(
      styleType: 'liquidGlass',
      items: [
        CYLTabBarItem(title: 'Home', identifier: 'home', image: CYLTabBarImage.asset('assets/home.png')),
        CYLTabBarItem(title: 'Me', image: CYLTabBarImage.name('system:person'), attributes: {'CYLTabBarItemTitleColor': '#333333'}),
      ],
      plusButton: CYLTabBarPlusButton(title: 'Post', image: CYLTabBarImage.name('post_normal')),
      configuration: {'CYLTabBarControllerStyleType': 'flatDesign'},
    );
    final configuration = bar.buildConfiguration();
    expect(configuration['CYLTabBarControllerStyleType'], 'flatDesign');
    final items = configuration['CYLTabBarControllerTabBarItemsAttributes'] as List;
    expect(items[0], {'CYLTabBarItemTitle': 'Home', 'CYLTabBarItemIdentifier': 'home', 'CYLTabBarItemImage': 'flutter-asset:assets/home.png'});
    expect(items[1], {'CYLTabBarItemTitleColor': '#333333', 'CYLTabBarItemTitle': 'Me', 'CYLTabBarItemImage': 'system:person'});
    expect(configuration['CYLTabBarControllerPlusButton'], {'CYLTabBarItemImage': 'post_normal', 'CYLTabBarItemTitle': 'Post'});
  });

  test('plus button layout and interaction keys', () {
    const bar = CYLTabBar(
      tapAnimation: 'bounce',
      swipeToSwitchTab: true,
      userInterfaceStyle: 'dark',
      animationSpeed: 1.5,
      plusButton: CYLTabBarPlusButton(
        backgroundImage: CYLTabBarImage.name('tabbar_database'),
        title: 'Menu',
        titleColor: '#FFFFFF',
        titleFont: 15,
        index: 2,
        centerYMultiplier: 0.3,
        centerYOffset: -30,
        keepsTitleVisible: true,
        identifier: 'plus',
        pageIdentifier: 'menu',
      ),
    );
    final configuration = bar.buildConfiguration();
    expect(configuration['CYLTabBarControllerTabButtonTapAnimation'], 'bounce');
    expect(configuration['CYLTabBarControllerSwipeToSwitchTab'], true);
    expect(configuration['CYLTabBarControllerUserInterfaceStyle'], 'dark');
    expect(configuration['CYLTabBarControllerTabBarItemAnimationSpeed'], 1.5);
    expect(configuration['CYLTabBarControllerPlusButton'], {
      'CYLPlusButtonBackgroundImage': 'tabbar_database',
      'CYLTabBarItemTitle': 'Menu',
      'CYLTabBarItemTitleColor': '#FFFFFF',
      'CYLTabBarItemTitleFont': 15,
      'CYLPlusButtonIndexInTabBar': 2,
      'CYLPlusButtonCenterYMultiplier': 0.3,
      'CYLPlusButtonCenterYOffset': -30.0,
      'CYLPlusButtonKeepsTitleVisible': true,
      'CYLTabBarItemIdentifier': 'plus',
      'CYLTabBarItemPageIdentifier': 'menu',
    });
  });

  // [EN] PlusButton symmetry (docs/PlusButton-Symmetry.md): the wrapper only forwards the field; the native host view applies
  //      rules 0 to 3 and ignores `index` while the key is true or absent.
  // [CN] 加号按钮对称（docs/PlusButton-Symmetry.md）：封装层只转发该字段；规则 0 到 3 由原生宿主视图执行，
  //      key 为 true 或缺省时原生忽略 `index`。
  group('keepsItemsSymmetric', () {
    Map<String, Object?> plusOf(CYLTabBarPlusButton plusButton) =>
        CYLTabBar(plusButton: plusButton).buildConfiguration()['CYLTabBarControllerPlusButton'] as Map<String, Object?>;

    test('unset omits the key, so the native default true applies', () {
      final plus = plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), index: 2));
      expect(plus.containsKey('CYLPlusButtonKeepsItemsSymmetric'), false);
    });

    test('true is forwarded under CYLPlusButtonKeepsItemsSymmetric', () {
      final plus = plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), keepsItemsSymmetric: true));
      expect(plus['CYLPlusButtonKeepsItemsSymmetric'], true);
    });

    test('false is forwarded, not dropped', () {
      final plus = plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), keepsItemsSymmetric: false));
      expect(plus.containsKey('CYLPlusButtonKeepsItemsSymmetric'), true);
      expect(plus['CYLPlusButtonKeepsItemsSymmetric'], false);
    });

    test('the index is still forwarded: the native side ignores it under true', () {
      expect(
        plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), index: 1, keepsItemsSymmetric: true)),
        {'CYLTabBarItemImage': 'post_normal', 'CYLPlusButtonIndexInTabBar': 1, 'CYLPlusButtonKeepsItemsSymmetric': true},
      );
      expect(
        plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), index: 1, keepsItemsSymmetric: false)),
        {'CYLTabBarItemImage': 'post_normal', 'CYLPlusButtonIndexInTabBar': 1, 'CYLPlusButtonKeepsItemsSymmetric': false},
      );
      expect(
        plusOf(CYLTabBarPlusButton(image: CYLTabBarImage.name('post_normal'), index: 1))['CYLPlusButtonIndexInTabBar'],
        1,
      );
    });

    // [EN] This package does not lay the bar out. What it emits is the text the Android host view is tested with, where the index
    //      acts only under false (CYLWrapperSymmetryFixtureTest.kt).
    // [CN] 本包不做布局。它输出的内容就是 Android 宿主视图测试所用的文本：下标只在 false 时生效（CYLWrapperSymmetryFixtureTest.kt）。
    test('emits the configuration of the native layout test', () {
      final fixture = jsonDecode(File('../wrapper-fixtures/plus_symmetry.json').readAsStringSync()) as Map<String, Object?>;
      final cases = (fixture['cases']! as List<Object?>).cast<Map<String, Object?>>();
      expect(cases.map((row) => row['name']), ['unset', 'true', 'false']);
      for (final row in cases) {
        final built = CYLTabBar(
          items: [for (final title in ['A', 'B', 'C', 'D']) CYLTabBarItem(title: title)],
          plusButton: CYLTabBarPlusButton(
            image: CYLTabBarImage.name('system:ic_menu_add'),
            index: 1,
            keepsItemsSymmetric: row['keepsItemsSymmetric'] as bool?,
          ),
        ).buildConfiguration();
        expect(jsonDecode(jsonEncode(built)), row['configuration'], reason: row['name'] as String);
      }
    });
  });

  // [EN] Long-press card rows (docs/Tab-Card.md): the rows are the ones CrossPlatform/wrapper-fixtures/long_press_items.json gives the
  //      Android host view, which opens the card from them (CYLWrapperLongPressFixtureTest.kt).
  // [CN] 长按卡片各行（docs/Tab-Card.md）：各行与 CrossPlatform/wrapper-fixtures/long_press_items.json 给 Android 宿主视图的相同，
  //      宿主据此打开卡片（CYLWrapperLongPressFixtureTest.kt）。
  test('longPressItems writes the rows of a tab and of the plus button as the fixture gives them', () {
    final fixture = jsonDecode(File('../wrapper-fixtures/long_press_items.json').readAsStringSync()) as Map<String, Object?>;
    final expected = ((fixture['cases']! as List<Object?>).first as Map<String, Object?>)['configuration'] as Map<String, Object?>;
    final built = CYLTabBar(
      items: [
        CYLTabBarItem(title: 'Home'),
        CYLTabBarItem(title: 'Message', longPressItems: [
          CYLTabCardItem(identifier: 'mark', title: 'Mark as read', showsUnreadDot: true),
          CYLTabCardItem(identifier: 'new', title: 'New item', kind: 'create'),
        ]),
        CYLTabBarItem(title: 'Me'),
        CYLTabBarItem(title: 'Settings'),
      ],
      plusButton: CYLTabBarPlusButton(
        image: CYLTabBarImage.name('system:ic_menu_add'),
        longPressItems: [CYLTabCardItem(identifier: 'p1', title: 'Plus first')],
      ),
    ).buildConfiguration();
    final tabs = (built['CYLTabBarControllerTabBarItemsAttributes']! as List<Object?>).cast<Map<String, Object?>>();
    final expectedTabs = (expected['CYLTabBarControllerTabBarItemsAttributes']! as List<Object?>).cast<Map<String, Object?>>();
    expect(tabs[1]['CYLTabBarItemLongPressItems'], expectedTabs[1]['CYLTabBarItemLongPressItems']);
    expect(tabs[0].containsKey('CYLTabBarItemLongPressItems'), false);
    final plus = built['CYLTabBarControllerPlusButton']! as Map<String, Object?>;
    expect(plus['CYLTabBarItemLongPressItems'], (expected['CYLTabBarControllerPlusButton']! as Map<String, Object?>)['CYLTabBarItemLongPressItems']);
  });

  test('icon rendering mode keys (#787)', () {
    const bar = CYLTabBar(
      iconRenderingMode: 'template',
      iconColor: '#8E8E93',
      selectedIconColor: '#FF3B30',
      items: [
        CYLTabBarItem(title: 'Home', image: CYLTabBarImage.name('home')),
        CYLTabBarItem(title: 'Shop', image: CYLTabBarImage.name('shop'), iconRenderingMode: 'original', iconColor: '#000000', selectedIconColor: '#FFFFFF'),
      ],
    );
    final configuration = bar.buildConfiguration();
    expect(configuration['CYLTabBarControllerIconRenderingMode'], 'template');
    expect(configuration['CYLTabBarControllerIconColor'], '#8E8E93');
    expect(configuration['CYLTabBarControllerSelectedIconColor'], '#FF3B30');
    final items = configuration['CYLTabBarControllerTabBarItemsAttributes'] as List;
    expect(items[0], {'CYLTabBarItemTitle': 'Home', 'CYLTabBarItemImage': 'home'});
    expect(items[1], {
      'CYLTabBarItemTitle': 'Shop',
      'CYLTabBarItemImage': 'shop',
      'CYLTabBarItemIconRenderingMode': 'original',
      'CYLTabBarItemIconColor': '#000000',
      'CYLTabBarItemSelectedIconColor': '#FFFFFF',
    });
  });

  test('onLifecycleEvent message: name and info, a bad info keeps the moment', () {
    final ok = cylParseLifecycleEvent({'name': 'cyl.animation.didPause', 'userInfo': '{"url":"a.json"}'});
    expect(ok.name, 'cyl.animation.didPause');
    expect(ok.userInfo, {'url': 'a.json'});
    final bad = cylParseLifecycleEvent({'name': 'cyl.badge.didShow', 'userInfo': 'not json'});
    expect(bad.name, 'cyl.badge.didShow');
    expect(bad.userInfo, isEmpty);
    expect(cylParseLifecycleEvent(null).name, '');
  });

  test('animationsPaused defaults to false', () {
    expect(const CYLTabBar().animationsPaused, false);
    expect(const CYLTabBar(animationsPaused: true).animationsPaused, true);
  });
}
