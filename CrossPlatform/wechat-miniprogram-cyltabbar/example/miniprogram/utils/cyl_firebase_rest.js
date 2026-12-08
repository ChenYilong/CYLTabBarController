/**
 * [EN] Firebase Remote Config for the mini program skin demo (pages/remote-config-skin), over the REST endpoint the Firebase SDKs use
 *      (`namespaces/firebase:fetch`): Firebase has no mini program SDK, so the demo calls it as a registered **Web app** of the project. The Web
 *      app's settings (`projectId`, `apiKey`, `appId` of the form `1:<number>:web:<hex>`) are in utils/cyl_firebase_web_config.js
 *      (`module.exports = {projectId, apiKey, appId}`), which is never committed (.gitignore); without it the demo uses its fake server. The
 *      request domain https://firebaseremoteconfig.googleapis.com must be in the mini program's allowed request domains (or domain checks off in
 *      DevTools), and googleapis.com is not reachable from mainland China. The same rules as the HarmonyOS demo's CYLFirebaseRest.ts. Only the
 *      example has this: the cyl-tab-bar component never names Firebase (scripts/check-core-without-firebase.py). Not run against the real project yet.
 * [CN] 小程序换肤演示（pages/remote-config-skin）的 Firebase Remote Config，使用 Firebase SDK 所用的 REST 接口（`namespaces/firebase:fetch`）：Firebase
 *      没有小程序 SDK，因此演示以项目中已注册的 **Web 应用**身份调用。Web 应用的设置（`projectId`、`apiKey`、形如 `1:<数字>:web:<十六进制>` 的 `appId`）位于
 *      utils/cyl_firebase_web_config.js（`module.exports = {projectId, apiKey, appId}`），该文件从不提交（.gitignore）；没有它时演示使用 fake 服务器。
 *      请求域名 https://firebaseremoteconfig.googleapis.com 必须加入小程序的 request 合法域名（或在开发者工具中关闭域名校验），且 googleapis.com 在中国大陆
 *      无法访问。规则与鸿蒙演示的 CYLFirebaseRest.ts 相同。只有示例有它：cyl-tab-bar 组件从不提到 Firebase（scripts/check-core-without-firebase.py）。
 *      尚未对真实项目运行。
 */
'use strict'

/**
 * [EN] The Web app's settings of `value` (an object with the three keys, e.g. Firebase's web config), or null when one is missing or `appId` is
 *      not a Web app's.
 * [CN] `value` 中的 Web 应用设置（含三个键的对象，例如 Firebase 的 Web 配置）；缺少任一项或 `appId` 不属于 Web 应用时为 null。
 */
function cylFirebaseWebConfigOf(value) {
  if (!value || typeof value !== 'object') return null
  const field = (key) => (typeof value[key] === 'string' ? value[key].trim() : '')
  const config = { projectId: field('projectId'), apiKey: field('apiKey'), appId: field('appId') }
  if (!config.projectId || !config.apiKey || config.appId.indexOf(':web:') < 0) return null
  // [EN] Sent as Referer when the API key is restricted to websites (secret CYL_FIREBASE_WEB_REFERER). [CN] API key 限制为网站时作为 Referer 发送（secret CYL_FIREBASE_WEB_REFERER）。
  if (field('referer')) config.referer = field('referer')
  return config
}

/**
 * [EN] The fetch request of `config` for `wx.request`: {url, method, header, data}. `instanceId`: an id of this installation (22 characters).
 *      `referer`: sent when the API key is restricted to websites.
 * [CN] `config` 的拉取请求（用于 `wx.request`）：{url, method, header, data}。`instanceId`：本次安装的标识（22 个字符）。`referer`：API key 限制为网站时发送。
 */
function cylFirebaseFetchRequest(config, instanceId, referer) {
  const header = { 'Content-Type': 'application/json', 'X-Goog-Api-Key': config.apiKey }
  const sentReferer = referer === undefined ? config.referer : referer
  if (sentReferer) header.Referer = sentReferer
  return {
    url: `https://firebaseremoteconfig.googleapis.com/v1/projects/${encodeURIComponent(config.projectId)}/namespaces/firebase:fetch`,
    method: 'POST',
    header,
    data: JSON.stringify({ appId: config.appId, appInstanceId: instanceId, sdkVersion: 'cyl-remote-config-demo-miniprogram' }),
  }
}

/**
 * [EN] The values of a fetch answer (`{"entries": {...}, "state": "UPDATE"}`; `data` as text or as the object wx.request parsed). Throws for an
 *      HTTP error, and when nothing is published ("NO_TEMPLATE", "EMPTY_CONFIG"), so the defaults stay.
 * [CN] 拉取应答中的值（`{"entries": {...}, "state": "UPDATE"}`；`data` 为文本或 wx.request 已解析的对象）。HTTP 出错时，以及没有发布内容（"NO_TEMPLATE"、
 *      "EMPTY_CONFIG"）时抛出错误，使默认值保持不变。
 */
function cylValuesFromFetchAnswer(statusCode, data) {
  const text = typeof data === 'string' ? data : JSON.stringify(data)
  if (!(statusCode >= 200 && statusCode <= 299)) throw new Error(`HTTP ${statusCode}: ${String(text).slice(0, 300)}`)
  const answer = typeof data === 'string' ? JSON.parse(data) : (data || {})
  const values = {}
  const entries = answer.entries
  if (entries && typeof entries === 'object') Object.keys(entries).forEach((key) => { values[key] = String(entries[key]) })
  if (Object.keys(values).length === 0) throw new Error(`Remote Config returned no values (state: ${answer.state || 'none'}).`)
  return values
}

/** [EN] A random installation id of 22 letters and digits. [CN] 22 个字母与数字组成的随机安装标识。 */
function cylRandomInstanceId(random) {
  const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
  const next = random || Math.random
  let id = ''
  for (let i = 0; i < 22; i += 1) id += letters.charAt(Math.floor(next() * letters.length))
  return id
}

/**
 * [EN] A backend for cylSkinClient with the fake backend's `fetch(callback)`: `request` is `wx.request`, `nextVersion()` numbers the values
 *      (the REST answer has no version the demo shows). The callback gets (error) or (null, {version, values}).
 * [CN] 供 cylSkinClient 使用的后端，与 fake 后端的 `fetch(callback)` 相同：`request` 为 `wx.request`，`nextVersion()` 为值编号（REST 应答中没有演示显示的版本）。
 *      回调得到 (error) 或 (null, {version, values})。
 */
function cylFirebaseRestBackend(config, request, nextVersion, instanceId) {
  const id = instanceId || cylRandomInstanceId()
  return {
    fetch(callback) {
      request(Object.assign(cylFirebaseFetchRequest(config, id), {
        success(response) {
          let values
          try {
            values = cylValuesFromFetchAnswer(response.statusCode, response.data)
          } catch (error) {
            callback(error)
            return
          }
          callback(null, { version: nextVersion(), values })
        },
        fail(error) {
          callback(new Error((error && error.errMsg) || 'request failed'))
        },
      }))
    },
  }
}

module.exports = { cylFirebaseWebConfigOf, cylFirebaseFetchRequest, cylValuesFromFetchAnswer, cylRandomInstanceId, cylFirebaseRestBackend }
