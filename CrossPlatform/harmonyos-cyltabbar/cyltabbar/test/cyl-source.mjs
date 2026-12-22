// [EN] Shared by the source guards: a source file without `//` and `/* */` comments, so a commented-out copy of code satisfies nothing. String and regex
//      literals are matched first and kept (a `/` starts a regex only where an operand can start); the line breaks of a block comment stay.
//      Limit: a regex literal after `)` or `}` is read as division, and a template literal with a nested backtick is not understood.
// [CN] 共用于源码守卫：去掉 `//` 与 `/* */` 注释的源文件，使注释掉的代码副本无法满足检查。先匹配并保留字符串与正则字面量（只有能开始操作数的位置上的 `/` 才开始正则），保留块注释中的换行。
//      限制：跟在 `)` 或 `}` 之后的正则字面量会被当作除法；含嵌套反引号的模板字面量不被理解。
import { readFileSync } from 'node:fs';

export function stripComments(source) {
  const token = /('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`(?:\\.|[^`\\])*`|(?<=(?:^|[(,=:[!&|?{};]|\breturn)[ \t]*)\/(?![/*])(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n[])+\/[a-z]*)|\/\/[^\n]*|\/\*[\s\S]*?\*\//gm;
  return source.replace(token, (match, literal) => literal ?? match.replace(/[^\n]/g, ''));
}

// [EN] The source file under `src/main/ets`, comments removed, as trimmed lines. [CN] `src/main/ets` 下的源文件（去掉注释），按行并去掉行尾空白。
export function sourceLines(name) {
  return stripComments(readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8')).split(/\r?\n/).map((line) => line.trimEnd());
}
