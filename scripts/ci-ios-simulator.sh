#!/bin/bash
# Run:   scripts/ci-ios-simulator.sh <iOS version> <device type>     e.g. scripts/ci-ios-simulator.sh 17.5 "iPhone 15"
#
# [EN] A new simulator on an iOS runtime the machine may not have: downloads the runtime when missing (several GB), creates a
#      device of that type on it, prints the runtimes and the device's runtime, and, in GitHub Actions, sets CYL_SIMULATOR_ID.
#      Every download attempt is printed with its time and exit status.
# [CN] 在本机可能没有的 iOS 运行时上新建模拟器：缺少运行时时先下载（数 GB），在其上创建指定机型，打印运行时列表与该设备的运行时；在 GitHub Actions
#      中设置 CYL_SIMULATOR_ID。每次下载尝试都打印时间与退出码。
set -uo pipefail
VERSION="${1:?give: scripts/ci-ios-simulator.sh <iOS version> <device type>}"
DEVICE_TYPE="${2:?give: scripts/ci-ios-simulator.sh <iOS version> <device type>}"

# [EN] The identifier of an available iOS runtime of this version, empty without one. [CN] 该版本可用 iOS 运行时的标识，没有时为空。
runtime() {
    xcrun simctl list runtimes -j | python3 -c '
import json, sys
want = sys.argv[1]
for r in json.load(sys.stdin)["runtimes"]:
    if r.get("isAvailable") and "SimRuntime.iOS-" in r["identifier"] and (r["version"] == want or r["version"].startswith(want + ".")):
        print(r["identifier"])
        break' "$VERSION"
}

attempt() {
    echo "$(date -u '+%H:%M:%S') try: $*"
    "$@"
    local status=$?
    echo "$(date -u '+%H:%M:%S') exit $status: $*"
    # [EN] A downloaded runtime takes a moment to be listed. [CN] 下载的运行时需要片刻才会出现在列表中。
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
        ID="$(runtime)"
        [[ -n "$ID" || $status -ne 0 ]] && break
        sleep 10
    done
}

xcodebuild -version
echo "Runtimes before:"
xcrun simctl list runtimes
df -h /
ID="$(runtime)"
[[ -n "$ID" ]] || attempt xcodebuild -downloadPlatform iOS -buildVersion "$VERSION"
# [EN] Second way, if Apple's does not deliver it: `xcodes` of the runner image (passwordless sudo there; -n never prompts).
# [CN] 第二种方式（苹果的命令下载不到时）：runner 镜像自带的 `xcodes`（那里 sudo 免密码；-n 保证不会等待输入）。
[[ -n "$ID" ]] || attempt sudo -n xcodes runtimes install "iOS $VERSION"
echo "Runtimes after:"
xcrun simctl list runtimes
df -h /
if [[ -z "$ID" ]]; then
    echo "No available iOS $VERSION runtime"
    exit 1
fi

UDID="$(xcrun simctl create "CYL-iOS-$VERSION" "$DEVICE_TYPE" "$ID")" || exit 1
echo "Simulator $UDID: $DEVICE_TYPE"
xcrun simctl list devices -j | python3 -c '
import json, sys
for runtime, devices in json.load(sys.stdin)["devices"].items():
    for device in devices:
        if device["udid"] == sys.argv[1]:
            print("Destination runtime:", runtime, "device:", device["name"])' "$UDID"
if [[ -n "${GITHUB_ENV:-}" ]]; then
    echo "CYL_SIMULATOR_ID=$UDID" >> "$GITHUB_ENV"
fi
