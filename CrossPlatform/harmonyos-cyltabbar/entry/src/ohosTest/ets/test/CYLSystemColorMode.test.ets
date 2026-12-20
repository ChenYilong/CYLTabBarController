import { describe, it, expect } from '@ohos/hypium';
import { common } from '@kit.AbilityKit';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { CYLColor, cyl_updateColorMode } from 'cyl-tab-bar-controller';

/**
 * [EN] The system color mode in AppStorage ('colorMode') follows the real system mode when the host sets none. The test ability's first page (testability/pages/Index)
 *      builds a CYLAnimatedItemView and a CYLTabBarController before any case runs, so the key exists before this case: if `Environment.envProp` did not bind a key that was
 *      created first, `colorMode` stays at its default LIGHT in a dark system and the case fails. Run it with the system in dark mode (it passes trivially in light mode).
 * [CN] 宿主未设置颜色模式时，AppStorage 中的系统颜色模式（'colorMode'）跟随真实的系统模式。测试 Ability 的首页（testability/pages/Index）在任何用例运行前就构建了
 *      CYLAnimatedItemView 与 CYLTabBarController，所以该键在本用例之前已存在：若 `Environment.envProp` 没有绑定先创建的键，则深色系统中 `colorMode` 停留在默认的 LIGHT，用例失败。
 *      请在系统为深色模式时运行（浅色模式下它必然通过）。
 */
export default function cylSystemColorModeTest() {
  describe('CYLSystemColorMode', () => {
    it('AppStorage colorMode equals the real system mode and the bar rules decide dark from it', 0, () => {
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const real: number | undefined = (uiContext!.getHostContext() as common.UIAbilityContext | undefined)?.config.colorMode;
      const stored: number | undefined = AppStorage.get<number>('colorMode');
      console.info(`[CYLSystemColorMode] real=${real} stored=${stored} host=${AppStorage.get<string>('cyl_colorMode')}`);
      expect(real !== undefined).assertTrue();
      expect(stored).assertEqual(real);
    });

    it('with the host mode unset, CYLLiquidGlass.isDark and CYLColor follow the system; a host mode wins', 0, () => {
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      const real: number | undefined = (uiContext!.getHostContext() as common.UIAbilityContext | undefined)?.config.colorMode;
      const saved: string | undefined = AppStorage.get<string>('cyl_colorMode');
      try {
        cyl_updateColorMode(undefined);
        expect(AppStorage.get<string>('cyl_colorMode')).assertEqual('');
        expect(CYLLiquidGlass.isDark()).assertEqual(real === 0);
        expect(CYLColor.cyl_systemRedColor).assertEqual(real === 0 ? '#FF453A' : '#FF3B30');
        cyl_updateColorMode(0);
        expect(CYLColor.cyl_systemRedColor).assertEqual('#FF453A');
        cyl_updateColorMode(1);
        expect(CYLColor.cyl_systemRedColor).assertEqual('#FF3B30');
      } finally {
        AppStorage.setOrCreate<string>('cyl_colorMode', saved ?? '');
      }
    });
  });
}
