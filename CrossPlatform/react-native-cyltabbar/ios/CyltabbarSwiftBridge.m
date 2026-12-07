//
//  CyltabbarSwiftBridge.m
//  react-native-cyltabbar
//
//  [EN] The only file of this package that imports the Swift modules of CYLTabBarController (see CyltabbarSwiftBridge.h for why).
//       Swift views conform to the protocols by selector, so the casts below are not checked by the compiler.
//  [CN] 本包中唯一导入 CYLTabBarController 的 Swift 模块的文件（原因见 CyltabbarSwiftBridge.h）。Swift 视图按选择器满足协议，下面的强转不受编译器检查。
//

#import "CyltabbarSwiftBridge.h"

#if defined(SWIFT_PACKAGE)
@import CYLUtilsKit;
@import CYLBadge;
@import CYLAnimatedItem;
@import CYLAnimatedItemViews;
@import CYLTabBarController;
#else
// [EN] `SVGAPlayer` must be declared before the generated Swift header of CYLAnimatedItem (the SVGA subspec only). [CN] SVGA 子库：必须先声明 `SVGAPlayer`。
#if __has_include(<SVGAPlayerLite/SVGAPlayer.h>)
#import <SVGAPlayerLite/SVGAPlayer.h>
#endif
// [EN] Without Clang modules a generated Swift header does not import what it builds on: bottom layer first.
// [CN] 不开启 Clang modules 时，Swift 生成头文件不会导入它依赖的模块：按从下到上的顺序导入。
#if __has_include(<CYLUtilsKit/CYLUtilsKit-Swift.h>)
#import <CYLUtilsKit/CYLUtilsKit-Swift.h>
#endif
#if __has_include(<CYLBadge/CYLBadge-Swift.h>)
#import <CYLBadge/CYLBadge-Swift.h>
#endif
#if __has_include(<CYLAnimatedItem/CYLAnimatedItem-Swift.h>)
#import <CYLAnimatedItem/CYLAnimatedItem-Swift.h>
#endif
#import <CYLTabBarController/CYLTabBarController.h>
#if __has_include(<CYLTabBarController/CYLTabBarController-Swift.h>)
#import <CYLTabBarController/CYLTabBarController-Swift.h>
#endif
#endif

@interface CYLTabBarHostView (CYLRNBridge)
@end

@implementation CYLTabBarHostView (CYLRNBridge)
- (NSString *)cylrn_context
{
  return self.tabBarController.context ?: @"";
}
@end

@interface CYLAnimatedItemView (CYLRNBridge)
@end

@implementation CYLAnimatedItemView (CYLRNBridge)
- (id<CYLRNAnimationPlayer>)cylrn_player
{
  return (id<CYLRNAnimationPlayer>)self.animationPlayer;
}
@end

UIView<CYLRNHostView> *CYLRNMakeHostView(CGRect frame)
{
  return (UIView<CYLRNHostView> *)[[CYLTabBarHostView alloc] initWithFrame:frame];
}

UIView<CYLRNAnimatedItem> *CYLRNMakeAnimatedItem(CGRect frame)
{
  return (UIView<CYLRNAnimatedItem> *)[[CYLAnimatedItemView alloc] initWithFrame:frame];
}
