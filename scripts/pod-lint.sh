#!/bin/sh
# Usage:
#   scripts/pod-lint.sh lib      [extra pod args]   # pod lib lint
#   scripts/pod-lint.sh push     [extra pod args]   # pod trunk push, then update the Carthage and SPM versions (below)
#   scripts/pod-lint.sh carthage                    # only update the Carthage version (binary spec and demo Cartfile)
#   scripts/pod-lint.sh xcframework                 # build build/CYLTabBarController.xcframework.zip (Carthage binary)
#   scripts/pod-lint.sh spm                         # only update the Swift Package Manager version
#   scripts/pod-lint.sh versions                    # update both, without pushing
#   scripts/pod-lint.sh version                     # print s.version
#   scripts/pod-lint.sh check-tag <tag>             # exit 1 unless <tag> equals s.version (used by the Release workflow)
#   scripts/pod-lint.sh bump <x.y.z>                # set s.version, then `versions`: prepares a release pull request
#
# [EN] Release (docs/Mac-CI-CD.md): `bump` on a branch from master → pull request, CI → merge → tag the merge commit
#      with the same version → the Release workflow runs `check-tag` and `push`.
# [CN] 发布流程（docs/Mac-CI-CD.md）：从 master 新建分支执行 `bump` → PR 跑 CI → 合并 → 在合并提交上打同名 tag → Release workflow
#      执行 `check-tag` 与 `push`。
#
# [EN] Carthage and Swift Package Manager have no registry: a release is the git tag that `pod trunk push` also
#      requires. After a push, the places that pin this library's version follow the podspec's s.version:
#      - Carthage: a prebuilt XCFramework (docs/Carthage.md). Apps use `binary "<CYLTabBarController.json URL>"`:
#        Carthage cannot build this repository from source since it holds the Flutter examples' Xcode projects.
#        CYLTabBarController.json gets "<s.version>": "<release asset URL>" (the URL is known before the release, so
#        `bump` adds it to the release pull request); the Release workflow uploads the zip that `xcframework` builds.
#        The demo's Example-Swift-Carthage/Cartfile becomes `binary "..." ~> <s.version>`.
#      - SPM: every `.package(url: ".../CYLTabBarController.git", from: "...")` in README.md and docs/*.md becomes
#        `from: "<s.version>"` (Package.swift has no version; the SPM demo uses a local package).
#      The documentation navigation is regenerated afterwards. Commit the changes.
# [CN] Carthage 与 Swift Package Manager 都没有中央仓库：版本就是 `pod trunk push` 同样需要的 git tag。push 成功后，所有固定本库
#      版本的地方都跟随 podspec 的 s.version：
#      - Carthage：预编译的 XCFramework（docs/Carthage.md）。App 使用 `binary "<CYLTabBarController.json 的 URL>"`：本仓库包含
#        Flutter 示例的 Xcode 工程，Carthage 无法从源码编译。CYLTabBarController.json 添加 "<s.version>": "<Release 附件 URL>"
#        （URL 在发布前已确定，因此 `bump` 会把它加入发布 PR）；Release workflow 上传 `xcframework` 生成的 zip。
#        演示工程的 Example-Swift-Carthage/Cartfile 改为 `binary "..." ~> <s.version>`。
#      - SPM：README.md 与 docs/*.md 中所有 `.package(url: ".../CYLTabBarController.git", from: "...")` 改为
#        `from: "<s.version>"`（Package.swift 没有版本号；SPM 演示工程使用本地 package）。
#      之后重新生成文档导航。请提交这些修改。
set -e
cd "$(dirname "$0")/.."
export XCODE_XCCONFIG_FILE="$PWD/scripts/pod-lint.xcconfig"

PODSPEC=CYLTabBarController.podspec
# [EN] The animated item component, a pod of its own that CYLTabBarController depends on: linted and pushed first, same version.
# [CN] 动效组件，CYLTabBarController 依赖的独立 pod：先检查、先发布，版本相同。
COMPONENT_PODSPEC=CYLAnimatedItem.podspec
# [EN] Every published pod, bottom layer first. They share one version (each depends on the ones below it with
#      s.version.to_s), so `bump` and `check-tag` cover all of them.
# [CN] 所有发布的 pod，最底层在前。它们使用同一版本（每层以 s.version.to_s 依赖下层），因此 `bump` 与 `check-tag` 覆盖全部。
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
  rm -rf "$work"/Example-*
  (cd "$work" && carthage build --no-skip-current --use-xcframeworks --platform iOS)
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
  release_version
  if [ "$tag" != "$version" ]; then
    echo "error: the tag '$tag' does not match s.version $version in $PODSPEC. Bump it first (scripts/pod-lint.sh bump $tag), merge, then tag that commit." >&2
    exit 1
  fi
  for spec in $ALL_PODSPECS; do
    if [ "$(pod_version "$spec")" != "$tag" ]; then
      echo "error: the tag '$tag' does not match s.version $(pod_version "$spec") in $spec. All the pods share one version (scripts/pod-lint.sh bump $tag)." >&2
      exit 1
    fi
  done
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
  echo "Podspecs ($ALL_PODSPECS): s.version $version → $new_version (commit this change, then tag the merged commit $new_version)"
}

# [EN] Pending: remove after CYLDeallocBlockExecutor 1.4.0 is published (docs/Lifecycle-Library.md). The core subspec needs
#      CYLDeallocBlockExecutor ~> 1.4, which is not on trunk yet, so `lib` lints against a local podspec that fetches
#      the branch the Podfiles pin (--external-podspecs downloads its source). Set CYL_DEALLOC_EXECUTOR_BRANCH= (empty) to lint against trunk.
# [CN] 待办：CYLDeallocBlockExecutor 1.4.0 发布后删除（docs/Lifecycle-Library.md）。核心子库依赖 CYLDeallocBlockExecutor ~> 1.4，
#      trunk 上还没有，因此 `lib` 使用一个从 Podfile 所固定分支获取源码的本地 podspec。设置 CYL_DEALLOC_EXECUTOR_BRANCH=（空）
#      则使用 trunk。
CYL_DEALLOC_EXECUTOR_BRANCH="${CYL_DEALLOC_EXECUTOR_BRANCH-1.4.0}"  # a tag, commit or branch, as the Podfiles pin
lint_external_podspecs() {
  [ -n "$CYL_DEALLOC_EXECUTOR_BRANCH" ] || return 0
  dir="$PWD/build/pod-lint-podspecs"
  mkdir -p "$dir"
    case "$CYL_DEALLOC_EXECUTOR_BRANCH" in
      *[!0-9a-f]* | ?????????????????????????????????????????*) pin_key=":tag" ;;
      ????????????????????????????????????????) pin_key=":commit" ;;
      *) pin_key=":tag" ;;
    esac
  curl -fsSL --proto '=https' --tlsv1.2 "https://raw.githubusercontent.com/ChenYilong/CYLDeallocBlockExecutor/$CYL_DEALLOC_EXECUTOR_BRANCH/CYLDeallocBlockExecutor.podspec" |
    sed "s|:tag => s.version.to_s|$pin_key => \"$CYL_DEALLOC_EXECUTOR_BRANCH\"|" > "$dir/CYLDeallocBlockExecutor.podspec"
  grep -q -E ":(commit|tag) => \"$CYL_DEALLOC_EXECUTOR_BRANCH\"" "$dir/CYLDeallocBlockExecutor.podspec" || { echo "error: could not pin CYLDeallocBlockExecutor to $CYL_DEALLOC_EXECUTOR_BRANCH" >&2; exit 1; }
  echo "--external-podspecs=$dir/CYLDeallocBlockExecutor.podspec"
}

case "$1" in
  push)      shift
            # [EN] Bottom-up; --synchronous: each pod depends on the one pushed just before it, which the CDN does not list yet.
            # [CN] 自下而上发布；--synchronous：每个 pod 依赖刚刚发布的下层 pod，CDN 上此时还查不到它。
            # [EN] CocoaPods Trunk became read-only on 2026-12-02 and accepts no new podspec ("CocoaPods Trunk became read-only on December 2nd 2026 and no
            #      longer accepts new Podspecs", seen in the Release run 46874544145 of tag 1.100.0). So the trunk push is skipped by default
            #      (CYL_TRUNK_READONLY=1); the release is the git tag (CocoaPods users use `:git` and `:tag`, SwiftPM and Carthage use the tag). Set
            #      CYL_TRUNK_READONLY=0 if trunk ever accepts podspecs again.
            # [CN] CocoaPods Trunk 已于 2026-12-02 变为只读，不再接受新的 podspec（见 tag 1.100.0 的 Release run 46874544145 日志）。因此默认跳过
            #      trunk 发布（CYL_TRUNK_READONLY=1）；发布即 git tag（CocoaPods 用户使用 `:git` 与 `:tag`，SwiftPM 与 Carthage 使用 tag）。
            #      若 trunk 将来重新接受 podspec，设置 CYL_TRUNK_READONLY=0。
            if [ "${CYL_TRUNK_READONLY:-1}" = 1 ]; then
              echo "CocoaPods Trunk is read-only (since 2026-12-02): no 'pod trunk push'; the git tag is the release."
            else
              # [EN] Resumable (2026-12-02, owner order to publish the four pods): a spec whose version is already on trunk (HTTP 200 or the 302 redirect of the spec endpoint) is skipped, so a rerun after a failure in the middle of the chain continues with the pods that are missing instead of stopping at "duplicate version".
              # [CN] 可续传（2026-12-02，owner 要求发布四个 pod）：版本已在 trunk 上的 podspec（spec 接口返回 200 或 302）会被跳过，因此链条中途失败后重跑会继续发布缺少的 pod，而不是因“版本重复”而停止。
              for spec in $ALL_PODSPECS; do
                pod_name="${spec%.podspec}"
                pod_version="$(grep -m1 -E 's\.version' "$spec" | sed -E 's/.*"([^"]+)".*/\1/')"
                code="$(curl -s -o /dev/null -w '%{http_code}' "https://trunk.cocoapods.org/api/v1/pods/$pod_name/specs/$pod_version" || echo 000)"
                if [ "$code" = 200 ] || [ "$code" = 302 ]; then echo "trunk already has $pod_name $pod_version (HTTP $code): skipped"; continue; fi
                pod trunk push "$spec" --allow-warnings --synchronous "$@"
              done
            fi
            update_carthage; update_spm; update_navigation ;;
  version)   release_version; echo "$version" ;;
  check-tag) check_tag "${2:?usage: $0 check-tag <tag>}" ;;
  bump)      bump_version "${2:-}"; update_carthage; update_spm; update_navigation ;;
  carthage) update_carthage ;;
  xcframework) build_xcframework ;;
  spm)      update_spm; update_navigation ;;
  versions) update_carthage; update_spm; update_navigation ;;
  *)        [ "$1" = lib ] && shift
            # [EN] Layers bottom-up (CYLUtils, CYLBadge, CYLAnimatedItem, CYLTabBarController): each lint includes the podspecs below it, as none is on trunk yet.
            # [CN] 自下而上逐层检查（CYLUtils、CYLBadge、CYLAnimatedItem、CYLTabBarController）：每层都带上它下面各层的 podspec，因为它们都还不在 trunk 上。
            external_podspecs="$(lint_external_podspecs)"
            pod lib lint CYLUtils.podspec --allow-warnings ${external_podspecs:+"$external_podspecs"} "$@"
            pod lib lint CYLBadge.podspec --allow-warnings --include-podspecs=CYLUtils.podspec ${external_podspecs:+"$external_podspecs"} "$@"
            pod lib lint "$COMPONENT_PODSPEC" --allow-warnings --include-podspecs="{CYLUtils,CYLBadge}.podspec" ${external_podspecs:+"$external_podspecs"} "$@"
            pod lib lint "$PODSPEC" --allow-warnings --include-podspecs="{CYLUtils,CYLBadge,CYLAnimatedItem}.podspec" ${external_podspecs:+"$external_podspecs"} "$@" ;;
esac
