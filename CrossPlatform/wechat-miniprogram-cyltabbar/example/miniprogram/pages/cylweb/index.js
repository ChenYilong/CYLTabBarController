/**
 * [EN] cylweb: the example page of the web version of CYLAnimatedItemView (CrossPlatform/cylweb) in a web-view. Serve it
 *      first with `node CrossPlatform/cylweb/example/serve.mjs`, and in DevTools tick "Details > Local settings > Do not
 *      verify valid domain names". A real device opens only an HTTPS business domain set in the WeChat admin console: put
 *      your own address here.
 * [CN] cylweb：在 web-view 中显示 Web 版 CYLAnimatedItemView（CrossPlatform/cylweb）的示例页。先运行
 *      `node CrossPlatform/cylweb/example/serve.mjs`，并在开发者工具中勾选「详情 > 本地设置 > 不校验合法域名」。真机只能打开
 *      微信后台配置的 HTTPS 业务域名：请在此改为自己的地址。
 */
Page({
  data: { url: 'http://127.0.0.1:8765/example/index.html' },
});
