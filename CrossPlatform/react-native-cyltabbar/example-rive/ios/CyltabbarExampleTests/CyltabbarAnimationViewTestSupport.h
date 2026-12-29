#import <UIKit/UIKit.h>

// [EN] The C++ plumbing of CyltabbarAnimationViewTests.swift (its bridging header). Fabric hands `CyltabbarAnimationView` C++ props
//      and a C++ event emitter, which Swift cannot make without React's C++ headers, so this small Objective-C++ file does only that.
//      No assertion is here; `updateView:changes:` maps the tests' prop names to the C++ props and raises on an unknown name.
// [CN] CyltabbarAnimationViewTests.swift 的 C++ 部分（它的桥接头文件）。Fabric 交给 `CyltabbarAnimationView` 的是 C++ 属性与 C++ 事件
//      发射器，没有 React 的 C++ 头文件时 Swift 无法构造，因此这个很小的 Objective-C++ 文件只做这件事。这里没有断言；`updateView:changes:` 把测试用的属性名映射到 C++ 属性，未知名称会抛出异常。

NS_ASSUME_NONNULL_BEGIN

@interface CYLAnimationViewTestSupport : NSObject

/// [EN] A new `CyltabbarAnimationView`, nil when the class is not linked. [CN] 新建 `CyltabbarAnimationView`，该类未链接时为 nil。
+ (nullable UIView *)animationViewWithFrame:(CGRect)frame NS_SWIFT_NAME(makeAnimationView(frame:));

/// [EN] The codegen defaults of the props the tests read. [CN] 测试读取的属性的 codegen 默认值。
+ (NSDictionary<NSString *, id> *)defaultProps NS_SWIFT_NAME(defaultProps());

/// [EN] One `updateProps:oldProps:` with a copy of the current props changed by `changes` (keys are the prop names; a color is
///      `@[r, g, b]` in 0…255, or NSNull for unset). [CN] 以按 `changes` 修改后的当前属性副本调用一次 `updateProps:oldProps:`
///      （键为属性名；颜色为 0…255 的 `@[r, g, b]`，NSNull 表示未设置）。
- (void)updateView:(UIView *)view changes:(NSDictionary<NSString *, id> *)changes NS_SWIFT_NAME(update(_:changes:));

/// [EN] Sets (or, with `installed` NO, clears) the view's `_eventEmitter` ivar; NO when the ivar is not found. `updateEventEmitter:`
///      cannot be used: it asserts `dynamic_pointer_cast<ViewEventEmitter>`, which fails across the app and the test bundle (each has
///      its own C++ type_info of `ViewEventEmitter`). The bridge's `emit:` only uses `static_pointer_cast`.
/// [CN] 设置（`installed` 为 NO 时清除）视图的 `_eventEmitter` 实例变量；找不到该变量时返回 NO。不能用 `updateEventEmitter:`：它断言
///      `dynamic_pointer_cast<ViewEventEmitter>`，在 App 与测试 bundle 之间会失败（各自有一份 `ViewEventEmitter` 的 C++ type_info）。
///      桥接的 `emit:` 只用 `static_pointer_cast`。
- (BOOL)setEventEmitterInstalled:(BOOL)installed onView:(UIView *)view NS_SWIFT_NAME(setEventEmitter(installed:on:));

/// [EN] `CYLAnimatedItemResourceBundle()` called from Objective-C++. [CN] 从 Objective-C++ 调用 `CYLAnimatedItemResourceBundle()`。
+ (nullable NSBundle *)resourceBundle NS_SWIFT_NAME(resourceBundle());

/// [EN] Whether C++ sees that function as `noexcept`. [CN] C++ 是否将该函数视为 `noexcept`。
+ (BOOL)resourceBundleIsNoexcept NS_SWIFT_NAME(resourceBundleIsNoexcept());

@end

NS_ASSUME_NONNULL_END
