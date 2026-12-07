#!/bin/bash
# Usage: scripts/spm-mirror-cold.sh            (optional: CYL_MIRROR_BRANCH=<branch>, CYL_MIRROR_URL=<url>)
#
# [EN] Measures what a project downloads when it depends on the SwiftPM source mirror by URL, cold: a new clone folder and package cache
#      for each of two consumers (`traits: []` and the default traits), no Package.resolved, and prints `du -sk` of repositories/,
#      checkouts/, artifacts/ and the cache, the repositories downloaded, and whether the consumer builds (docs/Swift-Package-Slimming.md, row 3).
# [CN] 测量项目按 URL 依赖 SwiftPM 源码镜像时下载多少：每个消费者（`traits: []` 与默认 traits）都用新的克隆目录与包缓存，
#      没有 Package.resolved；输出 repositories/、checkouts/、artifacts/ 与缓存的 `du -sk`、下载了哪些仓库，以及消费者能否构建。
set -u
export LANG=en_US.UTF-8
URL="${CYL_MIRROR_URL:-https://github.com/ChenYilong/CYLTabBarController-Swift.git}"
BRANCH="${CYL_MIRROR_BRANCH:-feat/harmony-animated-item-engines}"
ROOT="$(mktemp -d "${TMPDIR:-/tmp}/cyl-mirror-cold.XXXXXX")"
for case in "noengine:, traits: []" "default:"; do
    name="${case%%:*}"; traits="${case#*:}"; W="$ROOT/$name"; mkdir -p "$W/Sources/Full"; cd "$W" || exit 1
    cat > Package.swift <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Full", targets: ["Full"])],
    dependencies: [.package(url: "$URL", branch: "$BRANCH"$traits)],
    targets: [.target(name: "Full", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")])]
)
EOP
    printf 'import UIKit\nimport CYLTabBarController\npublic func full() -> UIViewController { CYLTabBarController() }\n' > Sources/Full/A.swift
    s=$(date +%s)
    xcodebuild -resolvePackageDependencies -scheme Consumer -clonedSourcePackagesDirPath "$W/sp" -packageCachePath "$W/cache" > resolve.log 2>&1
    echo "$name: resolve rc $? in $(( $(date +%s) - s )) s"
    echo "  repositories: $(du -sk "$W/sp/repositories" | cut -f1) KB; checkouts: $(du -sk "$W/sp/checkouts" | cut -f1) KB; artifacts: $(du -sk "$W/sp/artifacts" 2> /dev/null | cut -f1) KB; cache: $(du -sk "$W/cache" 2> /dev/null | cut -f1) KB"
    for r in "$W"/sp/repositories/*; do echo "  repository: $(basename "$r") $(du -sk "$r" | cut -f1) KB"; done
    s=$(date +%s)
    xcodebuild build -scheme Consumer -destination 'generic/platform=iOS Simulator' -derivedDataPath "$W/dd" -clonedSourcePackagesDirPath "$W/sp" -packageCachePath "$W/cache" ARCHS=arm64 CODE_SIGNING_ALLOWED=NO > build.log 2>&1
    echo "  build rc $? in $(( $(date +%s) - s )) s, errors $(grep -c ': error: ' build.log)"
done
echo "Work folder (delete when done): $ROOT"
