/**
 * Tests of the Remote Config demo's pure functions (src/demo/RemoteConfigDemo.tsx): the template becomes values, the values merge over the
 * defaults key by key, and nothing usable throws so the caller keeps its defaults. The native tab bar is mocked. Run: `yarn jest` in the example.
 * Remote Config 演示中纯函数的测试：模板转换为值，值按 key 覆盖默认值，没有可用内容时抛出错误，调用方因此保留默认值。原生 TabBar 已被 mock。
 */
import { describe, expect, it, jest } from '@jest/globals';

jest.mock('cyl-tab-bar-controller-react-native', () => ({ CYLTabBar: () => null }), { virtual: true });

// [EN] The demo imports src/CYLSkins.ts, whose icons Jest cannot resolve ("x.png" for "x@3x.png"): virtual mocks. [CN] 演示导入 src/CYLSkins.ts，其图标 Jest 无法解析：使用虚拟 mock。
const themeFolder = require('node:path').join(__dirname, '../../assets/theme');
for (const file of require('node:fs').readdirSync(themeFolder) as string[]) {
  jest.doMock(require('node:path').join(themeFolder, file.replace('@3x', '')), () => ({ uri: file }), { virtual: true });
}
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { merge, valuesFromTemplate } = require('../RemoteConfigDemo') as typeof import('../RemoteConfigDemo');

const bundled = JSON.stringify(require('../RemoteConfigDemo/template.json'));
const defaults = {
  CYLTabBarControllerTabBarItemsAttributes: [{ CYLTabBarItemTitle: 'Local Home' }],
};

describe('Remote Config demo', () => {
  it('turns the bundled template into the three Remote tabs over the defaults', () => {
    const merged = merge(defaults, valuesFromTemplate(bundled));
    const items = merged.CYLTabBarControllerTabBarItemsAttributes as Array<Record<string, unknown>>;
    expect(items.map((item) => item.CYLTabBarItemTitle)).toEqual(['Remote Home', 'Remote Message', 'Remote Me']);
    expect(merged.CYLTabBarControllerThemeIdentifier).toBe('campaign');
  });

  it('leaves out a parameter that uses the in-app default, and throws when nothing is left', () => {
    const values = valuesFromTemplate(
      JSON.stringify({ parameters: { CYLTabBarControllerThemeIdentifier: { defaultValue: { useInAppDefault: true } }, Other: { defaultValue: { value: 'x' } } } }),
    );
    expect(Object.keys(values)).toEqual(['Other']);
    expect(() => merge(defaults, values)).toThrow('no CYL parameter');
  });

  it('throws for a template that is not JSON or has no parameters', () => {
    expect(() => valuesFromTemplate('{}')).toThrow('no "parameters"');
    expect(() => valuesFromTemplate('not json')).toThrow();
  });

  it('decodes a JSON value and keeps a plain value as text', () => {
    const merged = merge(defaults, { CYLTabBarControllerTabBarItemsAttributes: '[{"CYLTabBarItemTitle": "A"}]', CYLTabBarControllerContext: ' 2024 ' });
    expect(merged.CYLTabBarControllerTabBarItemsAttributes as unknown[]).toHaveLength(1);
    expect(merged.CYLTabBarControllerContext).toBe('2024');
  });
});
