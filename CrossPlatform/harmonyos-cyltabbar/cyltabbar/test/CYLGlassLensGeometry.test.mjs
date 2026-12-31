// [EN] Unit tests of CYLGlassLensGeometry: the Liquid Glass lens sits on the selected slot, and a finger selects the slot under it, in a row
//      that runs left to right and in one that runs right to left (slots 0..n-1 are in logical order, slot 0 leading). Node 22.18+:
//      node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
// [CN] CYLGlassLensGeometry 的单元测试：在从左到右与从右到左的行中，液态玻璃镜片都位于选中槽位，手指选中其下的槽位（槽位 0..n-1 按逻辑顺序，
//      槽位 0 为起始槽位）。Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/*.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { sourceLines } from './cyl-source.mjs';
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

// [EN] The minimized ball: the slots start at the row's leading edge (measured on the Mate 70 Pro emulator in both directions), and the selected one slides into the middle of the ball.
// [CN] 缩小的球：槽位从 Row 的起始边开始排列（在 Mate 70 Pro 模拟器上两个方向均已测量），选中的槽位滑到球的中央。
const { cylGlassBallShift } = await import('../src/main/ets/CYLGlassLensGeometry.ts');

for (const { name, widths } of rows) {
  test(`${name}: the selected slot ends in the middle of the ball, in both directions`, () => {
    for (const rtl of [false, true]) {
      let leading = 0;
      widths.forEach((width, p) => {
        // [EN] Counted from the leading edge; a positive translate moves away from it left to right and towards it right to left. [CN] 从起始边算起；正的平移在从左到右时远离起始边，从右到左时靠近它。
        const shift = cylGlassBallShift(widths, p, 21, rtl);
        near(leading + width / 2 + (rtl ? -shift : shift), 21, `slot ${p}, rtl ${rtl}`);
        leading += width;
      });
    }
  });
}

test('the bar of the emulator (376 vp wide, five slots): the slot was drawn 167 vp from the leading edge of the ball, its middle is at 21 vp', () => {
  const widths = [66.8, 66.8, 66.8, 66.8, 66.8];
  near(cylGlassBallShift(widths, 0, 21, false), -12.4, 'first');
  near(cylGlassBallShift(widths, 2, 21, false), 21 - 167, 'middle');
  near(cylGlassBallShift(widths, 4, 21, true), 279.6, 'last, right to left');
});

// [EN] What the ball shows: an icon of 26 vp, a cover (the bar height less 4) and a plus image of 54 vp, for three heights of the bar. The slot is as high as the ball then and starts at its top.
// [CN] 球所显示的内容：26 vp 的图标、封面图（TabBar 高度减 4）与 54 vp 的加号图片，三种 TabBar 高度。此时槽位与球同高，且从球的顶部开始。
const { cylGlassBallContent, cylGlassReleaseSlot } = await import('../src/main/ets/CYLGlassLensGeometry.ts');

test('an icon, a cover and the plus image have their middle in the middle of the ball for every bar height; only what is higher than 34 vp is scaled', () => {
  for (const barHeight of [50, 56, 69]) {
    for (const [name, height] of [['icon', 26], ['cover', barHeight - 4], ['plus', 54]]) {
      const { top, scale } = cylGlassBallContent(height, 42, 34);
      near(top + height / 2, 21, `${name}, bar ${barHeight}`);
      near(height * scale, Math.min(height, 34), `${name}, bar ${barHeight}`);
    }
  }
  assert.deepEqual(cylGlassBallContent(34, 42, 34), { top: 4, scale: 1 }, '34 vp keep their size');
});

test('the controller places the icon, the cover and the plus image in the ball with the same helper, without the adjustments of the full bar', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).join('\n');
  const glass = sourceLines('CYLLiquidGlass.ets').join('\n');
  assert.match(glass, /static readonly ROW_HEIGHT_COLLAPSED: number = 42;/);
  assert.match(glass, /static readonly COLLAPSED_CONTENT_HEIGHT: number = 34;/);
  assert.equal(text.split('cylGlassBallContent(height, CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED, CYLLiquidGlassTokens.COLLAPSED_CONTENT_HEIGHT)').length - 1, 2, 'the top and the scale');
  for (const line of [
    '.margin({ top: this.cylContentTop(index, this.tabBarHeight - 4, 2) })',
    '.scale(this.cylContentScale(index, this.tabBarHeight - 4))',
    '.margin({ top: this.cylContentTop(index, this.cylIconHeight(index), Math.max(0, this.tabBarHeight - 17 - 3 - this.cylIconHeight(index))) })',
    '.width(this.cylInBall(index) ? this.cylIconHeight(index) : undefined)',
    '.scale(this.cylContentScale(index, this.cylIconHeight(index)))',
    'x: this.cylInBall(index) ? 0 : (this.tabBarItemsAttributes[index].imagePositionAdjustment?.horizontal ?? 0),',
    'y: this.cylInBall(index) ? 0 : (this.tabBarItemsAttributes[index].imagePositionAdjustment?.vertical ?? 0),',
    '.scale(this.cylContentScale(CYLPlusButtonPageIndex, this.plusButton?.imageSize ?? 54))',
    '.height(this.cylInBall(CYLPlusButtonPageIndex) ? (this.plusButton?.imageSize ?? 54) : undefined)',
    ".offset({ y: this.cylPlusAlignsTitle() || this.cylInBall(CYLPlusButtonPageIndex) ? 0 : (this.plusButton?.centerYOffset ?? 0) })",
  ]) {
    assert.equal(text.split(line).length - 1, 1, line);
  }
  assert.equal(text.split('.opacity(this.cylGlassMinimized() ? 0 : 1)').length - 1 >= 2, true, 'both rows of the plus title fade');
});

test('the controller counts the middle of the ball from the first slot', () => {
  const text = sourceLines('CYLTabBarController.ets').map((line) => line.trim()).join('\n');
  assert.ok(text.includes('const start = this.glassRtl ? this.itemEdgeInsets.right : this.itemEdgeInsets.left;'));
  assert.ok(text.includes('x: cylGlassBallShift(this.cylSlotWidths(), position, CYLLiquidGlassTokens.ROW_HEIGHT_COLLAPSED / 2 - start, this.glassRtl),'));
});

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

// [EN] The finger moves over the whole row in steps of 0.25 vp; the slot of the release must be the one whose box the finger is in. A wide slot between narrow ones is the shape of a long title.
// [CN] 手指以 0.25 vp 为步长经过整行；松手时的槽位必须是手指所在的槽位方框。窄槽位之间的宽槽位即长标题的形状。
for (const { name, widths } of [...rows, { name: '5 slots, one 104 vp wide', widths: [53.5, 53.5, 104, 53.5, 53.5] }]) {
  test(`${name}: a finger that lifts selects the slot it is in, in both directions`, () => {
    for (const rtl of [false, true]) {
      widths.forEach((width, p) => {
        const box = cylGlassSlotBox(widths, p, rtl);
        for (let x = box.left + 0.125; x < box.left + width; x += 0.25) {
          assert.equal(cylGlassReleaseSlot(widths, cylGlassFingerSlot(widths, x, 0, rtl)), p, `rtl ${rtl}, finger at ${x}`);
        }
      });
    }
  });
}

// [EN] Without these watches the lens stays where it was when the app removes a tab or the plus button. [CN] 没有这些监听时，应用移除 Tab 或加号按钮后镜片会停在原处。
test('a change of the tabs or of the plus button moves the lens to the selected tab', () => {
  const lines = sourceLines('CYLTabBarController.ets');
  assert.ok(lines.includes("  @Prop @Watch('cylGlassMoveLens') tabBarItemsAttributes: CYLTabBarItemAttributes[] = [];"));
  assert.ok(lines.includes("  @Prop @Watch('cylGlassMoveLens') plusButton: CYLPlusButton | undefined = undefined;"));
});

test('the end of a drag asks for the slot by the slot edges', () => {
  const text = sourceLines('CYLTabBarController.ets').join('\n');
  assert.equal(text.split('this.cylSlots()[cylGlassReleaseSlot(this.cylSlotWidths(), this.glassLensPosition)]').length - 1, 1);
  assert.equal(/Math\.round\(this\.glassLensPosition\)/.test(text), false);
});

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
