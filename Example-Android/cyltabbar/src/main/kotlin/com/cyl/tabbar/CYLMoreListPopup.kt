package com.cyl.tabbar

import android.content.Context
import android.graphics.drawable.Drawable
import android.view.View
import android.widget.ArrayAdapter
import android.widget.ListPopupWindow

/**
 * [EN] One row of the popup list of "More": its title, icon, whether a badge shows on it, and whether it is the current one.
 * [CN] 「更多」弹出列表的一行：标题、图标、是否显示角标、是否为当前项。
 */
internal data class CYLMoreListRow(val title: String, val icon: Drawable?, val badge: Boolean, val checked: Boolean)

/**
 * [EN] The one place that draws the popup list of "More" in a host (React Native, Flutter): it takes the rows, an anchor view and the
 *      callbacks, shows or dismisses the popup, and knows nothing about tabs or the controller. A later card style replaces only this class;
 *      the icon, badge and checked state of a row are carried for it and not drawn yet. The native bar shows the library's page for "More"
 *      and does not go through it.
 * [CN] 在宿主（React Native、Flutter）中绘制「更多」弹出列表的唯一位置：接收各行、锚点视图与回调，显示或关闭弹窗，不了解 Tab 与控制器。
 *      之后换成卡片样式时只替换这个类；各行的图标、角标与选中状态已传入，暂未绘制。原生 TabBar 用库自己的页面显示「更多」，不经过它。
 */
internal class CYLMoreListPopup(private val context: Context) {
    private var popup: ListPopupWindow? = null

    /**
     * [EN] Whether the popup is on screen. [CN] 弹窗是否正在显示。
     */
    val isShowing: Boolean get() = popup?.isShowing == true

    /**
     * [EN] Shows the rows on the anchor; `onChoose` gets the row's position, `onDismiss` runs when the popup goes away for any reason.
     * [CN] 在锚点上显示各行；`onChoose` 得到所选行的位置，弹窗因任何原因消失时执行 `onDismiss`。
     */
    fun show(rows: List<CYLMoreListRow>, anchor: View, onChoose: (Int) -> Unit, onDismiss: () -> Unit) {
        dismiss()
        popup = ListPopupWindow(context).apply {
            anchorView = anchor
            isModal = true
            setAdapter(ArrayAdapter(context, android.R.layout.simple_list_item_1, rows.map { it.title }))
            width = (context.resources.displayMetrics.density * LIST_WIDTH_DP).toInt()
            setOnItemClickListener { _, _, position, _ -> onChoose(position) }
            setOnDismissListener { if (popup === this) popup = null; onDismiss() }
            show()
        }
    }

    /**
     * [EN] Closes the popup if it is open. [CN] 如果弹窗已打开则关闭。
     */
    fun dismiss() {
        val shown = popup ?: return
        popup = null
        shown.dismiss()
    }

    private companion object {
        /**
         * [EN] The width of the list, in dp. [CN] 列表的宽度（dp）。
         */
        const val LIST_WIDTH_DP = 220
    }
}
