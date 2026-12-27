#import "CyltabbarAnimationViewTestSupport.h"

#import <objc/runtime.h>

#import <CYLTabBarController/CYLTabBarController.h>

#if __has_include(<CYLAnimatedItem/CYLAnimatedItemMacros.h>)
#import <CYLAnimatedItem/CYLAnimatedItemMacros.h>
#else
#import "CYLAnimatedItemMacros.h"
#endif

#import <React/RCTViewComponentView.h>
#import <react/renderer/components/CyltabbarViewSpec/EventEmitters.h>
#import <react/renderer/components/CyltabbarViewSpec/Props.h>

using namespace facebook::react;

// [EN] `CYLAnimatedItemResourceBundle()` is defined in Swift (`@_cdecl`) and declared `noexcept` for C++ in
//      CYLAnimatedItemMacros.h (`#if defined(__cplusplus)`): a `.mm` file that includes it and the Swift header must agree.
// [CN] `CYLAnimatedItemResourceBundle()` 由 Swift 定义（`@_cdecl`），并在 CYLAnimatedItemMacros.h 中为 C++ 声明为 `noexcept`
//      （`#if defined(__cplusplus)`）：同时包含它与 Swift 头文件的 `.mm` 文件必须一致。
static_assert(noexcept(CYLAnimatedItemResourceBundle()), "declared noexcept for C++ (CYLAnimatedItemMacros.h)");

/// [EN] A color prop as Fabric hands it over. [CN] Fabric 交来的颜色属性。
static SharedColor CYLTestSharedColor(id value) {
  if (![value isKindOfClass:[NSArray class]]) {
    return SharedColor();
  }
  NSArray<NSNumber *> *rgb = value;
  return SharedColor(hostPlatformColorFromRGBA(rgb[0].unsignedCharValue, rgb[1].unsignedCharValue, rgb[2].unsignedCharValue, 255));
}

@implementation CYLAnimationViewTestSupport {
  std::shared_ptr<const CyltabbarAnimationViewProps> _props;
}

- (instancetype)init {
  if (self = [super init]) {
    _props = std::make_shared<const CyltabbarAnimationViewProps>();
  }
  return self;
}

+ (UIView *)animationViewWithFrame:(CGRect)frame {
  Class viewClass = NSClassFromString(@"CyltabbarAnimationView");
  return [[viewClass alloc] initWithFrame:frame];
}

+ (NSDictionary<NSString *, id> *)defaultProps {
  CyltabbarAnimationViewProps defaults;
  return @{
    @"drivesAnimationPlayback" : @(static_cast<BOOL>(defaults.drivesAnimationPlayback)),
    @"selected" : @(static_cast<BOOL>(defaults.selected)),
    @"playing" : @(static_cast<BOOL>(defaults.playing)),
    @"animationRestartToken" : @(defaults.animationRestartToken),
    @"image" : @(defaults.image.c_str()),
    @"itemBackgroundStyle" : defaults.itemBackgroundStyle == CyltabbarAnimationViewItemBackgroundStyle::Flat ? @"flat" : @"liquidGlass",
    @"itemCornerRadius" : @(defaults.itemCornerRadius),
    @"itemContentHorizontalInset" : @(defaults.itemContentHorizontalInset),
    @"itemBorderWidth" : @(defaults.itemBorderWidth),
  };
}

- (void)updateView:(UIView *)view changes:(NSDictionary<NSString *, id> *)changes {
  auto next = std::make_shared<CyltabbarAnimationViewProps>(*_props);
  for (NSString *key in changes) {
    id value = changes[key];
    if ([key isEqualToString:@"source"]) {
      next->source = std::string([value UTF8String]);
    } else if ([key isEqualToString:@"image"]) {
      next->image = std::string([value UTF8String]);
    } else if ([key isEqualToString:@"selected"]) {
      next->selected = [value boolValue];
    } else if ([key isEqualToString:@"playing"]) {
      next->playing = [value boolValue];
    } else if ([key isEqualToString:@"drivesAnimationPlayback"]) {
      next->drivesAnimationPlayback = [value boolValue];
    } else if ([key isEqualToString:@"showsImageWhenAnimationEnds"]) {
      next->showsImageWhenAnimationEnds = [value boolValue];
    } else if ([key isEqualToString:@"animationLoops"]) {
      next->animationLoops = [value boolValue];
    } else if ([key isEqualToString:@"animationRestartToken"]) {
      next->animationRestartToken = [value intValue];
    } else if ([key isEqualToString:@"animationSpeed"]) {
      next->animationSpeed = static_cast<decltype(next->animationSpeed)>([value doubleValue]);
    } else if ([key isEqualToString:@"iconSize"]) {
      next->iconSize = static_cast<decltype(next->iconSize)>([value doubleValue]);
    } else if ([key isEqualToString:@"itemCornerRadius"]) {
      next->itemCornerRadius = static_cast<decltype(next->itemCornerRadius)>([value doubleValue]);
    } else if ([key isEqualToString:@"itemContentHorizontalInset"]) {
      next->itemContentHorizontalInset = static_cast<decltype(next->itemContentHorizontalInset)>([value doubleValue]);
    } else if ([key isEqualToString:@"itemBorderWidth"]) {
      next->itemBorderWidth = static_cast<decltype(next->itemBorderWidth)>([value doubleValue]);
    } else if ([key isEqualToString:@"itemBackgroundStyle"]) {
      next->itemBackgroundStyle = [value isEqual:@"liquidGlass"] ? CyltabbarAnimationViewItemBackgroundStyle::LiquidGlass
                                                                 : CyltabbarAnimationViewItemBackgroundStyle::Flat;
    } else if ([key isEqualToString:@"itemBackgroundColor"]) {
      next->itemBackgroundColor = CYLTestSharedColor(value);
    } else if ([key isEqualToString:@"itemBorderColor"]) {
      next->itemBorderColor = CYLTestSharedColor(value);
    } else {
      [NSException raise:NSInvalidArgumentException format:@"unknown prop %@", key];
    }
  }
  auto old = _props;
  _props = next;
  [(RCTViewComponentView *)view updateProps:next oldProps:old];
}

- (BOOL)setEventEmitterInstalled:(BOOL)installed onView:(UIView *)view {
  Ivar ivar = class_getInstanceVariable([view class], "_eventEmitter");
  if (ivar == nullptr) {
    return NO;
  }
  // [EN] A real generated emitter; its dispatcher is an expired weak pointer, so nothing reaches JavaScript.
  // [CN] 真实生成的发射器；其 dispatcher 是已过期的弱指针，因此不会到达 JavaScript。
  EventEmitter::Shared emitter = installed
      ? std::make_shared<CyltabbarAnimationViewEventEmitter>(nullptr, std::weak_ptr<const EventDispatcher>())
      : nullptr;
  *reinterpret_cast<EventEmitter::Shared *>(reinterpret_cast<char *>((__bridge void *)view) + ivar_getOffset(ivar)) = emitter;
  return YES;
}

+ (NSBundle *)resourceBundle {
  return CYLAnimatedItemResourceBundle();
}

+ (BOOL)resourceBundleIsNoexcept {
  return noexcept(CYLAnimatedItemResourceBundle());
}

@end
