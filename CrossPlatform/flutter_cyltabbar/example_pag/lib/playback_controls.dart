// [EN] Play all, a speed slider and a loop switch for the tab icon animations (docs/instructions/examples.md), as
// ../../example/lib/demo/cyl_playback_controls.dart. This example is its own package, so it has its own copy.
// [CN] Tab 图标动画的「全部播放」、倍速滑块与循环开关（docs/instructions/examples.md），同 example 的 cyl_playback_controls.dart。
// 本示例是独立的包，因此保留自己的一份。
import 'package:flutter/material.dart';

/// [EN] It keeps the values it shows: the pag example's pages sit in a nested Navigator, whose route does not rebuild
/// when the app's state changes. [CN] 自己保存显示的值：pag 示例的页面位于嵌套 Navigator 中，应用状态改变时其路由不会重建。
class PlaybackControls extends StatefulWidget {
  const PlaybackControls({
    super.key,
    required this.chinese,
    required this.speed,
    required this.loops,
    required this.onPlayAll,
    required this.onSpeed,
    required this.onLoops,
    this.dark = false,
  });

  final bool chinese;
  final bool dark;
  final double speed;
  final bool loops;
  final VoidCallback onPlayAll;
  final ValueChanged<double> onSpeed;
  final ValueChanged<bool> onLoops;

  @override
  State<PlaybackControls> createState() => _PlaybackControlsState();
}

class _PlaybackControlsState extends State<PlaybackControls> {
  late double _speed = widget.speed;
  late bool _loops = widget.loops;

  /// [EN] "1.5", without trailing zeros. [CN] 不带多余 0 的速度文字。
  static String _text(double speed) => speed.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  @override
  Widget build(BuildContext context) {
    final chinese = widget.chinese;
    final dark = widget.dark;
    final label = TextStyle(fontSize: 16, color: dark ? Colors.white : Colors.black);
    final speedName = chinese ? '倍速' : 'Speed';
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: widget.onPlayAll,
                child: Text(chinese ? '全部播放' : 'Play all',
                    style: const TextStyle(color: Color(0xFF0A84FF), fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
            Row(children: [
              ExcludeSemantics(child: Text(speedName, style: label)),
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    label: speedName,
                    child: Slider(
                      value: _speed,
                      min: 0.25,
                      max: 3,
                      divisions: 55,
                      onChanged: (value) {
                        setState(() => _speed = value);
                        widget.onSpeed(value);
                      },
                      semanticFormatterCallback: (value) => chinese ? '${_text(value)} 倍' : '${_text(value)} times',
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(child: SizedBox(width: 48, child: Text('${_text(_speed)}×', textAlign: TextAlign.end, style: label))),
            ]),
            MergeSemantics(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(chinese ? '循环播放' : 'Loop', style: label),
                value: _loops,
                onChanged: (value) {
                  setState(() => _loops = value);
                  widget.onLoops(value);
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
