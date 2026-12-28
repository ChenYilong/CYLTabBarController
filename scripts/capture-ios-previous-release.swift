// [EN] Records what the tab bar shows for every case of the plus button with `CYLPlusButtonKeepsItemsSymmetric` false. It uses
//      only public names that the previous release has too, so this one source runs on both and the outputs are compared line by
//      line. Built and run by scripts/capture-ios-previous-release.sh.
// [CN] 在 `CYLPlusButtonKeepsItemsSymmetric` 为 false 时，记录 PlusButton 每种用例下 TabBar 实际显示的内容。只使用上一个版本也有的
//      公开名称，因此同一份源码在两边运行，逐行比较输出。由 scripts/capture-ios-previous-release.sh 编译运行。
import CYLTabBarController
import UIKit

/// [EN] The requested plus button index of a row, from the tab count. [CN] 一行中要求的 PlusButton 下标，由 Tab 数决定。
private let requests: [(name: String, index: (Int) -> Int?)] = [
    ("absent", { _ in nil }), ("first", { _ in 0 }), ("middle", { $0 / 2 }), ("last", { $0 }), ("beyond", { $0 + 3 }),
    ("negative", { _ in -1 }),
]

/// [EN] The buttons of the bar as drawn: (middle x, title), "+" for the plus button. [CN] 实际绘制的按钮：(中心 x, 标题)，PlusButton 记为 "+"。
private func buttons(of view: UIView, in root: UIView) -> [(x: Int, title: String)] {
    if view.isHidden || view.alpha < 0.01 { return [] }
    let middle = Int(view.convert(view.bounds, to: root).midX.rounded())
    if view is CYLPlusButton { return [(middle, "+")] }
    let name = NSStringFromClass(type(of: view))
    if name.contains("TabButton") || name.contains("TabBarButton") {
        return [(middle, title(of: view) ?? "?")]
    }
    return view.subviews.flatMap { buttons(of: $0, in: root) }
}

private func title(of view: UIView) -> String? {
    if let text = (view as? UILabel)?.text, !text.isEmpty { return text }
    return view.subviews.lazy.compactMap { title(of: $0) }.first
}

private func row(style: String, plusPage: Bool, tabCount: Int, request: (name: String, index: (Int) -> Int?),
                 window: UIWindow) -> String {
    let context = "capture-\(style)-\(plusPage)-\(tabCount)-\(request.name)"
    let tabs: [[String: Any]] = (0..<tabCount).map {
        [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
         cylTabBarItemImage: UIImage(systemName: "house") ?? UIImage()]
    }
    var plusButton: [String: Any] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: UIImage(systemName: "plus.circle") ?? UIImage(),
                                     "CYLPlusButtonKeepsItemsSymmetric": false]
    if plusPage { plusButton[cylTabBarItemPageIdentifier] = "post" }
    if let index = request.index(tabCount) { plusButton[cylPlusButtonIndexInTabBar] = index }
    let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in UIViewController() }
    var configuration: [String: Any] = [
        cylTabBarControllerContext: context, cylTabBarControllerTabBarItemsAttributes: tabs,
        cylTabBarControllerPageResolver: resolver, cylTabBarControllerPlusButton: plusButton,
    ]
    if style != "default" { configuration[cylTabBarControllerStyleType] = style }
    let controller = CYLTabBarController(configuration: configuration)
    window.rootViewController = controller
    window.layoutIfNeeded()
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.25))
    let shown = buttons(of: controller.view, in: controller.view).sorted { $0.x < $1.x }
    var seen = Set<Int>()
    let bar = shown.filter { seen.insert($0.x).inserted }.map(\.title).joined(separator: " ")
    let cells = [style, "\(plusPage)", "\(tabCount)", request.name, "\(controller.viewControllers?.count ?? 0)", bar]
    window.rootViewController = UIViewController()
    CYLPlusButton.remove(forTabBarContext: context)
    return cells.joined(separator: "\t")
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        self.window = window
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        DispatchQueue.main.async {
            var lines: [String] = []
            for style in ["default", "flatDesign"] {
                for plusPage in [false, true] {
                    for tabCount in 0...8 {
                        for request in requests {
                            lines.append(row(style: style, plusPage: plusPage, tabCount: tabCount, request: request, window: window))
                        }
                    }
                }
            }
            lines.append("END \(lines.count)")
            let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            try? lines.joined(separator: "\n").write(to: folder.appendingPathComponent("capture.tsv"), atomically: true,
                                                     encoding: .utf8)
        }
    }
}

final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_: UIApplication, configurationForConnecting session: UISceneSession,
                     options _: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
