// [EN] The symmetric PlusButton demo page: it can be opened, shows the documented rows and resets only its own order.
// [CN] 对称 PlusButton 演示页：可以打开、显示文档约定的行、只还原自己的顺序。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { cylSourceCode } from './cyl-source-text.mjs';

const text = (path) => readFileSync(new URL(path, import.meta.url), 'utf8').replace(/\r/g, '');
const source = (path) => cylSourceCode(text(path));
const demo = source('../src/main/ets/demo/PlusSymmetryContent.ets');

test('every page the home page pushes is registered', () => {
  const registered = JSON.parse(text('../src/main/resources/base/profile/main_pages.json')).src;
  const pushed = [...source('../src/main/ets/pages/Index.ets').matchAll(/'(pages\/[A-Za-z0-9]+)'/g)].map((m) => m[1]);
  assert.ok(pushed.includes('pages/PlusSymmetry'));
  for (const page of pushed) {
    assert.ok(registered.includes(page), page);
  }
});

test('the rows of the documents: five on the third tab, none from the fourth on, and no tabs at all', () => {
  const rows = demo.slice(demo.indexOf('private rows(index: number)'), demo.indexOf('private rebuild()'));
  const third = rows.slice(rows.indexOf('if (index === 2)'));
  assert.deepStrictEqual([...third.matchAll(/row\('(row\d)'/g)].map((m) => m[1]), ['row1', 'row2', 'row3', 'row4']);
  assert.match(third, /SYMMETRY_IMAGES\[2\], true\)/);
  assert.match(third, /create\];\n\s+\}\n\s+return \[\];/);
  assert.match(demo, /if \(this\.tabs > 0\) \{/);
});

test('the demo resets its own order and titles the PlusButton with a key of its own', () => {
  assert.match(demo, /cyl_resetTabOrder\(this\.storageKey\)/);
  assert.match(demo, /title: CYLLocalizedString\('New item'\), centerYOffset/);
  assert.doesNotMatch(demo, /CYLLocalizedString\('New'\)/);
  const extra = JSON.parse(text('../../../../scripts/harmonyos-l10n.json'));
  for (const language of ['en', 'zh-Hans', 'zh-Hant']) {
    assert.equal(extra[language].New, undefined, language);
  }
});
