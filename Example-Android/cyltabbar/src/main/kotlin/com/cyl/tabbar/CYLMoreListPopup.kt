package com.cyl.tabbar

import android.content.Context
import android.view.View
import android.widget.ArrayAdapter
import android.widget.ListPopupWindow

/**
 * [EN] One row of the popup list of "More": the text it shows and speaks, the tab's accessibility label, else its title.
 * [CN] 「更多」弹出列表的一行：显示并朗读的文字，即 Tab 的无障碍标签，没有则为标题。
 */
internal data class CYLMoreListRow(val title: String)

/**
 * [EN] The one place that draws the popup list of "More" in a host (React Native, Flutter): it takes the rows, an anchor view and the
 *      callbacks, shows or dismisses the popup, and knows nothing about tabs or the controller. A row is its text only: no icon, badge
 *      or checked state is drawn, as built until the Android More sheet replaces this class. The native bar shows the library's page for
 *      "More" and does not go through it.
 * [CN] 在宿主（React Native、Flutter）中绘制「更多」弹出列表的唯一位置：接收各行、锚点视图与回调，显示或关闭弹窗，不了解 Tab 与控制器。
 *      一行只有文字：不绘制图标、角标与选中状态，以现状为准，直到 Android 的 More 面板取代这个类。原生 TabBar 用库自己的页面显示「更多」，不经过它。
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
