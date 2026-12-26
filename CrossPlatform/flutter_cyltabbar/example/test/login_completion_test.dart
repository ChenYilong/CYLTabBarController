// Tests of the login completion's answer (lib/demo/login_completion.dart): the newest tap seen when the login was requested, 0 when no tap
// came before, and nothing when a tap came after. Run: `flutter test test/login_completion_test.dart`.
// 登录完成应答的测试（lib/demo/login_completion.dart）：请求登录时最新的点击编号；之前没有点击时为 0；之后有点击时不应答。

import 'package:flutter_test/flutter_test.dart';

import '../lib/demo/login_completion.dart';

void main() {
  test('answers with the newest tap seen when the login was requested', () {
    expect(loginCompletionAnswer(tapNumberWhenRequested: 2, latestTapNumber: 2), 2);
  });

  test("answers 0, the app's own choice, when no tap came before the login", () {
    expect(loginCompletionAnswer(tapNumberWhenRequested: 0, latestTapNumber: 0), 0);
  });

  test('gives no answer when a tap came after the login was requested', () {
    expect(loginCompletionAnswer(tapNumberWhenRequested: 0, latestTapNumber: 1), isNull);
    expect(loginCompletionAnswer(tapNumberWhenRequested: 2, latestTapNumber: 3), isNull);
  });
}
