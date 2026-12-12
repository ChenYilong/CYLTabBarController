/**
 * [EN] Tests of the mini program demo's Firebase REST part (example/miniprogram/utils/cyl_firebase_rest.js) with a fake wx.request: the Web app
 *      settings, the request, the answer, and the skin client fed by the Firebase backend (source FirebaseRest). The same cases as the HarmonyOS
 *      demo's CYLFirebaseRest.test.mjs. Run: `npm test`.
 * [CN] 小程序演示 Firebase REST 部分的测试，使用假的 wx.request：Web 应用设置、请求、应答，以及由 Firebase 后端驱动的换肤客户端（来源 FirebaseRest）。
 *      与鸿蒙演示的 CYLFirebaseRest.test.mjs 用例相同。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const rest = require('../example/miniprogram/utils/cyl_firebase_rest')
const demo = require('../example/miniprogram/utils/cyl_remote_config_skin')

const EXAMPLE = path.join(__dirname, '..', 'example', 'miniprogram')
const TEMPLATE = fs.readFileSync(path.join(EXAMPLE, 'pages', 'remote-config', 'template.json'), 'utf8')
const WEB = { projectId: 'demo-project', apiKey: 'AIza-test', appId: '1:123:web:abc' }
// [EN] What the server sends for the bundled template: every value as text. [CN] 服务器为内置模板下发的内容：每个值都是文本。
const ENTRIES = Object.fromEntries(Object.entries(JSON.parse(TEMPLATE).parameters).map(([key, parameter]) => [key, parameter.defaultValue.value]))

test('the settings need the three values and a Web app id', () => {
  assert.deepEqual(rest.cylFirebaseWebConfigOf({ ...WEB, authDomain: 'x' }), WEB)
  assert.equal(rest.cylFirebaseWebConfigOf({ ...WEB, appId: '1:123:android:abc' }), null)
  assert.equal(rest.cylFirebaseWebConfigOf({ projectId: 'p', appId: '1:1:web:1' }), null)
  assert.equal(rest.cylFirebaseWebConfigOf(undefined), null)
})

test('the request is the SDKs\' fetch call, with the key in a header', () => {
  const request = rest.cylFirebaseFetchRequest(WEB, 'i'.repeat(22))
  assert.equal(request.url, 'https://firebaseremoteconfig.googleapis.com/v1/projects/demo-project/namespaces/firebase:fetch')
  assert.equal(request.method, 'POST')
  assert.equal(request.header['X-Goog-Api-Key'], 'AIza-test')
  assert.deepEqual(JSON.parse(request.data), { appId: '1:123:web:abc', appInstanceId: 'i'.repeat(22), sdkVersion: 'cyl-remote-config-demo-miniprogram' })
  assert.match(rest.cylRandomInstanceId(), /^[A-Za-z0-9]{22}$/)
  assert.equal(request.header.Referer, undefined)
  const restricted = rest.cylFirebaseWebConfigOf({ ...WEB, referer: 'https://chenyilong1010.web.app/' })
  assert.equal(rest.cylFirebaseFetchRequest(restricted, 'x').header.Referer, 'https://chenyilong1010.web.app/', "the settings' referer")
})

test('an answer becomes values; nothing published or an HTTP error is a failure', () => {
  assert.deepEqual(rest.cylValuesFromFetchAnswer(200, { entries: ENTRIES, state: 'UPDATE' }), ENTRIES)
  assert.deepEqual(rest.cylValuesFromFetchAnswer(200, JSON.stringify({ entries: ENTRIES })), ENTRIES, 'text data')
  assert.deepEqual(demo.cylValuesFromStrings(ENTRIES), demo.cylValuesFromTemplate(TEMPLATE), 'the same values as the template')
  assert.throws(() => rest.cylValuesFromFetchAnswer(200, { state: 'NO_TEMPLATE' }), /NO_TEMPLATE/)
  assert.throws(() => rest.cylValuesFromFetchAnswer(403, { error: {} }), /HTTP 403/)
})

test('the skin client applies what Firebase sent, and keeps its skin when the request fails', () => {
  const map = new Map()
  const storage = { get: (key) => map.get(key), set: (key, value) => map.set(key, JSON.parse(JSON.stringify(value))), remove: (key) => map.delete(key) }
  let answer = { statusCode: 200, data: { entries: ENTRIES, state: 'UPDATE' } }
  const sent = []
  const request = (options) => {
    sent.push(options)
    if (answer) options.success(answer)
    else options.fail({ errMsg: 'request:fail url not in domain list' })
  }
  const lines = []
  const store = demo.cylSkinStore(storage)
  let time = 0
  const client = demo.cylSkinClient({
    backend: rest.cylFirebaseRestBackend(WEB, request, () => 7, 'x'.repeat(22)),
    sourceName: 'FirebaseRest',
    store,
    now: () => time,
    onChange: (result) => lines.push(result.status),
  })
  client.launch(true)
  client.fetch('live', false)
  assert.equal(sent.length, 1)
  assert.match(lines.at(-1), /^source=FirebaseRest remote=true skin=campaign version=7 applied=live error=null$/)
  time += 10000
  answer = null
  client.fetch('live', false)
  assert.match(lines.at(-1), /^source=FirebaseRest remote=false skin=campaign .*applied=none error=request:fail url not in domain list$/)
})
