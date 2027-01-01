#!/usr/bin/env python3
"""[EN] The names of React Native, Flutter and the Mini Program (docs/PlusButton-Symmetry.md, "Interface"). Run: python3 scripts/check-wrapper-names.py
  1. Every quoted configuration key "CYL..." in their sources is one that the iOS and the Android library read.
  2. FEATURES is the API map of the plus button, card and More sheet: a name listed for a platform is in its source; None means the
     platform does not have it, and it is not in its source. A change of either needs a change here.
  3. The HarmonyOS API map does not say "emulator check pending" for a name without which a `PlusSymmetry` device case fails.
[CN] React Native、Flutter 与小程序的名称。1. 源码中每个带引号的配置键 "CYL..." 都是 iOS 与 Android 库会读取的键。
  2. FEATURES 是加号按钮、卡片与「更多」面板的 API 对照表：列出的名称在该平台源码中存在；None 表示该平台没有，源码中也不出现。
  3. 缺少某名称会让 `PlusSymmetry` 设备用例失败时，鸿蒙 API 对照表对它不再写「模拟器验证待做」。"""
import glob
import json
import os
import re
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

WRAPPERS = {
    "react-native": ["CrossPlatform/react-native-cyltabbar/src/*.ts*"],
    "flutter": ["CrossPlatform/flutter_cyltabbar/lib/**/*.dart"],
    "miniprogram": ["CrossPlatform/wechat-miniprogram-cyltabbar/src/**/*.js"],
}
NATIVE = {
    "iOS": ["CYLTabBarController/**/*.swift", "CYLTabBarController/**/*.h", "CYLTabBarController/**/*.m"],
    "Android": ["Example-Android/%s/src/main/**/*.%s" % (module, kind)
                for module in ("cyltabbar", "cylutils", "cylbadge", "cylanimateditem") for kind in ("kt", "java")],
}
PLATFORMS = ("react-native", "flutter", "miniprogram")
# [EN] Scroll mode keys: iOS has no scroll mode, and Android and the Mini Program gain it in separate pull requests.
# [CN] 滚动模式的键：iOS 没有滚动模式，Android 与小程序在各自的 PR 中加入。
SCROLL_KEYS = {"CYLTabBarControllerScrollMode", "CYLTabBarControllerItemSpaceInScrollMode"}
# name: the text that declares it in React Native, Flutter and the Mini Program
FEATURES = {
    "keepsItemsSymmetric": ("keepsItemsSymmetric?: boolean", "final bool? keepsItemsSymmetric;", "keepsItemsSymmetric"),
    "longPressItems": (None, None, "longPressItems"),
    "moreSheetReorderingEnabled": (None, None, "moreSheetReorderingEnabled: {"),
    "tabOrderStorageKey": (None, None, "tabOrderStorageKey: {"),
    "resetTabOrder": (None, None, "resetTabOrder()"),
    "reorder event": (None, None, "triggerEvent('reorder'"),
    "longpressitem event": (None, None, "triggerEvent('longpressitem'"),
}
HARMONYOS_USED = [
    "+keepsTabBarItemsSymmetric",
    "CYLTabBarController(CYLInteraction) cyl_itemsForLongPressControlBlock",
    "CYLTabBarControllerDelegate -tabBarController:itemsForLongPressControl:",
    "CYLTabBarControllerItemsForLongPressControlBlock",
    "CYLTabCardItem",
    "CYLTabCardItem initWithIdentifier:title:image:action:",
    "CYLTabBarController(CYLMoreSheet) cyl_moreSheetReorderingEnabled",
]


def source(globs):
    paths = sorted({path for pattern in globs for path in glob.glob(pattern, recursive=True) if "__tests__" not in path})
    text = ""
    for path in paths:
        with open(path, encoding="utf-8") as file:
            text += file.read() + "\n"
    return text


def keys(text):
    return set(re.findall(r"""["'](CYL[A-Za-z0-9]+)["']""", text))


failures = []
sources = {platform: source(globs) for platform, globs in WRAPPERS.items()}
for native, globs in NATIVE.items():
    known = keys(source(globs))
    for platform in PLATFORMS:
        failures += ['%s: the key "%s" is read by no %s source' % (platform, key, native) for key in sorted(keys(sources[platform]) - known - SCROLL_KEYS)]
for name, texts in FEATURES.items():
    # [EN] One text per platform; a row of another length is an error. [CN] 每个平台一项；长度不符的行是错误。
    for platform, text in zip(PLATFORMS, texts, strict=True):
        if text is not None and text not in sources[platform]:
            failures.append("%s: %s is listed but `%s` is not in its source" % (platform, name, text))
        if text is None and re.search(r"\b%s\b" % re.escape(name.split()[0]), sources[platform]):
            failures.append("%s: %s is in the source but FEATURES says the platform does not have it" % (platform, name))
with open("scripts/harmonyos-api-map.json", encoding="utf-8") as file:
    harmonyos = json.load(file)


def entry(name, node=harmonyos):
    if not isinstance(node, dict):
        return None
    if name in node:
        return node[name]
    return next((found for found in (entry(name, child) for child in node.values()) if found is not None), None)


for name in HARMONYOS_USED:
    text = entry(name)
    if text is None or "emulator check pending" in str(text):
        failures.append("HarmonyOS API map, %s: %s" % (name, "no entry" if text is None else "still says emulator check pending"))
for failure in failures:
    print(failure)
print("%d name check(s) failed" % len(failures))
sys.exit(1 if failures else 0)
