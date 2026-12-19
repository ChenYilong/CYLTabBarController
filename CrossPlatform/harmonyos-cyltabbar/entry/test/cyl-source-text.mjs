// [EN] Helper of the entry node tests (not a test file: `node --test <dir>/*.test.mjs` does not run it). `cylSourceCode(text, { blankStrings })`
//      returns the text of a TypeScript / ArkTS / JSON5 source with every `//` line comment and every block comment removed. A comment marker
//      inside a '...', "..." or `...` literal (for example `https://...`) is text, not a comment. With `blankStrings` the content of every
//      '...' and "..." literal is also removed, and so is the text part of a `...` literal, while its `${...}` expressions stay: what is left is
//      the code that runs, so a member name that only a displayed text mentions is not found. Regular expression literals are not recognised.
// [CN] 鸿蒙 entry Node 测试的辅助模块（不是测试文件：`node --test <dir>/*.test.mjs` 不会运行它）。`cylSourceCode(text, { blankStrings })` 返回
//      TypeScript / ArkTS / JSON5 源码去掉所有 `//` 行注释与块注释后的文本。'...'、"..." 或 `...` 字面量内部的注释符号（例如 `https://...`）是文本，不是注释。
//      传入 `blankStrings` 时，所有 '...' 与 "..." 字面量的内容、以及 `...` 字面量的文本部分也被去掉，其中的 `${...}` 表达式保留：剩下的是会运行的代码，
//      因此只在显示文字里出现的成员名不会被找到。不识别正则表达式字面量。
export function cylSourceCode(text, { blankStrings = false } = {}) {
  let out = '';
  let i = 0;
  // [EN] Reads code from `i` until the end, or until the `}` that closes a `${` when `inTemplate`. [CN] 从 `i` 读取代码直到末尾，或在 `inTemplate` 时直到闭合 `${` 的 `}`。
  const code = (inTemplate) => {
    let depth = 0;
    while (i < text.length) {
      const c = text[i];
      const next = text[i + 1];
      if (c === '/' && next === '/') {
        while (i < text.length && text[i] !== '\n') i++;
      } else if (c === '/' && next === '*') {
        const end = text.indexOf('*/', i + 2);
        const stop = end < 0 ? text.length : end + 2;
        for (; i < stop; i++) if (text[i] === '\n') out += '\n';
      } else if (c === "'" || c === '"') {
        out += c;
        i++;
        while (i < text.length && text[i] !== c && text[i] !== '\n') {
          if (text[i] === '\\') {
            if (!blankStrings) out += text[i];
            i++;
          }
          if (!blankStrings && i < text.length) out += text[i];
          i++;
        }
        if (i < text.length && text[i] === c) out += c;
        i++;
      } else if (c === '`') {
        out += c;
        i++;
        while (i < text.length && text[i] !== '`') {
          if (text[i] === '\\') {
            if (!blankStrings) out += text[i];
            i++;
            if (!blankStrings && i < text.length) out += text[i];
            i++;
          } else if (text[i] === '$' && text[i + 1] === '{') {
            out += '${';
            i += 2;
            code(true);
            out += '}';
          } else {
            if (!blankStrings || text[i] === '\n') out += text[i];
            i++;
          }
        }
        out += '`';
        i++;
      } else if (inTemplate && c === '}' && depth === 0) {
        i++;
        return;
      } else {
        if (c === '{') depth++;
        if (c === '}') depth--;
        out += c;
        i++;
      }
    }
  };
  code(false);
  return out;
}
