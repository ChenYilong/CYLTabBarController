//
//  CYLFlatDesignTabBar+CYLScroll.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif

/// [EN] The scroll view of the row. [CN] 整行 Tab 的滚动视图。
final class CYLTabBarScrollView: UIScrollView {
    // [EN] S3: a drag that starts on a tab or on the PlusButton scrolls the row. [CN] S3：从 Tab 或 PlusButton 开始的拖动滚动整行。
    override func touchesShouldCancel(in _: UIView) -> Bool { true }
}

/**
 * [EN] The row of the scrollable mode: `clipView` cuts it at the two ends of the bar and never at the top (M3), and the
 *      scroll view inside holds the tab buttons, so badges, the indicator and the PlusButton move with them (M2).
 * [CN] 滚动模式的整行：`clipView` 在 TabBar 两端裁切且从不裁切上方（M3）；其中的滚动视图承载 Tab 按钮，角标、指示条与 PlusButton
 *      随之移动（M2）。
 */
final class CYLTabBarScrollRow {
    let clipView = UIView()
    let scrollView = CYLTabBarScrollView()
    private let clipMask = CALayer()
    /// [EN] What the row was last placed for: the bar width, the direction and the items (S1). [CN] 上次定位所依据的宽度、方向与 item（S1）。
    var placedFor = ""

    init() {
        clipMask.backgroundColor = UIColor.black.cgColor
        clipView.layer.mask = clipMask
        scrollView.clipsToBounds = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = false
        scrollView.scrollsToTop = false
        scrollView.delaysContentTouches = false
        scrollView.contentInsetAdjustmentBehavior = .never
        clipView.addSubview(scrollView)
    }

    func setFrame(_ frame: CGRect) {
        clipView.frame = frame
        scrollView.frame = clipView.bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // [EN] Tall enough for anything raised above the bar. [CN] 高度足以容纳凸出 TabBar 上方的内容。
        clipMask.frame = CGRect(x: 0, y: -10 * frame.height, width: frame.width, height: 12 * frame.height)
        CATransaction.commit()
    }
}

extension CYLFlatDesignTabBar {

    /// [EN] Whether the owning controller ever changed its scroll mode. [CN] 所属控制器是否改变过滚动模式。
    var cylScrollModeWasChanged: Bool {
        let owner = (cylOwningTabBarController() as? CYLTabBarController) ?? (cylFlatDesignStorage.delegate as? CYLTabBarController)
        return owner?.cylScrollSettings.modeWasChanged == true
    }

    /// [EN] Whether the controller of this bar asks for the scrollable mode. [CN] 本 TabBar 的控制器是否使用滚动模式。
    var cylScrolls: Bool {
        (cylOwningTabBarController() as? CYLTabBarController)?.cylIsScrollModeActive
            ?? (cylFlatDesignStorage.delegate as? CYLTabBarController)?.cylIsScrollModeActive ?? false
    }

    /// [EN] Puts the buttons in the row and lays them out in `frame` of the content view. [CN] 把按钮放入整行，并在内容视图的 `frame` 中布局。
    func cylLayoutScrollRow(in frame: CGRect) {
        let storage = cylFlatDesignStorage
        guard let controller = cylFlatDesignStorage.delegate as? CYLTabBarController ?? cylOwningTabBarController() as? CYLTabBarController
        else { return }
        let row = storage.scrollRow ?? CYLTabBarScrollRow()
        storage.scrollRow = row
        if row.clipView.superview !== storage.contentView {
            storage.contentView.addSubview(row.clipView)
        }
        row.setFrame(frame)
        for button in storage.buttons where button.superview !== row.scrollView {
            row.scrollView.insertSubview(button, at: 0)
        }
        let plusButton = cylFlatDesignHasPlusButton() ? CYLPlusButton(forOwner: self) : nil
        let plusIndex = plusButton == nil ? NSNotFound : Int(cylPlusButtonIndex())
        let slots = storage.buttons.enumerated().map { index, button -> CYLTabBarScrollLayout.Slot in
            if index == plusIndex, let plusButton {
                return .init(width: plusButton.bounds.width, isPlusButton: true)
            }
            return .init(width: button.cylScrollContentWidth())
        }
        let widths = CYLTabBarScrollLayout.widths(of: slots, barWidth: frame.width, space: controller.cyl_itemSpaceInScrollMode)
        let content = max(widths.reduce(0, +), frame.width)
        let isRightToLeft = cylIsRightToLeftLayout()
        var leading: CGFloat = 0
        for (index, button) in storage.buttons.enumerated() {
            button.tabBarItem = storage.items?[index]
            let x = isRightToLeft ? content - leading - widths[index] : leading
            button.frame = CGRect(x: x, y: 0, width: widths[index], height: frame.height)
            leading += widths[index]
        }
        row.scrollView.contentSize = CGSize(width: content, height: frame.height)
        // [EN] W3: a row that fills the bar does not scroll. [CN] W3：填满 TabBar 的整行不滚动。
        row.scrollView.isScrollEnabled = content > frame.width + 0.5
        let placement = "\(frame.width) \(isRightToLeft) " + (storage.items ?? []).map { "\(ObjectIdentifier($0).hashValue)" }.joined(separator: " ")
        if row.placedFor != placement {
            // [EN] S1: a first layout, a new width, other tabs or a new direction: no animation. [CN] S1：首次布局、新宽度、Tab 或方向改变：不带动画。
            cylScrollToSelectedTab(animated: false)
            if storage.selectedItemIndex >= 0 {
                row.placedFor = placement
            }
        } else {
            row.scrollView.contentOffset.x = min(max(row.scrollView.contentOffset.x, 0), content - frame.width)
        }
    }

    /// [EN] Takes the row away: the buttons go back to the content view. [CN] 撤掉整行：按钮放回内容视图。
    func cylRemoveScrollRow() {
        let storage = cylFlatDesignStorage
        guard let row = storage.scrollRow else { return }
        for button in storage.buttons where button.superview === row.scrollView {
            storage.contentView.insertSubview(button, at: 0)
        }
        row.clipView.removeFromSuperview()
        storage.scrollRow = nil
    }

    /// [EN] S1: the selected slot moves to the middle, as far as the ends allow. [CN] S1：选中的 slot 移到中间（以两端为限）。
    func cylScrollToSelectedTab(animated: Bool) {
        let storage = cylFlatDesignStorage
        guard let row = storage.scrollRow else { return }
        let barWidth = row.scrollView.bounds.width
        let widths = storage.buttons.map(\.frame.width)
        let index = max(storage.selectedItemIndex, 0)
        let scrolled = storage.selectedItemIndex < 0 ? 0 : CYLTabBarScrollLayout.scrolled(toShow: index, of: widths, barWidth: barWidth)
        let offset = cylIsRightToLeftLayout() ? row.scrollView.contentSize.width - barWidth - scrolled : scrolled
        let move = { row.scrollView.contentOffset = CGPoint(x: offset, y: 0) }
        if animated && window != nil {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut, .allowUserInteraction], animations: move)
        } else {
            move()
        }
    }

    /// [EN] M3: what is cut off takes no touch. [CN] M3：被裁掉的部分不接收触摸。
    func cylScrollRowTakesTouch(at point: CGPoint) -> Bool {
        guard let row = cylFlatDesignStorage.scrollRow else { return true }
        let shown = row.clipView.convert(row.clipView.bounds, to: self)
        return point.x >= shown.minX && point.x < shown.maxX
    }
}
