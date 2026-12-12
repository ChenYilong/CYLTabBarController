//
//  CYLRemoteConfigSkinPage.swift
//
//  [EN] The page of every tab of the skin demo (Android `SkinPageFragment`), built as every example builds a list
//       (docs/instructions/examples.md): the CollectionViewClassifyMenu tag list in its default integration (`CYLDemoTagList`: Liquid Glass tags
//       and section cards, titled sections, the More / Less tail control after 3 rows, a long press shows the subtitle) in an inset grouped
//       table, over a gradient plate that takes the colors of the skin on screen (the demo's own day / night gradient for Default), under the
//       Liquid Glass tab bar. Upper part, the APP: the skin with its version, the result line, `server v<n> | app v<m>`, and "Client (the app)".
//       Lower part, the FAKE CONSOLE: "Fake console (the server)" and "Publish a skin", which only publish to the fake server.
//  [CN] 换肤演示中每个 Tab 的页面（Android `SkinPageFragment`），按所有示例构建列表的方式（docs/instructions/examples.md）：默认集成的
//       CollectionViewClassifyMenu TagList（`CYLDemoTagList`：液态玻璃 Tag 与分组卡片、带标题的分组、3 行之后的 More / Less 尾部控件、长按显示副标题），
//       放在 inset grouped 表格中，位于随屏幕上皮肤变色的渐变背板之上（Default 使用演示自己的昼夜渐变）、液态玻璃 TabBar 之下。上半部分是 APP：皮肤及其版本、
//       结果行、`server v<n> | app v<m>` 与 “Client (the app)”。下半部分是 FAKE 控制台：“Fake console (the server)” 与 “Publish a skin”，它们只向 fake 服务器发布。
//

import UIKit
import CYLTabBarController

final class CYLRemoteConfigSkinPage: UIViewController, UITableViewDataSource, CYLDemoTagSectionSource {

    private struct Row {
        let title: String
        let subtitle: String
        let action: () -> Void
    }

    private let tabIdentifier: String
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var tagList: CYLDemoTagList?
    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private let serverLabel = UILabel()
    private let plate = CAGradientLayer()
    private let plateView = UIView()
    private let dayNightPlate = CYLDemoGradientView()
    private var sections: [(title: String, rows: [Row])] = []

    init(tab: String) {
        tabIdentifier = tab
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) is not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.separatorStyle = .none
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor), tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor), tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        titleLabel.font = .boldSystemFont(ofSize: 26)
        titleLabel.accessibilityIdentifier = "cyl-remote-config-title"
        for label in [statusLabel, serverLabel] {
            label.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            label.numberOfLines = 0
        }
        statusLabel.accessibilityIdentifier = "cyl-remote-config-status"
        serverLabel.accessibilityIdentifier = "cyl-remote-config-server"
        let header = UIStackView(arrangedSubviews: [titleLabel, statusLabel, serverLabel])
        header.axis = .vertical
        header.spacing = 6
        header.isLayoutMarginsRelativeArrangement = true
        header.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 4, trailing: 20)
        tableView.tableHeaderView = header
        sections = makeSections()
        tagList = CYLDemoTagList.install(on: tableView, host: self, source: self, badgeRowCount: 0,
                                         badgeCell: { _ in UITableViewCell() }, didSelectBadgeRow: { _ in /* [EN] No badge rows on this page. [CN] 本页没有角标样例行。 */ })
        // [EN] The plate behind the glass takes the skin's colors (the install put the day / night gradient there; it stays for Default).
        // [CN] 玻璃背后的背板取用皮肤的颜色（install 放的是昼夜渐变；Default 时继续使用）。
        plate.startPoint = CGPoint(x: 0, y: 0)
        plate.endPoint = CGPoint(x: 1, y: 1)
        plateView.layer.addSublayer(plate)
        let background = UIView()
        for plateLayer in [dayNightPlate, plateView] {
            plateLayer.frame = background.bounds
            plateLayer.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            background.addSubview(plateLayer)
        }
        tableView.backgroundView = background
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: CYLRemoteConfigDemo.didUpdate, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: .cylThemeDidChange, object: nil)
        refresh()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        plate.frame = plateView.bounds
        if let header = tableView.tableHeaderView {
            let height = header.systemLayoutSizeFitting(CGSize(width: tableView.bounds.width, height: 0),
                                                        withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
            if abs(header.frame.height - height) > 0.5 {
                header.frame.size = CGSize(width: tableView.bounds.width, height: height)
                tableView.tableHeaderView = header
            }
        }
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previous) { refresh() }
    }

    @objc private func refresh() {
        let skin = CYLRemoteConfigSkins.currentIdentifier
        let colors = CYLRemoteConfigSkins.colors(for: CYLRemoteConfigDemo.tabBarController)
        // [EN] From the skin's bar color toward its tint, as on Android; a skin without colors shows the day / night gradient.
        // [CN] 与 Android 相同，由皮肤的 TabBar 色向强调色渐变；没有颜色的皮肤显示昼夜渐变。
        plateView.isHidden = colors == nil
        var textColor = UIColor.label
        if let colors {
            let stops = [colors.bar, Self.mix(colors.bar, colors.tint, 0.45), Self.mix(colors.bar, colors.tint, 0.8)]
            plate.colors = stops.map(\.cgColor)
            textColor = Self.luminance(stops) < 0.55 ? .white : UIColor(white: 0.11, alpha: 1)
        }
        [titleLabel, statusLabel, serverLabel].forEach { $0.textColor = textColor }
        titleLabel.text = "\(tabIdentifier.prefix(1).uppercased() + tabIdentifier.dropFirst()) · skin \(skin)"
        statusLabel.text = CYLRemoteConfigDemo.statusLine
        serverLabel.text = CYLRemoteConfigDemo.serverLine
        navigationItem.title = "Remote Config skins"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: CYLDemoTagList.usesFlatStyle ? "Liquid Glass" : "Flat Design", style: .plain,
                                                            target: self, action: #selector(toggleStyle))
        sections = makeSections()
        tagList?.reload()
        view.setNeedsLayout()
    }

    /// [EN] The flat / Liquid Glass switch of every example: the tab bar and the tag lists together, kept in `CYLDemoFlatStyle`. [CN] 每个示例的扁平 / 液态玻璃切换：TabBar 与 TagList 一起切换，保存在 `CYLDemoFlatStyle`。
    @objc private func toggleStyle() {
        UserDefaults.standard.set(!CYLDemoTagList.usesFlatStyle, forKey: "CYLDemoFlatStyle")
        CYLRemoteConfigDemo.rebuild()
    }

    private func makeSections() -> [(title: String, rows: [Row])] {
        let realtime = CYLRemoteConfigSkinStore.realtime
        let offline = CYLFakeRemoteConfigBackend.isOffline
        let follows = CYLRemoteConfigSkinStore.publishFollows
        return [
            ("Client (the app)", [
                Row(title: "Fetch & apply now", subtitle: "Live: the values are activated at once, no restart, no new tab bar.") { CYLRemoteConfigDemo.fetch(.live) },
                Row(title: "Fetch, apply at next launch", subtitle: "Pending: stored now, activated at the next cold start; this screen does not change.") {
                    CYLRemoteConfigDemo.fetch(.pending)
                },
                Row(title: "Reset", subtitle: "Forget everything fetched and go back to the app's own look. The server keeps what it published.") { CYLRemoteConfigDemo.reset() },
                Row(title: "Real-time: \(realtime ? "on" : "off")",
                    subtitle: "On: the server tells the app after a publish, which fetches and activates at once (Firebase real-time Remote Config).") {
                    CYLRemoteConfigSkinStore.realtime.toggle()
                    CYLRemoteConfigDemo.notify()
                },
            ]),
            ("Fake console (the server)", [
                Row(title: "Server offline: \(offline ? "on" : "off")", subtitle: "On: every fetch fails and the app keeps its last skin.") {
                    CYLFakeRemoteConfigBackend.isOffline.toggle()
                    CYLRemoteConfigDemo.notify()
                },
                Row(title: "Follow system: \(follows ? "on" : "off")", subtitle: "On: a publish also carries CYLDemoThemeFollowsSystem, so dark mode picks Dark.") {
                    CYLRemoteConfigSkinStore.publishFollows.toggle()
                    CYLRemoteConfigDemo.notify()
                },
            ]),
            ("Publish a skin (the app changes only when it fetches)", CYLRemoteConfigSkins.consoleSkins.map { skin in
                Row(title: skin, subtitle: "Publishes \(skin) to the fake server as a new template version.") {
                    CYLFakeRemoteConfigBackend.publish(skin: skin, followsSystem: CYLRemoteConfigSkinStore.publishFollows)
                    CYLRemoteConfigDemo.notify()
                }
            }),
        ]
    }

    private static func mix(_ color: UIColor, _ other: UIColor, _ amount: CGFloat) -> UIColor {
        var (r1, g1, b1, a1, r2, g2, b2, a2) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        color.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * amount, green: g1 + (g2 - g1) * amount, blue: b1 + (b2 - b1) * amount, alpha: 1)
    }

    private static func luminance(_ colors: [UIColor]) -> CGFloat {
        colors.map { color -> CGFloat in
            var (red, green, blue, alpha) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return 0.299 * red + 0.587 * green + 0.114 * blue
        }.reduce(0, +) / CGFloat(max(colors.count, 1))
    }

    // MARK: - UITableViewDataSource: one row, the tag list

    func numberOfSections(in _: UITableView) -> Int { 1 }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int { 1 }

    func tableView(_: UITableView, cellForRowAt _: IndexPath) -> UITableViewCell {
        tagList?.cell ?? UITableViewCell()
    }

    // MARK: - CYLDemoTagSectionSource

    func demoSectionCount() -> Int { sections.count }

    func demoRowCount(inSection section: Int) -> Int { sections[section].rows.count }

    func demoTitle(forSection section: Int) -> String? { sections[section].title }

    func demoCell(for _: UITableView, at indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section].rows[indexPath.row]
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.textLabel?.text = row.title
        cell.detailTextLabel?.text = row.subtitle
        // [EN] A check mark on the skin the server publishes now. [CN] 服务器当前发布的皮肤带勾号。
        if indexPath.section == 2, row.title == CYLFakeRemoteConfigBackend.skin() { cell.accessoryType = .checkmark }
        return cell
    }

    func demoDidSelectRow(at indexPath: IndexPath, in _: UITableView) {
        sections[indexPath.section].rows[indexPath.row].action()
    }
}
