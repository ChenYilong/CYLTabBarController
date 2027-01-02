const path = require('node:path');
const pkg = require('../package.json');

module.exports = {
  dependencies: {
    [pkg.name]: {
      root: path.join(__dirname, '..'),
      platforms: {
        // Codegen script incorrectly fails without this
        // So we explicitly specify the platforms with empty object
        ios: {},
        android: {},
      },
    },
    // [EN] React Native Firebase on Android only. Its iOS sources mix Swift and Objective-C in one target, which React Native's Swift
    //      Package Manager autolinking refuses (`npx react-native spm update`), and this example has no Podfile. On iOS the demo fetches
    //      through the app's own bridge to the Firebase Apple SDK (ios/CyltabbarExample/CYLFirebaseRemoteConfig.swift).
    // [CN] React Native Firebase 只用于 Android。它的 iOS 源码在同一 target 中混合 Swift 与 Objective-C，React Native 的 Swift Package Manager
    //      自动链接（`npx react-native spm update`）不支持，而本示例没有 Podfile。iOS 上演示通过 App 自带的桥接调用 Firebase Apple SDK
    //      （ios/CyltabbarExample/CYLFirebaseRemoteConfig.swift）。
    '@react-native-firebase/app': { platforms: { ios: null } },
    '@react-native-firebase/analytics': { platforms: { ios: null } },
    '@react-native-firebase/remote-config': { platforms: { ios: null } },
  },
};
