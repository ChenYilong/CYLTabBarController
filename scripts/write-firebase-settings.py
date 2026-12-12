#!/usr/bin/env python3
"""[EN] Writes the Firebase settings files of the examples from environment variables named like the GitHub secrets (docs/Remote-Config-Example.md,
"GitHub secrets"), checks them, and never prints a key. The files are in .gitignore; the libraries never read them (Firebase is in the examples only).

    CYL_GOOGLE_SERVICES_JSON_BASE64        google-services.json (base64) -> the Android demo, the Flutter example, the React Native example
    CYL_FIREBASE_WEB_CONFIG_JSON_BASE64    the Web app's firebaseConfig as JSON (base64) -> HarmonyOS rawfile, mini program utils
    CYL_FIREBASE_WEB_REFERER               optional, plain text: the site the Web API key is restricted to, sent as Referer
    CYL_GOOGLE_SERVICE_INFO_PLIST_FLUTTER_BASE64   GoogleService-Info.plist of the iOS app com.cyl.tabbar.flutterCyltabbarExample -> Flutter ios/Runner
    CYL_GOOGLE_SERVICE_INFO_PLIST_RN_BASE64        GoogleService-Info.plist of the iOS app cyltabbar.example -> React Native ios/CyltabbarExample
    CYL_GOOGLE_SERVICE_INFO_PLIST_SWIFT_BASE64     optional: GoogleService-Info.plist of the iOS app WeMadeCode.CYLTabBarController-Swift -> Example-Swift
    (Without it the native iOS demo builds FirebaseOptions from the CYL_FIREBASE_* variables, Mac session.)

A variable that is not set is skipped. Arguments name the examples a CI job needs (android, flutter, react-native, swift, web; default: all): a set
variable that lacks what one of them needs (e.g. its Android package) fails with exit code 1; for the other examples it is only a warning.
Python 3 standard library only. Locally: export the variables (or put the plain files in place by hand), then `python3 scripts/write-firebase-settings.py`.

[CN] 由与 GitHub secrets 同名的环境变量（docs/Remote-Config-Example.md，“GitHub secrets”）写出示例的 Firebase 设置文件，检查其内容，且从不打印密钥。
这些文件都在 .gitignore 中；库从不读取它们（Firebase 只在示例中）。变量未设置时跳过。参数指定 CI 任务需要的示例（android、flutter、react-native、swift、web；默认全部）：已设置的变量缺少其中某个示例所需内容（如其 Android 包名）时退出码为 1；其他示例只给出警告。仅使用 Python 3 标准库。
本机：导出这些变量（或手动放好明文文件），再运行 `python3 scripts/write-firebase-settings.py`。
"""
import base64
import binascii
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# [EN] Where google-services.json goes, and the Android package each place needs in it. [CN] google-services.json 的位置，以及每处需要的 Android 包名。
GOOGLE_SERVICES = [
    ('android', 'Example-Android/example-remoteconfig/google-services.json', 'com.cyl.tabbar.example.remoteconfig'),
    ('flutter', 'CrossPlatform/flutter_cyltabbar/example/android/app/google-services.json', 'com.cyl.tabbar.flutter_cyltabbar_example'),
    ('react-native', 'CrossPlatform/react-native-cyltabbar/example/android/app/google-services.json', 'cyltabbar.example'),
]
EXAMPLES = ('android', 'flutter', 'react-native', 'swift', 'web')
# [EN] Where each iOS GoogleService-Info.plist goes, and the bundle ID it must name. [CN] 每个 iOS GoogleService-Info.plist 的位置，以及其中必须写明的 bundle ID。
GOOGLE_SERVICE_INFO = [
    ('flutter', 'CYL_GOOGLE_SERVICE_INFO_PLIST_FLUTTER_BASE64', 'CrossPlatform/flutter_cyltabbar/example/ios/Runner/GoogleService-Info.plist', 'com.cyl.tabbar.flutterCyltabbarExample'),
    ('react-native', 'CYL_GOOGLE_SERVICE_INFO_PLIST_RN_BASE64', 'CrossPlatform/react-native-cyltabbar/example/ios/CyltabbarExample/GoogleService-Info.plist', 'cyltabbar.example'),
    ('swift', 'CYL_GOOGLE_SERVICE_INFO_PLIST_SWIFT_BASE64', 'Example-Swift/GoogleService-Info.plist', 'WeMadeCode.CYLTabBarController-Swift'),
]
WEB_JSON = 'CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/RemoteConfigDemo/cyl_firebase_web_config.json'
WEB_JS = 'CrossPlatform/wechat-miniprogram-cyltabbar/example/miniprogram/utils/cyl_firebase_web_config.js'


def decoded(name):
    """[EN] The bytes of a base64 variable, None when it is not set. [CN] base64 变量的字节；未设置时为 None。"""
    text = os.environ.get(name, '').strip()
    if not text:
        print('%s: not set, skipped' % name)
        return None
    try:
        return base64.b64decode(''.join(text.split()), validate=True)
    except ValueError as error:  # [EN] binascii.Error is a ValueError [CN] binascii.Error 是 ValueError
        raise ValueError('%s is not base64 (%s). Make it with: base64 -w0 <file>' % (name, error))


def write(relative, data):
    path = os.path.join(ROOT, relative)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as handle:
        handle.write(data)
    print('  wrote %s' % relative)


def google_services(required):
    data = decoded('CYL_GOOGLE_SERVICES_JSON_BASE64')
    if data is None:
        return
    try:
        root = json.loads(data.decode('utf-8'))
    except ValueError as error:  # [EN] UnicodeDecodeError is a ValueError [CN] UnicodeDecodeError 是 ValueError
        raise ValueError('CYL_GOOGLE_SERVICES_JSON_BASE64 is not a JSON file (%s)' % error)
    packages = {client.get('client_info', {}).get('android_client_info', {}).get('package_name') for client in root.get('client', []) if isinstance(client, dict)}
    print('CYL_GOOGLE_SERVICES_JSON_BASE64: project %s, Android apps %s' % (root.get('project_info', {}).get('project_id'), sorted(p for p in packages if p)))
    missing = []
    for example, relative, package in GOOGLE_SERVICES:
        if package in packages:
            write(relative, data)
        elif example in required:
            missing.append(package)
        else:
            print('  warning: no Android app %s: the %s example keeps its fake server' % (package, example))
    if missing:
        raise ValueError('google-services.json has no Android app %s: register it in the Firebase console, download the file again, update the secret' % ', '.join(missing))


def web_config(required):
    data = decoded('CYL_FIREBASE_WEB_CONFIG_JSON_BASE64')
    if data is None:
        return
    try:
        config = json.loads(data.decode('utf-8'))
    except ValueError as error:  # [EN] UnicodeDecodeError is a ValueError [CN] UnicodeDecodeError 是 ValueError
        raise ValueError('CYL_FIREBASE_WEB_CONFIG_JSON_BASE64 is not JSON (%s). The console shows a JavaScript object: quote every key, then base64 it' % error)
    if not isinstance(config, dict) or not all(isinstance(config.get(key), str) and config[key].strip() for key in ('projectId', 'apiKey', 'appId')):
        raise ValueError('CYL_FIREBASE_WEB_CONFIG_JSON_BASE64 needs projectId, apiKey and appId')
    if ':web:' not in config['appId']:
        raise ValueError('CYL_FIREBASE_WEB_CONFIG_JSON_BASE64: appId %s is not a Web app (1:<number>:web:<hex>)' % config['appId'])
    referer = os.environ.get('CYL_FIREBASE_WEB_REFERER', '').strip()
    # [EN] Only what the demos read. [CN] 只保留演示读取的内容。
    settings = {'projectId': config['projectId'].strip(), 'apiKey': config['apiKey'].strip(), 'appId': config['appId'].strip()}
    if referer:
        settings['referer'] = referer
    print('CYL_FIREBASE_WEB_CONFIG_JSON_BASE64: project %s, app %s, referer %s' % (settings['projectId'], settings['appId'], referer or 'none'))
    text = json.dumps(settings, indent=2) + '\n'
    write(WEB_JSON, text.encode('utf-8'))
    write(WEB_JS, ('// Written by scripts/write-firebase-settings.py; never committed (.gitignore).\nmodule.exports = ' + text).encode('utf-8'))


def write_service_info(name, relative, bundle):
    """[EN] Checks and writes one GoogleService-Info.plist; ValueError when it is not valid. [CN] 检查并写出一个 GoogleService-Info.plist；无效时抛出 ValueError。"""
    import plistlib
    data = decoded(name)
    if data is None:
        return
    try:
        info = plistlib.loads(data)
    except Exception as error:
        raise ValueError('%s is not a property list (%s)' % (name, error))
    if not isinstance(info, dict) or not all(isinstance(info.get(key), str) and info[key] for key in ('GOOGLE_APP_ID', 'API_KEY', 'PROJECT_ID', 'BUNDLE_ID')):
        raise ValueError('%s needs GOOGLE_APP_ID, API_KEY, PROJECT_ID and BUNDLE_ID' % name)
    if info['BUNDLE_ID'] != bundle:
        raise ValueError('%s is for the bundle ID %s, not %s: register an iOS app with %s and download its file' % (name, info['BUNDLE_ID'], bundle, bundle))
    print('%s: project %s, bundle %s' % (name, info['PROJECT_ID'], info['BUNDLE_ID']))
    write(relative, data)


def google_service_info(required):
    errors = []
    for example, name, relative, bundle in GOOGLE_SERVICE_INFO:
        try:
            write_service_info(name, relative, bundle)
        except ValueError as error:
            if example in required:
                errors.append(str(error))
            else:
                print('  warning: %s: the %s example keeps its fake server on iOS' % (error, example))
    if errors:
        raise ValueError('; '.join(errors))


def main():
    errors = []
    required = set(sys.argv[1:]) or set(EXAMPLES)
    unknown = required - set(EXAMPLES)
    if unknown:
        print('error: unknown example %s (one of %s)' % (', '.join(sorted(unknown)), ', '.join(EXAMPLES)))
        return 1
    for step in (google_services, web_config, google_service_info):
        try:
            step(required)
        except ValueError as error:
            errors.append(str(error))
            print('error: %s' % error)
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
