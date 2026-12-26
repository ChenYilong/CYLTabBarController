// [EN] Swift Package Manager only (CocoaPods excludes Package/): lets Objective-C write `#import <CYLTabBarController/CYLTabBarController.h>`.
//      It forwards to the module, which has the Swift classes; needs Clang modules, as `@import` does.
// [CN] 仅用于 Swift Package Manager（CocoaPods 排除 Package/）：让 Objective-C 可以写 `#import <CYLTabBarController/CYLTabBarController.h>`。
//      它转发到模块（Swift 类在模块中）；与 `@import` 一样需要开启 Clang modules。
@import CYLTabBarController;

/*!
 * [EN] A deprecated name of `CYLPlusButton.h`: the module cannot carry it, because its class is Swift.
 * [CN] `CYLPlusButton.h` 中的一个已废弃名称：该类是 Swift 类，模块无法携带此声明。
 */
@interface CYLPlusButton (CYLPlusButtonDeprecated)

/*!
 * [EN] Deprecated. Use `+multiplierOfTabBarHeight:` instead. Declared for Objective-C source compatibility only: `CYLPlusButton`
 *      does not implement it, as before. A Swift subclass that implements it is still asked, after `+multiplierOfTabBarHeight:`.
 * [CN] 已废弃，请改用 +multiplierOfTabBarHeight:。仅为 Objective-C 源码兼容而声明：与以前一样，`CYLPlusButton` 本身不实现它。
 *      实现了它的 Swift 子类仍会在 `+multiplierOfTabBarHeight:` 之后被询问。
 */
+ (CGFloat)multiplerInCenterY __attribute__((deprecated("Deprecated in 1.6.0. Use `+multiplierOfTabBarHeight:` instead.")));

@end
