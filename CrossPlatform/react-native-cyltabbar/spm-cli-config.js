// [EN] Prints the React Native CLI config for `npx react-native spm` (--config-command). The CLI finds the iOS folder by its `Podfile`,
//      and these examples have none (no CocoaPods), so `project.ios` is null: this adds it. Run from an example folder.
// [CN] 为 `npx react-native spm` 输出 React Native CLI 配置（--config-command）。CLI 靠 `Podfile` 定位 iOS 目录，而这些示例没有
//      （不使用 CocoaPods），`project.ios` 为 null：这里补上。在示例目录下运行。
const {execFileSync} = require('child_process');
const path = require('path');
const fs = require('fs');

const config = JSON.parse(
  execFileSync('npx', ['react-native', 'config'], {encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, stdio: ['ignore', 'pipe', 'ignore']}),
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
