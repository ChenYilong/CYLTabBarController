# cylweb: CYLAnimatedItemView for the web / Web 版 CYLAnimatedItemView

[EN] The custom element `<cyl-animated-item>`: an icon and a title on a flat or a Liquid Glass background, with the Liquid Glass button look. No build tool, no dependencies, no network: two classic scripts, so a page also works when opened from disk.

[CN] 自定义元素 `<cyl-animated-item>`：扁平或液态玻璃背景上的图标与标题，玻璃按钮的外观与 iOS 一致。无构建工具、无依赖、无需网络：两个普通脚本，从磁盘打开的页面也能运行。

```html
<script src="src/cyl_animated_item.js"></script>
<cyl-animated-item title="Get started" item-background-style="liquidGlass"></cyl-animated-item>
```

## Attributes / 属性

[EN] The kebab-case form of the property names of the other platforms: `item-background-style`, `item-background-color`, `item-corner-radius`, `item-content-horizontal-inset`, `item-border-width`, `item-border-color`, `item-glass-tint-alpha`, `item-highlighted-background-color`, `title`, `image`, `selected-image`, `selected`, `enabled`, `axis`, `icon-size`. `click` fires as for a button. Dark mode follows the system, or the page's CSS `color-scheme` when it names one scheme. With reduced motion nothing moves.

[CN] 即其他平台属性名的短横线写法（见上）。`click` 与按钮一致。深色模式跟随系统；页面将 CSS `color-scheme` 设为单一模式时以页面为准。开启减弱动态效果时不移动。

## Differences from iOS / 与 iOS 的差异

[EN] Neither a hover nor a press moves the glass, as on iOS: a pressed item shows only its highlighted colour (`itemHighlightedBackgroundColor`). There is no drag (iOS has `isDragEnabled`), and no `clear` glass style.

[CN] 悬停与按下都不移动玻璃，与 iOS 相同：按下的条目只显示按下颜色（`itemHighlightedBackgroundColor`）。没有拖拽（iOS 有 `isDragEnabled`），也没有 `clear` 玻璃样式。

## Not included / 未包含

[EN] Animation engines, badge, countdown, accessory, drag. From the upstream button: the WebGL refraction, glow, cohesion, droplet and letter blur effects.

[CN] 动画引擎、角标、倒计时、附件、拖拽。上游按钮的 WebGL 折射、外发光、粘连、水滴与文字模糊效果。

## Example and tests / 示例与测试

[EN] `example/index.html` opens from disk; URL parameters `selected=0..3`, `theme=light|dark`, `style=flat`, `gradient=off`. Tests (Node 22+; the browser tests need Edge or Chrome, or `CYL_BROWSER`, and are skipped without one):

[CN] `example/index.html` 可直接从磁盘打开；URL 参数见上。测试（Node 22+；浏览器测试需要 Edge 或 Chrome，或设置 `CYL_BROWSER`，否则跳过）：

```sh
cd CrossPlatform/cylweb && npm test
```

[EN] In the Mini Program example: Discover, then the row `cylweb`, shows this page in a `web-view`. Serve it first with `node example/serve.mjs` (this machine only) and, in WeChat DevTools, tick "Do not verify valid domain names". A real device needs an HTTPS business domain.

[CN] 在小程序示例中：发现页的 `cylweb` 行在 `web-view` 中显示本页。先运行 `node example/serve.mjs`（仅本机可访问），并在微信开发者工具中勾选「不校验合法域名」。真机需要 HTTPS 业务域名。

## Licence / 协议

[EN] MIT (`LICENSE`). The upstream notice of the former hover port is kept in `UPSTREAM-LICENSE`.

[CN] MIT（`LICENSE`）。先前悬停放大的上游（bilalgursen/liquid-glass，MIT）协议声明保留在 `UPSTREAM-LICENSE`。
