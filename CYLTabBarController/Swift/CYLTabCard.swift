//
//  CYLTabCard.swift
//  CYLTabBarController
//
//  [EN] The tab card: the popup of a long press on a tab and of the library "More" (docs/Tab-Card.md).
//  [CN] Tab 卡片：长按 Tab 与库「更多」的弹出卡片（docs/Tab-Card.md）。
//

import UIKit
#if canImport(CYLBadge)
import CYLBadge
#endif

/// [EN] What a row of the tab card is. [CN] Tab 卡片中一行的类型。
@objc(CYLTabCardItemKind)
public enum CYLTabCardItemKind: Int {
    /// [EN] A normal row. [CN] 普通行。
    case normal
    /// [EN] A creation row: the library draws its icon. [CN] 新建行：图标由库绘制。
    case create
}

/// [EN] One row of the tab card. [CN] Tab 卡片中的一行。
@objc(CYLTabCardItem)
public final class CYLTabCardItem: NSObject {

    /// [EN] A stable identifier. [CN] 稳定的标识。
    @objc public let identifier: String
    /// [EN] The title, one line. [CN] 标题，单行。
    @objc public let title: String
    /// [EN] The icon, tinted with the row icon color; nil: no icon box. [CN] 图标，以行图标颜色着色；nil 时没有图标框。
    @objc public var image: UIImage?
    /// [EN] A trailing unread dot. [CN] 行尾未读圆点。
    @objc public var showsUnreadDot = false
    /// [EN] A disabled row is dimmed and does nothing. [CN] 禁用的行变暗且无操作。
    @objc public var isEnabled = true
    /// [EN] A normal row or a creation row. [CN] 普通行或新建行。
    @objc public var kind: CYLTabCardItemKind = .normal
    /// [EN] Runs after the card is gone. [CN] 卡片消失后执行。
    @objc public var action: ((CYLTabCardItem) -> Void)?
    /// [EN] The current folded tab's row (a check mark). [CN] 当前折叠 Tab 的行（打勾）。
    var isCurrent = false

    /// [EN] A row with a title, an optional icon and an action. [CN] 带标题、可选图标与操作的行。
    @objc public init(identifier: String, title: String, image: UIImage?, action: ((CYLTabCardItem) -> Void)?) {
        self.identifier = identifier
        self.title = title
        self.image = image
        self.action = action
        super.init()
    }
}

/// [EN] The card's sizes and its placement, in points (docs/Tab-Card.md). [CN] 卡片的尺寸与定位（pt，docs/Tab-Card.md）。
enum CYLTabCardMetrics {
    static let maxWidth: CGFloat = 300
    static let windowInset: CGFloat = 40
    static let borderWidth: CGFloat = 0.5
    static let sideMargin: CGFloat = 20
    static let gap: CGFloat = 10
    static let rowHeight: CGFloat = 63.3
    static let padding: CGFloat = 8.5
    static let maxRadius: CGFloat = 40
    static let topMargin: CGFloat = 8

    // [EN] A row's boxes, from the card's leading border. [CN] 行内各框相对卡片前缘的位置。
    static let iconLead: CGFloat = 23
    static let iconSize: CGFloat = 24
    static let iconGap: CGFloat = 14.5
    static let titleStartNoIcon: CGFloat = 23.6
    static let titleEnd: CGFloat = 24.5
    static let titleEndMarked: CGFloat = 58
    static let markCenter: CGFloat = 32.3
    static let dotSize: CGFloat = 9.6
    static let titleMinMargin: CGFloat = 8
    /// [EN] The row icon's share of the title color. [CN] 行图标占标题颜色的比例。
    static let iconAlpha: CGFloat = 0.62

    /// [EN] The corner radius of a card of this height. [CN] 该高度卡片的圆角。
    static func radius(height: CGFloat) -> CGFloat {
        min(maxRadius, height / 2)
    }

    /// [EN] Whether there is room for a card above `anchor` (a bar at the top has none).
    /// [CN] `anchor` 上方是否有空间放置卡片（TabBar 在顶部时没有）。
    static func opens(anchor: CGRect, safe: UIEdgeInsets) -> Bool {
        anchor.minY - gap - topMargin > safe.top
    }

    /// [EN] Above `anchor`, centered on it and clamped into the margins; no taller than the room.
    /// [CN] 位于 `anchor` 上方，以其居中并限制在边距内；高度不超过可用空间。
    static func frame(window: CGSize, safe: UIEdgeInsets, anchor: CGRect, contentHeight: CGFloat) -> CGRect {
        let width = max(0, min(maxWidth, window.width - safe.left - safe.right - windowInset))
        let lowest = safe.left + sideMargin
        let highest = window.width - safe.right - sideMargin - width
        let x = min(max(anchor.midX - width / 2, lowest), highest)
        let bottom = anchor.minY - gap
        let height = max(0, min(contentHeight, bottom - safe.top - topMargin))
        return CGRect(x: x, y: bottom - height, width: width, height: height)
    }
}

/// [EN] A row: icon, title, and a dot or a check mark. [CN] 一行：图标、标题，以及圆点或勾。
private final class CYLTabCardRow: UIControl {

    let item: CYLTabCardItem

    init(item: CYLTabCardItem) {
        self.item = item
        super.init(frame: .zero)
        let title = UILabel()
        title.text = item.title
        title.font = UIFont.preferredFont(forTextStyle: .title2)
        title.adjustsFontForContentSizeCategory = true
        title.textColor = .label
        title.lineBreakMode = .byTruncatingTail

        let icon = UIImageView()
        icon.contentMode = .scaleAspectFit
        icon.tintColor = item.kind == .create ? .label : UIColor { traits in
            UIColor.label.resolvedColor(with: traits).withAlphaComponent(CYLTabCardMetrics.iconAlpha)
        }
        if item.kind == .create {
            icon.image = UIImage(systemName: "plus.circle.fill")
        } else {
            // [EN] A static first frame for an animated image. [CN] 动图取第一帧。
            icon.image = (item.image?.images?.first ?? item.image)?.withRenderingMode(.alwaysTemplate)
        }

        // [EN] A create row has no mark. [CN] 新建行没有标记。
        let showsDot = item.kind != .create && !item.isCurrent && item.showsUnreadDot
        let mark = UIImageView()
        mark.contentMode = .center
        if item.kind != .create && item.isCurrent {
            mark.image = UIImage(systemName: "checkmark")
            mark.tintColor = .label
        } else if showsDot {
            // [EN] No tint of its own: it follows the window's. [CN] 不单独设置 tintColor：跟随 window。
            let size = CGSize(width: CYLTabCardMetrics.dotSize, height: CYLTabCardMetrics.dotSize)
            mark.image = UIGraphicsImageRenderer(size: size).image { context in
                context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
            }.withRenderingMode(.alwaysTemplate)
        }

        for view in [icon, title, mark] {
            view.translatesAutoresizingMaskIntoConstraints = false
            view.isUserInteractionEnabled = false
            addSubview(view)
        }
        let hasIcon = icon.image != nil
        icon.isHidden = !hasIcon
        NSLayoutConstraint.activate([
            heightAnchor.constraint(greaterThanOrEqualToConstant: CYLTabCardMetrics.rowHeight),
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: CYLTabCardMetrics.iconLead),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: CYLTabCardMetrics.iconSize),
            icon.heightAnchor.constraint(equalToConstant: CYLTabCardMetrics.iconSize),
            title.leadingAnchor.constraint(equalTo: hasIcon ? icon.trailingAnchor : leadingAnchor,
                                           constant: hasIcon ? CYLTabCardMetrics.iconGap : CYLTabCardMetrics.titleStartNoIcon),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),
            title.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: CYLTabCardMetrics.titleMinMargin),
            // [EN] A row with a dot or a check mark ends its title before it. [CN] 带圆点或勾的行，标题在其之前结束。
            title.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor,
                                            constant: -(mark.image == nil ? CYLTabCardMetrics.titleEnd : CYLTabCardMetrics.titleEndMarked)),
            // [EN] A fixed box and only leading / trailing anchors: right to left mirrors it.
            // [CN] 固定尺寸且只用 leading / trailing 锚点：从右到左时自动镜像。
            mark.widthAnchor.constraint(equalToConstant: CYLTabCardMetrics.iconSize),
            mark.trailingAnchor.constraint(equalTo: trailingAnchor,
                                           constant: -(CYLTabCardMetrics.markCenter - CYLTabCardMetrics.iconSize / 2)),
            mark.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        alpha = item.isEnabled ? 1 : 0.4
        isEnabled = item.isEnabled

        isAccessibilityElement = true
        accessibilityLabel = item.title
        accessibilityTraits = item.isCurrent ? [.button, .selected] : .button
        if !item.isEnabled {
            accessibilityTraits.insert(.notEnabled)
        }
        accessibilityIdentifier = "cyl.tabCard.row.\(item.identifier)"
        if showsDot {
            accessibilityValue = cylBadgeAccessibilityDescriptionEntryPoint("") as String?
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("CYLTabCardRow is created in code only")
    }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? .systemFill : .clear }
    }
}

/// [EN] A window-level overlay: a veil with the bar cut out of it, catching every touch, and the card above the pressed control.
/// [CN] 窗口级浮层：挖出 TabBar 区域的蒙层（拦截所有触摸），以及位于被按控件上方的卡片。
final class CYLTabCardView: UIView {

    private let veil = UIView()
    private let card = UIView()
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let anchor: CGRect
    private let barFrame: CGRect
    private let raisedFrame: CGRect
    private var shownSize = CGSize.zero
    private var onClose: (() -> Void)?

    init(items: [CYLTabCardItem], anchor: CGRect, barFrame: CGRect, raisedFrame: CGRect, onClose: (() -> Void)?) {
        self.anchor = anchor
        self.barFrame = barFrame
        self.raisedFrame = raisedFrame
        self.onClose = onClose
        super.init(frame: .zero)
        accessibilityViewIsModal = true
        accessibilityIdentifier = "cyl.tabCard"
        // [EN] Going to the background closes the card. [CN] 进入后台时关闭卡片。
        NotificationCenter.default.addObserver(self, selector: #selector(dismissByUser),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)

        veil.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.76)
        veil.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissByUser)))
        addSubview(veil)

        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerCurve = .continuous
        card.layer.shadowOpacity = 0.18
        card.layer.shadowRadius = 10
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        addSubview(card)

        scrollView.bounces = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.clipsToBounds = true
        scrollView.layer.cornerCurve = .continuous
        card.addSubview(scrollView)

        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: CYLTabCardMetrics.padding),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -CYLTabCardMetrics.padding),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
        ])
        for item in items {
            let row = CYLTabCardRow(item: item)
            row.addTarget(self, action: #selector(choose(_:)), for: .touchUpInside)
            stack.addArrangedSubview(row)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("CYLTabCardView is created in code only")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // [EN] Rotation or a window resize closes the card. [CN] 旋转或窗口尺寸变化时关闭卡片。
        if shownSize != .zero {
            if shownSize != bounds.size {
                dismiss()
            }
            return
        }
        guard bounds.size != .zero else { return }
        shownSize = bounds.size

        veil.frame = bounds
        let hole = UIBezierPath(rect: bounds)
        hole.append(UIBezierPath(rect: barFrame))
        if !raisedFrame.isEmpty {
            hole.append(UIBezierPath(rect: raisedFrame))
        }
        let mask = CAShapeLayer()
        mask.path = hole.cgPath
        mask.fillRule = .evenOdd
        veil.layer.mask = mask

        let width = CYLTabCardMetrics.frame(window: bounds.size, safe: safeAreaInsets, anchor: anchor, contentHeight: 0).width
        let rows = stack.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: .required,
                                                 verticalFittingPriority: .fittingSizeLevel)
        let frame = CYLTabCardMetrics.frame(window: bounds.size, safe: safeAreaInsets, anchor: anchor,
                                            contentHeight: rows.height + CYLTabCardMetrics.padding * 2)
        card.frame = frame
        scrollView.frame = card.bounds
        let radius = CYLTabCardMetrics.radius(height: frame.height)
        card.layer.cornerRadius = radius
        scrollView.layer.cornerRadius = radius
        updateBorderColor()
        animateIn()
    }

    private func updateBorderColor() {
        // [EN] At least one device pixel. [CN] 至少一个设备像素。
        card.layer.borderWidth = max(CYLTabCardMetrics.borderWidth, 1 / max(traitCollection.displayScale, 1))
        card.layer.borderColor = UIColor.opaqueSeparator.resolvedColor(with: traitCollection).cgColor
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateBorderColor()
        // [EN] The card is laid out once: a new text size closes it. [CN] 卡片只布局一次：字号变化时关闭。
        if let previous = previousTraitCollection?.preferredContentSizeCategory,
           previous != traitCollection.preferredContentSizeCategory {
            dismiss()
        }
    }

    /// [EN] A fade, and a scale from the corner nearest the pressed control; a fade only with Reduce Motion.
    /// [CN] 淡入，并从靠近被按控件的角缩放；开启「减弱动态效果」时只淡入。
    private func animateIn() {
        alpha = 0
        if !UIAccessibility.isReduceMotionEnabled {
            let toRight = anchor.midX > card.frame.midX
            let shift = card.bounds.width * 0.02 * (toRight ? 1 : -1)
            card.transform = CGAffineTransform(translationX: shift, y: card.bounds.height * 0.02).scaledBy(x: 0.96, y: 0.96)
        }
        UIView.animate(withDuration: 0.2, delay: 0, options: .curveEaseOut) {
            self.alpha = 1
            self.card.transform = .identity
        }
        UIAccessibility.post(notification: .screenChanged, argument: stack.arrangedSubviews.first)
    }

    /// [EN] Removes the card, then runs `completion`. [CN] 移除卡片，然后执行 `completion`。
    func dismiss(completion: (() -> Void)? = nil) {
        guard let close = onClose else { return }
        onClose = nil
        // [EN] The overlay keeps catching touches while it fades; a second close or choice does nothing.
        // [CN] 淡出期间浮层仍拦截触摸；再次关闭或选择无效。
        UIView.animate(withDuration: 0.15, animations: { self.alpha = 0 }, completion: { _ in
            self.removeFromSuperview()
            close()
            completion?()
        })
    }

    @objc private func dismissByUser() {
        dismiss()
    }

    @objc private func choose(_ row: CYLTabCardRow) {
        guard onClose != nil else { return }
        let item = row.item
        dismiss { item.action?(item) }
    }

    override func accessibilityPerformEscape() -> Bool {
        dismiss()
        return true
    }
}

extension CYLTabBarController {

    /// [EN] The card on screen, or nil. [CN] 屏幕上的卡片，没有时为 nil。
    var cylPresentedTabCard: CYLTabCardView? {
        viewIfLoaded?.window?.subviews.lazy.compactMap { $0 as? CYLTabCardView }.first
    }

    /// [EN] Shows the card above `anchor` (window coordinates). False without a window, rows, or while one is shown.
    /// [CN] 在 `anchor`（窗口坐标）上方显示卡片。没有窗口、没有行或已有卡片时返回 false。
    @discardableResult
    func cylPresentTabCard(_ items: [CYLTabCardItem], anchor: CGRect, onClose: (() -> Void)? = nil) -> Bool {
        guard !items.isEmpty, let window = view.window, cylPresentedTabCard == nil,
              // [EN] No room above the control (a bar at the top): no card. [CN] 控件上方没有空间（TabBar 在顶部）时不显示卡片。
              CYLTabCardMetrics.opens(anchor: anchor, safe: window.safeAreaInsets) else { return false }
        // [EN] The visible bar (FlatDesign hides the system one), and the part of the plus button above it.
        // [CN] 可见的 TabBar（扁平样式会隐藏系统栏），以及 PlusButton 高出它的部分。
        let visibleBar: UIView = cyl_tabBar ?? tabBar
        let bar = visibleBar.convert(visibleBar.bounds, to: window)
        var raised = CGRect.zero
        if let plusButton = cylPrivate.cylContextPlusButton(), plusButton.window === window {
            let frame = plusButton.convert(plusButton.bounds, to: window)
            if frame.minY < bar.minY {
                raised = CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: bar.minY - frame.minY)
            }
        }
        let card = CYLTabCardView(items: items, anchor: anchor, barFrame: bar, raisedFrame: raised, onClose: onClose ?? {})
        card.frame = window.bounds
        card.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(card)
        if cyl_tabButtonHapticFeedbackEnabled {
            UIImpactFeedbackGenerator(style: cyl_tabButtonHapticFeedbackStyle).impactOccurred()
        }
        return true
    }
}
