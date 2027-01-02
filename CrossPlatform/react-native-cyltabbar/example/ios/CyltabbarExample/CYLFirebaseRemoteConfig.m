// [EN] React Native's registration of the Swift module (CYLFirebaseRemoteConfig.swift): the export macros exist in Objective-C only.
//      No logic here.
// [CN] 向 React Native 注册 Swift 模块（CYLFirebaseRemoteConfig.swift）：导出宏只能在 Objective-C 中使用。这里没有逻辑。

#import <React/RCTBridgeModule.h>
#import <React/RCTEventEmitter.h>

@interface RCT_EXTERN_MODULE(CYLFirebaseRemoteConfig, RCTEventEmitter)

RCT_EXTERN__BLOCKING_SYNCHRONOUS_METHOD(isConfigured)
RCT_EXTERN_METHOD(fetchAndActivate:(double)minimumFetchIntervalSeconds
                  timeoutSeconds:(double)timeoutSeconds
                  resolve:(RCTPromiseResolveBlock)resolve
                  reject:(RCTPromiseRejectBlock)reject)
RCT_EXTERN_METHOD(startListening)
RCT_EXTERN_METHOD(stopListening)

@end
