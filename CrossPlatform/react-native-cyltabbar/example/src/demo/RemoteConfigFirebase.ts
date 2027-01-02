/**
 * The Firebase SDK source of the Remote Config demo (RemoteConfigDemo.tsx): React Native Firebase (`@react-native-firebase/app` and
 * `@react-native-firebase/remote-config`, modular API of v27), in this example only; the react-native-cyltabbar package never depends on Firebase
 * (scripts/check-core-without-firebase.py checks it). Firebase is configured by android/app/google-services.json, which is never committed
 * (.gitignore). Without it (no default app), or without the native module (Jest), there is no source and the demo uses its fake server.
 * The modules are required lazily so that this file loads everywhere. Not run on a device yet (no google-services.json on the Windows machine).
 * On iOS, React Native Firebase is not linked (its Swift and Objective-C sources cannot go through React Native's Swift Package Manager
 * autolinking, and the example has no Podfile): the app's own module `CYLFirebaseRemoteConfig` (ios/CyltabbarExample/CYLFirebaseRemoteConfig.swift)
 * calls the Firebase Apple SDK, configured by ios/CyltabbarExample/GoogleService-Info.plist (never committed either).
 *
 * Remote Config 演示（RemoteConfigDemo.tsx）的 Firebase SDK 来源：React Native Firebase（`@react-native-firebase/app` 与
 * `@react-native-firebase/remote-config`，v27 的 modular API），只在本示例中；react-native-cyltabbar 包从不依赖 Firebase
 * （scripts/check-core-without-firebase.py 负责检查）。Firebase 由 android/app/google-services.json 配置，该文件从不提交（.gitignore）。
 * 没有它（没有默认 App）或没有原生模块（Jest）时没有该来源，演示使用 fake 服务器。模块按需加载，因此本文件在任何环境都能加载。尚未在设备上运行
 * （Windows 机器上没有 google-services.json）。iOS 上不链接 React Native Firebase（它的 Swift 与 Objective-C 源码无法通过 React Native 的
 * Swift Package Manager 自动链接，而本示例没有 Podfile）：由 App 自带的模块 `CYLFirebaseRemoteConfig`（ios/CyltabbarExample/CYLFirebaseRemoteConfig.swift）
 * 调用 Firebase Apple SDK，由 ios/CyltabbarExample/GoogleService-Info.plist（同样从不提交）配置。
 */

/** [EN] What the demo needs of a Remote Config value. [CN] 演示需要的 Remote Config 值的部分。 */
export interface RemoteValue {
  asString(): string;
  getSource(): string;
}

/** [EN] The Firebase SDK source. [CN] Firebase SDK 来源。 */
export interface FirebaseSource {
  /** [EN] Fetches, activates and returns the remote values. [CN] 拉取、激活并返回远程值。 */
  fetch(): Promise<Record<string, string>>;
  /** [EN] Calls `onUpdate` for each version published in the console (real-time); returns the unsubscribe. [CN] 控制台每发布一个版本调用一次 `onUpdate`（实时）；返回取消订阅函数。 */
  listen(onUpdate: () => void): () => void;
}

/**
 * [EN] The values the server sent (source "remote"), as text. Nothing published is an error, so the defaults stay (as on Android and iOS).
 * [CN] 服务器下发的值（来源为 "remote"），均为文本。没有发布任何内容时抛出错误，使默认值保持不变（与 Android、iOS 相同）。
 */
export function remoteValuesOf(all: Record<string, RemoteValue>): Record<string, string> {
  const values: Record<string, string> = {};
  for (const [key, value] of Object.entries(all)) {
    if (value.getSource() === 'remote') values[key] = value.asString();
  }
  if (Object.keys(values).length === 0) throw new Error('Remote Config returned no values (nothing published).');
  return values;
}

type RemoteConfigModule = {
  getRemoteConfig(): { settings: { minimumFetchIntervalMillis: number; fetchTimeoutMillis: number } };
  fetchAndActivate(config: unknown): Promise<boolean>;
  getAll(config: unknown): Record<string, RemoteValue>;
  onConfigUpdate(config: unknown, observer: { next: () => void; error: (error: unknown) => void; complete: () => void }): () => void;
};

/**
 * [EN] The source when Firebase is configured, else undefined. `getApp()` throws without a default app (no google-services.json).
 * [CN] 已配置 Firebase 时返回该来源，否则为 undefined。没有默认 App（没有 google-services.json）时 `getApp()` 抛出错误。
 */
/** [EN] The iOS app's module (CYLFirebaseRemoteConfig.swift). [CN] iOS App 自带的模块（CYLFirebaseRemoteConfig.swift）。 */
type IosFirebaseModule = {
  isConfigured(): boolean;
  fetchAndActivate(minimumFetchIntervalSeconds: number, timeoutSeconds: number): Promise<Record<string, string>>;
  startListening(): void;
  stopListening(): void;
};

/**
 * [EN] The source on iOS, through the app's module; undefined without the module (Jest) or without a configured default app.
 * [CN] iOS 上的来源，经由 App 自带的模块；没有该模块（Jest）或没有配置默认 App 时为 undefined。
 */
export function iosFirebaseSourceIfConfigured(native: IosFirebaseModule | undefined, emitter?: {
  addListener(event: string, listener: (body: { message?: string }) => void): { remove(): void };
}): FirebaseSource | undefined {
  if (!native) {
    console.info('CYLRemoteConfigDemo: no Firebase SDK source (no CYLFirebaseRemoteConfig module)');
    return undefined;
  }
  if (!native.isConfigured()) {
    console.info('CYLRemoteConfigDemo: no Firebase SDK source (no default app: GoogleService-Info.plist missing)');
    return undefined;
  }
  return {
    fetch: async () => {
      const values = await native.fetchAndActivate(__DEV__ ? 0 : 3600, 30);
      if (Object.keys(values).length === 0) throw new Error('Remote Config returned no values (nothing published).');
      return values;
    },
    listen: (onUpdate) => {
      const update = emitter?.addListener('CYLRemoteConfigUpdate', () => onUpdate());
      const failure = emitter?.addListener('CYLRemoteConfigUpdateError', (body) =>
        console.warn(`CYLRemoteConfigDemo: real-time ${body.message ?? ''}`),
      );
      native.startListening();
      return () => {
        native.stopListening();
        update?.remove();
        failure?.remove();
      };
    },
  };
}

export function firebaseSourceIfConfigured(): FirebaseSource | undefined {
  try {
    const { NativeEventEmitter, NativeModules, Platform } = require('react-native') as typeof import('react-native');
    if (Platform.OS === 'ios') {
      const native = NativeModules.CYLFirebaseRemoteConfig as IosFirebaseModule | undefined;
      return iosFirebaseSourceIfConfigured(native, native ? new NativeEventEmitter(native as never) : undefined);
    }
    const app = require('@react-native-firebase/app') as { getApp(): unknown };
    const remote = require('@react-native-firebase/remote-config') as RemoteConfigModule;
    app.getApp();
    const config = remote.getRemoteConfig();
    // [EN] 0 lets the demo's button fetch at once in development; Firebase recommends an hour or more in a released app. [CN] 开发时为 0，让按钮立即拉取；Firebase 建议正式 App 使用一小时或以上。
    config.settings = { minimumFetchIntervalMillis: __DEV__ ? 0 : 3_600_000, fetchTimeoutMillis: 30_000 };
    return {
      fetch: async () => {
        await remote.fetchAndActivate(config);
        return remoteValuesOf(remote.getAll(config));
      },
      listen: (onUpdate) =>
        remote.onConfigUpdate(config, {
          next: onUpdate,
          error: (error) => console.warn(`CYLRemoteConfigDemo: real-time ${String(error)}`),
          complete: () => {},
        }),
    };
  } catch (error) {
    console.info(`CYLRemoteConfigDemo: no Firebase SDK source (${error instanceof Error ? error.message : String(error)})`);
    return undefined;
  }
}
