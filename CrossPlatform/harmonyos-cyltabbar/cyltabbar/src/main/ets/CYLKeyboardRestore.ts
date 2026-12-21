/**
 * [EN] Whether the keyboard coming up shows a tab bar that scrolling hid or minimized. Pure logic, unit tested with Node
 *      (test/CYLKeyboardRestore.test.mjs). Internal: not exported from Index.ets.
 * [CN] 键盘弹出时是否重新显示被滚动隐藏或缩小的 TabBar。纯逻辑，用 Node 做单元测试（test/CYLKeyboardRestore.test.mjs）。
 *      内部使用：不从 Index.ets 导出。
 */

/**
 * [EN] True when the keyboard comes up (`height` > 0 and it was not shown) while the bar is hidden (`scrollHidden`) or, on Liquid Glass, minimized
 *      (`glassCollapsed`), as iOS does on UIKeyboardWillShowNotification. UNVERIFIED (static, 2026-12-21).
 * [CN] 键盘弹出（`height` > 0 且此前未显示）且 TabBar 处于隐藏（`scrollHidden`）或液态玻璃缩小（`glassCollapsed`）状态时为 true，与 iOS 在
 *      UIKeyboardWillShowNotification 时的处理相同。未验证（静态编写，2026-12-21）。
 */
export function cylKeyboardRestores(height: number, keyboardShown: boolean, scrollHidden: boolean, glassCollapsed: boolean): boolean {
  return height > 0 && !keyboardShown && (scrollHidden || glassCollapsed);
}
