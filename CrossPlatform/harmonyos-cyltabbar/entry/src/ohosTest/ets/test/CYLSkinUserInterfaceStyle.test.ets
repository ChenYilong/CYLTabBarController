import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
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
    // [EN] The image resolver is global: the test sets the identity resolver it relies on and restores the previous one. [CN] 图片解析器是全局的：测试设置自己依赖的恒等解析器，并在结束后恢复原值。
    let savedResolver: CYLTabBarImageResolver = CYLTabBarConfiguration.imageResolver;
    beforeEach(() => {
      savedResolver = CYLTabBarConfiguration.imageResolver;
      CYLTabBarConfiguration.imageResolver = (name: string) => name;
    });
    afterEach(() => {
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
