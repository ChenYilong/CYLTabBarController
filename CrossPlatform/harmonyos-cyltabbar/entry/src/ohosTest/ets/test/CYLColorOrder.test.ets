import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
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

    // [EN] Opt-in (`aa test ... -s cylLiveFlip 1 -s class CYLColorOrder`): the case holds the page for up to 150 s and waits until the system color mode changes under it, then checks
    //      that the page's binding, the getter and the dark decision follow, and holds 20 s more so the bar can be photographed. Without the parameter it passes at once.
    // [CN] 选择性运行（`aa test ... -s cylLiveFlip 1 -s class CYLColorOrder`）：用例保持页面最多 150 秒，等待系统颜色模式在其下改变，然后检查页面的绑定、获取器与深浅色判断
    //      是否随之变化，再保持 20 秒以便给 TabBar 截图。没有该参数时立即通过。
    it('a live system mode switch under the open page repaints the page and the bar (opt-in)', 0, async (done: Function) => {
      const parameters = abilityDelegatorRegistry.getArguments().parameters;
      if (parameters['cylLiveFlip'] !== '1') {
        done();
        return;
      }
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const before = await cylText(driver, 'cyl-cm-parent');
      console.info(`[CYLColorOrder] live: waiting for the system mode to change from ${before}`);
      let now = before;
      for (let waited = 0; now === before && waited < 150000; waited += 500) {
        await driver.delayMs(500);
        now = await cylText(driver, 'cyl-cm-parent');
      }
      await driver.delayMs(1500);
      const real = await cylText(driver, 'cyl-cm-real');
      const red = await cylText(driver, 'cyl-cm-red');
      const dark = await cylText(driver, 'cyl-cm-dark');
      console.info(`[CYLColorOrder] live: before=${before} now=${now} real=${real} red=${red} dark=${dark}`);
      expect(now !== before).assertTrue();
      expect(now).assertEqual(real === '0' ? '1' : '0');
      expect(dark).assertEqual(real === '0' ? 'true' : 'false');
      await driver.delayMs(20000);
      done();
    });
  });
}
