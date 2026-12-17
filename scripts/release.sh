#!/bin/sh
# Usage:
#   scripts/release.sh version                     # print s.version
#   scripts/release.sh check-tag <tag>             # exit 1 unless <tag> equals s.version (used by the Release workflow)
#   scripts/release.sh bump <x.y.z>                # set s.version, then `versions`: prepares a release pull request
#   scripts/release.sh versions                    # update the Carthage and SPM versions
#   scripts/release.sh carthage | spm              # only one of them
#   scripts/release.sh xcframework                 # build build/CYLTabBarController.xcframework.zip (Carthage binary)
#   scripts/release.sh tag <x.y.z>                 # tag this repository and the -Swift mirror (scripts/release-tag.sh)
#
# [EN] The release is the git tag (docs/Mac-CI-CD.md): `bump` on a branch from master, pull request, CI, merge, then `tag`; the Release
#      workflow runs `check-tag`, `versions` and `xcframework`. The root podspecs ship by that tag and give the shared version number.
#      After a bump, the places that pin this library's version follow it:
#      - Carthage: CYLTabBarController.json gets "<version>": "<release asset URL>", and Example-Swift-Carthage/Cartfile requires it.
#      - SPM: every `.package(url: ..., from: ...)` of this repository or its mirror in README.md and docs/*.md.
#      - npm, pub.dev and ohpm packages: scripts/bump-package-versions.sh sets the same version (publish-platforms.sh needs it).
# [CN] 版本即 git tag（docs/Mac-CI-CD.md）：从 master 新建分支执行 `bump`、PR、CI、合并，再执行 `tag`；Release workflow 执行 `check-tag`、
#      `versions` 与 `xcframework`。根目录 podspec 随该 tag 发布并提供统一版本号。bump 之后，固定本库版本的地方都跟随它：
#      - Carthage：CYLTabBarController.json 添加 "<版本>": "<Release 附件 URL>"，Example-Swift-Carthage/Cartfile 依赖它。
#      - SPM：README.md 与 docs/*.md 中本仓库或镜像的 `.package(url: ..., from: ...)`。
#      - npm、pub.dev、ohpm 包：scripts/bump-package-versions.sh 设置相同版本（publish-platforms.sh 需要）。
set -e
case "${1:-}" in
  tag) shift; exec "$(dirname "$0")/release-tag.sh" "$@" ;;
  *) ;; # [EN] Every other command is handled below. [CN] 其他命令在下面处理。
esac
cd "$(dirname "$0")/.."
export XCODE_XCCONFIG_FILE="$PWD/scripts/release.xcconfig"

PODSPEC=CYLTabBarController.podspec
# [EN] The animated item component, a podspec of its own that CYLTabBarController depends on, same version.
# [CN] 动效组件，CYLTabBarController 依赖的独立 podspec，版本相同。
COMPONENT_PODSPEC=CYLAnimatedItem.podspec
# [EN] Every podspec shipped by tag, bottom layer first. They share one version (each depends on the ones below it with
#      s.version.to_s), so `bump` and `check-tag` cover all of them.
# [CN] 随 tag 发布的所有 podspec，最底层在前。它们使用同一版本（每层以 s.version.to_s 依赖下层），因此 `bump` 与 `check-tag` 覆盖全部。
ALL_PODSPECS="CYLUtils.podspec CYLBadge.podspec $COMPONENT_PODSPEC $PODSPEC"
CARTFILE=Example-Swift-Carthage/Cartfile
CARTHAGE_SPEC=CYLTabBarController.json
CARTHAGE_SPEC_URL='https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/CYLTabBarController.json'
CARTHAGE_DEPENDENCY="binary \"$CARTHAGE_SPEC_URL\""
CARTHAGE_ASSET=CYLTabBarController.xcframework.zip
RELEASE_DOWNLOAD_URL='https://github.com/ChenYilong/CYLTabBarController/releases/download'

SPM_URL='https://github.com/ChenYilong/CYLTabBarController.git'
SPM_MIRROR_URL='https://github.com/ChenYilong/CYLTabBarController-Swift.git'

# The version in a podspec (default: this library's), e.g. 1.99.73. 某个 podspec（默认是本库）中的版本号，例如 1.99.73。
pod_version() {
  sed -n 's/^[[:space:]]*s\.version[[:space:]]*=[[:space:]]*["'\'']\([^"'\'']*\)["'\''].*/\1/p' "${1:-$PODSPEC}" | head -n 1
}

release_version() {
  version=$(pod_version)
  if [ -z "$version" ]; then
    echo "error: no s.version found in $PODSPEC" >&2
    exit 1
  fi
}

update_carthage() {
  release_version
  if [ ! -f "$CARTFILE" ]; then
    echo "error: $CARTFILE not found" >&2
    exit 1
  fi
  # [EN] The binary spec: one "version": "zip URL" entry per release, sorted by version, the others kept.
  # [CN] 二进制规格文件：每个版本一条 "版本": "zip URL"，按版本排序，保留已有条目。
  python3 - "$CARTHAGE_SPEC" "$version" "$RELEASE_DOWNLOAD_URL/$version/$CARTHAGE_ASSET" <<'PYTHON'
import json, os, sys
path, version, url = sys.argv[1:4]
spec = json.load(open(path)) if os.path.exists(path) else {}
spec[version] = url
ordered = dict(sorted(spec.items(), key=lambda item: [int(part) for part in item[0].split(".")]))
with open(path, "w") as file:
    json.dump(ordered, file, indent=2)
    file.write("\n")
PYTHON
  # [EN] The demo's dependency line, whatever form it had (github or binary). [CN] 演示工程的依赖行，无论原来是 github 还是 binary 形式。
  sed -e "s|^github \"ChenYilong/CYLTabBarController\".*\$|$CARTHAGE_DEPENDENCY ~> $version|" \
      -e "s|^binary \"[^\"]*CYLTabBarController.json\".*\$|$CARTHAGE_DEPENDENCY ~> $version|" "$CARTFILE" > "$CARTFILE.tmp"
  mv "$CARTFILE.tmp" "$CARTFILE"
  if ! grep -qF "$CARTHAGE_DEPENDENCY ~> $version" "$CARTFILE"; then
    echo "error: the CYLTabBarController line was not found in $CARTFILE" >&2
    exit 1
  fi
  echo "Carthage: $CARTHAGE_SPEC lists $version; $CARTFILE requires it (commit these changes)"
}

# [EN] The XCFramework of the release, zipped for Carthage's binary spec. Built from a clean copy of HEAD without
#      CrossPlatform/: Carthage lists the schemes of every Xcode project it finds, and the Flutter examples' projects
#      need packages that only `flutter pub get` creates.
# [CN] 发布用的 XCFramework，压缩为 Carthage 二进制规格使用的 zip。从 HEAD 的干净副本（去掉 CrossPlatform/）构建：Carthage 会列出
#      找到的每个 Xcode 工程的 scheme，而 Flutter 示例的工程依赖只有 `flutter pub get` 才会生成的包。
build_xcframework() {
  command -v carthage >/dev/null 2>&1 || { echo "error: carthage is not installed (brew install carthage)" >&2; exit 1; }
  root=$PWD
  work=$(mktemp -d "${TMPDIR:-/tmp}/cyl-xcframework.XXXXXX")
  git archive HEAD | tar -x -C "$work"
  rm -rf "$work/CrossPlatform"
  # [EN] Only CYLTabBarController.xcodeproj is built. Carthage lists every Xcode project of the tree; the example apps carry schemes with the same names as the
  #      framework schemes (package product schemes) and made Carthage skip CYLAnimatedItem on GitHub CI (2026-12-02: three of four frameworks built, the zip check failed) or
  #      time out reading CYLTabBarGallery.xcodeproj locally.
  # [CN] 只构建 CYLTabBarController.xcodeproj。Carthage 会列出目录树中所有 Xcode 工程；示例 App 里有与 framework scheme 同名的 scheme（包产品 scheme），
  #      导致 GitHub CI 上 Carthage 跳过 CYLAnimatedItem（四个 framework 只构建了三个，zip 检查失败），本机则在读取 CYLTabBarGallery.xcodeproj 时超时。
  rm -rf "$work/Example" "$work"/Example-*
  # [EN] Carthage can skip a scheme and still exit 0 (1.100.6: the release asset had no CYLTabBarController.xcframework; PR 832 run 47636181501: no CYLUtilsKit,
  #      while the same configuration passed on the previous commit and locally). Build again, up to three times, until all four exist, then fail before zipping.
  # [CN] Carthage 可能跳过某个 scheme 却仍返回 0（1.100.6：发布资产缺 CYLTabBarController.xcframework；PR 832 的运行 47636181501：缺 CYLUtilsKit，
  #      而同样的配置在上一个提交和本机上都通过）。最多重新构建三次，直到四个都存在，然后在打包前失败。
  attempt=1
  while :; do
    (cd "$work" && carthage build --no-skip-current --use-xcframeworks --platform iOS)
    missing=""
    for framework in CYLTabBarController CYLAnimatedItem CYLBadge CYLUtilsKit; do
      [ -d "$work/Carthage/Build/$framework.xcframework" ] || missing="$missing $framework.xcframework"
    done
    [ -z "$missing" ] && break
    echo "carthage build attempt $attempt did not build:$missing" >&2
    [ "$attempt" -lt 3 ] || { echo "error: carthage did not build$missing" >&2; exit 1; }
    attempt=$((attempt + 1))
  done
  mkdir -p "$root/build"
  rm -f "$root/build/$CARTHAGE_ASSET"
  # [EN] All four frameworks in one zip: CYLTabBarController links CYLAnimatedItem, CYLBadge and CYLUtilsKit (docs/Animated-Item-Badge.md), and Carthage's binary
  #      spec extracts every framework of the archive.
  # [CN] 四个 framework 放在同一个 zip 中：CYLTabBarController 链接 CYLAnimatedItem、CYLBadge、CYLUtilsKit（docs/Animated-Item.md），Carthage 的二进制规格会解压
  #      压缩包中的每个 framework。
  (cd "$work/Carthage/Build" && zip -qry "$root/build/$CARTHAGE_ASSET" CYLTabBarController.xcframework CYLAnimatedItem.xcframework CYLBadge.xcframework CYLUtilsKit.xcframework)
  rm -rf "$work"
  echo "Carthage: build/$CARTHAGE_ASSET (upload it to the GitHub release of the tag)"
}

update_spm() {
  release_version
  # `from: "x.y.z"` after this repository's URL or its -Swift mirror's; the dots of the URL are escaped for sed. Quoted lines (">") are records and stay.
  # 引用行（">"）是记录，保持不变。
  # 本仓库或其 -Swift 镜像 URL 之后的 `from: "x.y.z"`；为 sed 转义 URL 中的点。
  changed=0
  for url in "$SPM_URL" "$SPM_MIRROR_URL"; do
    url_pattern=$(printf '%s' "$url" | sed 's/[.]/\\./g')
    for file in README.md docs/*.md; do
      [ -f "$file" ] || continue
      grep -q "$url_pattern\", from: \"" "$file" || continue
      sed "/^>/!s|\($url_pattern\", from: \"\)[^\"]*\"|\1$version\"|g" "$file" > "$file.tmp"
      if cmp -s "$file" "$file.tmp"; then
        rm -f "$file.tmp"
      else
        mv "$file.tmp" "$file"
        changed=1
        echo "SPM: $file now uses from: \"$version\" (commit this change)"
      fi
    done
  done
  [ "$changed" = 1 ] || echo "SPM: every .package(url: ..., from: ...) of $SPM_URL and $SPM_MIRROR_URL already uses $version"
}

# Docs changed, so the generated navigation must follow (CLAUDE.md). 文档有改动，生成的导航需要同步（CLAUDE.md）。
update_navigation() {
  if command -v python3 >/dev/null 2>&1 && [ -f scripts/update-docs-navigation.py ]; then
    python3 scripts/update-docs-navigation.py
  fi
}

# The tag of a release must be the podspec's version (s.source uses it). 发布的 tag 必须等于 podspec 的版本（s.source 使用它）。
check_tag() {
  tag="$1"
  # [EN] The release may not be lower than master's podspec version (scripts/version-floor.sh; docs/instructions/ci-cd.md, rule 22). [CN] 发布版本不得低于 master podspec 的版本。
  sh "$(dirname "$0")/version-floor.sh" check "$tag" || exit 1
  release_version
  if [ "$tag" != "$version" ]; then
    echo "error: the tag '$tag' does not match s.version $version in $PODSPEC. Bump it first (scripts/release.sh bump $tag), merge, then tag that commit." >&2
    exit 1
  fi
  for spec in $ALL_PODSPECS; do
    if [ "$(pod_version "$spec")" != "$tag" ]; then
      echo "error: the tag '$tag' does not match s.version $(pod_version "$spec") in $spec. All the pods share one version (scripts/release.sh bump $tag)." >&2
      exit 1
    fi
  done
  # [EN] The Flutter CHANGELOG entry that `bump` wrote is a placeholder until a person describes the release. [CN] bump 写入的 Flutter CHANGELOG 条目在有人描述发布内容之前只是占位符。
  flutter_log="$(dirname "$0")/../CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
  if [ -f "$flutter_log" ] && grep -q "^\* Released with CYLTabBarController ${tag}[.] (placeholder" "$flutter_log"; then
    echo "error: the Flutter CHANGELOG entry for $tag is still the placeholder written by bump; describe the release in $flutter_log first." >&2
    exit 1
  fi
  echo "Tag $tag matches s.version in $ALL_PODSPECS"
}

# Set s.version in every podspec (only the first s.version line of each). 设置每个 podspec 的 s.version（各只改第一行）。
bump_version() {
  new_version="$1"
  case "$new_version" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "usage: $0 bump <x.y.z>   (e.g. $0 bump 1.99.73)" >&2; exit 1 ;;
  esac
  if printf '%s' "$new_version" | grep -q '[^0-9.]'; then
    echo "error: '$new_version' is not a version like 1.99.73" >&2
    exit 1
  fi
  sh "$(dirname "$0")/version-floor.sh" check "$new_version" || exit 1
  release_version
  old_version=$version
  for spec in $ALL_PODSPECS; do
    sed "1,/^[[:space:]]*s\.version[[:space:]]*=/s|^\([[:space:]]*s\.version[[:space:]]*=[[:space:]]*[\"']\)[^\"']*\([\"']\)|\1$new_version\2|" "$spec" > "$spec.tmp"
    mv "$spec.tmp" "$spec"
    if [ "$(pod_version "$spec")" != "$new_version" ]; then
      echo "error: could not set s.version in $spec" >&2
      exit 1
    fi
  done
  version=$old_version
  # [EN] The non-iOS packages (npm, pub.dev, ohpm) carry the same number: publish-platforms.sh stops when one differs from the tag.
  # [CN] 非 iOS 包（npm、pub.dev、ohpm）使用同一版本号：任何一个与 tag 不同，publish-platforms.sh 都会停止。
  sh "$(dirname "$0")/bump-package-versions.sh" "$old_version" "$new_version" || exit 1
  echo "Podspecs ($ALL_PODSPECS): s.version $version → $new_version (commit this change, then tag the merged commit $new_version)"
}

case "${1:-}" in
  version)   release_version; echo "$version" ;;
  check-tag) check_tag "${2:?usage: $0 check-tag <tag>}" ;;
  bump)      bump_version "${2:-}"; update_carthage; update_spm; update_navigation ;;
  carthage)  update_carthage ;;
  xcframework) build_xcframework ;;
  spm)       update_spm; update_navigation ;;
  versions)  update_carthage; update_spm; update_navigation ;;
  *)         echo "usage: $0 check-tag <tag> | version | versions | bump <x.y.z> | carthage | spm | xcframework | tag <x.y.z> (both repositories)" >&2; exit 2 ;;
esac
