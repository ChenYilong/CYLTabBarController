//
//  CYLTabBarHostViewTests.m
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

#import <XCTest/XCTest.h>
#import <CYLTabBarController/CYLTabBarController.h>

/// [EN] A small image for tabs and plus buttons. [CN] 用于 Tab 与 PlusButton 的小图片。
static UIImage *CYLHostTestsImage(void) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.redColor setFill];
        [context fillRect:CGRectMake(0, 0, 24, 24)];
    }];
}

/// [EN] A one-color 24 pt image. [CN] 单色 24 pt 图片。
static UIImage *CYLHostTestsColorImage(UIColor *color) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [context fillRect:CGRectMake(0, 0, 24, 24)];
    }];
}

/// [EN] The color of the middle pixel the layer of `view` draws, as "r g b" in tenths: what is shown, not what the view's image could resolve to. [CN] `view` 的图层实际绘制的中心像素颜色，以十分位的 "r g b" 表示：即实际显示的内容，而非其图片可解析出的内容。
static NSString *CYLHostTestsDrawnColor(UIView *view) {
    if (!view || CGRectIsEmpty(view.bounds)) {
        return @"nothing";
    }
    unsigned char pixel[4] = { 0 };
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixel, 1, 1, 8, 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    CGContextTranslateCTM(context, -CGRectGetMidX(view.bounds), -CGRectGetMidY(view.bounds));
    [view.layer renderInContext:context];
    CGContextRelease(context);
    return [NSString stringWithFormat:@"%d %d %d", pixel[0] / 26, pixel[1] / 26, pixel[2] / 26];
}

/// [EN] What a view showing `color` draws. [CN] 显示 `color` 的视图所绘制的结果。
static NSString *CYLHostTestsDrawnColorOf(UIColor *color) {
    UIImageView *view = [[UIImageView alloc] initWithImage:CYLHostTestsColorImage(color)];
    return CYLHostTestsDrawnColor(view);
}

@interface CYLTabBarHostView (CYLTabBarHostViewTests)
+ (id)imageForValue:(id)value resolver:(UIImage * (^)(id))resolver;
@end

/// [EN] A remote configuration source written in Objective-C: it answers with one payload at once. [CN] 用 Objective-C 编写的远程配置来源：立即返回一份内容。
@interface CYLRemoteConfigTestSource : NSObject <CYLRemoteConfigSource>
@property (nonatomic, strong) CYLRemoteConfigPayload *payload;
+ (instancetype)sourceWithPayload:(CYLRemoteConfigPayload *)payload;
@end

@implementation CYLRemoteConfigTestSource
+ (instancetype)sourceWithPayload:(CYLRemoteConfigPayload *)payload {
    CYLRemoteConfigTestSource *source = [[self alloc] init];
    source.payload = payload;
    return source;
}
- (NSString *)identifier {
    return self.payload.sourceIdentifier;
}
- (void)fetchWithCompletion:(void (^)(CYLRemoteConfigPayload *, NSError *))completion {
    completion(self.payload, nil);
}
@end

@interface CYLTabBarHostViewTests : XCTestCase
@property (nonatomic, strong) UIWindow *window;
@end

@implementation CYLTabBarHostViewTests

- (void)tearDown {
    self.window.hidden = YES;
    self.window = nil;
    [super tearDown];
}

#pragma mark - CYLTabBarControllerPlusButton

- (void)testPlusButtonKeyRegistersAPlusButtonForTheConfigurationContext {
    NSDictionary *configuration = @{
        CYLTabBarControllerContext : @"host-tests-plus",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() },
    };
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:configuration];
    XCTAssertNotNil(tabBarController);
    CYLPlusButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-plus"];
    XCTAssertNotNil(plusButton);
    XCTAssertEqualObjects([plusButton titleForState:UIControlStateNormal], @"Post");
}

/// [EN] An image name that resolves to nothing: the plus button is still shown, with the system "ellipsis".
/// [CN] 图片名找不到图片时：PlusButton 仍会显示，使用系统的 "ellipsis"。
- (void)testPlusButtonWithAnImageNameThatResolvesToNothingGetsTheDefaultImage {
    NSDictionary *configuration = @{
        CYLTabBarControllerContext : @"host-tests-missing-image",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Check", CYLTabBarItemImage : @"cyl-no-such-image" },
    };
    XCTAssertNotNil([CYLTabBarController tabBarControllerWithConfiguration:configuration]);
    CYLPlusButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-missing-image"];
    XCTAssertNotNil(plusButton);
    XCTAssertNotNil([plusButton imageForState:UIControlStateNormal]);
}

- (void)testPlusButtonWithoutAnImageIsNotRegistered {
    [CYLPlusButton cyl_registerPlusButtonWithAttributes:@{ CYLTabBarItemTitle : @"No image" } action:nil context:@"host-tests-no-image"];
    XCTAssertNil([CYLPlusButton plusButtonForTabBarContext:@"host-tests-no-image"]);
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
/// [EN] A reported tap: what `-cyl_sendDidSelectControl:` runs for a configuration plus button. [CN] 一次上报的点击：`-cyl_sendDidSelectControl:` 对配置 PlusButton 执行的内容。
static void CYLHostTestsTap(CYLPlusButton *plusButton) {
    [plusButton performSelector:NSSelectorFromString(@"cyl_configurationPlusButtonTapped")];
}
#pragma clang diagnostic pop

- (void)testEachContextKeepsItsOwnPlusButtonAction {
    __block NSInteger tapsA = 0;
    __block NSInteger tapsB = 0;
    [CYLPlusButton cyl_registerPlusButtonWithAttributes:@{ CYLTabBarItemTitle : @"A", CYLTabBarItemImage : CYLHostTestsImage() }
                                                 action:^(CYLPlusButton *plusButton) { tapsA++; }
                                                context:@"host-tests-context-a"];
    [CYLPlusButton cyl_registerPlusButtonWithAttributes:@{ CYLTabBarItemImage : CYLHostTestsImage() }
                                                 action:^(CYLPlusButton *plusButton) { tapsB++; }
                                                context:@"host-tests-context-b"];
    CYLPlusButton *plusButtonA = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-context-a"];
    CYLPlusButton *plusButtonB = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-context-b"];
    XCTAssertNotNil(plusButtonA);
    XCTAssertNotNil(plusButtonB);
    XCTAssertNotEqual(plusButtonA, plusButtonB);
    CYLHostTestsTap(plusButtonA);
    XCTAssertEqual(tapsA, 1);
    XCTAssertEqual(tapsB, 0);
    CYLHostTestsTap(plusButtonB);
    XCTAssertEqual(tapsA, 1);
    XCTAssertEqual(tapsB, 1);
    XCTAssertEqualObjects([plusButtonA titleForState:UIControlStateNormal], @"A");
}

- (void)testPlusButtonKeyInAConfigurationFile {
    // [EN] Binary Protobuf: field 12 (CYLTabBarControllerPlusButton) holding a CYLTabBarItem with field 1 (title) "Post" and
    //      field 2 (image) "post". [CN] 二进制 Protobuf：字段 12（CYLTabBarControllerPlusButton）包含一个 CYLTabBarItem，字段 1（标题）为
    //      "Post"，字段 2（图片）为 "post"。
    const uint8_t bytes[] = { 0x62, 0x0C, 0x0A, 0x04, 'P', 'o', 's', 't', 0x12, 0x04, 'p', 'o', 's', 't' };
    NSError *error;
    NSDictionary *binary = [CYLTabBarConfigurationParser dictionaryWithData:[NSData dataWithBytes:bytes length:sizeof(bytes)]
                                                                     format:CYLTabBarConfigurationFormatProtobuf
                                                                      error:&error];
    XCTAssertNil(error);
    NSDictionary *expected = @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : @"post" };
    XCTAssertEqualObjects(binary[CYLTabBarControllerPlusButton], expected);
    NSData *json = [@"{\"CYLTabBarControllerPlusButton\": {\"CYLTabBarItemTitle\": \"Post\", \"CYLTabBarItemImage\": \"post\"}}" dataUsingEncoding:NSUTF8StringEncoding];
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:json format:CYLTabBarConfigurationFormatJSON error:NULL][CYLTabBarControllerPlusButton], expected);
    NSData *text = [@"CYLTabBarControllerPlusButton { CYLTabBarItemTitle: \"Post\" CYLTabBarItemImage: \"post\" }" dataUsingEncoding:NSUTF8StringEncoding];
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:text format:CYLTabBarConfigurationFormatProtobufText error:NULL][CYLTabBarControllerPlusButton], expected);
}

#pragma mark - Firebase Remote Config (docs/Configuration-File.md)

/// [EN] The configuration the Remote Config tests compare with, as the `.json` file gives it. [CN] Remote Config 测试用来比较的配置，与 `.json` 文件读取的结果相同。
static NSDictionary *CYLRemoteConfigExpectedConfiguration(void) {
    NSString *json = @"{\"CYLTabBarControllerStyleType\": \"flatDesign\", \"CYLTabBarControllerContext\": \"remote\","
                     @" \"CYLTabBarControllerTabBarItemsAttributes\": [{\"CYLTabBarItemIdentifier\": \"home\", \"CYLTabBarItemTitle\": \"Home\"},"
                     @" {\"CYLTabBarItemIdentifier\": \"me\", \"CYLTabBarItemTitle\": \"Me\"}],"
                     @" \"CYLTabBarControllerPlusButton\": {\"CYLTabBarItemTitle\": \"Post\", \"CYLTabBarItemImage\": \"post\"}}";
    return [CYLTabBarConfigurationParser dictionaryWithData:[json dataUsingEncoding:NSUTF8StringEncoding]
                                                     format:CYLTabBarConfigurationFormatJSON error:NULL];
}

/// [EN] The same configuration as Remote Config values: scalars as strings, nested values as JSON strings.
/// [CN] 同样的配置，以 Remote Config 值表示：标量为字符串，嵌套的值为 JSON 字符串。
static NSDictionary<NSString *, NSString *> *CYLRemoteConfigValues(void) {
    return @{
        @"CYLTabBarControllerStyleType" : @"flatDesign",
        @"CYLTabBarControllerContext" : @"remote",
        @"CYLTabBarControllerTabBarItemsAttributes" : @"[{\"CYLTabBarItemIdentifier\": \"home\", \"CYLTabBarItemTitle\": \"Home\"},"
                                                      @" {\"CYLTabBarItemIdentifier\": \"me\", \"CYLTabBarItemTitle\": \"Me\"}]",
        @"CYLTabBarControllerPlusButton" : @"{\"CYLTabBarItemTitle\": \"Post\", \"CYLTabBarItemImage\": \"post\"}",
    };
}

- (void)testRemoteConfigValuesGiveTheConfigurationOfTheJSONFile {
    NSMutableDictionary *values = [CYLRemoteConfigValues() mutableCopy];
    // [EN] The app's other parameters and parameters Firebase does not have (empty) are left out.
    // [CN] App 的其他参数，以及 Firebase 中没有的参数（空值）都会被忽略。
    values[@"welcome_message"] = @"Hello";
    values[@"CYLTabBarControllerThemeIdentifier"] = @"";
    NSError *error;
    NSDictionary *configuration = [CYLTabBarController configurationWithRemoteConfigValues:values error:&error];
    XCTAssertNil(error);
    XCTAssertEqualObjects(configuration, CYLRemoteConfigExpectedConfiguration());
}

- (void)testRemoteConfigWholeConfigurationParameter {
    NSDictionary *expected = CYLRemoteConfigExpectedConfiguration();
    NSString *file = [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:expected options:0 error:NULL]
                                           encoding:NSUTF8StringEncoding];
    NSError *error;
    XCTAssertEqualObjects([CYLTabBarController configurationWithRemoteConfigValues:@{ @"CYLTabBarConfiguration" : file } error:&error], expected);
    XCTAssertNil(error);
    // [EN] A flat parameter replaces the key of the whole configuration. [CN] 扁平参数替换完整配置中的 key。
    NSDictionary *both = [CYLTabBarController configurationWithRemoteConfigValues:@{ @"CYLTabBarConfiguration" : file,
                                                                                     @"CYLTabBarControllerStyleType" : @"liquidGlass" }
                                                                            error:NULL];
    XCTAssertEqualObjects(both[@"CYLTabBarControllerStyleType"], @"liquidGlass");
    XCTAssertEqualObjects(both[CYLTabBarControllerPlusButton], expected[CYLTabBarControllerPlusButton]);
}

- (void)testRemoteConfigTemplateAndAndroidDefaultsFiles {
    NSDictionary *expected = CYLRemoteConfigExpectedConfiguration();
    NSMutableDictionary *parameters = [NSMutableDictionary dictionary];
    [CYLRemoteConfigValues() enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop) {
        BOOL isJSON = [value hasPrefix:@"{"] || [value hasPrefix:@"["];
        parameters[key] = @{ @"defaultValue" : @{ @"value" : value }, @"valueType" : isJSON ? @"JSON" : @"STRING" };
    }];
    // [EN] A parameter that uses the in-app default is left out. [CN] 使用 App 内默认值的参数会被忽略。
    parameters[@"CYLTabBarControllerThemeIdentifier"] = @{ @"defaultValue" : @{ @"useInAppDefault" : @YES } };
    NSDictionary *template = @{ @"parameters" : parameters, @"version" : @{ @"versionNumber" : @"7" } };
    NSData *templateData = [NSJSONSerialization dataWithJSONObject:template options:0 error:NULL];
    NSError *error;
    // [EN] The template's own version becomes CYLTabBarControllerConfigurationVersion, as on Android (the REST API's string "7" a number).
    // [CN] 模板自己的版本成为 CYLTabBarControllerConfigurationVersion，与 Android 相同（REST API 的字符串 "7" 转换为数字）。
    NSMutableDictionary *expectedWithVersion = [expected mutableCopy];
    expectedWithVersion[CYLTabBarControllerConfigurationVersion] = @{ @"versionNumber" : @7 };
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:templateData format:CYLTabBarConfigurationFormatUnknown error:&error], expectedWithVersion);
    XCTAssertNil(error);
    NSMutableString *xml = [NSMutableString stringWithString:@"<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<defaultsMap>\n"];
    [CYLRemoteConfigValues() enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop) {
        NSString *escaped = [[value stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"] stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"];
        [xml appendFormat:@"  <entry><key>%@</key><value>%@</value></entry>\n", key, escaped];
    }];
    [xml appendString:@"</defaultsMap>\n"];
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:[xml dataUsingEncoding:NSUTF8StringEncoding]
                                                                    format:CYLTabBarConfigurationFormatXML error:&error], expected);
    XCTAssertNil(error);
    // [EN] An iOS defaults property list (`setDefaults(fromPlist:)`): nested values as JSON strings, a geometry string kept.
    // [CN] iOS 默认值属性列表（`setDefaults(fromPlist:)`）：嵌套的值为 JSON 字符串，几何字符串保持不变。
    NSMutableDictionary *defaults = [CYLRemoteConfigValues() mutableCopy];
    defaults[@"CYLTabBarControllerTitlePositionAdjustment"] = @"{0, -2}";
    NSData *plist = [NSPropertyListSerialization dataWithPropertyList:defaults format:NSPropertyListXMLFormat_v1_0 options:0 error:NULL];
    NSMutableDictionary *expectedWithOffset = [expected mutableCopy];
    expectedWithOffset[@"CYLTabBarControllerTitlePositionAdjustment"] = @"{0, -2}";
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:plist format:CYLTabBarConfigurationFormatPropertyList error:&error], expectedWithOffset);
    XCTAssertNil(error);
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:plist format:CYLTabBarConfigurationFormatUnknown error:&error], expectedWithOffset,
                          @"a property list found by its content is read the same way");
    XCTAssertNil(error);
    // [EN] Only a property list is a defaults file. The same kind of content in a JSON or YAML configuration file comes back as written:
    //      the JSON text stays a string, "12" and "true" stay strings, and a key without the CYL prefix is kept.
    // [CN] 只有属性列表才是默认值文件。JSON 或 YAML 配置文件中同样的内容按原样返回：JSON 文本仍是字符串，"12" 与 "true" 仍是字符串，没有 CYL 前缀的 key 被保留。
    NSDictionary *ordinary = @{ @"CYLTabBarControllerContext" : @"[1,2]", @"CYLTabBarControllerStyleType" : @"12", @"CYLTabBarControllerHidesTitles" : @"true", @"appOwnKey" : @"kept" };
    NSData *json = [NSJSONSerialization dataWithJSONObject:ordinary options:0 error:NULL];
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:json format:CYLTabBarConfigurationFormatJSON error:&error], ordinary);
    XCTAssertNil(error);
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:json format:CYLTabBarConfigurationFormatUnknown error:&error], ordinary);
    XCTAssertNil(error);
    NSString *yaml = @"CYLTabBarControllerContext: \"[1,2]\"\nCYLTabBarControllerStyleType: \"12\"\nCYLTabBarControllerHidesTitles: \"true\"\nappOwnKey: kept\n";
    XCTAssertEqualObjects([CYLTabBarConfigurationParser dictionaryWithData:[yaml dataUsingEncoding:NSUTF8StringEncoding]
                                                                    format:CYLTabBarConfigurationFormatYAML error:&error], ordinary);
    XCTAssertNil(error);
}

// [EN] Verified 2026-12-09 (Xcode 27.2): a template parameter typed STRING stays text. [CN] 已于 2026-12-09 验证（Xcode 27.2）：模板中标为 STRING 的参数保持文本。
- (void)testRemoteConfigStringTypedParametersStayText {
    NSDictionary *parameters = @{
        @"CYLTabBarControllerContext" : @{ @"defaultValue" : @{ @"value" : @"2024" }, @"valueType" : @"STRING" },
        @"CYLTabBarControllerStyleType" : @{ @"defaultValue" : @{ @"value" : @"[Beta]" }, @"valueType" : @"STRING" },
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{ @"parameters" : parameters } options:0 error:NULL];
    NSError *error;
    NSDictionary *configuration = [CYLTabBarConfigurationParser dictionaryWithData:data format:CYLTabBarConfigurationFormatUnknown error:&error];
    XCTAssertNil(error);
    XCTAssertEqualObjects(configuration[@"CYLTabBarControllerContext"], @"2024");
    XCTAssertEqualObjects(configuration[@"CYLTabBarControllerStyleType"], @"[Beta]");
    // [EN] A tab list typed STRING and cut short is a syntax error that names the parameter, not text (it would end as "no tabs").
    // [CN] 标为 STRING 且被截断的 Tab 列表是带参数名的语法错误，而不是文本（否则最终会变成“没有 Tab”）。
    for (NSString *key in @[ @"CYLTabBarControllerTabBarItemsAttributes", @"CYLTabBarControllerPlusButton", @"CYLTabBarControllerThemes" ]) {
        NSDictionary *broken = @{ key : @{ @"defaultValue" : @{ @"value" : @"[{\"CYLTabBarItemIdentifier\":\"home\"" }, @"valueType" : @"STRING" } };
        NSData *brokenData = [NSJSONSerialization dataWithJSONObject:@{ @"parameters" : broken } options:0 error:NULL];
        NSError *brokenError;
        XCTAssertNil([CYLTabBarConfigurationParser dictionaryWithData:brokenData format:CYLTabBarConfigurationFormatUnknown error:&brokenError], @"%@", key);
        XCTAssertEqual(brokenError.code, CYLTabBarConfigurationErrorInvalidSyntax, @"%@", key);
        XCTAssertTrue([brokenError.localizedDescription containsString:key], @"%@", brokenError.localizedDescription);
    }
}

- (void)testRemoteConfigInvalidValuesKeepTheDefaults {
    NSMutableDictionary *values = [CYLRemoteConfigValues() mutableCopy];
    values[CYLTabBarControllerPlusButton] = @"{\"CYLTabBarItemTitle\": ";
    NSError *error;
    XCTAssertNil([CYLTabBarController configurationWithRemoteConfigValues:values error:&error], @"a bad console edit is rejected");
    XCTAssertEqual(error.code, CYLTabBarConfigurationErrorInvalidSyntax);
    XCTAssertTrue([error.localizedDescription containsString:CYLTabBarControllerPlusButton], @"%@", error.localizedDescription);
    error = nil;
    XCTAssertNil([CYLTabBarController configurationWithRemoteConfigValues:@{ @"welcome_message" : @"Hello" } error:&error]);
    XCTAssertEqual(error.code, CYLTabBarConfigurationErrorEmpty);
    error = nil;
    XCTAssertNil([CYLTabBarController configurationWithRemoteConfigValues:@{ @"CYLTabBarControllerStyleType" : @"flatDesign" } error:&error]);
    XCTAssertEqual(error.code, CYLTabBarConfigurationErrorNoTabs);
    error = nil;
    XCTAssertNil([CYLTabBarController configurationWithRemoteConfigValues:@{ @"CYLTabBarConfiguration" : @"{ not a configuration" } error:&error]);
    XCTAssertEqual(error.code, CYLTabBarConfigurationErrorInvalidSyntax);
}

/// [EN] The remote configuration interfaces from Objective-C (selectors visible, the Firebase mapper registered, the loader merges).
/// [CN] 从 Objective-C 使用远程配置接口（selector 可见、Firebase 映射器已注册、loader 合并）。
- (void)testRemoteConfigLoaderFromObjectiveC {
    XCTAssertEqual([CYLRemoteConfigMappers mapperForSourceIdentifier:CYLFirebaseRemoteConfigMapper.identifier], CYLFirebaseRemoteConfigMapper.sharedMapper);
    NSDictionary *defaults = @{ @"CYLTabBarControllerTabBarItemsAttributes" : @[ @{ @"CYLTabBarItemTitle" : @"Home" } ] };
    CYLRemoteConfigPayload *payload = [[CYLRemoteConfigPayload alloc] initWithSourceIdentifier:@"firebase"
                                                                                       values:@{ @"CYLTabBarControllerStyleType" : @"flatDesign",
                                                                                                 @"CYLTabBarControllerContext" : @"12" }
                                                                                   valueTypes:@{ @"CYLTabBarControllerContext" : @(CYLRemoteConfigValueTypeString) }];
    NSError *error;
    NSDictionary *mapped = [CYLFirebaseRemoteConfigMapper.sharedMapper configurationWithPayload:payload error:&error];
    XCTAssertNil(error);
    XCTAssertEqualObjects(mapped[@"CYLTabBarControllerContext"], @"12");
    __block CYLRemoteConfigResult *result;
    CYLRemoteConfigLoader *loader = [[CYLRemoteConfigLoader alloc] initWithSource:[CYLRemoteConfigTestSource sourceWithPayload:payload] mapper:nil];
    [loader loadWithDefaults:defaults completion:^(CYLRemoteConfigResult *loaded) {
        result = loaded;
    }];
    XCTAssertTrue(result.isRemote);
    XCTAssertNil(result.error);
    XCTAssertEqualObjects(result.configuration[@"CYLTabBarControllerStyleType"], @"flatDesign");
    XCTAssertEqualObjects(result.configuration[@"CYLTabBarControllerTabBarItemsAttributes"], defaults[@"CYLTabBarControllerTabBarItemsAttributes"]);
    XCTAssertEqualObjects([CYLTabBarConfigurationParser versionNumberOfConfiguration:@{ CYLTabBarControllerConfigurationVersion : @{ @"versionNumber" : @"5" } }], @5);
}

- (void)testPlusButtonLayoutKeys {
    NSDictionary *configuration = @{
        CYLTabBarControllerContext : @"host-tests-layout",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        CYLTabBarControllerPlusButton : @{
            CYLTabBarItemTitle : @"Menu",
            CYLPlusButtonBackgroundImage : CYLHostTestsImage(),
            CYLTabBarItemTitleColor : @"#FFFFFF",
            CYLTabBarItemTitleFont : @15,
            CYLPlusButtonIndexInTabBar : @1,
            CYLPlusButtonCenterYMultiplier : @0.3,
            CYLPlusButtonCenterYOffset : @"-10",
            CYLPlusButtonKeepsTitleVisible : @YES,
            CYLTabBarItemIdentifier : @"plus",
        },
    };
    XCTAssertNotNil([CYLTabBarController tabBarControllerWithConfiguration:configuration]);
    CYLPlusButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-layout"];
    XCTAssertNotNil(plusButton);
    Class<CYLPlusButtonSubclassing> plusButtonClass = (Class<CYLPlusButtonSubclassing>)[plusButton class];
    XCTAssertEqual([plusButtonClass indexOfPlusButtonInTabBar], 1u);
    XCTAssertEqualWithAccuracy([plusButtonClass multiplierOfTabBarHeight:49], 0.3, 0.0001);
    XCTAssertEqualWithAccuracy([plusButtonClass constantOfPlusButtonCenterYOffsetForTabBarHeight:49], -10, 0.0001);
    XCTAssertEqualObjects([plusButtonClass tabBarItemIdentifier], @"plus");
    // [EN] A title on a background image does not line up with the tab titles. [CN] 画在背景图上的标题不与 Tab 标题对齐。
    XCTAssertFalse([plusButtonClass alignsTitleWithTabBarItemTitles]);
    XCTAssertNotNil([plusButton backgroundImageForState:UIControlStateNormal]);
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    XCTAssertTrue([[plusButton titleColorForState:UIControlStateNormal] getRed:&red green:&green blue:&blue alpha:&alpha]);
    XCTAssertEqualWithAccuracy(red + green + blue + alpha, 4, 0.01);
    XCTAssertEqualWithAccuracy(plusButton.titleLabel.font.pointSize, 15, 0.01);
    XCTAssertTrue(plusButton.cyl_keepShowingPlusButtonLabel);
    XCTAssertFalse([(id)plusButtonClass respondsToSelector:@selector(plusChildViewController)]);
}

- (void)testPlusButtonImageSizeDrawsItsImagesAspectFit {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(80, 40)];
    UIImage *wide = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.blueColor setFill];
        [context fillRect:CGRectMake(0, 0, 80, 40)];
    }];
    (void)[CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : @"host-tests-image-size",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ],
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : wide,
                                           CYLTabBarItemSelectedImage : wide, CYLPlusButtonImageSize : @"{20, 20}" },
    }];
    UIButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-image-size"];
    UIImage *image = [plusButton imageForState:UIControlStateNormal];
    if (@available(iOS 15.0, *)) {
        image = image ?: plusButton.configuration.image;
    }
    XCTAssertEqualWithAccuracy(image.size.width, 20, 0.5, @"aspect fit in 20 × 20");
    XCTAssertEqualWithAccuracy(image.size.height, 10, 0.5);
    XCTAssertEqualWithAccuracy([plusButton imageForState:UIControlStateSelected].size.width, 20, 0.5);
}

- (void)testPlusButtonWithoutLayoutKeysKeepsTheDefaults {
    [CYLPlusButton cyl_registerPlusButtonWithAttributes:@{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() }
                                                 action:nil context:@"host-tests-defaults"];
    Class plusButtonClass = [[CYLPlusButton plusButtonForTabBarContext:@"host-tests-defaults"] class];
    XCTAssertFalse([plusButtonClass respondsToSelector:@selector(indexOfPlusButtonInTabBar)]);
    XCTAssertFalse([plusButtonClass respondsToSelector:@selector(multiplierOfTabBarHeight:)]);
    XCTAssertTrue([(Class<CYLPlusButtonSubclassing>)plusButtonClass alignsTitleWithTabBarItemTitles]);
}

- (void)testPlusButtonPageAndAppearanceKeys {
    UIViewController *menu = [[UIViewController alloc] init];
    NSDictionary *configuration = @{
        CYLTabBarControllerContext : @"host-tests-page",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ],
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *attributes) {
            return [pageIdentifier isEqualToString:@"menu"] ? menu : [[UIViewController alloc] init];
        },
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Menu", CYLTabBarItemImage : CYLHostTestsImage(),
                                           CYLTabBarItemPageIdentifier : @"menu" },
        CYLTabBarControllerUserInterfaceStyle : @"dark",
        CYLTabBarControllerTabButtonTapAnimation : @"bounce",
        CYLTabBarControllerSwipeToSwitchTab : @YES,
    };
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:configuration];
    XCTAssertEqual([CYLPlusButton plusChildViewControllerForTabBarContext:@"host-tests-page"], menu);
    XCTAssertEqual([(Class<CYLPlusButtonSubclassing>)[[CYLPlusButton plusButtonForTabBarContext:@"host-tests-page"] class] indexOfPlusButtonInTabBar], 1u);
    XCTAssertEqual(tabBarController.overrideUserInterfaceStyle, UIUserInterfaceStyleDark);
    XCTAssertEqual(tabBarController.cyl_tabButtonTapAnimationType, CYLTabButtonTapAnimationTypeBounce);
    XCTAssertTrue(tabBarController.cyl_swipeToSwitchTabEnabled);
}

/// [EN] A swipe agrees with a tap: a tab whose item is disabled is passed over for the next enabled one in the same
///      direction, and with none the selection stays. The system bar's item is `tabBarItem`; a FlatDesign button follows
///      `cyl_tabBarItem`.
/// [CN] 滑动与点击一致：item 被禁用的 Tab 会被越过，选中同一方向上下一个可用的 Tab；没有时保持原选中。系统 TabBar 的 item 是
///      `tabBarItem`；扁平样式按钮以 `cyl_tabBarItem` 为准。
- (void)testASwipeSkipsADisabledTab {
    NSLog(@"swipe test: Liquid Glass active %d", [CYLUtils isLiquidGlassActive]);
    for (NSNumber *style in @[ @(CYLTabBarStyleTypeDefault), @(CYLTabBarStyleTypeFlatDesign) ]) {
        BOOL flat = style.integerValue == CYLTabBarStyleTypeFlatDesign;
        CYLTabBarController *tabBarController = [[CYLTabBarController alloc]
            initWithViewControllers:@[ [UIViewController new], [UIViewController new], [UIViewController new] ]
              tabBarItemsAttributes:@[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" }, @{ CYLTabBarItemTitle : @"C" } ]
                          styleType:style.integerValue
                            context:[NSUUID UUID].UUIDString];
        if (flat && tabBarController.tabBarStyleType != CYLTabBarStyleTypeFlatDesign) {
            continue;
        }
        NSLog(@"swipe test: ran style %@ flat %d", style, flat);
        self.window.hidden = YES;
        self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        self.window.rootViewController = tabBarController;
        self.window.hidden = NO;
        [self.window layoutIfNeeded];
        XCTAssertEqual(tabBarController.viewControllers.count, 3u, @"style %@", style);
        UIViewController *middle = tabBarController.viewControllers[1];
        UIViewController *last = tabBarController.viewControllers[2];
        if (flat) {
            middle.cyl_tabBarItem.enabled = NO;
            XCTAssertNotNil(middle.cyl_tabButton);
            XCTAssertFalse(middle.cyl_tabButton.enabled, @"the flat button, which a tap checks, follows its item");
        } else {
            middle.tabBarItem.enabled = NO;
        }

        // [EN] Let a switch finish before the next one. [CN] 等一次切换结束后再做下一次。
        void (^settle)(void) = ^{
            NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2];
            while (tabBarController.transitionCoordinator && deadline.timeIntervalSinceNow > 0) {
                [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
            }
        };

        XCTAssertTrue([tabBarController cyl_switchToAdjacentTabWithStep:1 animated:NO], @"style %@", style);
        settle();
        XCTAssertEqual(tabBarController.selectedIndex, 2u, @"style %@: forward passes over the disabled tab", style);
        XCTAssertFalse([tabBarController cyl_switchToAdjacentTabWithStep:1 animated:NO], @"style %@", style);
        XCTAssertEqual(tabBarController.selectedIndex, 2u, @"style %@: the last tab stays", style);
        XCTAssertTrue([tabBarController cyl_switchToAdjacentTabWithStep:-1 animated:NO], @"style %@", style);
        settle();
        XCTAssertEqual(tabBarController.selectedIndex, 0u, @"style %@: back passes over the disabled tab", style);

        if (flat) {
            last.cyl_tabBarItem.enabled = NO;
        } else {
            last.tabBarItem.enabled = NO;
        }
        XCTAssertFalse([tabBarController cyl_switchToAdjacentTabWithStep:1 animated:NO], @"style %@", style);
        XCTAssertEqual(tabBarController.selectedIndex, 0u, @"style %@: no enabled tab ahead, so it stays", style);
    }
}

- (void)testInvalidAppearanceValuesAreIgnored {
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        CYLTabBarControllerUserInterfaceStyle : @"purple",
        CYLTabBarControllerTabButtonTapAnimation : @"wobble",
    }];
    XCTAssertEqual(tabBarController.overrideUserInterfaceStyle, UIUserInterfaceStyleUnspecified);
    XCTAssertEqual(tabBarController.cyl_tabButtonTapAnimationType, CYLTabButtonTapAnimationTypeNone);
}

#pragma mark - CYLTabBarHostView

- (CYLTabBarHostView *)hostViewInWindow {
    self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    UIViewController *root = [[UIViewController alloc] init];
    self.window.rootViewController = root;
    [self.window makeKeyAndVisible];
    CYLTabBarHostView *hostView = [[CYLTabBarHostView alloc] initWithFrame:CGRectMake(0, 744, 390, 100)];
    [root.view addSubview:hostView];
    return hostView;
}

- (void)waitForTabBarControllerOf:(CYLTabBarHostView *)hostView {
    NSPredicate *built = [NSPredicate predicateWithBlock:^BOOL(CYLTabBarHostView *view, NSDictionary *bindings) {
        [view layoutIfNeeded];
        return view.tabBarController != nil;
    }];
    // [EN] 30 seconds, not 5: on the macOS 26 runner of GitHub CI the first layout of a host view took 8.6 seconds in a run of 467 tests
    //      (iOS run 46860477101, testALanguageTranslatesTheLibraryAndLaysARightToLeftOneOutRightToLeft, 2026-12-02); the wait ends as soon as the
    //      tab bar controller exists, so a longer limit costs nothing when the machine is fast.
    // [CN] 30 秒而不是 5 秒：在 GitHub CI 的 macOS 26 runner 上，467 个测试的运行中，host view 的首次布局用了 8.6 秒（iOS run 46860477101，
    //      testALanguageTranslatesTheLibraryAndLaysARightToLeftOneOutRightToLeft，2026-12-02）；tab bar controller 一创建就结束等待，
    //      因此机器快时更长的上限没有任何代价。
    [self waitForExpectations:@[ [self expectationForPredicate:built evaluatedWithObject:hostView handler:nil] ] timeout:30];
}

/// [EN] The badge text shown on page `index` of the host's controller: "" for a dot, nil without a badge.
/// [CN] 宿主 controller 第 `index` 个页面显示的角标文字：红点为 ""，无角标为 nil。
/// [EN] The first visible badge view inside `view` (the button, its icon or, without an icon, its title carries it).
/// [CN] `view` 内第一个可见的角标视图（按钮、其图标或无图标时其标题承载角标）。
static UIView<CYLBadgeTextDisplaying> *CYLHostTestsVisibleBadge(UIView *view) {
    UIView<CYLBadgeTextDisplaying> *badge = view.cyl_badge;
    if (badge && !badge.hidden && badge.alpha > 0.01 && badge.superview) {
        return badge;
    }
    for (UIView *subview in view.subviews) {
        if (subview.hidden) { continue; }
        UIView<CYLBadgeTextDisplaying> *found = CYLHostTestsVisibleBadge(subview);
        if (found) { return found; }
    }
    return nil;
}

static NSString *CYLHostTestsBadgeText(CYLTabBarHostView *hostView, NSUInteger index) {
    UIViewController *page = hostView.tabBarController.viewControllers[index];
    id host = [page cyl_getActualBadgeSuperView];
    if ([host isKindOfClass:[UITabBarItem class]]) {
        host = [(UITabBarItem *)host cyl_getActualBadgeSuperView];
    }
    if (![host isKindOfClass:[UIView class]]) {
        return nil;
    }
    UIView<CYLBadgeTextDisplaying> *badge = CYLHostTestsVisibleBadge(host);
    return badge ? (badge.text ?: @"") : nil;
}

/// [EN] Twin of Android's `anEmptyHostPropKeepsTheFilesBadgeAndAHostValueWins`: the wrappers' empty default `badgeValues` must
///      not clear the configuration's badges; a host value wins; a tab the host badged is cleared by the host.
/// [CN] Android `anEmptyHostPropKeepsTheFilesBadgeAndAHostValueWins` 的对应测试：封装层空的默认 `badgeValues` 不能清除配置中的角标；
///      宿主的值优先；宿主显示过角标的 Tab 由宿主清除。
- (void)testAnEmptyHostValueKeepsTheFilesBadgeAndAHostValueWins {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.badgeValues = @[];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[
        @{ CYLTabBarItemTitle : @"Home", @"CYLTabBarItemBadgeValue" : @"3" },
        @{ CYLTabBarItemTitle : @"Mine", @"CYLTabBarItemBadgeValue" : @"dot" } ] };
    [self waitForTabBarControllerOf:hostView];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 0), @"3", @"the file's badge");
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 1), @"", @"the file's dot");
    hostView.badgeValues = @[ @"8" ];
    [hostView layoutIfNeeded];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 0), @"8", @"the host's value wins");
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 1), @"", @"a tab the host was given nothing for keeps the file's badge");
    hostView.badgeValues = @[];
    [hostView layoutIfNeeded];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    XCTAssertNil(CYLHostTestsBadgeText(hostView, 0), @"a tab the host badged is cleared by the host");
}

/// [EN] A tab with no icon and a title narrower than 10 pt ("A" is about 7 pt) shows its badge and its dot.
/// [CN] 没有图标且标题窄于 10 pt（"A" 约 7 pt）的 Tab 也显示角标与红点。
- (void)testABadgeShowsOnATitleNarrowerThanTenPoints {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.badgeValues = @[ @"7", @"dot" ];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"I" } ] };
    [self waitForTabBarControllerOf:hostView];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 0), @"7");
    XCTAssertEqualObjects(CYLHostTestsBadgeText(hostView, 1), @"");
}

/// [EN] Every style key reaches a tab's badge through the host view, not only color, radius and offset.
/// [CN] 通过宿主视图，所有样式键都能作用到 Tab 的角标，而不只是颜色、半径与偏移。
- (void)testHostBadgeAttributesReachTheTabButton {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.badgeAttributes = @[ @{ @"value" : @"120", @"textColor" : @"#00FF00", @"maximumNumber" : @50 } ];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ] };
    [self waitForTabBarControllerOf:hostView];
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.2]];
    UIViewController *page = hostView.tabBarController.viewControllers[0];
    id host = [page cyl_getActualBadgeSuperView];
    if ([host isKindOfClass:[UITabBarItem class]]) {
        host = [(UITabBarItem *)host cyl_getActualBadgeSuperView];
    }
    XCTAssertTrue([host isKindOfClass:[UIView class]]);
    XCTAssertEqual([(UIView *)host cyl_badgeMaximumBadgeNumber], 50);
    CGFloat red = 1, green = 0;
    [[(UIView *)host cyl_badgeTextColor] getRed:&red green:&green blue:NULL alpha:NULL];
    XCTAssertEqualWithAccuracy(red, 0, 0.01, @"#00FF00, not the default white");
    XCTAssertEqualWithAccuracy(green, 1, 0.01);
}

/// [EN] The key `cyl_loggedIn` is cached under. [CN] `cyl_loggedIn` 的缓存键。
static NSString *const CYLHostTestsLoggedInKey = @"CYLTabBarControllerLoggedIn";

- (NSDictionary *)loginConfiguration {
    return @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                            @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ],
              CYLTabBarControllerLoginRequiredTabBarItemIdentifiers : @[ @"b" ] };
}

- (void)testWithoutTheAppsLoginStateTheCachedOneIsUsedAndReported {
    BOOL saved = [NSUserDefaults.standardUserDefaults boolForKey:CYLHostTestsLoggedInKey];
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:CYLHostTestsLoggedInKey];
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSNumber *reported;
    hostView.loginStateDidChange = ^(BOOL loggedIn) {
        reported = @(loggedIn);
    };
    hostView.configuration = [self loginConfiguration];
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqualObjects(reported, @YES);
    XCTAssertTrue(hostView.loggedIn);
    XCTAssertTrue(hostView.tabBarController.cyl_loggedIn);
    [NSUserDefaults.standardUserDefaults setBool:saved forKey:CYLHostTestsLoggedInKey];
}

- (void)testTheAppsLoginStateWinsAndATabThatNeedsLoginIsRequested {
    BOOL saved = [NSUserDefaults.standardUserDefaults boolForKey:CYLHostTestsLoggedInKey];
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:CYLHostTestsLoggedInKey];
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSNumber *reported;
    __block NSString *requested;
    hostView.loginStateDidChange = ^(BOOL loggedIn) {
        reported = @(loggedIn);
    };
    hostView.didRequestLogin = ^(NSInteger index, NSString *identifier, NSString *title) {
        requested = [NSString stringWithFormat:@"%@ %@ %@", @(index), identifier, title];
    };
    hostView.loggedIn = NO;
    hostView.configuration = [self loginConfiguration];
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqualObjects(reported, @NO);
    XCTAssertFalse(tabBarController.cyl_loggedIn);
    // [EN] Logged out: the tab is not selected, the app is asked to log in. [CN] 未登录：不选中该 Tab，请求 App 登录。
    UIViewController *second = tabBarController.viewControllers[1];
    XCTAssertTrue([tabBarController cyl_interceptLoginIfNeededForViewController:second]);
    XCTAssertEqualObjects(requested, @"1 b B");
    hostView.selectedIndex = 1;
    XCTAssertEqual(tabBarController.selectedIndex, 0u);
    // [EN] Logging in applies the selection set before it; logging out there goes back to the first tab.
    // [CN] 登录后，之前设置的选中生效；在此退出登录回到第一个 Tab。
    hostView.loggedIn = YES;
    XCTAssertEqual(tabBarController.selectedIndex, 1u);
    __block NSInteger selectedIndex = -1;
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        selectedIndex = index;
    };
    hostView.loggedIn = NO;
    XCTAssertEqual(tabBarController.selectedIndex, 0u);
    XCTAssertEqual(selectedIndex, 0);
    // [EN] After a reset the next tab bar uses the cached state again. [CN] 重置后，之后创建的 TabBar 重新使用缓存的状态。
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:CYLHostTestsLoggedInKey];
    [hostView resetLoggedIn];
    hostView.configuration = nil;
    hostView.configuration = [self loginConfiguration];
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqualObjects(reported, @YES);
    [NSUserDefaults.standardUserDefaults setBool:saved forKey:CYLHostTestsLoggedInKey];
}

- (void)testALanguageTranslatesTheLibraryAndLaysARightToLeftOneOutRightToLeft {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.language = @"ar";
    hostView.configuration = [self loginConfiguration];
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqualObjects(CYLLocalizationLanguage(), @"ar");
    XCTAssertEqualObjects(CYLLocalizedString(@"加号按钮"), @"زر الإضافة");
    XCTAssertEqual(hostView.tabBarController.tabBar.semanticContentAttribute, UISemanticContentAttributeForceRightToLeft);
    // [EN] Another language builds the tab bar again, left to right. [CN] 切换语言会重新创建 TabBar，从左到右。
    CYLTabBarController *arabic = hostView.tabBarController;
    hostView.language = @"es";
    NSPredicate *rebuilt = [NSPredicate predicateWithBlock:^BOOL(CYLTabBarHostView *view, NSDictionary *bindings) {
        [view layoutIfNeeded];
        return view.tabBarController && view.tabBarController != arabic;
    }];
    [self waitForExpectations:@[ [self expectationForPredicate:rebuilt evaluatedWithObject:hostView handler:nil] ] timeout:30];
    XCTAssertEqualObjects(CYLLocalizedString(@"加号按钮"), @"Botón más");
    XCTAssertEqual(hostView.tabBarController.tabBar.semanticContentAttribute, UISemanticContentAttributeUnspecified);
    hostView.language = nil;
    XCTAssertNotEqualObjects(CYLLocalizationLanguage(), @"es");
}

- (void)testAHiddenTabBarTakesNoTouches {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.configuration = [self loginConfiguration];
    [self waitForTabBarControllerOf:hostView];
    [hostView layoutIfNeeded];
    XCTAssertGreaterThan(hostView.touchableRects.count, 0u);
    hostView.tabBarHidden = YES;
    XCTAssertTrue(hostView.tabBarController.isTabBarHidden);
    XCTAssertEqual(hostView.touchableRects.count, 0u);
    hostView.tabBarHidden = NO;
    XCTAssertFalse(hostView.tabBarController.isTabBarHidden);
    XCTAssertGreaterThan(hostView.touchableRects.count, 0u);
}

- (void)testAMemoryWarningUnloadsTheUnselectedTabsButTheOnesKeptLoaded {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.language = @"en";
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                               @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" },
                                                                               @{ CYLTabBarItemTitle : @"C", CYLTabBarItemIdentifier : @"c" },
                                                                               @{ CYLTabBarItemTitle : @"D", CYLTabBarItemIdentifier : @"d" } ],
                                CYLTabBarControllerUnloadsUnselectedViewsOnMemoryWarning : @"true",
                                CYLTabBarControllerKeepsLoadedTabBarItemIdentifiers : @"a, b" };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertTrue(tabBarController.unloadsUnselectedViewsOnMemoryWarning);
    XCTAssertEqualObjects(tabBarController.cyl_keepsLoadedTabBarItemIdentifiers, (@[ @"a", @"b" ]));
    // [EN] Load every tab but D, then select C. [CN] 加载除 D 以外的所有 Tab，然后选中 C。
    for (NSInteger index = 0; index < 3; index++) {
        hostView.selectedIndex = index;
        [tabBarController.selectedViewController loadViewIfNeeded];
    }
    hostView.selectedIndex = 2;
    NSString *report = [hostView simulateMemoryWarning];
    // [EN] The host loads every (transparent) page when it builds the tab bar, as on Android: D, never selected, is unloaded.
    // [CN] 宿主在创建 TabBar 时加载所有（透明的）页面，与 Android 相同：从未选中的 D 被卸载。
    XCTAssertEqualObjects([report stringByReplacingOccurrencesOfString:@"\n" withString:@" | "],
                          @"A: kept: shouldUnload returned NO | B: kept: shouldUnload returned NO | C: kept: selected | D: unloaded");
    hostView.selectedIndex = 0;
    [hostView simulateMemoryWarning];
    XCTAssertFalse(tabBarController.viewControllers[2].isViewLoaded);
    hostView.language = nil;
}

- (void)testTheTitleOffsetChangesAtRuntimeAndWinsOverTheConfiguration {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    NSMutableDictionary *configuration = [[self loginConfiguration] mutableCopy];
    configuration[CYLTabBarControllerTitlePositionAdjustment] = @"{0, -3.5}";
    hostView.configuration = configuration;
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqual(tabBarController.titlePositionAdjustment.vertical, -3.5);
    hostView.titlePositionAdjustment = [NSValue valueWithUIOffset:UIOffsetMake(0, 4)];
    // [EN] The same tab bar, its titles moved. [CN] 同一个 TabBar，标题已移动。
    XCTAssertEqual(hostView.tabBarController, tabBarController);
    XCTAssertEqual(tabBarController.titlePositionAdjustment.vertical, 4);
    // [EN] A tab bar built again keeps the offset set at runtime. [CN] 重新创建的 TabBar 保留运行时设置的偏移。
    hostView.configuration = nil;
    hostView.configuration = configuration;
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqual(hostView.tabBarController.titlePositionAdjustment.vertical, 4);
}

- (void)testInvalidJSONChangesNothing {
    CYLTabBarHostView *hostView = [[CYLTabBarHostView alloc] init];
    XCTAssertFalse([hostView setConfigurationJSON:@"[1, 2]"]);
    XCTAssertFalse([hostView setConfigurationJSON:@"not json"]);
    XCTAssertNil(hostView.configuration);
    XCTAssertTrue([hostView setConfigurationJSON:@"{\"CYLTabBarControllerTabBarItemsAttributes\": []}"]);
    XCTAssertNotNil(hostView.configuration);
}

- (void)testBuildsInAWindowWithEmptyPagesAndItsOwnContext {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                               @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqual(tabBarController.viewControllers.count, 2u);
    XCTAssertTrue([tabBarController.context hasPrefix:@"CYLTabBarHostView-"]);
    XCTAssertEqualObjects(tabBarController.viewControllers.firstObject.view.backgroundColor, UIColor.clearColor);
    XCTAssertEqual(tabBarController.parentViewController, self.window.rootViewController);
}

/// [EN] A light cover and its dark half follow the style the tab is shown in, also when it changes afterwards; without a dark half the light image shows; a dark half alone covers nothing. FlatDesign, whose views take the bar's style in this host-less target.
/// [CN] 浅色封面及其深色版本跟随 Tab 的显示风格，之后改变时同样跟随；没有深色版本时显示浅色图片；只有深色版本时不覆盖。使用扁平样式：在本无宿主测试目标中其视图采用 TabBar 的风格。
- (void)testADarkCoverShowsWhereTheTabIsShownDark {
    UIImage *red = CYLHostTestsColorImage(UIColor.redColor);
    UIImage *blue = CYLHostTestsColorImage(UIColor.blueColor);
    UIImage *green = CYLHostTestsColorImage(UIColor.greenColor);
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    hostView.tabCoverImages = @[ red, red, [NSNull null] ];
    hostView.tabCoverDarkImages = @[ blue, [NSNull null], blue ];
    hostView.configuration = @{
        CYLTabBarControllerStyleType : @"flatDesign",
        // [EN] With icons: the covers are applied once a tab button's icon is wider than 10 pt. [CN] 带图标：Tab 按钮的图标宽于 10 pt 后才应用封面。
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a", CYLTabBarItemImage : CYLHostTestsImage() },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b", CYLTabBarItemImage : CYLHostTestsImage() },
                                                      @{ CYLTabBarItemTitle : @"C", CYLTabBarItemIdentifier : @"c", CYLTabBarItemImage : CYLHostTestsImage() } ],
    };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertNotNil(tabBarController);
    if (!tabBarController) {
        return;
    }
    NSArray<UIViewController *> *pages = tabBarController.viewControllers;
    [self waitForCoverCount:1 ofButton:pages[1].cyl_tabButton in:tabBarController];
    [self waitForCoverCount:1 ofButton:pages[0].cyl_tabButton in:tabBarController];

    // [EN] Covers are added one at a time, some after a delay: wait before asserting one is absent. [CN] 封面逐个添加，部分带延迟：断言某个封面不存在前先等待。
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    [self assertCovers:pages[0].cyl_tabButton show:UIColor.redColor message:@"light style, paired"];
    [self assertCovers:pages[1].cyl_tabButton show:UIColor.redColor message:@"light style, no dark half"];
    XCTAssertEqual([self coversOfButton:pages[2].cyl_tabButton].count, 0u, @"a dark half alone covers nothing");

    tabBarController.tabBar.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self coverStyleTurnsDarkInside:tabBarController];
    [self assertCovers:pages[0].cyl_tabButton show:UIColor.blueColor message:@"turned dark afterwards, paired"];
    [self assertCovers:pages[1].cyl_tabButton show:UIColor.redColor message:@"turned dark, no dark half"];

    hostView.tabCoverDarkImages = @[ green ];
    [self waitForCoverOfButton:pages[0].cyl_tabButton showing:UIColor.greenColor];
    [self waitForCoverCount:1 ofButton:pages[1].cyl_tabButton in:tabBarController];
    [self assertCovers:pages[0].cyl_tabButton show:UIColor.greenColor message:@"only the dark list changed"];
    [self assertCovers:pages[1].cyl_tabButton show:UIColor.redColor message:@"a shorter dark list"];
}

/// [EN] The FlatDesign bar takes the tab bar's override, as a theme sets both. [CN] 扁平样式 TabBar 取 TabBar 的覆盖值，与主题同时设置两者一致。
- (void)coverStyleTurnsDarkInside:(CYLTabBarController *)tabBarController {
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:tabBarController.view];
    while (queue.count > 0) {
        UIView *view = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([NSStringFromClass(view.class) hasSuffix:@"CYLFlatDesignTabBar"]) {
            view.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        }
        [queue addObjectsFromArray:view.subviews];
    }
    [tabBarController.view layoutIfNeeded];
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
}

/// [EN] The cover buttons on a tab button: plain buttons with a normal image that take no touches. [CN] Tab 按钮上的封面按钮：带普通状态图片、不接收触摸的按钮。
- (NSArray<UIButton *> *)coversOfButton:(UIControl *)tabButton {
    NSMutableArray<UIButton *> *covers = [NSMutableArray array];
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithArray:tabButton.subviews];
    while (queue.count > 0) {
        UIView *view = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([view isKindOfClass:UIButton.class] && !view.userInteractionEnabled && view.accessibilityElementsHidden && [(UIButton *)view imageForState:UIControlStateNormal]) {
            [covers addObject:(UIButton *)view];
        }
        [queue addObjectsFromArray:view.subviews];
    }
    return covers;
}

- (void)waitForCoverCount:(NSUInteger)count ofButton:(UIControl *)tabButton in:(CYLTabBarController *)tabBarController {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while ([self coversOfButton:tabButton].count < count && deadline.timeIntervalSinceNow > 0) {
        [tabBarController.view layoutIfNeeded];
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
    XCTAssertGreaterThanOrEqual([self coversOfButton:tabButton].count, count, @"the tab is covered");
}

- (void)waitForCoverOfButton:(UIControl *)tabButton showing:(UIColor *)color {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (![CYLHostTestsDrawnColor([self coversOfButton:tabButton].firstObject.imageView) isEqual:CYLHostTestsDrawnColorOf(color)]
           && deadline.timeIntervalSinceNow > 0) {
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
}

/// [EN] Every cover's image view draws `color`. [CN] 每个封面的图片视图实际绘制 `color`。
- (void)assertCovers:(UIControl *)tabButton show:(UIColor *)color message:(NSString *)message {
    NSArray<UIButton *> *covers = [self coversOfButton:tabButton];
    XCTAssertGreaterThan(covers.count, 0u, @"%@: covered", message);
    for (UIButton *cover in covers) {
        XCTAssertEqualObjects(CYLHostTestsDrawnColor(cover.imageView), CYLHostTestsDrawnColorOf(color), @"%@ (trait %ld)", message, (long)cover.traitCollection.userInterfaceStyle);
    }
}

/// [EN] The default style (Liquid Glass on iOS 26 and later), built while the window is dark: the paired cover draws its dark half. A later change is not checked here. [CN] 默认样式（iOS 26 及以上为液态玻璃），在窗口为深色时构建：配对的封面绘制深色版本。此处不检查之后的切换。
- (void)testADarkCoverShowsInTheDefaultStyleBuiltWhileDark {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    hostView.tabCoverImages = @[ CYLHostTestsColorImage(UIColor.redColor) ];
    hostView.tabCoverDarkImages = @[ CYLHostTestsColorImage(UIColor.blueColor) ];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a", CYLTabBarItemImage : CYLHostTestsImage() },
                                                                               @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b", CYLTabBarItemImage : CYLHostTestsImage() } ] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertNotNil(tabBarController);
    if (!tabBarController) {
        return;
    }
    UIControl *first = tabBarController.viewControllers.firstObject.cyl_tabButton;
    [self waitForCoverCount:1 ofButton:first in:tabBarController];
    [self waitForCoverOfButton:first showing:UIColor.blueColor];
    [self assertCovers:first show:UIColor.blueColor message:@"built while dark"];
}

- (void)testSelectedIndexAndTabCallbackCountTheConfigurationTabs {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSInteger selectedIndex = -1;
    __block NSString *selectedIdentifier;
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        selectedIndex = index;
        selectedIdentifier = identifier;
    };
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                               @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ] };
    hostView.selectedIndex = 1;
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    // [EN] No plus button is configured, so there are two tabs; the context tells whose button showed up otherwise.
    // [CN] 没有配置 PlusButton，因此应为两个 Tab；否则 context 可说明出现的是谁的按钮。
    XCTAssertEqual(tabBarController.viewControllers.count, 2u, @"context %@", tabBarController.context);
    XCTAssertEqual(tabBarController.selectedIndex, 1u);
    UIViewController *first = tabBarController.viewControllers.firstObject;
    // [EN] Every tap is reported (`-tabBarController:didSelectControl:`), also again on the selected tab.
    // [CN] 每次点击都会上报（`-tabBarController:didSelectControl:`），再次点击已选中的 Tab 也会上报。
    tabBarController.selectedIndex = 0;
    [tabBarController.tabBar layoutIfNeeded];
    UIControl *button = first.cyl_tabButton;
    XCTAssertNotNil(button);
    id<CYLTabBarControllerDelegate> delegate = (id<CYLTabBarControllerDelegate>)hostView;
    [delegate tabBarController:tabBarController didSelectControl:button];
    XCTAssertEqual(selectedIndex, 0);
    XCTAssertEqualObjects(selectedIdentifier, @"a");
    selectedIndex = -1;
    [delegate tabBarController:tabBarController didSelectControl:button];
    XCTAssertEqual(selectedIndex, 0);
    // [EN] A page change alone reports nothing for a tab: the tap did. [CN] 仅页面变化不会为 Tab 上报：点击已上报。
    selectedIndex = -1;
    [(id<UITabBarControllerDelegate>)hostView tabBarController:tabBarController didSelectViewController:first];
    XCTAssertEqual(selectedIndex, -1);
}

- (void)testTheControllerKeepsItsOwnDelegateBehavior {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqual(tabBarController.delegate, (id)hostView);
    // [EN] The delegate methods the host does not handle go to the controller (e.g. the Liquid Glass lens decision).
    // [CN] 宿主未处理的 delegate 方法交给 controller（例如液态玻璃放大镜的判断）。
    SEL lens = @selector(tabBarController:shouldShowPlatterLiquidLensViewForControl:);
    XCTAssertEqual([hostView respondsToSelector:lens], [tabBarController respondsToSelector:lens]);
    XCTAssertFalse([hostView respondsToSelector:NSSelectorFromString(@"cyl_notADelegateMethod")]);
    // [EN] The controller's own `shouldSelect…`: the selected page is not selected again. [CN] controller 自己的 `shouldSelect…`：已选中的页面不会再次选中。
    XCTAssertFalse([(id<UITabBarControllerDelegate>)hostView tabBarController:tabBarController shouldSelectViewController:tabBarController.selectedViewController]);
}

- (void)testImageURLsAreLoadedBeforeTheTabBarIsBuilt {
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"cyl-host-tests-icon.png"];
    XCTAssertTrue([UIImagePNGRepresentation(CYLHostTestsImage()) writeToFile:path atomically:YES]);
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[
        @{ CYLTabBarItemTitle : @"A", CYLTabBarItemImage : [NSURL fileURLWithPath:path].absoluteString },
        @{ CYLTabBarItemTitle : @"B", CYLTabBarItemImage : @"resolved-by-the-resolver" },
    ] };
    [self waitForTabBarControllerOf:hostView];
    XCTAssertNotNil(hostView.tabBarController.viewControllers.firstObject.tabBarItem.image);
}

- (void)testImageResolverHandlesOtherValues {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSInteger calls = 0;
    hostView.imageResolver = ^UIImage *(id value) {
        calls++;
        return [value isEqual:@"custom:icon"] ? CYLHostTestsImage() : nil;
    };
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemImage : @"custom:icon" },
                                                                               @{ CYLTabBarItemTitle : @"B" } ] };
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqual(calls, 1);
    XCTAssertNotNil(hostView.tabBarController.viewControllers.firstObject.tabBarItem.image);
}

- (void)testTabsWithoutAnIdentifierStillGetPages {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ] };
    [self waitForTabBarControllerOf:hostView];
    XCTAssertEqual(hostView.tabBarController.viewControllers.count, 2u);
}

/// [EN] A controller in a window with the plus button's page selected. [CN] 放入 window 并选中 PlusButton 页面的控制器。
- (CYLTabBarController *)controllerWithSelectedPlusPage:(UIViewController *)page context:(NSString *)context plusButton:(NSDictionary *)plusButton {
    NSMutableDictionary *attributes = [@{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage(),
                                          CYLTabBarItemPageIdentifier : @"post" } mutableCopy];
    [attributes addEntriesFromDictionary:plusButton];
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : context,
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ],
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *pageAttributes) {
            return [pageIdentifier isEqualToString:@"post"] ? page : [[UIViewController alloc] init];
        },
        CYLTabBarControllerPlusButton : attributes,
    }];
    self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    self.window.rootViewController = tabBarController;
    self.window.hidden = NO;
    [self.window layoutIfNeeded];
    tabBarController.selectedViewController = page;
    return tabBarController;
}

- (void)testAPlusPageWithoutATitleTakesThePlusButtonTitle {
    UIViewController *untitled = [[UIViewController alloc] init];
    [self controllerWithSelectedPlusPage:untitled context:@"host-tests-plus-title" plusButton:@{}];
    XCTAssertEqualObjects(untitled.title, @"Post", @"the system tab of the selected plus page shows it on Liquid Glass");
    UIViewController *titled = [[UIViewController alloc] init];
    titled.title = @"Compose";
    [self controllerWithSelectedPlusPage:titled context:@"host-tests-plus-own-title" plusButton:@{}];
    XCTAssertEqualObjects(titled.title, @"Compose", @"a page's own title is kept");
}

- (void)testShowsSelectionKeepsTheLensUnderTheSelectedPlusButton {
    if (![CYLConstants isLiquidGlassActive]) {
        return;
    }
    CYLTabBarController *plain = [self controllerWithSelectedPlusPage:[[UIViewController alloc] init] context:@"host-tests-lens-default" plusButton:@{}];
    BOOL plainShows = [plain tabBarController:plain shouldShowPlatterLiquidLensViewForControl:[[UIControl alloc] init]];
    CYLTabBarController *shows = [self controllerWithSelectedPlusPage:[[UIViewController alloc] init] context:@"host-tests-lens-shows"
                                                           plusButton:@{ CYLPlusButtonShowsSelection : @YES }];
    XCTAssertTrue([shows tabBarController:shows shouldShowPlatterLiquidLensViewForControl:[[UIControl alloc] init]]);
    if (![plain.tabBar isPlusButtonLayoutCentered]) {
        XCTAssertFalse(plainShows, @"without the key: the library hides it while the plus page is selected");
    }
}

- (void)testThePlusButtonPageIsNotATabAndReportsMinusOne {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSInteger selectedIndex = 99;
    __block NSString *selectedIdentifier;
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        selectedIndex = index;
        selectedIdentifier = identifier;
    };
    hostView.configuration = @{
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ],
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Menu", CYLTabBarItemImage : CYLHostTestsImage(),
                                           CYLTabBarItemIdentifier : @"plus", CYLTabBarItemPageIdentifier : @"menu" },
    };
    hostView.selectedIndex = 1;
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    UIViewController *plusPage = [CYLPlusButton plusChildViewControllerForTabBarContext:tabBarController.context];
    XCTAssertNotNil(plusPage);
    XCTAssertEqual(tabBarController.selectedViewController.cyl_tabBarItemIdentifier, @"b");
    [(id<UITabBarControllerDelegate>)hostView tabBarController:tabBarController didSelectViewController:plusPage];
    XCTAssertEqual(selectedIndex, -1);
    XCTAssertEqualObjects(selectedIdentifier, @"plus");
}

/// [EN] A plus button that only the routed file describes: it gets the tap action, and its page reports index -1 with the page ID.
/// [CN] 只在路由文件中描述的 PlusButton：得到点击操作，其页面以页面 ID 报告下标 -1。
- (void)testThePlusButtonOfARoutedFileGetsItsTapActionAndReportsItsPageID {
    NSString *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    NSString *folder = [caches stringByAppendingPathComponent:[@"cyl-host-route-" stringByAppendingString:NSUUID.UUID.UUIDString]];
    XCTAssertTrue([NSFileManager.defaultManager createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:NULL]);
    NSString *json = @"{\"CYLTabBarControllerTabBarItemsAttributes\": [{\"CYLTabBarItemTitle\": \"A\"}, {\"CYLTabBarItemTitle\": \"B\"}], "
                     @"\"CYLTabBarControllerPlusButton\": {\"CYLTabBarItemTitle\": \"Menu\", \"CYLTabBarItemImage\": \"cyl-no-such-image\", "
                     @"\"CYLTabBarItemPageIdentifier\": \"menu\"}}";
    XCTAssertTrue([json writeToFile:[folder stringByAppendingPathComponent:@"tabbar.json"] atomically:YES encoding:NSUTF8StringEncoding error:NULL]);
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSInteger taps = 0;
    __block NSInteger selectedIndex = 99;
    __block NSString *selectedIdentifier;
    hostView.didTapPlusButton = ^{ taps++; };
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        selectedIndex = index;
        selectedIdentifier = identifier;
    };
    hostView.configuration = @{ CYLTabBarControllerConfigurationRoute : [NSString stringWithFormat:@"sandbox:Caches/%@?name=tabbar", folder.lastPathComponent] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    CYLPlusButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:tabBarController.context];
    XCTAssertNotNil(plusButton, @"an image name that resolves to nothing still gives the default image");
    CYLHostTestsTap(plusButton);
    XCTAssertEqual(taps, 1, @"the tap action is set after the routed file is read");
    UIViewController *plusPage = [CYLPlusButton plusChildViewControllerForTabBarContext:tabBarController.context];
    XCTAssertNotNil(plusPage);
    [(id<UITabBarControllerDelegate>)hostView tabBarController:tabBarController didSelectViewController:plusPage];
    XCTAssertEqual(selectedIndex, -1);
    XCTAssertEqualObjects(selectedIdentifier, @"menu");
    [NSFileManager.defaultManager removeItemAtPath:folder error:NULL];
}

- (void)testATapOnThePlusButtonReachesDidTapPlusButtonOfTheHost {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    __block NSInteger taps = 0;
    hostView.didTapPlusButton = ^{ taps++; };
    hostView.configuration = @{
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Menu", CYLTabBarItemImage : CYLHostTestsImage(), CYLTabBarItemPageIdentifier : @"menu" },
    };
    [self waitForTabBarControllerOf:hostView];
    CYLPlusButton *plusButton = [CYLPlusButton plusButtonForTabBarContext:hostView.tabBarController.context];
    CYLHostTestsTap(plusButton);
    XCTAssertEqual(taps, 1);
}

#pragma mark - Plus button registration of the host view's own context

/// [EN] Two tabs; a plus button entry when `plusButton` is given, a context when `context` is given.
/// [CN] 两个 Tab；传入 `plusButton` 时带 PlusButton 项，传入 `context` 时带 context。
static NSDictionary *CYLHostTestsPlusConfiguration(NSDictionary *plusButton, NSString *context) {
    NSMutableDictionary *configuration = [NSMutableDictionary dictionary];
    configuration[CYLTabBarControllerTabBarItemsAttributes] = @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ];
    configuration[CYLTabBarControllerPlusButton] = plusButton;
    configuration[CYLTabBarControllerContext] = context;
    return configuration;
}

static NSDictionary *CYLHostTestsPlusEntry(void) {
    return @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() };
}

/// [EN] The first plus button inside `view`. [CN] `view` 中的第一个 PlusButton。
static CYLPlusButton *CYLHostTestsPlusButtonIn(UIView *view) {
    if ([view isKindOfClass:CYLPlusButton.class]) {
        return (CYLPlusButton *)view;
    }
    for (UIView *subview in view.subviews) {
        CYLPlusButton *plusButton = CYLHostTestsPlusButtonIn(subview);
        if (plusButton) {
            return plusButton;
        }
    }
    return nil;
}

/// [EN] Runs the run loop until `condition` holds (30 seconds at most). Unlike a predicate expectation it keeps no reference to the
///      host view, so a test can release it.
/// [CN] 运行 run loop 直到 `condition` 成立（最多 30 秒）。与 predicate expectation 不同，它不持有宿主视图，测试可以将其释放。
static BOOL CYLHostTestsSpinUntil(BOOL (^condition)(void)) {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:30];
    BOOL holds = NO;
    while (!holds && limit.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            holds = condition();
            if (!holds) {
                [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
            }
        }
    }
    return holds;
}

/// [EN] Sets a new configuration and waits for the tab bar controller it builds to be laid out. [CN] 设置新配置，并等待由它创建的 TabBarController 完成布局。
- (void)rebuildHostView:(CYLTabBarHostView *)hostView configuration:(NSDictionary *)configuration {
    CYLTabBarController *previous = hostView.tabBarController;
    hostView.configuration = configuration;
    XCTAssertTrue(CYLHostTestsSpinUntil(^BOOL {
        [hostView layoutIfNeeded];
        return hostView.tabBarController != nil && hostView.tabBarController != previous;
    }));
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    [hostView layoutIfNeeded];
}

/// [EN] Builds a host view next to `sibling`, releases it and returns the context its tab bar controller had.
/// [CN] 在 `sibling` 旁创建一个宿主视图，释放它，并返回其 TabBarController 的 context。
- (NSString *)contextOfAReleasedHostViewNextTo:(UIView *)sibling configuration:(NSDictionary *)configuration {
    __weak CYLTabBarHostView *released = nil;
    NSString *context = nil;
    @autoreleasepool {
        CYLTabBarHostView *hostView = [[CYLTabBarHostView alloc] initWithFrame:sibling.frame];
        [sibling.superview addSubview:hostView];
        [self rebuildHostView:hostView configuration:configuration];
        XCTAssertNotNil(CYLHostTestsPlusButtonIn(hostView));
        context = [hostView.tabBarController.context copy];
        XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:context]);
        released = hostView;
        [hostView removeFromSuperview];
    }
    XCTAssertTrue(CYLHostTestsSpinUntil(^BOOL { return released == nil; }), @"the host view was not released");
    return context;
}

- (void)testAReleasedHostViewTakesItsPlusButtonRegistrationWithIt {
    CYLTabBarHostView *kept = [self hostViewInWindow];
    [self rebuildHostView:kept configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
    NSString *context = [self contextOfAReleasedHostViewNextTo:kept
                                                 configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
    XCTAssertNil([CYLPlusButton plusButtonForTabBarContext:context]);
    XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:kept.tabBarController.context]);
    XCTAssertNotNil(CYLHostTestsPlusButtonIn(kept));
}

- (void)testAHostViewKeepsTheRegistrationOfAContextTheConfigurationGives {
    CYLTabBarHostView *kept = [self hostViewInWindow];
    NSString *context = [self contextOfAReleasedHostViewNextTo:kept
                                                 configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), @"host-tests-own")];
    XCTAssertEqualObjects(context, @"host-tests-own");
    XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:@"host-tests-own"]);
    // [EN] Nor does a configuration without a plus button take it back. [CN] 不带 PlusButton 的配置也不会收回它。
    [self rebuildHostView:kept configuration:CYLHostTestsPlusConfiguration(nil, @"host-tests-own")];
    XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:@"host-tests-own"]);
    [CYLPlusButton removePlusButtonForTabBarContext:@"host-tests-own"];
}

- (void)testAConfigurationWithoutAPlusButtonTakesTheEarlierOneBack {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
    NSString *context = hostView.tabBarController.context;
    XCTAssertNotNil(CYLHostTestsPlusButtonIn(hostView));
    // [EN] A rebuild with a plus button keeps one. [CN] 带 PlusButton 的重建仍保留 PlusButton。
    [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
    XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:context]);
    XCTAssertNotNil(CYLHostTestsPlusButtonIn(hostView));
    // [EN] No entry, an empty one and one without an image each register nothing. [CN] 没有该项、空项、没有图片的项都不注册任何内容。
    for (NSDictionary *entry in @[ (id)NSNull.null, @{}, @{ CYLTabBarItemTitle : @"Post" } ]) {
        [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
        XCTAssertNotNil(CYLHostTestsPlusButtonIn(hostView));
        NSDictionary *plusButton = [entry isKindOfClass:NSDictionary.class] ? entry : nil;
        [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(plusButton, nil)];
        XCTAssertNil([CYLPlusButton plusButtonForTabBarContext:context], @"entry: %@", entry);
        XCTAssertNil(CYLHostTestsPlusButtonIn(hostView), @"entry: %@", entry);
    }
    // [EN] A recycled React Native view: the configuration is cleared, then another one set. [CN] 回收的 React Native 视图：先清空配置，再设置另一份。
    [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(CYLHostTestsPlusEntry(), nil)];
    hostView.configuration = nil;
    [self rebuildHostView:hostView configuration:CYLHostTestsPlusConfiguration(nil, nil)];
    XCTAssertNil([CYLPlusButton plusButtonForTabBarContext:context]);
    XCTAssertNil(CYLHostTestsPlusButtonIn(hostView));
}

- (void)testPreferredHeightIncludesTheOverflowWhenAsked {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.heightIncludesOverflow = YES;
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ] };
    [self waitForTabBarControllerOf:hostView];
    [hostView setNeedsLayout];
    [hostView layoutIfNeeded];
    CGFloat barHeight = CGRectGetHeight(hostView.tabBarController.tabBar.frame);
    XCTAssertGreaterThan(barHeight, 0);
    XCTAssertGreaterThanOrEqual(hostView.preferredHeight, ceil(barHeight + 8));
}

- (void)testTransparentStripPassesTouchesExceptOnThePlusButton {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    hostView.heightIncludesOverflow = YES;
    __block NSInteger changes = 0;
    hostView.touchableRectsDidChange = ^(NSArray<NSValue *> *rects) {
        changes++;
    };
    XCTAssertEqual(hostView.touchableRects.count, 0u);
    hostView.configuration = @{
        CYLTabBarControllerContext : @"host-tests-strip",
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
        // [EN] A 90 pt background image, as in Example-PAG: it rises above the bar. [CN] 90 pt 的背景图，与 Example-PAG 相同：高出 TabBar。
        CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Menu",
                                           CYLPlusButtonBackgroundImage : [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(90, 90)]
                                               imageWithActions:^(UIGraphicsImageRendererContext *context) {
                                                   [UIColor.blueColor setFill];
                                                   [context fillRect:CGRectMake(0, 0, 90, 90)];
                                               }] },
    };
    [self waitForTabBarControllerOf:hostView];
    [hostView setNeedsLayout];
    [hostView layoutIfNeeded];
    XCTAssertEqual(hostView.touchableRects.count, 2u);
    XCTAssertGreaterThan(changes, 0);
    // [EN] Without both rects the lines below would crash the test process. [CN] 缺少任一矩形时，下面的代码会使测试进程崩溃。
    if (hostView.touchableRects.count != 2) {
        return;
    }
    CGRect bar = hostView.touchableRects[0].CGRectValue;
    CGRect plus = hostView.touchableRects[1].CGRectValue;
    XCTAssertTrue(CGRectEqualToRect(bar, [hostView.tabBarController.tabBar convertRect:hostView.tabBarController.tabBar.bounds toView:hostView]));
    XCTAssertGreaterThan(CGRectGetWidth(plus), 0);
    // [EN] Above the bar, away from the plus button: the views below get the touch. [CN] TabBar 上方、PlusButton 之外：触摸交给下方的视图。
    CGPoint strip = CGPointMake(2, CGRectGetMinY(bar) - 2);
    XCTAssertTrue(CGRectContainsPoint(hostView.bounds, strip));
    XCTAssertNil([hostView hitTest:strip withEvent:nil]);
    XCTAssertNotNil([hostView hitTest:CGPointMake(CGRectGetMidX(bar), CGRectGetMidY(bar)) withEvent:nil]);
    // [EN] The plus button's part above the bar, inside this view: the plus button. [CN] PlusButton 位于 TabBar 上方、本视图内的部分：命中 PlusButton。
    UIView *plusButton = [CYLPlusButton plusButtonForTabBarContext:@"host-tests-strip"];
    XCTAssertLessThan(CGRectGetMinY(plus), CGRectGetMinY(bar));
    UIView *hit = [hostView hitTest:CGPointMake(CGRectGetMidX(plus), (CGRectGetMinY(plus) + CGRectGetMinY(bar)) / 2) withEvent:nil];
    XCTAssertTrue([hit isDescendantOfView:plusButton], @"%@", hit);
    // [EN] A taller view (Flutter sets the preferred height) moves the bar down: the rects follow in the same layout pass.
    // [CN] 视图变高（Flutter 设置所需高度）会让 TabBar 下移：矩形在同一次布局中随之更新。
    CGRect frame = hostView.frame;
    frame.size.height += 40;
    hostView.frame = frame;
    [hostView layoutIfNeeded];
    XCTAssertEqualWithAccuracy(CGRectGetMinY(hostView.touchableRects[0].CGRectValue), CGRectGetMinY(bar) + 40, 0.5);
    XCTAssertEqualWithAccuracy(CGRectGetMinY(hostView.touchableRects[1].CGRectValue), CGRectGetMinY(plus) + 40, 0.5);
    // [EN] Without the overflow, the whole view takes touches, as before. [CN] 不含高出部分时，整个视图接收触摸，与以前相同。
    hostView.heightIncludesOverflow = NO;
    XCTAssertNotNil([hostView hitTest:strip withEvent:nil]);
}

#pragma mark - Skins, images and FlatDesign badges

- (void)testASkinOfAnEarlierConfigurationIsReplacedButTheAppsOwnSkinStays {
    // [EN] A manager of its own each run: managers are shared by name and remember the app's choice (-test-iterations).
    // [CN] 每次运行使用自己的管理器：管理器按名称共享并记住 App 的选择（-test-iterations）。
    NSString *managerName = [@"host-tests-skins-" stringByAppendingString:NSUUID.UUID.UUIDString];
    NSDictionary * (^configuration)(NSString *) = ^NSDictionary *(NSString *skin) {
        return @{
            CYLTabBarControllerContext : [@"host-tests-skins-" stringByAppendingString:skin],
            CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" } ],
            CYLTabBarControllerThemes : @{ skin : @{ CYLTabBarItemSelectedTitleColor : @"#FF0000" } },
            CYLTabBarControllerThemeManagerName : managerName,
        };
    };
    CYLThemeManager *manager = [CYLThemeManagerCenter themeManagerWithName:managerName];
    (void)[CYLTabBarController tabBarControllerWithConfiguration:configuration(@"Default")];
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"Default");
    (void)[CYLTabBarController tabBarControllerWithConfiguration:configuration(@"Christmas")];
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"Christmas", @"a skin only an earlier configuration had is not kept");
    [manager addThemeIdentifier:@"App" theme:[[NSObject alloc] init]];
    manager.currentThemeIdentifier = @"App";
    (void)[CYLTabBarController tabBarControllerWithConfiguration:configuration(@"Ocean")];
    XCTAssertEqualObjects(manager.currentThemeIdentifier, @"App", @"a skin the app chose stays");
}

- (void)testImagesLoadedFromValuesAreDrawnAsTheyAre {
    UIImage *image = CYLHostTestsImage();
    XCTAssertEqual(image.renderingMode, UIImageRenderingModeAutomatic);
    UIImage *loaded = [CYLTabBarHostView imageForValue:@"file:///icon.png" resolver:^UIImage *(id value) { return image; }];
    XCTAssertEqual(loaded.renderingMode, UIImageRenderingModeAlwaysOriginal, @"full color icons keep their colors, as image names");
    UIImage *template = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    UIImage *kept = [CYLTabBarHostView imageForValue:@"file:///icon.png" resolver:^UIImage *(id value) { return template; }];
    XCTAssertEqual(kept.renderingMode, UIImageRenderingModeAlwaysTemplate, @"a rendering mode chosen by the resolver stays");
}

- (void)testFlatDesignBadgesOfPagesOutsideANavigationControllerGoOnTheFlatButtons {
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerContext : @"host-tests-flat-badges",
        CYLTabBarControllerStyleType : @"flatDesign",
        CYLTabBarControllerPageResolver : ^UIViewController *(NSString *pageIdentifier, NSDictionary *attributes) {
            return [[UIViewController alloc] init];
        },
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a", CYLTabBarItemImage : CYLHostTestsImage() },
                                                      @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b", CYLTabBarItemImage : CYLHostTestsImage() } ],
    }];
    if (tabBarController.tabBarStyleType != CYLTabBarStyleTypeFlatDesign) {
        return;
    }
    self.window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    self.window.rootViewController = tabBarController;
    self.window.hidden = NO;
    [self.window layoutIfNeeded];
    UIViewController *page = tabBarController.viewControllers[1];
    XCTAssertNil(page.navigationController);
    id host = [page cyl_getActualBadgeSuperView];
    XCTAssertTrue([host isKindOfClass:[UIView class]]);
    UIView *ancestor = host;
    while (ancestor && ![ancestor isKindOfClass:[CYLFlatDesignTabBar class]]) {
        ancestor = ancestor.superview;
    }
    XCTAssertNotNil(ancestor, @"the badge sits on a visible flat button, not on the hidden system tab button");
}

/// [EN] A tap as it runs (the delegate's should-select, then the selection, then didSelectViewController, then the tab button's
///      own action): the callback reports the tapped tab, not the one selected before (CYLSearchViewController's React Native
///      report, 2026-11-19). On Liquid Glass the selection reports it; the classic bar reports it from the button's action.
/// [CN] 按实际顺序模拟点击（代理的 should-select、修改选中、didSelectViewController、Tab 按钮自己的事件）：回调上报被点击的 Tab，而不是之前选中的
///      Tab（CYLSearchViewController 的 React Native 报告，2026-11-19）。液态玻璃下由修改选中上报；经典 TabBar 由按钮事件上报。
- (void)testATapAsUIKitRunsItReportsTheTappedTab {
    CYLTabBarHostView *hostView = [self hostViewInWindow];
    NSMutableArray<NSNumber *> *reported = [NSMutableArray array];
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        [reported addObject:@(index)];
    };
    hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                               @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqual(tabBarController.selectedIndex, 0u);
    [tabBarController.tabBar layoutIfNeeded];
    UIViewController *second = tabBarController.viewControllers[1];
    id<UITabBarControllerDelegate> delegate = tabBarController.delegate;
    XCTAssertNotNil(delegate);
    [reported removeAllObjects];
    if ([delegate tabBarController:tabBarController shouldSelectViewController:second]) {
        tabBarController.selectedViewController = second;
        if ([delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) {
            [delegate tabBarController:tabBarController didSelectViewController:second];
        }
        // [EN] The controller's actions on the button (none on Liquid Glass), run here after the selection: they assume UIKit
        //      selected the tab first and report nothing otherwise (issue #232). Called directly, as
        //      `sendActionsForControlEvents:` delivers nothing without a `UIApplication`.
        // [CN] 按钮上由 controller 添加的事件（液态玻璃下没有），这里在选中之后执行：它们假定 UIKit 已先选中该 Tab，否则什么也不上报
        //      （issue #232）。直接调用，因为没有 `UIApplication` 时 `sendActionsForControlEvents:` 什么也不派发。
        UIControl *button = second.cyl_tabButton;
        for (NSString *action in [button actionsForTarget:tabBarController forControlEvent:UIControlEventTouchUpInside]) {
            SEL selector = NSSelectorFromString(action);
            ((void (*)(id, SEL, id))[tabBarController methodForSelector:selector])(tabBarController, selector, button);
        }
    }
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
    XCTAssertEqual(tabBarController.selectedIndex, 1u);
    XCTAssertTrue(reported.count > 0, @"the tap is reported");
    XCTAssertEqualObjects(reported.lastObject, @1, @"reported %@: the tapped tab, not the old one", reported);
    XCTAssertFalse([reported containsObject:@0], @"never the tab selected before: %@", reported);
}

/// [EN] The same tap after a host with a plus button was freed: the plus button stayed registered under that host's context, so a host
///      that takes the context (as a reused address did) gets an extra placeholder tab and the tap on tab 1 is refused.
/// [CN] 宿主带 PlusButton 被释放之后的同一次点击：该宿主的 context 下仍登记着 PlusButton，因此取得该 context 的宿主（如同被复用的地址）
///      会多出一个占位 Tab，于是对 Tab 1 的点击被拒绝。
- (void)testATapAsUIKitReportsTheTappedTabAfterAFreedHostLeftAPlusButton {
    NSString *freedContext = nil;
    __weak CYLTabBarHostView *weakFreed = nil;
    @autoreleasepool {
        CYLTabBarHostView *freed = [self hostViewInWindow];
        freed.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
                                 CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() } };
        [self waitForTabBarControllerOf:freed];
        freedContext = freed.tabBarController.context;
        weakFreed = freed;
        [freed removeFromSuperview];
        self.window.hidden = YES;
        self.window = nil;
    }
    XCTAssertNil(weakFreed, @"the first host is freed");

    CYLTabBarHostView *hostView = [self hostViewInWindow];
    NSMutableArray<NSNumber *> *reported = [NSMutableArray array];
    hostView.didSelectTab = ^(NSInteger index, NSString *identifier) {
        [reported addObject:@(index)];
    };
    hostView.configuration = @{ CYLTabBarControllerContext : freedContext,
                                CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A", CYLTabBarItemIdentifier : @"a" },
                                                                              @{ CYLTabBarItemTitle : @"B", CYLTabBarItemIdentifier : @"b" } ] };
    [self waitForTabBarControllerOf:hostView];
    CYLTabBarController *tabBarController = hostView.tabBarController;
    XCTAssertEqual(tabBarController.selectedIndex, 0u);
    [tabBarController.tabBar layoutIfNeeded];
    UIViewController *second = tabBarController.viewControllers[1];
    id<UITabBarControllerDelegate> delegate = tabBarController.delegate;
    XCTAssertNotNil(delegate);
    [reported removeAllObjects];
    if ([delegate tabBarController:tabBarController shouldSelectViewController:second]) {
        tabBarController.selectedViewController = second;
        if ([delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) {
            [delegate tabBarController:tabBarController didSelectViewController:second];
        }
    }
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
    XCTAssertEqual(tabBarController.selectedIndex, 1u, @"view controllers: %@", tabBarController.viewControllers);
    XCTAssertTrue(reported.count > 0, @"the tap is reported");
    XCTAssertEqualObjects(reported.lastObject, @1, @"reported %@: the tapped tab, not the old one", reported);
    XCTAssertFalse([reported containsObject:@0], @"never the tab selected before: %@", reported);
    // [EN] The second host was given the freed host's context, which is not its own, so its deinit does not remove that context's plus button.
    //      At this head the freed host's deinit already removed the entry and the second configuration has no plus button, so this call does nothing;
    //      it matters only when the deinit removal is reverted.
    // [CN] 第二个宿主被赋予了已释放宿主的 context（该 context 并非它自己的），因此它的 deinit 不会移除该 context 的 PlusButton。当前版本中，已释放宿主的 deinit
    //      已移除该登记，且第二个配置没有 PlusButton，因此此调用不起作用；只有 deinit 的移除被还原时它才有意义。
    [hostView removeFromSuperview];
    [CYLPlusButton removePlusButtonForTabBarContext:freedContext];
    self.window.hidden = YES;
    self.window = nil;
}

/// [EN] Freeing a host created later leaves a host that is still alive with its plus button and its tabs working.
/// [CN] 释放较晚创建的宿主后，仍然存活的宿主保留其 PlusButton，且其 Tab 照常工作。
- (void)testAFreedHostLeavesALiveHostWorking {
    UIWindow *liveWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
    UIViewController *liveRoot = [[UIViewController alloc] init];
    liveWindow.rootViewController = liveRoot;
    [liveWindow makeKeyAndVisible];
    CYLTabBarHostView *liveHost = [[CYLTabBarHostView alloc] initWithFrame:CGRectMake(0, 744, 390, 100)];
    [liveRoot.view addSubview:liveHost];
    liveHost.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
                                CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() } };
    [self waitForTabBarControllerOf:liveHost];
    NSString *liveContext = liveHost.tabBarController.context;
    CYLTabBarController *tabBarController = liveHost.tabBarController;
    NSUInteger tabCount = tabBarController.viewControllers.count;

    __weak CYLTabBarHostView *weakLater = nil;
    @autoreleasepool {
        CYLTabBarHostView *laterHost = [self hostViewInWindow];
        weakLater = laterHost;
        laterHost.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
                                     CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() } };
        [self waitForTabBarControllerOf:laterHost];
        XCTAssertNotEqualObjects(laterHost.tabBarController.context, liveContext, @"each host has its own context");
        [laterHost removeFromSuperview];
        self.window.hidden = YES;
        self.window = nil;
    }

    XCTAssertNil(weakLater, @"the later host is freed, so a leaked host fails here");
    XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:liveContext], @"the live host keeps its plus button");
    XCTAssertEqual(tabBarController.viewControllers.count, tabCount, @"the live host keeps its tabs");
    NSUInteger last = tabCount - 1;
    UIViewController *lastTab = tabBarController.viewControllers[last];
    id<UITabBarControllerDelegate> delegate = tabBarController.delegate;
    XCTAssertNotNil(delegate);
    if ([delegate tabBarController:tabBarController shouldSelectViewController:lastTab]) {
        tabBarController.selectedViewController = lastTab;
        if ([delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)]) {
            [delegate tabBarController:tabBarController didSelectViewController:lastTab];
        }
    }
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]];
    XCTAssertEqual(tabBarController.selectedIndex, last, @"the live host takes its last tab: %@", tabBarController.viewControllers);
    [liveHost removeFromSuperview];
    liveWindow.hidden = YES;
}

/// [EN] A freed host leaves no plus button registered under its context.
/// [CN] 宿主释放后，其 context 下不再留有 PlusButton 登记。
- (void)testAFreedHostLeavesNoPlusButtonBehind {
    NSString *context = nil;
    __weak CYLTabBarHostView *weakHost = nil;
    @autoreleasepool {
        CYLTabBarHostView *hostView = [self hostViewInWindow];
        hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
                                    CYLTabBarControllerPlusButton : @{ CYLTabBarItemTitle : @"Post", CYLTabBarItemImage : CYLHostTestsImage() } };
        [self waitForTabBarControllerOf:hostView];
        context = hostView.tabBarController.context;
        weakHost = hostView;
        XCTAssertNotNil([CYLPlusButton plusButtonForTabBarContext:context], @"the plus button is registered while the host lives");
        [hostView removeFromSuperview];
        self.window.hidden = YES;
        self.window = nil;
    }
    XCTAssertNil(weakHost, @"the host is freed");
    XCTAssertNil([CYLPlusButton plusButtonForTabBarContext:context], @"its plus button is not left registered");
}

/// [EN] Hosts that are created and freed one after another each get a context of their own.
/// [CN] 逐个创建并释放的宿主，每个都得到自己的 context。
- (void)testEveryHostGetsItsOwnTabBarContext {
    NSMutableSet<NSString *> *contexts = [NSMutableSet set];
    for (NSInteger i = 0; i < 10; i++) {
        @autoreleasepool {
            CYLTabBarHostView *hostView = [self hostViewInWindow];
            hostView.configuration = @{ CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ] };
            [self waitForTabBarControllerOf:hostView];
            NSString *context = hostView.tabBarController.context;
            // [EN] Not the host's address, whether or not the allocator reuses it.
            // [CN] 不是宿主的地址，与内存是否被复用无关。
            NSString *address = [NSString stringWithFormat:@"%lx", (unsigned long)(uintptr_t)hostView];
            XCTAssertFalse([context containsString:address], @"the context is not the address %@: %@", address, context);
            [contexts addObject:context];
            [hostView removeFromSuperview];
            self.window.hidden = YES;
            self.window = nil;
        }
    }
    XCTAssertEqual(contexts.count, 10u, @"ten hosts, ten contexts: %@", contexts);
}

@end
