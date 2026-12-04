// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.util.PtrCLog; the 5 x 3 overloads are kept for Java callers.
// [CN] 译自 PtrCLog；保留全部重载，供 Java 调用。
package com.cyl.android.ptr.util

import android.util.Log

/** Original: PtrCLog. */
object CYLPtrCLog {
    const val LEVEL_VERBOSE = 0
    const val LEVEL_DEBUG = 1
    const val LEVEL_INFO = 2
    const val LEVEL_WARNING = 3
    const val LEVEL_ERROR = 4
    const val LEVEL_FATAL = 5

    private var level = LEVEL_VERBOSE

    /** [EN] Levels lower than this one are not logged. [CN] 低于该级别的日志不输出。 */
    @JvmStatic
    fun setLogLevel(level: Int) {
        this.level = level
    }

    private fun format(msg: String, args: Array<out Any?>): String = if (args.isNotEmpty()) String.format(msg, *args) else msg

    @JvmStatic fun v(tag: String, msg: String) { if (level <= LEVEL_VERBOSE) Log.v(tag, msg) }
    @JvmStatic fun v(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_VERBOSE) Log.v(tag, msg, throwable) }
    @JvmStatic fun v(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_VERBOSE) Log.v(tag, format(msg, args)) }

    @JvmStatic fun d(tag: String, msg: String) { if (level <= LEVEL_DEBUG) Log.d(tag, msg) }
    @JvmStatic fun d(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_DEBUG) Log.d(tag, msg, throwable) }
    @JvmStatic fun d(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_DEBUG) Log.d(tag, format(msg, args)) }

    @JvmStatic fun i(tag: String, msg: String) { if (level <= LEVEL_INFO) Log.i(tag, msg) }
    @JvmStatic fun i(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_INFO) Log.i(tag, msg, throwable) }
    @JvmStatic fun i(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_INFO) Log.i(tag, format(msg, args)) }

    @JvmStatic fun w(tag: String, msg: String) { if (level <= LEVEL_WARNING) Log.w(tag, msg) }
    @JvmStatic fun w(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_WARNING) Log.w(tag, msg, throwable) }
    @JvmStatic fun w(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_WARNING) Log.w(tag, format(msg, args)) }

    @JvmStatic fun e(tag: String, msg: String) { if (level <= LEVEL_ERROR) Log.e(tag, msg) }
    @JvmStatic fun e(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_ERROR) Log.e(tag, msg, throwable) }
    @JvmStatic fun e(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_ERROR) Log.e(tag, format(msg, args)) }

    /** [EN] FATAL maps to Log.wtf like the original. [CN] 与原实现一致，FATAL 对应 Log.wtf。 */
    @JvmStatic fun f(tag: String, msg: String) { if (level <= LEVEL_FATAL) Log.wtf(tag, msg) }
    @JvmStatic fun f(tag: String, msg: String, throwable: Throwable) { if (level <= LEVEL_FATAL) Log.wtf(tag, msg, throwable) }
    @JvmStatic fun f(tag: String, msg: String, vararg args: Any?) { if (level <= LEVEL_FATAL) Log.wtf(tag, format(msg, args)) }
}
