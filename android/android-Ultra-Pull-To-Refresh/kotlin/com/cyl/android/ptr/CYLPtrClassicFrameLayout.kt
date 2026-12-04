// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrClassicFrameLayout.
// [CN] 译自 PtrClassicFrameLayout。
package com.cyl.android.ptr

import android.content.Context
import android.util.AttributeSet

/** Original: PtrClassicFrameLayout. */
open class CYLPtrClassicFrameLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyle: Int = 0,
) : CYLPtrFrameLayout(context, attrs, defStyle) {

    private val mPtrClassicHeader: CYLPtrClassicDefaultHeader = CYLPtrClassicDefaultHeader(context).also {
        setHeaderView(it)
        addPtrUIHandler(it)
    }

    fun getHeader(): CYLPtrClassicDefaultHeader = mPtrClassicHeader

    /** [EN] Specify the last update time by this key. [CN] 用这个 key 指定上次更新时间。 */
    fun setLastUpdateTimeKey(key: String?) = mPtrClassicHeader.setLastUpdateTimeKey(key)

    /** [EN] Use an object to specify the last update time. [CN] 用对象指定上次更新时间。 */
    fun setLastUpdateTimeRelateObject(obj: Any) = mPtrClassicHeader.setLastUpdateTimeRelateObject(obj)
}
