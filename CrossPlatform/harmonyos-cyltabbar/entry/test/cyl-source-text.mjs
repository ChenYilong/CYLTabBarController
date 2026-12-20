// [EN] Helper of the entry node tests (not a test file: `node --test <dir>/*.test.mjs` does not run it). `cylSourceCode(text, { blankStrings })`
//      returns the text of a TypeScript / ArkTS / JSON5 source with every `//` line comment and every block comment removed. A comment marker
//      inside a '...', "..." or `...` literal (for example `https://...`) is text, not a comment. With `blankStrings` the content of every
//      '...' and "..." literal is also removed, and so is the text part of a `...` literal, while its `${...}` expressions stay: what is left is
//      the code that runs, so a member name that only a displayed text mentions is not found. Regular expression literals are not recognised.
// [CN] 鸿蒙 entry Node 测试的辅助模块（不是测试文件：`node --test <dir>/*.test.mjs` 不会运行它）。`cylSourceCode(text, { blankStrings })` 返回
//      TypeScript / ArkTS / JSON5 源码去掉所有 `//` 行注释与块注释后的文本。'...'、"..." 或 `...` 字面量内部的注释符号（例如 `https://...`）是文本，不是注释。
//      传入 `blankStrings` 时，所有 '...' 与 "..." 字面量的内容、以及 `...` 字面量的文本部分也被去掉，其中的 `${...}` 表达式保留：剩下的是会运行的代码，
//      因此只在显示文字里出现的成员名不会被找到。不识别正则表达式字面量。
// [EN] Scanner state shared by the helpers below: the source `text`, the read position `i`, the result `out` and the `blank` flag (`blankStrings`).
// [CN] 下面各辅助函数共用的扫描状态：源码 `text`、读取位置 `i`、结果 `out` 与 `blank` 标志（即 `blankStrings`）。

// [EN] Skips a `//` comment up to, not including, the LF (`\n`) that ends its line; a CR before that LF is skipped with the comment. [CN] 跳过 `//` 注释，停在结束该行的 LF（`\n`）之前；LF 前的 CR 随注释一起被跳过。
function skipLineComment(s) {
  while (s.i < s.text.length && s.text[s.i] !== '\n') s.i++;
}

// [EN] Skips a block comment (to the end of the text when it is not closed) and keeps the LF (`\n`) characters inside it; a CR is dropped. [CN] 跳过块注释（未闭合时直到文本末尾），并保留其中的 LF（`\n`）；CR 被丢弃。
function skipBlockComment(s) {
  const end = s.text.indexOf('*/', s.i + 2);
  const stop = end < 0 ? s.text.length : end + 2;
  for (; s.i < stop; s.i++) if (s.text[s.i] === '\n') s.out += '\n';
}

// [EN] Copies the character at `i` (unless `blank`) and moves on by one. [CN] 复制 `i` 处的字符（`blank` 时不复制）并前进一位。
function copyChar(s) {
  if (!s.blank && s.i < s.text.length) s.out += s.text[s.i];
  s.i++;
}

// [EN] Copies a '...' or "..." literal that starts at `i`; it ends at the closing quote or at an LF (the LF is consumed, not copied; the CR of a CRLF is copied). [CN] 复制从 `i` 开始的 '...' 或 "..." 字面量；在闭合引号或 LF 处结束（LF 被消耗，不复制；CRLF 中的 CR 会被复制）。
function copyQuoted(s, quote) {
  s.out += quote;
  s.i++;
  while (s.i < s.text.length && s.text[s.i] !== quote && s.text[s.i] !== '\n') {
    if (s.text[s.i] === '\\') copyChar(s);
    copyChar(s);
  }
  if (s.i < s.text.length && s.text[s.i] === quote) s.out += quote;
  s.i++;
}

// [EN] Copies a `${...}` expression of a template literal: its code is scanned like any other code. [CN] 复制模板字面量中的 `${...}` 表达式：其中的代码与其他代码一样被扫描。
function copyTemplateExpression(s) {
  s.out += '${';
  s.i += 2;
  scanCode(s, true);
  s.out += '}';
}

// [EN] Copies one text character of a template literal; with `blank` only the LF (`\n`) characters stay. [CN] 复制模板字面量文本部分的一个字符；`blank` 时只保留 LF（`\n`）。
function copyTemplateText(s) {
  if (!s.blank || s.text[s.i] === '\n') s.out += s.text[s.i];
  s.i++;
}

// [EN] Copies a `...` literal that starts at `i`, including its `${...}` expressions. [CN] 复制从 `i` 开始的 `...` 字面量，包括其中的 `${...}` 表达式。
function copyTemplate(s) {
  s.out += '`';
  s.i++;
  while (s.i < s.text.length && s.text[s.i] !== '`') {
    if (s.text[s.i] === '\\') {
      copyChar(s);
      copyChar(s);
    } else if (s.text[s.i] === '$' && s.text[s.i + 1] === '{') {
      copyTemplateExpression(s);
    } else {
      copyTemplateText(s);
    }
  }
  s.out += '`';
  s.i++;
}

// [EN] Change of the `{` nesting depth caused by `c`. [CN] 字符 `c` 引起的 `{` 嵌套深度变化。
function braceDelta(c) {
  if (c === '{') return 1;
  return c === '}' ? -1 : 0;
}

// [EN] Reads code from `i` until the end, or until the `}` that closes a `${` when `inTemplate`. [CN] 从 `i` 读取代码直到末尾，或在 `inTemplate` 时直到闭合 `${` 的 `}`。
function scanCode(s, inTemplate) {
  let depth = 0;
  while (s.i < s.text.length) {
    const c = s.text[s.i];
    const next = s.text[s.i + 1];
    if (c === '/' && next === '/') {
      skipLineComment(s);
    } else if (c === '/' && next === '*') {
      skipBlockComment(s);
    } else if (c === "'" || c === '"') {
      copyQuoted(s, c);
    } else if (c === '`') {
      copyTemplate(s);
    } else if (inTemplate && c === '}' && depth === 0) {
      s.i++;
      return;
    } else {
      depth += braceDelta(c);
      s.out += c;
      s.i++;
    }
  }
}

export function cylSourceCode(text, { blankStrings = false } = {}) {
  const state = { text, i: 0, out: '', blank: blankStrings };
  scanCode(state, false);
  return state.out;
}
