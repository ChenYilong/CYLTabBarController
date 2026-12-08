#!/usr/bin/env python3
"""[EN] One launch screen for every non-iOS example, as the iOS launch storyboards: the CYLTabBar logo, aspect fit, on white. The source
is the iOS asset itself (Example/Images.xcassets/CYLTabBar.imageset). Writes the copies and the launch resources; `--check` writes
nothing and exits 1 when a file differs or a launcher does not use them.

Platform limits: Android 12 and later show only a centred icon on a colour before the app's window (the logo is drawn inside the system's
circle, then the window background shows it wider); HarmonyOS shows one centred picture on a colour, so it gets the logo on a square canvas; WeChat draws the Mini Program
loading page itself, so the Mini Program has no target here.

[CN] 所有非 iOS 示例使用与 iOS 启动 storyboard 相同的启动页：白底上按比例显示的 CYLTabBar logo。源文件就是 iOS 资源本身。写入图片副本与启动
资源；`--check` 不写入，文件不同或启动页未使用它们时退出码为 1。
平台限制：Android 12 及以上在应用窗口之前只能显示颜色底上的居中图标（logo 放在系统圆形内，随后窗口背景以更大宽度显示）；鸿蒙只显示颜色底上的
一张居中图片，因此使用放在正方形画布上的 logo；小程序加载页由微信绘制，因此没有目标。"""
import argparse
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = 'Example/Images.xcassets/CYLTabBar.imageset/CYLTabBar.png'
# [EN] The iOS storyboard's background. [CN] 与 iOS storyboard 的背景相同。
COLOR = '#FFFFFF'

NATIVE = [f'Example-Android/{name}' for name in ('app', 'example-gif', 'example-pag', 'example-rive')]
REACT_NATIVE = [f'CrossPlatform/react-native-cyltabbar/{name}/android/app' for name in ('example', 'example-pag', 'example-rive')]
FLUTTER = [f'CrossPlatform/cyl_tab_bar_controller/{name}/android/app' for name in ('example', 'example_pag', 'example_rive')]
HARMONY = 'CrossPlatform/harmonyos-cyltabbar/entry/src/main'

HEADER = ('<?xml version="1.0" encoding="utf-8"?>\n<!-- [EN] Written by scripts/sync-launch-screens.py: edit the script, not this file. '
          '[CN] 由 scripts/sync-launch-screens.py 生成：请修改脚本，不要修改本文件。 -->\n')
XMLNS = 'xmlns:android="http://schemas.android.com/apk/res/android"'

# [EN] Centred, not stretched: a 360 x 145 dp box (the logo's shape, 2354 x 945 px), the narrowest common phone width. [CN] 居中、不拉伸：与 logo（2354 x 945 像素）同比例的 360 x 145 dp 区域，即常见手机的最小宽度。
WINDOW = HEADER + f'''<layer-list {XMLNS}>
    <item android:drawable="@color/cyl_launch_background_color" />
    <item android:width="360dp" android:height="145dp" android:gravity="center">
        <bitmap android:gravity="fill" android:src="@drawable/cyl_launch_logo" />
    </item>
</layer-list>
'''
# [EN] Android 12+: the system clips the splash icon to a circle; at 148 dp the logo lost its ends on API 37, so 104 dp. [CN] Android 12+：系统把启动图标裁成圆形；148 dp 时 logo 两端在 API 37 上被裁掉，因此用 104 dp。
ICON = HEADER + f'''<layer-list {XMLNS}>
    <item android:width="240dp" android:height="240dp">
        <shape><solid android:color="@android:color/transparent" /></shape>
    </item>
    <item android:width="104dp" android:height="42dp" android:gravity="center">
        <bitmap android:gravity="fill" android:src="@drawable/cyl_launch_logo" />
    </item>
</layer-list>
'''
COLORS = HEADER + f'<resources>\n    <color name="cyl_launch_background_color">{COLOR}</color>\n</resources>\n'
SPLASH_ITEMS = ('        <item name="android:windowSplashScreenBackground">@color/cyl_launch_background_color</item>\n'
                '        <item name="android:windowSplashScreenAnimatedIcon">@drawable/cyl_launch_splash_icon</item>\n')


def launch_theme(parent, splash):
    return (HEADER + f'<resources>\n    <style name="Theme.CYLLaunch" parent="{parent}">\n'
            '        <item name="android:windowBackground">@drawable/cyl_launch_background</item>\n'
            + (SPLASH_ITEMS if splash else '') + '    </style>\n</resources>\n')


def flutter_styles(parent):
    return (HEADER + f'<resources>\n    <style name="LaunchTheme" parent="{parent}">\n'
            '        <item name="android:windowBackground">@drawable/launch_background</item>\n' + SPLASH_ITEMS + '    </style>\n</resources>\n')


def app_theme(module):
    """[EN] The theme the app returns to once it is created. [CN] 应用创建后切回的主题。"""
    if module in REACT_NATIVE:
        return 'AppTheme'
    return 'Theme.CYLTabBarPages' if module.endswith('/app') else 'Theme.CYLTabBarExample'


# [EN] The side of the HarmonyOS picture in px: 768 of the 1316 px width of the test phone. [CN] 鸿蒙图片边长（像素）：测试机宽 1316 像素中的 768。
HARMONY_SIDE = 768


def square(art):
    """[EN] The logo scaled to HARMONY_SIDE and centred on a transparent square: the HarmonyOS start window draws the picture at its pixel
    size, so the 2354 px logo lost its left and right (seen on the emulator, 2026-11-30). Needs Pillow. [CN] logo 缩放到 HARMONY_SIDE 并居中放在
    透明正方形上：鸿蒙启动窗口按像素尺寸绘制图片，2354 像素宽的 logo 左右被裁掉（2026-11-30 模拟器所见）。需要 Pillow。"""
    from PIL import Image
    logo = Image.open(io.BytesIO(art)).convert('RGBA')
    side = HARMONY_SIDE
    logo = logo.resize((side, round(logo.height * side / logo.width)), Image.LANCZOS)
    canvas = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    canvas.paste(logo, ((side - logo.width) // 2, (side - logo.height) // 2))
    output = io.BytesIO()
    canvas.save(output, 'PNG')
    return output.getvalue()


def same_picture(first, second):
    """[EN] Equal pixels: PNG bytes differ between Pillow versions. [CN] 像素相同：不同 Pillow 版本写出的 PNG 字节不同。"""
    from PIL import Image
    a, b = (Image.open(io.BytesIO(data)).convert('RGBA') for data in (first, second))
    return a.size == b.size and a.tobytes() == b.tobytes()


def targets():
    """[EN] Every generated file: path -> bytes. [CN] 所有生成的文件。"""
    with open(os.path.join(ROOT, ART), 'rb') as source:
        art = source.read()
    files = {}
    for module in NATIVE + REACT_NATIVE + FLUTTER:
        res = f'{module}/src/main/res'
        files[f'{res}/drawable-nodpi/cyl_launch_logo.png'] = art
        files[f'{res}/drawable/cyl_launch_splash_icon.xml'] = ICON.encode()
        files[f'{res}/values/cyl_launch_colors.xml'] = COLORS.encode()
        if module in FLUTTER:
            # [EN] Flutter already switches from LaunchTheme to NormalTheme. [CN] Flutter 本身会从 LaunchTheme 切到 NormalTheme。
            files[f'{res}/drawable/launch_background.xml'] = WINDOW.encode()
            files[f'{res}/drawable-v21/launch_background.xml'] = WINDOW.encode()
            # [EN] "night" outranks the API level when Android picks resources, so both need the splash items. [CN] Android 选取资源时 night 优先于 API 级别，两者都需要启动项。
            files[f'{res}/values-v31/cyl_launch_styles.xml'] = flutter_styles('@android:style/Theme.Light.NoTitleBar').encode()
            files[f'{res}/values-night-v31/cyl_launch_styles.xml'] = flutter_styles('@android:style/Theme.Black.NoTitleBar').encode()
        else:
            files[f'{res}/drawable/cyl_launch_background.xml'] = WINDOW.encode()
            files[f'{res}/values/cyl_launch_themes.xml'] = launch_theme(app_theme(module), False).encode()
            files[f'{res}/values-v31/cyl_launch_themes.xml'] = launch_theme(app_theme(module), True).encode()
    files[f'{HARMONY}/resources/base/media/cyl_launch_logo_square.png'] = square(art)
    return files


def wiring_problems():
    """[EN] The hand-edited places that make the launcher use the generated files. [CN] 让启动页使用生成文件的手工修改处。"""
    problems = []

    def read(path):
        with open(os.path.join(ROOT, path), encoding='utf-8') as source:
            return source.read()

    def source_of_main_activity(module):
        for folder, _, names in os.walk(os.path.join(ROOT, module, 'src', 'main')):
            for name in names:
                if name == 'MainActivity.kt':
                    return read(os.path.relpath(os.path.join(folder, name), ROOT))
        return ''

    for module in NATIVE + REACT_NATIVE:
        if 'android:theme="@style/Theme.CYLLaunch"' not in read(f'{module}/src/main/AndroidManifest.xml'):
            problems.append(f'{module}: the launcher activity does not use Theme.CYLLaunch')
        resource = 'R.style.' + app_theme(module).replace('.', '_')
        if f'setTheme({resource})' not in source_of_main_activity(module):
            problems.append(f'{module}: MainActivity does not call setTheme({resource})')
    for module in FLUTTER:
        if '@style/LaunchTheme' not in read(f'{module}/src/main/AndroidManifest.xml'):
            problems.append(f'{module}: the launcher activity does not use LaunchTheme')
    if '"startWindowIcon": "$media:cyl_launch_logo_square"' not in read(f'{HARMONY}/module.json5'):
        problems.append('HarmonyOS: startWindowIcon is not the launch logo')
    for mode in ('base', 'dark'):
        colors = read(f'{HARMONY}/resources/{mode}/element/color.json')
        after = colors.split('"start_window_background"', 1)[-1][:60]
        if COLOR not in after:
            problems.append(f'HarmonyOS {mode}: start_window_background is not {COLOR}')
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Write nothing; exit 1 on a difference.')
    args = parser.parse_args()
    different = []
    for path, content in targets().items():
        full = os.path.join(ROOT, path)
        current = None
        if os.path.exists(full):
            with open(full, 'rb') as existing:
                current = existing.read()
        # [EN] Git may check the XML out with CRLF. [CN] Git 检出的 XML 可能为 CRLF。
        if current is not None and path.endswith('.xml'):
            current = current.replace(b'\r\n', b'\n')
        if current == content or (current is not None and path.endswith('_square.png') and same_picture(current, content)):
            continue
        different.append(path)
        if not args.check:
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, 'wb') as output:
                output.write(content)
    problems = wiring_problems()
    if args.check:
        for path in different:
            print(f'FAIL  differs or missing: {path}')
    else:
        print(f'wrote {len(different)} file(s)')
    for problem in problems:
        print(f'FAIL  {problem}')
    if (args.check and different) or problems:
        return 1
    print('Launch screens OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
