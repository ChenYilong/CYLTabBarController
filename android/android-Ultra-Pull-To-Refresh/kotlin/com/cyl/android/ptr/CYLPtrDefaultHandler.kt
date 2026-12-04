// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrDefaultHandler; behavior is unchanged.
// [CN] 译自 in.srain.cube.views.ptr.PtrDefaultHandler，行为不变。
package com.cyl.android.ptr

import android.view.View

/** Original: PtrDefaultHandler. The SDK < 14 branch is dropped: minSdk of this library is above 14. */
abstract class CYLPtrDefaultHandler : CYLPtrHandler {
    override fun checkCanDoRefresh(frame: CYLPtrFrameLayout, content: View?, header: View?): Boolean =
        checkContentCanBePulledDown(frame, content, header)

    companion object {
        @JvmStatic
        fun canChildScrollUp(view: View): Boolean = view.canScrollVertically(-1)

        /** [EN] Default check for "can pull to refresh". [CN] 默认的下拉刷新判断。 */
        @JvmStatic
        fun checkContentCanBePulledDown(frame: CYLPtrFrameLayout, content: View?, header: View?): Boolean =
            content != null && !canChildScrollUp(content)
    }
}
