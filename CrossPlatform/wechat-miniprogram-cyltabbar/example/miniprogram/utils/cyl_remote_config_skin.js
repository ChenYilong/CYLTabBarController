/**
 * UNVERIFIED: written statically on 2026-12-09, not yet run in WeChat DevTools (Windows session). The logic is covered by
 * test/remote_config_skin_demo.test.js under node. The Android twin is Example-Android/example-remoteconfig (verified on the emulator).
 *
 * [EN] The logic of the Remote Config SKIN demo (pages/remote-config-skin; docs/Remote-Config-Example.md, "The skin scenario"), the same design
 *      as Android's FakeRemoteConfig.kt, SkinStore.kt, Skins.kt and MainActivity.kt, with no Page or wx in it (a `storage` with get / set /
 *      remove, a `schedule(fn, ms)` and a `now()` are given), so node tests run it.
 *      - The fake SERVER (`cylFakeBackend`): the "published" Remote Config template in its own storage keys, seeded from the page's
 *        template.json; a version; an offline switch; a 600 ms fetch; real-time listeners told after each publish. The console publishes a
 *        skin (`CYLTabBarControllerThemeIdentifier`, optionally `CYLDemoThemeFollowsSystem`) or the Message tab's badge
 *        (`CYLTabBarItemBadgeValue` inside `CYLTabBarControllerTabBarItemsAttributes`).
 *      - The CLIENT store (`cylSkinStore`): the ACTIVATED values (the next launch starts from them) and the ones FETCHED for the next launch.
 *        Only the skin parameters and the tab badges are kept; the tab titles stay the local ones.
 *      - The client (`cylSkinClient`): fetch and activate now (live), fetch for the next launch (pending), Reset, a 3 s minimum interval for
 *        button fetches (real-time fetches are not throttled), and the result lines.
 *      - The configuration on screen (`cylSkinConfiguration`): the local tabs with the activated badges, styled by the skin the activated values
 *        name (the 17 skins of the example's catalog, cyl_demo_skins.js, or a remote-only skin such as `campaign` made from its colors).
 * [CN] Remote Config「换肤」演示（pages/remote-config-skin；docs/Remote-Config-Example.md，“换肤场景”）的逻辑，设计与 Android 的 FakeRemoteConfig.kt、
 *      SkinStore.kt、Skins.kt、MainActivity.kt 相同，其中不含 Page 与 wx（由调用方提供带 get / set / remove 的 `storage`、`schedule(fn, ms)` 与 `now()`），
 *      因此可以在 node 中测试。
 *      - fake「服务器」（`cylFakeBackend`）：在自己的存储键中保存「已发布」的 Remote Config 模板，初始内容为页面的 template.json；版本；离线开关；
 *        600 ms 的拉取耗时；每次发布后通知实时监听者。控制台发布皮肤（`CYLTabBarControllerThemeIdentifier`，可选 `CYLDemoThemeFollowsSystem`）或 Message
 *        Tab 的角标（`CYLTabBarControllerTabBarItemsAttributes` 中的 `CYLTabBarItemBadgeValue`）。
 *      - 客户端存储（`cylSkinStore`）：已「激活」的值（下次启动从它开始）与为下次启动「已拉取」的值。只保存皮肤参数与 Tab 角标；Tab 标题保持本地的。
 *      - 客户端（`cylSkinClient`）：立即拉取并激活（live）、为下次启动拉取（pending）、Reset、按钮拉取的 3 秒最小间隔（实时拉取不限制），以及结果行。
 *      - 屏幕上的配置（`cylSkinConfiguration`）：带已激活角标的本地 Tab，按已激活值指定的皮肤设置样式（示例皮肤目录 cyl_demo_skins.js 中的 17 个，
 *        或由颜色生成的仅远程皮肤，例如 `campaign`）。
 */
const { CYL_DEMO_SKINS, cylSkinnedConfiguration } = require('./cyl_demo_skins')

const CYL_SKIN_KEY = 'CYLTabBarControllerThemeIdentifier'
const CYL_THEMES_KEY = 'CYLTabBarControllerThemes'
const CYL_FOLLOWS_KEY = 'CYLDemoThemeFollowsSystem'
const CYL_ITEMS_KEY = 'CYLTabBarControllerTabBarItemsAttributes'
const CYL_BADGE_KEY = 'CYLTabBarItemBadgeValue'
const CYL_BADGE_KEYS = ['CYLTabBarItemBadgeValue', 'CYLTabBarItemBadgeAttributes']
/** [EN] Not a parameter: the badges of the remote tabs, by identifier. [CN] 不是参数：远程 Tab 的角标，按标识保存。 */
const CYL_BADGES = 'CYLDemoTabBadges'
/** [EN] Not a parameter: the server version the values came from. [CN] 不是参数：值所属的服务器版本。 */
const CYL_FETCHED_VERSION = 'CYLDemoFetchedVersion'
const CYL_DEFAULT_SKIN = 'Default'
const CYL_DARK_SKIN = 'Dark'
const CYL_REMOTE_ONLY = 'campaign'
const CYL_LATENCY_MS = 600
const CYL_MIN_FETCH_MS = 3000

const CYL_SERVER_KEYS = { template: 'CYLFakeRemoteConfigServer.template', version: 'CYLFakeRemoteConfigServer.version', offline: 'CYLFakeRemoteConfigServer.offline' }
const CYL_STORE_KEYS = {
  active: 'CYLRemoteConfigSkinDemo.active',
  pending: 'CYLRemoteConfigSkinDemo.pending',
  publishFollows: 'CYLRemoteConfigSkinDemo.publishFollows',
  realtime: 'CYLRemoteConfigSkinDemo.realtime',
}

/**
 * [EN] The catalog name of a skin: the Android and iOS name "Network" is "Network icons" in the example's catalog.
 * [CN] 皮肤在目录中的名字：Android 与 iOS 的 "Network" 在示例目录中名为 "Network icons"。
 */
function cylCatalogName(name) {
  return name === 'Network' ? 'Network icons' : name
}

/** [EN] The name the console and the result line use (Android's). [CN] 控制台与结果行使用的名字（与 Android 相同）。 */
function cylConsoleName(skin) {
  return skin.name === 'Network icons' ? 'Network' : skin.name
}

/** [EN] The skins the fake console offers: the app's own 17 and the remote-only one. [CN] fake 控制台提供的皮肤：App 自己的 17 个与仅远程的一个。 */
const CYL_CONSOLE_SKINS = CYL_DEMO_SKINS.map(cylConsoleName).concat([CYL_REMOTE_ONLY])

// MARK: - The fake server fake 服务器

/**
 * [EN] One published parameter's value of a template text, or null. [CN] 模板文本中一个已发布参数的值，没有时为 null。
 */
function cylPublishedValue(template, key) {
  try {
    const value = JSON.parse(template)?.parameters?.[key]?.defaultValue?.value
    return value === undefined || value === null ? null : String(value)
  } catch (error) {
    // [EN] A template that is not JSON publishes nothing. [CN] 不是 JSON 的模板不发布任何内容。
    return null
  }
}

/** [EN] The template with the skin set (and the follow-system BOOLEAN when given). Pure. [CN] 设置了皮肤（以及给出时的跟随系统 BOOLEAN）的模板。纯函数。 */
function cylWithPublished(template, skin, followsSystem) {
  const root = JSON.parse(template)
  root.parameters = root.parameters || {}
  root.parameters[CYL_SKIN_KEY] = { defaultValue: { value: skin }, valueType: 'STRING' }
  if (followsSystem === true || followsSystem === false) {
    root.parameters[CYL_FOLLOWS_KEY] = { defaultValue: { value: String(followsSystem) }, valueType: 'BOOLEAN' }
  }
  return JSON.stringify(root, null, 2)
}

/** [EN] The template with one tab's badge set ("" none). Pure. [CN] 设置了一个 Tab 角标（"" 为无）的模板。纯函数。 */
function cylWithBadge(template, identifier, value) {
  const root = JSON.parse(template)
  const parameter = root?.parameters?.[CYL_ITEMS_KEY]
  if (!parameter?.defaultValue) return template
  const items = JSON.parse(parameter.defaultValue.value)
  items.forEach((item) => {
    if (item && item.CYLTabBarItemIdentifier === identifier) item[CYL_BADGE_KEY] = value
  })
  parameter.defaultValue.value = JSON.stringify(items)
  return JSON.stringify(root, null, 2)
}

/** [EN] Listeners of every fake server of this app (the real-time channel). [CN] 本 App 所有 fake 服务器的监听者（实时通道）。 */
const cylRealtimeListeners = []

/**
 * [EN] The fake Remote Config server over `storage`, seeded from `seed()` (the page's template.json text). `schedule(fn, ms)` runs the latency
 *      and the real-time notifications (setTimeout in the page).
 * [CN] 基于 `storage` 的 fake Remote Config 服务器，初始内容来自 `seed()`（页面 template.json 的文本）。`schedule(fn, ms)` 用于拉取耗时与实时通知（页面中为 setTimeout）。
 */
function cylFakeBackend(storage, seed, schedule) {
  const backend = {
    template() {
      const stored = storage.get(CYL_SERVER_KEYS.template)
      return typeof stored === 'string' && stored ? stored : seed()
    },
    version() {
      const stored = Number(storage.get(CYL_SERVER_KEYS.version))
      return Number.isInteger(stored) && stored > 0 ? stored : 1
    },
    skin() {
      return cylPublishedValue(backend.template(), CYL_SKIN_KEY) || ''
    },
    badge(identifier) {
      const items = cylPublishedValue(backend.template(), CYL_ITEMS_KEY)
      if (!items) return null
      try {
        const item = JSON.parse(items).find((candidate) => candidate?.CYLTabBarItemIdentifier === identifier)
        return item && item[CYL_BADGE_KEY] !== undefined ? String(item[CYL_BADGE_KEY]) : null
      } catch (error) {
        // [EN] Tabs that are not JSON have no badge. [CN] 不是 JSON 的 Tab 没有角标。
        return null
      }
    },
    isOffline() {
      return storage.get(CYL_SERVER_KEYS.offline) === true
    },
    setOffline(offline) {
      storage.set(CYL_SERVER_KEYS.offline, Boolean(offline))
    },
    /** [EN] A new version with `template`; the listeners are told after it. [CN] 以 `template` 发布新版本；随后通知监听者。 */
    publishTemplate(template) {
      const next = backend.version() + 1
      storage.set(CYL_SERVER_KEYS.template, template)
      storage.set(CYL_SERVER_KEYS.version, next)
      schedule(() => cylRealtimeListeners.slice().forEach((listener) => listener(next)), 0)
      return next
    },
    /** [EN] The console's "Publish": this skin (and the follow-system switch when given). [CN] 控制台的发布：该皮肤（以及给出时的跟随系统开关）。 */
    publish(skin, followsSystem) {
      return backend.publishTemplate(cylWithPublished(backend.template(), skin, followsSystem))
    },
    /** [EN] The console's "Publish a badge": the badge of one tab. [CN] 控制台的“发布角标”：一个 Tab 的角标。 */
    publishBadge(identifier, value) {
      return backend.publishTemplate(cylWithBadge(backend.template(), identifier, value))
    },
    /** [EN] Back to the template of the app, version 1. [CN] 回到 App 内的模板，版本 1。 */
    reset() {
      Object.keys(CYL_SERVER_KEYS).forEach((key) => storage.remove(CYL_SERVER_KEYS[key]))
    },
    /**
     * [EN] A fetch: after the latency, `completion(null, {version, template})`, or an error while offline.
     * [CN] 一次拉取：经过拉取耗时后调用 `completion(null, {version, template})`，离线时给出错误。
     */
    fetch(completion) {
      schedule(() => {
        if (backend.isOffline()) {
          completion(new Error('The fake server is offline.'), null)
          return
        }
        completion(null, { version: backend.version(), template: backend.template() })
      }, CYL_LATENCY_MS)
    },
  }
  return backend
}

function cylSubscribe(listener) {
  if (!cylRealtimeListeners.includes(listener)) cylRealtimeListeners.push(listener)
}

function cylUnsubscribe(listener) {
  const index = cylRealtimeListeners.indexOf(listener)
  if (index >= 0) cylRealtimeListeners.splice(index, 1)
}

// MARK: - Values of a template 模板中的值

/**
 * [EN] A Remote Config template as values: each "CYL…" parameter, a JSON value ("{…}" / "[…]") parsed, a BOOLEAN or text as text; a parameter
 *      that uses the in-app default, or an empty one, is left out. Throws when the text is not a template.
 * [CN] 把 Remote Config 模板转为值：每个 “CYL…” 参数，JSON 值（"{…}" / "[…]"）解析后使用，BOOLEAN 与文本保持文本；使用 App 内默认值或为空的参数被忽略。
 *      文本不是模板时抛出错误。
 */
function cylValuesFromTemplate(text) {
  const parameters = JSON.parse(text)?.parameters
  if (!parameters || typeof parameters !== 'object') throw new Error('The template has no "parameters" object.')
  const strings = {}
  Object.keys(parameters).forEach((key) => {
    const defaultValue = parameters[key]?.defaultValue
    if (!defaultValue || defaultValue.useInAppDefault === true || typeof defaultValue.value !== 'string') return
    strings[key] = defaultValue.value
  })
  return cylValuesFromStrings(strings)
}

/**
 * [EN] Remote values as text (a fetch answer's `entries`, or a template's values) as the demo's values: each "CYL…" key, a JSON value parsed,
 *      anything else as text; an empty value is left out.
 * [CN] 文本形式的远程值（拉取应答的 `entries` 或模板中的值）转为演示的值：每个 “CYL…” 键，JSON 值解析后使用，其余保持文本；空值被忽略。
 */
function cylValuesFromStrings(strings) {
  const values = {}
  Object.keys(strings || {}).forEach((key) => {
    if (!key.startsWith('CYL') || typeof strings[key] !== 'string') return
    const value = strings[key].trim()
    if (!value) return
    values[key] = value.startsWith('{') || value.startsWith('[') ? JSON.parse(value) : value
  })
  return values
}

/** [EN] Tab identifier -> its badge keys, for the remote tabs that have one. [CN] Tab 标识 -> 其角标键，只含有角标的远程 Tab。 */
function cylBadgesOf(values) {
  const badges = {}
  const items = Array.isArray(values?.[CYL_ITEMS_KEY]) ? values[CYL_ITEMS_KEY] : []
  items.forEach((item) => {
    if (!item || typeof item.CYLTabBarItemIdentifier !== 'string') return
    const badge = {}
    CYL_BADGE_KEYS.forEach((key) => { if (item[key] !== undefined && item[key] !== null) badge[key] = item[key] })
    if (Object.keys(badge).length > 0) badges[item.CYLTabBarItemIdentifier] = badge
  })
  return badges
}

/** [EN] The skin parameters and the tab badges of fetched values (what the store keeps). [CN] 已拉取值中的皮肤参数与 Tab 角标（存储所保存的内容）。 */
function cylOverlayOf(values, version) {
  const overlay = {}
  ;[CYL_SKIN_KEY, CYL_THEMES_KEY, CYL_FOLLOWS_KEY].forEach((key) => { if (values[key] !== undefined) overlay[key] = values[key] })
  overlay[CYL_BADGES] = cylBadgesOf(values)
  overlay[CYL_FETCHED_VERSION] = version
  return overlay
}

// MARK: - The client store 客户端存储

function cylSkinStore(storage) {
  const read = (key) => {
    const value = storage.get(key)
    return value && typeof value === 'object' ? value : null
  }
  return {
    active: () => read(CYL_STORE_KEYS.active),
    pending: () => read(CYL_STORE_KEYS.pending),
    saveActive: (overlay) => storage.set(CYL_STORE_KEYS.active, overlay),
    savePending: (overlay) => storage.set(CYL_STORE_KEYS.pending, overlay),
    /** [EN] A cold start activates what an earlier session fetched for it. [CN] 冷启动时激活之前会话为它拉取的内容。 */
    promotePending() {
      const pending = read(CYL_STORE_KEYS.pending)
      if (!pending) return false
      storage.set(CYL_STORE_KEYS.active, pending)
      storage.remove(CYL_STORE_KEYS.pending)
      return true
    },
    clear() {
      storage.remove(CYL_STORE_KEYS.active)
      storage.remove(CYL_STORE_KEYS.pending)
    },
    publishFollows: () => storage.get(CYL_STORE_KEYS.publishFollows) === true,
    setPublishFollows: (value) => storage.set(CYL_STORE_KEYS.publishFollows, Boolean(value)),
    /** [EN] Real-time: on by default. [CN] 实时：默认开启。 */
    realtime: () => storage.get(CYL_STORE_KEYS.realtime) !== false,
    setRealtime: (value) => storage.set(CYL_STORE_KEYS.realtime, Boolean(value)),
  }
}

// MARK: - Skins 皮肤

/**
 * [EN] A skin the app never shipped, made from the colors of a remote `CYLTabBarControllerThemes` entry (the same keys as a configuration skin).
 * [CN] App 从未随包的皮肤，由远程 `CYLTabBarControllerThemes` 中一项的颜色生成（键与配置中的皮肤相同）。
 */
function cylRemoteSkin(name, values) {
  if (!values || typeof values !== 'object') return null
  const skin = { name, tint: values.CYLTabBarItemSelectedTitleColor || values.accent || '#007AFF' }
  if (values.CYLTabBarBackgroundColor) skin.bar = values.CYLTabBarBackgroundColor
  if (values.CYLTabBarItemTitleColor) skin.normal = values.CYLTabBarItemTitleColor
  if (values.CYLTabBarUserInterfaceStyle === 'dark' || values.CYLTabBarUserInterfaceStyle === 'light') skin.userInterfaceStyle = values.CYLTabBarUserInterfaceStyle
  return skin
}

/**
 * [EN] The skin on screen for the activated `overlay`: the named one (a catalog skin, else a remote-only one of `CYLTabBarControllerThemes`,
 *      else Default); with `CYLDemoThemeFollowsSystem` "true", Dark while the system is dark (as the iOS example's "follow system").
 * [CN] 已激活 `overlay` 对应的屏幕皮肤：指定的皮肤（目录中的皮肤，否则为 `CYLTabBarControllerThemes` 中仅远程的皮肤，否则为 Default）；`CYLDemoThemeFollowsSystem`
 *      为 "true" 时，系统为深色期间使用 Dark（与 iOS 示例的“跟随系统”相同）。
 */
function cylSkinOf(overlay, systemTheme) {
  const follows = String(overlay?.[CYL_FOLLOWS_KEY]) === 'true'
  const name = follows && systemTheme === 'dark' ? CYL_DARK_SKIN : String(overlay?.[CYL_SKIN_KEY] || CYL_DEFAULT_SKIN)
  const catalog = CYL_DEMO_SKINS.find((skin) => skin.name === cylCatalogName(name))
  if (catalog) return catalog
  const remote = cylRemoteSkin(name, overlay?.[CYL_THEMES_KEY]?.[name])
  return remote || CYL_DEMO_SKINS.find((skin) => skin.name === CYL_DEFAULT_SKIN)
}

/** [EN] The console name of the skin on screen. [CN] 屏幕皮肤在控制台中的名字。 */
function cylSkinName(overlay, systemTheme) {
  return cylConsoleName(cylSkinOf(overlay, systemTheme))
}

/**
 * [EN] The configuration on screen: the local `defaults` with the activated badges (only the badge keys of the remote tabs; a tab whose badge went
 *      away since `previousBadges` gets `""`, which removes the badge the previous configuration gave), styled by the skin.
 * [CN] 屏幕上的配置：带已激活角标的本地 `defaults`（只取远程 Tab 的角标键；自 `previousBadges` 以来角标消失的 Tab 得到 `""`，用于移除上一份配置给出的角标），
 *      并按皮肤设置样式。
 */
function cylSkinConfiguration(defaults, overlay, systemTheme, previousBadges) {
  const badges = overlay?.[CYL_BADGES] || {}
  const previous = previousBadges || {}
  const items = (defaults[CYL_ITEMS_KEY] || []).map((item) => {
    const identifier = item.CYLTabBarItemIdentifier
    if (badges[identifier]) return { ...item, ...badges[identifier] }
    if (previous[identifier]) return { ...item, [CYL_BADGE_KEY]: '' }
    return item
  })
  return cylSkinnedConfiguration({ ...defaults, [CYL_ITEMS_KEY]: items }, cylSkinOf(overlay, systemTheme), (title) => title)
}

// MARK: - Lines 结果行

function cylStatusLine(fields) {
  return `source=${fields.source} remote=${fields.remote} skin=${fields.skin} version=${fields.version} applied=${fields.applied} error=${fields.error === undefined || fields.error === null ? null : fields.error}`
}

/** [EN] `badges=<tab>:<value> ...` (`dot` for a dot, `none` when there is none), as Android logs it. [CN] `badges=<Tab>:<值> ...`（红点为 `dot`，没有时为 `none`），与 Android 相同。 */
function cylBadgesLine(overlay) {
  const badges = overlay?.[CYL_BADGES] || {}
  const shown = Object.keys(badges).map((tab) => {
    const value = badges[tab][CYL_BADGE_KEY]
    return value === undefined || value === null || String(value) === '' ? '' : `${tab}:${value}`
  }).filter(Boolean)
  return `badges=${shown.length > 0 ? shown.join(' ') : 'none'}`
}

function cylServerLine(backend, overlay, systemTheme) {
  const offline = backend.isOffline() ? ' (offline)' : ''
  return `server v${backend.version()} skin=${backend.skin()}${offline} | app v${Number(overlay?.[CYL_FETCHED_VERSION]) || 0} skin=${cylSkinName(overlay, systemTheme)}`
}

// MARK: - The client 客户端

/**
 * [EN] The client of the demo: `backend` (a cylFakeBackend, or cylFirebaseRestBackend of utils/cyl_firebase_rest.js, whose result has `values`
 *      instead of `template`), `sourceName` (the result line's source, "FakeServer" by default), `store` (a cylSkinStore), `now()`, and
 *      `onChange({applied, status, badges})`, told after every result (the page redraws). `fetch('live' | 'pending', viaRealtime)`, `reset()`, `launch()`.
 * [CN] 演示的客户端：`backend`（cylFakeBackend）、`store`（cylSkinStore）、`now()`，以及每个结果之后调用的 `onChange({applied, status, badges})`（页面据此重绘）。
 *      `fetch('live' | 'pending', viaRealtime)`、`reset()`、`launch()`。
 */
function cylSkinClient(options) {
  const { backend, store, now, onChange } = options
  const sourceName = options.sourceName || 'FakeServer'
  const systemTheme = options.systemTheme || (() => 'light')
  let lastFetch = -Infinity
  const client = {
    activeOverlay: {},
    previousBadges: {},
    status: '',
    report(source, remote, applied, error, skin, version) {
      const overlay = client.activeOverlay
      client.status = cylStatusLine({
        source,
        remote,
        skin: skin || cylSkinName(overlay, systemTheme()),
        version: version === undefined ? (Number(overlay[CYL_FETCHED_VERSION]) || 0) : version,
        applied,
        error,
      })
      onChange({ applied, status: client.status, badges: cylBadgesLine(overlay) })
    },
    /** [EN] A. at launch: the pending values become active first (a cold start only). [CN] A. 启动时：先把待生效的值变为已激活（仅冷启动）。 */
    launch(coldStart) {
      if (coldStart) store.promotePending()
      const active = store.active()
      client.activeOverlay = active || {}
      client.report(active ? 'Activated' : 'Bundled', Boolean(active), 'launch', null)
    },
    fetch(mode, viaRealtime) {
      const time = now()
      // [EN] Firebase's minimum fetch interval: a button pressed again at once is refused; a real-time update is not a fetch the app asked for.
      // [CN] Firebase 的最小拉取间隔：紧接着再按按钮会被拒绝；实时更新不是 App 主动发起的拉取。
      if (!viaRealtime && time - lastFetch < CYL_MIN_FETCH_MS) {
        client.report(sourceName, false, 'throttled', `Throttled: the minimum fetch interval is ${CYL_MIN_FETCH_MS / 1000}s.`)
        return
      }
      lastFetch = time
      backend.fetch((error, result) => {
        if (error) {
          client.report(sourceName, false, 'none', error.message)
          return
        }
        let overlay
        try {
          overlay = cylOverlayOf(result.values ? cylValuesFromStrings(result.values) : cylValuesFromTemplate(result.template), result.version)
        } catch (parseError) {
          client.report(sourceName, false, 'none', parseError.message)
          return
        }
        if (mode === 'pending') {
          store.savePending(overlay)
          // [EN] The skin on screen stays; the line names the skin that waits. [CN] 屏幕上的皮肤不变；该行写出等待生效的皮肤。
          client.report(sourceName, true, 'pending', null, cylSkinName(overlay, systemTheme()), result.version)
          return
        }
        store.saveActive(overlay)
        client.previousBadges = client.activeOverlay[CYL_BADGES] || {}
        client.activeOverlay = overlay
        client.report(sourceName, true, 'live', null)
      })
    },
    /** [EN] Forgets everything fetched; the server keeps what it published. [CN] 忘记所有已拉取的内容；服务器保留它已发布的内容。 */
    reset() {
      store.clear()
      client.previousBadges = client.activeOverlay[CYL_BADGES] || {}
      client.activeOverlay = {}
      client.report('Bundled', false, 'reset', null)
    },
  }
  return client
}

// MARK: - Page colors 页面颜色

function cylRGB(hex) {
  const text = String(hex || '').replace('#', '')
  const full = text.length === 3 ? text.split('').map((c) => c + c).join('') : text.slice(0, 6)
  const value = Number.parseInt(full, 16)
  return Number.isFinite(value) ? [(value >> 16) & 255, (value >> 8) & 255, value & 255] : [0, 0, 0]
}

function cylHex(rgb) {
  return `#${rgb.map((c) => Math.round(c).toString(16).padStart(2, '0')).join('').toUpperCase()}`
}

function cylMix(a, b, amount) {
  const x = cylRGB(a)
  const y = cylRGB(b)
  return cylHex(x.map((c, i) => c * (1 - amount) + y[i] * amount))
}

/**
 * [EN] The plate behind the glass tags: from the skin's bar color toward its tint; a skin without colors gets the demo's mint-gray gradient
 *      (Skins.plateColors on Android). And the text color that reads on it.
 * [CN] 玻璃 Tag 背后的背板：由皮肤的 TabBar 色向强调色渐变；没有颜色的皮肤使用演示的薄荷灰渐变（Android 的 Skins.plateColors），以及在其上易读的文字颜色。
 */
function cylPlate(skin) {
  const colors = skin?.bar
    ? [skin.bar, cylMix(skin.bar, skin.tint || skin.bar, 0.45), cylMix(skin.bar, skin.tint || skin.bar, 0.8)]
    : ['#A6FFE8', '#AFDCD9', '#B8B8C9']
  const luminance = colors.map((color) => {
    const [r, g, b] = cylRGB(color)
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255
  }).reduce((sum, value) => sum + value, 0) / colors.length
  return { background: `linear-gradient(135deg, ${colors.join(', ')})`, text: luminance < 0.55 ? '#FFFFFF' : '#1C1C1E' }
}

module.exports = {
  CYL_CONSOLE_SKINS,
  CYL_LATENCY_MS,
  CYL_MIN_FETCH_MS,
  CYL_BADGES,
  CYL_FETCHED_VERSION,
  cylValuesFromStrings,
  cylPublishedValue,
  cylWithPublished,
  cylWithBadge,
  cylFakeBackend,
  cylSubscribe,
  cylUnsubscribe,
  cylValuesFromTemplate,
  cylBadgesOf,
  cylOverlayOf,
  cylSkinStore,
  cylSkinOf,
  cylSkinName,
  cylSkinConfiguration,
  cylStatusLine,
  cylBadgesLine,
  cylServerLine,
  cylSkinClient,
  cylPlate,
}
