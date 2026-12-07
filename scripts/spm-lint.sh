#!/usr/bin/env bash
# [EN] The Swift Package Manager equivalent of `pod lib lint` (owner, 2026-12-04): 1. the manifest parses; 2. no target imports what it does
#      not declare; 3. each of the four products builds with explicit modules. Trait choices are covered by scripts/ci-spm-products.sh.
# [CN] `pod lib lint` 的 Swift Package Manager 等效命令（owner，2026-12-04）：1. manifest 可解析；2. 各 target 不导入未声明的依赖；
#      3. 四个 product 逐个用显式模块编译。各 trait 组合由 scripts/ci-spm-products.sh 覆盖。
set -euo pipefail
cd "$(dirname "$0")/.."
swift package dump-package > /dev/null
python3 scripts/spm-undeclared-imports-audit.py
for product in CYLUtilsKit CYLBadge CYLAnimatedItem CYLTabBarController; do
    scripts/spm-explicit-modules-check.sh "$product" 1
done
echo "spm-lint: OK"
