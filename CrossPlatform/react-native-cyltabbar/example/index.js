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

// UNVERIFIED (written 2026-12-07, never run): the standalone Remote Config demo, docs/Remote-Config-Example.md.
// Android: react-native run-android --main-component CYLRemoteConfigDemo
AppRegistry.registerComponent('CYLRemoteConfigDemo', () => () => (
  <SafeAreaProvider>
    <RemoteConfigDemo />
  </SafeAreaProvider>
));
