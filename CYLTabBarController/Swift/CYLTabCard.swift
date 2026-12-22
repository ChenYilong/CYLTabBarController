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
    /// [EN] The icon, tinted with the text color; nil: no icon column. [CN] 图标，以文字颜色着色；nil 时没有图标列。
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

    /// [EN] Above `anchor`, centered on it and clamped into the margins; no taller than the room.
    /// [CN] 位于 `anchor` 上方，以其居中并限制在边距内；高度不超过可用空间。
    static func frame(window: CGSize, safe: UIEdgeInsets, anchor: CGRect, contentHeight: CGFloat) -> CGRect {
        let width = min(maxWidth, window.width - safe.left - safe.right - windowInset)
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
        icon.tintColor = .label
        if item.kind == .create {
            icon.image = UIImage(systemName: "plus.circle.fill")
        } else {
            // [EN] A static first frame for an animated image. [CN] 动图取第一帧。
            icon.image = (item.image?.images?.first ?? item.image)?.withRenderingMode(.alwaysTemplate)
        }

        let mark = UIImageView()
        mark.contentMode = .center
        if item.isCurrent {
            mark.image = UIImage(systemName: "checkmark")
            mark.tintColor = .label
        } else if item.showsUnreadDot {
            let size = CGSize(width: 9.6, height: 9.6)
            mark.image = UIGraphicsImageRenderer(size: size).image { context in
                context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
            }.withRenderingMode(.alwaysTemplate)
            mark.tintColor = tintColor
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
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 23),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 24),
            icon.heightAnchor.constraint(equalToConstant: 24),
            title.leadingAnchor.constraint(equalTo: hasIcon ? icon.trailingAnchor : leadingAnchor, constant: hasIcon ? 14.5 : 23.6),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),
            title.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 8),
            // [EN] A row with a dot or a check mark ends its title before it. [CN] 带圆点或勾的行，标题在其之前结束。
            title.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: mark.image == nil ? -24.5 : -58),
            mark.centerXAnchor.constraint(equalTo: trailingAnchor, constant: -32.3),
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
        if item.showsUnreadDot {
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
    private var shownSize = CGSize.zero
    private var onClose: (() -> Void)?

    init(items: [CYLTabCardItem], anchor: CGRect, barFrame: CGRect, onClose: (() -> Void)?) {
        self.anchor = anchor
        self.barFrame = barFrame
        self.onClose = onClose
        super.init(frame: .zero)
        accessibilityViewIsModal = true
        // [EN] Going to the background closes the card. [CN] 进入后台时关闭卡片。
        NotificationCenter.default.addObserver(self, selector: #selector(dismissByUser),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)

        veil.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.76)
        veil.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissByUser)))
        addSubview(veil)

        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = CYLTabCardMetrics.borderWidth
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
        let radius = min(CYLTabCardMetrics.maxRadius, frame.height / 2)
        card.layer.cornerRadius = radius
        scrollView.layer.cornerRadius = radius
        card.layer.borderColor = UIColor.separator.resolvedColor(with: traitCollection).cgColor
        animateIn()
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
        isUserInteractionEnabled = false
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
        view.window?.subviews.lazy.compactMap { $0 as? CYLTabCardView }.first
    }

    /// [EN] Shows the card above `anchor` (window coordinates). False without a window, rows, or while one is shown.
    /// [CN] 在 `anchor`（窗口坐标）上方显示卡片。没有窗口、没有行或已有卡片时返回 false。
    @discardableResult
    func cylPresentTabCard(_ items: [CYLTabCardItem], anchor: CGRect, onClose: (() -> Void)? = nil) -> Bool {
        guard !items.isEmpty, let window = view.window, cylPresentedTabCard == nil,
              // [EN] No room above the control (a bar at the top): no card. [CN] 控件上方没有空间（TabBar 在顶部）时不显示卡片。
              anchor.minY - CYLTabCardMetrics.gap - CYLTabCardMetrics.topMargin > window.safeAreaInsets.top else { return false }
        let bar = tabBar.convert(tabBar.bounds, to: window)
        let card = CYLTabCardView(items: items, anchor: anchor, barFrame: bar, onClose: onClose ?? {})
        card.frame = window.bounds
        card.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(card)
        if cyl_tabButtonHapticFeedbackEnabled {
            UIImpactFeedbackGenerator(style: cyl_tabButtonHapticFeedbackStyle).impactOccurred()
        }
        return true
    }
}
