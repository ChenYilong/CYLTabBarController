import { describe, it, expect } from '@ohos/hypium';
import { cylFollowSystemColorMode } from './ParityTestSupport';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import { Driver } from '@kit.TestKit';
import { CYLColor, cyl_updateColorMode } from 'cyl-tab-bar-controller';

/**
 * [EN] The system color mode that the library keeps in AppStorage ('cyl_systemColorMode') is the one of the host configuration when the app sets none. A tab bar and an animated item store it in aboutToAppear and on every
 *      configuration update; the test ability's first page (testability/pages/Index) has both, so it is there before any case runs. ArkUI's own 'colorMode' is not enough: in a dark system it stayed LIGHT on the emulator, and it
 *      may hold a value of the app. Run the suite with the system in dark mode: there a library that reads only 'colorMode' fails.
 * [CN] 应用未设置颜色模式时，库在 AppStorage 中保存的系统颜色模式（'cyl_systemColorMode'）即宿主配置的模式。TabBar 与动效条目在 aboutToAppear 中以及每次配置更新时存入它；测试 Ability 的首页（testability/pages/Index）
 *      两者都有，因此在任何用例运行之前它已存在。仅靠 ArkUI 自己的 'colorMode' 不够：在模拟器的深色系统中它停留在 LIGHT，而且它可能保存应用的值。请在系统为深色模式时运行本套件：此时只读取 'colorMode' 的库会失败。
 */
export default function cylSystemColorModeTest() {
  describe('CYLSystemColorMode', () => {
    it('AppStorage cyl_systemColorMode equals the real system mode', 0, async (done: Function) => {
      const storedAtStart: number | undefined = AppStorage.get<number>('cyl_systemColorMode');
      const real: number = await cylFollowSystemColorMode();
      const bound: boolean = CYLLiquidGlass.trackSystemColorMode();
      const stored: number | undefined = AppStorage.get<number>('cyl_systemColorMode');
      console.info(`[CYLSystemColorMode] diag: storedAtStart=${storedAtStart} colorMode=${AppStorage.get<number>('colorMode')} bound=${bound} stored=${stored} real=${real}`);
      console.info(`[CYLSystemColorMode] real=${real} stored=${stored} host=${AppStorage.get<string>('cyl_colorMode')}`);
      // [EN] The host configuration reports ConfigurationConstant.ColorMode (0 dark, 1 light); the key holds the ArkUI ColorMode (DARK 1, LIGHT 0). [CN] 宿主配置报告 ConfigurationConstant.ColorMode（0 深色，1 浅色）；该键保存 ArkUI 的 ColorMode（DARK 为 1，LIGHT 为 0）。
      expect(stored).assertEqual(real === 0 ? ColorMode.DARK : ColorMode.LIGHT);
      done();
    });

    it('with the host mode unset, CYLLiquidGlass.isDark and CYLColor follow the system; a host mode wins', 0, async (done: Function) => {
      const real: number = await cylFollowSystemColorMode();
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
      done();
    });
    // [EN] The app's own mode (`cyl_colorMode` 'dark' / 'light') wins in every decision, while the library goes on keeping the mode of the host configuration, from a component's context and from
    //      a configuration update. So once the app unsets its mode, the other one applies at once, without a new update. The app-level `setColorMode` stands for a switch of the system: it sends the same
    //      configuration update to the listener. Runs in either system mode. Measured on the Windows x86_64 emulator, OpenHarmony API 21, not on a real device.
    // [CN] 应用自己的模式（`cyl_colorMode` 为 'dark' / 'light'）在每次判断中优先，而库始终保存宿主配置的模式，无论来自组件的上下文还是配置更新。因此应用取消自己的模式后，
    //      无需新的更新，宿主的模式立即生效。应用级的 `setColorMode` 代替系统的切换：它向监听器发送同样的配置更新。在任一系统模式下都能运行。在 Windows x86_64 模拟器（OpenHarmony API 21）上测得，未在真机上。
    it('the library keeps the mode of the host configuration while the app sets its own, so unsetting that one applies at once', 0, async (done: Function) => {
      const real: number = await cylFollowSystemColorMode();
      const system: number = real === 0 ? ColorMode.DARK : ColorMode.LIGHT;
      const opposite: number = real === 0 ? ColorMode.LIGHT : ColorMode.DARK;
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const host = uiContext!.getHostContext() as common.UIAbilityContext;
      const driver = Driver.create();
      const saved: string | undefined = AppStorage.get<string>('cyl_colorMode');
      try {
        // [EN] From a context: the app's mode is the opposite one. [CN] 来自上下文：应用的模式为相反的模式。
        cyl_updateColorMode(real === 0 ? 1 : 0);
        AppStorage.setOrCreate<number>('cyl_systemColorMode', opposite);
        CYLLiquidGlass.trackSystemColorMode(host);
        expect(AppStorage.get<number>('cyl_systemColorMode')).assertEqual(system);
        expect(CYLLiquidGlass.isDark()).assertEqual(opposite === ColorMode.DARK);
        cyl_updateColorMode(undefined);
        expect(CYLLiquidGlass.isDark()).assertEqual(system === ColorMode.DARK);
        // [EN] From a configuration update: the app's mode is the first one, the host switches to the opposite. [CN] 来自配置更新：应用的模式为原来的模式，宿主切换为相反的模式。
        cyl_updateColorMode(real === 0 ? 0 : 1);
        host.getApplicationContext().setColorMode(real === 0 ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT : ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
        await driver.delayMs(1500);
        expect(AppStorage.get<number>('cyl_systemColorMode')).assertEqual(opposite);
        expect(CYLLiquidGlass.isDark()).assertEqual(system === ColorMode.DARK);
        cyl_updateColorMode(undefined);
        expect(CYLLiquidGlass.isDark()).assertEqual(opposite === ColorMode.DARK);
        host.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
        await driver.delayMs(1500);
        expect(AppStorage.get<number>('cyl_systemColorMode')).assertEqual(system);
      } finally {
        AppStorage.setOrCreate<string>('cyl_colorMode', saved ?? '');
        await cylFollowSystemColorMode();
      }
      done();
    });
  });
}
