// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrUIHandler; behavior is unchanged.
// [CN] 译自 in.srain.cube.views.ptr.PtrUIHandler，行为不变。
package com.cyl.android.ptr

import com.cyl.android.ptr.indicator.CYLPtrIndicator

/** Original: PtrUIHandler. */
interface CYLPtrUIHandler {
    /** [EN] The content reached the top and the refresh completed: reset. [CN] 刷新完成并回到顶部后复位。 */
    fun onUIReset(frame: CYLPtrFrameLayout)

    /** [EN] Prepare for loading. [CN] 准备加载。 */
    fun onUIRefreshPrepare(frame: CYLPtrFrameLayout)

    /** [EN] Show the refreshing UI. [CN] 显示刷新中界面。 */
    fun onUIRefreshBegin(frame: CYLPtrFrameLayout)

    /** [EN] Show the UI after the refresh. [CN] 刷新完成后的界面。 */
    fun onUIRefreshComplete(frame: CYLPtrFrameLayout)

    fun onUIPositionChange(frame: CYLPtrFrameLayout, isUnderTouch: Boolean, status: Byte, ptrIndicator: CYLPtrIndicator)
}
