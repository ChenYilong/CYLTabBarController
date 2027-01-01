#!/usr/bin/env python3
# [EN] Copies the HarmonyOS app to a scratch folder and adds the TintCheck page for one run. The shipped entry tree never holds
#      the page: this script changes only the copy, as the Mini Program runner registers its routes at run time.
#      Run: py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/prepare-scratch.py
#      It copies the app folders the way scripts/harmonyos-build.sh does (AppScope, entry, hvigor and the cyl* modules, plus the
#      top-level json5 files and hvigorfile.ts), skipping oh_modules, build, .preview and macOS "._" files. Then it adds this
#      folder's TintCheck.ets and F1.png to F6.png to the copy's entry, adds the tint-check branch to the copy's Index.ets, and
#      adds pages/TintCheck to the copy's main_pages.json. Each edit must match exactly once, or the script stops.
#      The source is the app folder that holds this script; the copy is cyl-tint-scratch in the temporary directory (set TMPDIR, an
#      existing folder, to choose it). The path of the copy is the only line written to stdout.
# [CN] 把 HarmonyOS 应用复制到临时目录，并为一次运行加入 TintCheck 页面。发布的 entry 目录从不含该页面：本脚本只改副本，
#      与小程序运行器在运行时注册路由的做法一致。
#      用法：py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/prepare-scratch.py
#      复制方式与 scripts/harmonyos-build.sh 相同（AppScope、entry、hvigor 与 cyl* 模块，以及顶层 json5 文件和 hvigorfile.ts），
#      跳过 oh_modules、build、.preview 与 macOS 的 "._" 文件。然后把本目录的 TintCheck.ets 与 F1.png 至 F6.png 加入副本的 entry，
#      在副本的 Index.ets 中加入 tint-check 分支，并在副本的 main_pages.json 中加入 pages/TintCheck。每处修改必须恰好匹配一次，否则停止。
#      来源是本脚本所在的应用目录；副本是系统临时目录下的 cyl-tint-scratch（用 TMPDIR 指定一个已存在的目录）。stdout 只输出副本路径。
import json
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))

SRC = os.path.dirname(os.path.dirname(HERE))
DST = os.path.join(tempfile.gettempdir(), 'cyl-tint-scratch')
SKIP = {'oh_modules', 'build', '.preview'}

ROUTE = (
    "    if (screen === 'tint-check') {\n"
    "      // [EN] Scratch-copy route for the icon tint check (test-fixtures/tint-check); not in the shipped app.\n"
    "      // [CN] 临时副本中的图标着色检查路由（test-fixtures/tint-check）；不在发布的应用中。\n"
    "      this.getUIContext().getRouter().pushUrl({ url: 'pages/TintCheck' });\n"
    "      return;\n"
    "    }\n"
)
ANCHOR = "    if (screen !== '') {\n"


def copy_tree(src, dst):
    for root, dirs, files in os.walk(src):
        dirs[:] = [d for d in dirs if d not in SKIP]
        rel = os.path.relpath(root, src)
        for name in files:
            if name.startswith('._'):
                continue
            target = os.path.join(dst, rel, name)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copy2(os.path.join(root, name), target)


modules = ['AppScope', 'entry', 'hvigor'] + sorted(
    n for n in os.listdir(SRC) if n.startswith('cyl') and os.path.isdir(os.path.join(SRC, n)))
os.makedirs(DST, exist_ok=True)
for name in modules:
    if not os.path.isdir(os.path.join(SRC, name)):
        continue
    stale = os.path.join(DST, name, 'src')
    if os.path.isdir(stale):
        shutil.rmtree(stale)
    copy_tree(os.path.join(SRC, name), os.path.join(DST, name))
for name in os.listdir(SRC):
    if name.endswith('.json5') or name == 'hvigorfile.ts':
        shutil.copy2(os.path.join(SRC, name), os.path.join(DST, name))

# [EN] The route, in the copy's Index.ets, before the generic launch-row branch. [CN] 路由加在副本 Index.ets 的通用启动行分支之前。
index_path = os.path.join(DST, 'entry/src/main/ets/pages/Index.ets')
with open(index_path, encoding='utf-8', newline='') as fh:
    text = fh.read()
nl = '\r\n' if '\r\n' in text else '\n'
anchor = ANCHOR.replace('\n', nl)
if text.count(anchor) != 1:
    sys.exit(f'Index.ets anchor found {text.count(anchor)} times, expected 1')
text = text.replace(anchor, ROUTE.replace('\n', nl) + anchor)
with open(index_path, 'w', encoding='utf-8', newline='') as fh:
    fh.write(text)

# [EN] The page is listed in the copy's main_pages.json. [CN] 页面登记在副本的 main_pages.json 中。
pages_path = os.path.join(DST, 'entry/src/main/resources/base/profile/main_pages.json')
with open(pages_path, encoding='utf-8') as fh:
    pages = json.load(fh)
if 'pages/TintCheck' in pages['src']:
    sys.exit('main_pages.json already lists pages/TintCheck')
pages['src'].append('pages/TintCheck')
with open(pages_path, 'w', encoding='utf-8', newline='\n') as fh:
    json.dump(pages, fh, indent=2, ensure_ascii=False)
    fh.write('\n')

shutil.copy2(os.path.join(HERE, 'TintCheck.ets'), os.path.join(DST, 'entry/src/main/ets/pages/TintCheck.ets'))
os.makedirs(os.path.join(DST, 'entry/src/main/resources/rawfile/tint-check'), exist_ok=True)
for i in range(1, 7):
    shutil.copy2(os.path.join(HERE, f'F{i}.png'),
                 os.path.join(DST, f'entry/src/main/resources/rawfile/tint-check/F{i}.png'))
print(f'prepared {DST} from {SRC}', file=sys.stderr)
sys.stdout.write(DST.replace(os.sep, '/'))
