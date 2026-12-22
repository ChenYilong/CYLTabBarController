/**
 * [EN] The default tint colour of the Liquid Glass capsule and ball (`CYLLiquidGlassCapsuleModifier` paints `barTintColor ?? <default>`), chosen from the
 *      look of the bar. Returns `undefined` for "keep the modifier's own default": the default mode (`drawsPagesUnder` false) always, light and dark, and an
 *      app that set `barTintColor` (`hasAppTint`) in every case, so neither changes by a single value. Only with `drawsPagesUnderTabBar` true and no
 *      app tint is the glass clearer, so the pages that run under the bar show through it: the light capsule is #FAFAFC at 70 % instead of 86 % (#DBFAFAFC),
 *      the dark one is unchanged (see the values' reasons at `CYL_GLASS_TINT_LIGHT_UNDER`). Pure logic, unit tested with Node (test/CYLLiquidGlassTint.test.mjs);
 *      internal, not exported from Index.ets.
 * [CN] 液态玻璃胶囊与球的默认着色（`CYLLiquidGlassCapsuleModifier` 绘制 `barTintColor ?? <默认值>`），按 TabBar 的观感选取。返回 `undefined` 表示「沿用
 *      修饰器自己的默认值」：默认模式（`drawsPagesUnder` 为 false）无论浅色还是深色都如此，App 设置了 `barTintColor`（`hasAppTint`）时也一律如此，因此二者的
 *      数值都不变。只有开启 `drawsPagesUnderTabBar` 且 App 没有设置着色时，玻璃才更清透，让延伸到 TabBar 下方的页面透出来：浅色胶囊为 70 % 的 #FAFAFC，而不是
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
 * [EN] The light capsule with `drawsPagesUnderTabBar` true: #FAFAFC at alpha 0xB3 (70 %).
 * [CN] 开启 `drawsPagesUnderTabBar` 时的浅色胶囊：#FAFAFC，alpha 0xB3（70 %）。
 */
export const CYL_GLASS_TINT_LIGHT_UNDER: string = '#B3FAFAFC';

/**
 * [EN] The dark capsule with `drawsPagesUnderTabBar` true: the same #C21C1C1E as the default mode.
 * [CN] 开启 `drawsPagesUnderTabBar` 时的深色胶囊：与默认模式相同的 #C21C1C1E。
 */
export const CYL_GLASS_TINT_DARK_UNDER: string = '#C21C1C1E';
