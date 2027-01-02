// [EN] The moving day / night gradient behind a page (docs/instructions/examples.md, "Liquid Glass first ... over a moving
// day / night gradient"): the glass tab bar shows it through. The wave moves the gradient's ends, not its colors; it stands
// still while animations are removed (Reduce Motion).
// [CN] 页面背后流动的日夜渐变（docs/instructions/examples.md）：玻璃 TabBar 透出它。波浪移动渐变两端而非颜色；「减弱动态效果」开启时静止。
import 'package:flutter/material.dart';

const List<Color> _light = [Color(0xFFA6FFE8), Color(0xFFAFDCD9), Color(0xFFB8B8C9)];
const List<Color> _dark = [Color(0xFF00033F), Color(0xFF002F55), Color(0xFF005B6B)];

class GradientPage extends StatefulWidget {
  const GradientPage({super.key, this.child = const SizedBox.expand()});

  final Widget child;

  @override
  State<GradientPage> createState() => _GradientPageState();
}

class _GradientPageState extends State<GradientPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(seconds: 4), value: 0.5);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyMotion();
  }

  // [EN] iOS Reduce Motion arrives as accessibilityFeatures.reduceMotion, not as disableAnimationsOf (Android's "Remove
  // animations"), so both are read. [CN] iOS 的「减弱动态效果」经 accessibilityFeatures.reduceMotion 传入，两者都要读取。
  @override
  void didChangeAccessibilityFeatures() => _applyMotion();

  void _applyMotion() {
    if (!mounted) return;
    final still = MediaQuery.disableAnimationsOf(context) || View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
    if (still) {
      _wave.stop();
      _wave.value = 0.5;
    } else if (!_wave.isAnimating) {
      _wave.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MediaQuery.platformBrightnessOf(context) == Brightness.dark ? _dark : _light;
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, child) {
        final shift = _wave.value * 2 - 1;
        return DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment(-1 + shift, -1), end: Alignment(1 + shift, 1), colors: colors)),
          child: child,
        );
      },
      child: SizedBox.expand(child: widget.child),
    );
  }
}
