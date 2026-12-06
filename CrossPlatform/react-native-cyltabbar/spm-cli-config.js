// [EN] Prints the React Native CLI config for `npx react-native spm` (--config-command). The CLI finds the iOS folder by its `Podfile`,
//      and these examples have none (no CocoaPods), so `project.ios` is null: this adds it. Run from an example folder.
// [CN] 为 `npx react-native spm` 输出 React Native CLI 配置（--config-command）。CLI 靠 `Podfile` 定位 iOS 目录，而这些示例没有
//      （不使用 CocoaPods），`project.ios` 为 null：这里补上。在示例目录下运行。
const {execFileSync} = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');

// [EN] The CLI runs through this Node binary and the example's own react-native/cli.js, not through `npx` found on PATH.
// [CN] 用当前 Node 可执行文件运行示例自己的 react-native/cli.js，而不是从 PATH 中查找 `npx`。
// [EN] `react-native/cli.js` is not in the package's `exports`, so it is found next to its package.json.
// [CN] `react-native/cli.js` 不在该包的 `exports` 中，因此通过其 package.json 所在目录定位。
const cli = path.join(path.dirname(require.resolve('react-native/package.json', {paths: [process.cwd()]})), 'cli.js');
const config = JSON.parse(
  execFileSync(process.execPath, [cli, 'config'], {encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, stdio: ['ignore', 'pipe', 'ignore']}),
);
const sourceDir = path.join(process.cwd(), 'ios');
const xcodeproj = fs.readdirSync(sourceDir).find(name => name.endsWith('.xcodeproj'));
config.project.ios = {
  sourceDir,
  xcodeProject: xcodeproj ? {name: xcodeproj, path: '.', isWorkspace: false} : null,
  automaticPodsInstallation: false,
  assets: [],
};
process.stdout.write(JSON.stringify(config));
