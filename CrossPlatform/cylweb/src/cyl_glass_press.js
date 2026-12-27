/* [EN] The numbers of the press motion of the glass button of https://github.com/bilalgursen/liquid-glass (commit 2107a389,
   `glass-button.tsx`, `glass-layer.tsx`, `engine.ts`; MIT, Copyright (c) 2026 Bilal Abdullah Gürşen), in CSS px and seconds.
   The numbers of the light and the pull are credited there to Glass-HQ/liquid-glass 0.0.2 (MIT, Copyright (c) 2026 Glass HQ).
   Both notices: `../UPSTREAM-LICENSE`.
   [CN] https://github.com/bilalgursen/liquid-glass 玻璃按钮按压动效的数值（提交 2107a389；MIT，版权归 Bilal Abdullah Gürşen），单位
   CSS px 与秒。光与拉动的数值在上游注明来自 Glass-HQ/liquid-glass 0.0.2（MIT，版权归 Glass HQ）。两份协议见 `../UPSTREAM-LICENSE`。 */

// [EN] A classic script, so a page opened from disk (file://) can load it; its members are in `globalThis.cylGlassPressModel`, internal.
// [CN] 普通脚本，从磁盘（file://）打开的页面也能加载；内部成员挂在 `globalThis.cylGlassPressModel`。
(() => {
const CYL_PRESS_SCALE = 1.08;
const CYL_HOVER_SCALE = 1.04;
const CYL_PRESS_SPRING = { omega: 16, zeta: 0.6 };
const CYL_PULL_SMALL_UNTIL = 72;

/**
 * [EN] A damped spring `{x, v}` advanced by `dt` seconds (upstream `stepSpring`); true while still moving.
 * [CN] 阻尼弹簧 `{x, v}` 推进 `dt` 秒（上游 `stepSpring`）；仍在运动时返回 true。
 */
function cylStepSpring(spring, target, omega, zeta, dt) {
  const d = spring.x - target;
  if (zeta > 0.9995) {
    const b = spring.v + omega * d;
    const e = Math.exp(-omega * dt);
    spring.x = target + (d + b * dt) * e;
    spring.v = (spring.v - omega * b * dt) * e;
  } else {
    const wd = omega * Math.sqrt(1 - zeta * zeta);
    const b = (spring.v + zeta * omega * d) / wd;
    const e = Math.exp(-zeta * omega * dt);
    const cos = Math.cos(wd * dt);
    const sin = Math.sin(wd * dt);
    const moved = (d * cos + b * sin) * e;
    spring.x = target + moved;
    spring.v = e * wd * (b * cos - d * sin) - zeta * omega * moved;
  }
  const scale = Math.max(1, Math.abs(target));
  const settled = Math.abs(spring.x - target) < 5e-4 * scale && Math.abs(spring.v) < 0.005 * scale;
  if (settled) {
    spring.x = target;
    spring.v = 0;
  }
  return !settled;
}

/** [EN] `scale`, but never more than 6 px further each side. [CN] `scale`，但每侧最多再多 6 px。 */
function cylPressScale(width, scale = CYL_PRESS_SCALE) {
  return Math.min(scale, 1 + 12 / Math.max(width, 1));
}

/** [EN] 0.9 × the longer side, 36 to 180 px. [CN] 较长边的 0.9 倍，36 到 180 px。 */
function cylLightRadius(width, height) {
  return Math.min(180, Math.max(36, 0.9 * Math.max(width, height)));
}

function cylRubberBand(offset, limit) {
  return limit > 0 ? Math.sign(offset) * limit * (1 - 1 / (Math.abs(offset) * 0.55 / limit + 1)) : 0;
}

/** [EN] The furthest the glass moves; `size` is its longer side. [CN] 玻璃最远移动距离；`size` 为较长边。 */
function cylPullLimit(size) {
  return size <= CYL_PULL_SMALL_UNTIL ? 4 + 0.15 * size : Math.min(10, 3 + 0.04 * size);
}

/** [EN] The stretch along one axis of length `length`; `size` is the longer side. [CN] 单轴拉伸量。 */
function cylPullStretch(pull, speed, length, size) {
  return Math.min(size <= CYL_PULL_SMALL_UNTIL ? 0.2 : 0.12, 0.5 * Math.abs(pull) / length + 7e-5 * Math.abs(speed));
}

globalThis.cylGlassPressModel = {
  CYL_PRESS_SCALE, CYL_HOVER_SCALE, CYL_PRESS_SPRING, CYL_PULL_SMALL_UNTIL, cylStepSpring, cylPressScale, cylLightRadius, cylRubberBand, cylPullLimit, cylPullStretch,
};
})();
