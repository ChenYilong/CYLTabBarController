// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrHandler; behavior is unchanged.
// [CN] 译自 in.srain.cube.views.ptr.PtrHandler，行为不变。
package com.cyl.android.ptr

import android.view.View

/** Original: PtrHandler. */
interface CYLPtrHandler {
    /** [EN] Whether a refresh may start, e.g. the content is empty or its first child is in view. [CN] 能否开始刷新。 */
    fun checkCanDoRefresh(frame: CYLPtrFrameLayout, content: View?, header: View?): Boolean

    /** [EN] When the refresh begins. [CN] 刷新开始时调用。 */
    fun onRefreshBegin(frame: CYLPtrFrameLayout)
}
