/**
 * Tests of the Remote Config skin demo's pure logic (src/demo/RemoteConfigSkin.ts), the cases of the Android demo's FakeRemoteConfigTest: the
 * fake server (publish, version, offline, badges), the client store (pending, throttle), the skins (catalog, Dark when following the system,
 * the remote-only campaign) and what is handed to the tab bar (local titles, remote badges). Run: `yarn jest` in the example.
 * Remote Config 换肤演示纯逻辑的测试，对应 Android 演示的 FakeRemoteConfigTest：fake 服务器、客户端存储、皮肤以及交给 TabBar 的内容（本地标题、远程角标）。
 */
import { describe, expect, it, jest } from '@jest/globals';

import type * as Skin from '../RemoteConfigSkin';

jest.mock('cyl-tab-bar-controller-react-native', () => ({ CYLTabBar: () => null }), { virtual: true });

// [EN] src/CYLSkins.ts requires the holiday icons by their Metro names ("x.png" for "x@3x.png"), which Jest cannot resolve: each is a virtual mock.
// [CN] src/CYLSkins.ts 按 Metro 的名称（"x.png" 对应 "x@3x.png"）引用节日图标，Jest 无法解析：每个都用虚拟 mock 代替。
const themeFolder = require('node:path').join(__dirname, '../../assets/theme');
for (const file of require('node:fs').readdirSync(themeFolder) as string[]) {
  jest.doMock(require('node:path').join(themeFolder, file.replace('@3x', '')), () => ({ uri: file }), { virtual: true });
}
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { merge, valuesFromTemplate } = require('../RemoteConfigDemo') as typeof import('../RemoteConfigDemo');
const {
  BADGE_VALUE,
  CONSOLE_SKINS,
  FakeRemoteConfigServer,
  FETCHED_VERSION,
  FOLLOWS_SYSTEM,
  SkinClientStore,
  THEME_IDENTIFIER,
  THEMES,
  badgesLine,
  isLightColor,
  overlayBadges,
  overlayOf,
  shownSkin,
  skinValues,
  statusLine,
  tabBarConfiguration,
  tabBarItems,
  withPublished,
} = require('../RemoteConfigSkin') as typeof Skin;

const bundled = JSON.stringify(require('../RemoteConfigDemo/template.json'));
const overlayFrom = (template: string, version: number) => overlayOf(merge({}, valuesFromTemplate(template)), version);

describe('Remote Config skin demo', () => {
  it('offers the 17 skins and campaign, with the Android names', () => {
    expect(CONSOLE_SKINS).toHaveLength(18);
    expect(CONSOLE_SKINS[0]).toBe('Default');
    expect(CONSOLE_SKINS).toContain('Network');
    expect(CONSOLE_SKINS[17]).toBe('campaign');
  });

  it('a publish raises the version and changes the skin only; a badge publish changes one tab', async () => {
    const server = new FakeRemoteConfigServer(bundled);
    expect(server.skin).toBe('campaign');
    expect(server.badge('message')).toBe('NEW');
    expect(server.badge('me')).toBe('dot');
    expect(server.publish('Christmas')).toBe(2);
    expect(server.skin).toBe('Christmas');
    expect(server.publishBadge('message', '12')).toBe(3);
    expect(server.badge('message')).toBe('12');
    expect(server.badge('me')).toBe('dot');
    expect(server.skin).toBe('Christmas');
    const [version] = await server.fetch(0);
    expect(version).toBe(3);
  });

  it('an offline server fails the fetch', async () => {
    const server = new FakeRemoteConfigServer(bundled);
    server.offline = true;
    await expect(server.fetch(0)).rejects.toThrow('The fake server is offline.');
  });

  it('a fetched template becomes the overlay: skin, follows, badges by tab, version', () => {
    const overlay = overlayFrom(withPublished(bundled, 'Ocean', true), 4);
    expect(overlay[THEME_IDENTIFIER]).toBe('Ocean');
    expect(overlay[FOLLOWS_SYSTEM]).toBe('true');
    expect(overlayBadges(overlay)).toEqual({ message: { [BADGE_VALUE]: 'NEW' }, me: { [BADGE_VALUE]: 'dot' } });
    expect(overlay[FETCHED_VERSION]).toBe(4);
    expect(badgesLine(overlayBadges(overlay))).toBe('badges=message:NEW me:dot');
    expect(badgesLine({})).toBe('badges=none');
  });

  it('following the system picks Dark in dark mode; an unknown skin is Default; campaign needs its remote colors', () => {
    expect(shownSkin({ [THEME_IDENTIFIER]: 'Ocean', [FOLLOWS_SYSTEM]: 'true' }, true)).toBe('Dark');
    expect(shownSkin({ [THEME_IDENTIFIER]: 'Ocean', [FOLLOWS_SYSTEM]: 'true' }, false)).toBe('Ocean');
    expect(shownSkin({ [THEME_IDENTIFIER]: 'Nope' }, false)).toBe('Default');
    expect(shownSkin({ [THEME_IDENTIFIER]: 'campaign' }, false)).toBe('Default');
    expect(shownSkin(overlayFrom(bundled, 1), false)).toBe('campaign');
  });

  it('the items keep the local titles and carry the remote badges; the configuration chooses the skin', () => {
    const overlay = overlayFrom(withPublished(bundled, 'Network'), 2);
    const items = tabBarItems(overlay, false);
    expect(items.map((item) => item.title)).toEqual(['★ Local Home', '★ Local Message', '★ Local Me']);
    expect(items[1]?.[BADGE_VALUE]).toBe('NEW');
    expect(items[2]?.[BADGE_VALUE]).toBe('dot');
    expect(items[0]?.[BADGE_VALUE]).toBeUndefined();
    expect(items[0]?.image).toBe('system:house');
    // [EN] Own images replace the symbol names (Android), the badges stay. [CN] 自有图片替代符号名（Android），角标保留。
    const withImages = tabBarItems(overlay, false, { message: { image: 7, selectedImage: 8 } });
    expect([withImages[1]?.image, withImages[1]?.selectedImage, withImages[1]?.[BADGE_VALUE]]).toEqual([7, 8, 'NEW']);
    expect(withImages[0]?.image).toBe('system:house');
    const configuration = tabBarConfiguration(overlay, false);
    expect(configuration[THEME_IDENTIFIER]).toBe('Network');
    expect((configuration[THEMES] as Record<string, Record<string, unknown>>).Christmas?.CYLTabBarBackgroundColor).toBe('#166534');
  });

  it('adds the remote-only campaign skin from its remote colors', () => {
    const configuration = tabBarConfiguration(overlayFrom(bundled, 1), false);
    const campaign = (configuration[THEMES] as Record<string, Record<string, unknown>>).campaign;
    expect(campaign?.CYLTabBarBackgroundColor).toBe('#004D40');
    // [EN] Its white tint would hide the badge's white text: the badge keeps its red. [CN] 其白色强调色会使角标的白色文字看不见：角标保持红色。
    expect(campaign?.CYLTabBarItemBadgeBackgroundColor).toBeUndefined();
    expect(skinValues({ name: 'Dark tint', tint: '#004D40' } as Parameters<typeof skinValues>[0]).CYLTabBarItemBadgeBackgroundColor).toBe('#004D40');
  });

  it('white text is hard to read on light colors only', () => {
    expect(isLightColor('#FFFFFF')).toBe(true);
    expect(isLightColor('#fff')).toBe(true);
    expect(isLightColor('#FFEB3B')).toBe(true);
    expect(isLightColor('#004D40')).toBe(false);
    expect(isLightColor('#FF3B30')).toBe(false);
    expect(isLightColor('rgb(255,255,255)')).toBe(false);
  });

  it('the client: pending becomes active at the next launch, button fetches are throttled for 3 s', () => {
    const store = new SkinClientStore();
    expect(store.promotePending()).toBe(false);
    store.pending = { [THEME_IDENTIFIER]: 'Space' };
    expect(store.promotePending()).toBe(true);
    expect(store.active?.[THEME_IDENTIFIER]).toBe('Space');
    store.lastFetchMillis = 10000;
    expect(store.throttled(12000, false)).toBe(true);
    expect(store.throttled(12000, true)).toBe(false);
    expect(store.throttled(13000, false)).toBe(false);
  });

  it('writes the status line', () => {
    expect(statusLine('FakeServer', true, 'Christmas', 2, 'live')).toBe('source=FakeServer remote=true skin=Christmas version=2 applied=live error=null');
  });
});
