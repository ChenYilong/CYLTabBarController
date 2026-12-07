/**
 * UNVERIFIED: written statically on 2026-12-07, never compiled or run (Windows session; no WeChat DevTools run). The Android twin is
 * Example-Android/example-remoteconfig (verified in CI run 47758639010).
 *
 * [EN] The standalone Remote Config demo for the mini program (docs/Remote-Config-Example.md). The page first shows a tab bar made from
 *      the defaults in this file (titles "Local ..."); then one source is asked for its values: the template in the package
 *      (template.json next to this file, no network, source BundledTemplate) or, with the page option `templateUrl` (URL-encoded), a template
 *      at an https URL (source TemplateUrl; the domain must be in the request legal domain list, or "do not verify legal domains" is
 *      on in DevTools). Valid values replace the defaults key by key and the tab bar is made again (titles "Remote ..."); otherwise the
 *      defaults stay. The result is one line in the console and on the page: `source=<name> remote=<true|false> error=<message|null>`.
 *      Open it from DevTools: compile mode, page `pages/remote-config/index`, optional query `templateUrl=<encoded https URL>`.
 *      No Firebase REST source here: googleapis.com is not reachable from mainland China and has to be a legal request domain; host
 *      the template on your own https domain instead (what the TemplateUrl source reads).
 * [CN] 小程序的独立 Remote Config 演示（docs/Remote-Config-Example.md）。页面先显示由本文件默认值创建的 TabBar（标题为 “Local ...”）；随后向一个来源请求值：
 *      包内模板（本文件旁的 template.json，无需网络，来源 BundledTemplate），或使用页面参数 `templateUrl`（经 URL 编码）读取 https URL 上的模板
 *      （来源 TemplateUrl；域名必须在 request 合法域名列表中，或在开发者工具中勾选“不校验合法域名”）。值有效时按 key 覆盖默认值并重新创建 TabBar
 *      （标题为 “Remote ...”）；否则保留默认值。结果以一行输出到控制台并显示在页面上：`source=<名称> remote=<true|false> error=<信息|null>`。
 *      在开发者工具中打开：编译模式，页面 `pages/remote-config/index`，可选 query `templateUrl=<编码后的 https URL>`。
 *      这里没有 Firebase REST 来源：googleapis.com 在中国大陆不可访问，且必须是合法的 request 域名；请把模板放在你自己的 https 域名上（TemplateUrl 来源读取的内容）。
 */
const cylSymbols = require('../../shared/symbols');

const CYL_TEMPLATE_FILE = '/pages/remote-config/template.json';

function cylTab(title, image, identifier) {
  return {
    CYLTabBarItemTitle: title,
    CYLTabBarItemImage: `system:${image}`,
    CYLTabBarItemSelectedImage: `system:${image}.fill`,
    CYLTabBarItemIdentifier: identifier,
  };
}

/** [EN] The defaults: the same three tabs as the template, with local titles. [CN] 默认值：与模板相同的三个 Tab，标题为本地标题。 */
function cylDefaults() {
  return {
    CYLTabBarControllerTabBarItemsAttributes: [cylTab('Local Home', 'house', 'home'), cylTab('Local Message', 'message', 'message'), cylTab('Local Me', 'person', 'me')],
  };
}

/**
 * [EN] A Remote Config template (`{"parameters": {...}}`) as values; a parameter that uses the in-app default is left out.
 * [CN] 把 Remote Config 模板转换为值；使用 App 内默认值的参数会被忽略。
 */
function cylValuesFromTemplate(text) {
  const root = JSON.parse(text);
  const parameters = root && root.parameters;
  if (!parameters || typeof parameters !== 'object') {
    throw new Error('The template has no "parameters" object.');
  }
  const values = {};
  Object.keys(parameters).forEach((key) => {
    const parameter = parameters[key] || {};
    const defaultValue = parameter.defaultValue;
    if (!defaultValue || defaultValue.useInAppDefault === true) {
      return;
    }
    if (typeof defaultValue.value === 'string') {
      values[key] = defaultValue.value;
    }
  });
  return values;
}

/**
 * [EN] The defaults with the "CYL…" values on top, key by key: a value that starts with "{" or "[" is a JSON parameter, anything else
 *      stays text. Throws when no parameter has a value, so the caller keeps its defaults (the iOS reader does the same).
 * [CN] 在默认值之上按 key 覆盖 “CYL…” 的值：以 "{" 或 "[" 开头的值是 JSON 参数，其余保持文本。没有任何参数有值时抛出错误，调用方因此保留默认值（iOS 读取器的处理相同）。
 */
function cylMerge(defaults, values) {
  const merged = Object.assign({}, defaults);
  let count = 0;
  Object.keys(values).sort().forEach((key) => {
    if (key.indexOf('CYL') !== 0) {
      return;
    }
    const text = values[key].trim();
    if (!text) {
      return;
    }
    merged[key] = text[0] === '{' || text[0] === '[' ? JSON.parse(text) : text;
    count += 1;
  });
  if (count === 0) {
    throw new Error('Remote Config: no CYL parameter with a value.');
  }
  return merged;
}

function cylGet(url) {
  return new Promise((resolve, reject) => {
    wx.request({
      url,
      method: 'GET',
      timeout: 30000,
      dataType: 'text',
      success: (response) => {
        const text = typeof response.data === 'string' ? response.data : JSON.stringify(response.data);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          reject(new Error(`HTTP ${response.statusCode}: ${text.slice(0, 300)}`));
          return;
        }
        resolve(text);
      },
      fail: (error) => reject(new Error(error && error.errMsg ? error.errMsg : 'The request failed.')),
    });
  });
}

Page({
  data: {
    configuration: cylDefaults(),
    symbolsByTheme: cylSymbols,
    selected: 'home',
    title: 'Local Home',
    status: '',
  },

  onLoad(options) {
    this.cylDefaults = cylDefaults();
    const url = options && options.templateUrl ? decodeURIComponent(options.templateUrl).trim() : '';
    this.cylLoad(url);
  },

  async cylLoad(url) {
    const name = url ? 'TemplateUrl' : 'BundledTemplate';
    try {
      if (url && url.indexOf('https://') !== 0) {
        throw new Error('The template URL must be https.');
      }
      const text = url ? await cylGet(url) : wx.getFileSystemManager().readFileSync(CYL_TEMPLATE_FILE, 'utf-8');
      const merged = cylMerge(this.cylDefaults, cylValuesFromTemplate(text));
      this.setData({ configuration: merged, title: 'Remote Home' });
      this.cylReport(name, true, null);
    } catch (error) {
      this.cylReport(name, false, error);
    }
  },

  cylReport(source, remote, error) {
    const line = `source=${source} remote=${remote} error=${error ? error.message || String(error) : null}`;
    this.setData({ status: line });
    console.info(`CYLRemoteConfigDemo: ${line}`);
  },

  cylOnSelect(event) {
    const identifier = event.detail.identifier;
    const items = this.data.configuration.CYLTabBarControllerTabBarItemsAttributes || [];
    const item = items.find((candidate) => candidate.CYLTabBarItemIdentifier === identifier);
    this.setData({ selected: identifier, title: item ? item.CYLTabBarItemTitle : identifier });
  },
});
