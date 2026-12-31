// [EN] Guards the dark image keys of a configuration (`CYLTabBarItemDarkImage`, `CYLTabBarItemSelectedDarkImage`, the names of iOS `CYLConstants+Keys.swift` and Android
//      `CYLConstants.java`): CYLTabBarConfiguration.ets reads both keys of a tab into `darkImage` / `darkSelectedImage`, CYLTabBarItem.ets exports the two constants and
//      Index.ets re-exports them. The behaviour is run by the ohosTest case 'a configuration item reads CYLTabBarItemDarkImage and CYLTabBarItemSelectedDarkImage'.
//      Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLConfigurationDarkImage.test.mjs
// [CN] 守护配置中的深色图片键（`CYLTabBarItemDarkImage`、`CYLTabBarItemSelectedDarkImage`，名称同 iOS `CYLConstants+Keys.swift` 与 Android `CYLConstants.java`）：
//      CYLTabBarConfiguration.ets 把 Tab 的两个键读入 `darkImage` / `darkSelectedImage`，CYLTabBarItem.ets 导出这两个常量，Index.ets 重新导出。
//      行为由 ohosTest 用例 'a configuration item reads CYLTabBarItemDarkImage and CYLTabBarItemSelectedDarkImage' 运行。
//      Node 22.18+：node --test CrossPlatform/harmonyos-cyltabbar/cyltabbar/test/CYLConfigurationDarkImage.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from '../../entry/test/cyl-source-text.mjs';

const read = (p) => cylSourceCode(readFileSync(new URL(`../${p}`, import.meta.url), 'utf8'));

test('the configuration reads both dark image keys of a tab into darkImage and darkSelectedImage', () => {
  const source = read('src/main/ets/CYLTabBarConfiguration.ets');
  assert.match(source, /item\['CYLTabBarItemDarkImage'\]/);
  assert.match(source, /item\['CYLTabBarItemSelectedDarkImage'\]/);
  assert.match(source, /darkImage:\s*typeof darkImage === 'string'/);
  assert.match(source, /darkSelectedImage:\s*typeof darkSelectedImage === 'string'/);
});

test('each key feeds its own field, and only one key set leaves the other field undefined', () => {
  const source = read('src/main/ets/CYLTabBarConfiguration.ets');
  assert.match(source, /const darkImage = item\['CYLTabBarItemDarkImage'\];/);
  assert.match(source, /const darkSelectedImage = item\['CYLTabBarItemSelectedDarkImage'\];/);
  assert.match(source, /darkImage: typeof darkImage === 'string' && darkImage\.length > 0 \? CYLTabBarConfiguration\.imageResolver\(darkImage\) : undefined/);
  assert.match(source, /darkSelectedImage: typeof darkSelectedImage === 'string' && darkSelectedImage\.length > 0 \? CYLTabBarConfiguration\.imageResolver\(darkSelectedImage\) : undefined/);
});

// [EN] An empty string is unset, as on iOS (`cylGetImage` of "" is nil) and Android (no drawable named ""): the resolver is not called for it. [CN] 空字符串视为未设置（与 iOS、Android 相同）：不再调用解析器。
test('an empty dark image string is unset, for both dark keys', () => {
  const source = read('src/main/ets/CYLTabBarConfiguration.ets');
  assert.match(source, /darkImage:\s*typeof darkImage === 'string' && darkImage\.length > 0 \?/);
  assert.match(source, /darkSelectedImage:\s*typeof darkSelectedImage === 'string' && darkSelectedImage\.length > 0 \?/);
});

// [EN] The values are the typed field names, like the sibling constants (CYLTabBarItemImage = 'image'): the keys of code that keeps attributes as dictionaries. [CN] 常量的值是带类型的字段名，与同级常量（CYLTabBarItemImage = 'image'）一致：供以字典保存属性的代码使用。
test('CYLTabBarItem.ets exports the two constants and Index.ets re-exports them', () => {
  const item = read('src/main/ets/CYLTabBarItem.ets');
  assert.match(item, /export const CYLTabBarItemDarkImage: string = 'darkImage';/);
  assert.match(item, /export const CYLTabBarItemSelectedDarkImage: string = 'darkSelectedImage';/);
  const index = read('Index.ets');
  assert.match(index, /CYLTabBarItemDarkImage, CYLTabBarItemSelectedDarkImage/);
});
