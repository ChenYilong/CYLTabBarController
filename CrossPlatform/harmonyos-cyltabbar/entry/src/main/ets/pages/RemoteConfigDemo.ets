/**
 * Verified on 2026-12-07: hvigor build and both rows run on the Mate 70 Pro emulator (remote=true, tabs "Remote ..."). The Android twin is
 * Example-Android/example-remoteconfig (verified in CI run 47758639010).
 *
 * [EN] The standalone Remote Config demo for HarmonyOS (docs/Remote-Config-Example.md). The page first shows a tab bar made from the
 *      defaults in this file (titles "Local ..."); then one source is asked for its values: the template in the app
 *      (rawfile/RemoteConfigDemo/template.json, no network, source BundledTemplate) or, when the route has `templateUrl`, a template at an
 *      https URL (source TemplateUrl). Valid values replace the defaults key by key and the tab bar is made again (titles "Remote ...");
 *      otherwise the defaults stay. The result is written to hilog (domain 0x0000, tag CYLRemoteConfigDemo) as one line:
 *      `source=<name> remote=<true|false> error=<message|null>`.
 *      No Firebase REST source here: Firebase has no app type for HarmonyOS (the iOS and Android demos send their own app's ID), and
 *      googleapis.com is not reachable from every HarmonyOS device. The https template is the way to test a hosted file.
 * [CN] HarmonyOS 的独立 Remote Config 演示（docs/Remote-Config-Example.md）。页面先显示由本文件默认值创建的 TabBar（标题为 “Local ...”）；
 *      随后向一个来源请求值：App 内的模板（rawfile/RemoteConfigDemo/template.json，无需网络，来源 BundledTemplate），或当路由带有
 *      `templateUrl` 时使用 https URL 上的模板（来源 TemplateUrl）。值有效时按 key 覆盖默认值并重新创建 TabBar（标题为 “Remote ...”）；
 *      否则保留默认值。结果以一行写入 hilog（domain 0x0000，tag CYLRemoteConfigDemo）：`source=<名称> remote=<true|false> error=<信息|null>`。
 *      这里没有 Firebase REST 来源：Firebase 没有 HarmonyOS 应用类型（iOS 与 Android 演示发送的是各自应用的 ID），且并非所有 HarmonyOS 设备都能访问
 *      googleapis.com。要测试托管文件，请使用 https 模板。
 */
import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { router } from '@kit.ArkUI';
import { CYLTabBarController, CYLTabBarConfiguration, CYLTabBarConfigurationResult, CYLBadge } from 'cyl-tab-bar-controller';

/**
 * [EN] Shows `source`'s badge on `target`, a badge the tab bar already draws (the controller takes its `badges` once, then observes each one):
 *      the value, the animation and the look the configuration gave (`CYLTabBarItemBadgeValue` / `…Attributes`). The demo's live update.
 * [CN] 在 `target`（TabBar 已经绘制的角标；控制器只接收一次 `badges`，之后观察每个角标）上显示 `source` 的角标：配置给出的值、动画与外观
 *      （`CYLTabBarItemBadgeValue` / `…Attributes`）。演示的实时更新。
 */
function cylShowBadge(target: CYLBadge, source: CYLBadge): void {
  target.resetBadgeAppearance();
  target.backgroundColor = source.backgroundColor;
  target.textColor = source.textColor;
  target.fontSize = source.fontSize;
  target.centerOffset = source.centerOffset;
  target.radius = source.radius;
  target.maximumBadgeNumber = source.maximumBadgeNumber;
  target.borderColor = source.borderColor;
  target.borderWidth = source.borderWidth;
  const value: string | null = source.value;
  if (value === null) {
    target.clearBadge();
  } else if (value !== target.value) {
    target.showBadgeValue(value, source.animationType);
  }
}

const CYL_TAG: string = 'CYLRemoteConfigDemo';
const CYL_TEMPLATE_FILE: string = 'RemoteConfigDemo/template.json';

interface CYLRemoteConfigRoute {
  templateUrl?: string;
}

/**
 * [EN] The images of the template's SF Symbol names ("system:house"): HarmonyOS has no SF Symbols (as ConfigurationDemo.ets).
 * [CN] 模板中 SF Symbol 名（"system:house"）对应的图片：鸿蒙没有 SF Symbols（与 ConfigurationDemo.ets 相同）。
 */
const CYL_SYSTEM_IMAGES: Record<string, Resource> = {
  'system:house': $r('app.media.home_normal'),
  'system:house.fill': $r('app.media.home_highlight'),
  'system:message': $r('app.media.message_normal'),
  'system:message.fill': $r('app.media.message_highlight'),
  'system:person': $r('app.media.account_normal'),
  'system:person.fill': $r('app.media.account_highlight'),
};

function cylTab(title: string, image: string, identifier: string): Record<string, Object> {
  const item: Record<string, Object> = {};
  item['CYLTabBarItemTitle'] = title;
  item['CYLTabBarItemImage'] = `system:${image}`;
  item['CYLTabBarItemSelectedImage'] = `system:${image}.fill`;
  item['CYLTabBarItemIdentifier'] = identifier;
  return item;
}

/** [EN] The defaults: the same three tabs as the template, with local titles. [CN] 默认值：与模板相同的三个 Tab，标题为本地标题。 */
function cylDefaults(): Record<string, Object> {
  const configuration: Record<string, Object> = {};
  configuration['CYLTabBarControllerTabBarItemsAttributes'] =
    [cylTab('Local Home', 'house', 'home'), cylTab('Local Message', 'message', 'message'), cylTab('Local Me', 'person', 'me')];
  return configuration;
}

/**
 * [EN] A Remote Config template (`{"parameters": {...}}`) as values; a parameter that uses the in-app default is left out.
 * [CN] 把 Remote Config 模板转换为值；使用 App 内默认值的参数会被忽略。
 */
function cylValuesFromTemplate(text: string): Record<string, string> {
  const root = JSON.parse(text) as Record<string, Object>;
  const parameters = root['parameters'] as Record<string, Object> | undefined;
  if (parameters === undefined || parameters === null || typeof parameters !== 'object') {
    throw new Error('The template has no "parameters" object.');
  }
  const values: Record<string, string> = {};
  Object.keys(parameters).forEach((key: string) => {
    const parameter = parameters[key] as Record<string, Object>;
    const defaultValue = parameter['defaultValue'] as Record<string, Object> | undefined;
    if (defaultValue === undefined || defaultValue === null || defaultValue['useInAppDefault'] === true) {
      return;
    }
    const value = defaultValue['value'];
    if (typeof value === 'string') {
      values[key] = value;
    }
  });
  return values;
}

/**
 * [EN] The defaults with the "CYL…" values on top, key by key: a value that starts with "{" or "[" is a JSON parameter, anything else
 *      stays text. Throws when no parameter has a value, so the caller keeps its defaults (the iOS reader does the same).
 * [CN] 在默认值之上按 key 覆盖 “CYL…” 的值：以 "{" 或 "[" 开头的值是 JSON 参数，其余保持文本。没有任何参数有值时抛出错误，调用方因此保留默认值
 *      （iOS 读取器的处理相同）。
 */
function cylMerge(defaults: Record<string, Object>, values: Record<string, string>): Record<string, Object> {
  const merged: Record<string, Object> = {};
  Object.keys(defaults).forEach((key: string) => {
    merged[key] = defaults[key];
  });
  let count = 0;
  Object.keys(values).sort().forEach((key: string) => {
    if (!key.startsWith('CYL')) {
      return;
    }
    const text = values[key].trim();
    if (text.length === 0) {
      return;
    }
    merged[key] = (text.startsWith('{') || text.startsWith('[')) ? JSON.parse(text) as Object : text;
    count++;
  });
  if (count === 0) {
    throw new Error('Remote Config: no CYL parameter with a value.');
  }
  return merged;
}

async function cylHttpGet(url: string): Promise<string> {
  const request = http.createHttp();
  try {
    const response = await request.request(url, {
      method: http.RequestMethod.GET,
      connectTimeout: 15000,
      readTimeout: 30000,
      expectDataType: http.HttpDataType.STRING,
    });
    const text = String(response.result);
    if (response.responseCode < 200 || response.responseCode >= 300) {
      throw new Error(`HTTP ${response.responseCode}: ${text.substring(0, 300)}`);
    }
    return text;
  } finally {
    request.destroy();
  }
}

@Entry
@Component
struct RemoteConfigDemo {
  @State selectedIndex: number = 0;
  @State result?: CYLTabBarConfigurationResult = undefined;
  @State status: string = '';
  private defaults: Record<string, Object> = cylDefaults();
  /** [EN] The tab bar's badges, given once; a load updates them in place. [CN] TabBar 的角标，只传入一次；每次加载原地更新。 */
  private tabBadges: CYLBadge[] = [new CYLBadge(), new CYLBadge(), new CYLBadge()];

  aboutToAppear(): void {
    CYLTabBarConfiguration.imageResolver = (name: string) => CYL_SYSTEM_IMAGES[name] ?? $r('app.media.home_normal');
    this.result = CYLTabBarConfiguration.resultWithConfiguration(this.defaults, '1.0.0', false);
    const params = router.getParams() as CYLRemoteConfigRoute | undefined;
    const url = (params?.templateUrl ?? '').trim();
    this.load(url);
  }

  private async load(url: string): Promise<void> {
    const name = url.length > 0 ? 'TemplateUrl' : 'BundledTemplate';
    try {
      if (url.length > 0 && !url.startsWith('https://')) {
        throw new Error('The template URL must be https.');
      }
      let text: string;
      if (url.length > 0) {
        text = await cylHttpGet(url);
      } else {
        const bytes = getContext(this).resourceManager.getRawFileContentSync(CYL_TEMPLATE_FILE);
        text = util.TextDecoder.create('utf-8').decodeToString(bytes);
      }
      const merged = cylMerge(this.defaults, cylValuesFromTemplate(text));
      this.result = CYLTabBarConfiguration.resultWithConfiguration(merged, '1.0.0', false);
      const badges = this.result.badges;
      this.tabBadges.forEach((badge: CYLBadge, index: number) => cylShowBadge(badge, badges[index] ?? new CYLBadge()));
      this.report(name, true, undefined);
    } catch (error) {
      this.report(name, false, error as Error);
    }
  }

  private report(source: string, remote: boolean, error: Error | undefined): void {
    const message = error === undefined ? 'null' : error.message;
    this.status = `source=${source} remote=${remote} error=${message}`;
    hilog.info(0x0000, CYL_TAG, '%{public}s', this.status);
    hilog.info(0x0000, CYL_TAG, '%{public}s', this.badgesLine());
  }

  /** [EN] `badges=<tab>:<value> ...` (`none` when there is none), as the Android demo logs it. [CN] `badges=<Tab>:<值> ...`（没有时为 `none`），与 Android 演示相同。 */
  private badgesLine(): string {
    const shown: string[] = [];
    this.tabBadges.forEach((badge: CYLBadge, index: number) => {
      const value: string | null = badge.value;
      if (value !== null) {
        shown.push(`${this.result?.items[index]?.identifier ?? index}:${value.length === 0 ? 'dot' : value}`);
      }
    });
    return `badges=${shown.length > 0 ? shown.join(' ') : 'none'}`;
  }

  @Builder
  cylPage(index: number, identifier: string) {
    Column() {
      Text(this.result?.items[index]?.title ?? identifier)
        .fontSize(24)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 48 })
      Text(this.status)
        .fontSize(13)
        .fontColor('#666666')
        .margin(16)
        .id('cyl-remote-config-status')
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Column() {
      if (this.result !== undefined) {
        CYLTabBarController({
          tabBarItemsAttributes: this.result.items,
          badges: this.tabBadges,
          selectedIndex: $selectedIndex,
          tintColor: this.result.tintColor ?? '#FF8000',
          unselectedColor: this.result.unselectedColor ?? '#808080',
          pageBuilder: (index: number, identifier: string) => {
            this.cylPage(index, identifier)
          },
        })
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
  }
}
