import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { CYLColor } from 'cyl-tab-bar-controller';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { cylFollowSystemColorMode, cylOpenScreen, cylText } from './ParityTestSupport';

/**
 * [EN] The page `testability/pages/ColorModeOrder` binds `@StorageProp('colorMode')` itself and reads a CYLColor getter before its tab bar is built. With the host color mode
 *      unset, its binding, the getter and the library's dark decision must follow the real system mode (run with the system in dark mode: in light mode the case passes trivially).
 * [CN] 页面 `testability/pages/ColorModeOrder` 自己绑定 `@StorageProp('colorMode')`，并在 TabBar 构建之前读取 CYLColor 获取器。宿主颜色模式未设置时，页面的绑定、获取器与库的深浅色判断
 *      必须跟随真实的系统模式（请在系统为深色模式时运行：浅色模式下用例必然通过）。
 */
export default function cylColorOrderTest() {
  describe('CYLColorOrder', () => {
    it('a page that binds colorMode and reads CYLColor before the bar still follows the system mode', 0, async (done: Function) => {
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const real = await cylText(driver, 'cyl-cm-real');
      const parent = await cylText(driver, 'cyl-cm-parent');
      const red = await cylText(driver, 'cyl-cm-red');
      const dark = await cylText(driver, 'cyl-cm-dark');
      console.info(`[CYLColorOrder] real=${real} parent=${parent} red=${red} dark=${dark}`);
      // [EN] The page binds the ArkUI ColorMode (DARK 1), the label `real` shows ConfigurationConstant.ColorMode (dark 0). [CN] 页面绑定 ArkUI 的 ColorMode（DARK 为 1），标签 `real` 显示 ConfigurationConstant.ColorMode（深色为 0）。
      expect(parent).assertEqual(real === '0' ? '1' : '0');
      expect(red).assertEqual(real === '0' ? '#FF453A' : '#FF3B30');
      expect(dark).assertEqual(real === '0' ? 'true' : 'false');
      done();
    });

    // [EN] Opt-in (`aa test ... -s timeout 300000 -s breakOnError false -s class CYLColorOrder`: the runner passes only its own keys on, and `breakOnError false` is the switch): the case shows the page, then reads the system color mode (host configuration, AppStorage 'colorMode', the library's
    //      decision) without the UI driver until the system mode changes (up to 150 s, flipped from the outside), checks that all follow, and holds the page 60 s more so the bar can be photographed.
    //      Without it the case passes at once.
    // [CN] 选择性运行（`aa test ... -s timeout 300000 -s breakOnError false -s class CYLColorOrder`：运行器只传递自己的键，`breakOnError false` 就是开关）：用例显示页面，然后不借助 UI 驱动读取系统颜色模式（宿主配置、AppStorage 的 'colorMode'、库的判断），
    //      直到系统模式改变（最多 150 秒，由外部切换），检查它们都随之变化，再保持页面 60 秒以便给 TabBar 截图。没有它时用例立即通过。
    it('a live system mode switch under the open page is followed by AppStorage and the library (opt-in)', 0, async (done: Function) => {
      const parameters = abilityDelegatorRegistry.getArguments().parameters;
      if (parameters['breakOnError'] !== 'false') {
        done();
        return;
      }
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      const first: number = await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const host = (AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext() as common.UIAbilityContext);
      console.info(`[CYLColorOrder] live: start config=${first} stored=${AppStorage.get<number>('colorMode')} isDark=${CYLLiquidGlass.isDark()}`);
      let now: number = host.config.colorMode ?? -2;
      for (let waited = 0; now === first && waited < 150000; waited += 500) {
        await driver.delayMs(500);
        now = host.config.colorMode ?? -2;
      }
      await driver.delayMs(2500);
      const stored: number | undefined = AppStorage.get<number>('colorMode');
      console.info(`[CYLColorOrder] live: after config=${now} stored=${stored} isDark=${CYLLiquidGlass.isDark()} red=${CYLColor.cyl_systemRedColor}`);
      expect(now !== first).assertTrue();
      expect(stored).assertEqual(now === 0 ? ColorMode.DARK : ColorMode.LIGHT);
      expect(CYLLiquidGlass.isDark()).assertEqual(now === 0);
      await driver.delayMs(60000);
      done();
    });
  });
}
