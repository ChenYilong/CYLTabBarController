import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'cyl_badge_attribute_key.dart';

const String _viewType = 'cyl_tab_bar_controller/CYLAnimationView';

/// The URL of [file] with [options] in its fragment, sorted by name, like `CYLTabBarAnimationURLWithOptions()`.
String animationURLWithOptions(String file, [Map<String, Object> options = const {}]) {
  final base = file.split('#').first;
  final names = options.keys.where((name) => '${options[name]}'.isNotEmpty).toList()..sort();
  if (names.isEmpty) return base;
  return '$base#${names.map((name) => '${Uri.encodeComponent(name)}=${Uri.encodeComponent('${options[name]}')}').join('&')}';
}

/// The named constant of the capsule (1000 logical pixels): pass it to [CYLAnimationView.itemCornerRadius] instead of a literal;
/// the native view treats it as exactly half the height.
const double cylAnimatedItemCornerRadiusCapsule = 1000;

/// The named constant of the default content inset on Liquid Glass (14 logical pixels): what [CYLAnimationView.itemContentHorizontalInset]
/// resolves to where glass is really drawn and nothing is set.
const double cylAnimatedItemLiquidGlassContentInset = 14;

/// How far, on every side, the Android platform view of a badged [CYLAnimationView] reaches beyond the widget's own box, in logical
/// pixels: a platform view cannot draw outside itself, so without it an animating badge is cut at the edge. The layout is unchanged.
/// 带角标的 [CYLAnimationView] 的 Android platform view 在四周超出组件自身范围的距离（逻辑像素）：platform view 无法画到自身之外，
/// 没有它，动画中的角标会在边缘被裁掉。布局不变。
const double cylAnimationViewBadgeOverflow = 16;

/// What the item's background is made of: the solid `itemBackgroundColor` ([flat], default), or Liquid Glass tinted with it
/// ([liquidGlass]; drawn only where the platform draws Liquid Glass, elsewhere the view stays flat).
enum CYLAnimatedItemBackgroundStyle { flat, liquidGlass }

/// Whether the animation is tinted with the icon color (tint spec v2), when no [CYLAnimationView.animationTint] is set; the
/// native names are the same on every platform.
///
/// - [automatic] (default): tinted with the effective icon color only if the file is detected as one-color; undetectable and
///   multi-color files keep their colors.
/// - [alwaysTemplate]: tinted regardless.
/// - [alwaysOriginal]: never tinted (an explicit animationTint still wins).
enum CYLAnimationRenderingMode { automatic, alwaysTemplate, alwaysOriginal }

/// The creation parameters of the platform view of [view]: the tint keys are always present, null meaning "built-in default".
@visibleForTesting
Map<String, Object?> cylAnimationCreationParams(CYLAnimationView view) => _creationParams(view);

/// The method-channel calls (method, argument) that bring a native view built from [old] to [view], for the tint properties
/// only; a value that goes from set to null is sent as null (the native side resets to its built-in).
@visibleForTesting
List<MapEntry<String, Object?>> cylAnimationTintUpdates(CYLAnimationView old, CYLAnimationView view) => [
      if (view.tintColor != old.tintColor) MapEntry('setTintColor', view.tintColor?.toARGB32()),
      if (view.animationTint != old.animationTint) MapEntry('setAnimationTint', view.animationTint),
      if (view.animationDarkTint != old.animationDarkTint) MapEntry('setAnimationDarkTint', view.animationDarkTint),
      if (view.animationRenderingMode != old.animationRenderingMode)
        MapEntry('setAnimationRenderingMode', view.animationRenderingMode.name),
    ];

String _sourceOf(CYLAnimationView view) {
  final options = Map<String, Object>.of(view.options);
  if (view.animationRenderingMode != CYLAnimationRenderingMode.automatic) {
    options.putIfAbsent('renderingMode', () => view.animationRenderingMode.name);
  }
  return animationURLWithOptions(view.file, options);
}

Map<String, Object?> _creationParams(CYLAnimationView widget) => <String, Object?>{
      'source': _sourceOf(widget),
      'playing': widget.playing,
      'selected': widget.selected,
      'animationSpeed': widget.animationSpeed,
      'animationLoops': widget.animationLoops,
      'animationRestartToken': widget.animationRestartToken,
      'drivesAnimationPlayback': widget.drivesAnimationPlayback,
      'showsImageWhenAnimationEnds': widget.showsImageWhenAnimationEnds,
      if (widget.image != null) 'image': widget.image,
      if (widget.iconSize != null) 'iconSize': widget.iconSize,
      'tintColor': widget.tintColor?.toARGB32(),
      'animationTint': widget.animationTint,
      'animationDarkTint': widget.animationDarkTint,
      'animationRenderingMode': widget.animationRenderingMode.name,
      'itemBackgroundStyle': widget.itemBackgroundStyle.name,
      if (widget.itemBackgroundColor != null) 'itemBackgroundColor': widget.itemBackgroundColor!.toARGB32(),
      if (widget.itemCornerRadius != null) 'itemCornerRadius': widget.itemCornerRadius,
      if (widget.itemContentHorizontalInset != null) 'itemContentHorizontalInset': widget.itemContentHorizontalInset,
      'itemBorderWidth': widget.itemBorderWidth,
      if (widget.itemBorderColor != null) 'itemBorderColor': widget.itemBorderColor!.toARGB32(),
      // The badge: null is no badge and is left out, '' is a dot. Drawn by the native item, never by Flutter.
      if (widget.badgeValue != null) 'badgeValue': widget.badgeValue,
      if (widget.badgeAttributes != null) 'badgeAttributes': widget.badgeAttributes,
      'reservesBadgeSpace': widget.reservesBadgeSpace,
    };

/// Plays an animation by hand, for a [CYLAnimationView] whose `drivesAnimationPlayback` is false (the cross-platform engine
/// contract, docs/Animated-Item.md): the commands `play`, `stopAtProgress` and `restart` of the native view. Give it to the
/// view's `controller`; a command before the view exists does nothing.
class CYLAnimationController {
  MethodChannel? _channel;

  void _attach(MethodChannel? channel) => _channel = channel;

  /// Plays from the current progress.
  Future<void> play() async => _channel?.invokeMethod<void>('play');

  /// Stops and shows the frame at [progress], 0 (the first frame) to 1 (the last).
  Future<void> stopAtProgress(double progress) async => _channel?.invokeMethod<void>('stopAtProgress', progress);

  /// Plays again from the start.
  Future<void> restart() async => _channel?.invokeMethod<void>('restart');
}

/// An animation played by CYLTabBarController's own engine (the one of the tab icons), whatever its library: Rive,
/// Lottie, PAG, GIF or SVGA, when the app has that library (iOS subspec or Swift package, Android dependency).
///
/// [file] is a file name in the app (the iOS main bundle, the Android assets), a path or a URL.
///
/// The names follow the cross-platform engine contract (docs/Animated-Item.md, "Engine API across platforms"): [selected],
/// [animationSpeed], [animationLoops], [animationRestartToken], [drivesAnimationPlayback], [showsImageWhenAnimationEnds], [image], [iconSize], [tintColor], [animationTint], [animationDarkTint], [animationRenderingMode], the item background ([itemBackgroundStyle],
/// [itemBackgroundColor], [itemCornerRadius], [itemBorderWidth], [itemBorderColor]), the
/// callbacks [onAnimationLoaded], [onAnimationFailed], [onAnimationEnd], [onResourceMissing] and the [controller]'s commands. Both native halves
/// wrap `CYLAnimatedItemView`; there is no engine logic in Dart.
class CYLAnimationView extends StatefulWidget {
  const CYLAnimationView({
    super.key,
    required this.file,
    this.options = const {},
    this.playing = false,
    this.selected = false,
    this.animationSpeed = 1,
    this.animationLoops = false,
    this.animationRestartToken = 0,
    this.drivesAnimationPlayback = true,
    this.showsImageWhenAnimationEnds = false,
    this.image,
    this.iconSize,
    this.tintColor,
    this.animationTint,
    this.animationDarkTint,
    this.animationRenderingMode = CYLAnimationRenderingMode.automatic,
    this.itemBackgroundStyle = CYLAnimatedItemBackgroundStyle.flat,
    this.itemBackgroundColor,
    this.itemCornerRadius,
    this.itemContentHorizontalInset,
    this.itemBorderWidth = 0,
    this.itemBorderColor,
    this.badgeValue,
    this.badgeAttributes,
    this.reservesBadgeSpace = false,
    this.controller,
    this.onAnimationLoaded,
    this.onAnimationFailed,
    this.onResourceMissing,
    this.onAnimationEnd,
  });

  final String file;

  /// Options of the file, e.g. Rive's `artboard`, `stateMachine`, `input`, `duration`.
  final Map<String, Object> options;

  final bool playing;

  /// Whether the item is selected: a selected item rests on its last frame, an unselected one on its first.
  final bool selected;

  /// The playback rate, 1 is the file's own speed.
  final double animationSpeed;

  /// Whether the animation plays again after each pass.
  final bool animationLoops;

  /// Plays again from the start when it changes (the value at creation is not a restart).
  final int animationRestartToken;

  /// true (default): the view applies the default playback rules; false: the host plays through the [controller].
  final bool drivesAnimationPlayback;

  /// Shows [image] instead of the last frame when a play-once pass ends (default false); the next play shows the animation again.
  final bool showsImageWhenAnimationEnds;

  /// The still image [showsImageWhenAnimationEnds] shows, resolved exactly like [file]: a file name in the app (the iOS main
  /// bundle, the Android assets), a path or a URL. Without it the end shows the library's placeholder (the HarmonyOS rule).
  final String? image;

  /// The icon's side in logical pixels; null fills the view.
  final double? iconSize;

  /// The explicit icon color. null (default): the built-in default (adaptive light/dark, selected state change), nothing is
  /// forced; going from a color back to null resets the native item to its built-in.
  final Color? tintColor;

  /// The tint of the animation (tint spec v2): "title" (the effective icon color) or "#RRGGBB" / "#RRGGBBAA". null: unset
  /// (see [animationRenderingMode]). Forwarded to the native `animationTint`.
  final String? animationTint;

  /// The Dark Mode color of a fixed [animationTint] ("#RRGGBB" / "#RRGGBBAA"). null: unset. Forwarded to `animationDarkTint`.
  final String? animationDarkTint;

  /// Whether the animation is tinted when [animationTint] is unset; default [CYLAnimationRenderingMode.automatic]. Also written
  /// as the URL option `renderingMode=` (an option already in [options] wins) unless it is automatic.
  final CYLAnimationRenderingMode animationRenderingMode;

  /// The background: [CYLAnimatedItemBackgroundStyle.flat] (default) fills with [itemBackgroundColor];
  /// [CYLAnimatedItemBackgroundStyle.liquidGlass] draws Liquid Glass tinted with it, where the platform draws Liquid Glass.
  final CYLAnimatedItemBackgroundStyle itemBackgroundStyle;

  /// The solid fill when flat, the glass tint when Liquid Glass; null for none.
  final Color? itemBackgroundColor;

  /// The corner radius in logical pixels, limited to half the height; 0 is square, [cylAnimatedItemCornerRadiusCapsule] a
  /// capsule. null (default): a capsule for Liquid Glass, square for flat.
  final double? itemCornerRadius;

  /// The space between the outer border and the content, left and right only, on top of the view's own padding, in logical pixels.
  /// null (default): [cylAnimatedItemLiquidGlassContentInset] where Liquid Glass is really drawn, 0 for flat. Any number wins, including 0.
  final double? itemContentHorizontalInset;

  /// The border width in logical pixels.
  final double itemBorderWidth;

  /// The border color; null for none.
  final Color? itemBorderColor;

  /// The badge: null (default) none, '' a dot, otherwise the text (a number above `maximumNumber` shows "99+"). Drawn by the native
  /// item, so its layout, accessibility and animation are the item's; a Flutter widget is never stacked over the platform view.
  final String? badgeValue;

  /// The badge's style, the keys of [CYLBadgeAttributeKey].
  final Map<String, Object?>? badgeAttributes;

  /// Reserves the badge's overhang when measuring (default false: the badge is not measured).
  final bool reservesBadgeSpace;

  final CYLAnimationController? controller;

  /// The animation is in place (a local file once parsed, a download once it arrived).
  final VoidCallback? onAnimationLoaded;

  /// The animation cannot play: a missing or corrupted file, a parse error, a failed download.
  final VoidCallback? onAnimationFailed;

  /// The file cannot be shown: [resource] is the file as configured, [reason] one of "not found", "unreadable",
  /// "decode failed", "engine library missing". Once per resource per view; the view still shows its image or the placeholder.
  final void Function(String resource, String reason)? onResourceMissing;

  /// A play-once pass ended (not on a stop, not while looping).
  final VoidCallback? onAnimationEnd;

  @override
  State<CYLAnimationView> createState() => _CYLAnimationViewState();
}

class _CYLAnimationViewState extends State<CYLAnimationView> {
  MethodChannel? _channel;

  String get _source => _sourceOf(widget);

  @override
  void didUpdateWidget(CYLAnimationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._attach(null);
      widget.controller?._attach(_channel);
    }
    final channel = _channel;
    if (channel == null) return;
    // The contract's order: the rules first, then the file, then what plays.
    if (widget.drivesAnimationPlayback != oldWidget.drivesAnimationPlayback) {
      channel.invokeMethod<void>('setDrivesAnimationPlayback', widget.drivesAnimationPlayback);
    }
    if (widget.showsImageWhenAnimationEnds != oldWidget.showsImageWhenAnimationEnds) {
      channel.invokeMethod<void>('setShowsImageWhenAnimationEnds', widget.showsImageWhenAnimationEnds);
    }
    if (widget.image != oldWidget.image) {
      channel.invokeMethod<void>('setImage', widget.image);
    }
    if (widget.animationSpeed != oldWidget.animationSpeed) {
      channel.invokeMethod<void>('setAnimationSpeed', widget.animationSpeed);
    }
    if (widget.animationLoops != oldWidget.animationLoops) {
      channel.invokeMethod<void>('setAnimationLoops', widget.animationLoops);
    }
    if (widget.iconSize != oldWidget.iconSize) {
      channel.invokeMethod<void>('setIconSize', widget.iconSize);
    }
    for (final update in cylAnimationTintUpdates(oldWidget, widget)) {
      channel.invokeMethod<void>(update.key, update.value);
    }
    if (widget.itemBackgroundStyle != oldWidget.itemBackgroundStyle) {
      channel.invokeMethod<void>('setItemBackgroundStyle', widget.itemBackgroundStyle.name);
    }
    if (widget.itemBackgroundColor != oldWidget.itemBackgroundColor) {
      channel.invokeMethod<void>('setItemBackgroundColor', widget.itemBackgroundColor?.toARGB32());
    }
    if (widget.itemCornerRadius != oldWidget.itemCornerRadius) {
      channel.invokeMethod<void>('setItemCornerRadius', widget.itemCornerRadius);
    }
    if (widget.itemContentHorizontalInset != oldWidget.itemContentHorizontalInset) {
      channel.invokeMethod<void>('setItemContentHorizontalInset', widget.itemContentHorizontalInset);
    }
    if (widget.itemBorderWidth != oldWidget.itemBorderWidth) {
      channel.invokeMethod<void>('setItemBorderWidth', widget.itemBorderWidth);
    }
    if (widget.itemBorderColor != oldWidget.itemBorderColor) {
      channel.invokeMethod<void>('setItemBorderColor', widget.itemBorderColor?.toARGB32());
    }
    // Only a change is sent: sending on every build would replay the badge animation.
    if (widget.badgeValue != oldWidget.badgeValue || !mapEquals(widget.badgeAttributes, oldWidget.badgeAttributes)) {
      channel.invokeMethod<void>('setBadge', <String, Object?>{'value': widget.badgeValue, 'attributes': widget.badgeAttributes});
    }
    if (widget.reservesBadgeSpace != oldWidget.reservesBadgeSpace) {
      channel.invokeMethod<void>('setReservesBadgeSpace', widget.reservesBadgeSpace);
    }
    if (widget.selected != oldWidget.selected) {
      channel.invokeMethod<void>('setSelected', widget.selected);
    }
    if (_source != _sourceOf(oldWidget)) {
      channel.invokeMethod<void>('setSource', _source);
    }
    if (widget.animationRestartToken != oldWidget.animationRestartToken) {
      channel.invokeMethod<void>('setAnimationRestartToken', widget.animationRestartToken);
    }
    if (widget.playing != oldWidget.playing) {
      channel.invokeMethod<void>('setPlaying', widget.playing);
    }
  }

  @override
  void dispose() {
    widget.controller?._attach(null);
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _created(int id) {
    final channel = MethodChannel('$_viewType/$id');
    channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onAnimationLoaded':
          widget.onAnimationLoaded?.call();
        case 'onAnimationFailed':
          widget.onAnimationFailed?.call();
        case 'onResourceMissing':
          final arguments = call.arguments;
          if (arguments is Map) {
            widget.onResourceMissing?.call('${arguments['resource']}', '${arguments['reason']}');
          }
        case 'onAnimationEnd':
          widget.onAnimationEnd?.call();
      }
      return null;
    });
    _channel = channel;
    widget.controller?._attach(channel);
  }

  @override
  Widget build(BuildContext context) {
    final params = _creationParams(widget);
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _created,
        );
      case TargetPlatform.android:
        final overflow = widget.badgeValue == null ? 0.0 : cylAnimationViewBadgeOverflow;
        final view = PlatformViewLink(
          viewType: _viewType,
          surfaceFactory: (context, controller) => AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
            hitTestBehavior: PlatformViewHitTestBehavior.transparent,
          ),
          onCreatePlatformView: (platformParams) {
            final controller = PlatformViewsService.initExpensiveAndroidView(
              id: platformParams.id,
              viewType: _viewType,
              layoutDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
              creationParams: params,
              creationParamsCodec: const StandardMessageCodec(),
            );
            controller
              ..addOnPlatformViewCreatedListener(platformParams.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener(_created)
              ..create();
            return controller;
          },
        );
        // Always the same tree, so showing or clearing the badge only resizes the platform view. 组件树始终相同，显示或清除角标只改变其尺寸。
        return Stack(
          clipBehavior: Clip.none,
          children: [Positioned(left: -overflow, top: -overflow, right: -overflow, bottom: -overflow, child: view)],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
