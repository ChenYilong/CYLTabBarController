//
//  CYLThemeTests.m
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

#import <XCTest/XCTest.h>
#import <CYLTabBarController/CYLTabBarController.h>
// [EN] Internal to the framework: not in its public headers. [CN] 框架内部的头文件，不属于其公开头文件。
#import "../CYLTabBarController/CYLTabBarItemAnimation/GIF/CYLGIFTabBarItemAnimator.h"
#import "../CYLTabBarController/CYLTabBarItemAnimation/CYLTabBarItemAnimatorRegistry.h"
#import "../CYLTabBarController/CYLTabBarItemAnimation/CYLTabBarItemAnimationPlayableView.h"
#import <ImageIO/ImageIO.h>
#import "CYLTabBarControllerTests-Swift.h"

/// [EN] A tab bar theme with a background color only. [CN] 只有背景色的 TabBar 主题。
@interface CYLTestTabBarTheme : NSObject <CYLTabBarTheme>
@property (nonatomic, strong) UIColor *barColor;
@end

@implementation CYLTestTabBarTheme

- (UITabBarAppearance *)cyl_tabBarAppearanceForTabBarController:(CYLTabBarController *)tabBarController {
    UITabBarAppearance *appearance = [[UITabBarAppearance alloc] init];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = self.barColor;
    return appearance;
}

@end

/// [EN] A tab bar theme with a title and an icon for each tab (below). [CN] 每个 Tab 都有标题与图标的 TabBar 主题（见下方）。
@interface CYLTestItemsTabBarTheme : NSObject <CYLTabBarTheme>
@end

@interface CYLTestKeysTabBarTheme : NSObject <CYLTabBarTheme>
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *attributes;
@end

@interface CYLThemeTests : XCTestCase
@end

@implementation CYLThemeTests

/// [EN] A manager of its own for each test, so tests do not share state. [CN] 每个测试使用自己的管理器，互不影响。
- (CYLThemeManager *)newManager {
    return [CYLThemeManagerCenter themeManagerWithName:[NSUUID UUID].UUIDString];
}

- (void)testFirstThemeIsNotAChangeAndSwitchingPostsOnce {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"Light" theme:@"light theme"];
    [manager addThemeIdentifier:@"Dark" theme:@"dark theme"];
    __block NSInteger posts = 0;
    id observer = [[NSNotificationCenter defaultCenter] addObserverForName:CYLThemeDidChangeNotification object:manager queue:nil usingBlock:^(NSNotification *note) {
        posts++;
    }];
    manager.currentThemeIdentifier = @"Light";
    XCTAssertEqual(posts, 0, @"the first theme is not a change");
    XCTAssertEqualObjects(manager.currentTheme, @"light theme");

    manager.currentThemeIdentifier = @"Dark";
    XCTAssertEqual(posts, 1);
    XCTAssertEqualObjects(manager.currentTheme, @"dark theme");

    manager.currentThemeIdentifier = @"Dark";
    XCTAssertEqual(posts, 1, @"the same theme again is not a change");
    [[NSNotificationCenter defaultCenter] removeObserver:observer];
}

- (void)testSettingCurrentThemeSetsItsIdentifier {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"A" theme:@"theme A"];
    [manager addThemeIdentifier:@"B" theme:@"theme B"];
    manager.currentTheme = @"theme B";
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"B");
}

- (void)testUnregisteredIdentifierIsIgnoredWithoutGenerator {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"A" theme:@"theme A"];
    manager.currentThemeIdentifier = @"A";
    manager.currentThemeIdentifier = @"Missing";
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"A");
}

- (void)testGeneratorCreatesAndRegistersTheme {
    CYLThemeManager *manager = [self newManager];
    manager.themeGenerator = ^__kindof NSObject *(__kindof NSObject<NSCopying> *identifier) {
        return [NSString stringWithFormat:@"generated %@", identifier];
    };
    manager.currentThemeIdentifier = @"X";
    XCTAssertEqualObjects(manager.currentTheme, @"generated X");
    XCTAssertEqualObjects(manager.themeIdentifiers, @[ @"X" ]);
}

- (void)testDuplicatesAreIgnoredAndRemovingRemovesThePair {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"A" theme:@"theme A"];
    [manager addThemeIdentifier:@"A" theme:@"another theme"];
    [manager addThemeIdentifier:@"B" theme:@"theme B"];
    XCTAssertEqual(manager.themes.count, 2u);

    [manager removeThemeIdentifier:@"A"];
    XCTAssertEqualObjects(manager.themeIdentifiers, @[ @"B" ]);
    XCTAssertEqualObjects(manager.themes, @[ @"theme B" ]);
    XCTAssertEqualObjects([manager identifierForTheme:@"theme B"], @"B");

    [manager removeTheme:@"theme B"];
    XCTAssertNil(manager.themeIdentifiers);
    XCTAssertNil(manager.themes);
}

- (void)testThemeColorFollowsTheTheme {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"Red" theme:UIColor.redColor];
    [manager addThemeIdentifier:@"Blue" theme:UIColor.blueColor];
    manager.currentThemeIdentifier = @"Red";
    UIColor *color = [UIColor cyl_colorWithName:@"accent" themeManagerName:manager.name provider:^UIColor *(CYLThemeManager *themeManager, id identifier, UIColor *theme) {
        return theme;
    }];
    XCTAssertTrue(color.cyl_isThemeColor);
    XCTAssertEqualObjects(color.cyl_themeColorName, @"accent");
    XCTAssertEqualObjects(color.cyl_rawColor, UIColor.redColor);

    manager.currentThemeIdentifier = @"Blue";
    XCTAssertEqualObjects(color.cyl_rawColor, UIColor.blueColor);
    XCTAssertFalse(UIColor.redColor.cyl_isThemeColor);
    XCTAssertEqualObjects(UIColor.redColor.cyl_rawColor, UIColor.redColor);
}

- (void)testRegisteredViewPropertyGetsTheNewThemeColor {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"Red" theme:UIColor.redColor];
    [manager addThemeIdentifier:@"Blue" theme:UIColor.blueColor];
    manager.currentThemeIdentifier = @"Red";
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
    view.backgroundColor = [UIColor cyl_colorWithThemeManagerName:manager.name provider:^UIColor *(CYLThemeManager *themeManager, id identifier, UIColor *theme) {
        return theme;
    }];
    [view cyl_registerThemeColorProperties:@[ @"backgroundColor" ]];
    __block BOOL blockRan = NO;
    view.cyl_themeDidChangeBlock = ^{
        blockRan = YES;
    };

    manager.currentThemeIdentifier = @"Blue";
    // [EN] The view is in no window: tell it as the manager tells the views of a window.
    // [CN] 该视图不在 window 上：像管理器通知 window 中的视图那样通知它。
    [view cyl_themeDidChangeByManager:manager identifier:manager.currentThemeIdentifier theme:manager.currentTheme];
    XCTAssertTrue(blockRan);
    XCTAssertEqualObjects(view.backgroundColor.cyl_rawColor, UIColor.blueColor);
}

- (void)testTabBarThemeAppliesAndRestoresTheAppearance {
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController loadViewIfNeeded];
    UIColor *originalColor = tabBarController.tabBar.standardAppearance.backgroundColor;

    CYLTestTabBarTheme *theme = [CYLTestTabBarTheme new];
    theme.barColor = UIColor.systemPinkColor;
    [tabBarController cyl_applyTabBarTheme:theme];
    XCTAssertEqualObjects(tabBarController.tabBar.standardAppearance.backgroundColor, UIColor.systemPinkColor);

    [tabBarController cyl_applyTabBarTheme:nil];
    XCTAssertEqualObjects(tabBarController.tabBar.standardAppearance.backgroundColor, originalColor, @"nil gives back the app's own look");
}

#pragma mark - Theme images, effects, layer colors

/// [EN] A square image of `side` points. [CN] 边长为 `side` 点的正方形图片。
static UIImage *CYLTestImage(CGFloat side, UIColor *color) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side)];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        UIRectFill(CGRectMake(0, 0, side, side));
    }];
}

/// [EN] A manager with a small image theme "A" (10 pt) and a large one "B" (20 pt), on "A". [CN] 有小图主题“A”（10 pt）与大图主题“B”（20 pt）的管理器，当前为“A”。
- (CYLThemeManager *)newImageManager {
    CYLThemeManager *manager = [self newManager];
    [manager addThemeIdentifier:@"A" theme:CYLTestImage(10, UIColor.redColor)];
    [manager addThemeIdentifier:@"B" theme:CYLTestImage(20, UIColor.blueColor)];
    manager.currentThemeIdentifier = @"A";
    return manager;
}

- (UIImage *)themeImageOfManager:(CYLThemeManager *)manager {
    return [UIImage cyl_imageWithThemeManagerName:manager.name provider:^UIImage *(CYLThemeManager *themeManager, id identifier, UIImage *theme) {
        return theme;
    }];
}

- (void)testViewOfAViewControllerNotInAWindowGetsTheNewTheme {
    CYLThemeManager *manager = [self newImageManager];
    UIViewController *viewController = [[UIViewController alloc] init];
    UIImageView *imageView = [[UIImageView alloc] initWithImage:[self themeImageOfManager:manager]];
    [viewController.view addSubview:imageView];
    XCTAssertNil(viewController.view.window);

    manager.currentThemeIdentifier = @"B";
    [viewController cyl_themeDidChangeByManager:manager identifier:manager.currentThemeIdentifier theme:manager.currentTheme];
    XCTAssertEqual(imageView.image.size.width, 20.0, @"the walk reaches a view controller's view that is not in a window");
}

/// [EN] A tab bar theme with an icon and a title for each tab. [CN] 每个 Tab 都有图标与标题的 TabBar 主题。
- (void)testTabBarThemeIconsDoNotTouchTabBarItemImagesAndTitlesStillChange {
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController loadViewIfNeeded];
    UIViewController *first = tabBarController.viewControllers.firstObject;
    // [EN] A tab without an image of its own gets a placeholder image from the library. [CN] 没有图片的 Tab 会得到本库设置的占位图。
    UIImage *imageBefore = first.tabBarItem.image;
    CYLTestItemsTabBarTheme *theme = [CYLTestItemsTabBarTheme new];
    [tabBarController cyl_applyTabBarTheme:theme];
    XCTAssertEqualObjects(first.tabBarItem.title, @"★ A");
    XCTAssertEqual(first.tabBarItem.image, imageBefore, @"theme icons are views in place of the icon; the item keeps the app's image");
    XCTAssertNil(tabBarController.tabBarItemsAttributes.firstObject[CYLTabBarItemImage]);

    [tabBarController cyl_applyTabBarTheme:nil];
    XCTAssertEqualObjects(first.tabBarItem.title, @"A", @"nil gives back the app's own titles");
}

/// [EN] A skin and its restore: following navigation titles change with the tabs, every changed tab posts
///      `CYLTabBarItemDidChangeNotification`, and the tab bar posts `CYLTabBarControllerThemeDidApplyNotification` once.
/// [CN] 换肤与恢复：跟随的导航栏标题随 Tab 变化，每个变化的 Tab 发送 `CYLTabBarItemDidChangeNotification`，TabBar 发送一次
///      `CYLTabBarControllerThemeDidApplyNotification`。
- (void)testSkinUpdatesFollowingNavigationTitlesAndPostsNotifications {
    UIViewController *page = [UIViewController new];
    CYL_NAVIGATION_TITLE_FOLLOWS_TAB_BAR_ITEM(page);
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:page];
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ navigation, [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                                                    @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ]];
    [tabBarController loadViewIfNeeded];
    XCTAssertEqualObjects(page.navigationItem.title, @"A");
    NSMutableArray<NSNotification *> *itemNotes = [NSMutableArray array];
    NSMutableArray<NSNotification *> *skinNotes = [NSMutableArray array];
    NSMutableArray<NSNotification *> *iconNotes = [NSMutableArray array];
    id iconObserver = [[NSNotificationCenter defaultCenter] addObserverForName:CYLTabBarItemIconDidChangeNotification object:page queue:nil usingBlock:^(NSNotification *note) {
        [iconNotes addObject:note];
    }];
    id itemObserver = [[NSNotificationCenter defaultCenter] addObserverForName:CYLTabBarItemDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        [itemNotes addObject:note];
    }];
    id skinObserver = [[NSNotificationCenter defaultCenter] addObserverForName:CYLTabBarControllerThemeDidApplyNotification object:tabBarController queue:nil usingBlock:^(NSNotification *note) {
        [skinNotes addObject:note];
    }];
    CYLTestItemsTabBarTheme *theme = [CYLTestItemsTabBarTheme new];
    [tabBarController cyl_applyTabBarTheme:theme];
    XCTAssertEqualObjects(page.navigationItem.title, @"★ A", @"a skin's title reaches the following navigation bar");
    NSNotification *pageNote = nil;
    for (NSNotification *note in itemNotes) {
        if (note.object == page) { pageNote = note; }
    }
    XCTAssertNotNil(pageNote);
    XCTAssertEqualObjects(pageNote.userInfo[CYLTabBarItemChangedAttributesKey][CYLTabBarItemTitle], @"★ A");
    XCTAssertEqualObjects(pageNote.userInfo[CYLTabBarItemIndexKey], @0);
    XCTAssertEqual(skinNotes.count, 1u);
    XCTAssertEqual(skinNotes.firstObject.userInfo[CYLTabBarThemeKey], theme);
    XCTAssertEqualObjects(skinNotes.firstObject.userInfo[CYLTabBarItemIndexesKey], [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 2)],
                          @"a skin changes every tab by default");
    XCTAssertEqualObjects(skinNotes.firstObject.userInfo[CYLTabBarItemIdentifiersKey], (@[ @"a", @"b" ]));
    XCTAssertEqualObjects(pageNote.userInfo[CYLTabBarItemIdentifier], @"a");
    XCTAssertGreaterThan(iconNotes.count, 0u, @"the skin's icon (a view in place of the icon) posts the icon notification");
    XCTAssertEqualObjects(iconNotes.firstObject.userInfo[CYLTabBarItemIndexKey], @0);

    [tabBarController cyl_applyTabBarTheme:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:itemObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:skinObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:iconObserver];
    XCTAssertEqualObjects(page.navigationItem.title, @"A", @"restoring gives the navigation bar the app's title back");
    XCTAssertEqual(skinNotes.count, 2u);
    XCTAssertNil(skinNotes.lastObject.userInfo[CYLTabBarThemeKey], @"no theme when restoring");
}

#pragma mark - The restore model, applying the current theme, persistence

- (CYLTabBarController *)newTabBarControllerWithTitles {
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController loadViewIfNeeded];
    return tabBarController;
}

- (void)testRestoreRemovesAKeyTheAppDidNotHave {
    CYLTabBarController *tabBarController = [self newTabBarControllerWithTitles];
    CYLTestKeysTabBarTheme *theme = [CYLTestKeysTabBarTheme new];
    theme.attributes = @[ @{ CYLTabBarItemTitle : @"T", CYLTabBarItemTitleColor : UIColor.systemPinkColor }, @{} ];
    [tabBarController cyl_applyTabBarTheme:theme];
    XCTAssertEqualObjects([tabBarController tabBarItemAttributesAtIndex:0][CYLTabBarItemTitleColor], UIColor.systemPinkColor);

    [tabBarController cyl_applyTabBarTheme:nil];
    NSDictionary *attributes = [tabBarController tabBarItemAttributesAtIndex:0];
    XCTAssertEqualObjects(attributes[CYLTabBarItemTitle], @"A");
    XCTAssertNil(attributes[CYLTabBarItemTitleColor], @"a key the theme added and the app did not have is removed");
}

- (void)testRestoreKeepsATitleTheAppChangedMeanwhile {
    CYLTabBarController *tabBarController = [self newTabBarControllerWithTitles];
    CYLTestKeysTabBarTheme *theme = [CYLTestKeysTabBarTheme new];
    theme.attributes = @[ @{ CYLTabBarItemTitle : @"T" }, @{ CYLTabBarItemTitle : @"U" } ];
    [tabBarController cyl_applyTabBarTheme:theme];
    [tabBarController updateTabBarItemAtIndex:0 attributes:@{ CYLTabBarItemTitle : @"Mine" }];

    [tabBarController cyl_applyTabBarTheme:nil];
    XCTAssertEqualObjects([tabBarController tabBarItemAttributesAtIndex:0][CYLTabBarItemTitle], @"Mine", @"the app's change is kept");
    XCTAssertEqualObjects([tabBarController tabBarItemAttributesAtIndex:1][CYLTabBarItemTitle], @"B", @"the untouched tab gets its own title back");
}

- (void)testOneTimeLayoutBlockRunsAgainAfterATheme {
    CYLTabBarController *tabBarController = [self newTabBarControllerWithTitles];
    __block NSInteger runs = 0;
    [tabBarController setViewDidLayoutSubViewsBlockInvokeOnce:YES block:^(CYLTabBarController *controller) {
        runs++;
    }];
    [tabBarController viewDidLayoutSubviews];
    [tabBarController viewDidLayoutSubviews];
    XCTAssertEqual(runs, 1, @"once per setup");

    CYLTestKeysTabBarTheme *theme = [CYLTestKeysTabBarTheme new];
    theme.attributes = @[ @{ CYLTabBarItemTitle : @"T" }, @{} ];
    [tabBarController cyl_applyTabBarTheme:theme];
    [tabBarController viewDidLayoutSubviews];
    [tabBarController viewDidLayoutSubviews];
    XCTAssertEqual(runs, 2, @"a theme lets it run once more (covers and badges are added again)");

    [tabBarController reloadTabBarItemsWithAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController viewDidLayoutSubviews];
    XCTAssertEqual(runs, 3, @"reloading the tabs too");
}

- (void)testSymbolThemeImagesAreMarkedNewObjects {
    CYLThemeManager *manager = [self newManager];
    UIImage *symbol = [UIImage systemImageNamed:@"star.fill"];
    [manager addThemeIdentifier:@"S" theme:symbol];
    manager.currentThemeIdentifier = @"S";
    UIImage *first = [self themeImageOfManager:manager];
    UIImage *second = [self themeImageOfManager:manager];
    XCTAssertTrue(first.cyl_isThemeImage);
    XCTAssertTrue(second.cyl_isThemeImage);
    XCTAssertNotEqual(first, second);
    XCTAssertFalse(symbol.cyl_isThemeImage, @"the provider's symbol is not marked");
    NSLog(@"[CYLThemeTests] a symbol theme image is a symbol: %d", first.isSymbolImage);
}

- (void)testApplyCurrentThemeRefreshesAViewNothingWalked {
    CYLThemeManager *manager = [self newImageManager];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 20, 20)];
    UIImageView *imageView = [[UIImageView alloc] initWithImage:[self themeImageOfManager:manager]];
    [container addSubview:imageView];
    manager.currentThemeIdentifier = @"B";
    XCTAssertEqual(imageView.image.size.width, 10.0, @"nothing walked the view yet");
    [container cyl_applyCurrentTheme];
    XCTAssertEqual(imageView.image.size.width, 20.0);
}

- (void)testPersistsCurrentThemeIdentifier {
    NSString *name = [NSUUID UUID].UUIDString;
    NSString *key = [NSString stringWithFormat:@"CYLThemeManager.%@.currentThemeIdentifier", name];
    [[NSUserDefaults standardUserDefaults] setObject:@"B" forKey:key];
    CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:name];
    [manager addThemeIdentifier:@"A" theme:@"theme A"];
    [manager addThemeIdentifier:@"B" theme:@"theme B"];
    manager.persistsCurrentThemeIdentifier = YES;
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"B", @"the saved theme is current again");

    manager.currentThemeIdentifier = @"A";
    XCTAssertEqualObjects([[NSUserDefaults standardUserDefaults] objectForKey:key], @"A", @"every change is saved");
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:key];
}

#pragma mark - Skins in a configuration file 配置文件中的皮肤

/// [EN] Two tabs from code, with skin names in their values. [CN] 两个代码传入的 Tab，值中带有皮肤名称。
- (NSDictionary *)skinnedConfigurationWithManagerName:(NSString *)name themes:(id)themes {
    return @{
        CYLTabBarControllerViewControllers : @[ [[UIViewController alloc] init], [[UIViewController alloc] init] ],
        CYLTabBarControllerThemeManagerName : name,
        CYLTabBarControllerThemes : themes,
        CYLTabBarControllerThemeIdentifier : @"light",
        CYLTabBarControllerTabBarItemsAttributes : @[
            @{ CYLTabBarItemTitle : @"@homeTitle", CYLTabBarItemIdentifier : @"home", CYLTabBarItemTitleColor : @"@accent" },
            @{ CYLTabBarItemTitle : @"@@me", CYLTabBarItemIdentifier : @"me" },
        ],
    };
}

- (NSDictionary *)itemWithIdentifier:(NSString *)identifier ofTabBarController:(CYLTabBarController *)tabBarController {
    for (NSDictionary *item in tabBarController.tabBarItemsAttributes) {
        if ([item[CYLTabBarItemIdentifier] isEqual:identifier]) {
            return item;
        }
    }
    return nil;
}

- (void)testSkinsOfAConfigurationResolveNamedValuesAndRegisterWithTheManager {
    NSString *name = [NSUUID UUID].UUIDString;
    NSDictionary *themes = @{
        @"light" : @{ @"homeTitle" : @"Home", @"accent" : @"#FF0000", CYLTabBarBackgroundColor : @"#FFFFFF" },
        @"dark" : @{ @"homeTitle" : @"Home (dark)", CYLTabBarBackgroundColor : @"#000000" },
    };
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:[self skinnedConfigurationWithManagerName:name themes:themes]];
    CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:name];
    XCTAssertEqual(tabBarController.cyl_themeManager, manager);
    XCTAssertEqualObjects([manager.themeIdentifiers sortedArrayUsingSelector:@selector(compare:)], (@[ @"dark", @"light" ]));
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"light", @"the first skin");

    NSDictionary *home = [self itemWithIdentifier:@"home" ofTabBarController:tabBarController];
    XCTAssertEqualObjects(home[CYLTabBarItemTitle], @"Home");
    XCTAssertTrue([home[CYLTabBarItemTitleColor] isKindOfClass:[UIColor class]], @"a named value goes through the same conversion");
    XCTAssertEqualObjects([self itemWithIdentifier:@"me" ofTabBarController:tabBarController][CYLTabBarItemTitle], @"@me", @"\"@@\" is a literal \"@\"");

    CYLTabBarConfigurationTheme *dark = (CYLTabBarConfigurationTheme *)[manager themeForIdentifier:@"dark"];
    XCTAssertTrue([dark isKindOfClass:[CYLTabBarConfigurationTheme class]]);
    XCTAssertEqualObjects([dark valueForName:@"accent"], @"#FF0000", @"a name the skin does not give comes from the base skin");
    NSArray<NSDictionary *> *darkItems = [dark cyl_tabBarItemsAttributesForTabBarController:tabBarController];
    XCTAssertEqual(darkItems.count, 2u);
    XCTAssertEqualObjects(darkItems.firstObject[CYLTabBarItemTitle], @"Home (dark)");
    XCTAssertEqualObjects(darkItems.lastObject, @{}, @"a tab without names stays as it is");
    UITabBarAppearance *appearance = [dark cyl_tabBarAppearanceForTabBarController:tabBarController];
    CGFloat red = 1, green = 1, blue = 1;
    XCTAssertTrue([appearance.backgroundColor getRed:&red green:&green blue:&blue alpha:NULL]);
    XCTAssertEqualWithAccuracy(red + green + blue, 0, 0.01, @"the dark skin's bar color");
    XCTAssertNotNil([CYLTabBarConfigurationTheme colorNamed:@"accent" themeManagerName:name]);
}

- (void)testSkinsAcceptTheListFormAndKeepASkinChosenBefore {
    NSString *name = [NSUUID UUID].UUIDString;
    CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:name];
    [manager addThemeIdentifier:@"mine" theme:@"the app's own theme"];
    manager.currentThemeIdentifier = @"mine";
    // [EN] The Protobuf form: a list of skins, the values as map entries. [CN] Protobuf 形式：皮肤列表，值为 map 条目。
    NSArray *themes = @[ @{ CYLTabBarThemeIdentifier : @"light", CYLTabBarThemeValues : @[ @{ @"key" : @"homeTitle", @"value" : @"Home" } ] } ];
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:[self skinnedConfigurationWithManagerName:name themes:themes]];
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"mine", @"a skin chosen before stays");
    NSDictionary *home = [self itemWithIdentifier:@"home" ofTabBarController:tabBarController];
    XCTAssertEqualObjects(home[CYLTabBarItemTitle], @"Home");
    XCTAssertNil(home[CYLTabBarItemTitleColor], @"a name no skin gives leaves the key out");
    XCTAssertTrue([[manager themeForIdentifier:@"light"] isKindOfClass:[CYLTabBarConfigurationTheme class]]);
}

/// [EN] As the shared configuration file: only the dark skin sets the bar background, so the light skin gives back the app's own bar. Dark, light,
///      dark, light, in the default and FlatDesign styles. The skin is picked by the core's `identifierForTrait` and delivered by hand: this target
///      has no host app, so UIKit delivering a system appearance change is not covered here.
/// [CN] 与共享配置文件相同：只有深色皮肤设置 TabBar 背景色，因此浅色皮肤要恢复 App 自己的 TabBar。默认样式与扁平样式下依次切换深、浅、深、浅。
///      皮肤由核心设置的 `identifierForTrait` 选出，并手动下发：本测试目标没有宿主 App，因此不覆盖 UIKit 下发系统外观变化这一环节。
- (void)testAConfigurationsDarkSkinIsUndoneByItsLightSkin {
    UIColor *darkBar = [UIColor colorWithRed:28.0 / 255 green:28.0 / 255 blue:30.0 / 255 alpha:1];
    for (NSString *style in @[ @"default", @"flatDesign" ]) {
        NSString *name = [NSUUID UUID].UUIDString;
        NSDictionary *themes = @{
            @"light" : @{ @"homeTitle" : @"Home", @"accent" : @"#FF0000" },
            @"dark" : @{ CYLTabBarBackgroundColor : @"#1C1C1E" },
        };
        NSMutableDictionary *configuration = [[self skinnedConfigurationWithManagerName:name themes:themes] mutableCopy];
        configuration[CYLTabBarControllerStyleType] = style;
        configuration[CYLTabBarControllerContext] = name;
        configuration[CYLTabBarControllerDarkThemeIdentifier] = @"dark";
        CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:configuration];
        UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
        window.rootViewController = tabBarController;
        window.hidden = NO;
        [tabBarController.view layoutIfNeeded];

        CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:name];
        XCTAssertTrue(manager.respondsSystemStyleAutomatically, @"%@: a dark skin makes the bar follow the system", style);
        if (!manager.identifierForTrait) {
            XCTFail(@"%@: the core set no identifierForTrait", style);
            return;
        }
        UIView *flatBar = [self flatDesignBarIn:tabBarController.view];
        BOOL isFlat = [style isEqualToString:@"flatDesign"];
        XCTAssertEqual(flatBar != nil, isFlat, @"%@: the FlatDesign bar is there in its style only", style);
        XCTAssertEqualObjects(manager.currentThemeIdentifier, @"light", @"%@: starts on the light skin", style);

        UIColor *originalStandard = tabBarController.tabBar.standardAppearance.backgroundColor;
        UIColor *originalScrollEdge = tabBarController.tabBar.scrollEdgeAppearance.backgroundColor;
        UIColor *originalFlat = ((UITabBarAppearance *)[flatBar valueForKey:@"standardAppearance"]).backgroundColor;

        NSArray<NSNumber *> *steps = @[ @(UIUserInterfaceStyleDark), @(UIUserInterfaceStyleLight), @(UIUserInterfaceStyleDark), @(UIUserInterfaceStyleLight) ];
        [steps enumerateObjectsUsingBlock:^(NSNumber *step, NSUInteger index, BOOL *stop) {
            BOOL dark = step.integerValue == UIUserInterfaceStyleDark;
            NSString *where = [NSString stringWithFormat:@"%@, step %lu (%@)", style, (unsigned long)index + 1, dark ? @"dark" : @"light"];
            UITraitCollection *trait = [UITraitCollection traitCollectionWithUserInterfaceStyle:step.integerValue];
            id<NSObject, NSCopying> identifier = manager.identifierForTrait(trait);
            XCTAssertEqualObjects(identifier, dark ? @"dark" : @"light", @"%@: the skin for the trait", where);
            manager.currentThemeIdentifier = identifier;
            [tabBarController cyl_themeDidChangeByManager:manager identifier:identifier theme:manager.currentTheme];
            [tabBarController.view layoutIfNeeded];

            UIColor *standard = tabBarController.tabBar.standardAppearance.backgroundColor;
            UIColor *scrollEdge = tabBarController.tabBar.scrollEdgeAppearance.backgroundColor;
            UIColor *flat = ((UITabBarAppearance *)[flatBar valueForKey:@"standardAppearance"]).backgroundColor;
            if (dark) {
                [self assertColor:standard isColor:darkBar message:[where stringByAppendingString:@": standard"]];
                [self assertColor:scrollEdge isColor:darkBar message:[where stringByAppendingString:@": scroll edge"]];
                if (isFlat) {
                    [self assertColor:flat isColor:darkBar message:[where stringByAppendingString:@": FlatDesign bar"]];
                }
            } else {
                XCTAssertEqualObjects(standard, originalStandard, @"%@: standard is the app's own again", where);
                XCTAssertEqualObjects(scrollEdge, originalScrollEdge, @"%@: scroll edge is the app's own again", where);
                XCTAssertEqualObjects(flat, originalFlat, @"%@: the FlatDesign bar is the app's own again", where);
            }
        }];
        window.hidden = YES;
        window.rootViewController = nil;
    }
}

/// [EN] A dark skin while the system is light: the tab bar's views take the dark style, so the light / dark pairs in them show their dark
///      half; the controller stays light (follow-system reads its traits); the next skin gives back what the views had, the app's own
///      override included. The configuration's dark skin is dark by default, `CYLTabBarUserInterfaceStyle` overrides that.
/// [CN] 系统为浅色时使用深色皮肤：TabBar 的视图采用深色风格，其中的浅色 / 深色图片对显示深色一半；控制器保持浅色（跟随系统读取它的特征）；
///      切换到下一个皮肤时恢复各视图原有的风格（包括 App 自己的设置）。配置中的深色皮肤默认为深色，`CYLTabBarUserInterfaceStyle` 可改变默认值。
- (void)testADarkSkinShowsTheTabBarAsDarkModeWhileTheSystemIsLight {
    UIImage *lightIcon = CYLTestImage(25, UIColor.redColor);
    UIImage *darkIcon = CYLTestImage(25, UIColor.blueColor);
    UIImage *pair = [UIImage cyl_imageWithImageInfo:lightIcon darkImageInfo:darkIcon];
    UITraitCollection *darkTraits = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
    for (NSString *style in @[ @"default", @"flatDesign" ]) {
        for (NSString *darkSkinValue in @[ @"", @"light" ]) {
            for (NSNumber *appsOwn in @[ @(UIUserInterfaceStyleUnspecified), @(UIUserInterfaceStyleLight) ]) {
                NSString *where = [NSString stringWithFormat:@"%@, dark skin value \"%@\", app's own %@", style, darkSkinValue, appsOwn];
                BOOL expectsDark = darkSkinValue.length == 0;
                NSString *name = [NSUUID UUID].UUIDString;
                NSDictionary *dark = expectsDark ? @{ CYLTabBarBackgroundColor : @"#1C1C1E" }
                                                 : @{ CYLTabBarBackgroundColor : @"#1C1C1E", CYLTabBarUserInterfaceStyle : darkSkinValue };
                NSMutableDictionary *configuration = [[self skinnedConfigurationWithManagerName:name
                                                                                        themes:@{ @"light" : @{ @"homeTitle" : @"Home" }, @"dark" : dark }] mutableCopy];
                configuration[CYLTabBarControllerStyleType] = style;
                configuration[CYLTabBarControllerContext] = name;
                configuration[CYLTabBarControllerDarkThemeIdentifier] = @"dark";
                configuration[CYLTabBarControllerTabBarItemsAttributes] = @[
                    @{ CYLTabBarItemTitle : @"A", CYLTabBarItemImage : pair, CYLTabBarItemSelectedImage : pair },
                    @{ CYLTabBarItemTitle : @"B", CYLTabBarItemImage : pair, CYLTabBarItemSelectedImage : pair },
                ];
                CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:configuration];
                UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
                window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
                window.rootViewController = tabBarController;
                window.hidden = NO;
                [tabBarController.view layoutIfNeeded];
                tabBarController.tabBar.overrideUserInterfaceStyle = appsOwn.integerValue;
                CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:name];
                UIView *flatBar = [self flatDesignBarIn:tabBarController.view];
                XCTAssertEqual(flatBar != nil, [style isEqualToString:@"flatDesign"], @"%@: the FlatDesign bar is there in its style only", where);
                UIUserInterfaceStyle flatBefore = flatBar.overrideUserInterfaceStyle;

                for (NSString *skin in @[ @"dark", @"light", @"dark", @"light" ]) {
                    manager.currentThemeIdentifier = skin;
                    [tabBarController cyl_themeDidChangeByManager:manager identifier:skin theme:manager.currentTheme];
                    [tabBarController.view setNeedsLayout];
                    [tabBarController.view layoutIfNeeded];
                    BOOL isDarkSkin = [skin isEqualToString:@"dark"];
                    // [EN] On Liquid Glass the system picks the glass's look and its content's, so no skin sets a style there.
                    // [CN] 液态玻璃下玻璃及其内容的外观由系统决定，因此皮肤在此不设置风格。
                    BOOL isGlass = CYLConstants.isLiquidGlassActive && ![style isEqualToString:@"flatDesign"];
                    BOOL dimmed = expectsDark && isDarkSkin && !isGlass;
                    UIUserInterfaceStyle shown = dimmed ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
                    // [EN] A skin with a style of its own sets it; the others give back what the app had. [CN] 带风格的皮肤设置该风格；其他皮肤恢复 App 原有的值。
                    UIUserInterfaceStyle expectedOverride = isDarkSkin && !isGlass ? shown : (UIUserInterfaceStyle)appsOwn.integerValue;
                    XCTAssertEqual(tabBarController.traitCollection.userInterfaceStyle, UIUserInterfaceStyleLight, @"%@, %@: the controller stays light", where, skin);
                    XCTAssertEqual(tabBarController.tabBar.overrideUserInterfaceStyle, expectedOverride,
                                   @"%@, %@: the tab bar's override", where, skin);
                    UIView *bar = flatBar ?: tabBarController.tabBar;
                    XCTAssertEqual(bar.traitCollection.userInterfaceStyle, shown, @"%@, %@: the bar shown", where, skin);
                    if (flatBar && !isDarkSkin) {
                        XCTAssertEqual(flatBar.overrideUserInterfaceStyle, flatBefore, @"%@, %@: the FlatDesign bar's own override", where, skin);
                    }
                    NSArray<UIImageView *> *iconViews = [self imageViewsShowingAssetOf:pair in:bar];
                    XCTAssertGreaterThan(iconViews.count, 0u, @"%@, %@: a view shows the pair", where, skin);
                    for (UIImageView *iconView in iconViews) {
                        XCTAssertEqual(iconView.traitCollection.userInterfaceStyle, shown, @"%@, %@: the icon view's style", where, skin);
                    }
                }
                window.hidden = YES;
                window.rootViewController = nil;
            }
        }
    }
    XCTAssertNotNil([pair.imageAsset imageWithTraitCollection:darkTraits]);
}

/// [EN] The dark theme is dark by default; a skin named as both themes is not, unless its own value says "dark".
/// [CN] 深色主题默认为深色；同时被指定为两种主题的皮肤则不是，除非它自己的值为 "dark"。
- (void)testASkinNamedAsBothThemesIsDarkOnlyWhenItSaysSo {
    for (NSDictionary *theCase in @[
             @{ @"base" : @"light", @"values" : @{}, @"dark" : @(UIUserInterfaceStyleDark) },
             @{ @"base" : @"dark", @"values" : @{}, @"dark" : @(UIUserInterfaceStyleUnspecified) },
             @{ @"base" : @"dark", @"values" : @{ CYLTabBarUserInterfaceStyle : @"dark" }, @"dark" : @(UIUserInterfaceStyleDark) },
             @{ @"base" : @"", @"values" : @{}, @"dark" : @(UIUserInterfaceStyleDark) },
         ]) {
        NSString *name = [NSUUID UUID].UUIDString;
        NSMutableDictionary *configuration = [[self skinnedConfigurationWithManagerName:name
                                                                                themes:@{ @"light" : @{ @"homeTitle" : @"Home" }, @"dark" : theCase[@"values"] }] mutableCopy];
        configuration[CYLTabBarControllerContext] = name;
        configuration[CYLTabBarControllerThemeIdentifier] = [theCase[@"base"] length] ? theCase[@"base"] : nil;
        configuration[CYLTabBarControllerDarkThemeIdentifier] = @"dark";
        CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:configuration];
        id<CYLTabBarTheme> theme = (id<CYLTabBarTheme>)[[CYLThemeManagerCenter themeManagerWithName:name] themeForIdentifier:@"dark"];
        XCTAssertEqual([theme cyl_userInterfaceStyleForTabBarController:tabBarController], (UIUserInterfaceStyle)[theCase[@"dark"] integerValue], @"%@", theCase);
    }
}

/// [EN] The image views under `view` whose image comes from the asset of `image`. [CN] `view` 之下图片来自 `image` 的 asset 的图片视图。
- (NSArray<UIImageView *> *)imageViewsShowingAssetOf:(UIImage *)image in:(UIView *)view {
    NSMutableArray<UIImageView *> *found = [NSMutableArray array];
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:view];
    while (queue.count > 0) {
        UIView *next = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([next isKindOfClass:UIImageView.class] && ((UIImageView *)next).image.imageAsset == image.imageAsset) {
            [found addObject:(UIImageView *)next];
        }
        [queue addObjectsFromArray:next.subviews];
    }
    return found;
}

- (UIView *)flatDesignBarIn:(UIView *)root {
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:root];
    while (queue.count > 0) {
        UIView *view = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([NSStringFromClass(view.class) hasSuffix:@"CYLFlatDesignTabBar"]) {
            return view;
        }
        [queue addObjectsFromArray:view.subviews];
    }
    return nil;
}

- (void)assertColor:(UIColor *)color isColor:(UIColor *)expected message:(NSString *)message {
    CGFloat red = -1, green = -1, blue = -1, expectedRed = 0, expectedGreen = 0, expectedBlue = 0;
    XCTAssertTrue([color getRed:&red green:&green blue:&blue alpha:NULL], @"%@: has a color (%@)", message, color);
    [expected getRed:&expectedRed green:&expectedGreen blue:&expectedBlue alpha:NULL];
    XCTAssertEqualWithAccuracy(red, expectedRed, 0.005, @"%@: red", message);
    XCTAssertEqualWithAccuracy(green, expectedGreen, 0.005, @"%@: green", message);
    XCTAssertEqualWithAccuracy(blue, expectedBlue, 0.005, @"%@: blue", message);
}

- (void)testWithoutSkinsAnAtSignIsPlainText {
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithConfiguration:@{
        CYLTabBarControllerViewControllers : @[ [[UIViewController alloc] init] ],
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"@homeTitle", CYLTabBarItemIdentifier : @"home" } ],
    }];
    XCTAssertEqualObjects([self itemWithIdentifier:@"home" ofTabBarController:tabBarController][CYLTabBarItemTitle], @"@homeTitle");
}

@end

/// [EN] A tab bar theme with the given attributes. [CN] 使用给定 attributes 的 TabBar 主题。
@implementation CYLTestKeysTabBarTheme

- (NSArray<NSDictionary<NSString *, id> *> *)cyl_tabBarItemsAttributesForTabBarController:(CYLTabBarController *)tabBarController {
    return self.attributes;
}

@end

@implementation CYLTestItemsTabBarTheme

- (NSArray<NSDictionary<NSString *, id> *> *)cyl_tabBarItemsAttributesForTabBarController:(CYLTabBarController *)tabBarController {
    return @[ @{ CYLTabBarItemTitle : @"★ A", CYLTabBarItemImage : CYLTestImage(24, UIColor.orangeColor) },
              @{ CYLTabBarItemTitle : @"★ B", CYLTabBarItemImage : CYLTestImage(24, UIColor.purpleColor) } ];
}

@end

#pragma mark - Theme images, effects and layer colors (QMUI gap)

/// [EN] Two 1 × 1 images that tell themselves apart by their tint. [CN] 两张以 tint 区分的 1 × 1 图片。
static UIImage *CYLTestSolidImage(UIColor *color) {
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(1, 1)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        UIRectFill(CGRectMake(0, 0, 1, 1));
    }];
}

@interface CYLThemeValueTests : XCTestCase
@property (nonatomic, strong) CYLThemeManager *manager;
@property (nonatomic, strong) UIImage *dayImage;
@property (nonatomic, strong) UIImage *nightImage;
@end

@implementation CYLThemeValueTests

- (void)setUp {
    [super setUp];
    self.manager = [CYLThemeManagerCenter themeManagerWithName:@"CYLThemeValueTests"];
    for (NSObject<NSCopying> *identifier in [self.manager.themeIdentifiers copy]) {
        [self.manager removeThemeIdentifier:identifier];
    }
    [self.manager addThemeIdentifier:@"day" theme:@"day"];
    [self.manager addThemeIdentifier:@"night" theme:@"night"];
    self.manager.currentThemeIdentifier = @"day";
    self.dayImage = CYLTestSolidImage(UIColor.whiteColor);
    self.nightImage = CYLTestSolidImage(UIColor.blackColor);
}

- (UIImage *)themeImage {
    __weak typeof(self) weakSelf = self;
    return [UIImage cyl_imageWithThemeManagerName:@"CYLThemeValueTests" provider:^UIImage *(CYLThemeManager *manager, NSObject<NSCopying> *identifier, NSObject *theme) {
        return [identifier isEqual:@"night"] ? weakSelf.nightImage : weakSelf.dayImage;
    }];
}

- (UIVisualEffect *)themeEffect {
    return [UIVisualEffect cyl_effectWithThemeManagerName:@"CYLThemeValueTests" provider:^UIVisualEffect *(CYLThemeManager *manager, NSObject<NSCopying> *identifier, NSObject *theme) {
        return [UIBlurEffect effectWithStyle:[identifier isEqual:@"night"] ? UIBlurEffectStyleDark : UIBlurEffectStyleLight];
    }];
}

- (UIColor *)themeColor {
    return [UIColor cyl_colorWithThemeManagerName:@"CYLThemeValueTests" provider:^UIColor *(CYLThemeManager *manager, NSObject<NSCopying> *identifier, NSObject *theme) {
        return [identifier isEqual:@"night"] ? UIColor.blackColor : UIColor.whiteColor;
    }];
}

- (void)testThemeImageIsANewObjectThatKeepsTheProviderImageContent {
    UIImage *image = [self themeImage];
    XCTAssertTrue(image.cyl_isThemeImage);
    XCTAssertNotEqual(image, self.dayImage, @"the provider's (shared) image must not carry the theme info");
    XCTAssertFalse(self.dayImage.cyl_isThemeImage);
    XCTAssertEqual(image.cyl_rawImage, self.dayImage);
    XCTAssertTrue(CGSizeEqualToSize(image.size, self.dayImage.size));
    self.manager.currentThemeIdentifier = @"night";
    XCTAssertEqual(image.cyl_rawImage, self.nightImage, @"the raw image follows the current theme");
}

- (void)testImageViewAndButtonGetTheImageOfTheNewTheme {
    UIImageView *imageView = [[UIImageView alloc] init];
    imageView.image = [self themeImage];
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setImage:[self themeImage] forState:UIControlStateNormal];
    [button setBackgroundImage:[self themeImage] forState:UIControlStateSelected];
    UIImage *plainImage = CYLTestSolidImage(UIColor.redColor);
    [button setImage:plainImage forState:UIControlStateDisabled];
    UIView *container = [[UIView alloc] init];
    [container addSubview:imageView];
    [container addSubview:button];
    [container cyl_themeDidChangeByManager:self.manager identifier:@"day" theme:@"day"];
    self.manager.currentThemeIdentifier = @"night";
    // [EN] Not in a window: reached as a tracked view (found on the first change) or here by hand. [CN] 不在 window 中：作为记住的视图到达，或在此手动调用。
    [container cyl_themeDidChangeByManager:self.manager identifier:@"night" theme:@"night"];
    XCTAssertEqual(imageView.image.cyl_rawImage, self.nightImage);
    XCTAssertTrue(imageView.image.cyl_isThemeImage, @"still a theme image after the change");
    XCTAssertEqual([button imageForState:UIControlStateNormal].cyl_rawImage, self.nightImage);
    XCTAssertEqual([button backgroundImageForState:UIControlStateSelected].cyl_rawImage, self.nightImage);
    XCTAssertEqual([button imageForState:UIControlStateDisabled], plainImage, @"a plain image is left alone");
    XCTAssertEqual([button imageForState:UIControlStateHighlighted].cyl_rawImage, self.nightImage, @"a state without its own image follows normal");
}

- (void)testThemeEffectFollowsTheThemeInAnEffectView {
    UIVisualEffect *effect = [self themeEffect];
    XCTAssertTrue(effect.cyl_isThemeEffect);
    XCTAssertTrue([effect isKindOfClass:[UIBlurEffect class]], @"a real blur effect, usable anywhere a UIBlurEffect is");
    UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:effect];
    self.manager.currentThemeIdentifier = @"night";
    [effectView cyl_themeDidChangeByManager:self.manager identifier:@"night" theme:@"night"];
    XCTAssertNotEqual(effectView.effect, effect, @"a new effect object, so the view redraws");
    XCTAssertTrue(effectView.effect.cyl_isThemeEffect);
    UIBlurEffect *darkEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    XCTAssertEqualObjects([NSKeyedArchiver archivedDataWithRootObject:effectView.effect requiringSecureCoding:YES error:nil],
                          [NSKeyedArchiver archivedDataWithRootObject:darkEffect requiringSecureCoding:YES error:nil]);
}

- (void)testLayerColorFollowsTheThemeWithoutHooks {
    UIView *view = [[UIView alloc] init];
    [view.layer cyl_setThemeColor:[self themeColor] forKey:@"borderColor"];
    CAShapeLayer *shape = [CAShapeLayer layer];
    [view.layer addSublayer:shape];
    [shape cyl_setThemeColor:[self themeColor] forKey:@"fillColor"];
    XCTAssertTrue(CGColorEqualToColor(view.layer.borderColor, UIColor.whiteColor.CGColor));
    self.manager.currentThemeIdentifier = @"night";
    [view cyl_themeDidChangeByManager:self.manager identifier:@"night" theme:@"night"];
    XCTAssertTrue(CGColorEqualToColor(view.layer.borderColor, UIColor.blackColor.CGColor), @"the layer's CGColor is set again");
    XCTAssertTrue(CGColorEqualToColor(shape.fillColor, UIColor.blackColor.CGColor), @"and its own sublayers' too");
    [view.layer cyl_setThemeColor:nil forKey:@"borderColor"];
    XCTAssertNil([view.layer cyl_themeColorForKey:@"borderColor"]);
    XCTAssertEqual(view.layer.borderColor, NULL);
}

- (void)testAViewOutOfEveryWindowIsStillReachedByAThemeChange {
    UIImageView *imageView = [[UIImageView alloc] init];
    imageView.image = [self themeImage];
    [imageView cyl_registerThemeColorProperties:@[ @"tintColor" ]];
    imageView.tintColor = [self themeColor];
    // [EN] Registering tracked the view: the manager reaches it although it is in no window. [CN] 注册后视图被记住：虽不在 window 中，管理器仍能到达。
    self.manager.currentThemeIdentifier = @"night";
    XCTAssertEqual(imageView.image.cyl_rawImage, self.nightImage);
    XCTAssertEqualObjects(imageView.tintColor.cyl_rawColor, UIColor.blackColor);
}

- (void)testBarAppearanceImagesAndEffectsFollowTheTheme {
    UITabBar *tabBar = [[UITabBar alloc] init];
    UITabBarAppearance *appearance = [[UITabBarAppearance alloc] init];
    appearance.backgroundImage = [self themeImage];
    appearance.backgroundEffect = (UIBlurEffect *)[self themeEffect];
    tabBar.standardAppearance = appearance;
    self.manager.currentThemeIdentifier = @"night";
    [tabBar cyl_themeDidChangeByManager:self.manager identifier:@"night" theme:@"night"];
    XCTAssertEqual(tabBar.standardAppearance.backgroundImage.cyl_rawImage, self.nightImage);
    XCTAssertTrue(tabBar.standardAppearance.backgroundEffect.cyl_isThemeEffect);
    XCTAssertNotEqual(tabBar.standardAppearance.backgroundEffect, appearance.backgroundEffect);
}

@end

#pragma mark - Themes and the animation components (#216 + #604)

// [EN] Declared here: `UIControl+CYLTabBarItemAnimation.h` and `CYLTabBarItemAnimationService.h` are project headers of the
//      framework, not public ones; the C functions are exported and the methods are dispatched by selector.
// [CN] 在此声明：`UIControl+CYLTabBarItemAnimation.h` 与 `CYLTabBarItemAnimationService.h` 是 framework 的工程头文件，不是公开头文件；
//      C 函数已导出，方法按 selector 分发。
FOUNDATION_EXTERN NSURL *_Nullable CYLTabBarItemAnimationURLFromAttributes(NSDictionary *_Nullable attributes, NSString *_Nullable __autoreleasing *_Nullable filePath);
FOUNDATION_EXTERN id CYLTabBarItemAnimationDefaultStyleSource(void);
FOUNDATION_EXTERN void CYLTabBarItemAnimationRegisterColors(NSURL *URL, NSDictionary<NSString *, UIColor *> *_Nullable colors);

@protocol CYLThemeTestStyleSource <NSObject>
- (BOOL)hasStyleVariantForURL:(nullable NSURL *)URL;
- (nullable NSDictionary<NSString *, UIColor *> *)colorsForURL:(nullable NSURL *)URL;
@end

/// [EN] Implemented in `CYLPlusButton.m`. [CN] 在 `CYLPlusButton.m` 中实现。
@interface CYLPlusButton (CYLThemeTestsPrivate)
- (void)cyl_setBackgroundImageDidChangeHandler:(nullable void (^)(void))handler;
@end

/*!
 * FIX: issue #605
 * [EN] A GIF given by an animation key plays once when asked; given as an image, it stays an animated image that loops.
 * [CN] 通过动画 key 传入的 GIF 在要求时播放一次；作为图片传入时仍是循环播放的动图。
 */
@interface CYLGIFAnimationTests : XCTestCase
@end

/// [EN] Private: what a new tab button from UIKit takes over from the old one (#605). [CN] 私有：UIKit 新建的 Tab 按钮从旧按钮接管的内容。
@interface CYLTabBarController (CYLReplacedTabButtonTesting)
- (void)cyl_adoptTabButton:(UIControl *)tabButton forTabBarItem:(nullable UITabBarItem *)item;
@end

@implementation CYLGIFAnimationTests

/// [EN] A GIF file of solid frames: red, green, blue, with these delays. [CN] 纯色帧组成的 GIF 文件：红、绿、蓝，时长如下。
- (NSURL *)gifFileURL {
    NSURL *URL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"cyl_gif_test.gif"]];
    CGImageDestinationRef destination = CGImageDestinationCreateWithURL((__bridge CFURLRef)URL, CFSTR("com.compuserve.gif"), 3, NULL);
    NSArray<UIColor *> *colors = @[ UIColor.redColor, UIColor.greenColor, UIColor.blueColor ];
    NSArray<NSNumber *> *delays = @[ @0.1, @0.2, @0.7 ];
    [colors enumerateObjectsUsingBlock:^(UIColor *color, NSUInteger index, BOOL *stop) {
        NSDictionary *properties = @{ (__bridge NSString *)kCGImagePropertyGIFDictionary : @{ (__bridge NSString *)kCGImagePropertyGIFDelayTime : delays[index] } };
        CGImageDestinationAddImage(destination, CYLTestImage(10, color).CGImage, (__bridge CFDictionaryRef)properties);
    }];
    XCTAssertTrue(CGImageDestinationFinalize(destination));
    CFRelease(destination);
    return URL;
}

- (void)testAGIFIsAnAnimationThatPlaysOnceAndEndsOnItsLastFrame {
    NSURL *URL = [self gifFileURL];
    id<CYLTabBarItemAnimator> animator = [CYLTabBarItemAnimatorRegistry animatorForURL:URL];
    XCTAssertEqualObjects(animator.identifier, @"GIF");
    UIImageView<CYLTabBarItemAnimationPlayableView> *view = (id)[animator animationViewWithURL:URL size:CGSizeMake(24, 24) contentMode:UIViewContentModeScaleAspectFit];
    XCTAssertTrue(CGSizeEqualToSize(view.bounds.size, CGSizeMake(24, 24)));
    UIImage *firstFrame = view.image;
    XCTAssertNotNil(firstFrame, @"a tab shows its first frame until it is selected");

    [view cyl_playAnimationView];
    CAKeyframeAnimation *animation = (CAKeyframeAnimation *)[view.layer animationForKey:view.layer.animationKeys.firstObject];
    XCTAssertEqual(animation.values.count, 3U);
    XCTAssertEqual(animation.repeatCount, 0.f, @"once, not a loop");
    XCTAssertEqualWithAccuracy(animation.duration, 1.0, 0.01);
    XCTAssertEqualWithAccuracy(animation.keyTimes[2].doubleValue, 0.3, 0.01, @"each frame keeps its own delay");
    XCTAssertNotEqual(view.image.CGImage, firstFrame.CGImage, @"the end state is the last frame");
    UIImage *lastFrame = view.image;

    [view cyl_stopAnimationView];
    XCTAssertNil(view.layer.animationKeys);
    XCTAssertEqual(view.image.CGImage, firstFrame.CGImage, @"stopping goes back to the first frame");

    [view cyl_showAnimationViewLastFrame];
    XCTAssertNil(view.layer.animationKeys, @"the tab selected at launch shows the last frame without playing");
    XCTAssertEqual(view.image.CGImage, lastFrame.CGImage);
}

/// [EN] FlatDesign: a GIF given as a tab image rests on its first frame and plays when its tab is selected, as on the classic
///      tab bar (915bddbd, docs/Animated-Item.md, "every animated tab icon rests until it is played", part 2).
/// [CN] 扁平样式：作为 Tab 图片传入的 GIF 停在第一帧，选中该 Tab 时播放，与经典 TabBar 相同（915bddbd，docs/Animated-Item.md，
///      「每个动效 Tab 图标在播放前保持静止」第 2 部分）。
- (void)testFlatDesignAnimatedTabImageRestsUntilItsTabIsSelected {
    if (!NSClassFromString(@"CYLFlatDesignTabBar")) {
        XCTSkip(@"FlatDesign is not compiled into this target");
    }
    UIImage *animated = [UIImage cyl_animatedImageWithGIFData:[NSData dataWithContentsOfURL:[self gifFileURL]]];
    UIImage *icon = CYLTestImage(24, UIColor.grayColor);
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : [NSUUID UUID].UUIDString,
        CYLTabBarControllerStyleType : @"flatDesign",
        CYLTabBarControllerTabBarItemsAttributes : @[
            @{ CYLTabBarItemIdentifier : @"a", CYLTabBarItemTitle : @"A", CYLTabBarItemImage : icon },
            @{ CYLTabBarItemIdentifier : @"b", CYLTabBarItemTitle : @"B", CYLTabBarItemImage : animated },
        ],
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *attributes) {
            return [[UIViewController alloc] init];
        },
    }];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    window.rootViewController = tabBarController;
    window.hidden = NO;
    [tabBarController.view layoutIfNeeded];
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
    UIControl *button = tabBarController.viewControllers[1].cyl_tabButton;
    UIImageView *imageView = [button respondsToSelector:NSSelectorFromString(@"imageView")] ? [button valueForKey:@"imageView"] : nil;
    XCTAssertNotNil(imageView, @"the FlatDesign button of tab B (%@)", button);
    XCTAssertLessThan(imageView.image.images.count, 2U, @"at rest: one frame, not the animated image");
    XCTAssertFalse(imageView.isAnimating, @"at rest: not playing");
    [tabBarController setSelectedIndex:1];
    [tabBarController.view layoutIfNeeded];
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    BOOL plays = imageView.isAnimating || imageView.image.images.count > 1;
    XCTAssertTrue(plays, @"selected: the frames play (animating %d, frames %lu, animationImages %lu)", imageView.isAnimating,
                  (unsigned long)imageView.image.images.count, (unsigned long)imageView.animationImages.count);
    window.hidden = YES;
}

- (void)testTheGIFKeysAreAliasesOfTheGenericKeys {
    NSURL *URL = [self gifFileURL];
    XCTAssertEqualObjects(CYLTabBarItemAnimationURLFromAttributes(@{ CYLTabBarGIFURL : URL }, NULL), URL);
    NSString *filePath = nil;
    XCTAssertEqualObjects(CYLTabBarItemAnimationURLFromAttributes(@{ CYLTabBarGIFFilePath : URL.path }, &filePath).path, URL.path);
    XCTAssertEqualObjects(filePath, URL.path);
}

- (void)testAGIFGivenAsAnImageStillLoops {
    UIImage *image = [UIImage cyl_animatedImageWithGIFData:[NSData dataWithContentsOfURL:[self gifFileURL]]];
    XCTAssertEqual(image.images.count, 3U);
    XCTAssertEqualWithAccuracy(image.duration, 1.0, 0.01);
}

/// FIX: issue #605 — the classic tab bar replaces a tab's button when its title changes (`self.title = …` in a page).
- (void)testANewTabButtonFromUIKitGetsItsTabsAnimationAgain {
    UIViewController *staticTab = [UIViewController new];
    UIViewController *animatedTab = [UIViewController new];
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ staticTab, animatedTab ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" },
                                                                                                    @{ CYLTabBarItemTitle : @"B", CYLTabBarGIFURL : [self gifFileURL] } ]];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    window.rootViewController = tabBarController;
    window.hidden = NO;
    [window layoutIfNeeded];
    // [EN] Real tab buttons, standing in for the new ones from UIKit: an animation needs the button's own image view.
    // [CN] 用真实的 Tab 按钮代替 UIKit 新建的按钮：动画需要按钮自己的图片视图。
    UIControl *newButton = animatedTab.tabBarItem.cyl_tabButton;
    UIControl *newStaticButton = staticTab.tabBarItem.cyl_tabButton;
    if (!newButton || !newStaticButton) {
        window.hidden = YES;
        XCTSkip(@"no tab buttons in this tab bar style");
    }
    [newButton.cyl_tabBarItemAnimationView removeFromSuperview];
    [tabBarController setValue:@YES forKey:@"tabBarItemAnimationViewAdded"];

    [tabBarController cyl_adoptTabButton:newButton forTabBarItem:animatedTab.tabBarItem];
    UIView *animationView = newButton.cyl_tabBarItemAnimationView;
    XCTAssertNotNil(animationView, @"the new button shows the animation, not the static image");
    XCTAssertEqual(animatedTab.cyl_tabButton, newButton, @"the view controller's tab button is the new one");

    [tabBarController cyl_adoptTabButton:newButton forTabBarItem:animatedTab.tabBarItem];
    XCTAssertEqual(newButton.cyl_tabBarItemAnimationView, animationView, @"each layout pass adopts it again, without a second view");

    [tabBarController cyl_adoptTabButton:newStaticButton forTabBarItem:staticTab.tabBarItem];
    XCTAssertNil(newStaticButton.cyl_tabBarItemAnimationView, @"a tab without a file keeps its images");
    XCTAssertEqual(staticTab.cyl_tabButton, newStaticButton);
    window.hidden = YES;
}

- (void)testAFileThatIsNotAGIFMakesNoView {
    NSURL *URL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"cyl_missing.gif"]];
    [[NSFileManager defaultManager] removeItemAtURL:URL error:NULL];
    XCTAssertNil([[CYLTabBarItemAnimatorRegistry animatorForURL:URL] animationViewWithURL:URL size:CGSizeMake(24, 24) contentMode:UIViewContentModeScaleAspectFit]);
}

/// [EN] docs/Animated-Item.md TODO 4, second step: a FlatDesign tab button's component animation is the tab's own:
///      `animationView` and `animationReady` answer with the tab bar's animation view, and `reloadAnimation` /
///      `stopAnimation` act on it instead of making a second view.
/// [CN] docs/Animated-Item.md TODO 4 第二步：扁平样式 Tab 按钮的组件动画就是 Tab 自己的动画：`animationView` 与 `animationReady` 返回 TabBar 的
///      动画视图，`reloadAnimation` / `stopAnimation` 作用于它，而不是创建第二个视图。
/// [EN] Badges on FlatDesign tabs drawn by CYLAnimatedItemView: a tab with a GIF animation and a tab with a static icon both
///      keep a visible badge once the animation has loaded (the component hides its image view then), near the icon's
///      top-right (docs/Animated-Item.md, badges on every platform, 2026-11-18).
/// [CN] 由 CYLAnimatedItemView 绘制的扁平样式 Tab 上的角标：带 GIF 动画的 Tab 与静态图标的 Tab，在动画加载后（此时组件会隐藏图片视图）
///      角标都保持可见，并位于图标右上角附近（docs/Animated-Item.md，各端角标，2026-11-18）。
- (void)testFlatDesignTabBadgesStayVisibleWithAnimatedIcons {
    // [EN] Checked after the tab bar exists (below): in the distribution framework the Swift button class is known to the
    //      Objective-C runtime only after its first use, so checking here skipped the test every time.
    // [CN] 在 TabBar 创建之后检查（见下方）：在分发用 framework 中，Swift 按钮类要首次使用后 Objective-C 运行时才认识，在这里检查会每次都跳过测试。
    if (!NSClassFromString(@"CYLFlatDesignTabBar")) {
        XCTSkip(@"FlatDesign is not compiled into this target");
    }
    NSURL *URL = [self gifFileURL];
    UIImage *icon = CYLTestImage(24, UIColor.grayColor);
    NSMutableArray<UIViewController *> *pages = [NSMutableArray array];
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : [NSUUID UUID].UUIDString,
        CYLTabBarControllerStyleType : @"flatDesign",
        CYLTabBarControllerTabBarItemsAttributes : @[
            @{ CYLTabBarItemIdentifier : @"a", CYLTabBarItemTitle : @"A", CYLTabBarItemImage : icon,
               CYLTabBarAnimationURL : URL, CYLTabBarAnimationSize : [NSValue valueWithCGSize:CGSizeMake(24, 24)] },
            @{ CYLTabBarItemIdentifier : @"b", CYLTabBarItemTitle : @"B", CYLTabBarItemImage : icon,
               CYLTabBarAnimationURL : URL, CYLTabBarAnimationSize : [NSValue valueWithCGSize:CGSizeMake(24, 24)] },
            @{ CYLTabBarItemIdentifier : @"c", CYLTabBarItemTitle : @"C", CYLTabBarItemImage : icon },
        ],
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *attributes) {
            UIViewController *page = [[UIViewController alloc] init];
            [pages addObject:page];
            return page;
        },
    }];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    window.rootViewController = tabBarController;
    window.hidden = NO;
    [tabBarController.view layoutIfNeeded];
    Class buttonClass = NSClassFromString(@"CYLFlatDesignTabBarButton");
    XCTAssertNotNil(buttonClass, @"the FlatDesign button class is known once the tab bar exists");
    // [EN] Badges first, as apps do at launch, then let the animations load. [CN] 先设置角标（与 App 启动时相同），再等待动画加载。
    for (UIViewController *viewController in tabBarController.viewControllers) {
        [viewController.tabBarItem cyl_showBadgeValue:@"3" animationType:CYLBadgeAnimationTypeNone];
    }
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    [tabBarController setSelectedIndex:1];
    [tabBarController.view layoutIfNeeded];
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    NSArray<NSString *> *titles = @[ @"A", @"B", @"C" ];
    [tabBarController.viewControllers enumerateObjectsUsingBlock:^(UIViewController *viewController, NSUInteger index, BOOL *stop) {
        UIView *host = (UIView *)[viewController.tabBarItem cyl_getActualBadgeSuperView];
        UIView *badge = host.cyl_badge;
        XCTAssertNotNil(badge, @"tab %@ has a badge (host %@)", titles[index], host);
        XCTAssertNotNil(badge.window, @"tab %@: the badge is in the window", titles[index]);
        BOOL hidden = NO;
        for (UIView *view = badge; view; view = view.superview) {
            if (view.hidden || view.alpha < 0.01) {
                hidden = YES;
                XCTFail(@"tab %@: the badge is hidden by %@", titles[index], view);
                break;
            }
        }
        XCTAssertFalse(hidden);
        UIControl *button = viewController.tabBarItem.cyl_tabButton;
        if (![button respondsToSelector:NSSelectorFromString(@"imageView")]) {
            XCTFail(@"tab %@: its button is %@, not the FlatDesign button", titles[index], button);
            return;
        }
        UIView *imageView = [button valueForKey:@"imageView"];
        CGRect iconFrame = [imageView convertRect:imageView.bounds toView:window];
        CGRect badgeFrame = [badge convertRect:badge.bounds toView:window];
        XCTAssertGreaterThan(CGRectGetMidX(badgeFrame), CGRectGetMidX(iconFrame), @"tab %@: the badge is right of the icon's center (%@ vs %@)",
                             titles[index], NSStringFromCGRect(badgeFrame), NSStringFromCGRect(iconFrame));
        XCTAssertLessThan(CGRectGetMidY(badgeFrame), CGRectGetMidY(iconFrame), @"tab %@: the badge is above the icon's center", titles[index]);
    }];
    window.hidden = YES;
}

- (void)testFlatDesignTabButtonsComponentAnimationIsTheTabsAnimation {
    // [EN] The button class is looked up after the tab bar exists (see testFlatDesignTabBadgesStayVisibleWithAnimatedIcons).
    // [CN] 按钮类在 TabBar 创建后查找（见 testFlatDesignTabBadgesStayVisibleWithAnimatedIcons）。
    if (!NSClassFromString(@"CYLFlatDesignTabBar")) {
        XCTSkip(@"FlatDesign is not compiled into this target");
    }
    NSURL *URL = [self gifFileURL];
    UIImage *icon = CYLTestImage(10, UIColor.grayColor);
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : [NSUUID UUID].UUIDString,
        CYLTabBarControllerStyleType : @"flatDesign",
        CYLTabBarControllerTabBarItemsAttributes : @[
            @{ CYLTabBarItemIdentifier : @"a", CYLTabBarItemTitle : @"A", CYLTabBarItemImage : icon,
               CYLTabBarAnimationURL : URL, CYLTabBarAnimationSize : [NSValue valueWithCGSize:CGSizeMake(24, 24)] },
            @{ CYLTabBarItemIdentifier : @"b", CYLTabBarItemTitle : @"B", CYLTabBarItemImage : icon },
        ],
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *attributes) {
            return [[UIViewController alloc] init];
        },
    }];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    window.rootViewController = tabBarController;
    window.hidden = NO;
    [tabBarController.view layoutIfNeeded];
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
    Class buttonClass = NSClassFromString(@"CYLFlatDesignTabBarButton");
    XCTAssertNotNil(buttonClass, @"the FlatDesign button class is known once the tab bar exists");
    NSMutableDictionary<NSString *, UIControl *> *buttons = [NSMutableDictionary dictionary];
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:tabBarController.view];
    while (queue.count > 0) {
        UIView *view = queue.firstObject;
        [queue removeObjectAtIndex:0];
        NSString *title = [view isKindOfClass:buttonClass] ? [view valueForKey:@"title"] : nil;
        if (title) {
            buttons[title] = (UIControl *)view;
        }
        [queue addObjectsFromArray:view.subviews];
    }
    UIControl *animated = buttons[@"A"];
    XCTAssertNotNil(animated, @"%@", buttons);
    SEL tabViewSelector = NSSelectorFromString(@"cyl_tabBarItemAnimationView");
    UIView *(^tabAnimationView)(UIControl *) = ^UIView *(UIControl *button) {
        return ((UIView *(*)(id, SEL))[button methodForSelector:tabViewSelector])(button, tabViewSelector);
    };
    UIView *tabView = tabAnimationView(animated);
    XCTAssertNotNil(tabView, @"the selected tab has its GIF animation view");
    XCTAssertEqual([animated valueForKey:@"animationView"], tabView, @"the component's animation view is the tab's");
    // [EN] Bug B13: the static image never shows under the tab bar's animation. [CN] Bug B13：静态图片不显示在 TabBar 的动画下方。
    XCTAssertTrue(((UIImageView *)[animated valueForKey:@"imageView"]).hidden, @"B13: the image is hidden under the animation");
    tabBarController.selectedIndex = 1;
    [tabBarController.view layoutIfNeeded];
    tabBarController.selectedIndex = 0;
    [tabBarController.view layoutIfNeeded];
    XCTAssertTrue(((UIImageView *)[animated valueForKey:@"imageView"]).hidden || tabAnimationView(animated) == nil,
                  @"B13: still hidden after a selection change");
    XCTAssertTrue([[animated valueForKey:@"animationReady"] boolValue]);
    XCTAssertNil([buttons[@"B"] valueForKey:@"animationView"], @"a tab without an animation has none");
    XCTAssertFalse([[buttons[@"B"] valueForKey:@"animationReady"] boolValue]);

    [animated performSelector:@selector(stopAnimation)];
    XCTAssertEqual([animated valueForKey:@"animationView"], tabAnimationView(animated), @"stopping keeps one view, the tab's");
    [animated performSelector:@selector(reloadAnimation)];
    [tabBarController.view layoutIfNeeded];
    UIView *reloaded = tabAnimationView(animated);
    XCTAssertNotNil(reloaded, @"reloading keeps the tab's animation");
    XCTAssertEqual([animated valueForKey:@"animationView"], reloaded);
    NSUInteger animationViews = 0;
    for (UIView *subview in animated.subviews) {
        if (subview != [animated valueForKey:@"imageView"] && subview != [animated valueForKey:@"titleLabel"] &&
            [subview isKindOfClass:UIImageView.class] && subview == reloaded) {
            animationViews++;
        }
    }
    XCTAssertLessThanOrEqual(animationViews, 1u, @"no second animation view from the component");
    window.hidden = YES;
}

@end

@interface CYLThemeAnimationTests : XCTestCase
@end

@implementation CYLThemeAnimationTests

/// [EN] A file URL that needs no file on disk: the registries key by the URL only. [CN] 无需磁盘上存在的文件 URL：注册表只按 URL 作为 key。
- (NSURL *)animationURLNamed:(NSString *)name {
    return [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[name stringByAppendingPathExtension:@"json"]]];
}

- (void)testAnimationColorsOfTheAttributesAreRegisteredWithTheStyleSource {
    NSURL *URL = [self animationURLNamed:@"home"];
    UIColor *themeColor = [UIColor cyl_colorWithThemeProvider:^UIColor *(CYLThemeManager *manager, NSObject<NSCopying> *identifier, NSObject *theme) {
        return UIColor.systemRedColor;
    }];
    NSString *filePath = nil;
    NSURL *boundURL = CYLTabBarItemAnimationURLFromAttributes(@{ CYLTabBarAnimationURL : URL, CYLTabBarAnimationColors : @{ @"**.Fill 1.Color" : themeColor, @"" : UIColor.blackColor, @"bad" : @1 } }, &filePath);
    XCTAssertEqualObjects(boundURL, URL);
    id<CYLThemeTestStyleSource> styleSource = (id<CYLThemeTestStyleSource>)CYLTabBarItemAnimationDefaultStyleSource();
    XCTAssertTrue([styleSource respondsToSelector:@selector(colorsForURL:)]);
    NSDictionary<NSString *, UIColor *> *colors = [styleSource colorsForURL:URL];
    XCTAssertEqualObjects(colors.allKeys, @[ @"**.Fill 1.Color" ], @"only keypath -> UIColor pairs are kept");
    XCTAssertTrue(colors[@"**.Fill 1.Color"].cyl_isThemeColor, @"the theme color itself is kept, so a theme change can resolve it again");
    XCTAssertTrue([styleSource hasStyleVariantForURL:URL], @"colors count as a style variant, so the view remembers its source URL");
    CYLTabBarItemAnimationRegisterColors(URL, nil);
    XCTAssertNil([styleSource colorsForURL:URL]);
}

- (void)testAnInPlaceUpdateWithAnAnimationKeyGivesTheTabTheNewFile {
    XCTSkipIf(NSClassFromString(@"CYLLottieTabBarItemAnimator") == nil, @"needs an animation library (the Lottie subspec) in the test host");
    NSURL *oldURL = [self animationURLNamed:@"old"];
    NSURL *newURL = [self animationURLNamed:@"new"];
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A", CYLTabBarAnimationURL : oldURL, CYLTabBarAnimationSize : [NSValue valueWithCGSize:CGSizeMake(30, 30)] },
                                                                                                    @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController loadViewIfNeeded];
    XCTAssertEqualObjects(tabBarController.viewControllers[0].tabBarItem.cyl_tabBarItemAnimationURL, oldURL);
    XCTAssertEqualObjects(tabBarController.tabBarItemAnimationURLs, @[ oldURL ]);

    // [EN] What a `CYLTabBarTheme` returns for a holiday skin with its own animation. [CN] 节日皮肤带自己动画时 `CYLTabBarTheme` 返回的内容。
    [tabBarController updateTabBarItemsWithAttributes:@[ @{ CYLTabBarAnimationURL : newURL }, @{} ]];
    XCTAssertEqualObjects(tabBarController.viewControllers[0].tabBarItem.cyl_tabBarItemAnimationURL, newURL, @"the tab item plays the new file from now on");
    XCTAssertEqualObjects(tabBarController.tabBarItemAnimationURLs, @[ newURL ], @"replaced in place, not appended");
    XCTAssertEqualObjects(tabBarController.tabBarItemsAttributes[0][CYLTabBarAnimationURL], newURL);
    XCTAssertNil(tabBarController.viewControllers[1].tabBarItem.cyl_tabBarItemAnimationURL, @"a tab without an animation key is left alone");
}

/*!
 * FIX: issue #216
 * [EN] With a plus button, Liquid Glass and FlatDesign keep a slot entry in `tabBarItemsAttributes`, and a theme saves that
 *      array to restore it later. The entry must not take a tab's place: "Moments" used to land on "Me".
 * [CN] 有 PlusButton 时，液态玻璃与扁平样式在 `tabBarItemsAttributes` 中保留一个 slot 项，而主题会保存该数组以便之后恢复。该项不能占用
 *      Tab 的位置：以前「Moments」会落到「Me」上。
 */
- (void)testASlotEntryInTheAttributesDoesNotShiftTheTabs {
    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new], [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ]];
    [tabBarController loadViewIfNeeded];
    [tabBarController updateTabBarItemsWithAttributes:@[ @{ CYLTabBarItemTitle : @"Home" },
                                                         @{ @"CYLTabBarItemPlusSlotPlaceholder" : @YES },
                                                         @{ CYLTabBarItemTitle : @"Moments" } ]];
    XCTAssertEqualObjects(tabBarController.viewControllers[0].tabBarItem.title, @"Home");
    XCTAssertEqualObjects(tabBarController.viewControllers[1].tabBarItem.title, @"Moments", @"the slot entry takes no tab's place");
}

/*!
 * FIX: issue #216
 * [EN] Outside Liquid Glass with a plus child, a plus button keeps its selected image: only there does the stand-in use
 *      one picture (checked on a simulator by scripts/plus-child-theme-test.sh).
 * [CN] 不是液态玻璃且有 PlusButton 子控制器的场景时，PlusButton 保留其选中图片：只有该场景的替身才只用一张图片（由
 *      scripts/plus-child-theme-test.sh 在模拟器上检查）。
 */
- (void)testABackgroundImageRunsTheHandlerUntilItIsRemoved {
    CYLTestPlusButton *plusButton = [CYLTestPlusButton new];
    __block NSInteger runs = 0;
    [plusButton cyl_setBackgroundImageDidChangeHandler:^{ runs += 1; }];
    [plusButton setBackgroundImage:CYLTestImage(10, UIColor.redColor) forState:UIControlStateNormal];
    XCTAssertEqual(runs, 1);
    [plusButton setBackgroundImage:CYLTestImage(10, UIColor.blueColor) forState:UIControlStateSelected];
    [plusButton setBackgroundImage:nil forState:UIControlStateNormal];
    XCTAssertEqual(runs, 1, @"only a new background image of the normal state");
    [plusButton cyl_setBackgroundImageDidChangeHandler:nil];
    [plusButton setBackgroundImage:CYLTestImage(10, UIColor.redColor) forState:UIControlStateNormal];
    XCTAssertEqual(runs, 1);
}

- (void)testAPlusButtonOutsideAGlassPlusChildKeepsItsSelectedImage {
    UIImage *normal = CYLTestImage(10, UIColor.redColor);
    UIImage *selected = CYLTestImage(10, UIColor.blueColor);
    CYLTestPlusButton *plusButton = [CYLTestPlusButton new];
    [plusButton setImage:normal forState:UIControlStateNormal];
    [plusButton setImage:selected forState:UIControlStateSelected];
    XCTAssertEqual([plusButton imageForState:UIControlStateNormal].CGImage, normal.CGImage);
    XCTAssertEqual([plusButton imageForState:UIControlStateSelected].CGImage, selected.CGImage);
    UIImage *themed = CYLTestImage(10, UIColor.greenColor);
    [plusButton cyl_updateTitle:nil image:themed selectedImage:selected];
    XCTAssertEqual([plusButton imageForState:UIControlStateNormal].CGImage, themed.CGImage);
    XCTAssertEqual([plusButton imageForState:UIControlStateSelected].CGImage, selected.CGImage);
}

/*!
 * FIX: issue #216
 * [EN] A plus button with no image of its own loses a theme's image when the theme goes, on its stand-in too.
 * [CN] 原本没有图片的 PlusButton 在主题结束时失去主题图片，替身也一样。
 */
- (void)testRemovingTheImageOfAPlusButtonClearsItAndItsStandIn {
    CYLTestPlusButton *plusButton = [CYLTestPlusButton new];
    UIButton *standIn = plusButton.selectedContentView;
    UIImage *themed = CYLTestImage(10, UIColor.greenColor);
    [plusButton cyl_updateTitle:nil image:themed selectedImage:themed];
    XCTAssertEqual([plusButton imageForState:UIControlStateNormal].CGImage, themed.CGImage);
    SEL removeImage = NSSelectorFromString(@"cyl_removeImage");
    XCTAssertTrue([plusButton respondsToSelector:removeImage]);
    ((void (*)(id, SEL))[plusButton methodForSelector:removeImage])(plusButton, removeImage);
    for (NSNumber *state in @[ @(UIControlStateNormal), @(UIControlStateHighlighted), @(UIControlStateSelected) ]) {
        XCTAssertNil([plusButton imageForState:state.unsignedIntegerValue], @"plus button, state %@", state);
        XCTAssertNil([standIn imageForState:state.unsignedIntegerValue], @"stand-in, state %@", state);
    }
}

/// [EN] The stand-in is a picture of the plus button; the real plus button is the accessibility element.
/// [CN] 替身只是 PlusButton 的画面；真实 PlusButton 才是无障碍元素。
- (void)testThePlusButtonStandInIsHiddenFromAccessibility {
    CYLTestPlusButton *plusButton = [CYLTestPlusButton new];
    UIButton *standIn = plusButton.selectedContentView;
    XCTAssertNotEqual(standIn, plusButton);
    XCTAssertFalse(standIn.isAccessibilityElement);
    XCTAssertTrue(standIn.accessibilityElementsHidden);
}

- (void)testTheTabBarFollowsAnInjectedThemeManager {
    CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:@"CYLThemeAnimationTests.tabBar"];
    for (NSObject<NSCopying> *identifier in [manager.themeIdentifiers copy]) {
        [manager removeThemeIdentifier:identifier];
    }
    CYLTestTabBarTheme *pink = [CYLTestTabBarTheme new];
    pink.barColor = UIColor.systemPinkColor;
    [manager addThemeIdentifier:@"plain" theme:@"plain"];
    [manager addThemeIdentifier:@"pink" theme:pink];
    manager.currentThemeIdentifier = @"plain";

    CYLTabBarController *tabBarController = [[CYLTabBarController alloc] initWithViewControllers:@[ [UIViewController new] ]
                                                                           tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" } ]];
    XCTAssertEqual(tabBarController.cyl_themeManager, CYLThemeManagerCenter.defaultThemeManager, @"the default manager unless set");
    tabBarController.cyl_themeManager = manager;
    [tabBarController loadViewIfNeeded];
    UIColor *originalColor = tabBarController.tabBar.standardAppearance.backgroundColor;

    [tabBarController cyl_themeDidChangeByManager:manager identifier:@"pink" theme:pink];
    XCTAssertEqualObjects(tabBarController.tabBar.standardAppearance.backgroundColor, UIColor.systemPinkColor);
    // [EN] A plain theme of the tab bar's own manager gives the app's look back; the default manager is not the tab bar's any more.
    // [CN] TabBar 自己管理器的普通主题恢复 App 外观；默认管理器不再是 TabBar 的管理器。
    [tabBarController cyl_themeDidChangeByManager:manager identifier:@"plain" theme:@"plain"];
    XCTAssertEqualObjects(tabBarController.tabBar.standardAppearance.backgroundColor, originalColor);
    [tabBarController cyl_themeDidChangeByManager:CYLThemeManagerCenter.defaultThemeManager identifier:@"x" theme:@"x"];
    XCTAssertEqualObjects(tabBarController.tabBar.standardAppearance.backgroundColor, originalColor, @"a plain theme of another manager changes nothing");
    tabBarController.cyl_themeManager = nil;
    XCTAssertEqual(tabBarController.cyl_themeManager, CYLThemeManagerCenter.defaultThemeManager, @"nil resets to the default");
}

@end
