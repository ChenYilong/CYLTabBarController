// [EN] Behavior of the HarmonyOS controller's own methods, run in Node (cyl-run-member.mjs); ArkUI itself is covered by the device cases.
// [CN] 在 Node 中运行鸿蒙控制器自身的方法（cyl-run-member.mjs）验证行为；ArkUI 部分由设备用例覆盖。
import './cyl-ts-import.mjs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylController, cylEtsFunctions } from './cyl-run-member.mjs';

const symmetry = await import('../src/main/ets/CYLPlusSymmetry.ts');
const { cylTabSlotWidths } = cylEtsFunctions('CYLTabSlotWidths.ets', ['cylTabSlotWidths']);
const cases = JSON.parse(readFileSync(new URL('../../../../docs/PlusButton-Symmetry-Cases.json', import.meta.url), 'utf8'));
const tokens = { BAR_SIDE_MARGIN: 21 };
const globals = {
  ...symmetry, cylTabSlotWidths, CYLSlot: class { constructor(tabIndex, key) { this.tabIndex = tabIndex; this.key = key; } },
  CYLTabBarStyleType: { Default: 0, FlatDesign: 1, LiquidGlass: 2 }, CYLLiquidGlassTokens: tokens,
  CYLLocalizedString: (text) => text, CYLPlusButtonPageIndex: -1,
};
const range = (n) => Array.from({ length: n }, (_, i) => i);
const BAR = ['private cylBar()', 'cylSlots()', 'private cylKeepsItemsSymmetric()'];

test('each harmonyos row of the case table: the controller builds the bar of its own C', () => {
  const rows = cases.styles.filter((style) => style.platform === 'harmonyos');
  assert.ok(rows.length > 0);
  for (const row of rows) {
    // [EN] HarmonyOS has no capacity: C is null for every style. [CN] 鸿蒙没有容量限制：各样式的 C 均为 null。
    const expected = cases.expected.filter((entry) => entry.capacity === row.capacity);
    assert.equal(expected.length, cases.inputs.n.length, row.id);
    for (const entry of expected) {
      const bar = cylController(BAR, { plusButton: { index: 0 }, cylOrderNow: () => range(entry.n) }, globals);
      const slots = bar.cylSlots().map((slot) => slot.tabIndex);
      const plus = symmetry.CYL_PLUS_SLOT;
      assert.equal(slots.indexOf(plus), entry.plusIndex, `n=${entry.n}`);
      assert.deepStrictEqual(slots.filter((slot) => slot >= 0), entry.visible, `n=${entry.n}`);
      assert.equal(slots.includes(symmetry.CYL_MORE_SLOT), entry.more.length > 0, `n=${entry.n}`);
    }
  }
});

test('the PlusButton is in the middle of the row also with a long title on one side', () => {
  for (const n of [3, 4, 5, 6, 7]) {
    for (const long of [0, n - 1]) {
      const bar = cylController([...BAR, 'private cylSlotWidths()', 'private cylSlotLeftAt('], {
        plusButton: {}, imageSize: 26, cylOrderNow: () => range(n), cylRowWidth: () => 360,
        cylTabTitleWidth: (index) => (index === long ? 140 : 30), cylTitlesWidth: () => 30,
        cylHidesIcon: () => false, cylIconHeight: () => 26,
      }, globals);
      const at = bar.cylSlots().findIndex((slot) => slot.tabIndex === symmetry.CYL_PLUS_SLOT);
      const centre = bar.cylSlotLeftAt(at) + bar.cylSlotWidths()[at] / 2;
      assert.ok(Math.abs(centre - 180) <= 1, `n=${n} long=${long}: ${centre}`);
    }
  }
});

// [EN] Every way of selecting is a failure here. [CN] 任何选中途径在此都算失败。
const noSelection = () => {
  const made = [];
  const spy = (name) => () => made.push(name);
  return {
    made,
    fields: {
      selectedIndex: 1, cylSelect: spy('cylSelect'), cylTap: spy('cylTap'), cylDoSelect: spy('cylDoSelect'),
      cylSelectRow: spy('cylSelectRow'), didSelect: spy('didSelect'), shouldSelect: spy('shouldSelect'),
    },
  };
};

test('a tap on More opens the sheet and selects nothing', () => {
  const { made, fields } = noSelection();
  const bar = cylController(['private cylMoreTapped()', 'private cylOpenSheet()'], {
    ...fields, cylMoreLongPressed: false, cylSheetShown: false, cylCard: undefined, cylSheetBusy: false, cylKeyboardShown: false,
    cylGlassMinimized: () => false, cylFolds: () => true, cylReorderable: () => true, cylShownIdentifiers: () => ['a', 'b'],
  }, globals);
  bar.cylMoreTapped();
  assert.equal(bar.cylSheetShown, true);
  assert.equal(bar.selectedIndex, 1);
  assert.deepStrictEqual(made, []);
});

function chosenBeforeALogin(change) {
  const selected = [];
  let finish;
  const items = ['a', 'b', 'c', 'd'].map((identifier) => ({ identifier, enabled: true }));
  const bar = cylController(['private cylSelectRow('], {
    tabBarItemsAttributes: items, selectedIndex: 0, loggedIn: false, loginRequiredTabBarItemIdentifiers: ['d'],
    cylAppIdentifiers() { return this.tabBarItemsAttributes.map((item) => item.identifier); },
    cylIdentifier(index) { return this.tabBarItemsAttributes[index].identifier; },
    presentLogin: (index, identifier, completion) => { finish = completion; },
    cylTakeParentUpdate: () => {}, cylDoSelect: (index, identifier) => selected.push([index, identifier]),
  }, globals);
  bar.cylSelectRow(3, 'd');
  assert.deepStrictEqual(selected, []);
  change(bar);
  finish(true);
  return selected;
}

test('a row chosen before a login is selected where it is then, not when it is disabled or gone by then', () => {
  assert.deepStrictEqual(chosenBeforeALogin(() => {}), [[3, 'd']]);
  assert.deepStrictEqual(chosenBeforeALogin((bar) => { bar.tabBarItemsAttributes.splice(1, 1); }), [[2, 'd']]);
  assert.deepStrictEqual(chosenBeforeALogin((bar) => { bar.tabBarItemsAttributes[3].enabled = false; }), []);
  assert.deepStrictEqual(chosenBeforeALogin((bar) => { bar.tabBarItemsAttributes.pop(); }), []);
});

test('the card closes when a scroll hides the bar, when tabBarHidden changes and when the keyboard comes up', () => {
  const closes = [];
  const card = () => ({ cylCloseCard: () => closes.push('card') });
  const scroll = cylController(['private cylSetScrollHidden('], {
    ...card(), tabBarStyleType: 1, scrollHidden: false, cylSetGlassCollapsed: () => {},
  }, globals);
  scroll.cylSetScrollHidden(true);
  assert.deepStrictEqual([closes.length, scroll.scrollHidden], [1, true]);
  scroll.cylSetScrollHidden(false);
  assert.equal(closes.length, 1);
  const hidden = cylController(['cylOnTabBarHiddenChange()'], {
    ...card(), tabBarHidden: true, cylReportBottomOverlayInset: () => {}, cylRestoreFromScroll: () => {},
  }, globals);
  hidden.cylOnTabBarHiddenChange();
  assert.equal(closes.length, 2);
  const keyboard = cylController(['private cylKeyboardListener'], {
    ...card(), cylKeyboardShown: false, scrollHidden: false, cylHideSheet: () => closes.push('sheet'), cylReadKeyboardMovesPage: () => false,
  }, { ...globals, CYLKeyboardAnimationDuration: 0, clearTimeout: () => {}, setTimeout: () => 0 });
  keyboard.cylKeyboardListener(300);
  assert.deepStrictEqual(closes.slice(2), ['card', 'sheet']);
});

test('a reload of the tabs closes the card and drops the sheet; the same tabs close nothing', () => {
  const done = [];
  let signature = 'one';
  const bar = cylController(['cylOnTabsChanged()'], {
    cylAddMissingBadges: () => {}, cylLoadGIFImages: () => {}, cylSignatureOfTabs: () => signature, cylTitlesWithoutIdentifier: () => '',
    cylUnnamedTitles: '', cylTabsSignature: 'one', cylCard: undefined, cylCloseCard: () => done.push('card'),
    cylDropSheet: () => done.push('sheet'), cylLoadOrder: () => done.push('order'),
  }, globals);
  bar.cylOnTabsChanged();
  assert.deepStrictEqual(done, []);
  signature = 'two';
  bar.cylOnTabsChanged();
  assert.deepStrictEqual(done, ['card', 'sheet', 'order']);
});

test('a closing card is removed after its fade, once', () => {
  let remove;
  let starts = 0;
  const bar = cylController(['cylCloseCard()'], {
    cylCard: {}, cylCardClosing: false, cylCloser: { close: (task) => { starts++; remove = task; return true; } },
  }, { ...globals, CYL_CARD_IN_OWN_LAYER: true });
  bar.cylCloseCard();
  bar.cylCloseCard();
  assert.equal(starts, 1);
  remove();
  assert.equal(bar.cylCard, undefined);
});

// [EN] The first-frame loader with a source that fails where asked. [CN] 在指定步骤失败的首帧加载器。
async function loadStill(failing) {
  const released = [];
  const source = {
    createPixelMap: async () => {
      if (failing === 'decode') { throw new Error('corrupt'); }
      return { release: () => released.push('pixelMap') };
    },
    release: async () => {
      released.push('source');
      if (failing === 'release') { throw new Error('release'); }
    },
  };
  const bar = cylController(['private async cylLoadGIFStill('], {
    cylGIFStills: new Map(), cylGIFFailed: new Set(), cylGIFStillLoading: new Set(), cylGIFRevision: 0,
  }, {
    ...globals, image: { createImageSource: () => source }, getContext: () => undefined,
    cylReadImageBytes: async () => new Uint8Array(4), console: { warn: () => {} },
  });
  await bar.cylLoadGIFStill('a.gif');
  return { released, bar };
}

async function loadFrames(failing) {
  const released = [];
  const frame = (name) => ({ release: async () => { released.push(name); } });
  const source = {
    createPixelMapList: async () => {
      if (failing === 'decode') { throw new Error('decode'); }
      return [frame('frame0'), frame('frame1')];
    },
    getDelayTimeList: async () => [100, 100],
    release: async () => {
      released.push('source');
      if (failing === 'release') { throw new Error('release'); }
    },
  };
  const bar = cylController(['private async cylLoadGIFImage('], {
    cylGIFFrames: new Map(), cylGIFLoading: new Set(), cylGIFRevision: 0,
  }, {
    image: { createImageSource: () => source }, getContext: () => undefined, cylGIFDuration: () => 200,
    CYLGIFImageFrames: class { constructor(frames) { this.frames = frames; } },
    cylReadImageBytes: async () => new Uint8Array(4), console: { warn: () => {} },
  });
  await bar.cylLoadGIFImage('a.gif');
  return { released, bar };
}

test('the frame loader keeps no PixelMap when releasing the source fails', async () => {
  const good = await loadFrames('');
  assert.deepStrictEqual(good.released, ['source']);
  assert.equal(good.bar.cylGIFFrames.size, 1);
  const decode = await loadFrames('decode');
  assert.deepStrictEqual(decode.released, ['source']);
  const release = await loadFrames('release');
  assert.deepStrictEqual(release.released, ['source', 'frame0', 'frame1']);
  assert.equal(release.bar.cylGIFFrames.size, 0);
  assert.equal(release.bar.cylGIFLoading.size, 0);
});

test('the first-frame loader releases its source and keeps no PixelMap when it fails', async () => {
  const good = await loadStill('');
  assert.deepStrictEqual(good.released, ['source']);
  assert.equal(good.bar.cylGIFStills.size, 1);
  const decode = await loadStill('decode');
  assert.deepStrictEqual(decode.released, ['source']);
  assert.ok(decode.bar.cylGIFFailed.has('a.gif'));
  const release = await loadStill('release');
  assert.deepStrictEqual(release.released, ['source', 'pixelMap']);
  assert.equal(release.bar.cylGIFStills.size, 0);
});
