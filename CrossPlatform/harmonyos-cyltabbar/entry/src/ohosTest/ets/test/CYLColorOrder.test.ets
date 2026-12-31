import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { CYLColor, cyl_updateColorMode } from 'cyl-tab-bar-controller';
import { CYLLiquidGlass } from 'cyl-animated-item';
import { cylClick, cylExpectNear, cylFollowSystemColorMode, cylOpenScreen, cylText } from './ParityTestSupport';

/**
 * [EN] The color (0xRRGGBB) the window shows at the left end of the bar, half way down, where no icon or title is: the background of the bar as drawn.
 * [CN] 窗口中 TabBar 左端、高度一半处的颜色（0xRRGGBB），此处没有图标与标题：即实际绘制的 TabBar 背景。
 */
async function cylDrawnBarColor(): Promise<number> {
  const bar = AppStorage.get<UIContext>('cylTestUIContext')!.getComponentUtils().getRectangleById('cyl-tab-bar-container');
  const map: image.PixelMap = await AppStorage.get<window.WindowStage>('cylTestWindowStage')!.getMainWindowSync().snapshot();
  const pixel = new ArrayBuffer(4);
  map.readPixelsSync({
    pixels: pixel,
    offset: 0,
    stride: 4,
    region: { x: Math.round(bar.windowOffset.x) + 6, y: Math.round(bar.windowOffset.y + bar.size.height / 2), size: { width: 1, height: 1 } }
  });
  await map.release();
  return new Uint32Array(pixel)[0] & 0x00FFFFFF;
}

/** [EN] Checks the drawn background of the classic bar: '#1C1C1E' dark, '#F8F8F8' light. [CN] 检查经典 TabBar 实际绘制的背景：深色 '#1C1C1E'，浅色 '#F8F8F8'。 */
function cylExpectBarColor(what: string, drawn: number, dark: boolean): void {
  const expected: number = dark ? 0x1C1C1E : 0xF8F8F8;
  [16, 8, 0].forEach((shift: number) => cylExpectNear(`${what}, bar color ${drawn.toString(16)}, bits ${shift}`, (drawn >> shift) & 0xFF, (expected >> shift) & 0xFF, 2));
}

/**
 * [EN] The page `testability/pages/ColorModeOrder` binds the key of the host mode ('cyl_systemColorMode') and reads a CYLColor getter. With the app's own color mode unset, its binding, the getter
 *      and the library's dark decision must follow the mode of the host configuration: when the page opens, and when the mode changes under the open page.
 *      What the cases do not prove: the first page of the test ability has a tab bar and an animated item, so the library has the system mode before this page opens. A page that is shown before any
 *      of them is not tested (see the comment of `CYLColor`). Case 1 can only fail with the system in dark mode. The case about the switch of the system itself cannot fail unattended: without a
 *      switch from the outside it logs `live: no flip` and passes, and only a run with `live: after` in the log counts as a live proof.
 * [CN] 页面 `testability/pages/ColorModeOrder` 绑定宿主模式的键（'cyl_systemColorMode'），并读取 CYLColor 获取器。应用自己的颜色模式未设置时，页面的绑定、获取器与库的深浅色判断必须跟随
 *      宿主配置的模式：页面打开时如此，模式在打开的页面下改变时也如此。
 *      这些用例不能证明的：测试 Ability 的首页带有 TabBar 与动效条目，因此库在本页面打开之前已有系统模式；在它们之前显示的页面没有测试（见 `CYLColor` 的注释）。用例 1 只有在系统为深色模式时才可能失败。
 *      系统自身切换的用例无人值守时不会失败：没有外部切换时它记录 `live: no flip` 并通过，只有日志中出现 `live: after` 的运行才算实时证明。
 */
export default function cylColorOrderTest() {
  describe('CYLColorOrder', () => {
    it('a page opened after the library has the system mode follows it: its binding, CYLColor and the dark decision', 0, async (done: Function) => {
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

    // [EN] The mode of the host configuration changes under the open page and back. The app-level `setColorMode` changes it: the listener gets the same configuration update as for a switch of the system.
    // [CN] 宿主配置的模式在打开的页面下改变，然后恢复。由应用级的 `setColorMode` 改变：监听器收到的配置更新与系统切换时相同。
    it('a switch of the host configuration under the open page changes AppStorage, the library, CYLColor, the page binding and the drawn bar', 0, async (done: Function) => {
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      const first: number = await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const app = (AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext() as common.UIAbilityContext).getApplicationContext();
      const check = async (what: string, dark: boolean): Promise<void> => {
        await driver.delayMs(1500);
        const stored: number | undefined = AppStorage.get<number>('cyl_systemColorMode');
        const red: string = CYLColor.cyl_systemRedColor;
        const drawn: number = await cylDrawnBarColor();
        const parent: string = await cylText(driver, 'cyl-cm-parent');
        console.info(`[CYLColorOrder] ${what}: stored=${stored} colorMode=${AppStorage.get<number>('colorMode')} isDark=${CYLLiquidGlass.isDark()} red=${red} bar=${drawn.toString(16)} parent=${parent}`);
        expect(stored).assertEqual(dark ? ColorMode.DARK : ColorMode.LIGHT);
        expect(CYLLiquidGlass.isDark()).assertEqual(dark);
        expect(red).assertEqual(dark ? '#FF453A' : '#FF3B30');
        cylExpectBarColor(what, drawn, dark);
        expect(parent).assertEqual(dark ? '1' : '0');
      };
      try {
        await check('before the switch', first === 0);
        app.setColorMode(first === 0 ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT : ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
        await check('after the switch', first !== 0);
        app.setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
        await check('back', first === 0);
      } finally {
        await cylFollowSystemColorMode();
      }
      done();
    });

    // [EN] A live system mode switch: the case shows the page, then reads the system color mode (host configuration, AppStorage 'cyl_systemColorMode', the library's decision) without the UI driver for up to
    //      8 s. When the system mode changes in that time (flipped from the outside, for example by `scripts` that follow the log line `live: start`), it checks that all follow, and with them the CYLColor getter, the drawn background of the bar and the binding of the page; when nothing changes it logs `live: no flip` and passes, so the whole suite stays unattended (a case ends within the runner's 15 s limit). A run counts as a live proof only when `live: after` is in the log.
    // [CN] 系统模式的实时切换：用例显示页面，然后不借助 UI 驱动读取系统颜色模式（宿主配置、AppStorage 的 'cyl_systemColorMode'、库的判断），最长 8 秒。该时间内系统模式改变（由外部切换，
    //      例如跟随日志行 `live: start` 的脚本）时，检查它们都随之变化，CYLColor 获取器、实际绘制的 TabBar 背景与页面的绑定也随之变化；没有变化时记录 `live: no flip` 并通过，整个套件因此可无人值守运行。
    //      只有日志中出现 `live: after` 的运行才算实时切换的证明。
    it('a live system mode switch under the open page is followed by AppStorage, the library and CYLColor', 0, async (done: Function) => {
      AppStorage.setOrCreate<string>('cyl_colorMode', '');
      const first: number = await cylFollowSystemColorMode();
      const driver = await cylOpenScreen('testability/pages/ColorModeOrder', 'cyl-cm-real');
      const host = (AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext() as common.UIAbilityContext);
      const storedFirst: number | undefined = AppStorage.get<number>('cyl_systemColorMode');
      await driver.delayMs(500);
      const drawnFirst: number = await cylDrawnBarColor();
      cylExpectBarColor('before a switch', drawnFirst, storedFirst === ColorMode.DARK);
      console.info(`[CYLColorOrder] live: start config=${first} stored=${storedFirst} colorMode=${AppStorage.get<number>('colorMode')} isDark=${CYLLiquidGlass.isDark()} bar=${drawnFirst.toString(16)}`);
      let now: number = host.config.colorMode ?? -2;
      let storedNow: number | undefined = storedFirst;
      for (let waited = 0; now === first && storedNow === storedFirst && waited < 8000; waited += 500) {
        await driver.delayMs(500);
        now = host.config.colorMode ?? -2;
        storedNow = AppStorage.get<number>('cyl_systemColorMode');
      }
      if (now === first && storedNow === storedFirst) {
        console.info('[CYLColorOrder] live: no flip');
        done();
        return;
      }
      await driver.delayMs(2500);
      const stored: number | undefined = AppStorage.get<number>('cyl_systemColorMode');
      const red: string = CYLColor.cyl_systemRedColor;
      const drawn: number = await cylDrawnBarColor();
      const parent: string = await cylText(driver, 'cyl-cm-parent');
      console.info(`[CYLColorOrder] live: after config=${host.config.colorMode} stored=${stored} colorMode=${AppStorage.get<number>('colorMode')} isDark=${CYLLiquidGlass.isDark()} red=${red} bar=${drawn.toString(16)} parent=${parent}`);
      // [EN] The stored ArkUI ColorMode changed to the other mode, and the library's decision and CYLColor follow it. [CN] 存储的 ArkUI ColorMode 变为另一种模式，库的判断与 CYLColor 随之变化。
      expect(stored !== storedFirst).assertTrue();
      expect(CYLLiquidGlass.isDark()).assertEqual(stored === ColorMode.DARK);
      expect(red).assertEqual(stored === ColorMode.DARK ? '#FF453A' : '#FF3B30');
      // [EN] So do the bar on the screen and the binding of the page. [CN] 屏幕上的 TabBar 与页面的绑定也随之变化。
      cylExpectBarColor('after the switch', drawn, stored === ColorMode.DARK);
      expect(parent).assertEqual(`${stored}`);
      done();
    });

    // [EN] The key 'colorMode' belongs to the app: 7 is no mode at all, so a value that is still 7 was not written by the library. [CN] 键 'colorMode' 属于应用：7 不是任何模式，因此值仍为 7 说明库没有写入它。
    it('a colorMode of the app stays as it is when a tab bar appears, and does not decide', 0, async (done: Function) => {
      const real: number = await cylFollowSystemColorMode();
      const saved: string | undefined = AppStorage.get<string>('cyl_colorMode');
      const own: number | undefined = AppStorage.get<number>('colorMode');
      try {
        cyl_updateColorMode(undefined);
        AppStorage.setOrCreate<number>('colorMode', 7);
        const driver = await cylOpenScreen('testability/pages/ScrollHidePages', 'cyl-sh-state');
        await cylClick(driver, 'cyl-sh-reset');
        await driver.delayMs(1000);
        console.info(`[CYLColorOrder] after a new tab bar: colorMode=${AppStorage.get<number>('colorMode')} stored=${AppStorage.get<number>('cyl_systemColorMode')} real=${real}`);
        expect(AppStorage.get<number>('colorMode')).assertEqual(7);
        expect(CYLLiquidGlass.isDark()).assertEqual(real === 0);
      } finally {
        AppStorage.setOrCreate<number>('colorMode', own ?? ColorMode.LIGHT);
        AppStorage.setOrCreate<string>('cyl_colorMode', saved ?? '');
      }
      done();
    });
  });
}
