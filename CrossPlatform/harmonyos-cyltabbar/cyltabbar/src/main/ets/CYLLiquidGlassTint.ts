/**
 * [EN] The default tint colour of the Liquid Glass capsule and ball (`CYLLiquidGlassCapsuleModifier` paints `barTintColor ?? <default>`), chosen from the
 *      look of the bar. Returns `undefined` for "keep the modifier's own default": the default mode (`drawsPagesUnder` false) always, light and dark, and an
 *      app that set `barTintColor` (`hasAppTint`) in every case, so neither changes by a single value. Only with `drawsPagesUnderTabBar` true and no
 *      app tint is the glass clearer, so the pages that run under the bar show through it: the light capsule is #FAFAFC at 78 % instead of 86 % (#DBFAFAFC),
 *      the dark one is unchanged (see the values' reasons at `CYL_GLASS_TINT_LIGHT_UNDER`). Pure logic, unit tested with Node (test/CYLLiquidGlassTint.test.mjs);
 *      internal, not exported from Index.ets.
 * [CN] 液态玻璃胶囊与球的默认着色（`CYLLiquidGlassCapsuleModifier` 绘制 `barTintColor ?? <默认值>`），按 TabBar 的观感选取。返回 `undefined` 表示「沿用
 *      修饰器自己的默认值」：默认模式（`drawsPagesUnder` 为 false）无论浅色还是深色都如此，App 设置了 `barTintColor`（`hasAppTint`）时也一律如此，因此二者的
 *      数值都不变。只有开启 `drawsPagesUnderTabBar` 且 App 没有设置着色时，玻璃才更清透，让延伸到 TabBar 下方的页面透出来：浅色胶囊为 78 % 的 #FAFAFC，而不是
 *      86 %（#DBFAFAFC）；深色保持不变（数值的理由见 `CYL_GLASS_TINT_LIGHT_UNDER`）。纯逻辑，用 Node 做单元测试（test/CYLLiquidGlassTint.test.mjs）；
 *      内部使用，不从 Index.ets 导出。
 */
export function cylGlassCapsuleTint(dark: boolean, drawsPagesUnder: boolean, hasAppTint: boolean): string | undefined {
  if (!drawsPagesUnder || hasAppTint) {
    return undefined;
  }
  return dark ? CYL_GLASS_TINT_DARK_UNDER : CYL_GLASS_TINT_LIGHT_UNDER;
}

/**
 * [EN] The light capsule with `drawsPagesUnderTabBar` true: #FAFAFC at alpha 0xC7 (78 %), down from 0xDB (86 %).
 *      Why this value (measured on the Mate 70 Pro emulator with a pure black and a pure white row under the capsule, see the round 16 report):
 *      at 0xDB a black row shows through as luminance 235 against 255 for white (transmittance 8 %, about the 6 % of the iOS reference where text under the
 *      capsule keeps 15 of 246 levels), and Android uses a 40 % surface opacity (CYLTabBarStyle.kt:405, transmittance 60 %); 0xC7 raises it (measured the same way)
 *      to 13 % (black row 220, white row 254), a step towards Android and iOS that the owner asked for ("clearer glass, new option only"), and no further because the default
 *      title colour #808080 and the blue #007AFF cannot reach 4.5:1 over black content at any alpha (2.74 at 0xDB, 2.25 at 0xC7, 1.81 at 0xB3 on black;
 *      3.8 on white at all three), so every step of clarity costs readability over dark content, and the value stops where the title over white stays at its
 *      3.8 and over black drops by a fifth. The dark capsule is kept (below).
 * [CN] 开启 `drawsPagesUnderTabBar` 时的浅色胶囊：#FAFAFC，alpha 0xC7（78 %），低于 0xDB（86 %）。
 *      取值理由（在 Mate 70 Pro 模拟器上、胶囊下放纯黑与纯白行实测，见第 16 轮报告）：0xDB 时黑行透出的亮度为 235，白行为 255（透过率 8 %，与 iOS 参考的 6 % 相当：
 *      胶囊下的文字保留 246 级中的 15 级）；Android 使用 40 % 的表面不透明度（CYLTabBarStyle.kt:405，透过率 60 %）。0xC7 把透过率（同法实测）提高到 13 %（黑行 220，白行 254），朝 Android 与 iOS
 *      迈出一步（所有者要求「更清透，仅新选项」），不再更低，因为默认标题色 #808080 与蓝色 #007AFF 在任何 alpha 下都无法在黑色内容上达到 4.5:1
 *      （黑色上 0xDB 为 2.74，0xC7 为 2.25，0xB3 为 1.81；白色上三者都约 3.8），每增加一分清透都以深色内容上的可读性为代价；取值停在白底上标题仍为 3.8、
 *      黑底上降低约五分之一之处。深色胶囊保持不变（见下）。
 */
export const CYL_GLASS_TINT_LIGHT_UNDER: string = '#C7FAFAFC';

/**
 * [EN] The dark capsule with `drawsPagesUnderTabBar` true: the same #C21C1C1E as the default mode. Why unchanged: the same measurement gives a transmittance of 9 % in
 *      dark mode (black row 32, white row 55), already the 11 % of the iOS dark reference, and a clearer dark capsule would put the #808080 title (1.97:1 over white
 *      content at the default alpha) further out of reach over bright content.
 * [CN] 开启 `drawsPagesUnderTabBar` 时的深色胶囊：与默认模式相同的 #C21C1C1E。保持不变的理由：同一测量得到深色模式的透过率为 9 %（黑行 32，白行 55），已接近 iOS
 *      深色参考的 11 %；更清透的深色胶囊会让 #808080 标题在亮色内容上（默认 alpha 下为 1.97:1）更难阅读。
 */
export const CYL_GLASS_TINT_DARK_UNDER: string = '#C21C1C1E';
