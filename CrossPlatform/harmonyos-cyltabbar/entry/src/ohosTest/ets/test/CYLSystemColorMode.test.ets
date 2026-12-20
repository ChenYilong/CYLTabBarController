import { describe, it, expect } from '@ohos/hypium';
import { cylFollowSystemColorMode } from './ParityTestSupport';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import { Driver } from '@kit.TestKit';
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
    it('AppStorage colorMode equals the real system mode and the bar rules decide dark from it', 0, async (done: Function) => {
      const storedAtStart: number | undefined = AppStorage.get<number>('colorMode');
      const real: number = await cylFollowSystemColorMode();
      const bound: boolean = CYLLiquidGlass.trackSystemColorMode();
      const stored: number | undefined = AppStorage.get<number>('colorMode');
      console.info(`[CYLSystemColorMode] diag: storedAtStart=${storedAtStart} has=${AppStorage.has('colorMode')} bound=${bound} stored=${stored} real=${real}`);
      console.info(`[CYLSystemColorMode] real=${real} stored=${stored} host=${AppStorage.get<string>('cyl_colorMode')}`);
      // [EN] The host configuration reports ConfigurationConstant.ColorMode (0 dark, 1 light); AppStorage 'colorMode' holds the ArkUI ColorMode (DARK 1, LIGHT 0). [CN] 宿主配置报告 ConfigurationConstant.ColorMode（0 深色，1 浅色）；AppStorage 的 'colorMode' 保存 ArkUI 的 ColorMode（DARK 为 1，LIGHT 为 0）。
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
    // [EN] A host mode set by the app wins: with `cyl_colorMode` 'dark' / 'light' the library leaves AppStorage 'colorMode' as it was, on a component's context and on a configuration
    //      update; once it is unset again, the next write puts the system mode back. Runs in either system mode (the stored value is first set to the opposite of the system mode).
    //      Measured on the Windows x86_64 emulator, OpenHarmony API 21, not on a real device.
    //      What it proves and what not: the context call and the final write (unset again, then the app-level mode returns to NOT_SET) are real assertions that fail on a writer which ignores the host mode or never writes.
    //      The step after the app-level `setColorMode` to the opposite mode would also pass if the configuration update never reached the listener (an unchanged key is what it expects), so it does not prove
    //      that the listener skips; the Node cases (CYLLiquidGlassHostMode.test.mjs) prove the listener logic. The context cast `as common.UIAbilityContext` is checked only by the ArkTS compiler.
    // [CN] 能证明与不能证明的：传入上下文的调用，以及最后的写入（再次取消设置，应用级模式回到 NOT_SET）是真正的断言，忽略宿主模式或从不写入的写入者会使它们失败。
    //      应用级 `setColorMode` 设为相反模式之后的那一步，在配置更新从未到达监听器时同样会通过（它期望键不变），因此它不能证明监听器会跳过；监听器的逻辑由 Node 用例
    //      （CYLLiquidGlassHostMode.test.mjs）证明。上下文转换 `as common.UIAbilityContext` 只由 ArkTS 编译器检查。
    // [CN] 应用设置的宿主模式优先：`cyl_colorMode` 为 'dark' / 'light' 时，库在组件的上下文与配置更新上都保持 AppStorage 的 'colorMode' 不变；再次取消设置后，下一次写入把系统模式写回。
    //      在任一系统模式下都能运行（先把存储值设为与系统模式相反的值）。在 Windows x86_64 模拟器（OpenHarmony API 21）上测得，未在真机上。
    it('a host mode set by the app leaves colorMode alone; unset again, the next write stores the system mode', 0, async (done: Function) => {
      const real: number = await cylFollowSystemColorMode();
      const system: number = real === 0 ? ColorMode.DARK : ColorMode.LIGHT;
      const opposite: number = real === 0 ? ColorMode.LIGHT : ColorMode.DARK;
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const host = uiContext!.getHostContext() as common.UIAbilityContext;
      const saved: string | undefined = AppStorage.get<string>('cyl_colorMode');
      try {
        cyl_updateColorMode(real === 0 ? 1 : 0);
        AppStorage.setOrCreate<number>('colorMode', opposite);
        CYLLiquidGlass.trackSystemColorMode(host);
        expect(AppStorage.get<number>('colorMode')).assertEqual(opposite);
        // [EN] The listener: a configuration update (the app-level mode changes) must not write either. [CN] 监听器：配置更新（应用级模式变化）同样不得写入。
        const driver = Driver.create();
        host.getApplicationContext().setColorMode(real === 0 ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT : ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
        await driver.delayMs(1500);
        expect(AppStorage.get<number>('colorMode')).assertEqual(opposite);
        cyl_updateColorMode(undefined);
        CYLLiquidGlass.trackSystemColorMode(host);
        host.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
        await driver.delayMs(1500);
        expect(AppStorage.get<number>('colorMode')).assertEqual(system);
      } finally {
        AppStorage.setOrCreate<string>('cyl_colorMode', saved ?? '');
        await cylFollowSystemColorMode();
      }
      done();
    });
  });
}
