# [EN] Writes `startIcon.png` of the entry module: the 66 x 66 `AppScope/resources/base/media/app_icon.png` of this repository (the house icon,
#      square, palette PNG with transparency) converted to RGBA and resized to 144 x 144 with Pillow `Image.LANCZOS` (an enlargement, no cropping, no distortion).
#      Pillow only, no other input. Usage: py -3 CrossPlatform/harmonyos-cyltabbar/entry/tools/make_start_icon.py [source.png] [output.png]; the defaults are, under `CrossPlatform/harmonyos-cyltabbar`,
#      `AppScope/resources/base/media/app_icon.png` and `entry/src/shared/resources/base/media/startIcon.png`.
# [CN] 生成 entry 模块的 `startIcon.png`：取本仓库 66 x 66 的 `AppScope/resources/base/media/app_icon.png`（房子图标，正方形，带透明度的调色板 PNG），
#      转为 RGBA 后用 Pillow 的 `Image.LANCZOS` 缩放为 144 x 144（放大，不裁剪、不变形）。只用 Pillow，没有其他输入。
#      用法：py -3 CrossPlatform/harmonyos-cyltabbar/entry/tools/make_start_icon.py [源图.png] [输出.png]；默认路径为 `CrossPlatform/harmonyos-cyltabbar` 下的 `AppScope/resources/base/media/app_icon.png` 与
#      `entry/src/shared/resources/base/media/startIcon.png`。
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
source = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'AppScope/resources/base/media/app_icon.png'
output = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / 'entry/src/shared/resources/base/media/startIcon.png'
image = Image.open(source).convert('RGBA')
assert image.size[0] == image.size[1], f'{source} is not square: {image.size}'
image.resize((144, 144), Image.LANCZOS).save(output, optimize=True)
