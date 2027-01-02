#!/bin/bash
# Publishes the non-iOS packages of one release tag (iOS is the SwiftPM tag and its mirror: scripts/release.sh).
#
#   scripts/publish-platforms.sh <platform> <x.y.z> [--publish]
#   platform: android | react-native | mini-program | flutter | all | harmonyos (rewrites the HARs' file: dependencies, then ohpm; the HARs are built by hand)
#
# [EN] Without --publish nothing is uploaded: every package is packed and checked (a dry run). With --publish the upload runs,
#      and a missing credential stops with the name of the secret. Registry versions can never be replaced, so every package
#      first asks its registry whether the version is there and then does nothing (a repair run is safe).
#      Secrets (docs/Publishing-Platforms.md; the same names as CYLDeallocBlockExecutor):
#        android  MAVEN_CENTRAL_USERNAME, MAVEN_CENTRAL_PASSWORD (Central Portal user token), SIGNING_KEY, SIGNING_PASSWORD
#        npm      NPM_TOKEN until each package exists (first publish); afterwards none with a trusted publisher (GitHub OIDC)
#        flutter  none (pub.dev OIDC; the first version is published by hand)
#      The packages are published from their tracked directories as they are (files lists, versions set by `release.sh bump`);
#      this script only checks that each version equals the tag. Nothing here tags, merges or changes a registry setting.
# [CN] 不带 --publish 时不上传：只打包并检查（演练）。带 --publish 时上传，缺少凭据时报出 secret 名称并停止。仓库中的版本不能覆盖，
#      因此每个包先查询仓库是否已有该版本，有则跳过（可安全重跑）。Secret 见 docs/Publishing-Platforms.md（与 CYLDeallocBlockExecutor 同名）。
#      包按其受版本控制的目录原样发布（files 列表、版本由 `release.sh bump` 设置）；本脚本只检查版本等于 tag。本脚本不打 tag、不合并、不改仓库设置。
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
PLATFORM="${1:-}"; VERSION="${2:-}"; MODE="${3:-dry-run}"
MAVEN_GROUP="${MAVEN_GROUP:-io.github.chenyilong}"
NPM_MINI_PROGRAMS="wechat-miniprogram-cyltabbar gif-miniprogram lottie-miniprogram pag-miniprogram rive-miniprogram svga-miniprogram"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-publish.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

usage() { sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
[ -n "$PLATFORM" ] || usage
printf '%s' "$VERSION" | grep -E -q '^[0-9]+\.[0-9]+\.[0-9]+$' || usage
case "$MODE" in dry-run|--publish) ;; *) usage ;; esac
PUBLISH=false; [ "$MODE" = "--publish" ] && PUBLISH=true

# [EN] The tag is the release: it must equal s.version (the same gate as the Release workflow).
# [CN] tag 即版本：必须等于 s.version（与 Release workflow 相同的检查）。
# [EN] A dry run may still carry the placeholder CHANGELOG entry of `release.sh bump` (the dry run only needs it to exist); --publish may not.
# [CN] 演练时 CHANGELOG 可以仍是 `release.sh bump` 的占位条目（演练只要求它存在）；--publish 不行。
if ! $PUBLISH; then export CYL_ALLOW_PLACEHOLDER_CHANGELOG=1; fi
sh scripts/release.sh check-tag "$VERSION"

need_secret() { # name, where to read about it
  if [ -z "${!1:-}" ]; then
    echo "error: the repository secret $1 is not set ($2)" >&2
    exit 1
  fi
}

# --- npm (React Native, Mini Program) ---------------------------------------------------------------------------------
publish_npm() { # directory under CrossPlatform
  local dir="$ROOT/CrossPlatform/$1" name version
  # [EN] The file is piped in, not required by path: node cannot open a Git Bash path such as /c/... on Windows.
  # [CN] 文件通过标准输入传入，而不是按路径 require：Windows 上 node 无法打开 Git Bash 的 /c/... 路径。
  name="$(node -p "JSON.parse(require('fs').readFileSync(0, 'utf8')).name" < "$dir/package.json")"
  version="$(node -p "JSON.parse(require('fs').readFileSync(0, 'utf8')).version" < "$dir/package.json")"
  echo "== npm $name@$VERSION ($1)"
  [ "$version" = "$VERSION" ] || { echo "error: $1/package.json has version $version, not $VERSION (run scripts/release.sh bump)" >&2; return 1; }
  if npm view "$name@$VERSION" version > /dev/null 2>&1; then echo "already published: $name@$VERSION"; return 0; fi
  # [EN] lib/ of React Native is built (bob), not tracked; the Mini Program packages ship their tracked miniprogram_dist/ or src/.
  # [CN] React Native 的 lib/ 需要构建（bob），不在仓库中；小程序包直接发布仓库中的 miniprogram_dist/ 或 src/。
  #      Its yarn.lock is not tracked, so it is built in a temporary copy (outside the repository, whose root package.json would
  #      otherwise claim it) without the example apps.
  #      React Native 的 yarn.lock 不在仓库中，因此在临时副本中构建（位于仓库之外，否则根目录 package.json 会把它当作子项目），不含示例 App。
  if [ "$1" = react-native-cyltabbar ]; then
    # [EN] rsync is missing on Windows (Git Bash): tar, which Git Bash and macOS both have, makes the same copy.
    # [CN] Windows（Git Bash）没有 rsync：用 Git Bash 和 macOS 都有的 tar 做同样的复制。
    mkdir -p "$WORK/rn"
    if command -v rsync > /dev/null 2>&1; then
      rsync -a --exclude '/example*' --exclude node_modules --exclude /lib "$dir/" "$WORK/rn/"
    else
      tar -C "$dir" --exclude='./example*' --exclude=node_modules --exclude=./lib -cf - . | tar -C "$WORK/rn" -xf -
    fi
    dir="$WORK/rn"
    # [EN] The build compiles src/__tests__, which imports ../../../wrapper-fixtures (CrossPlatform/wrapper-fixtures). The copy sits outside
    #      the repository, so that folder is copied to the same depth above it: $WORK/wrapper-fixtures.
    # [CN] 构建会编译 src/__tests__，其中 import 了 ../../../wrapper-fixtures（即 CrossPlatform/wrapper-fixtures）。副本位于仓库之外，
    #      因此把该目录复制到副本上方相同的层级：$WORK/wrapper-fixtures。
    cp -R "$ROOT/CrossPlatform/wrapper-fixtures" "$WORK/wrapper-fixtures"
    (cd "$dir" && touch yarn.lock && YARN_ENABLE_IMMUTABLE_INSTALLS=false node .yarn/releases/yarn-4.18.1.cjs install \
      && node .yarn/releases/yarn-4.18.1.cjs prepare)
  fi
  (cd "$dir" && npm pack --dry-run --ignore-scripts)
  $PUBLISH || { echo "dry run: nothing uploaded"; return 0; }
  if [ -n "${NODE_AUTH_TOKEN:-${NPM_TOKEN:-}}" ]; then
    # [EN] A token (first publish, or a fallback), written to a temporary npmrc, never to the repository.
    # [CN] 令牌（首次发布或备用），写入临时 npmrc，不写入仓库。
    printf '//registry.npmjs.org/:_authToken=%s\n' "${NODE_AUTH_TOKEN:-$NPM_TOKEN}" > "$WORK/npmrc"
    (cd "$dir" && npm publish --ignore-scripts --userconfig "$WORK/npmrc" --access public)
  elif [ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ]; then
    # [EN] GitHub OIDC (npm trusted publishing): id-token: write, npm 11.5.1 or later, NO registry-url in setup-node.
    # [CN] GitHub OIDC（npm 可信发布）：需要 id-token: write、npm 11.5.1 以上，setup-node 不能设置 registry-url。
    (cd "$dir" && npm publish --ignore-scripts --access public)
  else
    need_secret NPM_TOKEN "first publish of $name; see docs/Publishing-Platforms.md"
  fi
}

publish_mini_programs() {
  local failed=""
  for d in $NPM_MINI_PROGRAMS; do publish_npm "$d" || failed="$failed $d"; done
  [ -z "$failed" ] || { echo "FAILED:$failed" >&2; return 1; }
}

# --- Flutter (pub.dev) --------------------------------------------------------------------------------------------------
publish_flutter() {
  local dir="$ROOT/CrossPlatform/flutter_cyltabbar" name=cyl_tab_bar_controller version
  version="$(sed -n 's/^version: *//p' "$dir/pubspec.yaml")"
  echo "== pub.dev $name@$VERSION"
  [ "$version" = "$VERSION" ] || { echo "error: flutter_cyltabbar/pubspec.yaml has version $version, not $VERSION" >&2; exit 1; }
  if curl -fsS "https://pub.dev/api/packages/$name" 2> /dev/null | grep -q "\"version\":\"$VERSION\""; then
    echo "already published: $name@$VERSION"; return 0
  fi
  (cd "$dir" && flutter pub get > /dev/null && flutter pub publish --dry-run)
  $PUBLISH || { echo "dry run: nothing uploaded"; return 0; }
  # [EN] pub.dev accepts automated publishing only for a package that exists (the first version is published by hand).
  # [CN] pub.dev 只对已存在的包接受自动发布（第一个版本需手动发布）。
  [ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] || { echo "error: pub.dev publishing needs the GitHub OIDC token (id-token: write). By hand: cd CrossPlatform/flutter_cyltabbar && dart pub publish" >&2; exit 1; }
  (cd "$dir" && dart pub publish --force)
}

# --- Android (Maven Central through the Central Portal: scripts/publish-android.sh) ---------------------------------------
# [EN] The Android build needs JDK 17 or newer; stop early with the way to select it. [CN] Android 构建需要 JDK 17 或更新版本；尽早停止并说明如何选择。
need_jdk17() {
  local line major
  line="$(java -version 2>&1 | head -n 1 || true)"
  major="$(printf '%s' "$line" | sed -n 's/.*version "\([0-9]*\).*/\1/p')"
  if [ "$major" = "1" ]; then major="$(printf '%s' "$line" | sed -n 's/.*version "1\.\([0-9]*\).*/\1/p')"; fi
  if [ -z "$major" ] || [ "$major" -lt 17 ]; then
    echo "error: the Android publish needs JDK 17 or newer, found: ${line:-no java}. Select one with JAVA_HOME (for example JAVA_HOME=$(/usr/libexec/java_home -v 17) on macOS) and run again." >&2
    exit 1
  fi
}

# [EN] The Android build also needs Gradle (the project wrapper, else gradle on the PATH) and a working python3 (the Microsoft Store
#      stub of Windows does not count): stop before the build, not after it. Example-Android has no wrapper; on Windows put a
#      Gradle 8.9+ distribution on the PATH.
# [CN] Android 构建还需要 Gradle（项目 wrapper，否则 PATH 中的 gradle）和可用的 python3（Windows 的 Microsoft Store 占位程序不算）：
#      在构建之前就停止，而不是之后。Example-Android 没有 wrapper；Windows 上请把 Gradle 8.9+ 发行版放到 PATH。
need_gradle_and_python() {
  if [ ! -x "$ROOT/Example-Android/gradlew" ] && ! command -v gradle > /dev/null 2>&1; then
    echo "error: the Android publish needs Gradle: Example-Android has no gradlew and gradle is not on the PATH. Install Gradle 8.9 or newer and put its bin folder on the PATH." >&2
    exit 1
  fi
  if ! python3 -c 'import json, sys' > /dev/null 2>&1; then
    echo "error: the Android publish needs a working python3 (found none, or only the Microsoft Store stub). Install Python 3 and put it first on the PATH." >&2
    exit 1
  fi
}

publish_android() {
  need_jdk17
  echo "== Maven Central $MAVEN_GROUP:cyl-tab-bar-controller:$VERSION"
  local path="${MAVEN_GROUP//./\/}/cyl-tab-bar-controller/$VERSION/cyl-tab-bar-controller-$VERSION.pom"
  if [ "$(curl -s -o /dev/null -w '%{http_code}' -I "https://repo1.maven.org/maven2/$path")" = "200" ]; then
    echo "already published: $MAVEN_GROUP:cyl-tab-bar-controller:$VERSION"; return 0
  fi
  need_gradle_and_python
  if $PUBLISH; then
    need_secret MAVEN_CENTRAL_USERNAME "Central Portal user token; see docs/Publishing-Platforms.md"
    need_secret MAVEN_CENTRAL_PASSWORD "Central Portal user token; see docs/Publishing-Platforms.md"
    need_secret SIGNING_KEY "ASCII-armored PGP private key; see docs/Publishing-Platforms.md"
    need_secret SIGNING_PASSWORD "passphrase of SIGNING_KEY; see docs/Publishing-Platforms.md"
    # [EN] USER_MANAGED (default): the deployment waits on central.sonatype.com until a person presses Publish.
    # [CN] USER_MANAGED（默认）：部署停在 central.sonatype.com，等待人工点击 Publish。
    bash scripts/publish-android.sh central --version "$VERSION" --skip-tests
  else
    bash scripts/publish-android.sh staging --version "$VERSION" --skip-tests
  fi
}

# [EN] HarmonyOS: the HARs are built by hand (DevEco Studio or hvigorw assembleHar). The sources keep `file:` dependencies on the sibling
#      modules, which `ohpm publish` rejects, so this step copies each built HAR and rewrites those dependencies to the module versions
#      inside the copy only (scripts/harmonyos-release-hars.js; nothing in the repository changes), lowest layer first. Without
#      --publish every copy goes through `ohpm prepublish` (the dry run of ohpm). With --publish the copies are uploaded: ohpm needs
#      its key (ohpm config key_path and publish_id), which only a machine with DevEco Studio has.
#      Known warning, not fixable here: hvigor prints "The version number ... does not comply with the SemVer specification" for 1.101.x,
#      because its check (regex ^[1-9]\d?(\.([1-9]?\d)){2}$ in DevEco Studio's abstract-pre-build.js) accepts only 0 to 99 as minor and
#      patch (checked in DevEco Studio 6.0.1.251); real SemVer allows 101. The release number is shared by every platform, so the warning stays while the minor number is 100+.
# [CN] HarmonyOS：HAR 需手动构建（DevEco Studio 或 hvigorw assembleHar）。源码中同级模块使用 `file:` 依赖，`ohpm publish` 会拒绝，
#      所以本步骤复制每个已构建的 HAR，只在副本内把这些依赖改写为模块版本（scripts/harmonyos-release-hars.js；仓库内容不变），
#      由底层到上层。不带 --publish 时每个副本执行 `ohpm prepublish`（ohpm 的演练）；带 --publish 时上传副本（需要 ohpm 密钥）。
#      已知警告，无法在此修复：hvigor 对 1.101.x 打印 SemVer 警告，因为其检查只接受 0 到 99 的次版本号和修订号（真正的 SemVer 允许 101）。
publish_harmonyos() {
  command -v node > /dev/null 2>&1 || { echo "error: node is needed for the HarmonyOS release step" >&2; exit 1; }
  command -v ohpm > /dev/null 2>&1 || { echo "error: ohpm is not on the PATH (it ships with DevEco Studio: <DevEco>/tools/ohpm/bin)" >&2; exit 1; }
  echo "== ohpm HARs $VERSION (build them first: hvigorw assembleHar per module)"
  local line har
  CYL_EXPECTED_VERSION="$VERSION" node scripts/harmonyos-release-hars.js "$ROOT/CrossPlatform/harmonyos-cyltabbar" "$WORK/har" \
    cyltabbar cylanimateditem_pag cylanimateditem_rive > "$WORK/har.list"
  if $PUBLISH; then
    local key
    for key in key_path publish_id; do
      case "$(ohpm config get "$key" < /dev/null 2> /dev/null | tr -d '[:space:]')" in
        ""|undefined|null) echo "error: ohpm config $key is not set (ohpm config set $key <value>)" >&2; exit 1 ;;
      esac
    done
  fi
  while read -r line; do
    har="${line#* }"
    echo "-- ${line%% *}"
    if $PUBLISH; then
      # [EN] Registry versions can never be replaced: skip what is already there, stop when the registry cannot be asked.
      # [CN] 仓库中的版本不能覆盖：已存在则跳过；无法查询仓库时停止。
      if out="$(ohpm info "${line%% *}" < /dev/null 2>&1)"; then echo "already published: ${line%% *}"; continue; fi
      printf '%s' "$out" | grep -q -E 'NOTFOUND' || { echo "error: cannot ask the registry about ${line%% *}: $out" >&2; exit 1; }
      ohpm publish "$har" < /dev/null
    else
      ohpm prepublish "$har" < /dev/null
    fi
  done < "$WORK/har.list"
}

case "$PLATFORM" in
  android)       publish_android ;;
  react-native)  publish_npm react-native-cyltabbar ;;
  mini-program)  publish_mini_programs ;;
  flutter)       publish_flutter ;;
  harmonyos)     publish_harmonyos ;;
  all)           failed=""
                 for p in android react-native mini-program flutter; do bash "$0" "$p" "$VERSION" "$MODE" || failed="$failed $p"; done
                 [ -z "$failed" ] || { echo "FAILED:$failed" >&2; exit 1; } ;;
  *) usage ;;
esac
