// [EN] The playback card keeps the values it shows: a parent that never rebuilds the card must still see each tap change
// the switch. [CN] 播放卡片自己保存显示的值：即使父级不重建卡片，每次点击都必须改变开关。
import 'package:flutter/material.dart';
import 'package:flutter_cyltabbar_example_pag/playback_controls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the loop switch turns on and then off, though the parent keeps loops false', (tester) async {
    final sent = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaybackControls(
            chinese: false,
            speed: 1.5,
            loops: false,
            onPlayAll: () {},
            onSpeed: (_) {},
            onLoops: sent.add,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(sent, [true]);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(sent, [true, false]);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
  });
}
