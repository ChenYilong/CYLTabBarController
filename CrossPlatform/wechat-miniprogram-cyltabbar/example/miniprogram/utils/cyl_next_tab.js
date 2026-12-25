/**
 * [EN] The Home demo's "Index without the PlusButton" row (Item 28) on a bar with a "More": the tabs in the app's order are the shown
 *      slots (the plus button and "More" are no tab) followed by the tabs folded into "More", so the next tab goes on into the folded
 *      tabs and never lands on the "More" slot. The row shows the bar's own `selectedIndex` (the position in the tab order, the plus
 *      button counted) and the title of the selected tab, also a folded one.
 * [CN] 首页演示的「不含 PlusButton 的序号」行（第 28 项）在带「More」的 TabBar 上：按 App 顺序的 Tab 是显示的槽位（PlusButton 与「More」
 *      不是 Tab），后面接折叠进「More」的 Tab，因此下一个 Tab 会继续进入折叠的 Tab，而不会落在「More」槽位上。该行显示 TabBar 自己的
 *      `selectedIndex`（Tab 顺序中的位置，PlusButton 计入）以及被选中 Tab 的标题，折叠的 Tab 也适用。
 */

/** [EN] A slot's title, '-' without one. [CN] 槽位的标题，没有时为 '-'。 */
function cylSlotText(slot) {
  return (slot.item ? slot.item.title : slot.title) || '-'
}

/** [EN] The tabs in the app's order: {key, selected, title}. [CN] 按 App 顺序的 Tab：{key, selected, title}。 */
function cylTabsInOrder(slots) {
  const more = slots.find((slot) => slot.isMore)
  const shown = slots.filter((slot) => !slot.isPlusButton && !slot.isMore)
    .map((slot) => ({ key: slot.key, selected: Boolean(slot.selected), title: cylSlotText(slot) }))
  const folded = more ? more.rows.map((row) => ({ key: row.key, selected: Boolean(row.checked), title: row.title || '-' })) : []
  return shown.concat(folded)
}

/** [EN] The key of the tab after the selected one, wrapping to the first; the first when none is selected. [CN] 选中 Tab 之后的 Tab 的 key，到末尾回到第一个；没有选中时取第一个。 */
function cylNextTabKey(slots) {
  const tabs = cylTabsInOrder(slots)
  const current = tabs.findIndex((tab) => tab.selected)
  return tabs[current < 0 ? 0 : (current + 1) % tabs.length].key
}

/**
 * [EN] The values of the row: the bar's `selectedIndex` (a negative number: '-'), the index among the tabs without the plus button, and the
 *      title of the selected tab, or of the plus button while its page is selected.
 * [CN] 该行的取值：TabBar 的 `selectedIndex`（负数时为 '-'）、不含 PlusButton 的 Tab 序号，以及选中 Tab 的标题（选中 PlusButton 页面时为其标题）。
 */
function cylDemoSelection(slots, selectedIndex) {
  const tabs = cylTabsInOrder(slots)
  const current = tabs.findIndex((tab) => tab.selected)
  const plus = slots.find((slot) => slot.isPlusButton && slot.selected)
  let plusTitle = '-'
  if (plus) {
    plusTitle = cylSlotText(plus)
  }
  return {
    selectedIndex: selectedIndex < 0 ? '-' : selectedIndex,
    indexWithoutPlus: current < 0 ? '-' : current,
    title: current >= 0 ? tabs[current].title : plusTitle,
  }
}

module.exports = { cylNextTabKey, cylDemoSelection, cylTabsInOrder }
