#!/bin/bash
# [EN] Builds (and runs) a React Native example on an iOS simulator with xcodebuild and simctl. `react-native run-ios` and `build-ios`
#      cannot be used: the CLI finds the iOS folder by its `Podfile`, and these examples have none (Swift Package Manager only).
#      Usage, from an example folder:  bash ../spm-run-ios.sh build|run   (Metro is started separately: `yarn start`)
#      CYL_SIM_UDID picks the simulator (default: the booted one); CYL_DERIVED_DATA the build folder (default: ios/build/derived);
#      CYL_SOURCE_PACKAGES a shared folder for the cloned Swift packages (default: inside the build folder; rive-runtime is large).
# [CN] 用 xcodebuild 与 simctl 在 iOS 模拟器上构建（并运行）React Native 示例。不能使用 `react-native run-ios` 和 `build-ios`：
#      CLI 靠 `Podfile` 定位 iOS 目录，而这些示例没有（只用 Swift Package Manager）。
#      用法（在示例目录下）：bash ../spm-run-ios.sh build|run（Metro 另行启动：`yarn start`）
#      CYL_SIM_UDID 指定模拟器（默认：已启动的那个）；CYL_DERIVED_DATA 指定构建目录（默认 ios/build/derived）；
#      CYL_SOURCE_PACKAGES 指定共享的 Swift 包克隆目录（默认在构建目录内；rive-runtime 很大）。
set -euo pipefail

action="${1:-run}"
[[ "$action" = build || "$action" = run ]] || { echo "usage: $0 build|run" >&2; exit 2; }
udid="${CYL_SIM_UDID:-$(xcrun simctl list devices booted | grep -Eo '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' | head -1)}"
[[ -n "$udid" ]] || { echo "no booted simulator: boot one, or set CYL_SIM_UDID" >&2; exit 1; }
derived="${CYL_DERIVED_DATA:-ios/build/derived}"
packages=()
[[ -z "${CYL_SOURCE_PACKAGES:-}" ]] || packages=(-clonedSourcePackagesDirPath "$CYL_SOURCE_PACKAGES")

xcodebuild build -project ios/CyltabbarExample.xcodeproj -scheme CyltabbarExample -configuration Debug \
  -destination "platform=iOS Simulator,id=$udid" -derivedDataPath "$derived" ${packages[@]+"${packages[@]}"}
[[ "$action" = run ]] || exit 0

app="$derived/Build/Products/Debug-iphonesimulator/CyltabbarExample.app"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl install "$udid" "$app"
xcrun simctl launch "$udid" "$bundle_id"
