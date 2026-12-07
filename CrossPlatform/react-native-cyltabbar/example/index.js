import { AppRegistry } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import App from './src/App';
import { RemoteConfigDemo } from './src/demo/RemoteConfigDemo';
import { name as appName } from './app.json';

AppRegistry.registerComponent(appName, () => () => (
  <SafeAreaProvider>
    <App />
  </SafeAreaProvider>
));

// Verified 2026-12-07 on the Android x86_64 emulator (registered under the app's own name for the check); not run on iOS: the standalone Remote Config demo, docs/Remote-Config-Example.md.
// Android: react-native run-android --main-component CYLRemoteConfigDemo
AppRegistry.registerComponent('CYLRemoteConfigDemo', () => () => (
  <SafeAreaProvider>
    <RemoteConfigDemo />
  </SafeAreaProvider>
));
