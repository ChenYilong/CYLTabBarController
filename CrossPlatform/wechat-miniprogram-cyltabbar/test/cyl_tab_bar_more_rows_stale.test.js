/**
 * [EN] The card of "More" lists the folded tabs: when their content changes under it (a renamed or replaced folded tab) the rows are stale, like the rows of
 *      a long press card, and the card closes (docs/Tab-Card.md: a reload of the tabs closes it). A badge is no reload (it only changes a dot), and the same
 *      configuration handed in again as a copy changes nothing. A More card still being measured is dropped too. Run: `npm test`.
 * [CN] 「More」的卡片列出折叠的 Tab：其内容在卡片之下发生变化（折叠的 Tab 被改名或替换）时，行已过期，与长按卡片的行一样，卡片随之关闭（docs/Tab-Card.md：重新加载 Tab 会关闭它）。
 *      角标不算重新加载（只改变圆点），以副本再次传入同一配置不改变任何东西。仍在测量的 More 卡片同样被丢弃。运行：`npm test`。
 */
const test = require('node:test')
const assert = require('node:assert/strict')

const { cylLoad, cylMount, configuration, tabs, tap, moreKey } = require('./helpers/cyl_bar_harness')

const config = (extra) => ({ ...configuration(5, {}), CYLTabBarControllerTabBarItemsAttributes: tabs(5, extra) })
const mount = () => { const b = cylMount(cylLoad(), config(), undefined, { defer: true }); return b }
const openMore = (b) => { tap(b, moreKey(b)); b.flushQueries() }

test('renaming a folded tab closes the open More card', () => {
  const b = mount()
  openMore(b)
  assert.equal(b.data.cylMoreOpen, true)
  b.setData({ configuration: config((i) => (i === 4 ? { CYLTabBarItemTitle: 'Renamed' } : {})) })
  assert.equal(b.data.cylMoreOpen, false)
})

test('changing the identifier of a folded tab closes it as well', () => {
  const b = mount()
  openMore(b)
  b.setData({ configuration: config((i) => (i === 4 ? { CYLTabBarItemIdentifier: 'other' } : {})) })
  assert.equal(b.data.cylMoreOpen, false)
})

test('a badge, a copy of the same configuration, and a shown tab\'s title leave the card open', () => {
  const b = mount()
  openMore(b)
  b.cylShowBadgeValue('t4', '3')
  assert.equal(b.data.cylMoreOpen, true, 'a badge is no reload')
  b.setData({ configuration: JSON.parse(JSON.stringify(config())) })
  assert.equal(b.data.cylMoreOpen, true, 'a copy')
  b.setData({ configuration: config((i) => (i === 0 ? { CYLTabBarItemTitle: 'Home renamed' } : {})) })
  assert.equal(b.data.cylMoreOpen, true, 'a shown tab is not a row of the card')
})

test('a More card being measured is dropped when a folded tab changes meanwhile', () => {
  const b = mount()
  tap(b, moreKey(b))
  b.setData({ configuration: config((i) => (i === 4 ? { CYLTabBarItemTitle: 'Renamed' } : {})) })
  b.flushQueries()
  assert.equal(b.data.cylMoreOpen, false)
})
