/**
 * [EN] The travelling lens (iOS reference, docs/WeChat-Mini-Program.md): a tap that selects a neighbouring tab
 *      moves the lens from the previous tab to the new one. The new tab's lens starts at the previous tab's place
 *      (this offset, px) and settles on its own place in CYL_LENS_TRAVEL_MS, stretched at the peak as the reference:
 *      horizontal 1.08-1.13, vertical 0.83-0.89 (cyl-glass-lens/index.wxss). Measured slots only; the plus button keeps its own lens.
 * [CN] 移动的透镜（iOS 参考，见 docs/WeChat-Mini-Program.md）：点击选中相邻 Tab 时，透镜从上一个 Tab 移到新 Tab。新 Tab
 *      的透镜从上一个 Tab 的位置开始（本偏移量，px），并在 CYL_LENS_TRAVEL_MS 内滑到自己的位置，峰值处按参考变形：水平
 *      1.08–1.13，垂直 0.83–0.89（cyl-glass-lens/index.wxss）。只使用实测的槽位；PlusButton 保留自己的透镜。
 */

/** [EN] Duration of the travel, ms (iOS: about 0.77 s). [CN] 移动时长，毫秒（iOS 约 0.77 s）。 */
const CYL_LENS_TRAVEL_MS = 770;

/** [EN] The stretch at the peak of the travel (the middle of the reference ranges). [CN] 移动峰值处的形变（参考范围的中间值）。 */
const CYL_LENS_TRAVEL_STRETCH = Object.freeze({ x: 1.1, y: 0.86 });

/**
 * [EN] The px offset of a lens that moves from slot `fromIndex` to slot `toIndex`: the previous slot's left minus the new one's,
 *      rounded to 0.01 px. 0 when a slot is not measured or both are the same.
 * [CN] 透镜从槽位 `fromIndex` 移到 `toIndex` 的 px 偏移：上一个槽位的左边缘减去新槽位的左边缘，取到 0.01 px。
 *      槽位未测量或两者相同时为 0。
 */
function cylLensTravelOffset(lefts, fromIndex, toIndex) {
  if (!Array.isArray(lefts) || fromIndex === toIndex) {
    return 0;
  }
  const from = lefts[fromIndex];
  const to = lefts[toIndex];
  if (!Number.isFinite(from) || !Number.isFinite(to)) {
    return 0;
  }
  return Math.round((from - to) * 100) / 100;
}

/** [EN] Extra time per slot beyond the first, ms (iOS: 0.77 s for one slot, 1.5 s for three, so 0.365 s each more). [CN] 第一个槽位之后每多一个槽位的时长，毫秒（iOS：一个槽位 0.77 s，三个槽位 1.5 s，因此每多一个 0.365 s）。 */
const CYL_LENS_TRAVEL_MS_PER_SLOT = 365;

/**
 * [EN] The duration (ms) of a travel over `hops` slots: CYL_LENS_TRAVEL_MS for a neighbour, longer for further tabs. The iOS reference
 *      gives one and three slots; two are interpolated. At least one slot.
 * [CN] 跨越 `hops` 个槽位的移动时长（毫秒）：相邻 Tab 为 CYL_LENS_TRAVEL_MS，更远的 Tab 更长。iOS 参考给出一个与三个槽位；
 *      两个槽位为插值。至少一个槽位。
 */
function cylLensTravelDuration(hops) {
  const extra = Math.max(1, Math.round(Number(hops) || 1)) - 1;
  return CYL_LENS_TRAVEL_MS + extra * CYL_LENS_TRAVEL_MS_PER_SLOT;
}

module.exports = { cylLensTravelOffset, cylLensTravelDuration, CYL_LENS_TRAVEL_MS, CYL_LENS_TRAVEL_STRETCH };
