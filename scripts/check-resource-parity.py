#!/usr/bin/env python3
"""[EN] Resource images are the same on every platform (docs/instructions/resources.md, tag `resources`): each image of the iOS
core bundles is the source of truth, and every listed platform core package ships it byte for byte. An image added to an iOS
core bundle without a row here fails too. Exit code 1 on a difference. Standard library only.
[CN] 全平台资源图保持一致（docs/instructions/resources.md，tag `resources`）：iOS 核心资源包中的每张图片是唯一来源，下列各平台核心包逐字节携带同一文件；
iOS 核心资源包中新增而此处没有登记的图片同样失败。有差异时退出码为 1。仅依赖标准库。"""
import glob
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEM_BUNDLE = 'CYLTabBarController/CYLAnimatedItem/Resources/CYLAnimatedItem.bundle/'
TAB_BUNDLE = 'CYLTabBarController/Resources/CYLTabBarController.bundle/'
ANDROID_ITEM = 'Example-Android/cylanimateditem/src/main/res/'
ANDROID_BAR = 'Example-Android/cyltabbar/src/main/res/'
HARMONY = 'CrossPlatform/harmonyos-cyltabbar/'
HARMONY_BAR = HARMONY + 'cyltabbar/src/main/resources/'
MINI = 'CrossPlatform/wechat-miniprogram-cyltabbar/src/'

# [EN] iOS source -> its copies. React Native and Flutter have none: their Android builds compile the Android resources, their
#      iOS builds use the pods. [CN] iOS 源文件 -> 各平台副本。React Native 与 Flutter 没有副本：其 Android 构建直接使用 Android 资源，iOS 构建使用 pod。
COPIES = {
    ITEM_BUNDLE + 'cyl_animated_item_placeholder@2x.png': [
        ANDROID_ITEM + 'drawable-xhdpi/cyl_animated_item_placeholder_art.png',
    ],
    ITEM_BUNDLE + 'cyl_animated_item_placeholder@3x.png': [
        ANDROID_ITEM + 'drawable-xxhdpi/cyl_animated_item_placeholder_art.png',
        HARMONY + 'cylanimateditem/src/main/resources/base/media/cyl_animated_item_placeholder.png',
        MINI + 'cyl-animated-item/cyl_animated_item_placeholder.png',
    ],
    TAB_BUNDLE + 'cyl_badge_sample_icon@3x.png': [
        ANDROID_BAR + 'drawable-nodpi/cyl_badge_sample_icon.png',
        HARMONY_BAR + 'base/media/cyl_badge_sample_icon.png',
        MINI + 'cyl-tab-bar/cyl_badge_sample_icon.png',
    ],
    TAB_BUNDLE + 'cyl_tab_sample_animated.gif': [
        ANDROID_BAR + 'raw/cyl_tab_sample_animated.gif',
        HARMONY_BAR + 'rawfile/cyl_tab_sample_animated.gif',
        MINI + 'cyl-tab-bar/cyl_tab_sample_animated.gif',
    ],
}
IMAGE_SUFFIXES = ('.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.pdf')


def read(path):
    with open(os.path.join(ROOT, path), 'rb') as source:
        return source.read()


def problems():
    found = []
    for bundle in (ITEM_BUNDLE, TAB_BUNDLE):
        for path in glob.glob(os.path.join(ROOT, bundle, '*')):
            relative = bundle + os.path.basename(path)
            if path.lower().endswith(IMAGE_SUFFIXES) and relative not in COPIES:
                found.append(f'{relative}: no copies listed in scripts/check-resource-parity.py')
    for source, copies in COPIES.items():
        expected = read(source)
        for copy in copies:
            if not os.path.isfile(os.path.join(ROOT, copy)):
                found.append(f'{copy}: missing (copy of {source})')
            elif read(copy) != expected:
                found.append(f'{copy}: differs from {source}')
    return found


def main():
    found = problems()
    for problem in found:
        print('FAIL ', problem)
    if not found:
        print(f'Resource parity OK ({len(COPIES)} iOS images, {sum(map(len, COPIES.values()))} copies)')
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
