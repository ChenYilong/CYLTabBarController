//
//  ConnectionViewController.swift
//
//  v1.16.0 Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2018 https://github.com/ChenYilong . All rights reserved.
//

import CYLTabBarController
import UIKit

class ConnectionViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor.blue

        let button = UIButton(configuration: .filled(), primaryAction: UIAction(title: "Symmetric PlusButton demo") { [weak self] _ in
            self?.navigationController?.pushViewController(PlusSymmetryDemoViewController(), animated: true)
        })
        button.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(button)
        NSLayoutConstraint.activate([button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                                     button.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }

    /*
     // MARK: - Navigation

     // In a storyboard-based application, you will often want to do a little preparation before navigation
     override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
         // Get the new view controller using segue.destinationViewController.
         // Pass the selected object to the new view controller.
     }
     */
}

// [EN] `+keepsTabBarItemsSymmetric` (docs/PlusButton-Symmetry.md): choose the tab count, the requested PlusButton index,
//      symmetry on or off and a PlusButton page, then show a tab bar built from them. Each tab bar has its own context, so
//      the app's own PlusButton is not touched.
// [CN] `+keepsTabBarItemsSymmetric`（docs/PlusButton-Symmetry.md）：选择 Tab 数量、请求的 PlusButton 下标、是否保持对称、
//      是否有 PlusButton 页面，然后显示按这些值构建的 TabBar。每个 TabBar 使用自己的 context，不影响 App 自己的 PlusButton。
final class PlusSymmetryDemoViewController: UITableViewController {
    private let countStepper = UIStepper()
    private let indexControl = UISegmentedControl(items: ["First", "Middle", "Last"])
    private let symmetricSwitch = UISwitch()
    private let pageSwitch = UISwitch()
    private let countCell = UITableViewCell(style: .value1, reuseIdentifier: nil)
    private var tabCount: Int { Int(countStepper.value) }

    init() {
        super.init(style: .insetGrouped)
        title = "Symmetric PlusButton"
        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) {
        fatalError("PlusSymmetryDemoViewController is created in code only")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        countStepper.minimumValue = 2
        countStepper.maximumValue = 7
        countStepper.value = 4
        countStepper.accessibilityLabel = "Tab count"
        countStepper.addAction(UIAction { [weak self] _ in self?.updateCount() }, for: .valueChanged)
        indexControl.selectedSegmentIndex = 1
        indexControl.accessibilityLabel = "Requested PlusButton index"
        symmetricSwitch.isOn = true
        symmetricSwitch.accessibilityLabel = "Keep items symmetric"
        pageSwitch.accessibilityLabel = "PlusButton has its own page"
        updateCount()
    }

    private func updateCount() {
        countCell.textLabel?.text = "Tabs"
        countCell.detailTextLabel?.text = "\(tabCount)"
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        6
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.row == 0 {
            countCell.accessoryView = countStepper
            countCell.selectionStyle = .none
            return countCell
        }
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        let rows: [(String, UIView)] = [("Index", indexControl), ("Symmetric", symmetricSwitch), ("PlusButton page", pageSwitch)]
        if indexPath.row <= rows.count {
            let (title, control) = rows[indexPath.row - 1]
            cell.textLabel?.text = title
            cell.accessoryView = control
            cell.selectionStyle = .none
        } else {
            cell.textLabel?.text = indexPath.row == 4 ? "Show tab bar" : "Show the More sheet demo"
            cell.textLabel?.textColor = view.tintColor
            cell.accessibilityTraits = .button
        }
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row >= 4 else { return }
        let controller = indexPath.row == 4 ? makeTabBarController() : makeMoreSheetController()
        controller.modalPresentationStyle = .fullScreen
        present(controller, animated: true)
    }

    private func makeTabBarController() -> CYLTabBarController {
        let count = tabCount
        let tabs: [[String: Any]] = (0..<count).map {
            [cylTabBarItemIdentifier: "t\($0)", cylTabBarItemPageIdentifier: "t\($0)", cylTabBarItemTitle: "T\($0)",
             cylTabBarItemImage: UIImage(systemName: "\($0).circle") ?? UIImage()]
        }
        var plusButton: [String: Any] = [cylTabBarItemTitle: "Post",
                                         cylTabBarItemImage: UIImage(systemName: "plus.circle.fill") ?? UIImage(),
                                         cylPlusButtonKeepsItemsSymmetric: symmetricSwitch.isOn,
                                         cylPlusButtonIndexInTabBar: [0, count / 2, count][max(indexControl.selectedSegmentIndex, 0)]]
        if pageSwitch.isOn {
            plusButton[cylTabBarItemPageIdentifier] = "post"
        }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: UUID().uuidString,
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPageResolver: Self.pageResolver,
            cylTabBarControllerPlusButton: plusButton,
        ])
        controller.cyl_itemsForLongPressControlBlock = { controller, control in
            Self.cardRows(for: control, of: controller)
        }
        return controller
    }

    private static let pageResolver: @convention(block) (String, [String: Any]) -> UIViewController? = { identifier, _ in
        let page = UIViewController()
        page.view.backgroundColor = .systemBackground
        page.navigationItem.title = identifier
        page.navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak page] _ in
            page?.presentingViewController?.dismiss(animated: true)
        })
        return UINavigationController(rootViewController: page)
    }

    /// [EN] docs/More-Sheet.md: eight tabs with their own identifiers, so "More" opens the sheet and two bar rows can be dragged.
    /// [CN] docs/More-Sheet.md：八个带显式标识的 Tab，点击「更多」弹出面板，栏上有两行可拖动。
    private func makeMoreSheetController() -> CYLTabBarController {
        let tabs: [[String: Any]] = ["A", "B", "C", "D", "E", "F", "G", "H"].map {
            [cylTabBarItemIdentifier: "tab\($0)", cylTabBarItemPageIdentifier: "tab\($0)", cylTabBarItemTitle: "Tab \($0)",
             cylTabBarItemImage: UIImage(systemName: "\($0.lowercased()).circle") ?? UIImage()]
        }
        let plusButton: [String: Any] = [cylTabBarItemTitle: "Post",
                                         cylTabBarItemImage: UIImage(systemName: "plus.circle.fill") ?? UIImage(),
                                         cylPlusButtonKeepsItemsSymmetric: true]
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: UUID().uuidString,
            cylTabBarControllerTabBarItemsAttributes: tabs,
            cylTabBarControllerPageResolver: Self.pageResolver,
            cylTabBarControllerPlusButton: plusButton,
        ])
        // [EN] Its own key, set before the first appearance. [CN] 使用独立的 key，在首次显示前设置。
        controller.tabOrderStorageKey = "cyl.demo.moreSheet"
        controller.didReorderTabsBlock = { _, identifiers in
            print("Tab order: \(identifiers.joined(separator: ", "))")
        }
        return controller
    }

    /// [EN] The tab card's demo rows: 1, 2 and 5 rows on the first three tabs, 2 on the PlusButton.
    /// [CN] Tab 卡片的示例行：前三个 Tab 分别为 1、2、5 行，PlusButton 为 2 行。
    private static func cardRows(for control: UIControl, of controller: CYLTabBarController) -> [CYLTabCardItem] {
        func row(_ number: Int, icon: String? = "doc", dot: Bool = false) -> CYLTabCardItem {
            let item = CYLTabCardItem(identifier: "row\(number)", title: "Row \(number)",
                                      image: icon.flatMap { UIImage(systemName: $0) }, action: nil)
            item.showsUnreadDot = dot
            return item
        }
        func create() -> CYLTabCardItem {
            let item = CYLTabCardItem(identifier: "create", title: "New item", image: nil, action: nil)
            item.kind = .create
            return item
        }
        if control.cylIsPlusControl() {
            return [row(1), create()]
        }
        let pages = controller.viewControllers ?? []
        let index = control.cyl_tabBarChildViewControllerIndex
        let page = pages.first { $0.cyl_tabButton === control } ?? (pages.indices.contains(index) ? pages[index] : nil)
        switch page?.cyl_tabBarItemIdentifier {
        case "t0": return [row(1)]
        case "t1": return [row(1, dot: true), row(2)]
        case "t2": return [row(1), row(2, icon: nil), row(3, dot: true), row(4), create()]
        default: return []
        }
    }
}
