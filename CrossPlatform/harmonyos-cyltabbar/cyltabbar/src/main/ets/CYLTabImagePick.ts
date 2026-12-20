/**
 * [EN] The static image a tab shows: on a light bar the image of its state; on a dark bar the dark image of its state when it has one (per state, as iOS
 *      `cylImage(withImageInfo:darkImageInfo:)` and Android night mode do), else the light image of that state. A tab without a selected image shows its
 *      (dark) image when selected. Internal to the library (not exported from Index.ets).
 * [CN] Tab 显示的静态图片：浅色 TabBar 上取该状态的图片；深色 TabBar 上，该状态有深色图则取它（按状态，与 iOS `cylImage(withImageInfo:darkImageInfo:)`、
 *      Android 夜间模式相同），否则取该状态的浅色图。没有选中图的 Tab 在选中时显示其（深色的）图片。库内部使用（不从 Index.ets 导出）。
 */
export function cylPickTabImage<T>(dark: boolean, selected: boolean, image: T | undefined, selectedImage: T | undefined,
  darkImage: T | undefined, darkSelectedImage: T | undefined): T | undefined {
  // [EN] An empty name is unset, as iOS and Android treat it; no other name is special. [CN] 空名称视为未设置（与 iOS、Android 一致）；其他名称没有特殊处理。
  const hasDark: boolean = darkImage !== undefined && darkImage !== '';
  const hasDarkSelected: boolean = darkSelectedImage !== undefined && darkSelectedImage !== '';
  const normal: T | undefined = dark && hasDark ? darkImage : image;
  if (!selected) {
    return normal;
  }
  const selectedLight: T | undefined = selectedImage !== undefined ? selectedImage : normal;
  return dark && hasDarkSelected ? darkSelectedImage : selectedLight;
}
