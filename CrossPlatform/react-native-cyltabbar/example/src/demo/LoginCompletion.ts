/**
 * [EN] What a login completion answers: the number of the newest tap seen when the login was requested; null when a tap came after
 *      it (the login tab is then not selected, and that tap keeps its tab). 0 is the app's own choice, which the host always applies.
 * [CN] 登录完成时的应答：请求登录时最新一次点击的编号；之后有点击则为 null（此时不选中登录的 Tab，该点击保留其 Tab）。0 表示 App 自己的选择，宿主总会应用。
 */
export function loginCompletionAnswer(tapNumberWhenRequested: number, latestTapNumber: number): number | null {
  return tapNumberWhenRequested === latestTapNumber ? tapNumberWhenRequested : null;
}
