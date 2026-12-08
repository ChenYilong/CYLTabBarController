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
