import CYLAnimatedItem
import UIKit
import XCTest

// [EN] What the native tests of the Flutter and React Native iOS animation views share: the fake player and factory, and the
//      readers of the item's values. Both test targets compile this one file (by a path in their Xcode projects).
// [CN] Flutter 与 React Native iOS 动画视图原生测试的共用部分：假播放器与假工厂，以及读取条目值的方法。两个测试 target 编译同一个文件
//      （在各自的 Xcode 工程中按路径引用）。

// MARK: - Fakes 假对象

/// [EN] A player that counts what it is asked. [CN] 统计被要求做了什么的播放器。
final class CYLFakeBridgePlayer: NSObject, CYLTabBarItemAnimationPlayer {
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
final class CYLFakeBridgeFactory: NSObject, CYLTabBarItemAnimationViewMaking {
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

// MARK: - Base 基类

/// [EN] The fake factory, the item under test and how to read it. It has no tests of its own. [CN] 假工厂、被测条目及其读取方法。自身没有测试。
class CYLBridgeTestCase: XCTestCase {
  var factory: CYLFakeBridgeFactory!
  var item: NSObject!

  func spinMainQueue() {
    let turn = expectation(description: "main queue turn")
    DispatchQueue.main.async { turn.fulfill() }
    wait(for: [turn], timeout: 1)
  }

  func value(_ key: String) -> Any? {
    item.value(forKey: key)
  }

  func number(_ key: String) -> NSNumber? {
    value(key) as? NSNumber
  }

  func flag(_ key: String) -> Bool {
    number(key)?.boolValue ?? false
  }

  func double(_ key: String) -> Double {
    number(key)?.doubleValue ?? 0
  }

  func restartToken() -> Int {
    number("animationRestartToken")?.intValue ?? 0
  }

  /// [EN] Writes a small PNG and returns its path, for the still image (a path resolves like `source`). [CN] 写出一个小 PNG 并返回路径，用于静态图片（路径的解析方式与 `source` 相同）。
  func writeStillImage() -> String {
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
}
