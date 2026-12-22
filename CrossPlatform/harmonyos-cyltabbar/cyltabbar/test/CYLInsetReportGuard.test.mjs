// [EN] Source guard of the controller's side of the bottom inset. Node does not load the .ets, so the report and the release code are pinned as text;
//      `liveWorld` in CYLPagesBottomInset.test.mjs mirrors exactly these lines. A change here must change that model too. The device proof is separate.
// [CN] 底部内边距中控制器一侧的源码守卫。Node 不加载 .ets，因此以文本钉住报告与释放代码；CYLPagesBottomInset.test.mjs 中的 `liveWorld` 恰好镜像这些行。
//      此处改动时该模型也必须改动。设备上的验证另外进行。
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

// [EN] `source` without `//` and `/* */` comments, so a commented-out copy of a method satisfies nothing. String and regex literals are matched first and
//      kept (a `/` starts a regex only where an operand can start), and the line breaks of a block comment stay. [CN] 去掉 `source` 中的 `//` 与 `/* */` 注释，使注释掉的方法
//      副本无法满足检查。先匹配并保留字符串与正则字面量（只有能开始一个操作数的位置上的 `/` 才开始正则），保留块注释中的换行。
function stripComments(source) {
  const token = /('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`(?:\\.|[^`\\])*`|(?<=(?:^|[(,=:[!&|?{};]|\breturn)[ \t]*)\/(?![/*])(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n[])+\/[a-z]*)|\/\/[^\n]*|\/\*[\s\S]*?\*\//gm;
  return source.replace(token, (match, literal) => literal ?? match.replace(/[^\n]/g, ''));
}

const lines = stripComments(readFileSync(new URL('../src/main/ets/CYLTabBarController.ets', import.meta.url), 'utf8')).split(/\r?\n/).map((line) => line.trimEnd());

// [EN] The statements of the method that starts with `signature`, one per line, comments removed. [CN] 以 `signature` 开头的方法的语句（去掉注释），每行一条。
function body(signature) {
  const start = lines.findIndex((line) => line.trim() === signature);
  assert.notEqual(start, -1, signature);
  const end = lines.findIndex((line, index) => index > start && line === '  }');
  return lines.slice(start + 1, end).map((line) => line.trim()).filter((line) => line !== '');
}

test('the comment stripper keeps a regex literal that holds slashes, and the code after it', () => {
  const source = "if (/^https?:\\/\\//.test(path)) { return 1; } // gone\nconst a = x / 2; /* gone */ const b = [/[/]*/g, '//kept'];";
  assert.equal(stripComments(source), "if (/^https?:\\/\\//.test(path)) { return 1; } \nconst a = x / 2;  const b = [/[/]*/g, '//kept'];");
});

test('cylReportBottomOverlayInset: a released controller returns first, and the arguments of the plan, the note and the key value', () => {
  assert.deepEqual(body('cylReportBottomOverlayInset(): void {'), [
    'if (this.cylInsetReleased) {',
    'return;',
    '}',
    'const inset = cylCoveredBottomInset(this.drawsPagesUnderTabBar, this.cylBarVisible(), this.cylPagesUnderTabBar(), this.cylBarHeight);',
    'const keyValue: number | undefined = AppStorage.has(CYLBottomOverlayInsetStorageKey) ? AppStorage.get<number>(CYLBottomOverlayInsetStorageKey) : undefined;',
    'const wasOwner: boolean = cylInsetOwners.some((owner: CYLInsetOwner): boolean => owner.id === this.cylInsetOwnerId);',
    'const plan = cylBottomInsetPlan(this.drawsPagesUnderTabBar, this.cylReportedBottomInset, keyValue, inset, wasOwner);',
    'this.cylReportedBottomInset = inset;',
    'cylInsetWriteCounter++;',
    'cylInsetOwners = cylInsetOwnersNote(cylInsetOwners, this.cylInsetOwnerId, inset, cylInsetWriteCounter, this.drawsPagesUnderTabBar);',
    'if (plan.writeKey) {',
    'AppStorage.setOrCreate<number>(CYLBottomOverlayInsetStorageKey, cylInsetKeyValue(this.drawsPagesUnderTabBar, keyValue, inset, cylInsetOwners));',
    '}',
    'if (plan.callCallback) {',
    'this.onBottomOverlayInsetChange?.(inset);',
    '}',
  ]);
});

test('the released flag starts false and only aboutToDisappear assigns it', () => {
  assert.equal(lines.filter((line) => line.trim() === 'private cylInsetReleased: boolean = false;').length, 1);
  // [EN] Counts `=` and the compound forms (`||=`, `??=`, `&&=`, ...). It does not see a braceless `if` or a `throw` above the flag; the statement order check below covers the code around it. [CN] 统计 `=` 及复合赋值（`||=`、`??=`、`&&=` 等）；看不到无花括号的 `if` 或标志之上的 `throw`，其周围的语句顺序由下面的检查覆盖。
  assert.equal(lines.join('\n').match(/cylInsetReleased\s*(?:\|\||&&|\?\?|[-+*/%&|^]|<<|>>>?)?=(?!=)/g)?.length, 1);
});

test('aboutToDisappear: the released flag is set before the release, and the release writes what it decides', () => {
  const statements = body('aboutToDisappear(): void {');
  const flag = statements.indexOf('this.cylInsetReleased = true;');
  // [EN] A `return` above the flag would leave it unset. [CN] 标志之前的 `return` 会使它不被设置。
  assert.deepEqual(statements.slice(0, flag).filter((statement) => /\breturn\b/.test(statement)), []);
  assert.deepEqual(statements.slice(flag), [
    'this.cylInsetReleased = true;',
    'const keyValue: number | undefined = AppStorage.has(CYLBottomOverlayInsetStorageKey) ? AppStorage.get<number>(CYLBottomOverlayInsetStorageKey) : undefined;',
    'const release: CYLInsetRelease = cylInsetOwnersRelease(cylInsetOwners, this.cylInsetOwnerId, keyValue);',
    'cylInsetOwners = release.owners;',
    'if (release.writeKey) {',
    'AppStorage.setOrCreate<number>(CYLBottomOverlayInsetStorageKey, release.value);',
    '}',
  ]);
});
