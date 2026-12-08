#!/usr/bin/env bash
# [EN] Fails unless every copy of the Remote Config demo template is byte-for-byte the Android one (the source of truth; the Gradle module
#      needs it inside its assets, so the others are copies) and every copy is valid JSON. Run it after editing any of them.
# [CN] 除非 Remote Config 演示模板的每个副本都与 Android 的完全一致（Android 的为准；Gradle 模块需要它位于自己的 assets 中，其余为副本），
#      且每个副本都是合法 JSON，否则失败。修改其中任何一个后运行。
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="Example-Android/example-remoteconfig/src/main/assets/RemoteConfigDemo/template.json"
COPIES="
Example-Shared/RemoteConfigDemo/template.json
CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/RemoteConfigDemo/template.json
CrossPlatform/wechat-miniprogram-cyltabbar/example/miniprogram/pages/remote-config/template.json
CrossPlatform/react-native-cyltabbar/example/src/demo/RemoteConfigDemo/template.json
CrossPlatform/flutter_cyltabbar/example/assets/remote_config_demo/template.json
"
status=0
python3 -c "import json,sys; json.load(open(sys.argv[1], encoding='utf-8'))" "$ROOT/$SOURCE" || { echo "invalid JSON: $SOURCE" >&2; exit 1; }
for copy in $COPIES; do
  if [[ ! -f "$ROOT/$copy" ]]; then echo "missing: $copy" >&2; status=1
  elif ! cmp -s "$ROOT/$SOURCE" "$ROOT/$copy"; then echo "differs from $SOURCE: $copy" >&2; status=1
  else echo "same: $copy"; fi
done
exit "$status"
