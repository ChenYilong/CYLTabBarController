#!/bin/sh
# Offline test of the JDK 17 preflight of scripts/publish-platforms.sh android, with a fake `java`. Run: sh scripts/test-publish-jdk.sh
# [CN] 用假的 `java` 离线测试 scripts/publish-platforms.sh android 的 JDK 17 预检。
# [EN] The publish script checks the version before the preflight, so the test runs a copy of it on versions and a floor file of its
#      own: the result depends neither on the repository's current versions nor on the network.
# [CN] 发布脚本在预检之前先检查版本，因此测试在副本上运行它，版本与下限文件都由测试提供：结果不依赖仓库当前版本，也不依赖网络。
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
fake() { # version text
  mkdir -p "$tmp/bin"
  printf '#!/bin/sh\necho "openjdk version \\"%s\\" 2024-01-01" >&2\n' "$1" > "$tmp/bin/java"
  chmod +x "$tmp/bin/java"
}
# [EN] The copy: what `release.sh bump` and the publish script read up to the preflight, with every version set to $ver.
# [CN] 副本：`release.sh bump` 以及发布脚本在预检之前读取的文件，所有版本设为 $ver。
ver=99.0.0
repo="$tmp/repo"
mkdir -p "$repo/scripts" "$repo/Example-Swift-Carthage"
for f in publish-platforms.sh release.sh version-floor.sh bump-package-versions.sh check-flutter-changelog.sh; do cp "scripts/$f" "$repo/scripts/" || exit 1; done
cp CYLUtils.podspec CYLBadge.podspec CYLAnimatedItem.podspec CYLTabBarController.podspec "$repo/" || exit 1
cp Example-Swift-Carthage/Cartfile "$repo/Example-Swift-Carthage/" || exit 1
printf 'Pod::Spec.new do |s|\n  s.name = "CYLTabBarController"\n  s.version = "%s"\nend\n' "$ver" > "$tmp/floor.podspec"
export VERSION_FLOOR_FILE="$tmp/floor.podspec"
if ! sh "$repo/scripts/release.sh" bump "$ver" > "$tmp/out" 2>&1; then cat "$tmp/out"; echo "FAIL: fixture setup (release.sh bump $ver)"; exit 1; fi
for v in 11.0.20 1.8.0_392; do
  fake "$v"
  if PATH="$tmp/bin:$PATH" bash "$repo/scripts/publish-platforms.sh" android "$ver" > "$tmp/out" 2>&1; then bad "java $v is refused"; elif grep -q 'JDK 17' "$tmp/out" && grep -q 'JAVA_HOME' "$tmp/out"; then ok; else bad "java $v: message names JDK 17 and JAVA_HOME"; fi
done
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
