// The Flutter twin of Example-PAG (HealthyHome): the same tab bar, built from a configuration through CYLTabBar, and
// the same pages drawn by Flutter. Example-PAG（HealthyHome）的 Flutter 版本：同样的 TabBar（通过 CYLTabBar 由配置创建），
// 以及由 Flutter 绘制的同样页面。
//
// - Tabs: the images of Example-PAG's asset catalog and the PAG files of Example-Shared/PAGResources/tab-icons, added to
//   the iOS app (ios/) and to the Android assets (android/app/build.gradle.kts), named as in TabBarCommon.swift.
// - Plus button: "Menu" drawn on tabbar_database, its own page (CYLPlusButtonSubclass.swift), a badge that shows 1 after
//   launch and grows with each tap (Example-Shared/CYLPlusButtonBadgeDemo.swift).
// - Interactions: bounce on tap, swipe to switch, a long press alert (demoSetUpInteractions()).
import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';

import 'gradient_page.dart';
import 'playback_controls.dart';

// MARK: - Texts (CYLTabBarController.bundle's translations of the native demo) 文本

final bool _chinese = PlatformDispatcher.instance.locale.languageCode == 'zh';
String get _home => _chinese ? '首页' : 'Home';
String get _health => _chinese ? '健康' : 'Health';
String get _moments => _chinese ? '朋友圈' : 'Moments';
String get _me => _chinese ? '我的' : 'Me';
String get _menu => _chinese ? '菜单' : 'Menu';
String get _contacts => _chinese ? '通讯录' : 'Contacts';
String _longPressed(String name) => _chinese ? '长按了「$name」' : 'Long-pressed "$name"';
String get _cancel => _chinese ? '取消' : 'Cancel';

const Color _blue = Color(0xFF3A57ED);
const String _backgroundImage = 'https://fc3tn.baidu.com/it/u=3025909226,1763324618&fm=202&src=bqdata';
const List<String> _styles = ['liquidGlass', 'flatDesign'];

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: PAGDemo()));

// MARK: - The tab bar (TabBarCommon.swift, RootTabBarController.swift, CYLPlusButtonSubclass.swift)

// [EN] The tab items and the plus button are built in code, not read from a configuration file: this example has none.
// [CN] Tab 与 PlusButton 在代码中创建，不从配置文件读取：本示例没有配置文件。
List<CYLTabBarItem> _items() {
  CYLTabBarItem tab(String title, String identifier, String image, String animation, [Map<String, Object?> extra = const {}]) =>
      CYLTabBarItem(
        title: title,
        identifier: identifier,
        image: CYLTabBarImage.name(image),
        selectedImage: CYLTabBarImage.name('${image}Selected'),
        attributes: {
          'CYLTabBarAnimationFilePath': animation,
          'CYLTabBarAnimationSize': '{33, 33}',
          // customizeInterface(): light gray titles, blue when selected. 浅灰色标题，选中时为蓝色。
          'CYLTabBarItemTitleColor': '#AAAAAA',
          'CYLTabBarItemSelectedTitleColor': '#3A57ED',
          ...extra,
        },
      );
  return [
    tab(_home, 'home', 'Home', 'tab_home.pag'),
    tab(_health, 'health', 'Message', 'tab_health.pag', {'CYLTabBarItemDarkImage': 'Message_night'}),
    tab(_moments, 'moments', 'lianxiren', 'tab_moments.pag'),
    tab(_me, 'me', 'Me', 'tab_me.pag'),
  ];
}

/// customizeInterface(): a white bar without its top line. 白色 TabBar，去掉顶部分割线。
const Map<String, Object?> _themes = {
  'CYLTabBarControllerThemes': {
    'default': {'CYLTabBarBackgroundColor': '#FFFFFF', 'CYLTabBarShadowColor': '#00000000'},
  },
};

// MARK: - Navigation (RootNavigationController: a blue bar, white title and buttons) 导航

class _BlueNavigator extends StatelessWidget {
  const _BlueNavigator({required this.title, required this.body, this.actions = const []});

  final String title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: _blue,
          foregroundColor: Colors.white,
          centerTitle: true,
          title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          actions: actions,
        ),
        body: body,
      );
}

/// HomeVC → ChilderVC (a picture, "next") → NextVC.
class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) => _BlueNavigator(
        title: _home,
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_full, size: 18),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _ChildPage())),
          ),
        ],
        body: const GradientPage(),
      );
}

class _ChildPage extends StatelessWidget {
  const _ChildPage();

  @override
  Widget build(BuildContext context) => _BlueNavigator(
        title: '',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const _BlueNavigator(title: '', body: GradientPage()))),
            child: const Text('next', style: TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ],
        body: Image.network(_backgroundImage, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
      );
}

class _MePage extends StatelessWidget {
  const _MePage({required this.style, required this.onStyle, required this.badges, required this.onBadges, required this.playback});

  // [EN] Listened to here: the route does not rebuild when the app's state changes. [CN] 路由不会随应用状态重建，因此在此监听。
  final ValueListenable<int> style;
  final VoidCallback onStyle;
  final ValueListenable<bool> badges;
  final ValueChanged<bool> onBadges;
  final Widget playback;

  @override
  Widget build(BuildContext context) => _BlueNavigator(
        title: _me,
        body: GradientPage(
            child: ListenableBuilder(
              listenable: Listenable.merge([style, badges]),
              builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 8),
                child: Text(_chinese ? 'TabBar 外观' : 'Tab bar appearance',
                    // [EN] On the gradient, so it follows the mode. [CN] 位于渐变上，随深浅模式变化。
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: MediaQuery.platformBrightnessOf(context) == Brightness.dark ? Colors.white : const Color(0xFF3C3C43))),
              ),
              DecoratedBox(
                decoration: BoxDecoration(color: const Color(0xFFF2F2F7), borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  ListTile(
                    title: Text(_chinese ? '样式' : 'Style'),
                    trailing: Text(_styles[style.value] == 'flatDesign' ? 'FlatDesign' : 'Liquid Glass',
                        style: const TextStyle(color: Color(0xFF8E8E93))),
                    onTap: onStyle,
                  ),
                  const Divider(height: 1, indent: 16),
                  SwitchListTile(title: Text(_chinese ? 'Tab 角标' : 'Tab badges'), value: badges.value, onChanged: onBadges),
                ]),
              ),
              playback,
            ],
          ),
            ),
        ),
      );
}

// MARK: - The app

class PAGDemo extends StatefulWidget {
  const PAGDemo({super.key});

  @override
  State<PAGDemo> createState() => _PAGDemoState();
}

class _PAGDemoState extends State<PAGDemo> {
  /// The selected tab; -1 is the plus button's page. 选中的 Tab；-1 为 PlusButton 的页面。
  int _selected = 0;
  // [EN] The style and the badges live in notifiers: the Me page sits in a nested Navigator route and reads them itself.
  // [CN] 样式与角标保存在 notifier 中：「我的」页位于嵌套 Navigator 路由中，由它自己读取。
  final ValueNotifier<int> _style = ValueNotifier<int>(0);
  final ValueNotifier<bool> _badges = ValueNotifier<bool>(false);
  int _plusBadge = 0;
  double _speed = 1.5;
  bool _loops = false;
  int _playAllRequest = 0;
  final List<CYLTabBarItem> _tabs = _items();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _style.addListener(_refresh);
    _badges.addListener(_refresh);
    // demoShowPlusButtonBadgeAfterLayout(): 1 after launch. 启动后显示 1。
    _timer = Timer(const Duration(milliseconds: 1500), () => setState(() => _plusBadge = _plusBadge > 0 ? _plusBadge : 1));
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _timer?.cancel();
    _style.removeListener(_refresh);
    _badges.removeListener(_refresh);
    _style.dispose();
    _badges.dispose();
    super.dispose();
  }

  Widget _page() {
    switch (_selected) {
      case -1:
        return _BlueNavigator(title: _menu, body: const GradientPage());
      case 0:
        return const _HomePage();
      case 1:
        return _BlueNavigator(title: _health, body: const GradientPage());
      case 2:
        return _BlueNavigator(title: _contacts, body: const GradientPage());
      default:
        return _MePage(
          style: _style,
          onStyle: () => _style.value = (_style.value + 1) % _styles.length,
          badges: _badges,
          onBadges: (on) => _badges.value = on,
          playback: PlaybackControls(
            chinese: _chinese,
            speed: _speed,
            loops: _loops,
            onPlayAll: () => setState(() => _playAllRequest++),
            onSpeed: (speed) => setState(() => _speed = speed),
            onLoops: (loops) => setState(() => _loops = loops),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // [EN] Each tab keeps its own navigation stack. [CN] 每个 Tab 有自己的导航栈。
      Positioned.fill(child: Navigator(key: ValueKey(_selected), onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _page()))),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: CYLTabBar(
          items: _tabs,
          styleType: _styles[_style.value],
          animationSpeed: 1.5,
          playbackSpeed: _speed,
          playbackLoops: _loops,
          playAllRequest: _playAllRequest,
          tapAnimation: 'bounce',
          swipeToSwitchTab: true,
          configuration: _themes,
          plusButton: CYLTabBarPlusButton(
            backgroundImage: const CYLTabBarImage.name('tabbar_database'),
            title: _menu,
            titleColor: '#FFFFFF',
            titleFont: 15,
            keepsTitleVisible: true,
            index: 2,
            centerYMultiplier: 0.3,
            centerYOffset: -30,
            identifier: 'plus',
            pageIdentifier: 'menu',
          ),
          selectedIndex: _selected,
          badgeValues: _badges.value ? const ['', 'dot', '3', ''] : const [],
          plusButtonBadgeValue: _plusBadge > 0 ? '$_plusBadge' : '',
          badgeAnimation: CYLTabBarBadgeAnimation.bounce,
          onTabSelect: (index, identifier) => setState(() => _selected = index),
          onPlusButtonPress: () => setState(() => _plusBadge += 1),
          onTabLongPress: (index, identifier, title) => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(_longPressed(title)),
              actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(_cancel))],
            ),
          ),
        ),
      ),
    ]);
  }
}
