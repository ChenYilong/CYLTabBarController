#!/usr/bin/env python3
"""[EN] Diagnoses "Firebase Installations failed to get installation auth token": calls the Firebase Installations API the way the Android SDK does
(create an installation) with the API key, app ID and project of the given package in google-services.json, and prints only the HTTP status and
Google's error status and message (which name the cause: the API is disabled, the key blocks this Android app or this API, the key is invalid).
The key is never printed. Exit code 0 when an installation was created, 1 otherwise. Python 3 standard library only.

    python3 scripts/firebase-installations-check.py Example-Android/example-remoteconfig/google-services.json com.cyl.tabbar.example.remoteconfig

[CN] 诊断 "Firebase Installations failed to get installation auth token"：以 Android SDK 的方式（创建 installation）调用 Firebase Installations API，
使用 google-services.json 中该包名的 API key、应用 ID 与项目，只打印 HTTP 状态以及 Google 的错误状态与信息（它们会指明原因：API 未启用、key 阻止了此
Android 应用或此 API、key 无效）。从不打印 key。创建成功时退出码为 0，否则为 1。仅使用 Python 3 标准库。
"""
import json
import secrets
import sys
import urllib.error
import urllib.request


def main(path, package):
    root = json.load(open(path, encoding='utf-8'))
    project = root['project_info']['project_id']
    client = next(c for c in root['client'] if c['client_info']['android_client_info']['package_name'] == package)
    app_id = client['client_info']['mobilesdk_app_id']
    key = client['api_key'][0]['current_key']
    # [EN] A FID as the SDK makes it: 22 URL-safe base64 characters starting with c, d, e or f. [CN] 与 SDK 相同格式的 FID：22 个 URL 安全 base64 字符，以 c、d、e 或 f 开头。
    fid = 'f' + secrets.token_urlsafe(16)[:21]
    request = urllib.request.Request(
        'https://firebaseinstallations.googleapis.com/v1/projects/%s/installations' % project,
        data=json.dumps({'fid': fid, 'appId': app_id, 'authVersion': 'FIS_v2', 'sdkVersion': 'a:18.0.0'}).encode(),
        headers={'Content-Type': 'application/json', 'x-goog-api-key': key, 'X-Android-Package': package},
        method='POST')
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            print('Firebase Installations: HTTP %d, an installation was created (the API and the key work for %s)' % (response.status, package))
            return 0
    except urllib.error.HTTPError as error:
        body = error.read().decode('utf-8', 'replace')
        try:
            detail = json.loads(body).get('error', {})
            reasons = sorted({d.get('reason') for d in detail.get('details', []) if isinstance(d, dict) and d.get('reason')})
            print('Firebase Installations: HTTP %d %s: %s %s' % (error.code, detail.get('status'), detail.get('message'), reasons or ''))
        except ValueError:
            print('Firebase Installations: HTTP %d: %s' % (error.code, body[:300].replace(key, '<key>')))
    except OSError as error:
        print('Firebase Installations: no answer (%s)' % error)
    return 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1], sys.argv[2]))
