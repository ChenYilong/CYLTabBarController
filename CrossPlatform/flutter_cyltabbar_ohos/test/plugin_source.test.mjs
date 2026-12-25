// [EN] UNVERIFIED (static, 2026-12-21): a source-text check only. The plugin cannot be compiled here (no OHOS Flutter SDK).
//      Without a configured tint the plugin passes '' to CYLTabBarController, so the library's default colors apply.
// [CN] 未验证（静态编写，2026-12-21）：仅为源码文本检查。本机没有 OHOS Flutter SDK，插件无法编译。
//      配置中没有着色时插件向 CYLTabBarController 传 ''，从而使用库的默认颜色。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../ohos/src/main/ets/components/plugin/FlutterCyltabbarOhosPlugin.ets', import.meta.url), 'utf8')
  .replace(/\r\n/g, '\n');

test('an unconfigured tint is the library default (empty string)', () => {
  assert.match(source, /\n\s*tintColor: this\.view\.result\.tintColor \?\? '',\n/);
  assert.match(source, /\n\s*unselectedColor: this\.view\.result\.unselectedColor \?\? '',\n/);
});

// [EN] Without it a skin made for a light bar gets the dark bar of a dark system. [CN] 缺少它时，为浅色 TabBar 制作的皮肤在深色系统中会得到深色 TabBar。
test('the interface style of the configuration reaches the tab bar', () => {
  assert.match(source, /\n\s*userInterfaceStyle: this\.view\.result\.userInterfaceStyle,\n/);
});
