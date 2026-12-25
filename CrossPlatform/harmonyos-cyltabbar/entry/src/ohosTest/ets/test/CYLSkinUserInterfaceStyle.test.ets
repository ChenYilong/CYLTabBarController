import { describe, it, expect, beforeAll, beforeEach, afterAll } from '@ohos/hypium';
import { CYLTabBarConfiguration, CYLTabBarImageResolver } from 'cyl-tab-bar-controller';

function cylStyle(themes: Record<string, Object>, base: string, dark: string, darkMode: boolean): string {
  const configuration: Record<string, Object> = {
    'CYLTabBarControllerTabBarItemsAttributes': [{ 'CYLTabBarItemTitle': 'A' } as Record<string, Object>],
    'CYLTabBarControllerThemes': themes,
    'CYLTabBarControllerThemeIdentifier': base,
    'CYLTabBarControllerDarkThemeIdentifier': dark,
  };
  return CYLTabBarConfiguration.resultWithConfiguration(configuration, '1.0.0', darkMode).userInterfaceStyle;
}

/**
 * [EN] A skin's own interface style (`CYLTabBarUserInterfaceStyle`), by the rules of iOS and Android.
 * [CN] 皮肤自己的界面样式，规则与 iOS、Android 相同。
 */
export default function cylSkinUserInterfaceStyleTest() {
  describe('CYLSkinUserInterfaceStyle', () => {
    // [EN] The image resolver is global: it is captured once before the cases and restored after all of them (an afterEach does not run after a failed case); each case starts with the identity resolver it relies on.
    // [CN] 图片解析器是全局的：在所有用例之前只捕获一次，并在全部结束后恢复（用例失败后 afterEach 不会执行）；每个用例以其依赖的恒等解析器开始。
    let savedResolver: CYLTabBarImageResolver = CYLTabBarConfiguration.imageResolver;
    beforeAll(() => {
      savedResolver = CYLTabBarConfiguration.imageResolver;
    });
    beforeEach(() => {
      CYLTabBarConfiguration.imageResolver = (name: string) => name;
    });
    afterAll(() => {
      CYLTabBarConfiguration.imageResolver = savedResolver;
    });
    it('a configuration item reads CYLTabBarItemDarkImage and CYLTabBarItemSelectedDarkImage', 0, () => {
      // [EN] The keys of iOS and Android become darkImage / darkSelectedImage of the item; a missing key stays undefined. [CN] iOS、Android 的键成为条目的 darkImage / darkSelectedImage；缺少的键保持 undefined。
      const configuration: Record<string, Object> = {
        'CYLTabBarControllerTabBarItemsAttributes': [
          { 'CYLTabBarItemTitle': 'A', 'CYLTabBarItemImage': 'a', 'CYLTabBarItemDarkImage': 'a_dark', 'CYLTabBarItemSelectedDarkImage': 'a_sel_dark' } as Record<string, Object>,
          { 'CYLTabBarItemTitle': 'B', 'CYLTabBarItemImage': 'b' } as Record<string, Object>,
        ],
      };
      const items = CYLTabBarConfiguration.resultWithConfiguration(configuration, '1.0.0', false).items;
      expect(items[0].darkImage).assertEqual('a_dark');
      expect(items[0].darkSelectedImage).assertEqual('a_sel_dark');
      expect(items[1].darkImage).assertEqual(undefined);
      expect(items[1].darkSelectedImage).assertEqual(undefined);
    });

    it('an empty dark image string is unset', 0, () => {
      const configuration: Record<string, Object> = {
        'CYLTabBarControllerTabBarItemsAttributes': [
          { 'CYLTabBarItemTitle': 'A', 'CYLTabBarItemImage': 'a', 'CYLTabBarItemDarkImage': '', 'CYLTabBarItemSelectedDarkImage': '' } as Record<string, Object>,
        ],
      };
      const items = CYLTabBarConfiguration.resultWithConfiguration(configuration, '1.0.0', false).items;
      expect(items[0].darkImage).assertEqual(undefined);
      expect(items[0].darkSelectedImage).assertEqual(undefined);
    });

    it('the skin value wins, in any case of letters', 0, () => {
      const themes: Record<string, Object> = {
        'day': { 'CYLTabBarUserInterfaceStyle': 'Dark' } as Record<string, Object>,
        'night': { 'CYLTabBarUserInterfaceStyle': 'light' } as Record<string, Object>,
      };
      expect(cylStyle(themes, 'day', 'night', false)).assertEqual('dark');
      expect(cylStyle(themes, 'day', 'night', true)).assertEqual('light');
    });
    it('a separate dark theme skin without a value is dark', 0, () => {
      const themes: Record<string, Object> = { 'day': {} as Record<string, Object>, 'night': {} as Record<string, Object> };
      expect(cylStyle(themes, 'day', 'night', true)).assertEqual('dark');
      expect(cylStyle(themes, 'day', 'night', false)).assertEqual('');
    });
    it('one skin for both modes is not dark by that alone', 0, () => {
      const themes: Record<string, Object> = { 'both': {} as Record<string, Object> };
      expect(cylStyle(themes, 'both', 'both', true)).assertEqual('');
    });
  });
}
