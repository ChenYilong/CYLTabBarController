/* [EN] `CYLAnimatedItemView` for the web (cylweb): the custom element `<cyl-animated-item>`, an icon and a title on a flat or a
   Liquid Glass background. The tag, class and property names are the ones of the Mini Program, iOS, Android and HarmonyOS; the
   glass values are those of the iOS spec (default tint, capsule, 14 px inset) and of the other imitations (blur, saturation,
   brightness, rim, sheen). Not here: animation engines, badge, countdown, accessory, drag. A press stays still, as on iOS: a
   pressed item shows only its highlighted colour.
   [CN] Web 版 `CYLAnimatedItemView`（cylweb）：自定义元素 `<cyl-animated-item>`，扁平或液态玻璃背景上的图标与标题。标签、类与属性名与小程序、
   iOS、Android、鸿蒙相同；玻璃数值取 iOS 规范（默认着色、胶囊、14 px 间距）与其他平台的仿制（模糊、饱和度、亮度、细边、高光）。未包含：
   动画引擎、角标、倒计时、附件、拖拽。按下时保持不动，与 iOS 相同：按下的条目只显示按下颜色。 */

// [EN] A classic script, so a page opened from disk (file://) can load it.
// [CN] 普通脚本，从磁盘（file://）打开的页面也能加载。
(() => {

const ATTRIBUTES = {
  itemBackgroundStyle: 'flat',
  itemBackgroundColor: '',
  itemCornerRadius: -1,
  itemContentHorizontalInset: -1,
  itemBorderWidth: 0,
  itemBorderColor: '',
  itemGlassTintAlpha: -1,
  itemHighlightedBackgroundColor: '',
  title: '',
  image: '',
  selectedImage: '',
  selected: false,
  enabled: true,
  axis: 'horizontal',
  iconSize: 24,
};

const kebab = (name) => name.replace(/[A-Z]/g, (letter) => `-${letter.toLowerCase()}`);

const STYLE = `
:host { display: inline-flex; position: relative; align-items: center; justify-content: center; box-sizing: border-box;
  min-height: 44px; padding: 4px calc(4px + var(--cyl-item-inset, 0px)); cursor: pointer; user-select: none;
  -webkit-user-select: none; -webkit-tap-highlight-color: transparent; touch-action: manipulation; }
:host([hidden]) { display: none; }
:host([axis="vertical"]) { flex-direction: column; }
:host([enabled="false"]) { opacity: 0.5; cursor: default; }
:host(:focus-visible) { outline: 2px solid #3291ff; outline-offset: 2px; }
.cyl-background { position: absolute; inset: 0; border-radius: inherit; pointer-events: none; box-sizing: border-box; }
img { position: relative; width: var(--cyl-icon-size, 24px); height: var(--cyl-icon-size, 24px); object-fit: contain; }
.cyl-title { position: relative; font-size: 15px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
img + .cyl-title { margin-inline-start: 4px; }
:host([axis="vertical"]) img + .cyl-title { margin-inline-start: 0; margin-top: 4px; }
`;

/**
 * [EN] The item view. Attributes are the kebab-case form of the property names (`item-background-style`). Click it like a
 *      button: `click` fires for a pointer released on it, Enter and Space; never while `enabled="false"`.
 * [CN] 条目视图。属性名为属性的短横线写法（`item-background-style`）。像按钮一样使用：在其上松开指针、按 Enter 或空格触发 `click`；
 *      `enabled="false"` 时不触发。
 */
class CYLAnimatedItemView extends HTMLElement {
  static observedAttributes = Object.keys(ATTRIBUTES).map(kebab);

  #held = false;
  #dark = window.matchMedia('(prefers-color-scheme: dark)');
  #parts;
  #titleLabel = false;

  constructor() {
    super();
    const root = this.attachShadow({ mode: 'open' });
    root.innerHTML = `<style>${STYLE}</style><style></style><span class="cyl-background" aria-hidden="true"></span><img alt="" aria-hidden="true" hidden><span class="cyl-title" aria-hidden="true"></span>`;
    this.#parts = {
      host: root.querySelectorAll('style')[1],
      background: root.querySelector('.cyl-background'),
      image: root.querySelector('img'),
      title: root.querySelector('.cyl-title'),
    };
    this.addEventListener('click', (event) => { if (!this.enabled) event.stopImmediatePropagation(); }, { capture: true });
    this.addEventListener('pointerdown', (event) => this.#down(event));
    this.addEventListener('keydown', (event) => this.#keyDown(event));
    this.addEventListener('keyup', (event) => this.#keyUp(event));
    this.addEventListener('blur', () => this.#release());
  }

  connectedCallback() {
    if (!this.hasAttribute('role')) this.setAttribute('role', 'button');
    if (!this.hasAttribute('tabindex')) this.setAttribute('tabindex', '0');
    this.#dark.addEventListener('change', this.#render);
    this.#render();
  }

  disconnectedCallback() {
    this.#held = false;
    this.#dark.removeEventListener('change', this.#render);
  }

  attributeChangedCallback() {
    this.#render();
  }

  /** [EN] Whether Liquid Glass is drawn: asked for, and the browser can blur what is behind. [CN] 是否绘制液态玻璃。 */
  get drawsLiquidGlass() {
    return this.itemBackgroundStyle === 'liquidGlass' && (CSS.supports('backdrop-filter', 'blur(1px)') || CSS.supports('-webkit-backdrop-filter', 'blur(1px)'));
  }

  #render = () => {
    if (!this.isConnected) return;
    const { host, background, image, title } = this.#parts;
    const glass = this.drawsLiquidGlass;
    const dark = this.#isDark();
    const radius = this.itemCornerRadius >= 0 ? this.itemCornerRadius : glass ? 1000 : 0;
    const inset = this.itemContentHorizontalInset >= 0 ? this.itemContentHorizontalInset : glass ? 14 : 0;
    // [EN] iOS label colour, and its blue while selected; a page's own colour wins over `:host`. [CN] iOS 的标签颜色，选中时为系统蓝；页面自己的颜色优先于 `:host`。
    const text = this.selected ? (dark ? '#0091ff' : '#0088ff') : (dark ? '#fff' : '#000');
    host.textContent = `:host { color: ${text}; border-radius: ${radius}px; --cyl-item-inset: ${inset}px; --cyl-icon-size: ${this.iconSize}px; }`;

    if (!this.enabled) this.#held = false;
    const pressed = this.#held && this.itemHighlightedBackgroundColor;
    const color = pressed || this.itemBackgroundColor;
    const style = background.style;
    style.cssText = '';
    if (glass) {
      // [EN] The host's colour tints the glass with 0.75 of its alpha; none, or fully transparent, is the iOS default tint. [CN] 宿主颜色以其透明度的 0.75 给玻璃着色；无颜色或全透明时用 iOS 默认着色。
      const fallback = dark ? 'rgba(255,255,255,0.04)' : 'rgba(225,222,220,0.1)';
      const share = this.itemGlassTintAlpha >= 0 ? this.itemGlassTintAlpha : 0.75;
      style.backgroundColor = fallback;
      if (color && !/^(transparent|#[0-9a-f]{6}00|#[0-9a-f]{3}0|rgba\(.*,\s*0\))$/i.test(color.trim())) {
        style.backgroundColor = `color-mix(in srgb, ${color} ${share * 100}%, transparent)`;
      }
      style.backgroundImage = dark
        ? 'linear-gradient(rgba(255,255,255,0.18), rgba(255,255,255,0.04) 35%, rgba(255,255,255,0) 60%, rgba(255,255,255,0.07))'
        : 'linear-gradient(rgba(255,255,255,0.4), rgba(255,255,255,0.08) 35%, rgba(255,255,255,0) 60%, rgba(255,255,255,0.12))';
      style.backdropFilter = style.webkitBackdropFilter = 'blur(16px) saturate(1.6) brightness(1.05)';
      style.border = `1px solid ${dark ? 'rgba(255,255,255,0.22)' : 'rgba(255,255,255,0.7)'}`;
    } else {
      style.backgroundColor = color;
    }
    if (this.itemBorderWidth > 0) style.border = `${this.itemBorderWidth}px solid ${this.itemBorderColor || 'transparent'}`;

    const source = (this.selected && this.selectedImage) || this.image;
    image.hidden = !source;
    if (source) {
      if (image.getAttribute('src') !== source) image.setAttribute('src', source);
    } else {
      image.remove();
    }
    if (source && !image.isConnected) title.before(image);
    title.textContent = this.title;
    // [EN] Only a title names the item: an icon-only item keeps the label the page set. [CN] 只有标题才作为条目的名称；仅图标的条目保留页面设置的标签。
    if (this.title) this.setAttribute('aria-label', this.title);
    else if (this.#titleLabel) this.removeAttribute('aria-label');
    this.#titleLabel = !!this.title;
    this.#mirror('aria-disabled', !this.enabled);
    this.#mirror('aria-current', this.selected);
  };

  // [EN] A page that sets CSS `color-scheme` to one scheme wins over the system's. [CN] 页面将 CSS `color-scheme` 设为单一模式时优先于系统。
  #isDark() {
    const scheme = getComputedStyle(this).colorScheme;
    return scheme === 'dark' || (scheme !== 'light' && this.#dark.matches);
  }

  #mirror(name, on) {
    if (on) this.setAttribute(name, 'true');
    else this.removeAttribute(name);
  }

  // MARK: - The pressed look 按下外观

  #down(event) {
    if (!this.enabled || event.button !== 0) return;
    this.#press();
    // [EN] Followed on the window, not captured: a release outside then fires no click, as a button. [CN] 在 window 上跟踪而不捕获指针：在外部松开不触发点击，与按钮一致。
    const up = (lifted) => {
      if (lifted.pointerId !== event.pointerId) return;
      window.removeEventListener('pointerup', up);
      window.removeEventListener('pointercancel', up);
      this.#release();
    };
    window.addEventListener('pointerup', up);
    window.addEventListener('pointercancel', up);
  }

  // [EN] A press shows only the highlighted colour, if one is set: the glass stays still, as on iOS. [CN] 按下只显示按下颜色（若已设置）：玻璃保持不动，与 iOS 相同。
  #press() {
    this.#held = true;
    if (this.itemHighlightedBackgroundColor) this.#render();
  }

  #release() {
    if (!this.#held) return;
    this.#held = false;
    if (this.itemHighlightedBackgroundColor) this.#render();
  }

  #keyDown(event) {
    if (!this.enabled || (event.key !== 'Enter' && event.key !== ' ')) return;
    event.preventDefault();
    if (event.repeat) return;
    this.#press();
    if (event.key === 'Enter') this.click();
  }

  #keyUp(event) {
    if (event.key !== 'Enter' && event.key !== ' ') return;
    if (event.key === ' ' && this.enabled && this.#held) this.click();
    this.#release();
  }

}

for (const [name, fallback] of Object.entries(ATTRIBUTES)) {
  // [EN] `title` shadows HTMLElement's: the same attribute, no native tooltip wanted. [CN] `title` 覆盖 HTMLElement 的同名属性。
  Object.defineProperty(CYLAnimatedItemView.prototype, name, {
    configurable: true,
    get() {
      const value = this.getAttribute(kebab(name));
      if (value === null) return fallback;
      if (typeof fallback === 'number') return Number(value);
      if (typeof fallback === 'boolean') return value !== 'false';
      return value;
    },
    set(value) {
      if (value === null || value === undefined) this.removeAttribute(kebab(name));
      else this.setAttribute(kebab(name), String(value));
    },
  });
}

if (!customElements.get('cyl-animated-item')) customElements.define('cyl-animated-item', CYLAnimatedItemView);
})();
