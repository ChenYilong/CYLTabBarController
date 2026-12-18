/// HarmonyOS NEXT implementation of `cyl_tab_bar_controller` (UNVERIFIED, static 2026-12-05). Only a HarmonyOS build
/// imports this library (`dartPluginClass`), so iOS and Android never compile `OhosView`.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';

/// Registers the HarmonyOS view of [CYLTabBar] at startup.
class FlutterCyltabbarOhos {
  /// Called by the generated plugin registrant of a HarmonyOS build.
  static void registerWith() {
    CYLTabBar.platformViewBuilder = (viewType, creationParams, onCreated) => OhosView(
          viewType: viewType,
          // Flutter's assets are rawfiles under `flutter_assets/` on HarmonyOS (UNVERIFIED, never built). The package sends
          // `flutter-asset:` (CYLTabBarImage.asset), the examples write `asset:`; both get the directory, and ArkTS strips either prefix.
          creationParams: creationParams.map((key, value) => MapEntry(key, key == 'configuration' && value is String
              ? value.replaceAll(RegExp(r'"(?:flutter-)?asset:(?!flutter_assets/)'), '"asset:flutter_assets/')
              : value)),
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: onCreated,
        );
  }
}
