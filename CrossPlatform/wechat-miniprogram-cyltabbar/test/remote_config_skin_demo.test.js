/**
 * [EN] Tests of the Remote Config SKIN demo logic (example/miniprogram/utils/cyl_remote_config_skin.js) and its page
 *      (pages/remote-config-skin), with a memory storage, a manual clock and manual timers: the fake server (publish, badge, version,
 *      offline, reset, real-time), the three ways (launch, live, next launch), throttle, Reset, follow system, the remote-only `campaign`
 *      skin, the badges carried to the local tabs (and "" for a badge that went away), and the lines. The same cases as Android's
 *      FakeRemoteConfigTest. Run: `npm test`.
 * [CN] Remote Config「换肤」演示逻辑（example/miniprogram/utils/cyl_remote_config_skin.js）及其页面（pages/remote-config-skin）的测试，使用内存存储、
 *      手动时钟与手动定时器：fake 服务器（发布、角标、版本、离线、重置、实时）、三种方式（启动、实时、下次启动）、限流、Reset、跟随系统、仅远程的
 *      `campaign` 皮肤、带到本地 Tab 的角标（以及消失角标的 ""），以及结果行。与 Android 的 FakeRemoteConfigTest 用例相同。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const demo = require('../example/miniprogram/utils/cyl_remote_config_skin')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

const EXAMPLE = path.join(__dirname, '..', 'example', 'miniprogram')
const TEMPLATE = fs.readFileSync(path.join(EXAMPLE, 'pages', 'remote-config', 'template.json'), 'utf8')

function memoryStorage() {
  const map = new Map()
  return { get: (key) => map.get(key), set: (key, value) => map.set(key, JSON.parse(JSON.stringify(value))), remove: (key) => map.delete(key), map }
}

/** [EN] Timers run only when `flush()` is called. [CN] 只有调用 `flush()` 时才运行定时器。 */
function manualTimers() {
  const queue = []
  return { schedule: (fn) => queue.push(fn), flush() { while (queue.length) queue.shift()() } }
}

function setup() {
  const storage = memoryStorage()
  const timers = manualTimers()
  let clock = 0
  const changes = []
  let theme = 'light'
  const backend = demo.cylFakeBackend(storage, () => TEMPLATE, timers.schedule)
  const store = demo.cylSkinStore(storage)
  const client = demo.cylSkinClient({ backend, store, now: () => clock, systemTheme: () => theme, onChange: (change) => changes.push(change) })
  return {
    storage, timers, backend, store, client, changes,
    advance(ms) { clock += ms },
    setTheme(value) { theme = value },
    last: () => changes[changes.length - 1],
  }
}

const DEFAULTS = {
  CYLTabBarControllerTabBarItemsAttributes: ['home', 'message', 'me'].map((id) => ({ CYLTabBarItemTitle: `Local ${id}`, CYLTabBarItemIdentifier: id, CYLTabBarItemImage: 'system:house' })),
}

test('the server starts with the template of the app; a publish raises the version and changes the skin only', () => {
  const { backend } = setup()
  assert.equal(backend.version(), 1)
  assert.equal(backend.skin(), 'campaign')
  assert.equal(backend.badge('message'), 'NEW')
  assert.equal(backend.badge('me'), 'dot')
  assert.equal(backend.publish('Christmas'), 2)
  assert.equal(backend.skin(), 'Christmas')
  assert.equal(backend.badge('message'), 'NEW', 'the other parameters stay')
  assert.equal(backend.publishBadge('message', '12'), 3)
  assert.equal(backend.badge('message'), '12')
  assert.equal(backend.badge('me'), 'dot', 'the other tab keeps its badge')
  backend.reset()
  assert.equal(backend.version(), 1)
  assert.equal(backend.skin(), 'campaign')
})

test('a fresh install launches with the app look; a live fetch activates campaign and the template badges', () => {
  const s = setup()
  s.client.launch(true)
  assert.equal(s.last().status, 'source=Bundled remote=false skin=Default version=0 applied=launch error=null')
  assert.equal(s.last().badges, 'badges=none')
  s.client.fetch('live', false)
  assert.equal(s.changes.length, 1, 'the fetch takes its latency')
  s.timers.flush()
  assert.equal(s.last().status, 'source=FakeServer remote=true skin=campaign version=1 applied=live error=null')
  assert.equal(s.last().badges, 'badges=message:NEW me:dot')
  assert.equal(demo.cylServerLine(s.backend, s.client.activeOverlay, 'light'), 'server v1 skin=campaign | app v1 skin=campaign')
})

test('a second button fetch within 3 s is throttled; a real-time fetch is not', () => {
  const s = setup()
  s.client.launch(true)
  s.client.fetch('live', false)
  s.timers.flush()
  s.advance(1000)
  s.client.fetch('live', false)
  assert.equal(s.last().applied, 'throttled')
  s.client.fetch('live', true)
  s.timers.flush()
  assert.equal(s.last().applied, 'live')
  s.advance(3000)
  s.client.fetch('live', false)
  s.timers.flush()
  assert.equal(s.last().applied, 'live')
})

test('offline: the fetch fails and the skin stays', () => {
  const s = setup()
  s.client.launch(true)
  s.backend.publish('Ocean')
  s.client.fetch('live', true)
  s.timers.flush()
  s.backend.setOffline(true)
  s.backend.publish('Space')
  s.client.fetch('live', true)
  s.timers.flush()
  assert.equal(s.last().status, 'source=FakeServer remote=false skin=Ocean version=2 applied=none error=The fake server is offline.')
})

test('next launch: the screen stays, the next cold start activates it', () => {
  const s = setup()
  s.client.launch(true)
  s.backend.publish('Space')
  s.client.fetch('pending', false)
  s.timers.flush()
  assert.equal(s.last().status, 'source=FakeServer remote=true skin=Space version=2 applied=pending error=null')
  assert.equal(demo.cylSkinName(s.client.activeOverlay, 'light'), 'Default', 'the screen does not change')
  const next = demo.cylSkinClient({ backend: s.backend, store: s.store, now: () => 0, onChange: (change) => s.changes.push(change) })
  next.launch(true)
  assert.equal(s.last().status, 'source=Activated remote=true skin=Space version=2 applied=launch error=null')
  assert.equal(s.store.pending(), null)
})

test('Reset goes back to the app look and clears the badges; the server keeps its version', () => {
  const s = setup()
  s.client.launch(true)
  s.backend.publish('Halloween')
  s.client.fetch('live', true)
  s.timers.flush()
  s.client.reset()
  assert.equal(s.last().status, 'source=Bundled remote=false skin=Default version=0 applied=reset error=null')
  assert.equal(s.last().badges, 'badges=none')
  assert.equal(s.backend.version(), 2)
  const configuration = demo.cylSkinConfiguration(DEFAULTS, s.client.activeOverlay, 'light', s.client.previousBadges)
  const message = configuration.CYLTabBarControllerTabBarItemsAttributes.find((item) => item.CYLTabBarItemIdentifier === 'message')
  assert.equal(message.CYLTabBarItemBadgeValue, '', 'the badge the previous configuration gave is removed with ""')
})

test('follow system: dark mode picks Dark and light mode the chosen skin', () => {
  const s = setup()
  s.client.launch(true)
  s.backend.publish('Ocean', true)
  s.client.fetch('live', true)
  s.timers.flush()
  assert.equal(demo.cylSkinName(s.client.activeOverlay, 'dark'), 'Dark')
  assert.equal(demo.cylSkinName(s.client.activeOverlay, 'light'), 'Ocean')
})

test('the configuration on screen: local titles, remote badges, the skin colors; campaign is made from the remote colors', () => {
  const s = setup()
  s.client.launch(true)
  s.client.fetch('live', true)
  s.timers.flush()
  const configuration = demo.cylSkinConfiguration(DEFAULTS, s.client.activeOverlay, 'light', {})
  const items = configuration.CYLTabBarControllerTabBarItemsAttributes
  assert.deepEqual(items.map((item) => item.CYLTabBarItemTitle), ['Local home', 'Local message', 'Local me'], 'the remote titles are not used')
  assert.equal(items[1].CYLTabBarItemBadgeValue, 'NEW')
  assert.equal(items[2].CYLTabBarItemBadgeValue, 'dot')
  const theme = configuration.CYLTabBarControllerThemes['skin:campaign']
  assert.equal(theme.CYLTabBarBackgroundColor, '#004D40')
  assert.equal(theme.CYLTabBarItemSelectedTitleColor, '#FFFFFF')
  // [EN] The core reads it: the badges and the skin. [CN] 核心层读取它：角标与皮肤。
  const model = cylReadConfiguration(configuration, {})
  assert.equal(model.items[1].configurationBadge.value, 'NEW')
  assert.equal(model.items[2].configurationBadge.value, '•')
  assert.equal(model.backgroundColor, '#004D40')
})

test('a holiday skin and the network skin come from the example catalog', () => {
  const christmas = demo.cylSkinConfiguration(DEFAULTS, { CYLTabBarControllerThemeIdentifier: 'Christmas' }, 'light', {})
  assert.match(christmas.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemSelectedImage, /\/shared\/theme\/christmas\//)
  const network = demo.cylSkinConfiguration(DEFAULTS, { CYLTabBarControllerThemeIdentifier: 'Network' }, 'light', {})
  assert.match(network.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemTitle, /^★ /)
  assert.equal(demo.CYL_CONSOLE_SKINS.length, 18, 'the 17 skins and campaign')
  assert.ok(demo.CYL_CONSOLE_SKINS.includes('Network') && demo.CYL_CONSOLE_SKINS.includes('campaign'))
})

test('the real-time listeners are told after a publish', () => {
  const s = setup()
  const versions = []
  const listener = (version) => versions.push(version)
  demo.cylSubscribe(listener)
  s.backend.publish('Grass')
  s.timers.flush()
  demo.cylUnsubscribe(listener)
  s.backend.publish('Grass')
  s.timers.flush()
  assert.deepEqual(versions, [2])
})

test('the page loads, publishes from the query and fetches live (with Page and wx stubs)', () => {
  let definition
  const storage = new Map()
  const logs = []
  const timers = []
  const wx = {
    getStorageSync: (key) => (storage.has(key) ? storage.get(key) : ''),
    setStorageSync: (key, value) => storage.set(key, value),
    removeStorageSync: (key) => storage.delete(key),
    getFileSystemManager: () => ({ readFileSync: () => TEMPLATE }),
    getAppBaseInfo: () => ({ theme: 'light' }),
  }
  const code = fs.readFileSync(path.join(EXAMPLE, 'pages', 'remote-config-skin', 'index.js'), 'utf8')
  const pageRequire = (name) => {
    if (name === '../../shared/symbols') return {}
    // [EN] This test runs the fake server: a developer's own settings file (git-ignored) must not switch it to Firebase.
    // [CN] 此测试使用 fake 服务器：开发者本机的设置文件（不入库）不得让它改用 Firebase。
    if (name === '../../utils/cyl_firebase_web_config') throw new Error('no settings file in this test')
    return require(path.join(EXAMPLE, 'pages', 'remote-config-skin', name))
  }
  const logger = { info: (line) => logs.push(line) }
  new Function('Page', 'wx', 'require', 'console', 'setTimeout', code)((page) => { definition = page }, wx, pageRequire, logger, (fn) => timers.push(fn))
  const page = Object.assign({ data: JSON.parse(JSON.stringify(definition.data)), setData(values) { Object.assign(this.data, values) } }, definition)
  page.onLoad({ fakePublish: 'Christmas', fakeBadge: '12', mode: 'live' })
  while (timers.length) timers.shift()()
  assert.ok(logs.includes('CYLRemoteConfigDemo: source=FakeServer remote=true skin=Christmas version=3 applied=live error=null'), logs.join('\n'))
  assert.ok(logs.includes('CYLRemoteConfigDemo: badges=message:12 me:dot'), logs.join('\n'))
  assert.equal(page.data.title, 'Home · skin Christmas')
  assert.equal(page.data.sections.length, 4)
  // [EN] A tag tap runs its action: "Server offline" in the server section. [CN] 点击 Tag 执行其动作：服务器分组中的 “Server offline”。
  page.cylOnTag({ currentTarget: { dataset: { section: 'server' } }, detail: { item: 0 } })
  assert.match(page.data.server, /\(offline\)/)
  page.onUnload()
})
