// [EN] Shared by the source guards: a source file without `//` and `/* */` comments, so a commented-out copy of code satisfies nothing. String and regex
//      literals are matched first and kept (a `/` starts a regex only where an operand can start); the line breaks of a block comment stay.
//      Limit: a regex literal after `)` or `}` is read as division, and a template literal with a nested backtick is not understood.
// [CN] 共用于源码守卫：去掉 `//` 与 `/* */` 注释的源文件，使注释掉的代码副本无法满足检查。先匹配并保留字符串与正则字面量（只有能开始操作数的位置上的 `/` 才开始正则），保留块注释中的换行。
//      限制：跟在 `)` 或 `}` 之后的正则字面量会被当作除法；含嵌套反引号的模板字面量不被理解。
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire, stripTypeScriptTypes } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export function stripComments(source) {
  const token = /('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`(?:\\.|[^`\\])*`|(?<=(?:^|[(,=:[!&|?{};]|\breturn)[ \t]*)\/(?![/*])(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n[])+\/[a-z]*)|\/\/[^\n]*|\/\*[\s\S]*?\*\//gm;
  return source.replace(token, (match, literal) => literal ?? match.replace(/[^\n]/g, ''));
}

// [EN] The source file under `src/main/ets`, comments removed, as trimmed lines. [CN] `src/main/ets` 下的源文件（去掉注释），按行并去掉行尾空白。
export function sourceLines(name) {
  return stripComments(readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8')).split(/\r?\n/).map((line) => line.trimEnd());
}

// [EN] Some methods of the controller as a class that Node can run: each `signature` is the first line of a method, copied from the source with the types removed. `globals` are the names the methods use from
//      outside the class (functions, enums, `Date`). The caller sets the fields. The class is loaded from a generated CommonJS file in a temporary directory that is removed at once. Methods with `@Builder` or ArkUI calls cannot be taken.
// [CN] 把控制器的若干方法作为 Node 可以运行的类：每个 `signature` 是方法的第一行，从源码复制并去掉类型。`globals` 是方法使用的类外名称（函数、枚举、`Date`）。字段由调用方设置。类从临时目录中生成的 CommonJS 文件加载，该目录随即删除。带 `@Builder` 或 ArkUI 调用的方法不能这样取出。
export function controllerClass(signatures, globals) {
  const lines = sourceLines('CYLTabBarController.ets');
  const methods = signatures.map((signature) => {
    const start = lines.indexOf(`  ${signature}`);
    const end = lines.indexOf('  }', start);
    if (start === -1 || end === -1) {
      throw new Error(`no method: ${signature}`);
    }
    return lines.slice(start, end + 1).join('\n');
  });
  const code = stripTypeScriptTypes(`class Controller {\n${methods.join('\n')}\n}`);
  const names = Object.keys(globals);
  const invalid = names.find((name) => !/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name));
  if (invalid !== undefined) {
    throw new Error(`not a name: ${invalid}`);
  }
  const directory = mkdtempSync(join(tmpdir(), 'cyl-controller-'));
  try {
    const file = join(directory, 'controller.cjs');
    writeFileSync(file, `module.exports = function (globals) { const { ${names.join(', ')} } = globals;\n${code}\nreturn Controller; };\n`);
    return createRequire(import.meta.url)(file)(globals);
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

// [EN] The names of the attribute calls in `code` that paint or blur behind or over a component, in order (ArkUI's common attributes); white space around the dot and before the bracket does not hide one.
// [CN] `code` 中在组件之后或之上绘制或模糊的属性调用的名称（ArkUI 通用属性），按出现顺序；点号周围与括号之前的空白不会使其漏掉。
export function fillCalls(code) {
  return [...code.matchAll(/\.\s*(background\w*|foreground\w*|backdropBlur|linearGradient\w*|radialGradient|sweepGradient|overlay|colorBlend|visualEffect|systemBarEffect)\s*\(/g)].map((match) => match[1]);
}
