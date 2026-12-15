/**
 * [EN] Tests of the Remote Config demo page (example/miniprogram/pages/remote-config/index.js), run with stubs for Page and wx:
 *      the bundled template turns the three "Local ..." tabs into "Remote ..." and the core reads them; a broken, empty or
 *      non-https source keeps the defaults and reports remote=false. Run: `npm test`.
 * [CN] Remote Config 演示页面的测试：用 Page 与 wx 的桩运行：内置模板把三个 “Local ...” Tab 变为 “Remote ...”，核心层能读出它们；
 *      损坏、为空或非 https 的来源保留默认值并报告 remote=false。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { cylReadConfiguration } = require('../src/cyl-tab-bar/cyl_configuration')

const PAGE_DIR = path.join(__dirname, '..', 'example', 'miniprogram', 'pages', 'remote-config')

function cylPage(template, requestHandler) {
  let definition
  const logs = []
  const wx = {
    getFileSystemManager: () => ({ readFileSync: () => template }),
    request: requestHandler || (() => {}),
  }
  const code = fs.readFileSync(path.join(PAGE_DIR, 'index.js'), 'utf8').replace("require('../../shared/symbols')", '{}')
  const logger = { info: (...parts) => logs.push(parts.join(' ')) }
  new Function('Page', 'wx', 'require', 'console', code)((page) => { definition = page }, wx, require, logger)
  const instance = Object.assign({ data: JSON.parse(JSON.stringify(definition.data)), setData(values) { Object.assign(this.data, values) } }, definition)
  return { instance, logs }
}

const BUNDLED = fs.readFileSync(path.join(PAGE_DIR, 'template.json'), 'utf8')

test('the bundled template makes the three Remote tabs and the core reads them', async () => {
  const { instance, logs } = cylPage(BUNDLED)
  await instance.cylLoad('')
  assert.match(instance.data.status, /^source=BundledTemplate remote=true error=null$/)
  assert.equal(logs[0], `CYLRemoteConfigDemo: ${instance.data.status}`)
  const model = cylReadConfiguration(instance.data.configuration, { appVersion: '1.0.0', platform: 'wechat' })
  assert.deepEqual(model.items.map((item) => item.title), ['Remote Home', 'Remote Message', 'Remote Me'])
})

test('a template without values keeps the defaults', async () => {
  const { instance } = cylPage('{"parameters": {"Other": {"defaultValue": {"value": "x"}}}}')
  await instance.cylLoad('')
  assert.match(instance.data.status, /^source=BundledTemplate remote=false error=Remote Config: no CYL parameter with a value\.$/)
  assert.equal(instance.data.configuration.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemTitle, 'Local Home')
})

test('a template that is not JSON, or has no parameters, keeps the defaults', async () => {
  for (const template of ['not json', '{}']) {
    const { instance } = cylPage(template)
    await instance.cylLoad('')
    assert.match(instance.data.status, /remote=false/)
    assert.equal(instance.data.configuration.CYLTabBarControllerTabBarItemsAttributes[0].CYLTabBarItemTitle, 'Local Home')
  }
})

test('a parameter that uses the in-app default is left out', async () => {
  const { instance } = cylPage('{"parameters": {"CYLTabBarControllerThemeIdentifier": {"defaultValue": {"useInAppDefault": true}}}}')
  await instance.cylLoad('')
  assert.match(instance.data.status, /remote=false/)
})

test('only an https URL is read, and a failed request keeps the defaults', async () => {
  const insecure = cylPage(BUNDLED)
  await insecure.instance.cylLoad('http://example.com/template.json')
  assert.match(insecure.instance.data.status, /^source=TemplateUrl remote=false error=The template URL must be https\.$/)

  const served = cylPage(BUNDLED, (options) => options.success({ statusCode: 200, data: BUNDLED }))
  await served.instance.cylLoad('https://example.com/template.json')
  assert.match(served.instance.data.status, /^source=TemplateUrl remote=true error=null$/)

  const refused = cylPage(BUNDLED, (options) => options.success({ statusCode: 403, data: 'denied' }))
  await refused.instance.cylLoad('https://example.com/template.json')
  assert.match(refused.instance.data.status, /^source=TemplateUrl remote=false error=HTTP 403: denied$/)

  const offline = cylPage(BUNDLED, (options) => options.fail({ errMsg: 'request:fail timeout' }))
  await offline.instance.cylLoad('https://example.com/template.json')
  assert.match(offline.instance.data.status, /remote=false error=request:fail timeout/)
})
