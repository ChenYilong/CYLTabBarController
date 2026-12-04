// Android API of the same shape as SVPullToRefresh (MIT, Copyright (C) 2012 Sam Vermette), see ../LICENSE.
// [EN] SVPullToRefresh is a UIKit category (`UIScrollView+SVPullToRefresh`) and cannot be translated line by line. This class gives
//      Android the same public shape, on top of the translated Ultra-PTR core. Only the top position is implemented;
//      bottom position and infinite scrolling are TODO rows in docs/Android-Merged-Pull-To-Refresh.md.
// [CN] SVPullToRefresh 是 UIKit 分类，不能逐行翻译。本类在已翻译的 Ultra-PTR 核心上，给 Android 同样形状的公开 API。
//      目前只实现顶部位置；底部位置与无限滚动见 docs/Android-Merged-Pull-To-Refresh.md 中的 TODO 行。
package com.cyl.android.svpulltorefresh

import android.content.Context
import android.util.AttributeSet
import android.view.View
import com.cyl.android.ptr.CYLPtrClassicFrameLayout
import com.cyl.android.ptr.CYLPtrFrameLayout
import com.cyl.android.ptr.CYLPtrHandler

/** Original: SVPullToRefreshState. */
enum class CYLSVPullToRefreshState { STOPPED, TRIGGERED, LOADING, ALL }

/** Original: SVPullToRefreshPosition. Only [TOP] is implemented. */
enum class CYLSVPullToRefreshPosition { TOP, BOTTOM }

/**
 * Original: `UIScrollView (SVPullToRefresh)` and `SVPullToRefreshView`.
 *
 * [EN] Put the scrollable content inside this layout (it is the content view of the classic Ultra-PTR frame).
 * [CN] 把可滚动内容放进本布局（它是经典 Ultra-PTR 容器的内容视图）。
 */
open class CYLSVPullToRefreshLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyle: Int = 0,
) : CYLPtrClassicFrameLayout(context, attrs, defStyle) {

    private var actionHandler: (() -> Unit)? = null

    /** Original: `-addPullToRefreshWithActionHandler:`. */
    fun addPullToRefreshWithActionHandler(handler: () -> Unit) {
        actionHandler = handler
        setPtrHandler(object : CYLPtrHandler {
            override fun checkCanDoRefresh(frame: CYLPtrFrameLayout, content: View?, header: View?): Boolean =
                com.cyl.android.ptr.CYLPtrDefaultHandler.checkContentCanBePulledDown(frame, content, header)

            override fun onRefreshBegin(frame: CYLPtrFrameLayout) {
                actionHandler?.invoke()
            }
        })
    }

    /** Original: `-addPullToRefreshWithActionHandler:position:`. Only [CYLSVPullToRefreshPosition.TOP] is supported; BOTTOM is a TODO and does nothing. */
    fun addPullToRefreshWithActionHandler(handler: () -> Unit, position: CYLSVPullToRefreshPosition) {
        if (position == CYLSVPullToRefreshPosition.TOP) addPullToRefreshWithActionHandler(handler)
    }

    /** Original: `-triggerPullToRefresh`. */
    fun triggerPullToRefresh() = autoRefresh(true)

    /** Original: `pullToRefreshView`. */
    fun getPullToRefreshView(): View? = getHeaderView()

    /** Original: `showsPullToRefresh`. */
    fun getShowsPullToRefresh(): Boolean = getHeaderView()?.visibility == View.VISIBLE

    fun setShowsPullToRefresh(shows: Boolean) {
        getHeaderView()?.visibility = if (shows) View.VISIBLE else View.GONE
        isEnabled = shows
    }

    /** Original: `state`. */
    fun getState(): CYLSVPullToRefreshState = when (getStatus()) {
        CYLPtrFrameLayout.PTR_STATUS_PREPARE -> CYLSVPullToRefreshState.TRIGGERED
        CYLPtrFrameLayout.PTR_STATUS_LOADING -> CYLSVPullToRefreshState.LOADING
        else -> CYLSVPullToRefreshState.STOPPED
    }

    /** Original: `position`. */
    fun getPosition(): CYLSVPullToRefreshPosition = CYLSVPullToRefreshPosition.TOP

    /** Original: `-startAnimating`. */
    fun startAnimating() = autoRefresh(true)

    /** Original: `-stopAnimating`. */
    fun stopAnimating() = refreshComplete()
}
