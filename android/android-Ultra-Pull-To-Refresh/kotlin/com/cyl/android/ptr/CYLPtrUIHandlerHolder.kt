// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrUIHandlerHolder; behavior is unchanged.
// [CN] 译自 in.srain.cube.views.ptr.PtrUIHandlerHolder，行为不变。
package com.cyl.android.ptr

import com.cyl.android.ptr.indicator.CYLPtrIndicator

/** Original: PtrUIHandlerHolder. [EN] A singly linked list wrapping handlers. [CN] 包装 handler 的单向链表。 */
internal class CYLPtrUIHandlerHolder private constructor() : CYLPtrUIHandler {
    private var handler: CYLPtrUIHandler? = null
    private var next: CYLPtrUIHandlerHolder? = null

    private fun contains(handler: CYLPtrUIHandler): Boolean = this.handler != null && this.handler === handler

    fun hasHandler(): Boolean = handler != null

    private inline fun forEachHandler(action: (CYLPtrUIHandler) -> Unit) {
        var current: CYLPtrUIHandlerHolder? = this
        while (current != null) {
            current.handler?.let(action)
            current = current.next
        }
    }

    override fun onUIReset(frame: CYLPtrFrameLayout) = forEachHandler { it.onUIReset(frame) }

    override fun onUIRefreshPrepare(frame: CYLPtrFrameLayout) {
        if (!hasHandler()) return
        forEachHandler { it.onUIRefreshPrepare(frame) }
    }

    override fun onUIRefreshBegin(frame: CYLPtrFrameLayout) = forEachHandler { it.onUIRefreshBegin(frame) }

    override fun onUIRefreshComplete(frame: CYLPtrFrameLayout) = forEachHandler { it.onUIRefreshComplete(frame) }

    override fun onUIPositionChange(
        frame: CYLPtrFrameLayout,
        isUnderTouch: Boolean,
        status: Byte,
        ptrIndicator: CYLPtrIndicator,
    ) = forEachHandler { it.onUIPositionChange(frame, isUnderTouch, status, ptrIndicator) }

    companion object {
        fun create(): CYLPtrUIHandlerHolder = CYLPtrUIHandlerHolder()

        fun addHandler(head: CYLPtrUIHandlerHolder?, handler: CYLPtrUIHandler?) {
            if (handler == null || head == null) return
            if (head.handler == null) {
                head.handler = handler
                return
            }
            var current: CYLPtrUIHandlerHolder = head
            while (true) {
                if (current.contains(handler)) return // duplicated
                current = current.next ?: break
            }
            current.next = CYLPtrUIHandlerHolder().also { it.handler = handler }
        }

        fun removeHandler(head: CYLPtrUIHandlerHolder?, handler: CYLPtrUIHandler?): CYLPtrUIHandlerHolder? {
            if (head == null || handler == null || head.handler == null) return head
            var newHead: CYLPtrUIHandlerHolder? = head
            var current: CYLPtrUIHandlerHolder? = head
            var pre: CYLPtrUIHandlerHolder? = null
            do {
                val node = current!!
                if (node.contains(handler)) {
                    // delete current: link pre to next, unlink next from current
                    val following = node.next
                    node.next = null
                    if (pre == null) newHead = following else pre.next = following
                    current = following
                } else {
                    pre = node
                    current = node.next
                }
            } while (current != null)
            return newHead ?: CYLPtrUIHandlerHolder()
        }
    }
}
