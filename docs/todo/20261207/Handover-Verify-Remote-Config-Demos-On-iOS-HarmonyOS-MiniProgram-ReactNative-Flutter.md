# Handover (week 1 of December 2026): verify the Remote Config demos on iOS, HarmonyOS, the mini program, React Native and Flutter

<!-- bound-classes: none -->

Written 2026-12-07 (Windows session, non-iOS platforms). English only, on purpose.
Folder name rule: year + month + week of month, week = ceil(day / 7). 7 December 2026 is week 1, so `20261207`.

- Branch: https://github.com/ChenYilong/CYLTabBarController/tree/feat/firebase-remote-config (PR #813)
- Background and the secrets: [Remote-Config-Example.md](../../Remote-Config-Example.md)
- Android is the verified twin: `Example-Android/example-remoteconfig`, workflow run 47758639010 got `source=FirebaseRest remote=true` on an emulator.
- **Everything below was written statically and never built or run on its platform.** Every new file says so in its header. The only things run on Windows are listed in section 6.

## 0. The skin demo (2026-12-08): the design every platform follows next

Android has it, verified on an emulator (commit "Remote Config skin demo with the iOS skins and a fake Remote Config server"). The iOS example already owns the skins (`CYLDemoTheme`, 17 of them); only the trigger changes.

| Item | Rule |
|:---|:---|
| What it shows | Remote Config changes how the app looks without a release. The remote parameter `CYLTabBarControllerThemeIdentifier` (STRING) names the skin (`Default`, `Grapefruit`, ..., `Network`, or `campaign`, a skin the app never shipped, built from the colors in the remote `CYLTabBarControllerThemes`). `CYLDemoThemeFollowsSystem` (BOOLEAN) makes dark mode pick `Dark`. |
| The picker | The iOS theme picker must no longer set the theme. It becomes a "fake console" that only publishes to the fake server; the app changes when it fetches and activates. |
| Fake server | Android: `FakeRemoteConfigBackend` (own SharedPreferences, seeded from `template.json`; version, 600 ms latency, offline switch, real-time notification) and `FakeServer`, a `CYLRemoteConfigSource`. iOS: the same, in `UserDefaults`, as a `CYLRemoteConfigSource`. Show `server v<n> skin=... | app v<m> skin=...` so the gap is visible. |
| Client | Defaults, a fetched slot, an activated slot (persisted), a 3 s minimum fetch interval for button fetches (not for real-time ones). |
| Three ways | A. at launch: the last activated values decide the skin before the first frame; B. live ("Fetch & apply now" or a real-time update): activated at once, no restart, no new tab bar; C. at the next launch: stored, activated at the next cold start. |
| Result line | `source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`; the Android check script requires `skin=` after a `live` launch. |
| Driving it from a script (Android) | Launch extras `CYLFakePublish=<skin>`, `CYLFakeOffline=true`; `adb shell am broadcast -a com.cyl.tabbar.example.remoteconfig.FAKE_PUBLISH -p com.cyl.tabbar.example.remoteconfig --es skin Christmas [--es follows true] [--es offline true]`. iOS: launch arguments in the style of `CYLDemoThemeSwitchTo`. |
| Template | `template.json` is unchanged (`campaign`, the remote-only skin, plus the items for the other platforms); the five copies stay identical. |
| Verified on Android | Fresh install `skin=Default`; live publish Christmas without a restart (same process id) from a broadcast and from the on-screen button; `server v3 | app v2` with real-time off; next-launch activation; offline keeps the skin and shows the error; throttle; follow system (dark mode gives Dark, back to the chosen skin); Network skin ("★" prefix, downloaded icons); Reset; the check script; 15 unit tests. |
| iOS (done 2026-12-08, macOS) | Ported and verified in `Example-Swift`: `CYLRemoteConfigSkinDemo.swift` (fake server, store, remote skins) and `CYLRemoteConfigSkinPage.swift` (ClassifyMenu tag list). Launch arguments: `-CYLFakePublish <skin>` (with `-CYLFakeFollows YES\|NO`), `-CYLFakeOffline YES\|NO`, `-CYLRemoteConfigMode live\|pending`. Results: [Remote-Config-Example.md](../../Remote-Config-Example.md), the iOS "Verified" row. The package wiring (symlink + `CYLDemoLottieTrait`) is in [examples.md](../../instructions/examples.md). |
| Badges (2026-12-09, Windows) | Remote Config also delivers a fixed badge: the template's items give `message` `CYLTabBarItemBadgeValue` `"NEW"` and `me` `"dot"` (all five copies). The demos take only the badge keys of the remote items, by identifier. A. at launch: the badges are put into the configuration, and the library's new configuration keys show them; B. live: Android `updateTabBarItemAtIndex` with the badge keys, HarmonyOS updates the `CYLBadge` objects the controller already draws, the mini program hands a new configuration (the core applies badges once per configuration content); C. next launch. Console section "Publish a badge on Message" (NEW, dot, 12, none); scripts: `CYLFakeBadge=<value>` / `--es badge <value>` (Android). Log line after every apply: `badges=message:NEW me:dot`. The library side: [Configuration-File.md](../../Configuration-File.md), "Setting badges at initialization". |
| Plus button (2026-12-09, Android) | The Android skin demo now has a plus button (`CYLTabBarControllerPlusButton` in `default_configuration.json`, context `CYLRemoteConfigSkinDemo`), so a holiday skin's last icon is shown on it as in the iOS example (`DemoTheme.cyl_customizeTabBarController`); a tap raises its badge (`DemoPlusButtonBadge`). |
| Not done | HarmonyOS, the mini program, Flutter and React Native skin demos: being ported on 2026-12-09 (see the commit that follows this one and [Remote-Config-Example.md](../../Remote-Config-Example.md)); their skin catalogs to start from: Flutter `example/lib/cyl_skins.dart`, HarmonyOS `entry/src/main/ets/demo/DemoThemes.ets`. iOS: the badge keys (Mac session). |

## 1. The contract every demo follows

| Item | Rule |
|:---|:---|
| Sources | Template in the app (`BundledTemplate`), https template (`TemplateUrl`), Firebase REST (`FirebaseRest`; iOS and Android only). |
| Template | One source of truth: `Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json`. Run `scripts/check-remote-config-template.sh` after editing any copy. |
| Defaults | Three tabs `home`, `message`, `me` with titles `Local Home`, `Local Message`, `Local Me`. A good run turns them into `Remote Home`, `Remote Message`, `Remote Me`. |
| Result line | `source=<name> remote=<true or false> error=<message or null>`, in the platform's log; the mini program, React Native and Flutter also show it on screen. |
| Acceptance | `remote=true`. Where Firebase REST applies (iOS): `source=FirebaseRest`. |
| Secrets | Never in a file. iOS reads them from the process environment. |

## 2. Owner preconditions (not waited on)

| Item | What to check |
|:---|:---|
| Template published | Already true (run 47758639010 published it). Check the Remote Config page of project `chenyilong1010` if in doubt. |
| iOS app of `CYL_FIREBASE_APP_ID_IOS` | Its bundle ID must be `WeMadeCode.CYLTabBarController-Swift` (the bundle ID of `Example-Swift`), or pass the real one as `CYL_FIREBASE_BUNDLE_ID`. A mismatch gives HTTP 403 or 400 from Firebase REST. |
| API key restrictions | [Remote-Config-Example.md](../../Remote-Config-Example.md) suggests limiting the API key to the Android package. A key limited to Android only answers HTTP 403 to the iOS request: add the iOS bundle ID to the key's allowed iOS apps, or test iOS with `CYL_REMOTE_CONFIG_TEMPLATE_URL` first. |
| Network | GitHub raw (`raw.githubusercontent.com`) must be reachable for the https template rows. |

## 3. Per platform: build, launch, expected line

### iOS (`Example-Swift`, files in `Example-Shared/RemoteConfigDemo/`)

| Step | Command or fact |
|:---|:---|
| Build | `xcodebuild build -project Example-Swift/CYLTabBarController-Swift.xcodeproj -scheme CYLTabBarController-Swift -destination 'platform=iOS Simulator,name=iPhone 16' -derivedDataPath build/remote-config-ios CODE_SIGNING_ALLOWED=NO` |
| Launch, bundled template | `SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1 xcrun simctl launch --console-pty booted WeMadeCode.CYLTabBarController-Swift` |
| Launch, Firebase REST | Add `SIMCTL_CHILD_CYL_FIREBASE_PROJECT_ID=chenyilong1010 SIMCTL_CHILD_CYL_FIREBASE_API_KEY=… SIMCTL_CHILD_CYL_FIREBASE_APP_ID_IOS=…` (and `SIMCTL_CHILD_CYL_FIREBASE_BUNDLE_ID=…` if needed). |
| Launch, https template | Add `SIMCTL_CHILD_CYL_REMOTE_CONFIG_TEMPLATE_URL=https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/feat/firebase-remote-config/Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json` |
| One command | `scripts/remote-config-example-check-ios.sh` does build, install, launch and the check, with the same variables (without the prefix). |
| Expected | `CYLRemoteConfigDemo: source=BundledTemplate remote=true error=null` (and `source=FirebaseRest` / `TemplateUrl` for the others); the tab titles read `Remote …`. |

**Top risk: the project file was edited by hand on Windows.** `Example-Swift/CYLTabBarController-Swift.xcodeproj/project.pbxproj` got three file references (ids `C1A5CE0E2E00000000FC01…03` with suffix `B1` / `B2`), added to the main group, the Sources phase (two Swift files) and the Resources phase (`template.json`). If Xcode reports a damaged project or a missing file, remove those twelve lines and add the three files from `Example-Shared/RemoteConfigDemo/` in Xcode instead; nothing else depends on the ids. The other risks, in order: Swift 6 concurrency warnings in the two Swift files, and the unverified REST call (below).

| Unverified detail | Why it may differ |
|:---|:---|
| REST request for iOS | Sent with header `X-Ios-Bundle-Identifier`, body `packageName` = bundle ID, `appId` = the iOS app. The Android request was verified; the iOS one only mirrors it. |
| `CYLTabBarController.configuration(withRemoteConfigValues:)` | Exists in the library (`CYLTabBarController+CYLConfiguration.swift`), has a unit test, but this demo is its first caller in an app. |
| Defaults and pages | The demo registers its own three pages with `CYLTabBarPageRegistry.shared` before building. |

### HarmonyOS (`CrossPlatform/harmonyos-cyltabbar`)

| Step | Command or fact |
|:---|:---|
| Build and run | Open in DevEco Studio and run `entry` on a device or emulator (the project's usual way). |
| Launch | In the demo list, scroll to the rows **Remote Config (template in the app)** and **Remote Config (https template)**. |
| Where to read the line | hilog, tag `CYLRemoteConfigDemo` (for example `hdc hilog | grep CYLRemoteConfigDemo`); the same line is under the tab title. |
| Expected | `source=BundledTemplate remote=true error=null`, or `source=TemplateUrl remote=true error=null`. |
| Already run (Windows, 2026-12-07) | `scripts/harmonyos-build.sh`: hvigor BUILD SUCCESSFUL; HAP installed on the Mate 70 Pro emulator; both rows gave the expected hilog line and the screen showed three `Remote …` tabs. |

### WeChat mini program (`CrossPlatform/wechat-miniprogram-cyltabbar/example`)

| Step | Command or fact |
|:---|:---|
| Build | `npm install` and "Tools > Build npm" in DevTools, as for the other examples. |
| Launch | Compile mode, page `pages/remote-config/index`. For the https template add the query `templateUrl=https%3A%2F%2Fraw.githubusercontent.com%2F…%2Ftemplate.json`, and tick "do not verify legal domains" in DevTools. |
| Expected | Console `CYLRemoteConfigDemo: source=BundledTemplate remote=true error=null`; the page shows the same line and the title `Remote Home`. |
| Already run | The page logic under node with stubs (`remote=true`, and `cylReadConfiguration` reads three `Remote …` tabs). Not run: the page itself in DevTools. |

### React Native (`CrossPlatform/react-native-cyltabbar/example`)

| Step | Command or fact |
|:---|:---|
| Android | `npx react-native run-android --main-component CYLRemoteConfigDemo` |
| iOS | The iOS app delegate has a fixed module name; temporarily register `CYLRemoteConfigDemo` as the main component or change the module name to `CYLRemoteConfigDemo`. |
| Expected | The screen shows `source=BundledTemplate remote=true error=null` and the tab titles become `Remote …`. The buttons repeat it for the https template. |
| Already run (Windows, 2026-12-07) | `tsc` passes; `example/src/demo/__tests__/RemoteConfigDemo.test.ts` 4 Jest tests pass; Gradle `assembleDebug` (x86_64, NDK 28.2, `-PcylAndroidRoot` the repo's Example-Android) and Metro on the Android emulator: both buttons gave the expected line and the tabs became `Remote …`. The demo was registered under the app's own component name for the check. Not run: the `--main-component` flag, iOS. |

### Flutter (`CrossPlatform/flutter_cyltabbar/example`)

| Step | Command or fact |
|:---|:---|
| Run | `flutter run -t lib/remote_config_demo.dart` |
| Expected | The screen shows `source=BundledTemplate remote=true error=null`; the two buttons repeat it for the https template. |
| Already run (Windows, 2026-12-07) | `flutter analyze`: one info for this file (deprecated `material.dart` import, as in the other example files); `flutter build apk --debug -t lib/remote_config_demo.dart` and the Android x86_64 emulator: both buttons gave the expected line and the tabs became `Remote …`. This run found a library bug (configuration changed before the native view exists was lost) fixed in `lib/src/cyl_tab_bar.dart`. |

## 4. Not done, and why

| Item | Reason |
|:---|:---|
| Firebase REST on HarmonyOS, the mini program, React Native, Flutter | HarmonyOS has no Firebase app type; googleapis.com is not reachable from mainland China and would have to be a legal request domain; in React Native and Flutter the secrets would be in the app. Each row of the doc says so. |
| iOS job in `remote-config-example.yml` | Nothing was built, so an automatic job would turn every push red. Add it as `workflow_dispatch` only after the first manual run works. |
| Badge keys in the iOS core (`CYLTabBarItemBadgeValue`, `CYLTabBarItemBadgeAttributes`, `CYLTabBarControllerBadgeAnimationType`, the skin keys `CYLTabBarItemBadgeBackgroundColor` / `…PositionAdjustment`) | Mac session (step 4 of Configuration-File.md). Android, HarmonyOS and the mini program read them since 2026-12-09; the Example-Shared template copy already carries the badges, which iOS ignores until then. |
| Library APIs (`Source` / `Mapper` / `Loader`) on HarmonyOS, the mini program (iOS done 2026-12-09, see docs/Configuration-File.md, "iOS remote configuration interfaces") | Android has `CYLRemoteConfigSource`, `CYLRemoteConfigMapper` and `CYLRemoteConfigLoader`; the other platforms only have the dictionary entry points. The demos hold the fetch and merge logic themselves. Porting the three types means API maps, parity scores and library tests; a parity row is still to be written. |
| API map and parity documents | No library comment or API changed, so the generators were not run. |

## 5. Where things are

| What | Path |
|:---|:---|
| iOS demo | `Example-Shared/RemoteConfigDemo/` (`CYLRemoteConfigDemo.swift`, `CYLRemoteConfigDemoSources.swift`, `CYLRemoteConfigSkinDemo.swift`, `CYLRemoteConfigSkinPage.swift`, `template.json`), hook in `Example-Swift/SceneDelegate.swift`, project file `Example-Swift/CYLTabBarController-Swift.xcodeproj/project.pbxproj` |
| iOS script | `scripts/remote-config-example-check-ios.sh` |
| HarmonyOS | `CrossPlatform/harmonyos-cyltabbar/entry/src/main/ets/pages/RemoteConfigDemo.ets`, rows in `pages/Index.ets`, page in `resources/base/profile/main_pages.json`, template in `resources/rawfile/RemoteConfigDemo/` |
| Mini program | `CrossPlatform/wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/`, page in `app.json` |
| React Native | `CrossPlatform/react-native-cyltabbar/example/src/demo/RemoteConfigDemo.tsx`, template next to it, registration in `example/index.js` |
| Flutter | `CrossPlatform/flutter_cyltabbar/example/lib/remote_config_demo.dart`, asset in `example/assets/remote_config_demo/`, `pubspec.yaml` |
| Template check | `scripts/check-remote-config-template.sh` |

## 6. What was run on Windows (2026-12-07)

| Check | Result |
|:---|:---|
| Order of writing | Android first (already verified in CI), then iOS, then HarmonyOS, the mini program, React Native and Flutter. |
| `scripts/check-remote-config-template.sh` | All five copies identical to the Android template, valid JSON. |
| `shellcheck scripts/*.sh` | Pass (includes both new scripts). |
| `update-docs-navigation.py --check`, `sync-example-shared.py --check`, `android-api-map.py --check`, `harmonyos-api-map.py --check`, strings checks, `git diff --check` | Pass. |
| `sync-agent-skills.py --check` | Fails on this Windows machine only (symlink and line endings of `.claude/skills`); it passes on GitHub. Not related to this change. |
| `flutter analyze lib/remote_config_demo.dart` | One info (deprecated `material.dart`, as in the other example files). |
| Mini program page logic under node with stubs | `source=BundledTemplate remote=true`, three `Remote …` tabs read by `cylReadConfiguration`. |
| `node --test test/remote_config_demo_page.test.js` (mini program package) | 5 tests pass: the bundled template gives three `Remote …` tabs the core reads; empty, broken and in-app-default templates keep the defaults; only https is read; HTTP 403 and a failed request keep the defaults. Part of `npm test`. |
| `flutter test test/remote_config_demo_test.dart` (Flutter example) | 5 tests pass: template to values, merge over the defaults, JSON values decoded, nothing usable throws. |
| Android example module | Not touched by this batch, so not re-run (last green: run 47758639010). |
| Tests for iOS, HarmonyOS | iOS (2026-12-09, Mac): the library interfaces the demo now uses have XCTests (`CYLRemoteConfigInterfacesTests`, 14 cases, and `testRemoteConfigLoaderFromObjectiveC`; 486 tests pass on Xcode 27.2); the demo itself is checked by six simulator scenarios before and after its move to the library loader (docs/Remote-Config-Example.md). HarmonyOS: not written, ArkTS tests need the device runner. |
| Swift | No Xcode on Windows when this was written. Since then (macOS, 2026-12-08 and 2026-12-09) the Swift files and `project.pbxproj` were built and run on the simulator (Example-Swift), see docs/Remote-Config-Example.md. HarmonyOS (hvigor) and TypeScript (`tsc`) were compiled and run, see section 3. |

## Badge round 2026-12-09 (Windows)

| Item | Result |
|:---|:---|
| Sample files | All 17 formats of Example-Shared/Configurations set badges (Message `99+`, Discover orange `NEW`, Me dot, top-level `scaleOnce`, dark skin badge color `#FF453A`); HarmonyOS rawfile copies and the mini program's generated configuration.js updated. |
| Fixes | Android: a "More" tab kept `performWhenTabBarItemsReady` from ever running (GONE buttons have no width), so file badges were never shown with more than five tabs; a textproto map entry for `CYLTabBarItemBadgeAttributes` lost the style. HarmonyOS and the mini program: a dot no longer takes the top-level animation (rule 8). |
| Tests | Android cyltabbar 228, cylbadge 16, example-remoteconfig 17, tabpages 11 pass; HarmonyOS node 7 (cyltabbar) and hvigor BUILD SUCCESSFUL; mini program `npm test` 365 pass. |
| iOS (Mac) | The `.binpb` sample now has fields 63, 64 and 16; iOS's schema lists them since `311b84130`. To check on the Mac: scripts/configuration-tests with the new samples, and a textproto `CYLTabBarItemBadgeAttributes { key value }` entry (Android had to turn it into a dictionary). |
| Screenshot | [Android, labeled](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/android-remote-config-badges-from-configuration.png). Rubric 71/100 after merging the iOS round. |
