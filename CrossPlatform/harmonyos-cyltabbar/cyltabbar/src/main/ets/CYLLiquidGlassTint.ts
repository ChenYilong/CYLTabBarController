/**
 * [EN] The default tint colour of the Liquid Glass capsule and ball (`CYLLiquidGlassCapsuleModifier` paints `barTintColor ?? <default>`), chosen from the
 *      look of the bar. Returns `undefined` for "keep the modifier's own default": the default mode (`drawsPagesUnder` false) always, light and dark, and an
 *      app that set `barTintColor` (`hasAppTint`) in every case, so neither changes by a single value. Only with `drawsPagesUnderTabBar` true and no
 *      app tint is the glass clearer, so the pages that run under the bar show through it: the light capsule is #FAFAFC at 78 % instead of 86 % (#DBFAFAFC),
 *      the dark one chooses no tint (the modifier keeps its own dark default). Pure logic, unit tested with Node (test/CYLLiquidGlassTint.test.mjs);
 *      internal, not exported from Index.ets.
 * [CN] 液态玻璃胶囊与球的默认着色（`CYLLiquidGlassCapsuleModifier` 绘制 `barTintColor ?? <默认值>`），按 TabBar 的观感选取。返回 `undefined` 表示「沿用
 *      修饰器自己的默认值」：默认模式（`drawsPagesUnder` 为 false）无论浅色还是深色都如此，App 设置了 `barTintColor`（`hasAppTint`）时也一律如此，因此二者的
 *      数值都不变。只有开启 `drawsPagesUnderTabBar` 且 App 没有设置着色时，玻璃才更清透，让延伸到 TabBar 下方的页面透出来：浅色胶囊为 78 % 的 #FAFAFC，而不是
 *      86 %（#DBFAFAFC）；深色不选择着色（修饰器沿用自己的深色默认值）。纯逻辑，用 Node 做单元测试（test/CYLLiquidGlassTint.test.mjs）；
 *      内部使用，不从 Index.ets 导出。
 */
export function cylGlassCapsuleTint(dark: boolean, drawsPagesUnder: boolean, hasAppTint: boolean): string | undefined {
  if (!drawsPagesUnder || hasAppTint) {
    return undefined;
  }
  return dark ? undefined : CYL_GLASS_TINT_LIGHT_UNDER;
}

/**
 * [EN] The light capsule with `drawsPagesUnderTabBar` true: #FAFAFC at alpha 0xC7 (78 %), down from 0xDB (86 %), so content under the bar shows through more.
 *      What was measured (Mate 70 Pro emulator, a pure black and a pure white row under the capsule, light mode): the luminance band between the two rows is
 *      235 against 255 at 0xDB and 220 against 254 at 0xC7, a band ratio, (white row luminance - black row luminance) / 255 (not a physical transmittance, and not comparable to the iOS figure), of 7.8 % and 13.3 %.
 *      Why clearer: the owner asked for clearer glass, for the new option only. The limit: the default selected blue #0088FF stays below 4.5:1
 *      over black content at every alpha above 0x23 (a near-transparent capsule, which the unit test refuses): 2.44 at 0xDB, 2.00 at 0xC7, 1.62 at 0xB3 on black, 3.4 on white at all three, worst cases of the alpha alone; the default unselected #1C1C1E keeps
 *      7.8 or more. So between 0x80 and 0xFF each step of clarity costs readability over dark content; 0xC7 is where the selected title over white keeps its 3.4 and over black drops by about a fifth. A near-transparent value is
 *      refused by the unit test. The dark capsule chooses no tint here (the modifier paints its own dark default).
 * [CN] 开启 `drawsPagesUnderTabBar` 时的浅色胶囊：#FAFAFC，alpha 0xC7（78 %），低于 0xDB（86 %），让 TabBar 下方的内容更多地透出。
 *      实测内容（Mate 70 Pro 模拟器，胶囊下放纯黑与纯白行，浅色模式）：两行之间的亮度带在 0xDB 时为 235 对 255，在 0xC7 时为 220 对 254，亮度带比值（白行亮度减黑行亮度）/255（不是物理透过率，
 *      也不能与 iOS 的数字比较）为 7.8 % 与 13.3 %。为什么要更清透：所有者要求更清透的玻璃，且仅用于新选项。限制：默认选中蓝色 #0088FF 在黑色内容上，alpha 高于 0x23 的任何取值都低于 4.5:1（更低的取值是近乎透明的胶囊，单元测试拒绝）：黑色上 0xDB 为 2.44，0xC7 为 2.00，0xB3 为 1.62；白色上三者都约 3.4，均为仅由 alpha 决定的最差情形；默认未选中色 #1C1C1E 不低于 7.8。因此在 0x80 与 0xFF 之间，每增加一分清透都以深色内容上的
 *      可读性为代价；0xC7 是白底上选中标题仍为 3.4、黑底上降低约五分之一之处。单元测试拒绝近乎透明的取值。深色胶囊在这里不选择着色（修饰器绘制自己的深色默认值）。
 */
export const CYL_GLASS_TINT_LIGHT_UNDER: string = '#C7FAFAFC';
