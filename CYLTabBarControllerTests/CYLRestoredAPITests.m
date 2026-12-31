//
//  CYLRestoredAPITests.m
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

#import <XCTest/XCTest.h>
#import <CYLTabBarController/CYLTabBarController.h>
#import "CYLTabBarControllerTests-Swift.h"

/**
 * [EN] The thirteen public names Objective-C had before the Swift migration. Compiling this file is the check that they
 *      are declared; the tests check the behavior behind them.
 * [CN] Swift 迁移前 Objective-C 拥有的十三个公开名称。本文件能通过编译即说明它们仍有声明；测试用例检查其行为。
 */
/// [EN] The first visible badge inside `view`: without an icon, the title of a tab button carries it, not the button.
/// [CN] `view` 内第一个可见的角标：没有图标时由 Tab 按钮的标题承载角标，而非按钮本身。
static UIView<CYLBadgeTextDisplaying> *CYLRestoredTestsBadge(UIView *view) {
    UIView<CYLBadgeTextDisplaying> *badge = view.cyl_badge;
    if (badge && !badge.hidden && badge.superview) {
        return badge;
    }
    for (UIView *subview in view.subviews) {
        UIView<CYLBadgeTextDisplaying> *found = subview.hidden ? nil : CYLRestoredTestsBadge(subview);
        if (found) {
            return found;
        }
    }
    return nil;
}

@interface CYLRestoredAPITests : XCTestCase
@property (nonatomic, strong) UIWindow *window;
@end

@implementation CYLRestoredAPITests

- (void)tearDown {
    self.window.hidden = YES;
    self.window = nil;
    CYLTabBarItemImagePlaceholderWidth = 22;
    CYLTabBarItemImagePlaceholderHeight = 22;
    [super tearDown];
}

- (CYLTabBarController *)newTabBarController {
    return [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                         tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
}

- (void)show:(UIViewController *)viewController {
    self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    self.window.rootViewController = viewController;
    [self.window makeKeyAndVisible];
}

- (void)testReloadBadgesRunsItsBlockOnceTheTabButtonsExist {
    CYLTabBarController *tabBarController = [self newTabBarController];
    XCTestExpectation *run = [self expectationWithDescription:@"badge block"];
    __block NSUInteger count = 0;
    [tabBarController reloadBadgesWithBlock:^(CYLTabBarController *controller) {
        count += 1;
        XCTAssertEqual(controller, tabBarController);
        [run fulfill];
    }];
    XCTAssertEqual(count, 0u, @"no tab buttons yet");
    [self show:tabBarController];
    [self waitForExpectations:@[ run ] timeout:30];
    [tabBarController.view setNeedsLayout];
    [tabBarController.view layoutIfNeeded];
    XCTAssertEqual(count, 1u, @"each block runs once");
}

- (void)testSetViewDidLayoutSubViewsBlockRunsAfterALayoutPass {
    CYLTabBarController *tabBarController = [self newTabBarController];
    XCTestExpectation *run = [self expectationWithDescription:@"layout block"];
    run.assertForOverFulfill = NO;
    [tabBarController setViewDidLayoutSubViewsBlock:^(CYLTabBarController *controller) {
        [run fulfill];
    }];
    XCTAssertNotNil(tabBarController.viewDidLayoutSubviewsBlock, @"one block behind the setter and the property");
    [self show:tabBarController];
    [tabBarController.view setNeedsLayout];
    [tabBarController.view layoutIfNeeded];
    [self waitForExpectations:@[ run ] timeout:30];
    [tabBarController setViewDidLayoutSubViewsBlock:nil];
    XCTAssertNil(tabBarController.viewDidLayoutSubviewsBlock);
}

- (void)testDeprecatedLottieNamesForwardToTheAnimationArrays {
    CYLTabBarController *tabBarController = [self newTabBarController];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    NSMutableArray<NSURL *> *URLs = tabBarController.lottieURLs;
    NSMutableArray *sizes = tabBarController.lottieSizes;
#pragma clang diagnostic pop
    XCTAssertEqual(URLs, tabBarController.tabBarItemAnimationURLs);
    XCTAssertEqual(sizes, tabBarController.tabBarItemAnimationSizes);
}

- (void)testAnimationViewAddedPropertyReadsTheFlag {
    CYLTabBarController *tabBarController = [self newTabBarController];
    XCTAssertFalse(tabBarController.tabBarItemAnimationViewAdded);
    [tabBarController setValue:@YES forKey:@"tabBarItemAnimationViewAdded"];
    XCTAssertTrue(tabBarController.tabBarItemAnimationViewAdded);
    XCTAssertTrue([tabBarController isTabBarItemAnimationViewAdded]);
}

/// [EN] `+multiplerInCenterY` is declared on `CYLPlusButton` again and, as before, not implemented there.
/// [CN] `+multiplerInCenterY` 重新在 `CYLPlusButton` 上声明，且与以前一样，该类本身不实现。
- (void)testDeprecatedCenterMultiplierNameCompilesOnCYLPlusButton {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    XCTAssertFalse([CYLPlusButton respondsToSelector:@selector(multiplerInCenterY)]);
    XCTAssertThrowsSpecificNamed([CYLPlusButton multiplerInCenterY], NSException, NSInvalidArgumentException, @"as before");
#pragma clang diagnostic pop
    XCTAssertEqual([CYLTestLegacyCenterPlusButton multiplerInCenterY], 0.3, @"a subclass that overrides it still answers");
}

- (void)testHostBadgeKeysSetTheBadge {
    XCTAssertEqualObjects(CYLTabBarHostBadgeValue, @"value");
    XCTAssertEqualObjects(CYLTabBarHostBadgeColor, @"color");
    XCTAssertEqualObjects(CYLTabBarHostBadgeAnimation, @"animation");
    XCTAssertEqualObjects(CYLTabBarHostBadgeRadius, @"radius");
    XCTAssertEqualObjects(CYLTabBarHostBadgeCenterOffset, @"centerOffset");

    [self show:[UIViewController new]];
    CYLTabBarHostView *hostView = [[CYLTabBarHostView alloc] initWithFrame:CGRectMake(0, 744, 390, 100)];
    [self.window.rootViewController.view addSubview:hostView];
    hostView.badgeAttributes = @[ @{ CYLTabBarHostBadgeValue : @"9", CYLTabBarHostBadgeColor : @"#00FF00" } ];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"Alpha" }, @{ CYLTabBarItemTitle : @"Bravo" } ] };
    __block UIView<CYLBadgeTextDisplaying> *badge = nil;
    NSPredicate *badged = [NSPredicate predicateWithBlock:^BOOL(CYLTabBarHostView *view, NSDictionary *bindings) {
        [view layoutIfNeeded];
        id button = [view.tabBarController.viewControllers.firstObject cyl_getActualBadgeSuperView];
        if ([button isKindOfClass:[UITabBarItem class]]) {
            button = [(UITabBarItem *)button cyl_getActualBadgeSuperView];
        }
        badge = [button isKindOfClass:[UIView class]] ? CYLRestoredTestsBadge(button) : nil;
        return [badge.text isEqualToString:@"9"];
    }];
    [self waitForExpectations:@[ [self expectationForPredicate:badged evaluatedWithObject:hostView handler:nil] ] timeout:30];
    CGFloat red = 1, green = 0;
    [badge.backgroundColor getRed:&red green:&green blue:NULL alpha:NULL];
    XCTAssertEqualWithAccuracy(red, 0, 0.01, @"#00FF00, not the default red");
    XCTAssertEqualWithAccuracy(green, 1, 0.01);
}

- (void)testPlaceholderSizeIsOneValueInObjectiveCAndSwift {
    XCTAssertEqual(CYLTabBarItemImagePlaceholderWidth, 22);
    XCTAssertEqual(CYLTabBarItemImagePlaceholderHeight, 22);
    CYLTabBarItemImagePlaceholderWidth = 30;
    CYLTabBarItemImagePlaceholderHeight = 31;
    XCTAssertTrue(CGSizeEqualToSize(CYLConstants.tabBarItemImagePlaceholderSize, CGSizeMake(30, 31)), @"Swift reads what Objective-C wrote");
    CYLConstants.tabBarItemImagePlaceholderSize = CGSizeMake(40, 41);
    XCTAssertEqual(CYLTabBarItemImagePlaceholderWidth, 40, @"Objective-C reads what Swift wrote");
    XCTAssertEqual(CYLTabBarItemImagePlaceholderHeight, 41);
}

- (void)testManifestCompletionTypeNamesTheLoaderBlock {
    XCTestExpectation *done = [self expectationWithDescription:@"completion"];
    CYLTabBarManifestCompletion completion = ^(CYLTabBarManifest *manifest, CYLTabBarManifestSource source, NSError *error) {
        XCTAssertNil(manifest);
        XCTAssertNotNil(error);
        [done fulfill];
    };
    NSURL *missing = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    [[[CYLTabBarManifestLoader alloc] init] loadManifestWithURL:missing completion:completion];
    [self waitForExpectations:@[ done ] timeout:30];
}

@end
