/**
 * [EN] Tests of the login completion's answer (src/demo/LoginCompletion.ts): the newest tap seen when the login was requested, 0 when no
 *      tap came before, and null when a tap came after. Run: `node ../node_modules/jest/bin/jest.js src/demo/__tests__/LoginCompletion` in the example.
 * [CN] 登录完成应答的测试（src/demo/LoginCompletion.ts）：请求登录时最新的点击编号；之前没有点击时为 0；之后有点击时为 null。
 */
import { describe, expect, it } from '@jest/globals';

import { loginCompletionAnswer } from '../LoginCompletion';

describe('loginCompletionAnswer', () => {
  it('answers with the newest tap seen when the login was requested', () => {
    expect(loginCompletionAnswer(2, 2)).toBe(2);
  });

  it("answers 0, the app's own choice, when no tap came before the login", () => {
    expect(loginCompletionAnswer(0, 0)).toBe(0);
  });

  it('gives no answer when a tap came after the login was requested', () => {
    expect(loginCompletionAnswer(0, 1)).toBeNull();
    expect(loginCompletionAnswer(2, 3)).toBeNull();
  });
});
