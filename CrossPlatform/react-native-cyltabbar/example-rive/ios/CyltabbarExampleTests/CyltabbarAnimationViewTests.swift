import CYLAnimatedItem
import UIKit
import XCTest

// [EN] Native unit tests of the React Native iOS animation view (`CyltabbarAnimationView`, CyltabbarAnimationView.mm):
//      `selected`, `playing`, the restart token and `drivesAnimationPlayback`, through the props Fabric hands to
//      `updateProps:oldProps:` and the commands. The animation library is replaced by a fake factory and player, so the
//      tests count what the bridge asks the player to do; they say nothing about what Lottie, PAG, SVGA or Rive draw
//      (docs/Animated-Item.md). The C++ props and event emitter come from CyltabbarAnimationViewTestSupport.mm.
// [CN] React Native iOS 动画视图（`CyltabbarAnimationView`，CyltabbarAnimationView.mm）的原生单元测试：`selected`、`playing`、重播 token
//      与 `drivesAnimationPlayback`，通过 Fabric 交给 `updateProps:oldProps:` 的属性与命令。动画库由假工厂与假播放器代替，因此测试统计的是
//      桥接要求播放器做了什么，不涉及 Lottie、PAG、SVGA、Rive 实际绘制什么（见 docs/Animated-Item.md）。C++ 属性与事件发射器来自
//      CyltabbarAnimationViewTestSupport.mm。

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

/// [EN] The view's commands (`RCTComponentViewProtocol`). [CN] 视图的命令（`RCTComponentViewProtocol`）。
@objc private protocol CYLCommandTarget: NSObjectProtocol {
  @objc(handleCommand:args:)
  func handleCommand(_ commandName: String, args: [Any])
}

/// [EN] The callbacks of the item the view holds. [CN] 视图持有的条目的回调。
@objc private protocol CYLItemCallbacks: NSObjectProtocol {
  var onAnimationLoaded: (() -> Void)? { get set }
  var onAnimationEnd: (() -> Void)? { get set }
  var onResourceMissing: ((String, String) -> Void)? { get set }
}

// MARK: - Tests 测试

final class CyltabbarAnimationViewTests: XCTestCase {
  private var bridge: UIView!
  private var factory: CYLFakeBridgeFactory!
  private var item: NSObject!
  private var support: CYLAnimationViewTestSupport!

  override func setUpWithError() throws {
    try super.setUpWithError()
    factory = CYLFakeBridgeFactory()
    XCTAssertNotNil(NSClassFromString("CyltabbarAnimationView"), "CyltabbarAnimationView is linked into the host app")
    bridge = try XCTUnwrap(CYLAnimationViewTestSupport.makeAnimationView(frame: CGRect(x: 0, y: 0, width: 40, height: 40)))
    item = try XCTUnwrap(bridge.value(forKey: "_item") as? NSObject, "the view has an item only when CYLAnimatedItem is in the build")
    item.setValue(factory, forKey: "animationSource")
    support = CYLAnimationViewTestSupport()
  }

  /// [EN] Hands a changed copy of the current props to the view, as Fabric does. [CN] 像 Fabric 一样把修改后的属性副本交给视图。
  private func update(_ changes: [String: Any]) {
    support.update(bridge, changes: changes)
  }

  /// [EN] Sets the source and waits for the main queue turn that reports `onAnimationLoaded`. [CN] 设置 source，并等待报告 `onAnimationLoaded` 的主队列循环。
  private func loadSource() {
    update(["source": "https://example.com/icon.fake"])
    XCTAssertNotNil(factory.madePlayer, "the item asked the factory for the animation")
    spinMainQueue()
  }

  private func spinMainQueue() {
    let turn = expectation(description: "main queue turn")
    DispatchQueue.main.async { turn.fulfill() }
    wait(for: [turn], timeout: 1)
  }

  private func command(_ name: String, _ args: [Any] = []) {
    unsafeBitCast(bridge!, to: CYLCommandTarget.self).handleCommand(name, args: args)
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

  func testDefaultPropsDriveThePlaybackAndStartUnselected() {
    let defaults = CYLAnimationViewTestSupport.defaultProps()
    XCTAssertEqual(defaults["drivesAnimationPlayback"] as? Bool, true, "the codegen default of drivesAnimationPlayback is true")
    XCTAssertEqual(defaults["selected"] as? Bool, false)
    XCTAssertEqual(defaults["playing"] as? Bool, false)
    XCTAssertEqual(defaults["animationRestartToken"] as? Int, 0)
  }

  func testSelectedPlaysAndUnselectedRestsWhenTheBridgeDrivesPlayback() throws {
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertEqual(number("drivesAnimationPlayback"), true as NSNumber)
    XCTAssertEqual(player.playCount, 0, "unselected: nothing plays")
    update(["selected": true])
    XCTAssertEqual(number("selected"), true as NSNumber)
    XCTAssertEqual(player.playCount, 1)
    XCTAssertTrue(player.isPlaying)
    update(["selected": false])
    XCTAssertEqual(number("selected"), false as NSNumber)
    XCTAssertFalse(player.isPlaying, "unselected stops")
    XCTAssertEqual(player.progress, 0, accuracy: 0.0001, "and rests at the resting progress")
  }

  func testASelectedItemThatBecomesReadyPlays() {
    update(["selected": true])
    loadSource()
    XCTAssertEqual(factory.madePlayer?.playCount, 1, "selected before the animation is in place, played once it is")
  }

  func testUnrelatedPropChangesDoNotReplayASelectedItem() {
    loadSource()
    update(["selected": true])
    update(["animationSpeed": 1.5])
    XCTAssertEqual(factory.madePlayer?.playCount, 1, "only a change of selected applies the selection rule")
  }

  func testPlayingDrivesThePlayerAndBlocksTheSelectionRule() throws {
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    // [EN] Loading an unselected item already rested it once (the selection rule), so count from here.
    // [CN] 加载未选中的条目时已让它静止过一次（选中规则），因此从这里开始计数。
    let stopsAtStart = player.stopCount
    update(["playing": true])
    XCTAssertEqual(player.playCount, 1)
    update(["selected": true])
    XCTAssertEqual(player.playCount, 1, "playing true: the selection rule does not play it again")
    update(["selected": false])
    XCTAssertEqual(player.stopCount, stopsAtStart, "nor stop it")
    update(["playing": false])
    XCTAssertEqual(player.stopCount, stopsAtStart + 1)
    XCTAssertFalse(player.isPlaying)
  }

  func testSelectedAndPlayingInOneUpdateEndPlaying() throws {
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    update(["selected": true])
    update(["selected": false, "playing": true])
    XCTAssertTrue(player.isPlaying, "playing wins over the unselected rest")
    update(["selected": true, "playing": false])
    XCTAssertFalse(player.isPlaying, "playing false stops, whatever the selection")
  }

  func testTheRestartTokenAtCreationIsNotARestart() {
    update(["animationRestartToken": 5])
    loadSource()
    XCTAssertEqual(restartToken(), 0, "the first token the view sees is its creation value")
    XCTAssertEqual(factory.madePlayer?.playCount, 0)
    update(["animationRestartToken": 5, "iconSize": 20])
    XCTAssertEqual(restartToken(), 0, "the same token again is not a restart")
  }

  func testAChangedRestartTokenRestartsExactlyOnce() throws {
    update(["animationRestartToken": 5])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    update(["animationRestartToken": 6])
    XCTAssertEqual(restartToken(), 1)
    XCTAssertEqual(player.playCount, 1)
    XCTAssertEqual(player.progress, 0, accuracy: 0.0001, "a restart plays from progress 0")
    // [EN] Not iconSize: a new icon size reloads the animation, a new player. [CN] 不用 iconSize：新的图标尺寸会重新加载动画，即新的播放器。
    update(["animationRestartToken": 6, "animationSpeed": 1.5])
    XCTAssertEqual(restartToken(), 1, "a prop change that keeps the token is not a restart")
    XCTAssertEqual(player.playCount, 1)
    update(["animationRestartToken": 7])
    XCTAssertEqual(restartToken(), 2)
    XCTAssertEqual(player.playCount, 2)
  }

  func testSpeedAndLoopsReachThePlayerOnlyWhenTheBridgeDrivesPlayback() throws {
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    update(["animationSpeed": 2, "animationLoops": true])
    XCTAssertEqual(player.animationSpeed, 2, accuracy: 0.0001)
    XCTAssertTrue(player.loops)
    update(["drivesAnimationPlayback": false])
    let speedSets = player.speedSetCount
    let loopsSets = player.loopsSetCount
    update(["animationSpeed": 3, "animationLoops": false])
    XCTAssertEqual(player.speedSetCount, speedSets, "host-driven: the speed is not pushed")
    XCTAssertEqual(player.loopsSetCount, loopsSets, "host-driven: the loops are not pushed")
    XCTAssertEqual(player.animationSpeed, 2, accuracy: 0.0001)
    XCTAssertTrue(player.loops)
  }

  func testHostDrivenSelectionDoesNotPlayButPlayingRestartAndCommandsStillDo() throws {
    update(["drivesAnimationPlayback": false, "selected": true])
    XCTAssertEqual(number("drivesAnimationPlayback"), false as NSNumber)
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertEqual(player.playCount, 0, "host-driven: a selected item that becomes ready does not play")
    update(["selected": false])
    update(["selected": true])
    XCTAssertEqual(player.playCount, 0, "host-driven: selection does not play")
    XCTAssertEqual(player.stopCount, 0, "nor stop")
    update(["playing": true])
    XCTAssertEqual(player.playCount, 1, "playing still plays on the host's request")
    update(["playing": false])
    XCTAssertEqual(player.stopCount, 1)
    command("play")
    XCTAssertEqual(player.playCount, 2, "the play command reaches the player")
    command("stopAtProgress", [0.5])
    XCTAssertEqual(player.stopCount, 2)
    XCTAssertEqual(player.progress, 0.5, accuracy: 0.0001)
    command("restart")
    XCTAssertEqual(player.playCount, 3, "the restart command plays")
    XCTAssertEqual(restartToken(), 1)
    update(["animationRestartToken": 1])
    XCTAssertEqual(player.playCount, 4, "a restart token change still plays")
    XCTAssertEqual(restartToken(), 2)
  }

  func testSwitchingBackToTheBridgeAppliesTheSelectionRuleAgain() throws {
    update(["drivesAnimationPlayback": false])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    update(["selected": true])
    XCTAssertEqual(player.playCount, 0)
    update(["drivesAnimationPlayback": true, "selected": false])
    update(["selected": true])
    XCTAssertEqual(player.playCount, 1)
  }

  func testTheEndOfAPlayOncePassIsKeptEvenWhenHostDriven() throws {
    update(["drivesAnimationPlayback": false])
    loadSource()
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertNotNil(player.onEnded, "the item owns the player's end callback")
  }

  /// [EN] Writes a small PNG and returns its path, for the `image` prop (a path resolves like `source`). [CN] 写出一个小 PNG 并返回路径，用于 `image` 属性（路径的解析方式与 `source` 相同）。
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

  func testTheImagePropIsResolvedLikeSourceAndClearedWithTheProp() {
    let defaults = CYLAnimationViewTestSupport.defaultProps()
    XCTAssertEqual(defaults["image"] as? String, "", "the codegen default of image is empty")
    update(["showsImageWhenAnimationEnds": true])
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"), "forwarded as it is, with or without an image")
    XCTAssertNil(value("image"))
    let path = writeStillImage()
    update(["image": path])
    XCTAssertNotNil(value("image"), "the image prop resolved like source: an absolute path")
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"))
    update(["image": ""])
    XCTAssertNil(value("image"))
    XCTAssertTrue(flag("showsImageWhenAnimationEnds"))
  }

  func testTheEndReplacesTheAnimationWithTheImageOrThePlaceholder() {
    update(["showsImageWhenAnimationEnds": true, "playing": true])
    loadSource()
    factory.madePlayer?.onEnded?()
    XCTAssertTrue(flag("isShowingImageAfterAnimationEnd"), "no image: the library's placeholder replaces the ended animation (HarmonyOS rule)")
    let path = writeStillImage()
    update(["image": path, "playing": false])
    XCTAssertFalse(flag("isShowingImageAfterAnimationEnd"), "stopping shows the animation again")
    update(["playing": true])
    factory.madePlayer?.onEnded?()
    XCTAssertTrue(flag("isShowingImageAfterAnimationEnd"), "the image replaces the ended animation")
    XCTAssertNotNil(value("image"))
  }

  // MARK: - Objective-C++ calls 从 Objective-C++ 调用

  func testTheItemBackgroundDefaultsAreFlatAndUnset() {
    let defaults = CYLAnimationViewTestSupport.defaultProps()
    XCTAssertEqual(defaults["itemBackgroundStyle"] as? String, "flat", "the codegen default of itemBackgroundStyle is flat")
    XCTAssertLessThan((defaults["itemCornerRadius"] as? NSNumber)?.doubleValue ?? 0, 0, "the codegen default of itemCornerRadius is negative: not set")
    XCTAssertEqual((defaults["itemBorderWidth"] as? NSNumber)?.doubleValue, 0)
    update([:])
    XCTAssertEqual(number("itemBackgroundStyle"), 0 as NSNumber) // flat
    XCTAssertNil(value("itemBackgroundColor"))
    XCTAssertNil(value("itemCornerRadiusNumber"), "unset reaches the item as nil: a capsule for glass, square for flat")
    XCTAssertEqual(double("itemBorderWidth"), 0, accuracy: 0.0001)
    XCTAssertNil(value("itemBorderColor"))
  }

  func testTheLiquidGlassStyleAndItsTintReachTheItemAndFlatComesBack() {
    update(["itemBackgroundStyle": "liquidGlass", "itemBackgroundColor": [255, 0, 0]])
    XCTAssertEqual(number("itemBackgroundStyle"), 1 as NSNumber) // liquidGlass
    let tint = value("itemBackgroundColor") as? UIColor
    XCTAssertNotNil(tint)
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    tint?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    XCTAssertEqual(red, 1, accuracy: 0.01)
    XCTAssertEqual(green, 0, accuracy: 0.01)
    update(["itemBackgroundStyle": "flat"])
    XCTAssertEqual(number("itemBackgroundStyle"), 0 as NSNumber) // flat
  }

  func testTheCornerRadiusIsPointsTheCapsuleConstantAndNegativeIsUnset() {
    update(["itemCornerRadius": 12])
    XCTAssertEqual(double("itemCornerRadiusNumber"), 12, accuracy: 0.0001)
    update(["itemCornerRadius": 0])
    XCTAssertEqual(number("itemCornerRadiusNumber"), 0 as NSNumber, "0 is square, not unset")
    update(["itemCornerRadius": 1000])
    XCTAssertEqual(double("itemCornerRadiusNumber"), 1000, accuracy: 0.0001, "the capsule constant is passed as it is")
    update(["itemCornerRadius": -1])
    XCTAssertNil(value("itemCornerRadiusNumber"))
  }

  func testTheContentInsetIsPointsAndNegativeIsUnset() {
    let defaults = CYLAnimationViewTestSupport.defaultProps()
    XCTAssertLessThan((defaults["itemContentHorizontalInset"] as? NSNumber)?.doubleValue ?? 0, 0, "the codegen default is negative: not set")
    update([:])
    XCTAssertNil(value("itemContentHorizontalInsetNumber"), "unset reaches the item as nil")
    update(["itemContentHorizontalInset": 20])
    XCTAssertEqual(double("itemContentHorizontalInsetNumber"), 20, accuracy: 0.0001)
    update(["itemContentHorizontalInset": 0])
    XCTAssertEqual(number("itemContentHorizontalInsetNumber"), 0 as NSNumber, "0 is explicit, not unset")
    update(["itemContentHorizontalInset": -1])
    XCTAssertNil(value("itemContentHorizontalInsetNumber"))
  }

  func testTheBorderWidthAndColorReachTheItem() {
    update(["itemBorderWidth": 2, "itemBorderColor": [0, 0, 255]])
    XCTAssertEqual(double("itemBorderWidth"), 2, accuracy: 0.0001)
    let border = value("itemBorderColor") as? UIColor
    XCTAssertNotNil(border)
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    border?.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    XCTAssertEqual(blue, 1, accuracy: 0.01)
    update(["itemBorderWidth": 0, "itemBorderColor": NSNull()])
    XCTAssertNil(value("itemBorderColor"), "an unset color clears it")
  }

  func testResourceBundleIsCallableFromObjectiveCPlusPlusAsNoexcept() {
    XCTAssertTrue(CYLAnimationViewTestSupport.resourceBundleIsNoexcept(), "declared noexcept for C++ (CYLAnimatedItemMacros.h)")
    let first = CYLAnimationViewTestSupport.resourceBundle()
    let second = CYLAnimationViewTestSupport.resourceBundle()
    XCTAssertTrue(first === second, "one bundle object for every call")
    if let first = first {
      XCTAssertTrue((first.bundlePath as NSString).lastPathComponent == "CYLAnimatedItem.bundle", first.bundlePath)
    }
  }

  private func setEventEmitter(installed: Bool) {
    XCTAssertTrue(support.setEventEmitter(installed: installed, on: bridge), "RCTViewComponentView keeps its emitter in _eventEmitter")
  }

  // [EN] The event emitter path: a real generated `CyltabbarAnimationViewEventEmitter` (C++) is handed to the view, as Fabric does,
  //      and `onAnimationLoaded` and `onAnimationEnd` run through `emit:` (static_pointer_cast and the C++ call). Its dispatcher is
  //      an expired weak pointer, so nothing reaches JavaScript (a real `EventDispatcher` needs a JavaScript runtime): the test
  //      says the C++ calls run and do not crash, and that the end of the player reaches the view's `onAnimationEnd` once.
  // [CN] 事件发射路径：像 Fabric 一样把真实生成的 `CyltabbarAnimationViewEventEmitter`（C++）交给视图，`onAnimationLoaded` 与
  //      `onAnimationEnd` 经 `emit:` 执行（static_pointer_cast 与 C++ 调用）。其 dispatcher 是已过期的弱指针，因此不会到达 JavaScript
  //      （真实的 `EventDispatcher` 需要 JavaScript 运行时）：测试说明 C++ 调用会执行且不崩溃，并且播放器的结束只一次到达视图的 `onAnimationEnd`。
  func testTheEventEmitterPathRunsForLoadedAndEnd() throws {
    setEventEmitter(installed: true)

    var loaded = 0
    var ended = 0
    let callbacks = unsafeBitCast(item!, to: CYLItemCallbacks.self)
    let originalLoaded = callbacks.onAnimationLoaded
    let originalEnded = callbacks.onAnimationEnd
    XCTAssertNotNil(originalLoaded)
    XCTAssertNotNil(originalEnded)
    callbacks.onAnimationLoaded = {
      loaded += 1
      originalLoaded?()
    }
    callbacks.onAnimationEnd = {
      ended += 1
      originalEnded?()
    }

    loadSource()
    XCTAssertEqual(loaded, 1, "loaded went through the emitter path")
    update(["playing": true])
    let player = try XCTUnwrap(factory.madePlayer)
    XCTAssertNotNil(player.onEnded)
    player.onEnded?()
    XCTAssertEqual(ended, 1, "the player's end reached onAnimationEnd and the C++ emitter call returned")
    // [EN] Recycling drops the animation; an end after it must not reach a view without an emitter. [CN] 回收会丢弃动画；回收后的结束不得到达没有发射器的视图。
    setEventEmitter(installed: false)
    player.onEnded?()
    XCTAssertEqual(ended, 2, "no emitter: the callback still runs and the C++ call is skipped")
  }

  // [EN] `onResourceMissing` is passed through: a source that is a missing file reaches the view's block with the file as configured
  //      and "not found", and the C++ emitter call (`OnResourceMissing{resource, reason}`) returns without a crash.
  // [CN] `onResourceMissing` 原样传递：source 为不存在的文件时，视图的 block 收到按配置给出的文件与 "not found"，C++ 发射器调用正常返回不崩溃。
  func testResourceMissingIsPassedThroughWithTheFileAndTheReason() {
    setEventEmitter(installed: true)
    var heard: [String] = []
    let callbacks = unsafeBitCast(item!, to: CYLItemCallbacks.self)
    let original = callbacks.onResourceMissing
    XCTAssertNotNil(original, "the bridge wires onResourceMissing")
    callbacks.onResourceMissing = { resource, reason in
      heard.append("\((resource as NSString).lastPathComponent)|\(reason)")
      original?(resource, reason)
    }

    // [EN] A file name that is not in the app (the bridge reports it), then a path that does not exist (the item reports it).
    // [CN] App 中没有的文件名（由桥接报告），然后是不存在的路径（由条目报告）。
    update(["source": "cyl-no-such-icon.pag#artboard=A"])
    spinMainQueue()
    XCTAssertEqual(heard, ["cyl-no-such-icon.pag|not found"])
    let missing = (NSTemporaryDirectory() as NSString).appendingPathComponent("cyl-rn-missing.pag")
    try? FileManager.default.removeItem(atPath: missing)
    update(["source": missing])
    spinMainQueue()
    XCTAssertEqual(heard.last, "cyl-rn-missing.pag|not found")
    setEventEmitter(installed: false)
  }
}
