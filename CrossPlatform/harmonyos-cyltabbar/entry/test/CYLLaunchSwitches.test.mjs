// [EN] Text pins of the demo's launch switches for the Liquid Glass long page: `--ps cylUnder true` (drawsPagesUnderTabBar), `--ps cylFlat true` (the FlatDesign style)
//      and `--ps cylBarTint <#RRGGBB or #AARRGGBB>` (an app barTintColor). Each is written on every launch, so a value never sticks to the next launch, and the default
//      page (no parameter) is unchanged. Node does not load the .ets: the code is pinned as text. Node 22.18+: node --test CrossPlatform/harmonyos-cyltabbar/entry/test/*.test.mjs
// [CN] 液态玻璃长页面演示启动开关的文本钉：`--ps cylUnder true`（drawsPagesUnderTabBar）、`--ps cylFlat true`（FlatDesign 样式）与 `--ps cylBarTint <#RRGGBB 或 #AARRGGBB>`（App 的 barTintColor）。
//      每次启动都会写入，因此取值不会留到下一次启动，默认页面（无参数）不变。Node 不加载 .ets，故以文本钉住代码。
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripComments } from '../../cyltabbar/test/cyl-source.mjs';

const read = (path) => stripComments(readFileSync(new URL(path, import.meta.url), 'utf8')).split(/\r?\n/).map((line) => line.trim()).filter((line) => line !== '');
const ability = read('../src/main/ets/entryability/EntryAbility.ets');
const page = read('../src/main/ets/demo/LiquidGlassLongPageContent.ets');
const abilityText = readFileSync(new URL('../src/main/ets/entryability/EntryAbility.ets', import.meta.url), 'utf8');

// [EN] The body of cylStoreLaunchOptions up to the `const options` line, which holds the launch switches. [CN] cylStoreLaunchOptions 中到 `const options` 行为止的部分（启动开关在此）。
function switches() {
  const start = ability.findIndex((line) => line.startsWith('private cylStoreLaunchOptions('));
  const end = ability.findIndex((line, index) => index > start && line.startsWith('const options = '));
  assert.ok(start !== -1 && end > start);
  return ability.slice(start + 1, end);
}

test('each launch switch is written on every launch, outside any condition', () => {
  const lines = switches();
  assert.ok(lines.includes("AppStorage.setOrCreate<boolean>('cylLaunchUnder', text('cylUnder') === 'true');"));
  assert.ok(lines.includes("AppStorage.setOrCreate<boolean>('cylLaunchFlat', text('cylFlat') === 'true');"));
  assert.ok(lines.includes("AppStorage.setOrCreate<string>('cylLaunchBarTint', /^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(text('cylBarTint')) ? text('cylBarTint') : '');"));
  for (const key of ['cylLaunchUnder', 'cylLaunchFlat', 'cylLaunchBarTint']) {
    const at = lines.findIndex((line) => line.includes(`'${key}'`));
    assert.ok(at > 0 && !lines[at - 1].startsWith('if ('), `${key} sits in an if`);
  }
});

test('the launch parameter list documents the three switches (EN and CN)', () => {
  for (const name of ['cylUnder', 'cylFlat', 'cylBarTint']) {
    assert.ok((abilityText.match(new RegExp(name, 'g')) ?? []).length >= 3, `${name} documented`);
  }
});

test('the page reads the switches and the defaults of the default page do not change', () => {
  assert.ok(page.includes("@State underBar: boolean = AppStorage.get<boolean>('cylLaunchUnder') ?? false;"));
  assert.ok(page.includes("@State flat: boolean = AppStorage.get<boolean>('cylLaunchFlat') ?? false;"));
  assert.ok(page.includes("@State barTint: string = AppStorage.get<string>('cylLaunchBarTint') ?? '';"));
  assert.ok(page.includes("barTintColor: this.barTint !== '' ? this.barTint : undefined,"));
});
