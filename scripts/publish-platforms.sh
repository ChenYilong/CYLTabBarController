#!/bin/bash
# Publishes the non-iOS packages of one release tag (iOS is the SwiftPM tag and its mirror: scripts/release.sh).
#
#   scripts/publish-platforms.sh <platform> <x.y.z> [--publish]
#   platform: android | react-native | mini-program | flutter | all | harmonyos (prints the manual steps)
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
  name="$(node -p "require('$dir/package.json').name")"
  version="$(node -p "require('$dir/package.json').version")"
  echo "== npm $name@$VERSION ($1)"
  [ "$version" = "$VERSION" ] || { echo "error: $1/package.json has version $version, not $VERSION (run scripts/release.sh bump)" >&2; return 1; }
  if npm view "$name@$VERSION" version > /dev/null 2>&1; then echo "already published: $name@$VERSION"; return 0; fi
  # [EN] lib/ of React Native is built (bob), not tracked; the Mini Program packages ship their tracked miniprogram_dist/ or src/.
  # [CN] React Native 的 lib/ 需要构建（bob），不在仓库中；小程序包直接发布仓库中的 miniprogram_dist/ 或 src/。
  #      Its yarn.lock is not tracked, so it is built in a temporary copy (outside the repository, whose root package.json would
  #      otherwise claim it) without the example apps.
  #      React Native 的 yarn.lock 不在仓库中，因此在临时副本中构建（位于仓库之外，否则根目录 package.json 会把它当作子项目），不含示例 App。
  if [ "$1" = react-native-cyltabbar ]; then
    rsync -a --exclude '/example*' --exclude node_modules --exclude /lib "$dir/" "$WORK/rn/"
    dir="$WORK/rn"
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

publish_android() {
  need_jdk17
  echo "== Maven Central $MAVEN_GROUP:cyl-tab-bar-controller:$VERSION"
  local path="${MAVEN_GROUP//./\/}/cyl-tab-bar-controller/$VERSION/cyl-tab-bar-controller-$VERSION.pom"
  if [ "$(curl -s -o /dev/null -w '%{http_code}' -I "https://repo1.maven.org/maven2/$path")" = "200" ]; then
    echo "already published: $MAVEN_GROUP:cyl-tab-bar-controller:$VERSION"; return 0
  fi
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

harmonyos() {
  cat << 'T'
HarmonyOS (ohpm) is published by hand from a machine with DevEco Studio; there is no non-interactive path for the key passphrase.
  1. Open CrossPlatform/harmonyos-cyltabbar in DevEco Studio and build the HARs (Build > Build Hap(s)/APP(s) > Build HAR(s)):
     cyl-utils, cyl-badge, cyl-animated-item, cyl-tab-bar-controller (and the animation modules that should ship; folders cylutils, cylbadge, cylanimateditem, cyltabbar).
  2. Check that each module's oh-package.json5 version equals the tag (release.sh bump sets it).
  3. ohpm publish <module>/build/default/outputs/default/<module>.har, lowest layer first (ohpm config key_path and publish_id;
     see docs/Publishing-Platforms.md).
T
}

case "$PLATFORM" in
  android)       publish_android ;;
  react-native)  publish_npm react-native-cyltabbar ;;
  mini-program)  publish_mini_programs ;;
  flutter)       publish_flutter ;;
  harmonyos)     harmonyos ;;
  all)           failed=""
                 for p in android react-native mini-program flutter; do bash "$0" "$p" "$VERSION" "$MODE" || failed="$failed $p"; done
                 [ -z "$failed" ] || { echo "FAILED:$failed" >&2; exit 1; } ;;
  *) usage ;;
esac
