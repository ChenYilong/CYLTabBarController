// [EN] Runs members of CYLTabBarController.ets in Node: their text is cut out, the types are stripped, and they are put on a plain object
//      whose fields and methods the test gives. So a test runs the library's own code and fails when its behavior changes. Not a test file.
// [CN] 在 Node 中运行 CYLTabBarController.ets 的成员：截取其源码、去掉类型后放到一个普通对象上，字段与方法由测试提供。测试运行的是本库代码本身，
//      行为改变即失败。不是测试文件。
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire, stripTypeScriptTypes } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const read = (name) => readFileSync(new URL(`../src/main/ets/${name}`, import.meta.url), 'utf8').replaceAll('\r', '');
const controller = read('CYLTabBarController.ets');

/**
 * [EN] The value of `result` after `code` has run with `globals` in scope. The code is loaded from a generated CommonJS file in a
 *      temporary directory that is removed at once.
 * [CN] 在 `globals` 可见的作用域中运行 `code` 后 `result` 的值。代码从临时目录中生成的 CommonJS 文件加载，该目录随即删除。
 */
function cylLoad(code, result, globals) {
  const names = Object.keys(globals);
  const invalid = names.find((name) => !/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name));
  if (invalid !== undefined) {
    throw new Error(`not a name: ${invalid}`);
  }
  const directory = mkdtempSync(join(tmpdir(), 'cyl-member-'));
  try {
    const file = join(directory, 'member.cjs');
    writeFileSync(file, `module.exports = function (globals) { const { ${names.join(', ')} } = globals;\n${code}\nreturn ${result}; };\n`);
    return createRequire(import.meta.url)(file)(globals);
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

/** [EN] The source of the member that starts with `head`. [CN] 以 `head` 开头的成员源码。 */
function cylMemberText(head) {
  const from = controller.indexOf(`\n  ${head}`);
  if (from < 0) {
    throw new Error(`no member ${head}`);
  }
  const arrow = controller.slice(from, controller.indexOf('\n', from + 1)).endsWith('=> {');
  const close = arrow ? '\n  };\n' : '\n  }\n';
  return controller.slice(from, controller.indexOf(close, from) + close.length);
}

/**
 * [EN] An object with the members `heads` of the controller. `fields` become its own properties, so they replace a member of the same
 *      name; `globals` are the names the code reads that are not on `this`.
 * [CN] 带有控制器成员 `heads` 的对象。`fields` 成为自身属性（覆盖同名成员）；`globals` 为代码中不在 `this` 上读取的名称。
 */
export function cylController(heads, fields, globals = {}) {
  const code = stripTypeScriptTypes(`class CYLUnderTest {${heads.map(cylMemberText).join('')}}`);
  return Object.assign(new (cylLoad(code, 'CYLUnderTest', globals))(), fields);
}

/** [EN] The exported functions `names` of an `.ets` file without ArkUI in them. [CN] 不含 ArkUI 的 `.ets` 文件中的导出函数。 */
export function cylEtsFunctions(file, names) {
  const code = stripTypeScriptTypes(read(file).replace(/^import .*$/gm, '').replace(/^export /gm, ''));
  return cylLoad(code, `{ ${names.join(', ')} }`, {});
}
