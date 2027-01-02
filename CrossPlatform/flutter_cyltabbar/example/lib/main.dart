// The Flutter twin of the Objective-C example (Example/, MainTabBarController.m), tracked item by item in
// docs/ObjC-Example-Parity/README.md. The same tab bar, built from a configuration: four Lottie tabs, the "Post" plus
// button with its own page, the badges and the cover of the first tab 1.5 s after launch; the home page's navigation bar
// ("Flat Design", "Skin", "Liquid Glass"); the pages follow the system's dark / light mode.
// Objective-C 示例（Example/，MainTabBarController.m）的 Flutter 版本，逐项复刻进度见 docs/ObjC-Example-Parity/README.md。
// 同样的 TabBar（由配置创建）：四个 Lottie Tab、带自己页面的「发布」PlusButton、启动 1.5 秒后的角标与第一个 Tab 的封面；首页导航栏
// （「Flat Design」「Skin」「Liquid Glass」）；页面跟随系统深色 / 浅色模式。
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';

import 'demo/cyl_badge_tags_page.dart';
import 'demo/cyl_badge_view.dart';
import 'demo/cyl_demo_list.dart';
import 'demo/cyl_localization.dart';
import 'demo/cyl_playback_controls.dart';
import 'demo/login_completion.dart';
import 'cyl_skins.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The translations, before the first frame. 在第一帧之前加载译文。
  await CYLLocalization.load();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light),
      darkTheme: ThemeData(brightness: Brightness.dark),
      themeMode: ThemeMode.system,
      home: const CYLExampleApp(),
    ),
  );
}

/// The Lottie files of MainTabBarController.m, light and dark. MainTabBarController.m 的 Lottie 文件（浅色与深色）。
Map<String, Object?> _lottie(String name) => {
  'CYLTabBarLottieFilePath': 'green_lottie_tab_$name.json',
  'CYLTabBarLottieDarkFilePath': 'green_lottie_tab_${name}_dark.json',
};

/// Whether the tabs show Rive icons (icons.riv of Example-SwiftUI-Rive) instead of the Lottie ones (the "Rive tab
/// icons" switch of the playback controls). Tab 是否显示 Rive 图标（Example-SwiftUI-Rive 的 icons.riv）而不是 Lottie 图标。
bool cylRiveTabIcons = false;

/// The icons.riv artboard of each tab, as Example-Rive (TabItems.swift): Home TIMER, Nearby SEARCH, Messages CHAT, Me USER.
/// 每个 Tab 在 icons.riv 中的画板，与 Example-Rive（TabItems.swift）相同。
const _riveArtboards = ['TIMER', 'SEARCH', 'CHAT', 'USER'];

/// A tab's Rive keys (CYLTabBarRiveFilePath, CYLTabBarAnimationOptions, CYLTabBarRiveSize): icons.riv has no view model,
/// so its state machine input "active" plays on select, as in example_rive. Tab 的 Rive key：选中时播放状态机输入 "active"。
Map<String, Object?> _rive(String artboard) => {
  'CYLTabBarRiveFilePath': 'icons.riv',
  // [EN] tint: 'title': icons.riv draws light strokes; the icon takes the tab's title color, normal or selected (B17).
  // [CN] tint: 'title'：icons.riv 绘制浅色描边；图标使用 Tab 的标题颜色（普通或选中）（B17）。
  'CYLTabBarAnimationOptions': {'artboard': artboard, 'stateMachine': '${artboard}_Interactivity', 'input': 'active', 'tint': 'title'},
  'CYLTabBarRiveSize': '{28, 28}',
};

/// The item with Rive keys instead of the Lottie ones (and their colors). 用 Rive key 替换 Lottie key（及其颜色）。
CYLTabBarItem _withRiveIcon(int index, CYLTabBarItem item) => CYLTabBarItem(
  title: item.title,
  identifier: item.identifier,
  image: item.image,
  selectedImage: item.selectedImage,
  attributes: {
    for (final entry in item.attributes.entries)
      if (!entry.key.startsWith('CYLTabBarLottie') && entry.key != 'CYLTabBarAnimationColors') entry.key: entry.value,
    ..._rive(_riveArtboards[index % _riveArtboards.length]),
  },
);

// +[MainTabBarController tabBarItemsAttributesForTabBar]
final _items = [
  CYLTabBarItem(
    title: 'Home',
    identifier: 'home',
    image: const CYLTabBarImage.asset('assets/home_normal.png'),
    selectedImage: const CYLTabBarImage.asset('assets/home_highlight.png'),
    attributes: {'CYLTabBarItemSelectedTitle': 'Refresh', ..._lottie('home')},
  ),
  CYLTabBarItem(
    title: 'Nearby',
    identifier: 'city',
    image: const CYLTabBarImage.asset('assets/fishpond_normal.png'),
    selectedImage: const CYLTabBarImage.asset('assets/fishpond_highlight.png'),
    attributes: {
      ..._lottie('discover'),
      'CYLTabBarAnimationColors': {'Icon_Discovery_Normal.**.Color': '#7F7F7F'},
    },
  ),
  CYLTabBarItem(
    title: 'Messages',
    identifier: 'message',
    image: const CYLTabBarImage.asset('assets/message_normal.png'),
    selectedImage: const CYLTabBarImage.asset('assets/message_highlight.png'),
    attributes: {
      'CYLTabBarItemDarkImage': const CYLTabBarImage.asset(
        'assets/message_normal_night.png',
      ).value,
      ..._lottie('news'),
    },
  ),
  CYLTabBarItem(
    title: 'Me',
    // No identifier in Objective-C: the class name is the default (#408). Objective-C 未设置：默认为类名（#408）。
    identifier: 'CYLMineViewController',
    image: const CYLTabBarImage.asset('assets/account_normal.png'),
    selectedImage: const CYLTabBarImage.asset('assets/account_highlight.png'),
    attributes: _lottie('mine'),
  ),
];

// CYLPlusButtonSubclass.m
CYLTabBarPlusButton _plusButton({
  CYLTabBarImage? image,
  CYLTabBarImage? selectedImage,
}) => CYLTabBarPlusButton(
  title: t('Post'),
  image: image ?? const CYLTabBarImage.asset('assets/post_normal.png'),
  selectedImage:
      selectedImage ?? const CYLTabBarImage.asset('assets/post_highlight.png'),
  selectedTitleColor: '#34C759',
  titleFont: 9.5,
  index: 2,
  size: const Size(55, 80),
  // A skin's image is drawn in the plus image's frame, aspect fit (`-updatePlusButtonWithAttributes:`).
  // 皮肤图片在 PlusButton 原图片区域内等比绘制。
  imageSize: const Size(55, 55),
  centerYOffset: -14,
  alignsTitle: true,
  // -tabBarController:shouldShowPlatterLiquidLensViewForControl: returns YES. 该代理方法返回 YES。
  showsSelection: true,
  identifier: 'plus',
  pageIdentifier: 'plus',
);

/// The Objective-C example's title offset (0, -3.5), which the aligned plus button follows, and its tab bar appearance
/// (+demoStandardAppearanceWithTitlePositionAdjustment:): titles 10 pt, red unselected, green selected. The bar-wide
/// values are a skin's named values, which build the same `UITabBarAppearance` on iOS.
/// ObjC 示例的标题偏移（标题对齐的 PlusButton 随之移动）与 TabBar 外观：标题 10pt，未选中红色、选中绿色。整个 TabBar 的值写在皮肤的命名值中，
/// iOS 上生成同样的 `UITabBarAppearance`。
const _configuration = {
  'CYLTabBarControllerTitlePositionAdjustment': [0, -3.5],
  // -[MainTabBarController setUpLoginRequiredTabs] (issue #19). 需要登录的 Tab。
  'CYLTabBarControllerLoginRequiredTabBarItemIdentifiers': [
    'message',
    'CYLMineViewController',
  ],
  // MainTabBarController: unloadsUnselectedViewsOnMemoryWarning = YES and -shouldUnloadViewOfViewController: keeps the home
  // tab (issue #426). 卸载未选中的 Tab，并保留首页 Tab。
  'CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning': true,
  'CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers': ['home'],
  'CYLTabBarControllerThemes': {
    'Default': {
      'CYLTabBarItemTitleColor': '#FF0000',
      'CYLTabBarItemIconColor': '#FF0000',
      'CYLTabBarItemSelectedTitleColor': '#34C759',
      'CYLTabBarItemSelectedIconColor': '#34C759',
      'CYLTabBarItemTitleFont': 10,
    },
  },
};

/// CYLDemoTitleVerticalOffsets: the next offset after `current`; one not in the list goes to the first. 下一个偏移；不在列表中时为第一个。
const _titleVerticalOffsets = [0.0, -4.0, 4.0];
double _nextTitleOffset(double current) {
  final index = _titleVerticalOffsets.indexWhere((offset) => (offset - current).abs() < 0.5);
  return _titleVerticalOffsets[index < 0 ? 0 : (index + 1) % _titleVerticalOffsets.length];
}

/// As `%g`: "-3.5", "0", "4". 与 `%g` 相同：「-3.5」「0」「4」。
String _formatOffset(double offset) => offset == offset.roundToDouble() ? offset.toInt().toString() : offset.toString();

/// A tab with its titles in the current language, as CYLLocalizedTabBarItemsAttributes(). 标题使用当前语言的 Tab。
CYLTabBarItem _translated(CYLTabBarItem item) => CYLTabBarItem(
  title: t(item.title!),
  identifier: item.identifier,
  image: item.image,
  selectedImage: item.selectedImage,
  attributes: {
    ...item.attributes,
    if (item.attributes['CYLTabBarItemSelectedTitle'] is String)
      'CYLTabBarItemSelectedTitle': t(item.attributes['CYLTabBarItemSelectedTitle'] as String),
  },
);

/// The tabs in a skin: holiday or network icons instead of the Lottie ones. 皮肤中的 Tab：用节日或网络图标替换 Lottie 图标。
List<CYLTabBarItem> _skinnedItems(CYLSkin skin) => [
  for (final (index, item) in _items.indexed) _skinnedItem(skin, index, _translated(item)),
];

CYLTabBarItem _skinnedItem(CYLSkin skin, int index, CYLTabBarItem item) {
  final selectedTitle = item.attributes['CYLTabBarItemSelectedTitle'];
  final icons = skin.icons;
  if (icons != null) {
    return CYLTabBarItem(
      title: item.title,
      identifier: item.identifier,
      image: CYLTabBarImage.asset(themeIcon(icons[index % icons.length], faded: true)),
      selectedImage: CYLTabBarImage.asset(themeIcon(icons[index % icons.length])),
      attributes: {'CYLTabBarItemSelectedTitle': selectedTitle},
    );
  }
  final network = skin.network;
  if (network != null) {
    return CYLTabBarItem(
      title: '${network.titlePrefix} ${item.title}',
      identifier: item.identifier,
      image: item.image,
      attributes: {
        'CYLTabBarItemSelectedTitle': selectedTitle,
        'CYLTabBarItemImageURL': network.tabs[index % network.tabs.length][0],
        'CYLTabBarItemSelectedImageURL': network.tabs[index % network.tabs.length][1],
        'CYLTabBarItemImageURLSize': [24, 24],
      },
    );
  }
  return cylRiveTabIcons ? _withRiveIcon(index, item) : item;
}

/// The plus button in a skin (`cyl_plusButtonAttributesForTabBarController:`). 皮肤中的 PlusButton。
CYLTabBarPlusButton _skinnedPlusButton(CYLSkin skin) {
  if (skin.icons != null) {
    final icon = CYLTabBarImage.asset(themeIcon(skin.icons!.last));
    return _plusButton(image: icon, selectedImage: icon);
  }
  if (skin.network != null) {
    return _plusButton(
      image: CYLTabBarImage.name(skin.network!.plusButton[0]),
      selectedImage: CYLTabBarImage.name(skin.network!.plusButton[1]),
    );
  }
  return _plusButton();
}

/// The bar's colors in a skin (`cyl_tabBarAppearanceForTabBarController:`). 皮肤中 TabBar 的颜色。
Map<String, Object?> _skinnedConfiguration(CYLSkin skin) {
  if (skin.tint == null) return _configuration;
  final normal = skin.normal ?? '#8E8E93';
  return {
    ..._configuration,
    'CYLTabBarControllerThemes': {
      skin.name: {
        if (skin.bar != null) 'CYLTabBarBackgroundColor': skin.bar,
        // The Dark skin keeps the bar dark in a light system too. Dark 皮肤在浅色系统下也让 TabBar 保持深色。
        if (skin.name == 'Dark') 'CYLTabBarUserInterfaceStyle': 'dark',
        'CYLTabBarItemTitleColor': normal,
        'CYLTabBarItemSelectedTitleColor': skin.tint,
        // Full color icons are drawn as they are (`UIImageRenderingModeAlwaysOriginal`). 全彩图标按原图绘制。
        if (skin.icons == null && skin.network == null) ...{
          'CYLTabBarItemIconColor': normal,
          'CYLTabBarItemSelectedIconColor': skin.tint,
        },
        'CYLTabBarItemTitleFont': 10,
      },
    },
  };
}

/// A random color, as `UIColor.cyl_randomColor`. 随机颜色，与 `UIColor.cyl_randomColor` 相同。
String _randomColor() =>
    '#${Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Color _color(String hex) =>
    Color(int.parse('FF${hex.substring(1)}', radix: 16));

// -[MainTabBarController cyl_demo_decorateTabBarController:], 1.5 s after launch: the first tab's dot is cleared at once
// by its cover (`-setSelectedCoverShow:`). 启动 1.5 秒后；第一个 Tab 的红点随即被其封面清除。
List<CYLTabBarBadge?> _launchBadges() => [
  CYLTabBarBadge(
    '',
    color: _randomColor(),
    radius: 5.5,
    animation: CYLTabBarBadgeAnimation.breathe,
  ),
  const CYLTabBarBadge(
    '8',
    color: '#AF52DE',
    animation: CYLTabBarBadgeAnimation.scale,
  ),
  const CYLTabBarBadge('100', animation: CYLTabBarBadgeAnimation.bounce),
  const CYLTabBarBadge(
    'NEW',
    animation: CYLTabBarBadgeAnimation.breathe,
    centerOffset: Offset(-1, 3),
  ),
];

/// -[CYLMainRootViewController createFlatDesignTabBar] / -createNewTabBarWithContext: the navigation bar buttons replace
/// the tab bar controller with a new one, in FlatDesign or Liquid Glass: a new key builds a new tab bar, with its launch
/// badges. The skin belongs to the app (CYLThemeManagerCenter.defaultThemeManager): it stays when the tab bar is replaced.
/// 导航栏按钮用新的 TabBarController（扁平样式或液态玻璃）替换旧的：新的 key 创建新的 TabBar 及其启动角标。皮肤属于整个 App（默认主题管理器）：
/// 替换 TabBar 时保持不变。
class CYLExampleApp extends StatefulWidget {
  const CYLExampleApp({super.key});

  @override
  State<CYLExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<CYLExampleApp> {
  String _styleType = 'liquidGlass';
  int _generation = 0;
  String _skinName = 'Default';
  bool _followsSystem = false;
  // Login (issue #19) belongs to the app, as `cyl_loggedIn`: it stays when the tab bar is replaced. Null until the tab bar
  // reports the state the library cached, so the login is kept across launches, as the Objective-C example.
  // 登录状态（issue #19）属于整个 App，与 `cyl_loggedIn` 相同：替换 TabBar 时保持不变。TabBar 报告库缓存的状态之前为 null，
  // 因此与 Objective-C 示例相同，重启 App 后登录状态保留。
  bool? _loggedIn;
  // The language belongs to the app (CYLSetLocalizationLanguage()); null follows the device. Not saved, as the
  // Objective-C example: a new launch follows the device again. 语言属于整个 App；null 跟随设备。与 Objective-C 示例相同不保存：重新启动后再次跟随设备。
  String? _language;

  @override
  Widget build(BuildContext context) {
    CYLLocalization.language = _language;
    final shownLanguage = CYLLocalization.language;
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    // CYLDemoSetFollowsSystem: Dark in dark mode; in light mode back to Default from Dark, otherwise the skin chosen.
    // 跟随系统：深色时为 Dark；浅色时从 Dark 回到 Default，否则为所选皮肤。
    final name = _followsSystem
        ? (dark ? 'Dark' : (_skinName == 'Dark' ? 'Default' : _skinName))
        : _skinName;
    final skin = skins.firstWhere(
      (candidate) => candidate.name == name,
      orElse: () => skins.first,
    );
    // -[UIWindow cyl_setRootViewControllerProvider:]: a new language builds everything again (a new key), so every text is
    // created in it; a right-to-left language (Arabic) flips the layout. 新的语言会重新创建全部内容（新的 key），所有文字都用新语言创建；
    // 从右到左的语言（阿拉伯语）翻转布局。
    return Directionality(
      key: ValueKey(shownLanguage),
      textDirection: CYLLocalization.isRightToLeft(shownLanguage) ? TextDirection.rtl : TextDirection.ltr,
      child: _page(skin),
    );
  }

  Widget _page(CYLSkin skin) {
    return CYLExamplePage(
      key: ValueKey(_generation),
      styleType: _styleType,
      skin: skin,
      followsSystem: _followsSystem,
      onRebuild: (styleType) => setState(() {
        _styleType = styleType;
        _generation++;
      }),
      // CYLDemoApplyTheme: choosing a skin stops following the system. 选择皮肤时停止跟随系统。
      onChooseSkin: (name) => setState(() {
        _followsSystem = false;
        _skinName = name;
      }),
      onToggleFollowsSystem: () =>
          setState(() => _followsSystem = !_followsSystem),
      loggedIn: _loggedIn,
      onLoggedInChange: (loggedIn) => setState(() => _loggedIn = loggedIn),
      language: _language,
      onLanguageChange: (language) => setState(() => _language = language),
      // Bug B20: no new generation (a new page would select the first tab again). CYLTabBar sends the changed items with
      // setConfiguration and keeps the selected tab. 问题 B20：不创建新一代页面（新页面会重新选中第一个 Tab）；CYLTabBar 用
      // setConfiguration 发送变化的条目并保持选中的 Tab。
      onRiveIconsChanged: (on) => setState(() => cylRiveTabIcons = on),
    );
  }
}

/// A dot badge on a navigation bar button (`-cyl_showBadgeValue:animationType:backgroundColor:`). 导航栏按钮上的红点角标。
class _CYLNavigationBadge extends StatefulWidget {
  const _CYLNavigationBadge({required this.color, required this.breathe});
  final Color color;
  final bool breathe;

  @override
  State<_CYLNavigationBadge> createState() => _CYLNavigationBadgeState();
}

class _CYLNavigationBadgeState extends State<_CYLNavigationBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.breathe ? 1800 : 1560),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A decoration of the button: hidden from accessibility. 按钮的装饰：对无障碍隐藏。
    final dot = ExcludeSemantics(
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        if (widget.breathe) {
          return Opacity(opacity: 1 - 0.7 * sin(pi * t), child: child);
        }
        // A short shake, then a pause. 短暂抖动后停顿。
        final shake = t < 0.23 ? sin(t / 0.23 * 2 * pi) * 3 : 0.0;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: dot,
    );
  }
}

/// A Liquid Glass bar button. 液态玻璃导航栏按钮。
class _CYLNavigationButton extends StatelessWidget {
  const _CYLNavigationButton({
    required this.title,
    required this.onPressed,
    required this.dark,
    this.badge,
  });
  final String title;
  final VoidCallback onPressed;
  final bool dark;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: title,
    excludeSemantics: true,
    onTap: onPressed,
    child: GestureDetector(
      onTap: onPressed,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                color: dark ? Colors.white : Colors.black,
              ),
            ),
          ),
          if (badge != null) Positioned(top: -3, right: -3, child: badge!),
        ],
      ),
    ),
  );
}

class CYLExamplePage extends StatefulWidget {
  const CYLExamplePage({
    super.key,
    required this.styleType,
    required this.skin,
    required this.followsSystem,
    required this.onRebuild,
    required this.onChooseSkin,
    required this.onToggleFollowsSystem,
    required this.loggedIn,
    required this.onLoggedInChange,
    required this.language,
    required this.onLanguageChange,
    required this.onRiveIconsChanged,
  });

  final String styleType;
  final CYLSkin skin;
  final bool followsSystem;
  final ValueChanged<String> onRebuild;
  final ValueChanged<String> onChooseSkin;
  final VoidCallback onToggleFollowsSystem;
  final bool? loggedIn;
  final ValueChanged<bool> onLoggedInChange;

  /// The "Rive tab icons" switch: the tab bar updates in place with Rive or Lottie icons, on the same tab.
  /// 切换 Rive / Lottie 图标：TabBar 原地更新，停留在当前 Tab。
  final ValueChanged<bool> onRiveIconsChanged;
  final String? language;
  final ValueChanged<String?> onLanguageChange;

  @override
  State<CYLExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<CYLExamplePage> {
  int _selectedIndex = 0;
  int _tapNumber = 0;
  int _answeredTapNumber = 0;
  // -[CYLFlatDesignTableViewController tableView:didSelectRowAtIndexPath:]: setTabBarHidden:!isTabBarHidden animated:YES,
  // in every style. 在所有样式下切换 TabBar 的显示与隐藏。
  bool _tabBarHidden = false;
  // -[UIViewController cyl_simulateMemoryWarningAndShowResult]: each tap asks the tab bar for one simulated memory warning.
  // 每次点击请求 TabBar 模拟一次内存警告。
  int _memoryWarningRequest = 0;
  // The playback controls of the tab icon animations (Play all, speed, loop): one policy, applied live. The Objective-C
  // example's first tab imitates its home table, so they are on the other tabs. 播放控件：一个实时生效的策略，在其他 Tab 上
  // （Objective-C 示例的第一个 Tab 模仿其首页表格）。
  int _playAllRequest = 0;
  // True while the user scrolls the demo list: the tab icon animations pause. 用户滚动示例列表时为 true：Tab 图标动画暂停。
  bool _animationsPaused = false;
  double _animationSpeed = 1;
  bool _animationLoops = false;
  // Host-driven mode of the engine row: with drivesAnimationPlayback false the item plays only on play() / restart().
  bool _drivesPlayback = true;
  // The still image after a play-once pass (showsImageWhenAnimationEnds with image); off keeps the last frame.
  bool _showsImageWhenEnded = false;
  int _engineEnded = 0;
  final CYLAnimationController _engineController = CYLAnimationController();
  // CYLSwitchTitlePositionAdjustment(): the title row cycles the vertical offset of every title through 0, -4 and 4 at
  // runtime (`setTitlePositionAdjustment:`); null is the configuration's -3.5. 标题行在运行时依次切换所有标题的垂直偏移：
  // 0、-4、4；null 为配置中的 -3.5。
  double? _titleOffset;
  double get _shownTitleOffset => _titleOffset ?? (_configuration['CYLTabBarControllerTitlePositionAdjustment'] as List)[1] as double;
  bool _plusPageSelected = false;
  List<CYLTabBarBadge?> _badges = const [];
  bool _decorated = false;
  bool _coverShown = true;
  Timer? _coverTimer;
  Timer? _timer;
  // -[CYLHomeViewController viewDidLoad]: dots in random colors on the "Flat Design" and "Liquid Glass" buttons.
  // 「Flat Design」与「Liquid Glass」按钮上的随机颜色红点。
  final _navigationBadgeColors = [_randomColor(), _randomColor()];

  /// MainTabBarController: the first page's title gets " (Liquid)" on Liquid Glass. The badge samples' subtitle uses it; a
  /// badge row changes only the navigation title ("Home (n)").
  /// 液态玻璃下第一个页面的标题加上「 (Liquid)」。角标样例副标题使用它；点击角标行只修改导航标题（「Home (n)」）。
  String get _pageTitle => _selectedIndex == 0
      ? '${t('Home')}${widget.styleType == 'liquidGlass' ? ' (Liquid)' : ''}'
      : t(_items[_selectedIndex].title!);

  /// -[UIViewController cyl_presentLanguagePicker]: the five languages, "Follow system" and "Cancel" (an action sheet on
  /// iOS, a dialog on Android). 五种语言、「跟随系统」与「取消」（iOS 为操作表，Android 为对话框）。
  void _showLanguagePicker() {
    final cupertino = Theme.of(context).platform == TargetPlatform.iOS;
    final choices = <(String, String, String?)>[
      for (final language in cylPickerLanguages)
        (CYLLocalization.flaggedName(language), CYLLocalization.name(language), language),
      (t('Follow system'), t('Follow system'), null),
    ];
    void choose(BuildContext sheetContext, String? language) {
      Navigator.of(sheetContext).pop();
      widget.onLanguageChange(language);
    }
    if (cupertino) {
      showCupertinoModalPopup<void>(
        context: context,
        builder: (sheetContext) => CupertinoActionSheet(
          title: Text(t('Language')),
          message: Text(CYLLocalization.device('Tap to change the language')),
          actions: [
            for (final (title, label, language) in choices)
              Semantics(
                label: label,
                excludeSemantics: true,
                button: true,
                child: CupertinoActionSheetAction(onPressed: () => choose(sheetContext, language), child: Text(title)),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: Text(t('Cancel')),
          ),
        ),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(t('Language')),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(CYLLocalization.device('Tap to change the language')),
          ),
          for (final (title, label, language) in choices)
            Semantics(
              label: label,
              excludeSemantics: true,
              button: true,
              child: SimpleDialogOption(onPressed: () => choose(dialogContext, language), child: Text(title)),
            ),
          SimpleDialogOption(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(t('Cancel'))),
        ],
      ),
    );
  }

  /// The system version shown in the badge samples' subtitle. 角标样例副标题中的系统版本。
  String get _systemVersion {
    final version = Platform.operatingSystemVersion;
    // Android reports the kernel ("... android15 ..."); iOS reports "Version 26.5 (Build ...)". Android 报告内核版本；iOS 报告「Version 26.5」。
    final match =
        RegExp(r'android(\d+)').firstMatch(version) ??
        RegExp(r'(\d+(\.\d+)?)').firstMatch(version);
    return match?.group(1) ?? version;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(milliseconds: 1500),
      () => setState(() {
        _decorated = true;
        _badges = _launchBadges();
      }),
    );
  }

  // As the Objective-C example, the cover goes on after the tab icons: a skin's icons replace the tab's icon views, so the
  // cover is put back once they are in (network icons are downloaded first). 与 Objective-C 示例相同，封面在 Tab 图标之后添加：
  // 皮肤的图标会替换 Tab 的图标视图，因此在其就绪后重新添加封面（网络图标需要先下载）。
  @override
  void didUpdateWidget(CYLExamplePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.skin.name == widget.skin.name) return;
    _coverTimer?.cancel();
    _coverShown = false;
    _coverTimer = Timer(
      Duration(milliseconds: widget.skin.network != null ? 4000 : 1500),
      () => setState(() => _coverShown = true),
    );
  }

  @override
  void dispose() {
    _coverTimer?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  /// The skin picker (`-cyl_themeMenuWithCompletion:`): a swatch or the first icon, a check on the current one. 换肤菜单。
  void _showSkinMenu(bool dark) {
    final label = dark ? Colors.white : Colors.black;
    Widget row(Widget icon, String title, bool checked, VoidCallback onTap) =>
        Semantics(
          button: true,
          selected: checked,
          label: title,
          excludeSemantics: true,
          child: InkWell(
            onTap: () {
              Navigator.of(context).pop();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(
                      checked ? '✓' : '',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, color: label),
                    ),
                  ),
                  SizedBox(width: 26, height: 26, child: icon),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 17, color: label),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Align(
        alignment: Alignment.topRight,
        child: Padding(
          // Below the navigation bar; the dialog already stays inside the safe area. 位于导航栏下方；对话框已在安全区内。
          padding: const EdgeInsets.only(top: 40, right: 16),
          child: Material(
            color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
            borderRadius: BorderRadius.circular(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 260,
                maxHeight: MediaQuery.sizeOf(context).height * 0.75,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      t('Choose a theme'),
                      style: const TextStyle(fontSize: 15, color: Color(0xFF8E8E93)),
                    ),
                  ),
                  for (final skin in skins)
                    row(
                      skin.icons != null
                          ? Image.asset(themeIcon(skin.icons!.first))
                          : Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _color(skin.tint ?? '#C7C7CC'),
                                shape: BoxShape.circle,
                              ),
                              child: skin.network != null
                                  ? const Text(
                                      '↓',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    )
                                  : null,
                            ),
                      t(skin.name),
                      !widget.followsSystem && skin.name == widget.skin.name,
                      () => widget.onChooseSkin(skin.name),
                    ),
                  row(
                    Center(
                      child: Text(
                        '◐',
                        style: TextStyle(fontSize: 20, color: label),
                      ),
                    ),
                    t('Follow the system Dark Mode'),
                    widget.followsSystem,
                    widget.onToggleFollowsSystem,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The Home tab's cover for this platform, `light` or `dark`. 当前平台的首页封面（浅色或深色）。
  String _coverAsset(BuildContext context, String mode) {
    final platform = Theme.of(context).platform == TargetPlatform.iOS ? 'ios' : 'android';
    return 'assets/home_select_cover_${platform}_$mode.png';
  }

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final skin = widget.skin;
    final title = _plusPageSelected
        ? 'PlusChildViewController'
        : _items[_selectedIndex].title!;
    // FlatDesign: a skin's tint colors the badges without a color of their own (`badgeBackgroundColor` of the appearance);
    // Liquid Glass keeps them red. 扁平样式：皮肤的 tint 为没有自定颜色的角标着色（appearance 的 `badgeBackgroundColor`）；液态玻璃下仍为红色。
    final tintsBadges = widget.styleType == 'flatDesign' && skin.tint != null;
    final badges = [
      for (final badge in _badges)
        badge != null && badge.color == null && tintsBadges
            ? CYLTabBarBadge(
                badge.value,
                color: skin.tint,
                animation: badge.animation,
                radius: badge.radius,
                centerOffset: badge.centerOffset,
              )
            : badge,
    ];
    return Scaffold(
      // The page scrolls under the floating bar, as in the Objective-C example. 页面在悬浮的 TabBar 下方滚动，与 Objective-C 示例相同。
      extendBody: true,
      // UIColor.systemBackgroundColor / labelColor.
      backgroundColor: CYLDemoColors(dark).background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // CYLHomeViewController's navigation bar: "Flat Design" on the left, "Skin" and "Liquid Glass" on the right.
            // 首页导航栏：左侧「Flat Design」，右侧「Skin」与「Liquid Glass」。
            if (!_plusPageSelected && _selectedIndex == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    _CYLNavigationButton(
                      title: t('Flat Design'),
                      dark: dark,
                      onPressed: () => widget.onRebuild('flatDesign'),
                      badge: _CYLNavigationBadge(
                        color: _color(_navigationBadgeColors[0]),
                        breathe: true,
                      ),
                    ),
                    const Spacer(),
                    _CYLNavigationButton(
                      title: t('Skin'),
                      dark: dark,
                      onPressed: () => _showSkinMenu(dark),
                    ),
                    const SizedBox(width: 12),
                    _CYLNavigationButton(
                      title: t('Liquid Glass'),
                      dark: dark,
                      onPressed: () => widget.onRebuild('liquidGlass'),
                      badge: _CYLNavigationBadge(
                        color: _color(_navigationBadgeColors[1]),
                        breathe: false,
                      ),
                    ),
                  ],
                ),
              ),
            // Every tab shows the demo list (item 51); the plus button's page shows its title.
            // 每个 Tab 都显示演示列表（第 51 项）；PlusButton 的页面显示其标题。
            if (!_plusPageSelected && _selectedIndex != 0)
              CYLPlaybackControls(
                colors: CYLDemoColors(dark),
                tint: skin.tint != null
                    ? hexColor(skin.tint!)
                    : (dark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF)),
                speed: _animationSpeed,
                loops: _animationLoops,
                onPlayAll: () => setState(() => _playAllRequest++),
                onSpeedChanged: (value) => setState(
                  () => _animationSpeed = (value / 0.05).round() * 0.05,
                ),
                onLoopsChanged: (value) => setState(() => _animationLoops = value),
                riveIcons: cylRiveTabIcons,
                onRiveIconsChanged: widget.onRiveIconsChanged,
              ),
            // The engine API of CYLAnimationView (docs/Animated-Item.md): the same Play all, speed and loop controls drive
            // one icon of icons.riv through animationRestartToken, animationSpeed and animationLoops.
            // CYLAnimationView 的引擎 API：同一组「全部播放」、倍速与循环控件通过 animationRestartToken、animationSpeed 与
            // animationLoops 驱动 icons.riv 的一个图标。
            if (!_plusPageSelected && _selectedIndex != 0)
              Semantics(
                label: 'CYLAnimationView, icons.riv',
                image: true,
                child: SizedBox(
                  height: 48,
                  child: CYLAnimationView(
                    file: 'icons.riv',
                    options: const {
                      'artboard': 'TIMER',
                      'stateMachine': 'TIMER_Interactivity',
                      'input': 'active',
                      'duration': 2,
                    },
                    selected: true,
                    animationSpeed: _animationSpeed,
                    animationLoops: _animationLoops,
                    animationRestartToken: _playAllRequest,
                    drivesAnimationPlayback: _drivesPlayback,
                    showsImageWhenAnimationEnds: _showsImageWhenEnded,
                    image: 'cyl_still_check.png',
                    controller: _engineController,
                    onAnimationEnd: () => setState(() => _engineEnded++),
                    iconSize: 40,
                  ),
                ),
              ),
            if (!_plusPageSelected && _selectedIndex != 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Semantics(
                    label: 'Drives playback',
                    child: Switch(
                      value: _drivesPlayback,
                      onChanged: (value) => setState(() => _drivesPlayback = value),
                    ),
                  ),
                  Semantics(
                    label: 'Show image when ended',
                    child: Switch(
                      value: _showsImageWhenEnded,
                      onChanged: (value) => setState(() => _showsImageWhenEnded = value),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _engineController.play(),
                    child: const Text('Play'),
                  ),
                  Text('end ×$_engineEnded', semanticsLabel: 'End callback $_engineEnded times'),
                ],
              ),
            Expanded(
              child: _plusPageSelected
                  ? Center(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: dark ? Colors.white : Colors.black,
                        ),
                      ),
                    )
                  : CYLDemoList(
                      onScrollingChanged: (scrolling) => setState(() => _animationsPaused = scrolling),
                      colors: CYLDemoColors(dark),
                      tint: skin.tint != null
                          ? hexColor(skin.tint!)
                          : (dark
                                ? const Color(0xFF0A84FF)
                                : const Color(0xFF007AFF)),
                      values: {
                        'titleOffset': '(0, ${_formatOffset(_shownTitleOffset)})',
                        'appearance': t('Original'),
                        'skin': t(skin.name),
                        'scrollBehavior': 'Automatic',
                        'indexWithoutPlus': '$_selectedIndex',
                        'selectedIndex':
                            '${_selectedIndex < 2 ? _selectedIndex : _selectedIndex + 1}',
                        'selectedTitle': t(_selectedIndex == 0 ? 'Refresh' : _items[_selectedIndex].title!),
                        'loginTabs': [t('Messages'), t('Me')].join(', '),
                        'bundleImage':
                            'Found CYLImagePathInBundle ✓ (cyl_badge_sample_icon@3x.png) · CYLBundleImagePath ✓ · CYLBundleImageData 11 KB · CYLBundleImageFromData ✓ (@3x) · CYLImageNamed ✓',
                        'touchScale': '1.0',
                        'tapAnimation': t('None'),
                        'tapSound': t('None'),
                        'longPress': '0.5',
                        'doubleTap': '0.35',
                        'adjacent': '-',
                        'outsideTaps': '0',
                      },
                      switches: {'login': widget.loggedIn == true},
                      currentSkin: widget.followsSystem ? '' : skin.name,
                      badgeSubtitle: Theme.of(context).platform == TargetPlatform.iOS
                          ? t('{page} CYLTabBarController on iOS {version}', {'page': _pageTitle, 'version': _systemVersion})
                          : '$_pageTitle CYLTabBarController on Android $_systemVersion',
                      onRow: (row, index) {
                        if (row.skin != null) {
                          return widget.onChooseSkin(row.skin!.name);
                        }
                        if (row.id == 'skin') return _showSkinMenu(dark);
                        if (row.id == 'badgeTags') {
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => const CYLBadgeTagsPage()));
                          return;
                        }
                        if (row.id == 'language') return _showLanguagePicker();
                        if (row.id == 'titleOffset') {
                          return setState(() => _titleOffset = _nextTitleOffset(_shownTitleOffset));
                        }
                        if (row.id == 'memoryWarning') {
                          return setState(() => _memoryWarningRequest++);
                        }
                        if (row.id == 'flatShowHide') {
                          return setState(() => _tabBarHidden = !_tabBarHidden);
                        }
                        if (row.badge != null) {
                          // -[CYLHomeViewController tableView:didSelectRowAtIndexPath:]: a full screen orange page without a
                          // navigation bar, tap to go back (the "Home (n)" navigation title is not shown: the home page's
                          // navigation bar shows only its buttons). 全屏橙色页面，无导航栏，点击返回（导航标题「Home (n)」不显示：首页导航栏只显示按钮）。
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => Semantics(
                                button: true,
                                label: 'Back',
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: const ColoredBox(
                                    color: Color(0xFFFF8000),
                                    child: SizedBox.expand(),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      // The login state row (CYLLoginStateSwitch): on means logged in. 登录状态行：打开表示已登录。
                      onSwitch: (row, on) {
                        if (row.id == 'login') widget.onLoggedInChange(on);
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CYLTabBar(
        items: _skinnedItems(skin),
        styleType: widget.styleType,
        // -addScaleAnimationOnView:repeatCount: on every tap. 每次点击播放一次缩放动画。
        tapAnimation: 'scale',
        plusButton: _skinnedPlusButton(skin),
        configuration: _skinnedConfiguration(skin),
        selectedIndex: _plusPageSelected ? null : _selectedIndex,
        answeredTapNumber: _answeredTapNumber,
        onTapNumber: (tapNumber) => _tapNumber = tapNumber,
        badgeStyles: badges,
        plusButtonBadge: _decorated
            ? const CYLTabBarBadge(
                '1',
                animation: CYLTabBarBadgeAnimation.bounce,
              )
            : null,
        tabCoverImages: _decorated && _coverShown
            ? [CYLTabBarImage.asset(_coverAsset(context, 'light'))]
            : const [],
        tabCoverDarkImages: _decorated && _coverShown
            ? [CYLTabBarImage.asset(_coverAsset(context, 'dark'))]
            : const [],
        loggedIn: widget.loggedIn,
        onLoginStateChange: widget.onLoggedInChange,
        language: widget.language,
        tabBarHidden: _tabBarHidden,
        memoryWarningRequest: _memoryWarningRequest,
        playbackSpeed: _animationSpeed,
        playbackLoops: _animationLoops,
        playAllRequest: _playAllRequest,
        animationsPaused: _animationsPaused,
        titlePositionAdjustment: _titleOffset == null ? null : Offset(0, _titleOffset!),
        onMemoryWarning: (report) => showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog.adaptive(
            title: Text(t('Memory warning')),
            content: Text(report),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t('OK')),
              ),
            ],
          ),
        ),
        // -[MainTabBarController cyl_demo_presentLoginForViewController:completion:]: "Messages" and "Me" need login; the
        // alert logs in, then selects the tapped tab. 「Messages」「Me」需要登录；弹窗登录后选中所点击的 Tab。
        onLoginRequest: (index, identifier, title) => _requestLogin(index, title),
        onTabSelect: (index, identifier) => setState(() {
          _answeredTapNumber = _tapNumber;
          final reselected = index == _selectedIndex && !_plusPageSelected;
          _plusPageSelected = index < 0;
          if (index < 0) return;
          if (reselected) {
            return;
          }
          _select(index);
        }),
      ),
    );
  }

  /// Asks to log in for a tab that needs it; the login then selects that tab, unless a tap came since. 请求登录；登录后选中该 Tab，除非之后有点击。
  Future<void> _requestLogin(int index, String title) {
    // [EN] The newest tap the app had seen when the login was requested: the login's answer.
    // [CN] 请求登录时 App 已知的最新点击：登录的应答。
    final tapNumberWhenRequested = _tapNumber;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(t('Login required')),
        content: Text(t('Log in to view “{title}”', {'title': title})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t('Cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              widget.onLoggedInChange(true);
              setState(() {
                // [EN] A tap after the request leaves the login tab unselected; the host drops an older answer too.
                // [CN] 请求之后有点击则不选中登录的 Tab；宿主也会丢弃较早的应答。
                final answer = loginCompletionAnswer(
                  tapNumberWhenRequested: tapNumberWhenRequested,
                  latestTapNumber: _tapNumber,
                );
                if (answer == null) return;
                _answeredTapNumber = answer;
                _select(index);
              });
            },
            child: Text(t('Log in')),
          ),
        ],
      ),
    );
  }

  /// Selects a tab and marks its badge. 选中 Tab 并标记其角标。
  void _select(int index) {
    _plusPageSelected = false;
    _selectedIndex = index;
    {
      // -[MainTabBarController tabBarController:didSelectControl:]: the tab button itself shows no badge on Liquid
      // Glass (the badge is on its image view), so a tap that selects a tab turns its badge into a dot, in the
      // badge's color. 液态玻璃下 Tab 按钮本身没有角标（角标在其图片视图上），因此选中 Tab 的点击会把其角标变为红点，保留角标颜色。
      final next = [..._badges];
      while (next.length <= index) {
        next.add(null);
      }
      next[index] = CYLTabBarBadge('dot', color: next[index]?.color);
      _badges = next;
    }
  }
}
