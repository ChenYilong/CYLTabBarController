/*
 * CYLFakeRemoteConfig.ets
 * entry (HarmonyOS example)
 *
 * Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
 *
 * [EN] Written statically on Windows on 2026-12-09 and NOT yet built with hvigor nor run on a device.
 * [CN] 2026-12-09 在 Windows 上静态编写，尚未用 hvigor 编译、也未在设备上运行。
 */
import { preferences } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import {
  CYL_FAKE_LATENCY_MILLIS, CYLSkinOverlay, cylEmptyOverlay, cylOverlayFromJSON, cylPublishedBadge, cylPublishedValue, cylWithBadge,
  cylWithPublished, CYL_SKIN_KEY
} from './CYLRemoteConfigSkinLogic';

const CYL_TEMPLATE_FILE: string = 'RemoteConfigDemo/template.json';

/** [EN] What a fetch returns: the server version and the template. [CN] 一次拉取的结果：服务器版本与模板。 */
export interface CYLFakeFetch {
  version: number;
  template: string;
}

/**
 * [EN] The fake Remote Config SERVER on the device (FakeRemoteConfigBackend of the Android demo): the "published" template in its own preferences
 *      store, seeded from rawfile RemoteConfigDemo/template.json; a version that grows with every publish; an offline switch; subscribers told of
 *      a new version (the real-time update). The app reads it only through [fetch], which takes 600 ms, like a network.
 * [CN] 设备上的 fake Remote Config「服务器」（Android 演示的 FakeRemoteConfigBackend）：「已发布」的模板保存在自己的 preferences 中，以 rawfile
 *      RemoteConfigDemo/template.json 为初始内容；每次发布版本加一；离线开关；有新版本时通知订阅者（实时更新）。App 只通过 [fetch] 读取它，耗时 600 ms，
 *      就像走网络一样。
 */
export class CYLFakeRemoteConfigBackend {
  private static subscribers: ((version: number) => void)[] = [];

  private static store(context: Context): preferences.Preferences {
    return preferences.getPreferencesSync(context, { name: 'CYLFakeRemoteConfigServer' });
  }

  private static seed(context: Context): string {
    const bytes = context.resourceManager.getRawFileContentSync(CYL_TEMPLATE_FILE);
    return util.TextDecoder.create('utf-8').decodeToString(bytes);
  }

  static template(context: Context): string {
    const saved = CYLFakeRemoteConfigBackend.store(context).getSync('template', '') as string;
    return saved.length > 0 ? saved : CYLFakeRemoteConfigBackend.seed(context);
  }

  static version(context: Context): number {
    return CYLFakeRemoteConfigBackend.store(context).getSync('version', 1) as number;
  }

  /** [EN] The skin the server publishes now. [CN] 服务器当前发布的皮肤。 */
  static skin(context: Context): string {
    return cylPublishedValue(CYLFakeRemoteConfigBackend.template(context), CYL_SKIN_KEY) ?? '';
  }

  /** [EN] The published badge of a tab ('' none). [CN] 已发布的某个 Tab 的角标（'' 表示无）。 */
  static badge(context: Context, identifier: string): string {
    return cylPublishedBadge(CYLFakeRemoteConfigBackend.template(context), identifier) ?? '';
  }

  static isOffline(context: Context): boolean {
    return CYLFakeRemoteConfigBackend.store(context).getSync('offline', false) as boolean;
  }

  static setOffline(context: Context, offline: boolean): void {
    const store = CYLFakeRemoteConfigBackend.store(context);
    store.putSync('offline', offline);
    store.flush();
  }

  private static save(context: Context, template: string): number {
    const next = CYLFakeRemoteConfigBackend.version(context) + 1;
    const store = CYLFakeRemoteConfigBackend.store(context);
    store.putSync('template', template);
    store.putSync('version', next);
    // [EN] Flushed at once: a script stops the app right after a publish. [CN] 立即写入：脚本会在发布后立即停止 App。
    store.flush();
    setTimeout(() => CYLFakeRemoteConfigBackend.subscribers.forEach((listener: (version: number) => void) => listener(next)), 0);
    return next;
  }

  /** [EN] The console's Publish: a new version with this skin (and the follow-system switch when given). [CN] 控制台的发布：带有该皮肤的新版本。 */
  static publish(context: Context, skin: string, followsSystem?: boolean): number {
    return CYLFakeRemoteConfigBackend.save(context, cylWithPublished(CYLFakeRemoteConfigBackend.template(context), skin, followsSystem));
  }

  /** [EN] The console's "Publish a badge": a new version with this badge on the tab. [CN] 控制台的“发布角标”：该 Tab 带此角标的新版本。 */
  static publishBadge(context: Context, identifier: string, value: string): number {
    return CYLFakeRemoteConfigBackend.save(context, cylWithBadge(CYLFakeRemoteConfigBackend.template(context), identifier, value));
  }

  static subscribe(listener: (version: number) => void): void {
    CYLFakeRemoteConfigBackend.subscribers.push(listener);
  }

  static unsubscribe(listener: (version: number) => void): void {
    CYLFakeRemoteConfigBackend.subscribers = CYLFakeRemoteConfigBackend.subscribers.filter((item: (version: number) => void) => item !== listener);
  }

  /** [EN] A fetch: 600 ms, then the version and the template; fails while offline. [CN] 一次拉取：600 ms 后返回版本与模板；离线时失败。 */
  static fetch(context: Context): Promise<CYLFakeFetch> {
    return new Promise<CYLFakeFetch>((resolve: (value: CYLFakeFetch) => void, reject: (reason: Error) => void) => {
      setTimeout(() => {
        if (CYLFakeRemoteConfigBackend.isOffline(context)) {
          reject(new Error('The fake server is offline.'));
          return;
        }
        const result: CYLFakeFetch = { version: CYLFakeRemoteConfigBackend.version(context), template: CYLFakeRemoteConfigBackend.template(context) };
        resolve(result);
      }, CYL_FAKE_LATENCY_MILLIS);
    });
  }
}

/**
 * [EN] What the demo remembers between launches (SkinStore of the Android demo), in its own preferences: the ACTIVATED overlay (the next launch
 *      starts from it) and the one FETCHED for the next launch (pending), plus the console's switches.
 * [CN] 演示在两次启动之间记住的内容（Android 演示的 SkinStore），保存在自己的 preferences 中：已「激活」的 overlay（下次启动从它开始）、为下次启动
 *      「已拉取」的 overlay（待生效），以及控制台的开关。
 */
export class CYLSkinStore {
  private store: preferences.Preferences;

  constructor(context: Context) {
    this.store = preferences.getPreferencesSync(context, { name: 'CYLRemoteConfigSkinDemo' });
  }

  active(): CYLSkinOverlay | undefined {
    return cylOverlayFromJSON(this.store.getSync('active', '') as string);
  }

  pending(): CYLSkinOverlay | undefined {
    return cylOverlayFromJSON(this.store.getSync('pending', '') as string);
  }

  saveActive(overlay: CYLSkinOverlay): void {
    this.write('active', JSON.stringify(overlay));
  }

  savePending(overlay: CYLSkinOverlay): void {
    this.write('pending', JSON.stringify(overlay));
  }

  /** [EN] The pending overlay becomes the active one (a cold start). [CN] 待生效的 overlay 变为已激活（冷启动）。 */
  promotePending(): boolean {
    const pending = this.pending();
    if (pending === undefined) {
      return false;
    }
    this.saveActive(pending);
    this.store.deleteSync('pending');
    this.store.flush();
    return true;
  }

  clear(): void {
    this.store.deleteSync('active');
    this.store.deleteSync('pending');
    this.store.flush();
  }

  get realtime(): boolean {
    return this.store.getSync('realtime', true) as boolean;
  }

  set realtime(value: boolean) {
    this.store.putSync('realtime', value);
    this.store.flush();
  }

  get publishFollows(): boolean {
    return this.store.getSync('publishFollows', false) as boolean;
  }

  set publishFollows(value: boolean) {
    this.store.putSync('publishFollows', value);
    this.store.flush();
  }

  /** [EN] The overlay a launch starts from, or the empty one. [CN] 启动时使用的 overlay，没有时为空 overlay。 */
  activeOrEmpty(): CYLSkinOverlay {
    return this.active() ?? cylEmptyOverlay();
  }

  private write(key: string, value: string): void {
    this.store.putSync(key, value);
    this.store.flush();
  }
}
