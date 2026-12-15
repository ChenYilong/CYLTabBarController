// [EN] The Firebase SDK source of the Remote Config demo on iOS (src/demo/RemoteConfigFirebase.ts), in this example only. React Native
//      Firebase cannot be linked here: its iOS sources mix Swift and Objective-C in one target, which React Native's Swift Package Manager
//      autolinking refuses, and the example has no Podfile (react-native.config.js opts it out on iOS; Android still uses it). So the app
//      calls the Firebase Apple SDK (`FirebaseRemoteConfig`, package firebase-ios-sdk) itself. The library never depends on Firebase.
//      Plain Objective-C: the Swift files cannot import React's headers in this Swift Package Manager setup (see CyltabbarSwiftBridge in
//      docs/Swift-Package-Slimming.md).
// [CN] iOS 上 Remote Config 演示的 Firebase SDK 来源（src/demo/RemoteConfigFirebase.ts），只在本示例中。这里无法链接 React Native Firebase：
//      它的 iOS 源码在同一 target 中混合 Swift 与 Objective-C，React Native 的 Swift Package Manager 自动链接不支持，而本示例没有 Podfile
//      （react-native.config.js 在 iOS 上排除它；Android 仍使用它）。因此由 App 自己调用 Firebase Apple SDK（`FirebaseRemoteConfig`，
//      firebase-ios-sdk 包）。库本身从不依赖 Firebase。使用纯 Objective-C：在该 Swift Package Manager 配置下 Swift 文件无法导入 React 的头文件
//      （见 docs/Swift-Package-Slimming.md 中的 CyltabbarSwiftBridge）。

#import <React/RCTBridgeModule.h>
#import <React/RCTEventEmitter.h>
@import FirebaseCore;
@import FirebaseRemoteConfig;

@interface CYLFirebaseRemoteConfig : RCTEventEmitter <RCTBridgeModule>
@end

@implementation CYLFirebaseRemoteConfig {
  FIRConfigUpdateListenerRegistration *_registration;
}

RCT_EXPORT_MODULE();

+ (BOOL)requiresMainQueueSetup {
  return NO;
}

- (NSArray<NSString *> *)supportedEvents {
  return @[ @"CYLRemoteConfigUpdate", @"CYLRemoteConfigUpdateError" ];
}

/// [EN] Whether AppDelegate configured the default app (it does only with GoogleService-Info.plist in the bundle).
/// [CN] AppDelegate 是否配置了默认 App（只有 App 包内有 GoogleService-Info.plist 时才配置）。
RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD(isConfigured) {
  return @([FIRApp defaultApp] != nil);
}

/// [EN] Fetches, activates and resolves the values the server sent (source remote), as text, like React Native Firebase's `getAll`
///      filtered by `getSource() === 'remote'`. [CN] 拉取、激活，并以文本返回服务器下发的值（来源为 remote），与 React Native Firebase 的
///      `getAll` 按 `getSource() === 'remote'` 过滤的结果相同。
RCT_EXPORT_METHOD(fetchAndActivate:(double)minimumFetchIntervalSeconds
                  timeoutSeconds:(double)timeoutSeconds
                  resolve:(RCTPromiseResolveBlock)resolve
                  reject:(RCTPromiseRejectBlock)reject) {
  if ([FIRApp defaultApp] == nil) {
    reject(@"no-app", @"Firebase is not configured (no GoogleService-Info.plist).", nil);
    return;
  }
  FIRRemoteConfig *config = [FIRRemoteConfig remoteConfig];
  FIRRemoteConfigSettings *settings = [[FIRRemoteConfigSettings alloc] init];
  settings.minimumFetchInterval = minimumFetchIntervalSeconds;
  settings.fetchTimeout = timeoutSeconds;
  config.configSettings = settings;
  [config fetchAndActivateWithCompletionHandler:^(FIRRemoteConfigFetchAndActivateStatus status, NSError *error) {
    if (error != nil) {
      reject(@"fetch", error.localizedDescription, error);
      return;
    }
    NSMutableDictionary<NSString *, NSString *> *values = [NSMutableDictionary dictionary];
    for (NSString *key in [config allKeysFromSource:FIRRemoteConfigSourceRemote]) {
      values[key] = [config configValueForKey:key].stringValue ?: @"";
    }
    resolve(values);
  }];
}

/// [EN] Real-time updates: an event for each version published in the console. [CN] 实时更新：控制台每发布一个版本发送一次事件。
RCT_EXPORT_METHOD(startListening) {
  if ([FIRApp defaultApp] == nil || _registration != nil) return;
  __weak CYLFirebaseRemoteConfig *weakSelf = self;
  _registration = [[FIRRemoteConfig remoteConfig] addOnConfigUpdateListener:^(FIRRemoteConfigUpdate *update, NSError *error) {
    if (error != nil) {
      [weakSelf sendEventWithName:@"CYLRemoteConfigUpdateError" body:@{ @"message" : error.localizedDescription ?: @"" }];
    } else {
      [weakSelf sendEventWithName:@"CYLRemoteConfigUpdate" body:@{}];
    }
  }];
}

RCT_EXPORT_METHOD(stopListening) {
  [_registration remove];
  _registration = nil;
}

@end
