import FirebaseCore
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
  func application(
    _: UIApplication,
    didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    // [EN] Firebase in the example only (owner, 2026-12-09): the Remote Config demo's module (CYLFirebaseRemoteConfig.swift) needs the default app. The plist is
    //      never committed (scripts/write-firebase-settings.py writes it from CYL_GOOGLE_SERVICE_INFO_PLIST_RN_BASE64); without it
    //      `FirebaseApp.configure()` would raise, so it is skipped and the Remote Config demo uses its fake server.
    // [CN] Firebase 只在示例中（负责人，2026-12-09）：Remote Config 演示的模块（CYLFirebaseRemoteConfig.swift）需要默认 App。plist 从不提交（scripts/write-firebase-settings.py
    //      由 CYL_GOOGLE_SERVICE_INFO_PLIST_RN_BASE64 写出）；没有它时 `FirebaseApp.configure()` 会抛出异常，因此跳过，Remote Config 演示使用 fake 服务器。
    if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
      FirebaseApp.configure()
    }
    return true
  }
}
