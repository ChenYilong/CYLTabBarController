//
//  CYLLocalizedString.m
//  CYLUtils
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

// CYL-SWIFT-MIGRATION: objc-required — [EN] the C forwarders below: a Swift `@_cdecl` string return crashes Swift 6.2 importers. [CN] 下面的 C 转发函数：Swift 的 `@_cdecl` 字符串返回类型会使 Swift 6.2 的导入方崩溃。

#import "CYLLocalizedString.h"

// [EN] CocoaPods and the Xcode project only. Swift Package Manager does not compile this file: there the Swift functions keep the
//      C names. The internal names are declared here only, never in a header Swift can import.
// [CN] 仅用于 CocoaPods 与 Xcode 工程。Swift Package Manager 不编译本文件：在那里 Swift 函数保留 C 名称。内部名称只在本文件声明，
//      不放入 Swift 可导入的头文件。
#if !SWIFT_PACKAGE
FOUNDATION_EXTERN NSString * _Nonnull _CYLLocalizedStringSwift(NSString * _Nullable key);
FOUNDATION_EXTERN NSString * _Nonnull _CYLLocalizedStringForLanguageSwift(NSString * _Nullable key, NSString * _Nullable language);
FOUNDATION_EXTERN NSString * _Nonnull _CYLLocalizationLanguageSwift(void);

NSString * _Nonnull CYLLocalizedString(NSString * _Nullable key) {
    return _CYLLocalizedStringSwift(key);
}

NSString * _Nonnull CYLLocalizedStringForLanguage(NSString * _Nullable key, NSString * _Nullable language) {
    return _CYLLocalizedStringForLanguageSwift(key, language);
}

NSString * _Nonnull CYLLocalizationLanguage(void) {
    return _CYLLocalizationLanguageSwift();
}
#endif
