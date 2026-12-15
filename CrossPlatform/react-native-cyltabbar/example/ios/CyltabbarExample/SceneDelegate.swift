import React
import React_RCTAppDelegate
import ReactAppDependencyProvider
import UIKit

class SceneDelegate: RCTDefaultReactNativeFactoryDelegate, UIWindowSceneDelegate {
  private static let launchableComponents: Set<String> = ["CYLRemoteConfigDemo"]
  var window: UIWindow?
  var reactNativeFactory: RCTReactNativeFactory?

  func scene(
    _ scene: UIScene,
    willConnectTo _: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else {
      return
    }

    dependencyProvider = RCTAppDependencyProvider()
    reactNativeFactory = RCTReactNativeFactory(delegate: self)
    window = UIWindow(windowScene: windowScene)
    
    #if DEBUG
    let devMenuConfiguration = RCTDevMenuConfiguration(
      devMenuEnabled: true,
      shakeGestureEnabled: true,
      keyboardShortcutsEnabled: true
    )
    reactNativeFactory?.devMenuConfiguration = devMenuConfiguration
    #endif
    
    // [EN] The launch arguments `-cylMainComponent CYLRemoteConfigDemo -cylRemoteConfigMode live` open the Remote Config demo instead of
    //      the demo list and fetch once at launch (scripts/remote-config-example-check-react-native-ios.sh), like MainActivity's extras on
    //      Android. Launch arguments live in UserDefaults' argument domain for that launch only. Only the components index.js registers
    //      for this are accepted.
    // [CN] 启动参数 `-cylMainComponent CYLRemoteConfigDemo -cylRemoteConfigMode live` 打开 Remote Config 演示（而不是演示列表）并在启动时
    //      拉取一次（scripts/remote-config-example-check-react-native-ios.sh），与 Android 上 MainActivity 的 extra 相同。启动参数只在该次
    //      启动的 UserDefaults 参数域中。只接受 index.js 为此注册的组件。
    let defaults = UserDefaults.standard
    let moduleName = defaults.string(forKey: "cylMainComponent").flatMap { Self.launchableComponents.contains($0) ? $0 : nil }
      ?? "CyltabbarExample"
    let initialProperties: [String: Any]? = defaults.string(forKey: "cylRemoteConfigMode") == "live"
      ? ["cylRemoteConfigMode": "live"] : nil
    reactNativeFactory?.startReactNative(
      withModuleName: moduleName,
      in: window,
      initialProperties: initialProperties,
      connectionOptions: connectionOptions
    )

   
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    RCTLinkingManager.scene(scene, openURLContexts: URLContexts)
  }

  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    RCTLinkingManager.scene(scene, continue: userActivity)
  }

  override func bundleURL() -> URL? {
    #if DEBUG
    RCTBundleURLProvider.sharedSettings().jsBundleURL(forBundleRoot: "index")
    #else
    Bundle.main.url(forResource: "main", withExtension: "jsbundle")
    #endif
  }
}
