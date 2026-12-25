/**
 * [EN] The store of the tab order on the Mini Program (docs/More-Sheet.md, "Saving and applying"): `wx.getStorageSync`, `setStorageSync` and
 *      `removeStorageSync` over a JSON text of identifiers, behind the `{ get(key), set(key, text), remove(key) }` of the order session. The
 *      `wx` of the runtime is read at each call, so a runtime without storage (or one that throws, as a full quota does) stores nothing and
 *      never breaks the bar. A missing key reads as nothing: `getStorageSync` answers '' for it, which is nothing here, and so is any value that is
 *      not text. Run in the WeChat DevTools simulator (MP3, MP10), unverified on a device.
 * [CN] 小程序里 Tab 顺序的存储（docs/More-Sheet.md「Saving and applying」）：以标识的 JSON 文本使用 `wx.getStorageSync`、`setStorageSync` 与
 *      `removeStorageSync`，位于顺序会话的 `{ get(key), set(key, text), remove(key) }` 之后。每次调用时才读取运行时的 `wx`，因此没有存储的运行时
 *      （或像存储已满那样抛出异常的运行时）什么也不存，也不会破坏 TabBar。缺失的键读作「无」：`getStorageSync` 对它返回 ''，在这里就是「无」；
 *      任何不是文本的值同样如此。已在微信开发者工具模拟器中运行（MP3、MP10），尚未在真机上验证。
 */
'use strict';

const runtime = () => (typeof wx === 'undefined' ? null : wx);

function createWxOrderStorage() {
  return {
    get(key) {
      const api = runtime();
      if (!key || !api || typeof api.getStorageSync !== 'function') {
        return undefined;
      }
      try {
        const value = api.getStorageSync(key);
        return typeof value === 'string' && value ? value : undefined;
      } catch (error) {
        // [EN] A storage that throws reads as nothing saved, so the bar shows the app's order. [CN] 抛出异常的存储读作「未保存任何内容」，TabBar 显示 App 自己的顺序。
        return undefined;
      }
    },
    set(key, text) {
      const api = runtime();
      if (!key || !api || typeof api.setStorageSync !== 'function') {
        return;
      }
      try {
        api.setStorageSync(key, text);
      } catch (error) {
        // [EN] A full quota or a blocked store keeps the order in the bar only, until the order is read again (the page is shown again or the tabs are set again). [CN] 存储已满或被禁用时，顺序只保留在栏上，直到再次读取顺序（页面再次显示或再次设置 Tab）。
      }
    },
    remove(key) {
      const api = runtime();
      if (!key || !api || typeof api.removeStorageSync !== 'function') {
        return;
      }
      try {
        api.removeStorageSync(key);
      } catch (error) {
        // [EN] As for `set`. [CN] 与 `set` 相同。
      }
    },
  };
}

module.exports = { createWxOrderStorage };
