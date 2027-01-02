#!/usr/bin/env bash
# [EN] One HarmonyOS icon tint run. Run: run.sh <snapshot.jpeg>
#      The app copied is the one that holds this script; the copy is $TMPDIR/cyl-tint-scratch (an ASCII path for hvigor).
#      1. prepare-scratch.py copies the app to the scratch dir and adds the TintCheck page and route there (the shipped tree is not changed).
#      2. ohpm and hvigor build the HAP as scripts/harmonyos-build.sh does.
#      3. The HAP is installed on the device, the tint-check route is launched, and a snapshot is taken and copied to the snapshot path.
#      4. harmonyos-tint-score.py scores the snapshot with the five-point read.
#      <snapshot.jpeg> must be a Windows path (cygpath -w): hdc resolves the receive path itself; a Git Bash /c/ path or a
#      forward-slash drive path is taken as relative to the scratch dir and the receive fails.
#      Env: HDC_TARGET (device, for example 127.0.0.1:5555), DEVECO_HOME (default "/c/Program Files/Huawei/DevEco Studio"),
#      HDC (hdc binary, default under DEVECO_HOME), PY (default "py -3").
#      The caller holds the heavy lock and checks the DispatchKeyEvent count first (docs/todo/20261226/Icon-Tint-Android-MiniProgram.md).
# [CN] 一次 HarmonyOS 图标着色运行。用法：run.sh <快照.jpeg>
#      复制的是本脚本所在的应用；副本为 $TMPDIR/cyl-tint-scratch（hvigor 需要 ASCII 路径）。
#      1. prepare-scratch.py 把应用复制到临时目录，并在那里加入 TintCheck 页面与路由（发布的目录不变）。
#      2. ohpm 与 hvigor 按 scripts/harmonyos-build.sh 的方式构建 HAP。
#      3. 把 HAP 装到设备上，启动 tint-check 路由，截图并复制到快照路径。
#      4. harmonyos-tint-score.py 以五点读取评分。
#      <快照.jpeg> 必须是 Windows 路径（cygpath -w）：接收路径由 hdc 自行解析；Git Bash 的 /c/ 路径或正斜杠盘符路径会被
#      当作相对于临时目录的路径，接收失败。
#      环境变量：HDC_TARGET（设备，如 127.0.0.1:5555）、DEVECO_HOME（默认 "/c/Program Files/Huawei/DevEco Studio"）、
#      HDC（hdc 程序，默认位于 DEVECO_HOME 下）、PY（默认 "py -3"）。
#      调用者须先持有 heavy lock 并检查 DispatchKeyEvent 计数（docs/todo/20261226/Icon-Tint-Android-MiniProgram.md）。
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"
DEVECO="${DEVECO_HOME:-/c/Program Files/Huawei/DevEco Studio}"
HDC_BIN="${HDC:-$DEVECO/sdk/default/openharmony/toolchains/hdc}"
HDC_ARGS=()
if [[ -n "${HDC_TARGET:-}" ]]; then
  HDC_ARGS=(-t "$HDC_TARGET")
fi
PY="${PY:-py -3}"
# shellcheck disable=SC2086
DST="$($PY "$HERE/prepare-scratch.py")" || exit 1
export JAVA_HOME="$DEVECO/jbr" DEVECO_SDK_HOME="$DEVECO/sdk"
export PATH="$DEVECO/jbr/bin:$DEVECO/tools/node:$DEVECO/tools/ohpm/bin:$PATH"
cd "$DST" || exit 1
ohpm install --all >/dev/null 2>&1 || ohpm install --all
LOG="$DST/build.log"
# [EN] module=entry@emulator: the x86_64 emulator needs the emulator target, which leaves the arm64-v8a .so files out (entry/build-profile.json5).
# [CN] module=entry@emulator：x86_64 模拟器需要 emulator target，它不含 arm64-v8a 的 .so 文件（entry/build-profile.json5）。
node "$DEVECO/tools/hvigor/bin/hvigorw.js" --mode module -p module=entry@emulator -p product=default assembleHap --no-daemon >"$LOG" 2>&1
grep -E "ERROR|Error Message|At File|BUILD" "$LOG" | sed 's/\x1b\[[0-9;]*m//g' | head -20
if ! grep -q "BUILD SUCCESSFUL" "$LOG"; then
  echo "build failed, see $LOG" >&2
  exit 1
fi
# [EN] The emulator target writes outputs/emulator/ (no arm64-v8a .so); the default HAP carries them and the x86_64 emulator refuses it.
# [CN] emulator target 写入 outputs/emulator/（不含 arm64-v8a .so）；默认 HAP 含有它们，x86_64 模拟器会拒绝安装。
HAP="$(find "$DST/entry/build" -path '*/outputs/emulator/*' -name '*.hap' | head -1)"
echo "hap: $HAP"
# [EN] Relative path from the build folder (B22 in harmonyos-build.sh: hdc exits 0 even when an install fails, so the output is checked).
# [CN] 从构建目录用相对路径（harmonyos-build.sh 中的 B22：hdc 安装失败时退出码仍为 0，因此检查输出）。
INSTALL_OUT="$("$HDC_BIN" "${HDC_ARGS[@]}" install -r "${HAP#"$DST"/}" 2>&1)"
echo "$INSTALL_OUT"
grep -q "install bundle successfully" <<< "$INSTALL_OUT" || { echo "install failed" >&2; exit 1; }
# [EN] MSYS_NO_PATHCONV inline per call: Git Bash must not turn /data/... into a Windows path for hdc.
# [CN] MSYS_NO_PATHCONV 逐条调用内联设置：Git Bash 不得把 /data/... 转为 Windows 路径。
MSYS_NO_PATHCONV=1 "$HDC_BIN" "${HDC_ARGS[@]}" shell aa start -b com.cyl.tabbar.harmony -a EntryAbility --ps cylScreen tint-check
sleep 8
MSYS_NO_PATHCONV=1 "$HDC_BIN" "${HDC_ARGS[@]}" shell snapshot_display -f /data/local/tmp/cyl-tint-check.jpeg
MSYS_NO_PATHCONV=1 "$HDC_BIN" "${HDC_ARGS[@]}" file recv /data/local/tmp/cyl-tint-check.jpeg "$OUT"
$PY "$HERE/harmonyos-tint-score.py" "$OUT" "$HERE"
