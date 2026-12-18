// [EN] The method names are the iOS names on purpose (`cyl_replaceTabImageViewWithNewView`), see docs/Android-API-Map.md. [CN] 方法名刻意沿用 iOS 名称，见 docs/Android-API-Map.md。
@file:Suppress("FunctionName", "kotlin:S100", "kotlin:S107")

package com.cyl.tabbar

import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import com.cyl.animateditem.CYLOffset

/*
 * [EN] `UIControl (CYLTabBarControllerExtention)`: replacing or covering the icon (or the whole button) of a tab button or the plus
 *      button with a view of the app's own. The iOS methods work on the tab control; here the receiver is the tab button
 *      ([CYLTabBarItemButton]) or the plus button ([CYLPlusButton]); any other view answers `isReplaced = false`.
 * [CN] `UIControl (CYLTabBarControllerExtention)`：用 App 自己的视图替换或覆盖 Tab 按钮或 PlusButton 的图标（或整个按钮）。iOS 的方法作用于 Tab
 *      控件；这里的接收者是 Tab 按钮（[CYLTabBarItemButton]）或 PlusButton（[CYLPlusButton]），其他视图返回 `isReplaced = false`。
 */

/**
 * [EN] `CYLTabButtonReplaceCompletion`: whether the view was put in place, the tab button and the new view. [CN] 视图是否已就位、Tab 按钮与新视图。
 */
typealias CYLTabButtonReplaceCompletion = (isReplaced: Boolean, tabBarButton: View, newView: View) -> Unit

/**
 * [EN] What a tab button shows in place of its content: `view` (child of the button), whether it takes the place of the whole button
 *      (`isTabButton`, else of the image view) and whether it is a cover (hides everything and clears the badge) or a replacement
 *      (hides the image view, and the title for a whole button).
 * [CN] Tab 按钮中取代其内容的视图：`view`（按钮的子视图）、取代的是整个按钮（`isTabButton`）还是图片视图，以及它是封面（隐藏全部内容并清除角标）
 *      还是替换（隐藏图片视图，替换整个按钮时同时隐藏标题）。
 */
internal class CYLTabButtonReplacement(val view: View, val isTabButton: Boolean, val isCover: Boolean)

/** [EN] The replacement or cover the button shows now, or null. [CN] 按钮当前显示的替换视图或封面，没有时为 null。 */
internal fun View.cyl_tabButtonReplacement(): CYLTabButtonReplacement? = getTag(R.id.cyl_tab_button_replacement) as? CYLTabButtonReplacement

/**
 * [EN] `cyl_tabButtonCoverView`: true for a view shown as a cover over a tab button (`cyl_coverTabImageViewOrTabButton`). [CN] 作为封面显示在 Tab 按钮上的视图为 true。
 */
var View.cyl_tabButtonCoverView: Boolean
    get() = getTag(R.id.cyl_tab_button_cover_view) == true
    set(value) { setTag(R.id.cyl_tab_button_cover_view, if (value) true else null) }

/** [EN] Puts a replacement (kept across a rebuild of the buttons) on this button. [CN] 把替换视图放到此按钮上（按钮重建后继续保留）。 */
internal fun View.cyl_attachTabButtonReplacement(replacement: CYLTabButtonReplacement) {
    val host = this as? ViewGroup ?: return
    val view = replacement.view
    (view.parent as? ViewGroup)?.removeView(view)
    host.addView(view, FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER))
    setTag(R.id.cyl_tab_button_replacement, replacement)
    view.cyl_tabButtonCoverView = replacement.isCover
    if (replacement.isCover) view.translationZ = COVER_Z
    cyl_applyHiddenPartsOfTabButton()
    requestLayout()
}

/** [EN] Takes the replacement off this button without showing the hidden content again (a rebuild moves it). [CN] 把替换视图从此按钮取下，但不恢复被隐藏的内容（重建时用于转移）。 */
internal fun View.cyl_detachTabButtonReplacement() {
    val replacement = cyl_tabButtonReplacement() ?: return
    (replacement.view.parent as? ViewGroup)?.removeView(replacement.view)
    setTag(R.id.cyl_tab_button_replacement, null)
}

private const val COVER_Z = 1000f

/** [EN] Hides or shows the parts of the button that the replacement takes the place of. [CN] 隐藏或显示被替换视图取代的按钮部分。 */
private fun View.cyl_applyHiddenPartsOfTabButton() {
    when (this) {
        is CYLTabBarItemButton -> cyl_applyHiddenParts()
        is CYLPlusButton -> {
            val replacement = cyl_tabButtonReplacement()
            imageView.alpha = if (replacement != null) 0f else 1f
            titleLabel.alpha = if (replacement?.isTabButton == true || replacement?.isCover == true) 0f else 1f
        }
    }
}

/**
 * [EN] Whether the tab's animation is loaded, so a cover lands where the icon is (`-cyl_isReady`): a tab with an animation file is ready
 *      once its animation view exists (iOS also asks that the image view is laid out); any other button is ready.
 * [CN] Tab 的动画是否已加载，封面才能落在图标位置（`-cyl_isReady`）：有动画文件的 Tab 在动画视图存在后就绪（iOS 还要求图片视图已布局）；其他按钮始终就绪。
 */
private fun View.cylIsTabButtonReady(): Boolean =
    this !is CYLTabBarItemButton || item.cyl_tabBarItemAnimationURL.isNullOrEmpty() || cyl_isTabBarItemAnimationReady()

private fun View.cylPutNewView(
    isTabButton: Boolean, newView: View, offset: CYLOffset, show: Boolean, isCover: Boolean, completion: CYLTabButtonReplaceCompletion?,
) {
    val host = this as? ViewGroup
    if (host == null || (this !is CYLTabBarItemButton && this !is CYLPlusButton)) {
        completion?.invoke(false, this, newView)
        return
    }
    val current = cyl_tabButtonReplacement()
    if (!show) {
        // [EN] Show the content again: take `newView` away when it is the one in place. [CN] 重新显示原内容：若 `newView` 是当前视图则移除。
        if (current?.view === newView) {
            cyl_detachTabButtonReplacement()
            newView.cyl_tabButtonCoverView = false
            newView.translationZ = 0f
            cyl_applyHiddenPartsOfTabButton()
            if (isCover) cylResumeBadge()
            requestLayout()
        } else if (isCover) {
            cylResumeBadge()
        }
        completion?.invoke(false, this, newView)
        return
    }
    if (current != null && current.view !== newView) {
        cyl_detachTabButtonReplacement()
        current.view.cyl_tabButtonCoverView = false
    }
    val density = resources.displayMetrics.density
    newView.translationX = offset.horizontal * density
    newView.translationY = offset.vertical * density
    cyl_attachTabButtonReplacement(CYLTabButtonReplacement(newView, isTabButton, isCover))
    if (isCover) cylClearBadge()
    completion?.invoke(true, this, newView)
}

/**
 * [EN] `-cyl_replaceTabImageViewWithNewView:show:`: shows `newView` in place of the tab's image view, or the image view again with
 *      `show = false` (the view is taken away).
 * [CN] 用 `newView` 取代 Tab 的图片视图显示；`show = false` 时重新显示图片视图（移除该视图）。
 */
fun View.cyl_replaceTabImageViewWithNewView(newView: View, show: Boolean) = cyl_replaceTabImageViewWithNewView(newView, CYLOffset.zero, show, null)

/**
 * [EN] `-cyl_replaceTabImageViewWithNewView:offset:show:completion:`: the same, moved by `offset` (dp), then `completion` with the result.
 * [CN] 同上，并按 `offset`（dp）移动，完成后以结果调用 `completion`。
 */
fun View.cyl_replaceTabImageViewWithNewView(newView: View, offset: CYLOffset, show: Boolean, completion: CYLTabButtonReplaceCompletion?) =
    cylPutNewView(false, newView, offset, show, false, completion)

/**
 * [EN] `-cyl_replaceTabButtonWithNewView:show:`: shows `newView` in place of the whole tab button (image view and title). [CN] 用 `newView` 取代整个 Tab 按钮（图片视图与标题）显示。
 */
fun View.cyl_replaceTabButtonWithNewView(newView: View, show: Boolean) = cyl_replaceTabButtonWithNewView(newView, CYLOffset.zero, show, null)

/**
 * [EN] `-cyl_replaceTabButtonWithNewView:offset:show:completion:`. [CN] 同上，并带偏移与完成回调。
 */
fun View.cyl_replaceTabButtonWithNewView(newView: View, offset: CYLOffset, show: Boolean, completion: CYLTabButtonReplaceCompletion?) =
    cylPutNewView(true, newView, offset, show, false, completion)

/**
 * [EN] `-cyl_coverTabImageViewOrTabButton:newView:offset:show:delayIfNeededForSeconds:completion:`: covers the image view (or the
 *      whole button) with `newView`; everything else of the button is hidden and its badge cleared while it shows, as on iOS. Waits
 *      `delayIfNeededForSeconds` while the tab's animation is not loaded yet. `show = false` takes the cover away and resumes the badge.
 * [CN] 用 `newView` 覆盖图片视图（或整个按钮）；显示期间按钮的其他内容被隐藏、角标被清除，与 iOS 相同。Tab 的动画尚未加载时等待
 *      `delayIfNeededForSeconds` 秒。`show = false` 时移除封面并恢复角标。
 */
fun View.cyl_coverTabImageViewOrTabButton(
    isTabButton: Boolean, newView: View, offset: CYLOffset, show: Boolean, delayIfNeededForSeconds: Float, completion: CYLTabButtonReplaceCompletion?,
) {
    val delay = if (cylIsTabButtonReady()) 0L else (maxOf(delayIfNeededForSeconds, 0f) * 1000).toLong()
    if (delay == 0L) cylPutNewView(isTabButton, newView, offset, show, true, completion)
    else Handler(Looper.getMainLooper()).postDelayed({ cylPutNewView(isTabButton, newView, offset, show, true, completion) }, delay)
}

/**
 * [EN] `-cyl_coverSeclectContentTabImageViewOrTabButton:...`: iOS applies it to the Liquid Glass platter's selected-state control,
 *      or to the control itself when there is none; Android has no platter, so it covers the control itself.
 * [CN] iOS 把它作用于液态玻璃 Platter 的选中态控件，没有时作用于控件自身；Android 没有 Platter，因此覆盖控件自身。
 */
fun View.cyl_coverSeclectContentTabImageViewOrTabButton(
    isTabButton: Boolean, newView: View, offset: CYLOffset, show: Boolean, delayIfNeededForSeconds: Float, completion: CYLTabButtonReplaceCompletion?,
) = cyl_coverTabImageViewOrTabButton(isTabButton, newView, offset, show, delayIfNeededForSeconds, completion)

/**
 * [EN] `-cyl_coverVisiableTabImageViewOrTabButton:newView:...`: the visible content, which is the control itself without a platter. [CN] 当前可见的内容；没有 Platter 时即控件自身。
 */
fun View.cyl_coverVisiableTabImageViewOrTabButton(
    isTabButton: Boolean, newView: View, offset: CYLOffset, show: Boolean, delayIfNeededForSeconds: Float, completion: CYLTabButtonReplaceCompletion?,
) = cyl_coverSeclectContentTabImageViewOrTabButton(isTabButton, newView, offset, show, delayIfNeededForSeconds, completion)

/**
 * [EN] `-cyl_coverVisiableTabImageViewOrTabButton:contentNewView:seclectContentNewView:...`: iOS covers the normal content with
 *      `contentNewView` and the platter's selected content with `seclectContentNewView`; Android has one control per tab, so only
 *      `contentNewView` is shown and `seclectContentNewView` is ignored.
 * [CN] iOS 用 `contentNewView` 覆盖常态内容，用 `seclectContentNewView` 覆盖 Platter 的选中态内容；Android 每个 Tab 只有一个控件，因此只显示
 *      `contentNewView`，忽略 `seclectContentNewView`。
 */
fun View.cyl_coverVisiableTabImageViewOrTabButton(
    isTabButton: Boolean, contentNewView: View, @Suppress("UNUSED_PARAMETER") seclectContentNewView: View, offset: CYLOffset, show: Boolean,
    delayIfNeededForSeconds: Float, completion: CYLTabButtonReplaceCompletion?,
) = cyl_coverTabImageViewOrTabButton(isTabButton, contentNewView, offset, show, delayIfNeededForSeconds, completion)
