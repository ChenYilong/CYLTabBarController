// [EN] The Firebase SDK source of the Remote Config demo on iOS (src/demo/RemoteConfigFirebase.ts), in this example only. React Native
//      Firebase cannot be linked here: its iOS sources mix Swift and Objective-C in one target, which React Native's Swift Package Manager
//      autolinking refuses, and the example has no Podfile (react-native.config.js opts it out on iOS; Android still uses it). So the app
//      calls the Firebase Apple SDK (`FirebaseRemoteConfig`, package firebase-ios-sdk) itself. The library never depends on Firebase.
//      React Native registers a module through Objective-C macros only, so CYLFirebaseRemoteConfig.m declares these methods to it.
// [CN] iOS 上 Remote Config 演示的 Firebase SDK 来源（src/demo/RemoteConfigFirebase.ts），只在本示例中。这里无法链接 React Native Firebase：
//      它的 iOS 源码在同一 target 中混合 Swift 与 Objective-C，React Native 的 Swift Package Manager 自动链接不支持，而本示例没有 Podfile
//      （react-native.config.js 在 iOS 上排除它；Android 仍使用它）。因此由 App 自己调用 Firebase Apple SDK（`FirebaseRemoteConfig`，
//      firebase-ios-sdk 包）。库本身从不依赖 Firebase。React Native 只能通过 Objective-C 宏注册模块，因此由 CYLFirebaseRemoteConfig.m 向它声明这些方法。

import FirebaseCore
import FirebaseRemoteConfig
import React

@objc(CYLFirebaseRemoteConfig)
final class CYLFirebaseRemoteConfig: RCTEventEmitter {
  private var registration: ConfigUpdateListenerRegistration?

  // [EN] Keep `override`: without it the compiler reports "overriding declaration requires an 'override' keyword"
  //      (the overridden declaration is in React/RCTBridgeModule.h, which RCTEventEmitter conforms to).
  // [CN] 保留 `override`：缺少时编译器报上述错误（被覆盖的声明在 React/RCTBridgeModule.h）。
  @objc override static func requiresMainQueueSetup() -> Bool {
    false
  }

  override func supportedEvents() -> [String]! {
    ["CYLRemoteConfigUpdate", "CYLRemoteConfigUpdateError"]
  }

  /// [EN] Whether AppDelegate configured the default app (it does only with GoogleService-Info.plist in the bundle).
  /// [CN] AppDelegate 是否配置了默认 App（只有 App 包内有 GoogleService-Info.plist 时才配置）。
  @objc func isConfigured() -> NSNumber {
    NSNumber(value: FirebaseApp.app() != nil)
  }

  /// [EN] Fetches, activates and resolves the values the server sent (source remote), as text, like React Native Firebase's `getAll`
  ///      filtered by `getSource() === 'remote'`. [CN] 拉取、激活，并以文本返回服务器下发的值（来源为 remote），与 React Native Firebase 的
  ///      `getAll` 按 `getSource() === 'remote'` 过滤的结果相同。
  @objc(fetchAndActivate:timeoutSeconds:resolve:reject:)
  func fetchAndActivate(
    _ minimumFetchIntervalSeconds: Double,
    timeoutSeconds: Double,
    resolve: @escaping RCTPromiseResolveBlock,
    reject: @escaping RCTPromiseRejectBlock
  ) {
    if FirebaseApp.app() == nil {
      reject("no-app", "Firebase is not configured (no GoogleService-Info.plist).", nil)
      return
    }
    let config = RemoteConfig.remoteConfig()
    let settings = RemoteConfigSettings()
    settings.minimumFetchInterval = minimumFetchIntervalSeconds
    settings.fetchTimeout = timeoutSeconds
    config.configSettings = settings
    config.fetchAndActivate { _, error in
      if let error = error {
        reject("fetch", error.localizedDescription, error)
        return
      }
      var values: [String: String] = [:]
      for key in config.allKeys(from: .remote) {
        // [EN] Optional on purpose: the SDK's nullability of `stringValue` differs between versions. [CN] 有意声明为可选：SDK 各版本中 `stringValue` 的可空性不同。
        let text: String? = config.configValue(forKey: key).stringValue
        values[key] = text ?? ""
      }
      resolve(values)
    }
  }

  /// [EN] Real-time updates: an event for each version published in the console. [CN] 实时更新：控制台每发布一个版本发送一次事件。
  @objc func startListening() {
    if FirebaseApp.app() == nil || registration != nil { return }
    registration = RemoteConfig.remoteConfig().addOnConfigUpdateListener { [weak self] _, error in
      if let error = error {
        self?.sendEvent(withName: "CYLRemoteConfigUpdateError", body: ["message": error.localizedDescription])
      } else {
        self?.sendEvent(withName: "CYLRemoteConfigUpdate", body: [String: String]())
      }
    }
  }

  @objc func stopListening() {
    registration?.remove()
    registration = nil
  }
}
