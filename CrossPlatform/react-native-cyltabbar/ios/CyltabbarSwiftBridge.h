//
//  CyltabbarSwiftBridge.h
//  react-native-cyltabbar
//
//  [EN] Plain Objective-C (no C++, no Swift module): the part of CYLTabBarHostView / CYLAnimatedItemView that the React Native views use,
//       as protocols. The `.mm` files are compiled without C++ modules, where `@import` of the Swift modules is not allowed, and with
//       C++ modules React's own headers are defined twice. So only `CyltabbarSwiftBridge.m` (Objective-C, modules on) imports the Swift
//       modules and creates the views; these protocols name the same selectors as the @objc Swift members.
//  [CN] 纯 Objective-C（无 C++、无 Swift 模块）：React Native 视图用到的 CYLTabBarHostView / CYLAnimatedItemView 的部分，写成协议。
//       `.mm` 文件在没有 C++ modules 的条件下编译，那里不能 `@import` Swift 模块；开启 C++ modules 时 React 自己的头文件又会被定义两次。
//       因此只有 `CyltabbarSwiftBridge.m`（Objective-C，开启 modules）导入 Swift 模块并创建视图；这些协议使用与 @objc Swift 成员相同的选择器。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// [EN] The tab bar's Swift host view `CYLTabBarHostView`. [CN] Swift 编写的 TabBar 宿主视图 `CYLTabBarHostView`。
@protocol CYLRNHostView <NSObject>
@property (nonatomic, copy, nullable) void (^didSelectTab)(NSInteger index, NSString *identifier);
@property (nonatomic, copy, nullable) void (^didTapPlusButton)(void);
@property (nonatomic, copy, nullable) void (^preferredHeightDidChange)(CGFloat height);
@property (nonatomic, copy, nullable) void (^didLongPressTab)(NSInteger index, NSString *identifier, NSString *title);
@property (nonatomic, copy, nullable) void (^didRequestLogin)(NSInteger index, NSString *identifier, NSString *title);
@property (nonatomic, copy, nullable) void (^loginStateDidChange)(BOOL loggedIn);
@property (nonatomic, copy, nullable) void (^didPostLifecycleEvent)(NSString *name, NSString *userInfo);
@property (nonatomic, copy, nullable) void (^didApplyManifest)(NSString *source);
@property (nonatomic, copy, nullable) void (^didFailManifest)(NSString *message);
@property (nonatomic, copy, nullable) NSString *language;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, id> *configuration;
- (BOOL)setConfigurationJSON:(nullable NSString *)json;
@property (nonatomic, copy, nullable) NSString *manifestURL;
@property (nonatomic) NSInteger selectedIndex;
/// [EN] The number of the latest tap, and the number of the tap the next `selectedIndex` answers. Optional: a CYLTabBarController
///      older than these (an app that keeps a locked pod) has neither, so check `respondsToSelector:` before each use.
/// [CN] 最近一次点击的编号，以及下一次 `selectedIndex` 所应答点击的编号。可选：更早的 CYLTabBarController（App 锁定了旧 pod）没有这两个
///      属性，每次使用前先检查 `respondsToSelector:`。
@optional
@property (nonatomic, readonly) NSInteger tapNumber;
@property (nonatomic) NSInteger answeredTapNumber;
@required
@property (nonatomic) BOOL tabBarHidden;
@property (nonatomic, strong, nullable) NSValue *titlePositionAdjustment;
- (NSString *)simulateMemoryWarning;
@property (nonatomic) CGFloat animationSpeed;
@property (nonatomic) BOOL animationLoops;
- (void)playAllAnimations;
@property (nonatomic) BOOL animationsPaused;
@property (nonatomic) BOOL loggedIn;
- (void)resetLoggedIn;
@property (nonatomic, copy) NSArray<NSString *> *badgeValues;
@property (nonatomic) NSInteger badgeAnimationType;
@property (nonatomic, copy, nullable) NSString *plusButtonBadgeValue;
@property (nonatomic, copy, nullable) NSArray *badgeAttributes;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, id> *plusButtonBadgeAttributes;
@property (nonatomic, copy, nullable) NSArray *tabCoverImages;
@property (nonatomic, copy, nullable) NSArray *tabCoverDarkImages;
@property (nonatomic, readonly) CGFloat preferredHeight;
/// [EN] The `context` of the tab bar controller (`CYLTabBarController.context`), empty without one. [CN] TabBarController 的 `context`，没有时为空。
- (NSString *)cylrn_context;
@end

/// [EN] The player of an animation (`CYLTabBarItemAnimationPlayer`). [CN] 动画播放器（`CYLTabBarItemAnimationPlayer`）。
@protocol CYLRNAnimationPlayer <NSObject>
- (void)play;
- (void)stop;
@optional
@property (nonatomic) CGFloat progress;
@end

/// [EN] The Swift animated item `CYLAnimatedItemView`. [CN] Swift 编写的动画项视图 `CYLAnimatedItemView`。
@protocol CYLRNAnimatedItem <NSObject>
@property (nonatomic, copy, nullable) void (^onAnimationEnd)(void);
@property (nonatomic, copy, nullable) void (^onAnimationLoaded)(void);
@property (nonatomic, copy, nullable) void (^onAnimationFailed)(void);
@property (nonatomic, copy, nullable) void (^onResourceMissing)(NSString *resource, NSString *reason);
@property (nonatomic, strong, nullable) UIImage *image;
@property (nonatomic) CGSize iconSize;
@property (nonatomic) BOOL drivesAnimationPlayback;
@property (nonatomic) BOOL showsImageWhenAnimationEnds;
@property (nonatomic) CGFloat animationSpeed;
@property (nonatomic) BOOL animationLoops;
- (void)applyIconTintColor:(nullable UIColor *)color;
@property (nonatomic, copy, nullable) NSString *animationTint;
@property (nonatomic, copy, nullable) NSString *animationDarkTint;
/// [EN] `CYLAnimatedItemRenderingMode`: 0 automatic, 1 always template, 2 always original. [CN] 0 自动，1 始终模板，2 始终原图。
@property (nonatomic) NSInteger animationRenderingMode;
/// [EN] `CYLAnimatedItemBackgroundStyle`: 0 flat, 1 Liquid Glass. [CN] 0 平面，1 液态玻璃。
@property (nonatomic) NSInteger itemBackgroundStyle;
@property (nonatomic, strong, nullable) UIColor *itemBackgroundColor;
@property (nonatomic, strong, nullable) NSNumber *itemCornerRadiusNumber;
@property (nonatomic, strong, nullable) NSNumber *itemContentHorizontalInsetNumber;
@property (nonatomic) CGFloat itemBorderWidth;
@property (nonatomic, strong, nullable) UIColor *itemBorderColor;
@property (nonatomic, copy, nullable) NSString *badgeValue;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, id> *badgeAttributes;
@property (nonatomic) BOOL reservesBadgeSpace;
@property (nonatomic, getter=isSelected) BOOL selected;
@property (nonatomic, copy, nullable) NSURL *animationURL;
- (void)playAnimation;
- (void)stopAnimation;
- (void)restartAnimation;
- (void)reportResourceMissing:(NSString *)resource reason:(NSString *)reason;
- (nullable id<CYLRNAnimationPlayer>)cylrn_player;
@end

/// [EN] Creates the Swift views. [CN] 创建 Swift 视图。
#ifdef __cplusplus
extern "C" {
#endif
UIView<CYLRNHostView> *CYLRNMakeHostView(CGRect frame);
UIView<CYLRNAnimatedItem> *_Nullable CYLRNMakeAnimatedItem(CGRect frame);
#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
