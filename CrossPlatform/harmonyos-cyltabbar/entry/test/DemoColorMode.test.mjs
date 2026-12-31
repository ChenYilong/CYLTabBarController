// [EN] Guards two dark-mode details of the example. The skin listener of pages/Index.ets is run on plain objects (its loop body is taken from the source text): a skin that brings its own tab icons
//      also takes the night icon away, and the tab's own icons bring it back. And every page that binds the key `cyl_colorMode` itself starts it with '': a missing key is created with that default, and
//      any other value would set the color mode of the whole app.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/DemoColorMode.test.mjs
// [CN] 守护示例的两个深色模式细节。pages/Index.ets 的皮肤监听器在普通对象上运行（循环体取自源码文本）：自带 Tab 图标的皮肤同时去掉夜间图标，恢复 Tab 自己的图标时夜间图标随之恢复。
//      另外，每个自行绑定键 `cyl_colorMode` 的页面都以 '' 作为初始值：键不存在时会以该默认值创建，其他值会设置整个应用的颜色模式。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/entry/test/DemoColorMode.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { cylSourceCode } from './cyl-source-text.mjs';

const main = new URL('../src/main/ets/', import.meta.url);

test('a skin with its own tab icons takes the night icon away, the own icons of the tab bring it back', () => {
  const source = cylSourceCode(readFileSync(new URL('pages/Index.ets', main), 'utf8'));
  const body = /this\.updateTab\(i, \(item: CYLTabBarItemAttributes\) => \{([\s\S]*?)\n    \}\)\);/.exec(source);
  assert.ok(body, 'the loop of the skin listener');
  const apply = new Function('item', 'i', 'skin', 'CYL_TABS', '$rawfile', body[1]);
  const tabs = [{ image: 'home' }, { image: 'message', selectedImage: 'message_on', darkImage: 'message_night', title: 'Messages' }];
  const own = { icons: [], iconURLs: [], iconPath: (name) => name };
  const item = { darkImage: 'message_night' };
  apply(item, 1, { ...own, icons: ['bell', 'tree'], titlePrefix: undefined }, tabs, (path) => `raw:${path}`);
  assert.equal(item.image, 'raw:tree');
  assert.equal(item.darkImage, undefined);
  apply(item, 1, own, tabs, (path) => `raw:${path}`);
  assert.equal(item.image, 'message');
  assert.equal(item.darkImage, 'message_night');
});

test('every page of the example that binds cyl_colorMode starts it as not set', () => {
  let bindings = 0;
  for (const file of readdirSync(main, { recursive: true }).filter((name) => name.endsWith('.ets'))) {
    const source = cylSourceCode(readFileSync(new URL(file.replaceAll('\\', '/'), main), 'utf8'));
    for (const match of source.matchAll(/@Storage(?:Prop|Link)\('cyl_colorMode'\)[^=\n]*=\s*([^;]+);/g)) {
      bindings++;
      assert.equal(match[1].trim(), "''", `${file}: ${match[0]}`);
    }
  }
  assert.ok(bindings > 0, 'no page binds the key');
});
