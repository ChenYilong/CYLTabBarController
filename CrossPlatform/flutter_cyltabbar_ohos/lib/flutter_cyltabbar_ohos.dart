/// HarmonyOS NEXT implementation of `flutter_cyltabbar` (UNVERIFIED, static 2026-12-05). Only a HarmonyOS build
/// imports this library (`dartPluginClass`), so iOS and Android never compile `OhosView`.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cyltabbar/flutter_cyltabbar.dart';

/// Registers the HarmonyOS view of [CYLTabBar] at startup.
class FlutterCyltabbarOhos {
  /// Called by the generated plugin registrant of a HarmonyOS build.
  static void registerWith() {
    CYLTabBar.platformViewBuilder = (viewType, creationParams, onCreated) => OhosView(
          viewType: viewType,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: onCreated,
        );
  }
}
