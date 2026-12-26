import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The numbered tap between the native host (Android, iOS) and Dart. 原生宿主（Android、iOS）与 Dart 之间的点击编号。
void main() {
  testWidgets('a tap reports its number and the answer carries it back', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    addTearDown(() => CYLTabBar.platformViewBuilder = null);
    final calls = <MethodCall>[];
    final taps = <String>[];
    String? name;
    CYLTabBar.platformViewBuilder = (viewType, creationParams, onPlatformViewCreated) {
      if (name == null) {
        name = '$viewType/7';
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(name!), (call) async {
          calls.add(call);
          return null;
        });
        onPlatformViewCreated(7);
      }
      return const SizedBox(height: 10);
    };
    Widget bar(int index, int answered) => Directionality(
        textDirection: TextDirection.ltr,
        child: CYLTabBar(
            selectedIndex: index,
            answeredTapNumber: answered,
            onTapNumber: (number) => taps.add('number $number'),
            onTabSelect: (index, identifier) => taps.add('select $index')));
    await tester.pumpWidget(bar(0, 0));
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        name!,
        const StandardMethodCodec().encodeMethodCall(
            const MethodCall('onTabSelect', {'index': 1, 'identifier': 'b', 'tapNumber': 3})),
        (_) {});
    expect(taps, ['number 3', 'select 1']);

    List<Object?> selections() => [for (final call in calls) if (call.method == 'setSelectedIndex') call.arguments];
    await tester.pumpWidget(bar(1, 3));
    expect(selections().last, {'index': 1, 'answeredTapNumber': 3});
    // The same index with a newer number is sent again (an app declining a tap). 下标相同、编号更新时再次发送（App 拒绝点击）。
    await tester.pumpWidget(bar(1, 4));
    expect(selections().last, {'index': 1, 'answeredTapNumber': 4});
    // The app's own choice is the plain index. App 自己的选择为纯下标。
    await tester.pumpWidget(bar(0, 0));
    expect(selections().last, 0);
  });

  testWidgets('a tap without a number (an older core) reports the tap only', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    addTearDown(() => CYLTabBar.platformViewBuilder = null);
    final taps = <String>[];
    String? name;
    CYLTabBar.platformViewBuilder = (viewType, creationParams, onPlatformViewCreated) {
      if (name == null) {
        name = '$viewType/8';
        onPlatformViewCreated(8);
      }
      return const SizedBox(height: 10);
    };
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: CYLTabBar(
            onTapNumber: (number) => taps.add('number $number'),
            onTabSelect: (index, identifier) => taps.add('select $index'))));
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(name!,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('onTabSelect', {'index': 1, 'identifier': 'b'})), (_) {});
    // No number: onTapNumber is not called (0 would not be a tap number). 没有编号：不调用 onTapNumber（0 不是点击编号）。
    expect(taps, ['select 1']);
    debugDefaultTargetPlatformOverride = null;
  });
}
