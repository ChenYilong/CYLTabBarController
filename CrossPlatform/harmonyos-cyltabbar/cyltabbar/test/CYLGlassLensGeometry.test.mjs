// [EN] Unit tests of CYLGlassLensGeometry: the Liquid Glass lens sits on the selected slot, and a finger selects the slot under it, in a row
//      that runs left to right and in one that runs right to left (slots 0..n-1 are in logical order, slot 0 leading). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLGlassLensGeometry 的单元测试：在从左到右与从右到左的行中，液态玻璃镜片都位于选中槽位，手指选中其下的槽位（槽位 0..n-1 按逻辑顺序，
//      槽位 0 为起始槽位）。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import './cyl-ts-import.mjs';

const { cylMirrorSpan, cylGlassSlotBox, cylGlassFingerSlot, cylSlotsTotal, cylGlassSlotAt, cylIsRtlRow } = await import('../src/main/ets/CYLGlassLensGeometry.ts');

// [EN] Compares numbers with a delta: fractional widths add up with rounding errors of about 1e-14. [CN] 用误差范围比较数字：小数宽度相加有约 1e-14 的舍入误差。
const near = (actual, expected, message = '') => assert.ok(Math.abs(actual - expected) < 1e-9, `${message} ${actual} is not ${expected}`);

// [EN] 3 slots (two tabs and a plus slot in the middle), 5 slots (four tabs and a plus slot in the middle), 8 slots (uneven: a long title
//      widened one slot, the plus slot keeps its equal share).
// [CN] 3 个槽位（两个 Tab，加号槽位居中）、5 个槽位（四个 Tab，加号槽位居中）、8 个槽位（不等宽：长标题加宽了一个槽位，加号槽位保持等分宽度）。
const rows = [
  { name: '3 slots, plus in the middle', widths: [100, 100, 100], plus: 1 },
  { name: '5 slots, plus in the middle', widths: [70, 70, 70, 70, 70], plus: 2 },
  { name: '8 slots, uneven, plus in the middle', widths: [44, 60, 44, 50, 50, 44, 44, 44], plus: 4 },
  { name: '4 slots, plus first', widths: [60, 80, 80, 80], plus: 0 },
  { name: '4 slots, plus last', widths: [80, 80, 80, 60], plus: 3 },
  { name: '1 slot', widths: [250], plus: 0 },
  { name: '8 slots, fractional widths', widths: [43.3, 61.7, 44.1, 50.9, 50.9, 44.1, 44.1, 44.1], plus: 4 },
];

for (const { name, widths, plus } of rows) {
  const total = cylSlotsTotal(widths);
  const leading = (p) => widths.slice(0, p).reduce((a, b) => a + b, 0);

  test(`${name}: left to right keeps the slots where they were`, () => {
    widths.forEach((width, p) => {
      assert.deepEqual(cylGlassSlotBox(widths, p, false), { left: leading(p), width });
    });
  });

  test(`${name}: right to left, the lens box is the slot box mirrored in the row`, () => {
    widths.forEach((width, p) => {
      const box = cylGlassSlotBox(widths, p, true);
      assert.equal(box.width, width, `slot ${p} keeps its width`);
      near(box.left, total - leading(p) - width, `slot ${p} sits ${leading(p)} from the right edge`);
    });
    // [EN] The first slot is at the far right, the last at the far left, and none overlaps another.
    // [CN] 第一个槽位在最右，最后一个在最左，且互不重叠。
    near(cylGlassSlotBox(widths, 0, true).left + widths[0], total);
    near(cylGlassSlotBox(widths, widths.length - 1, true).left, 0);
    for (let p = 0; p + 1 < widths.length; p++) {
      near(cylGlassSlotBox(widths, p + 1, true).left + widths[p + 1], cylGlassSlotBox(widths, p, true).left);
    }
  });

  test(`${name}: right to left, the plus slot in the middle stays in the middle`, () => {
    // [EN] The plus slot's box is the mirror of its left to right box: a plus slot in the middle of an odd row does not move.
    // [CN] 加号槽位的方框是其从左到右方框的镜像：奇数槽位行中间的加号槽位不动。
    const ltr = cylGlassSlotBox(widths, plus, false);
    const rtl = cylGlassSlotBox(widths, plus, true);
    near(rtl.left, total - ltr.left - ltr.width);
    if (widths.length % 2 === 1 && plus === (widths.length - 1) / 2 && new Set(widths).size === 1) {
      near(rtl.left, ltr.left);
    }
  });

  test(`${name}: mirroring twice gives the start back`, () => {
    widths.forEach((width, p) => {
      const physical = cylMirrorSpan(leading(p), width, total, true);
      near(cylMirrorSpan(physical, width, total, true), leading(p));
    });
  });

  test(`${name}: a finger at the center of a slot's box selects that slot, in both directions`, () => {
    for (const rtl of [false, true]) {
      for (const padLeft of [0, 8]) {
        widths.forEach((width, p) => {
          const box = cylGlassSlotBox(widths, p, rtl);
          const finger = padLeft + box.left + width / 2;
          assert.ok(Math.abs(cylGlassFingerSlot(widths, finger, padLeft, rtl) - p) < 1e-9,
            `slot ${p}, rtl ${rtl}, padLeft ${padLeft}: finger ${finger}`);
        });
      }
    }
  });

  test(`${name}: right to left, a drag from the first slot to the last moves the lens from the far right to the far left`, () => {
    const start = cylGlassFingerSlot(widths, total - 1, 0, true);
    const end = cylGlassFingerSlot(widths, 1, 0, true);
    assert.ok(start < 0.5, `starts on slot 0, got ${start}`);
    assert.ok(end > widths.length - 1.5, `ends on the last slot, got ${end}`);
    // [EN] Between two slot centers the lens box moves continuously with the finger.
    // [CN] 在两个槽位中心之间，镜片方框随手指连续移动。
    let previous = Infinity;
    for (let x = total - 1; x >= 1; x -= 1) {
      const box = cylGlassSlotBox(widths, cylGlassFingerSlot(widths, x, 0, true), true);
      assert.ok(box.left <= previous + 1e-9, `the lens never jumps back (x ${x})`);
      previous = box.left;
    }
  });
}

// [EN] The minimized ball: the selected slot slides to the center of the row, from where the row draws it.
// [CN] 缩小的球：选中槽位从行绘制它的位置滑到行中心。
const { cylGlassBallShift } = await import('../src/main/ets/CYLGlassLensGeometry.ts');

for (const { name, widths } of rows) {
  const total = cylSlotsTotal(widths);

  test(`${name}: the ball's slot ends at the center of the row, in both directions`, () => {
    for (const rtl of [false, true]) {
      widths.forEach((width, p) => {
        const box = cylGlassSlotBox(widths, p, rtl);
        const center = box.left + width / 2 + cylGlassBallShift(widths, p, rtl);
        assert.ok(Math.abs(center - total / 2) < 1e-9, `slot ${p}, rtl ${rtl}: ends at ${center}, the row's center is ${total / 2}`);
      });
    }
  });

  test(`${name}: left to right, the shift is the old formula; right to left it is its sign flip`, () => {
    widths.forEach((width, p) => {
      const old = total / 2 - widths.slice(0, p).reduce((a, b) => a + b, 0) - width / 2;
      near(cylGlassBallShift(widths, p, false), old);
      assert.ok(Math.abs(cylGlassBallShift(widths, p, true) + old) < 1e-9, `slot ${p}`); // [EN] not equal(): -0 vs 0 in the middle slot. [CN] 不用 equal()：中间槽位为 -0 与 0。
    });
  });
}

for (const { name, widths } of rows) {
  const total = cylSlotsTotal(widths);

  // [EN] A drag past either end, or exactly on a slot center: the lens position stays a real slot position (never negative, never past the
  //      last slot, and continuous), which also keeps the lens visible (a negative position hides it).
  // [CN] 拖过任一端，或恰好在槽位中心：镜片位置始终是有效的槽位位置（不为负、不超过最后一个槽位、连续），这也使镜片保持可见（负位置会隐藏镜片）。
  test(`${name}: a finger far past either end keeps the lens position inside the row, in both directions`, () => {
    for (const rtl of [false, true]) {
      for (let x = -120; x <= total + 120; x += 0.5) {
        const position = cylGlassFingerSlot(widths, x, 0, rtl);
        assert.ok(position >= 0 && position <= widths.length - 1, `rtl ${rtl}, x ${x}: position ${position}`);
      }
      const physicalLeftEnd = cylGlassFingerSlot(widths, -80, 0, rtl);
      const physicalRightEnd = cylGlassFingerSlot(widths, total + 80, 0, rtl);
      near(physicalLeftEnd, rtl ? widths.length - 1 : 0, `rtl ${rtl}, far left`);
      near(physicalRightEnd, rtl ? 0 : widths.length - 1, `rtl ${rtl}, far right`);
    }
  });

  test(`${name}: exactly at a slot center the position is that slot, and it is continuous across the center`, () => {
    let center = widths[0] / 2;
    for (let p = 0; p < widths.length; p++) {
      near(cylGlassSlotAt(widths, center), p, `center of slot ${p}`);
      assert.ok(Math.abs(cylGlassSlotAt(widths, center - 1e-7) - p) < 1e-5, `just before the center of slot ${p}`);
      assert.ok(Math.abs(cylGlassSlotAt(widths, center + 1e-7) - p) < 1e-5, `just after the center of slot ${p}`);
      if (p + 1 < widths.length) {
        center += (widths[p] + widths[p + 1]) / 2;
      }
    }
  });
}

// [EN] The row's direction from where its first and last slots were laid out.
// [CN] 由第一个与最后一个槽位的布局结果得到行的方向。
test('the direction of a row comes from its first and last slot', () => {
  assert.equal(cylIsRtlRow(10, 60, 250, 60), false, 'first slot at the left: left to right');
  assert.equal(cylIsRtlRow(250, 60, 10, 60), true, 'first slot at the right: right to left');
  assert.equal(cylIsRtlRow(100, 60, 100, 60), undefined, 'the same place: cannot be told');
  assert.equal(cylIsRtlRow(250, 0, 10, 60), undefined, 'not laid out (no width)');
  assert.equal(cylIsRtlRow(250, 60, 10, 0), undefined, 'not laid out (no width)');
  assert.equal(cylIsRtlRow(250, NaN, 10, 60), undefined, 'no number');
  // [EN] The plus button as the first or the last slot is wider or narrower than a tab: centers are compared, not left edges.
  // [CN] 加号按钮作为第一个或最后一个槽位时，比 Tab 更宽或更窄：比较中心而不是左边缘。
  assert.equal(cylIsRtlRow(0, 120, 100, 20), false, 'left edges 0 < 100, centers 60 < 110');
  assert.equal(cylIsRtlRow(100, 20, 0, 120), true, 'mirror image');
  assert.equal(cylIsRtlRow(60, 60, 100, 20), false, 'centers 90 < 110');
  assert.equal(cylIsRtlRow(95, 60, 100, 20), true, 'centers 125 > 110 although the left edge 95 < 100');
});
