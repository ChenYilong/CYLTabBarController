/**
 * [EN] The library default tab colors, one pair per bar style and color mode (Android `defaultTintColors`): Classic and FlatDesign use systemBlue / systemGray in both
 *      modes; Liquid Glass uses its blue per mode and the label color (light on dark glass, dark on light glass). An explicit `tintColor` / `unselectedColor` always wins;
 *      the pair applies only while the app sets none. Internal to the library (not exported from Index.ets).
 * [CN] 库的默认 Tab 颜色，按 TabBar 样式与颜色模式给出一对（对应 Android `defaultTintColors`）：经典与扁平样式在两种模式下均为 systemBlue / systemGray；
 *      液态玻璃按模式取蓝色，未选中取文字色（深色玻璃上为浅色，浅色玻璃上为深色）。明确设置的 `tintColor` / `unselectedColor` 始终优先；仅在 App 未设置时使用这一对。
 *      库内部使用（不从 Index.ets 导出）。
 */
export interface CYLDefaultTintPair {
  selected: string;
  unselected: string;
}

/** [EN] The default pair of a style (CYLTabBarStyleType value) in a mode. [CN] 某样式（CYLTabBarStyleType 的值）在某模式下的默认颜色对。 */
export function cylDefaultTintColors(style: number, dark: boolean): CYLDefaultTintPair {
  if (style === 3) {
    const glass: CYLDefaultTintPair = dark
      ? { selected: '#0091FF', unselected: '#EBEBF5' }
      : { selected: '#0088FF', unselected: '#1C1C1E' };
    return glass;
  }
  const classic: CYLDefaultTintPair = { selected: '#007AFF', unselected: '#8E8E93' };
  return classic;
}
