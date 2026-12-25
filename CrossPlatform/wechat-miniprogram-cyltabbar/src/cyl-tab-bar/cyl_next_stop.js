/**
 * [EN] The next stop of a swipe or a step between tabs (rules P1 to P5 of docs/Tab-Bar-Scroll.md): the first key after `from` in `order` (the
 *      order the bar shows, the folded tabs after the last visible one, no "More") in the direction of `step` that `isStop` accepts; null when
 *      there is none (the ends do not wrap) or `from` is not in the order.
 * [CN] 滑动或相邻切换的下一站（docs/Tab-Bar-Scroll.md 规则 P1 至 P5）：在 `order`（TabBar 显示的顺序，折叠的 Tab 排在最后一个可见 Tab 之后，不含「More」）
 *      中从 `from` 沿 `step` 方向找到的第一个被 `isStop` 接受的 key；没有时（两端不循环）或 `from` 不在顺序中时为 null。
 */
function cylNextStop(order, from, step, isStop) {
  const direction = step > 0 ? 1 : -1;
  for (let index = order.indexOf(from) + direction; order.includes(from) && index >= 0 && index < order.length; index += direction) {
    if (isStop(order[index])) {
      return order[index];
    }
  }
  return null;
}

module.exports = { cylNextStop };
