import { describe, it, expect } from '@ohos/hypium';
import { cylOpenScreen, cylText } from './ParityTestSupport';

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
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const real = await cylText(driver, 'cyl-cm-real');
      const parent = await cylText(driver, 'cyl-cm-parent');
      const red = await cylText(driver, 'cyl-cm-red');
      const dark = await cylText(driver, 'cyl-cm-dark');
      console.info(`[CYLColorOrder] real=${real} parent=${parent} red=${red} dark=${dark}`);
      expect(parent).assertEqual(real);
      expect(red).assertEqual(real === '0' ? '#FF453A' : '#FF3B30');
      expect(dark).assertEqual(real === '0' ? 'true' : 'false');
      done();
    });
  });
}
