// [EN] Fetches Remote Config from the real Firebase project with the HarmonyOS demo's and the mini program demo's own REST code (as the
//      registered Web app), so CI proves both work without a HarmonyOS device or WeChat DevTools. It reads the settings files that
//      scripts/write-firebase-settings.py wrote from CYL_FIREBASE_WEB_CONFIG_JSON_BASE64:
//        HarmonyOS     entry/src/main/resources/rawfile/RemoteConfigDemo/cyl_firebase_web_config.json  -> CYLFirebaseRest.ts + CYLRemoteConfigSkinLogic.ts
//        mini program  example/miniprogram/utils/cyl_firebase_web_config.js                            -> utils/cyl_firebase_rest.js (cylFirebaseRestBackend)
//      Prints `CYLRemoteConfigWebRest: platform=<p> source=FirebaseRest remote=true keys=[...] skin=<name>` per platform (key names only; the API
//      key is never printed), exit code 1 when one fails. Node 22.18+ (it imports the .ts file):
//        node scripts/remote-config-web-rest-check.mjs [harmonyos] [miniprogram]
// [CN] 用鸿蒙演示与小程序演示自己的 REST 代码（以已注册的 Web 应用身份）从真实 Firebase 项目拉取 Remote Config，使 CI 无需鸿蒙设备或微信开发者工具即可证明
//      两者可用。读取 scripts/write-firebase-settings.py 由 CYL_FIREBASE_WEB_CONFIG_JSON_BASE64 写出的设置文件（见上）。每个平台打印一行
//      `CYLRemoteConfigWebRest: platform=<p> source=FirebaseRest remote=true keys=[...] skin=<名称>`（只打印键名；从不打印 API key），任一失败时退出码为 1。
//      Node 22.18+（会导入 .ts 文件）。
import { createRequire } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
const HARMONY = join(ROOT, 'CrossPlatform/harmonyos-cyltabbar/entry/src/main');
const MINI = join(ROOT, 'CrossPlatform/wechat-miniprogram-cyltabbar/example/miniprogram/utils');
// [EN] Every key read so far: the platforms run at the same time, so redaction must not depend on which one ran last.
// [CN] 已读取的所有 key：各平台同时运行，因此去除 key 不能取决于最后运行的是哪一个。
const apiKeys = new Set();

/** [EN] `text` without the API key. [CN] 去掉 API key 的 `text`。 */
function redacted(text) {
  let result = String(text);
  for (const key of apiKeys) result = result.split(key).join('<key>');
  return result;
}

function report(platform, values, skin) {
  console.log(`CYLRemoteConfigWebRest: platform=${platform} source=FirebaseRest remote=true keys=[${Object.keys(values).sort((left, right) => left.localeCompare(right)).join(',')}] skin=${skin ?? 'none'}`);
}

async function harmonyos() {
  const file = join(HARMONY, 'resources/rawfile/RemoteConfigDemo/cyl_firebase_web_config.json');
  if (!existsSync(file)) throw new Error('no cyl_firebase_web_config.json: run scripts/write-firebase-settings.py web first');
  const rest = await import(pathToFileURL(join(HARMONY, 'ets/demo/remoteconfig/CYLFirebaseRest.ts')).href);
  const logic = await import(pathToFileURL(join(HARMONY, 'ets/demo/remoteconfig/CYLRemoteConfigSkinLogic.ts')).href);
  const config = rest.cylFirebaseWebConfigOf(readFileSync(file, 'utf8'));
  if (config === undefined) throw new Error('cyl_firebase_web_config.json is not a Web app\'s settings');
  if (config.apiKey) apiKeys.add(config.apiKey);
  // [EN] The same call as RemoteConfigSkinDemo.ets makes with @ohos.net.http. [CN] 与 RemoteConfigSkinDemo.ets 用 @ohos.net.http 发出的请求相同。
  const request = rest.cylFirebaseFetchRequest(config, rest.cylRandomInstanceId());
  const response = await fetch(request.url, { method: 'POST', headers: request.headers, body: request.body });
  const values = rest.cylValuesFromFetchAnswer(response.status, await response.text());
  report('harmonyos', values, logic.cylOverlayOf(values, 1).skin);
}

async function miniprogram() {
  const file = join(MINI, 'cyl_firebase_web_config.js');
  if (!existsSync(file)) throw new Error('no utils/cyl_firebase_web_config.js: run scripts/write-firebase-settings.py web first');
  const require = createRequire(join(MINI, 'index.js'));
  const rest = require('./cyl_firebase_rest.js');
  const config = rest.cylFirebaseWebConfigOf(require('./cyl_firebase_web_config.js'));
  if (config === null) throw new Error('utils/cyl_firebase_web_config.js is not a Web app\'s settings');
  if (config.apiKey) apiKeys.add(config.apiKey);
  // [EN] wx.request on top of fetch: {url, method, header, data, success({statusCode, data}), fail({errMsg})}.
  // [CN] 基于 fetch 的 wx.request：{url, method, header, data, success({statusCode, data}), fail({errMsg})}。
  const request = (options) => {
    fetch(options.url, { method: options.method, headers: options.header, body: options.data })
      .then(async (response) => options.success({ statusCode: response.status, data: await response.text() }))
      .catch((error) => options.fail({ errMsg: String(error) }));
  };
  const result = await new Promise((resolve, reject) => {
    rest.cylFirebaseRestBackend(config, request, () => 1).fetch((error, answer) => (error ? reject(error) : resolve(answer)));
  });
  report('miniprogram', result.values, result.values.CYLTabBarControllerThemeIdentifier);
}

const platforms = { harmonyos, miniprogram };
const asked = process.argv.slice(2);
const unknown = asked.filter((name) => !(name in platforms));
if (unknown.length > 0) {
  console.error(`error: unknown platform ${unknown.join(', ')} (one of ${Object.keys(platforms).join(', ')})`);
  process.exit(1);
}
// [EN] The platforms fetch at the same time; each failure is reported in the order the platforms were asked for.
// [CN] 各平台同时拉取；失败按请求平台的顺序报告。
const names = asked.length > 0 ? asked : Object.keys(platforms);
const results = await Promise.allSettled(names.map((name) => platforms[name]()));
let failed = false;
results.forEach((result, index) => {
  if (result.status === 'rejected') {
    failed = true;
    const error = result.reason;
    console.error(`CYLRemoteConfigWebRest: platform=${names[index]} source=FirebaseRest remote=false error=${redacted(error?.message ?? error)}`);
  }
});
process.exit(failed ? 1 : 0);
