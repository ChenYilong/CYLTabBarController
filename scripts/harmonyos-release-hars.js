#!/usr/bin/env node
// [EN] Release path of the HarmonyOS HARs: `ohpm publish` rejects a package whose oh-package.json5 holds local `file:` dependencies
//      ("Local dependency cannot be configured in the package during release"). The source tree keeps them (developers and the
//      example build from the sibling folders); this script copies each built HAR to <outDir> and rewrites, inside the copy only,
//      every `file:../<folder>` dependency to the exact version of that folder's oh-package.json5. Nothing in the repository changes.
//
//      node scripts/harmonyos-release-hars.js <harmonyos-cyltabbar dir> <outDir> [folder ...]
//
//      The folders are the modules to release (default: cyltabbar and everything it depends on through `file:`). The script prints
//      one line per HAR, in publish order (lowest layer first): `<package name>@<version> <path of the rewritten HAR>`.
//      Exit 1 with the reason when a HAR is missing (build it first: Build > Build HAR(s), or hvigorw assembleHar), a `file:` target is
//      not a module of the folder, or the module versions are not all <expected> (env CYL_EXPECTED_VERSION, set by publish-platforms.sh;
//      cyldeallocblockexecutor is a separate library with its own version and is exempt).
// [CN] HarmonyOS HAR 的发布路径：`ohpm publish` 拒绝 oh-package.json5 中含本地 `file:` 依赖的包。源码保持不变（开发者和示例
//      从同级目录构建）；本脚本把每个已构建的 HAR 复制到 <outDir>，只在副本内把每个 `file:../<目录>` 依赖改写为该目录
//      oh-package.json5 中的精确版本。仓库内容不变。
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const [root, outDir, ...roots] = process.argv.slice(2);
if (!root || !outDir) { console.error('usage: harmonyos-release-hars.js <harmonyos-cyltabbar dir> <outDir> [folder ...]'); process.exit(2); }
const SEPARATE_VERSION = new Set(['cyldeallocblockexecutor']);
const expected = process.env.CYL_EXPECTED_VERSION || '';
const fail = (m) => { console.error('error: ' + m); process.exit(1); };
// A fixed tar path, not a PATH lookup (Sonar S4036): the system tar of Windows 10+ or of macOS / Linux.
const TAR = [path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe'), '/usr/bin/tar', '/bin/tar'].find((p) => fs.existsSync(p));
if (!TAR) fail('no system tar found (System32\\tar.exe, /usr/bin/tar or /bin/tar)');

// The oh-package.json5 files are plain JSON (no comments, no trailing commas); keep them so, this script reads them with JSON.parse.
const readPackage = (file) => JSON.parse(fs.readFileSync(file, 'utf8'));
const folderOf = (spec) => path.basename(spec.replace(/^file:/, ''));
const pkgs = {}; // folder -> { name, version, deps: [folder] }
const load = (folder) => {
  if (pkgs[folder]) return;
  const file = path.join(root, folder, 'oh-package.json5');
  if (!fs.existsSync(file)) fail(`"file:../${folder}" is not a module of ${root}`);
  const p = readPackage(file);
  const deps = Object.values(p.dependencies || {}).filter((v) => String(v).startsWith('file:')).map(folderOf);
  pkgs[folder] = { name: p.name, version: p.version, deps };
  deps.forEach(load);
};
(roots.length ? roots : ['cyltabbar']).forEach(load);

const order = [];
const visit = (folder) => { if (order.includes(folder)) return; pkgs[folder].deps.forEach(visit); order.push(folder); };
Object.keys(pkgs).forEach(visit);

for (const folder of order) {
  if (expected && !SEPARATE_VERSION.has(folder) && pkgs[folder].version !== expected) {
    fail(`${folder}/oh-package.json5 has version ${pkgs[folder].version}, not ${expected} (run scripts/release.sh bump)`);
  }
}

fs.mkdirSync(outDir, { recursive: true });
for (const folder of order) {
  const har = path.join(root, folder, 'build', 'default', 'outputs', 'default', `${folder}.har`);
  if (!fs.existsSync(har)) fail(`${har} does not exist: build the HARs first (DevEco Studio: Build > Build HAR(s), or hvigorw assembleHar)`);
  const work = fs.mkdtempSync(path.join(outDir, `${folder}-`));
  // Copy to plain names inside the work folder: GNU tar reads a path with "C:" as a host name, and a relative path fails across drives.
  fs.copyFileSync(har, path.join(work, 'in.har'));
  execFileSync(TAR, ['-xzf', 'in.har'], { cwd: work });
  const file = path.join(work, 'package', 'oh-package.json5');
  const p = readPackage(file);
  if (p.name !== pkgs[folder].name || p.version !== pkgs[folder].version) {
    fail(`${har} holds ${p.name}@${p.version} but ${folder}/oh-package.json5 says ${pkgs[folder].name}@${pkgs[folder].version}: the HAR is stale, build it again`);
  }
  for (const [name, spec] of Object.entries(p.dependencies || {})) {
    if (!String(spec).startsWith('file:')) continue;
    const target = folderOf(spec);
    if (!pkgs[target]) fail(`${folder}: "${name}": "${spec}" points at a folder that is not a module`);
    if (pkgs[target].name !== name) fail(`${folder}: dependency "${name}" points at ${target}, whose package name is "${pkgs[target].name}"`);
    p.dependencies[name] = pkgs[target].version;
  }
  if (JSON.stringify(p).includes('"file:')) fail(`${folder}: a file: entry is left outside "dependencies" (dynamicDependencies, devDependencies or overrides)`);
  fs.writeFileSync(file, JSON.stringify(p));
  const out = path.resolve(outDir, `${folder}.har`);
  execFileSync(TAR, ['-czf', 'out.har', 'package'], { cwd: work });
  fs.copyFileSync(path.join(work, 'out.har'), out);
  fs.rmSync(work, { recursive: true, force: true });
  console.log(`${pkgs[folder].name}@${pkgs[folder].version} ${out}`);
}
