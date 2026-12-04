#!/usr/bin/env bash
# [EN] Compiles android/merged/library/src/main/kotlin against android.jar stubs; prints BUILD SUCCESSFUL or the compiler errors.
# [CN] 对照 android.jar 桩编译 android/merged/library/src/main/kotlin；打印 BUILD SUCCESSFUL 或编译错误。
set -euo pipefail
cd "$(dirname "$0")"
gradle --no-daemon --rerun-tasks compileKotlin 2>&1 | grep -E '^(w|e):|BUILD'
