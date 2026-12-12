/**
 * [EN] Firebase Remote Config for the HarmonyOS skin demo, over the REST endpoint the Firebase SDKs use (`namespaces/firebase:fetch`): Firebase has
 *      no HarmonyOS SDK, so the demo calls it as a registered **Web app** of the project. The Web app's settings (`projectId`, `apiKey`, `appId`
 *      of the form `1:<number>:web:<hex>`) are read from rawfile `RemoteConfigDemo/cyl_firebase_web_config.json`, which is never committed
 *      (.gitignore); without the file the demo uses its fake server. This file is the pure part (the request and the answer), tested with node;
 *      the page sends the request. Only the example has it: the library modules never name Firebase (scripts/check-core-without-firebase.py).
 *      Not run against the real project yet (the owner registers the Web app first).
 * [CN] 鸿蒙换肤演示的 Firebase Remote Config，使用 Firebase SDK 所用的 REST 接口（`namespaces/firebase:fetch`）：Firebase 没有 HarmonyOS SDK，
 *      因此演示以项目中已注册的 **Web 应用**身份调用。Web 应用的设置（`projectId`、`apiKey`、形如 `1:<数字>:web:<十六进制>` 的 `appId`）从 rawfile
 *      `RemoteConfigDemo/cyl_firebase_web_config.json` 读取，该文件从不提交（.gitignore）；没有该文件时演示使用 fake 服务器。本文件是纯逻辑部分（请求与应答），
 *      用 node 测试；由页面发送请求。只有示例有它：库模块从不提到 Firebase（scripts/check-core-without-firebase.py）。尚未对真实项目运行（需所有者先注册 Web 应用）。
 */

/** [EN] The rawfile with the Web app's settings. [CN] 存放 Web 应用设置的 rawfile。 */
export const CYL_FIREBASE_WEB_CONFIG_FILE: string = 'RemoteConfigDemo/cyl_firebase_web_config.json';

/** [EN] A registered Web app of the Firebase project. [CN] Firebase 项目中已注册的 Web 应用。 */
export interface CYLFirebaseWebConfig {
  projectId: string;
  apiKey: string;
  appId: string;
  /** [EN] Sent as Referer when the API key is restricted to websites (secret CYL_FIREBASE_WEB_REFERER). [CN] API key 限制为网站时作为 Referer 发送（secret CYL_FIREBASE_WEB_REFERER）。 */
  referer?: string;
}

/** [EN] One REST request. [CN] 一个 REST 请求。 */
export interface CYLFirebaseFetchRequest {
  url: string;
  headers: Record<string, string>;
  body: string;
}

/**
 * [EN] The Web app's settings of `text` (the file's JSON, or Firebase's web config object with the same three keys), or undefined when one is
 *      missing or `appId` is not a Web app's.
 * [CN] `text` 中的 Web 应用设置（文件的 JSON，或含相同三个键的 Firebase Web 配置对象）；缺少任一项或 `appId` 不属于 Web 应用时为 undefined。
 */
export function cylFirebaseWebConfigOf(text: string | undefined): CYLFirebaseWebConfig | undefined {
  if (text === undefined || text.trim().length === 0) {
    return undefined;
  }
  let root: Record<string, Object> | undefined;
  try {
    root = JSON.parse(text) as Record<string, Object>;
  } catch {
    // [EN] A file that is not JSON is no settings: the fake server is used. [CN] 不是 JSON 的文件不算设置：使用 fake 服务器。
    return undefined;
  }
  const field = (key: string): string => (root !== undefined && root !== null && typeof root[key] === 'string') ? (root[key] as string).trim() : '';
  const config: CYLFirebaseWebConfig = { projectId: field('projectId'), apiKey: field('apiKey'), appId: field('appId') };
  if (config.projectId.length === 0 || config.apiKey.length === 0 || !config.appId.includes(':web:')) {
    return undefined;
  }
  if (field('referer').length > 0) {
    config.referer = field('referer');
  }
  return config;
}

/**
 * [EN] The fetch request of `config`. `instanceId`: an id of this installation (22 characters); the server needs one, a random one per launch is
 *      enough for the demo. `referer` (default: the settings' `referer`): sent when the API key is restricted to websites.
 * [CN] `config` 的拉取请求。`instanceId`：本次安装的标识（22 个字符）；服务器需要它，演示每次启动用随机值即可。`referer`：API key 限制为网站时发送。
 */
export function cylFirebaseFetchRequest(config: CYLFirebaseWebConfig, instanceId: string, referer?: string): CYLFirebaseFetchRequest {
  const headers: Record<string, string> = { 'Content-Type': 'application/json', 'X-Goog-Api-Key': config.apiKey };
  referer ??= config.referer;
  if (referer !== undefined && referer.length > 0) {
    headers['Referer'] = referer;
  }
  const body: Record<string, string> = { appId: config.appId, appInstanceId: instanceId, sdkVersion: 'cyl-remote-config-demo-harmonyos' };
  return {
    url: `https://firebaseremoteconfig.googleapis.com/v1/projects/${encodeURIComponent(config.projectId)}/namespaces/firebase:fetch`,
    headers: headers,
    body: JSON.stringify(body),
  };
}

/**
 * [EN] The values of a fetch answer (`{"entries": {...}, "state": "UPDATE"}`). Throws for an HTTP error, and when nothing is published
 *      ("NO_TEMPLATE", "EMPTY_CONFIG"), so the defaults stay (the same rule as Android's `payloadFromFetchResponse`).
 * [CN] 拉取应答中的值（`{"entries": {...}, "state": "UPDATE"}`）。HTTP 出错时，以及没有发布内容（"NO_TEMPLATE"、"EMPTY_CONFIG"）时抛出错误，
 *      使默认值保持不变（与 Android 的 `payloadFromFetchResponse` 规则相同）。
 */
export function cylValuesFromFetchAnswer(status: number, text: string): Record<string, string> {
  if (status < 200 || status > 299) {
    throw new Error(`HTTP ${status}: ${text.substring(0, 300)}`);
  }
  const answer = JSON.parse(text) as Record<string, Object>;
  const entries = answer['entries'] as Record<string, Object> | undefined;
  const values: Record<string, string> = {};
  if (entries !== undefined && entries !== null && typeof entries === 'object') {
    Object.keys(entries).forEach((key: string) => {
      const value: Object = entries[key];
      values[key] = typeof value === 'string' ? value : JSON.stringify(value);
    });
  }
  if (Object.keys(values).length === 0) {
    const state = typeof answer['state'] === 'string' ? answer['state'] as string : 'none';
    throw new Error(`Remote Config returned no values (state: ${state}).`);
  }
  return values;
}

/** [EN] A random installation id of 22 letters and digits. [CN] 22 个字母与数字组成的随机安装标识。 */
export function cylRandomInstanceId(): string {
  const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  let id = '';
  for (let i = 0; i < 22; i++) {
    id += letters.charAt(Math.floor(Math.random() * letters.length));
  }
  return id;
}
