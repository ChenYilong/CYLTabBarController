#!/bin/bash
# RUNPLAN-v4. Usage (under lockf): run-v4.sh REPO OUT   (OUT: a new, empty folder)
# Stop cap: before the device exists, the U-state gate stops after 30 tries in total.
# Hold cap: 120 min from the start of this script, checked at every gate call. After the device exists there is no try cap; alternating hangs and high samples wait, and the hold cap ends the run.
set -euo pipefail
REPO=$1; OUT=$2
W=$HOME/.orca/bots/ios-dev/work/tab-switch-delay
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
ITEM_PREFIX=cyl
SHA=e09a915185b2c8c27a35e310647a7cd18ddc53a2
RT=com.apple.CoreSimulator.SimRuntime.iOS-27-2
BUNDLE=CYL.CYLTabBarController
NAME="$ITEM_PREFIX-tab-switch-$$"
DONE=0
START=$(date +%s); PRE=1; PRE_TRIES=0
die() { echo "STOP: $*" >&2; exit 1; }

[[ -z "$(find "$REPO" -name '._*' -not -path '*/.git/*' -print -quit)" ]] || die "._* files in worktree; delete them first"

U_LAST=0
log_load() {   # ROW start|end: U-state gate, then one uptime.log line
  ustate_gate
  echo "$1 $2 U=$U_LAST $(uptime)" >> "$OUT/uptime.log"
}
ustate_gate() {   # stop only on 3 ps hangs in a row, or on 3 samples in a row above 20 (20 s apart); one hang or one high sample is resampled after 20 s; a sample of 20 or fewer passes
  local hangs=0 highs=0 out rc n
  while :; do
    if [[ "$PRE" = 1 ]]; then                         # before the first simctl call: total tries cap
      PRE_TRIES=$((PRE_TRIES+1))
      [[ "$PRE_TRIES" -le 30 ]] || die "no pass in 30 tries before the first simctl call"
    fi
    [[ $(( $(date +%s) - START )) -le 7200 ]] || die "hold cap 120 min"
    rc=0; out=$(timeout -k 5 55 ps -axo stat=,pid=,comm=) || rc=$?
    if [[ "$rc" = 124 ]] || [[ "$rc" = 137 ]]; then
      hangs=$((hangs+1)); highs=0
      echo "$(date +%T) ps hang $hangs" >> "$OUT/ps.log"
      [[ "$hangs" -lt 3 ]] || die "ps hung 3 times in a row"
    elif [[ "$rc" != 0 ]]; then
      die "ps failed: $rc"
    else
      hangs=0
      n=$(printf '%s\n' "$out" | awk '$1 ~ /^U/ {c++} END {print c+0}')
      echo "$(date +%T) U=$n" >> "$OUT/ps.log"
      U_LAST=$n
      [[ "$n" -gt 20 ]] || return 0
      highs=$((highs+1))
      [[ "$highs" -lt 3 ]] || die "more than 20 U-state processes in 3 samples in a row"
    fi
    sleep 20
  done
}
ustate_check() { ustate_gate; }   # same gate at every call site

xcodebuild -version | grep "Build version 27C47" > /dev/null || die "Xcode is not 27C47"
[[ "$(git -C "$REPO" rev-parse HEAD)" = "$SHA" ]] || die "wrong sha"
[[ -z "$(git -C "$REPO" status --porcelain -uno)" ]] || die "worktree not clean"
mkdir -p "$OUT"
[[ -z "$(ls -A "$OUT")" ]] || die "OUT is not empty"
ustate_check; PRE=0
timeout -k 5 60 xcrun simctl list runtimes > "$OUT/runtimes.txt" || die "simctl list runtimes failed or hung"
grep -E "$RT([[:space:]]|$)" "$OUT/runtimes.txt" | grep -v unavailable > /dev/null || die "no iOS 27.2 runtime"

FILES=(
  CYLTabBarController/Swift/CYLTabBarController+CYLSelection.swift
  Example-Shared/CYLDemoTagList.swift
  Example/Classes/Module/CYLDemoBadgeTableViewController.swift
  Example/Classes/Gallery/CYLGalleryModel.swift
  Example/Classes/Gallery/CYLGallerySupport.swift
  Example/SceneDelegate.swift
  Package.swift
  Package.resolved
)
for f in "${FILES[@]}"; do mkdir -p "$OUT/orig/$(dirname "$f")"; cp "$REPO/$f" "$OUT/orig/$f"; done
restore() { for f in "${FILES[@]}"; do cp "$OUT/orig/$f" "$REPO/$f"; done; }

UDID=""; CREATE_TRIED=""
cleanup() {
  set +e
  restore
  [[ -n "$CREATE_TRIED" ]] || return 0
  if [[ -z "$UDID" ]]; then echo "NO UDID, no simctl call; DELETE BY HAND: $NAME" >&2; return 0; fi
  if [[ "$DONE" = 1 ]]; then                          # normal end only: any other exit (die, failed command, signal) makes no simctl call except the delete below
    rc=0; timeout -k 5 60 xcrun simctl terminate "$UDID" "$BUNDLE" || rc=$?
    case $rc in 124|137) ;; *) timeout -k 5 60 xcrun simctl shutdown "$UDID";; esac   # shutdown unless terminate timed out
  fi
  timeout -k 5 60 xcrun simctl delete "$UDID" || echo "DELETE BY HAND: $UDID"
}
trap cleanup EXIT

build() {   # variant configuration
  local variant=$1 configuration=$2
  restore
  python3 -I "$W/patches-v4.py" "$REPO" trace
  [[ "$variant" = none ]] || python3 -I "$W/patches-v4.py" "$REPO" "$variant"
  xcodebuild -project "$REPO/Example/CYLTabBarControllerDemo.xcodeproj" -scheme CYLTabBarControllerDemo \
    -configuration "$configuration" -destination 'generic/platform=iOS Simulator' ARCHS=arm64 \
    -derivedDataPath "$OUT/dd-$variant-$configuration" build > "$OUT/build-$variant-$configuration.log" 2>&1 || die "build $variant $configuration failed"
  restore
}
# Core builds and Release, before the device exists. The badge build is in the reserve branch.
for v in none reload dissolve delegate; do build "$v" Debug; done
build none Release
[[ -z "$(git -C "$REPO" status --porcelain -uno)" ]] || die "patched files not restored"

ustate_check
CREATE_TRIED=1
UDID=$(timeout -k 5 180 xcrun simctl create "$NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro "$RT")
timeout -k 5 180 xcrun simctl bootstatus "$UDID" -b

# axe with the 60 s stop rule. Returns axe's status; a timeout ends the run.
ax() { local rc=0 command_name=${1:-}; timeout -k 5 60 axe "$@" || rc=$?; case $rc in 124|137) die "axe over 60 s: $command_name";; *) ;; esac; return $rc; }
install_app() {   # variant configuration
  local variant=$1 configuration=$2
  timeout -k 5 60 xcrun simctl uninstall "$UDID" "$BUNDLE" || { case $? in 124|137) die "simctl over 60 s";; *) ;; esac; }
  timeout -k 5 60 xcrun simctl install "$UDID" "$OUT/dd-$variant-$configuration/Build/Products/$configuration-iphonesimulator/CYLTabBarController.app"
}
launch() {   # extra launch arguments; sets PID
  local args=(-CYLDemoSelectedTab home -AppleLanguages "(en)") line
  case " $* " in *" -CYLDemoFlatStyle "*) ;; *) args+=(-CYLDemoFlatStyle NO) ;; esac   # one value only
  [[ $# = 0 ]] || args+=("$@")
  line=$(timeout -k 5 60 xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" "${args[@]}")
  PID=${line##* }
  sleep 5
}
rec_start() { local output=$1; timeout -k 2 57 axe record-video --udid "$UDID" --fps 30 --output "$output" & REC=$!; sleep 2; }
rec_stop() { pkill -TERM -P "$REC" || die "recording ended early (57 s limit)"; local rc=0; wait "$REC" || rc=$?; [[ "$rc" != 137 ]] || die "recording hit the 57 s limit and did not finish 2 s after TERM"; }

# frame of an element by identifier: prints "cx cy x y w h"
frame_of() {   # ui.json id|PLUS [home_cy]
  python3 -I - "$@" <<'PY'
import json, sys
path, want = sys.argv[1], sys.argv[2]
found = []
def walk(node):
    if isinstance(node, dict):
        f = node.get("frame")
        if isinstance(f, dict):
            cx, cy = f["x"] + f["width"] / 2, f["y"] + f["height"] / 2
            if want == "PLUS":
                if "button" in str(node.get("type", "")).lower() and abs(cx - 201) < 20 and abs(cy - float(sys.argv[3])) < 80:
                    found.append((f["y"], cx, cy, f))
            elif want in (node.get("AXUniqueId"), node.get("identifier"), node.get("id")):
                found.append((-cy, cx, cy, f))
        for v in node.values():
            walk(v)
    elif isinstance(node, list):
        for v in node:
            walk(v)
walk(json.load(open(path)))
if not found:
    sys.exit("element not found: " + want)
_, cx, cy, f = min(found, key=lambda e: e[0])
print(cx, cy, f["x"], f["y"], f["width"], f["height"])
PY
}
tap() { local x=$1 y=$2; ax tap -x "$x" -y "$y" --tap-style physical --udid "$UDID" > /dev/null; }

plus_cycle() {   # three times: plus, close the sheet, Home
  for _ in 1 2 3; do                      # three, to stay under the 58 s recording limit
    tap "$PX" "$PY"; sleep 2
    ax tap --label Cancel --wait-timeout 2 --tap-style physical --udid "$UDID" || tap 201 100
    sleep 0.5
    ax describe-ui --udid "$UDID" > "$OUT/$RUN.sheet.json"
    ! grep -q "Switch Style" "$OUT/$RUN.sheet.json" || die "action sheet still open"
    tap "$HX" "$HY"; sleep 2
  done
}

row() {   # RUN variant configuration second_tab_id plus(yes/no) extra launch args...
  RUN=$1; local variant=$2 conf=$3 other=$4 plus=$5; shift 5
  ustate_check
  log_load "$RUN" start
  install_app "$variant" "$conf"
  launch "$@"
  ax describe-ui --udid "$UDID" > "$OUT/$RUN.ui.json"
  read -r HX HY _ IY _ IH <<< "$(frame_of "$OUT/$RUN.ui.json" home)"
  read -r CX CY _ <<< "$(frame_of "$OUT/$RUN.ui.json" "$other")"
  [[ -n "$HX" ]] && [[ -n "$CX" ]] || die "tab elements not found, see $RUN.ui.json"

  rec_start "$OUT/$RUN.first.mp4"                       # first visit of the other tab, listed separately
  tap "$CX" "$CY"; sleep 3; tap "$HX" "$HY"; sleep 3
  rec_stop
  rec_start "$OUT/$RUN.a.mp4"                           # measured taps 1-5, ending on the other tab
  tap "$CX" "$CY"; sleep 2.5; tap "$HX" "$HY"; sleep 2.5; tap "$CX" "$CY"; sleep 2.5
  tap "$HX" "$HY"; sleep 2.5; tap "$CX" "$CY"; sleep 2.5
  rec_stop
  rec_start "$OUT/$RUN.b.mp4"                           # measured taps 6-10, ending on Home
  tap "$HX" "$HY"; sleep 2.5; tap "$CX" "$CY"; sleep 2.5; tap "$HX" "$HY"; sleep 2.5
  tap "$CX" "$CY"; sleep 2.5; tap "$HX" "$HY"; sleep 2.5
  rec_stop
  if [[ "$plus" = yes ]]; then
    read -r PX PY _ <<< "$(frame_of "$OUT/$RUN.ui.json" PLUS "$HY")"
    [[ -n "$PX" ]] || die "plus button not found, see $RUN.ui.json"
    rec_start "$OUT/$RUN.plus.mp4"; plus_cycle; rec_stop
  fi
  timeout -k 5 60 xcrun simctl spawn "$UDID" log show --last 5m --style compact \
    --predicate "processID == $PID AND (eventMessage CONTAINS 'CYLTRACE' OR eventMessage CONTAINS 'Lottie view added')" \
    > "$OUT/$RUN.log"
  # "Lottie view added" lines after each tap (all recordings of this row, in tap order)
  awk '/CYLTRACE tap/{if (n) print "tap", n, c; n++; c=0; next} /Lottie view added/{c++} END{if (n) print "tap", n, c}' "$OUT/$RUN.log" > "$OUT/$RUN.lottie"
  local part cx
  for part in first a b; do   # measure-v4 needs the x of the item selected at the END of each video
    cx=$HX; [[ "$part" != a ]] || cx=$CX
    python3 -I "$W/measure-v4.py" "$cx" "$IY" "$IH" < "$OUT/$RUN.$part.mp4" > "$OUT/$RUN.$part.settle" 2>&1 || true
  done
  cat "$OUT/$RUN.a.settle" "$OUT/$RUN.b.settle" > "$OUT/$RUN.settle"   # the 10 measured taps, for median
  log_load "$RUN" end
}

profile() {   # RUN variant configuration: one Time Profiler pass, after the measured pass
  RUN=$1
  local variant=$2 conf=$3
  ustate_check
  log_load "$RUN" start
  install_app "$variant" "$conf"; launch
  timeout -k 5 300 xcrun xctrace record --template 'Time Profiler' --device "$UDID" --attach "$PID" \
    --time-limit 40s --no-prompt --output "$OUT/$RUN.trace" > "$OUT/$RUN.xctrace.log" 2>&1 &
  local xc=$! sampler=""
  sleep 5
  if ! kill -0 "$xc" 2>/dev/null; then sample "$PID" 30 1 -file "$OUT/$RUN.sample.txt" & sampler=$!; fi
  for _ in 1 2 3 4 5; do tap "$CX" "$CY"; sleep 2.5; tap "$HX" "$HY"; sleep 2.5; done
  wait "$xc" || echo "xctrace failed, see $RUN.xctrace.log"
  [[ -z "$sampler" ]] || wait "$sampler" || true
  log_load "$RUN" end
}

median() {   # RUN: median of the measured taps, empty if fewer than 8
  local run=$1
  python3 -I -c 'import sys, statistics
v=[float(l.split()[1]) for l in open(sys.argv[1]) if l.split()[:1] and l.split()[0].isdigit() and l.split()[1] != "unmeasured"]
print(round(statistics.median(v)) if len(v) >= 8 else "")' "$OUT/$run.settle"
}

STATIC_ARGS=(-CYLDemoStaticGradient YES)
# core rows
row D1  none     Debug city yes
profile D1-profile none Debug
row D2  none     Debug city no  "${STATIC_ARGS[@]}"
row DG1 none     Debug find no  "${STATIC_ARGS[@]}" -CYLDemoGalleryScene 1.4
row D4  reload   Debug city no  "${STATIC_ARGS[@]}"
row D5  dissolve Debug city no  "${STATIC_ARGS[@]}"
row DC1 delegate Debug find no  "${STATIC_ARGS[@]}" -CYLDemoGalleryScene 1.4
row D2b none     Debug city no  "${STATIC_ARGS[@]}"                              # drift check: D2 again

VERDICT=$(python3 -I -c 'import sys
try: d2, g, d4, d5, c1, d2b = (float(x) for x in sys.argv[1:7])
except ValueError: print("unsettled: unmeasured rows"); sys.exit()
gap = d2 - g
if gap < 100: print("unsettled: D2 is less than 100 ms later than DG1")
elif abs(d2b - d2) > gap/3: print("unsettled: D2 drifted between its two runs")
elif d5 <= g + gap/3 and c1 >= g + 2*gap/3: print("settled: cross-dissolve")
elif d4 <= g + gap/3 and d5 > g + gap/3: print("settled: tag-list reload")
else: print("unsettled: neither")' "$(median D2)" "$(median DG1)" "$(median D4)" "$(median D5)" "$(median DC1)" "$(median D2b)")
echo "$VERDICT" | tee "$OUT/verdict.txt"

case $VERDICT in unsettled*)
  build badge Debug                                   # reserve only
  row D6  badge    Debug city no  "${STATIC_ARGS[@]}"
  row DG2 none     Debug find yes "${STATIC_ARGS[@]}" -CYLDemoGalleryScene 9.5
  row DC2 delegate Debug find yes "${STATIC_ARGS[@]}" -CYLDemoGalleryScene 9.5
  row R1  none     Release city no
  profile R1-profile none Release
  row R2  none     Release city no "${STATIC_ARGS[@]}"
  row D3  none     Debug city no  "${STATIC_ARGS[@]}" -CYLDemoFlatStyle YES   # last: the flat bar may lack the ids and stop the run
;; *) ;; esac
for f in "$OUT"/*.settle; do case $f in *.a.settle|*.b.settle) continue ;; *) ;; esac; n=${f##*/}; echo "${n%.settle} median_ms=$(median "${n%.settle}")"; done | tee "$OUT/medians.txt"
DONE=1
