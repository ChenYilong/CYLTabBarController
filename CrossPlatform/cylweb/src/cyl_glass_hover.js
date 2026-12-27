/* [EN] The hover swell of the glass button of https://github.com/bilalgursen/liquid-glass (commit 2107a389, `glass-button.tsx`,
   `glass-layer.tsx`, `engine.ts`; MIT, Copyright (c) 2026 Bilal Abdullah Gürşen), in CSS px and seconds: a pointer over the glass
   swells it to 1.04, never more than 6 px further each side. The upstream press (1.08, the light, the pull) is not ported: a press
   stays still, as on iOS. Notice: `../UPSTREAM-LICENSE`.
   [CN] https://github.com/bilalgursen/liquid-glass 玻璃按钮悬停放大的数值（提交 2107a389；MIT，版权归 Bilal Abdullah Gürşen），单位
   CSS px 与秒：指针悬停在玻璃上时放大到 1.04，每侧最多再多 6 px。上游的按压（1.08、光、拉动）未移植：与 iOS 相同，按下时保持不动。
   协议声明见 `../UPSTREAM-LICENSE`。 */

// [EN] A classic script, so a page opened from disk (file://) can load it; its members are in `globalThis.cylGlassHoverModel`, internal.
// [CN] 普通脚本，从磁盘（file://）打开的页面也能加载；内部成员挂在 `globalThis.cylGlassHoverModel`。
(() => {
const CYL_HOVER_SCALE = 1.04;
const CYL_HOVER_SPRING = { omega: 16, zeta: 0.6 };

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

/** [EN] The hover scale, but never more than 6 px further each side. [CN] 悬停放大倍数，但每侧最多再多 6 px。 */
function cylHoverScale(width) {
  return Math.min(CYL_HOVER_SCALE, 1 + 12 / Math.max(width, 1));
}

globalThis.cylGlassHoverModel = { CYL_HOVER_SCALE, CYL_HOVER_SPRING, cylStepSpring, cylHoverScale };
})();
