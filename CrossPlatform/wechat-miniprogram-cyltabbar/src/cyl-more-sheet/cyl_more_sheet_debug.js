/**
 * [EN] The debugging switch of the More sheet: with `log` on, opening a sheet that is a plain list (reordering off, or a tab without its own explicit
 *      identifier) prints why, as the debug build of iOS does. A mini program has no compile-time defines, so the switch is a value in the source: change it,
 *      rebuild in the developer tools, and change it back before committing. It is off here; never publish a version with it on.
 * [CN] More 面板的调试开关：`log` 为 true 时，打开的面板是普通列表（关闭排序，或有 Tab 没有自己的显式标识）会打印原因，与 iOS 的调试构建相同。小程序没有编译期宏，因此开关是源码中的一个值：
 *      修改后在开发者工具中重新编译，提交前改回。这里为关闭；不要发布开启了它的版本。
 */
const CYL_MORE_SHEET_DEBUG = { log: false };

/**
 * [EN] The line for a plain list, by the reason the session gives ('off' or 'identifiers'); '' for any other reason.
 * [CN] 普通列表的那一行日志，由会话给出的原因决定（'off' 或 'identifiers'）；其他原因为 ''。
 */
function cylMoreSheetPlainMessage(reason) {
  if (reason === 'off') {
    return 'CYLTabBarController: the More sheet cannot reorder: reordering is off.';
  }
  if (reason === 'identifiers') {
    return 'CYLTabBarController: the More sheet cannot reorder: every tab needs its own explicit identifier.';
  }
  return '';
}

module.exports = { CYL_MORE_SHEET_DEBUG, cylMoreSheetPlainMessage };
