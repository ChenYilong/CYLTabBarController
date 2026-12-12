// [EN] Swift Package Manager only (CocoaPods excludes Package/): lets Objective-C write `#import <CYLTabBarController/CYLTabBarController.h>`.
//      It forwards to the module, which has the Swift classes; needs Clang modules, as `@import` does.
// [CN] 仅用于 Swift Package Manager（CocoaPods 排除 Package/）：让 Objective-C 可以写 `#import <CYLTabBarController/CYLTabBarController.h>`。
//      它转发到模块（Swift 类在模块中）；与 `@import` 一样需要开启 Clang modules。
@import CYLTabBarController;
