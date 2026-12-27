/* [EN] The numbers of the press motion of the glass button of https://github.com/bilalgursen/liquid-glass (commit 2107a389,
   `glass-button.tsx`, `glass-layer.tsx`, `engine.ts`; MIT, Copyright (c) 2026 Bilal Abdullah Gürşen), in vp and seconds: the swell
   under a press, the light where the press landed, and the pull. The numbers of the light and the pull are credited there to
   Glass-HQ/liquid-glass 0.0.2 (MIT, Copyright (c) 2026 Glass HQ). Both notices: `UPSTREAM-LICENSE` in this package.
   ArkUI animates them with `curves.interpolatingSpring` (CYLAnimatedItemView).
   [CN] https://github.com/bilalgursen/liquid-glass 玻璃按钮按压动效的数值（提交 2107a389；MIT，版权归 Bilal Abdullah Gürşen），单位 vp 与秒：
   按压时鼓起、按压点的光、拖拽拉伸。光与拉动的数值在上游注明来自 Glass-HQ/liquid-glass 0.0.2（MIT，版权归 Glass HQ）。两份协议见本包的
   `UPSTREAM-LICENSE`。ArkUI 用 `curves.interpolatingSpring` 做动画（CYLAnimatedItemView）。 */

/** [EN] A spring of unit mass. [CN] 单位质量的弹簧。 */
export interface CYLAnimatedItemGlassSpring {
  stiffness: number;
  damping: number;
}

/** [EN] A pair of values along x and y. [CN] x、y 两个方向的一对值。 */
export interface CYLAnimatedItemGlassPair {
  x: number;
  y: number;
}

export class CYLAnimatedItemGlassPress {
  static readonly PRESS_SCALE: number = 1.08;
  static readonly MAX_GROW: number = 6;
  static readonly PULL_SMALL_UNTIL: number = 72;

  /** [EN] Upstream `omega` (rad/s) and `zeta` (damping ratio) as a spring. [CN] 把上游的 `omega`、`zeta` 换成弹簧参数。 */
  static spring(omega: number, zeta: number): CYLAnimatedItemGlassSpring {
    const spring: CYLAnimatedItemGlassSpring = { stiffness: omega * omega, damping: 2 * zeta * omega };
    return spring;
  }

  static pressSpring(): CYLAnimatedItemGlassSpring {
    return CYLAnimatedItemGlassPress.spring(16, 0.6);
  }

  /** [EN] The light comes up in 0.24 s with a little overshoot and sinks back in 0.42 s. [CN] 光 0.24 秒升起（略过冲），0.42 秒退去。 */
  static lightSpring(held: boolean): CYLAnimatedItemGlassSpring {
    return held ? CYLAnimatedItemGlassPress.spring(2 * Math.PI / 0.24, 0.8) : CYLAnimatedItemGlassPress.spring(2 * Math.PI / 0.42, 1);
  }

  /** [EN] Following the pointer without bounce; let go, back like gel. `size` is the longer side. [CN] 跟随指针不回弹；松手后像凝胶一样弹回。 */
  static pullSpring(held: boolean, size: number): CYLAnimatedItemGlassSpring {
    return held ? CYLAnimatedItemGlassPress.spring(2 * Math.PI / (0.18 + 5e-4 * size), 1) :
      CYLAnimatedItemGlassPress.spring(2 * Math.PI / 0.5, 1 - 0.42);
  }

  /** [EN] 1.08, but never more than 6 vp further each side. [CN] 1.08，但每侧最多再多 6 vp。 */
  static pressScale(width: number): number {
    return Math.min(CYLAnimatedItemGlassPress.PRESS_SCALE, 1 + 2 * CYLAnimatedItemGlassPress.MAX_GROW / Math.max(width, 1));
  }

  /** [EN] 0.9 x the longer side, 36 to 180 vp. [CN] 较长边的 0.9 倍，36 到 180 vp。 */
  static lightRadius(width: number, height: number): number {
    return Math.min(180, Math.max(36, 0.9 * Math.max(width, height)));
  }

  /** [EN] The light's colour at its centre: white 30%, on dark glass 16%. [CN] 光中心的颜色：白色 30%，深色玻璃上 16%。 */
  static lightColor(dark: boolean): string {
    return dark ? '#29FFFFFF' : '#4DFFFFFF';
  }

  static rubberBand(offset: number, limit: number): number {
    return limit > 0 ? Math.sign(offset) * limit * (1 - 1 / (Math.abs(offset) * 0.55 / limit + 1)) : 0;
  }

  /** [EN] The furthest the glass moves; `size` is its longer side. [CN] 玻璃最远移动距离；`size` 为较长边。 */
  static pullLimit(size: number): number {
    return size <= CYLAnimatedItemGlassPress.PULL_SMALL_UNTIL ? 4 + 0.15 * size : Math.min(10, 3 + 0.04 * size);
  }

  /**
   * [EN] Where a held pointer pulls the glass: small glass follows how far the pointer has gone (`dx`, `dy`), larger glass how
   *      far past its edge the pointer is (`localX`, `localY`).
   * [CN] 按住的指针把玻璃拉到哪里：小玻璃跟随指针移动量（`dx`、`dy`），大玻璃跟随指针超出边缘的距离（`localX`、`localY`）。
   */
  static pull(width: number, height: number, dx: number, dy: number, localX: number, localY: number): CYLAnimatedItemGlassPair {
    const size: number = Math.max(width, height);
    const small: boolean = size <= CYLAnimatedItemGlassPress.PULL_SMALL_UNTIL;
    const limit: number = CYLAnimatedItemGlassPress.pullLimit(size);
    const pair: CYLAnimatedItemGlassPair = {
      x: CYLAnimatedItemGlassPress.rubberBand(small ? dx : localX - Math.min(width, Math.max(0, localX)), limit),
      y: CYLAnimatedItemGlassPress.rubberBand(small ? dy : localY - Math.min(height, Math.max(0, localY)), limit)
    };
    return pair;
  }

  /** [EN] The swell `grow`, stretched along the pull and thinned across it. [CN] 鼓起 `grow`，沿拉动方向拉长、垂直方向变细。 */
  static scale(grow: number, pullX: number, pullY: number, width: number, height: number): CYLAnimatedItemGlassPair {
    const most: number = Math.max(width, height) <= CYLAnimatedItemGlassPress.PULL_SMALL_UNTIL ? 0.2 : 0.12;
    const kx: number = Math.min(most, 0.5 * Math.abs(pullX) / Math.max(width, 1));
    const ky: number = Math.min(most, 0.5 * Math.abs(pullY) / Math.max(height, 1));
    const pair: CYLAnimatedItemGlassPair = {
      x: grow * (1 + kx) / Math.sqrt(1 + ky),
      y: grow * (1 + ky) / Math.sqrt(1 + kx)
    };
    return pair;
  }
}
