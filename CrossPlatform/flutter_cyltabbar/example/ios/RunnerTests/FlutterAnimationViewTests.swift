import CYLAnimatedItem
import Flutter
import ObjectiveC
import UIKit
import XCTest

// [EN] Native unit tests of the Flutter iOS animation view (`CYLFlutterAnimationView`, FlutterCyltabbarPlugin.m): `selected`,
//      `playing`, the restart token and `drivesAnimationPlayback`, through the same method channel calls the Dart widget
//      sends. The animation library is replaced by a fake factory and player, so the tests count what the bridge asks the
//      player to do; they say nothing about what Lottie, PAG, SVGA or Rive draw (docs/Animated-Item.md).
// [CN] Flutter iOS 动画视图（`CYLFlutterAnimationView`，FlutterCyltabbarPlugin.m）的原生单元测试：`selected`、`playing`、重播 token
//      与 `drivesAnimationPlayback`，通过 Dart 组件发送的同样的 method channel 调用。动画库由假工厂与假播放器代替，因此测试统计的是桥接
//      要求播放器做了什么，不涉及 Lottie、PAG、SVGA、Rive 实际绘制什么（见 docs/Animated-Item.md）。

// MARK: - Fakes 假对象

/// [EN] A player that counts what it is asked. [CN] 统计被要求做了什么的播放器。
private final class CYLFakeBridgePlayer: NSObject, CYLTabBarItemAnimationPlayer {
  weak var animationView: UIView?
  var playCount = 0
  var stopCount = 0
  var speedSetCount = 0
  var loopsSetCount = 0
  @objc var progress: CGFloat = 0
  @objc var animationSpeed: CGFloat = 0 { didSet { speedSetCount += 1 } }
  @objc var loops = false { didSet { loopsSetCount += 1 } }
  @objc var isPlaying = false
  @objc var onEnded: (() -> Void)?

  func play() {
    playCount += 1
    isPlaying = true
  }

  func showLastFrame() {}

  func stop() {
    stopCount += 1
    isPlaying = false
  }
}

/// [EN] Makes one view and one player for any URL. [CN] 为任意 URL 创建一个视图与一个播放器。
private final class CYLFakeBridgeFactory: NSObject, CYLTabBarItemAnimationViewMaking {
  var madePlayer: CYLFakeBridgePlayer?
  var view: UIView?

  func animationView(url _: URL, size: CGSize, contentMode _: UIView.ContentMode) -> UIView? {
    let made = UIView(frame: CGRect(x: 0, y: 0, width: size.width, height: size.height))
    view = made
    madePlayer = CYLFakeBridgePlayer()
    madePlayer?.animationView = made
    return made
  }

  func player(for view: UIView?) -> CYLTabBarItemAnimationPlayer? {
    view === self.view ? madePlayer : nil
  }

  func isAnimationView(_ view: UIView?) -> Bool {
    view != nil && view === self.view
  }
}

/// [EN] A messenger that records the method names the native view calls on the Dart side. [CN] 记录原生视图调用 Dart 端的方法名的 messenger。
private final class CYLFakeMessenger: NSObject, FlutterBinaryMessenger {
  var sentMethods: [String] = []
  var sentCalls: [FlutterMethodCall] = []

  func send(onChannel _: String, message: Data?) {
    guard let message = message else { return }
    let call = FlutterStandardMethodCodec.sharedInstance().decodeMethodCall(message)
    sentMethods.append(call.method)
    sentCalls.append(call)
  }

  func send(onChannel channel: String, message: Data?, binaryReply _: FlutterBinaryReply?) {
    send(onChannel: channel, message: message)
  }

  func setMessageHandlerOnChannel(_: String, binaryMessageHandler _: FlutterBinaryMessageHandler?) -> FlutterBinaryMessengerConnection {
    1
  }

  func cleanUpConnection(_: FlutterBinaryMessengerConnection) {}
}

/// [EN] Only `messenger` is read from the registrar by the animation view. [CN] 动画视图只读取 registrar 的 `messenger`。
private final class CYLFakeRegistrar: NSObject {
  let fakeMessenger = CYLFakeMessenger()

  @objc func messenger() -> FlutterBinaryMessenger {
    fakeMessenger
  }
}

/// [EN] The private class under test, called by selector only. [CN] 被测试的私有类，仅按选择器调用。
@objc private protocol CYLFlutterAnimationViewUnderTest: NSObjectProtocol {
  @objc(handleMethodCall:result:)
  func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult)
}

// MARK: - Tests 测试

final class FlutterAnimationViewTests: XCTestCase {
  private var bridge: CYLFlutterAnimationViewUnderTest!
  private var registrar: CYLFakeRegistrar!
  private var factory: CYLFakeBridgeFactory!
  private var item: NSObject!

  override func setUp() {
    super.setUp()
    factory = CYLFakeBridgeFactory()
  }

  /// [EN] A bridge made with `arguments`, the fake factory in place, without a source yet. [CN] 用 `arguments` 创建桥接，已换上假工厂，尚无 source。
  private func makeBridge(arguments: [String: Any]) throws {
    let bridgeClass: AnyClass = try XCTUnwrap(
      NSClassFromString("CYLFlutterAnimationView"),
      "CYLFlutterAnimationView is linked into the host app only when CYLAnimatedItem is in the build")
    registrar = CYLFakeRegistrar()
    // [EN] `alloc` and the initializer by selector: the class is private to the plugin. `alloc` returns +1, `init` consumes it and
    //      returns +1. [CN] 按选择器调用 `alloc` 与初始化方法（该类是插件私有的）。`alloc` 返回 +1，`init` 消费它并返回 +1。
    typealias Initializer = @convention(c) (Unmanaged<AnyObject>, Selector, CGRect, Int64, NSDictionary, AnyObject) -> Unmanaged<AnyObject>
    let selector = NSSelectorFromString("initWithFrame:viewId:arguments:registrar:")
    let method = try XCTUnwrap(class_getInstanceMethod(bridgeClass, selector))
    let initializer = unsafeBitCast(method_getImplementation(method), to: Initializer.self)
    let allocated: Unmanaged<AnyObject> = try XCTUnwrap((bridgeClass as AnyObject).perform(NSSelectorFromString("alloc")))
    let made = initializer(allocated, selector, CGRect(x: 0, y: 0, width: 40, height: 40), 7, arguments as NSDictionary, registrar)
      .takeRetainedValue()
    let object = try XCTUnwrap(made as? NSObject)
    bridge = unsafeBitCast(object, to: CYLFlutterAnimationViewUnderTest.self)
    item = try XCTUnwrap(object.value(forKey: "_item") as? NSObject)
    item.setValue(factory, forKey: "animationSource")
  }

  private func callMethod(_ method: String, argument: Any?) {
    let answered = expectation(description: method)
    bridge.handleMethodCall(FlutterMethodCall(methodName: method, arguments: argument)) { result in
      XCTAssertNil(result, method)
      answered.fulfill()
    }
    wait(for: [answered], timeout: 1)
  }

  /// [EN] Sets the source and waits for the main queue turn that reports `onAnimationLoaded`. [CN] 设置 source，并等待报告 `onAnimationLoaded` 的主队列循环。
  private func loadSource() {
    callMethod("setSource", argument: "https://example.com/icon.fake")
    XCTAssertNotNil(factory.madePlayer, "the item asked the factory for the animation")
    spinMainQueue()
  }

  private func spinMainQueue() {
    let turn = expectation(description: "main queue turn")
    DispatchQueue.main.async { turn.fulfill() }
    wait(for: [turn], timeout: 1)
  }

  private func value(_ key: String) -> Any? {
    item.value(forKey: key)
  }

  private func number(_ key: String) -> NSNumber? {
    value(key) as? NSNumber
  }

  private func flag(_ key: String) -> Bool {
    number(key)?.boolValue ?? false
  }

  private func double(_ key: String) -> Double {
    number(key)?.doubleValue ?? 0
  }

  private func restartToken() -> Int {
    number("animationRestartToken")?.intValue ?? 0
  }

  func testItemReportsLoadedThroughTheChannel() throws {
    try makeBridge(arguments: [:])
    loadSource()
    XCTAssertTrue(registrar.fakeMessenger.sentMethods.contains("onAnimationLoaded"))
  }

  func testSelectedPlaysAndUnselectedRestsWhenTheBridgeDrivesPlayback() throws {
    try makeBridge(arguments: [:])
    XCTAssertEqual(number("drivesAnimationPlayback"), true as NSNumber, "the default is true")
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertEqual(player.playCount, 0, "unselected: nothing plays")
    callMethod("setSelected", argument: true)
    XCTAssertEqual(number("selected"), true as NSNumber)
    XCTAssertEqual(player.playCount, 1)
    XCTAssertTrue(player.isPlaying)
    callMethod("setSelected", argument: false)
    XCTAssertEqual(number("selected"), false as NSNumber)
    XCTAssertFalse(player.isPlaying, "unselected stops")
    XCTAssertEqual(player.progress, 0, accuracy: 0.0001, "and rests at the resting progress")
  }

  func testASelectedItemThatBecomesReadyPlays() throws {
    try makeBridge(arguments: ["selected": true])
    loadSource()
    XCTAssertEqual(factory.madePlayer?.playCount, 1, "selected at creation, played once the animation is in place")
  }

  func testPlayingDrivesThePlayerAndBlocksTheSelectionRule() throws {
    try makeBridge(arguments: [:])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    // [EN] Loading an unselected item already rested it once (the selection rule), so count from here.
    // [CN] 加载未选中的条目时已让它静止过一次（选中规则），因此从这里开始计数。
    let stopsAtStart = player.stopCount
    callMethod("setPlaying", argument: true)
    XCTAssertEqual(player.playCount, 1)
    XCTAssertEqual(number("selected"), false as NSNumber)
    callMethod("setSelected", argument: false)
    XCTAssertEqual(player.stopCount, stopsAtStart, "playing true: the selection rule does not stop it")
    callMethod("setSelected", argument: true)
    XCTAssertEqual(player.playCount, 1, "nor play it again")
    callMethod("setPlaying", argument: false)
    XCTAssertEqual(player.stopCount, stopsAtStart + 1)
    XCTAssertFalse(player.isPlaying)
  }

  func testTheRestartTokenAtCreationIsNotARestart() throws {
    try makeBridge(arguments: ["animationRestartToken": 5])
    loadSource()
    XCTAssertEqual(restartToken(), 0)
    XCTAssertEqual(factory.madePlayer?.playCount, 0)
    callMethod("setAnimationRestartToken", argument: 5)
    XCTAssertEqual(restartToken(), 0, "the same token again is not a restart")
  }

  func testAChangedRestartTokenRestartsExactlyOnce() throws {
    try makeBridge(arguments: ["animationRestartToken": 5])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    callMethod("setAnimationRestartToken", argument: 6)
    XCTAssertEqual(restartToken(), 1)
    XCTAssertEqual(player.playCount, 1)
    XCTAssertEqual(player.progress, 0, accuracy: 0.0001, "a restart plays from progress 0")
    callMethod("setAnimationRestartToken", argument: 6)
    XCTAssertEqual(restartToken(), 1)
    XCTAssertEqual(player.playCount, 1)
    callMethod("setAnimationRestartToken", argument: 7)
    XCTAssertEqual(restartToken(), 2)
    XCTAssertEqual(player.playCount, 2)
  }

  func testSpeedAndLoopsReachThePlayerOnlyWhenTheBridgeDrivesPlayback() throws {
    try makeBridge(arguments: [:])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    callMethod("setAnimationSpeed", argument: 2)
    callMethod("setAnimationLoops", argument: true)
    XCTAssertEqual(player.animationSpeed, 2, accuracy: 0.0001)
    XCTAssertTrue(player.loops)
    callMethod("setDrivesAnimationPlayback", argument: false)
    let speedSets = player.speedSetCount
    let loopsSets = player.loopsSetCount
    callMethod("setAnimationSpeed", argument: 3)
    callMethod("setAnimationLoops", argument: false)
    XCTAssertEqual(player.speedSetCount, speedSets, "host-driven: the speed is not pushed")
    XCTAssertEqual(player.loopsSetCount, loopsSets, "host-driven: the loops are not pushed")
    XCTAssertEqual(player.animationSpeed, 2, accuracy: 0.0001)
    XCTAssertTrue(player.loops)
  }

  func testHostDrivenSelectionDoesNotPlayButPlayingAndRestartStillDo() throws {
    try makeBridge(arguments: ["drivesAnimationPlayback": false, "selected": true])
    XCTAssertEqual(number("drivesAnimationPlayback"), false as NSNumber)
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertEqual(player.playCount, 0, "host-driven: a selected item that becomes ready does not play")
    callMethod("setSelected", argument: false)
    callMethod("setSelected", argument: true)
    XCTAssertEqual(player.playCount, 0, "host-driven: selection does not play")
    XCTAssertEqual(player.stopCount, 0, "nor stop")
    callMethod("setPlaying", argument: true)
    XCTAssertEqual(player.playCount, 1, "playing still plays on the host's request")
    callMethod("setPlaying", argument: false)
    XCTAssertEqual(player.stopCount, 1)
    callMethod("play", argument: nil)
    XCTAssertEqual(player.playCount, 2, "the play command reaches the player")
    callMethod("setAnimationRestartToken", argument: 1)
    XCTAssertEqual(player.playCount, 3, "a restart still plays")
    XCTAssertEqual(restartToken(), 1)
  }

  func testSwitchingBackToTheBridgeAppliesTheSelectionRuleAgain() throws {
    try makeBridge(arguments: ["drivesAnimationPlayback": false])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    callMethod("setSelected", argument: true)
    XCTAssertEqual(player.playCount, 0)
    callMethod("setDrivesAnimationPlayback", argument: true)
    callMethod("setSelected", argument: false)
    callMethod("setSelected", argument: true)
    XCTAssertEqual(player.playCount, 1)
  }

  func testThePlayCommandAndStopAtProgressReachThePlayer() throws {
    try makeBridge(arguments: ["drivesAnimationPlayback": false])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    callMethod("play", argument: nil)
    XCTAssertEqual(player.playCount, 1)
    callMethod("stopAtProgress", argument: 0.5)
    XCTAssertEqual(player.stopCount, 1)
    XCTAssertEqual(player.progress, 0.5, accuracy: 0.0001)
  }

  func testTheEndOfAPlayOncePassIsForwardedEvenWhenHostDriven() throws {
    try makeBridge(arguments: ["drivesAnimationPlayback": false])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertNotNil(player.onEnded, "the item owns the player's end callback")
    callMethod("setPlaying", argument: true)
    player.onEnded?()
    spinMainQueue()
    XCTAssertTrue(registrar.fakeMessenger.sentMethods.contains("onAnimationEnd"))
  }

  /// [EN] Writes a small PNG and returns its path, for the `image` argument (a path resolves like `source`). [CN] 写出一个小 PNG 并返回路径，用于 `image` 参数（路径的解析方式与 `source` 相同）。
  private func writeStillImage() -> String {
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
    let image = renderer.image { context in
      UIColor.red.setFill()
      context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }
    let path = (NSTemporaryDirectory() as NSString).appendingPathComponent("cyl-still-\(UUID().uuidString).png")
    try? image.pngData()?.write(to: URL(fileURLWithPath: path), options: .atomic)
    addTeardownBlock { try? FileManager.default.removeItem(atPath: path) }
    return path
  }

  func testTheImageArgumentIsResolvedLikeSourceAndClearedWithTheMethod() throws {
    try makeBridge(arguments: ["showsImageWhenAnimationEnds": true])
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"), "forwarded as it is, with or without an image")
    XCTAssertNil(value("image"))
    callMethod("setImage", argument: writeStillImage())
    XCTAssertNotNil(value("image"), "the image resolved like source: an absolute path")
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"))
    callMethod("setImage", argument: nil)
    XCTAssertNil(value("image"))
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"))
  }

  func testTheEndReplacesTheAnimationWithTheImageOrThePlaceholder() throws {
    try makeBridge(arguments: ["showsImageWhenAnimationEnds": true, "playing": true])
    loadSource()
    factory.madePlayer?.onEnded?()
    XCTAssertTrue(flag("isShowingImageAfterAnimationEnd"), "no image: the library's placeholder replaces the ended animation (HarmonyOS rule)")
    callMethod("setImage", argument: writeStillImage())
    callMethod("setPlaying", argument: false)
    XCTAssertFalse(flag("isShowingImageAfterAnimationEnd"), "stopping shows the animation again")
    callMethod("setPlaying", argument: true)
    factory.madePlayer?.onEnded?()
    XCTAssertTrue(flag("isShowingImageAfterAnimationEnd"), "the image replaces the ended animation")
    XCTAssertNotNil(value("image"))
  }

  func testTheItemBackgroundDefaultsAreFlatAndUnset() throws {
    try makeBridge(arguments: [:])
    XCTAssertEqual(number("itemBackgroundStyle"), 0 as NSNumber) // flat
    XCTAssertNil(value("itemBackgroundColor"))
    XCTAssertNil(value("itemCornerRadiusNumber"), "unset: a capsule for glass, square for flat")
    XCTAssertEqual(double("itemBorderWidth"), 0, accuracy: 0.0001)
    XCTAssertNil(value("itemBorderColor"))
  }

  func testTheLiquidGlassStyleAndItsTintAreAppliedAtCreationAndByMethod() throws {
    // [EN] ARGB ints as Dart's `Color.toARGB32()` sends them: 0xFFFF0000 is opaque red. [CN] 与 Dart 的 `Color.toARGB32()` 相同的 ARGB 整数：0xFFFF0000 为不透明红色。
    try makeBridge(arguments: ["itemBackgroundStyle": "liquidGlass", "itemBackgroundColor": NSNumber(value: 0xFFFF_0000 as UInt32)])
    XCTAssertEqual(number("itemBackgroundStyle"), 1 as NSNumber) // liquidGlass
    let tint = value("itemBackgroundColor") as? UIColor
    XCTAssertNotNil(tint)
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    tint?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    XCTAssertEqual(red, 1, accuracy: 0.01)
    XCTAssertEqual(green, 0, accuracy: 0.01)
    callMethod("setItemBackgroundStyle", argument: "flat")
    XCTAssertEqual(number("itemBackgroundStyle"), 0 as NSNumber) // flat
    callMethod("setItemBackgroundColor", argument: nil)
    XCTAssertNil(value("itemBackgroundColor"))
  }

  func testTheCornerRadiusIsPointsTheCapsuleConstantAndNullIsUnset() throws {
    try makeBridge(arguments: ["itemCornerRadius": 12])
    XCTAssertEqual(double("itemCornerRadiusNumber"), 12, accuracy: 0.0001)
    callMethod("setItemCornerRadius", argument: 0)
    XCTAssertEqual(number("itemCornerRadiusNumber"), 0 as NSNumber, "0 is square, not unset")
    callMethod("setItemCornerRadius", argument: 1000)
    XCTAssertEqual(double("itemCornerRadiusNumber"), 1000, accuracy: 0.0001, "cylAnimatedItemCornerRadiusCapsule is passed as it is")
    callMethod("setItemCornerRadius", argument: nil)
    XCTAssertNil(value("itemCornerRadiusNumber"))
  }

  func testTheContentInsetIsPointsAndNullIsUnset() throws {
    try makeBridge(arguments: [:])
    XCTAssertNil(value("itemContentHorizontalInsetNumber"), "unset: 14 for drawn glass, 0 for flat")
    try makeBridge(arguments: ["itemContentHorizontalInset": 20])
    XCTAssertEqual(double("itemContentHorizontalInsetNumber"), 20, accuracy: 0.0001)
    callMethod("setItemContentHorizontalInset", argument: 0)
    XCTAssertEqual(number("itemContentHorizontalInsetNumber"), 0 as NSNumber, "0 is explicit, not unset")
    callMethod("setItemContentHorizontalInset", argument: nil)
    XCTAssertNil(value("itemContentHorizontalInsetNumber"))
  }

  func testTheBorderWidthAndColorReachTheItem() throws {
    try makeBridge(arguments: ["itemBorderWidth": 2, "itemBorderColor": NSNumber(value: 0xFF00_00FF as UInt32)])
    XCTAssertEqual(double("itemBorderWidth"), 2, accuracy: 0.0001)
    let border = value("itemBorderColor") as? UIColor
    XCTAssertNotNil(border)
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    border?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    XCTAssertEqual(blue, 1, accuracy: 0.01)
    callMethod("setItemBorderWidth", argument: 0)
    callMethod("setItemBorderColor", argument: nil)
    XCTAssertEqual(double("itemBorderWidth"), 0, accuracy: 0.0001)
    XCTAssertNil(value("itemBorderColor"), "null clears it")
  }

  // [EN] `onResourceMissing` goes through the channel with {resource, reason}: a name that is not in the app (reported by the bridge),
  //      a path that does not exist (reported by the item), once per resource.
  // [CN] `onResourceMissing` 经 channel 发送 {resource, reason}：App 中没有的文件名（由桥接报告）、不存在的路径（由条目报告），每个资源一次。
  func testResourceMissingIsSentThroughTheChannelWithTheFileAndTheReason() throws {
    try makeBridge(arguments: [:])
    callMethod("setSource", argument: "cyl-no-such-icon.pag#artboard=A")
    callMethod("setSource", argument: "cyl-no-such-icon.pag#artboard=B")
    let missing = (NSTemporaryDirectory() as NSString).appendingPathComponent("cyl-flutter-missing.pag")
    try? FileManager.default.removeItem(atPath: missing)
    callMethod("setSource", argument: missing)
    spinMainQueue()
    let reported = NSMutableArray()
    for call in registrar.fakeMessenger.sentCalls where call.method == "onResourceMissing" {
      reported.add(call.arguments ?? NSNull())
    }
    let expected: NSArray = [
      ["resource": "cyl-no-such-icon.pag", "reason": "not found"],
      ["resource": missing, "reason": "not found"],
    ]
    XCTAssertEqual(reported as NSArray, expected, "once per resource, with the file as configured")
  }
}
