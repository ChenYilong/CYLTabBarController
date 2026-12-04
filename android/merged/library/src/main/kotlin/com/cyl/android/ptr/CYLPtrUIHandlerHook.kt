// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrUIHandlerHook; behavior is unchanged.
// [CN] 译自 in.srain.cube.views.ptr.PtrUIHandlerHook，行为不变。
package com.cyl.android.ptr

/**
 * Original: PtrUIHandlerHook.
 *
 * [EN] Runs a hook runnable once; call [resume] when it is done. After it has run, [takeOver] calls the resume action directly.
 * [CN] 只运行一次的钩子；完成后调用 [resume]，之后 [takeOver] 直接执行恢复动作。
 */
abstract class CYLPtrUIHandlerHook : Runnable {
    private var resumeAction: Runnable? = null
    private var status: Byte = STATUS_PREPARE

    fun takeOver() = takeOver(null)

    fun takeOver(resumeAction: Runnable?) {
        if (resumeAction != null) this.resumeAction = resumeAction
        when (status) {
            STATUS_PREPARE -> {
                status = STATUS_IN_HOOK
                run()
            }
            STATUS_IN_HOOK -> Unit
            STATUS_RESUMED -> resume()
        }
    }

    fun reset() {
        status = STATUS_PREPARE
    }

    fun resume() {
        resumeAction?.run()
        status = STATUS_RESUMED
    }

    /** [EN] A hook always has a resume action. [CN] 钩子必须有恢复动作。 */
    fun setResumeAction(runnable: Runnable?) {
        resumeAction = runnable
    }

    private companion object {
        const val STATUS_PREPARE: Byte = 0
        const val STATUS_IN_HOOK: Byte = 1
        const val STATUS_RESUMED: Byte = 2
    }
}
