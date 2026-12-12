#!/usr/bin/env python3
"""[EN] The libraries never depend on Firebase; only the examples do (docs/Remote-Config-Example.md). Reads the build manifests and the
sources of every library (iOS pod and package, the Android library modules, the Flutter and React Native packages without their examples,
the HarmonyOS library modules, the mini program component) and fails when one names Firebase. Python 3 standard library only; exit code 1
on a finding.
[CN] 库从不依赖 Firebase，只有示例依赖（docs/Remote-Config-Example.md）。读取每个库的构建清单与源码（iOS pod 与 package、Android 库模块、
不含示例的 Flutter 与 React Native 包、HarmonyOS 库模块、小程序组件），任何一处提到 Firebase 时失败。仅使用 Python 3 标准库；有发现时退出码为 1。

    python3 scripts/check-core-without-firebase.py
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# [EN] Folders of library code (their example folders are skipped). [CN] 库代码所在目录（跳过其中的示例目录）。
LIBRARY_FOLDERS = [
    'CYLTabBarController',
    'Example-Android/tabpages', 'Example-Android/cylutils', 'Example-Android/cylbadge', 'Example-Android/cylanimateditem', 'Example-Android/cyltabbar',
    'CrossPlatform/flutter_cyltabbar',
    'CrossPlatform/react-native-cyltabbar',
    'CrossPlatform/harmonyos-cyltabbar/cyltabbar', 'CrossPlatform/harmonyos-cyltabbar/cylbadge', 'CrossPlatform/harmonyos-cyltabbar/cylutils',
    'CrossPlatform/harmonyos-cyltabbar/cylanimateditem',
    'CrossPlatform/wechat-miniprogram-cyltabbar/src',
]
LIBRARY_FILES = ['CYLTabBarController.podspec', 'Package.swift', 'CrossPlatform/wechat-miniprogram-cyltabbar/package.json']
SKIPPED_FOLDERS = {'example', 'build', 'node_modules', '.dart_tool', 'oh_modules', '.gradle', '.cxx', 'test', 'tests', 'src/test', 'src/ohosTest'}
EXTENSIONS = ('.kts', '.gradle', '.kt', '.java', '.swift', '.h', '.m', '.dart', '.yaml', '.json', '.json5', '.ts', '.tsx', '.ets', '.js', '.podspec')
# [EN] A dependency or an import of a Firebase SDK; prose that only names the service (comments, "firebase" as the mapper's identifier) is allowed.
# [CN] 对 Firebase SDK 的依赖或导入；只提到该服务的文字（注释、映射器标识 "firebase"）允许出现。
PATTERN = re.compile(r'com\.google\.firebase|com\.google\.gms|@react-native-firebase|firebase_core|firebase_remote_config|'
                     r'''["']firebase/|from ["']firebase["']|require\(["']firebase|import\s+Firebase\w*|FirebaseRemoteConfig\b|Firebase/''')


def files():
    for name in LIBRARY_FILES:
        path = os.path.join(ROOT, name)
        if os.path.isfile(path):
            yield path
    for folder in LIBRARY_FOLDERS:
        top = os.path.join(ROOT, folder)
        for current, folders, names in os.walk(top):
            folders[:] = [f for f in folders if f not in SKIPPED_FOLDERS and os.path.relpath(os.path.join(current, f), top).replace(os.sep, '/') not in SKIPPED_FOLDERS]
            for name in names:
                if name.endswith(EXTENSIONS):
                    yield os.path.join(current, name)


def main():
    findings = []
    checked = 0
    for path in files():
        checked += 1
        with open(path, encoding='utf-8', errors='replace') as handle:
            for number, line in enumerate(handle, 1):
                stripped = line.strip()
                if stripped.startswith(('//', '*', '/*', '#')):
                    continue
                if PATTERN.search(line):
                    findings.append('%s:%d: %s' % (os.path.relpath(path, ROOT).replace(os.sep, '/'), number, stripped[:160]))
    for finding in findings:
        print(finding)
    print('%d library files checked, %d naming a Firebase SDK' % (checked, len(findings)))
    return 1 if findings else 0


if __name__ == '__main__':
    sys.exit(main())
