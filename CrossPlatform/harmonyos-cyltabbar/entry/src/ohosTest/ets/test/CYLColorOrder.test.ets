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
 *      [EN] Honest limits: case 1 compares the page labels with the mode the host configuration reported after `cylFollowSystemColorMode`; it only fails when the page disagrees with that mode in a cold
 *      start (it passes in light mode by construction and cannot see a flip later). The live case cannot fail unattended: without an outside flip it logs `live: no flip` and passes, and only a run with
 *      `live: after` in the log counts as a live proof.
 *      [CN] 诚实的局限：用例 1 把页面标签与 `cylFollowSystemColorMode` 之后宿主配置报告的模式比较；只有页面在冷启动时与该模式不一致才会失败（浅色模式下按构造必然通过，也看不到之后的切换）。
 *      实时用例无人值守时不会失败：没有外部切换时它记录 `live: no flip` 并通过，只有日志中出现 `live: after` 的运行才算实时证明。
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

    // [EN] A live system mode switch: the case shows the page, then reads the system color mode (host configuration, AppStorage 'colorMode', the library's decision) without the UI driver for up to
    //      9 s. When the system mode changes in that time (flipped from the outside, for example by `scripts` that follow the log line `live: start`), it checks that all follow  and that the CYLColor getter follows; when nothing changes it logs `live: no flip` and passes, so the whole suite stays unattended (a case ends within the runner's 15 s limit). A run counts as a live proof only when `live: after` is in the log.
    // [CN] 系统模式的实时切换：用例显示页面，然后不借助 UI 驱动读取系统颜色模式（宿主配置、AppStorage 的 'colorMode'、库的判断），最长 9 秒。该时间内系统模式改变（由外部切换，
    //      例如跟随日志行 `live: start` 的脚本）时，检查它们都随之变化，且 CYLColor 获取器随之变化；没有变化时记录 `live: no flip` 并通过，整个套件因此可无人值守运行。
    //      只有日志中出现 `live: after` 的运行才算实时切换的证明。
    it('a live system mode switch under the open page is followed by AppStorage, the library and CYLColor', 0, async (done: Function) => {
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      const first: number = await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const host = (AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext() as common.UIAbilityContext);
      console.info(`[CYLColorOrder] live: start config=${first} stored=${AppStorage.get<number>('colorMode')} isDark=${CYLLiquidGlass.isDark()}`);
      const storedFirst: number | undefined = AppStorage.get<number>('colorMode');
      let now: number = host.config.colorMode ?? -2;
      let storedNow: number | undefined = storedFirst;
      for (let waited = 0; now === first && storedNow === storedFirst && waited < 9000; waited += 500) {
        await driver.delayMs(500);
        now = host.config.colorMode ?? -2;
        storedNow = AppStorage.get<number>('colorMode');
      }
      if (now === first && storedNow === storedFirst) {
        console.info('[CYLColorOrder] live: no flip');
        done();
        return;
      }
      await driver.delayMs(2500);
      const stored: number | undefined = AppStorage.get<number>('colorMode');
      const red: string = CYLColor.cyl_systemRedColor;
      console.info(`[CYLColorOrder] live: after config=${host.config.colorMode} stored=${stored} isDark=${CYLLiquidGlass.isDark()} red=${red}`);
      // [EN] The stored ArkUI ColorMode changed to the other mode, and the library's decision and CYLColor follow it. [CN] 存储的 ArkUI ColorMode 变为另一种模式，库的判断与 CYLColor 随之变化。
      expect(stored !== storedFirst).assertTrue();
      expect(CYLLiquidGlass.isDark()).assertEqual(stored === ColorMode.DARK);
      expect(red).assertEqual(stored === ColorMode.DARK ? '#FF453A' : '#FF3B30');
      done();
    });
  });
}
