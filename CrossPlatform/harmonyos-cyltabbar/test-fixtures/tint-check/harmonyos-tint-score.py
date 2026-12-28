#!/usr/bin/env python3
# [EN] Scores the six icon rows of the HarmonyOS TintCheck page (test-fixtures/tint-check/TintCheck.ets, a test fixture: prepare-scratch.py adds it to a scratch copy) from one snapshot.
#      Usage: py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/harmonyos-tint-score.py <snapshot.jpeg> <fixture dir>   (needs Pillow)
#      The snapshot is `snapshot_display -f <path>.jpeg` on the emulator (1316x2832 on the Mate 70 Pro). The tab rects are fixed
#      for that device: rows at y 2538..2734, one 219 px wide tab per row (x 0, 219, 439, 658, 877, 1097).
#      Pass rule (five-point read, replaces the two-fraction rule of 2026-12-28, which could not see alpha): for each tab the icon
#      content box is found on the bar background, and the fixture (F1..F6.png, 48 px) is registered to it by content centre and
#      content-box scale. At the five sample points of the 48 px canvas (left (14,24), right (34,24), ring (24,6), outside (6,6),
#      centre (24,24)) the bar pixel is read and compared with the expected pixel: the fixture pixel composited over the bar
#      background with the fixture's own alpha. A row passes when every point differs by at most TOL in every channel.
#      TOL = 32 levels. A 50 % alpha drawn opaque differs by about 128 levels in G and B, so it fails; snapshot JPEG noise and
#      sub-pixel registration stay well under 32 inside the icon. The two-fraction numbers are printed as information only.
#      The HarmonyOS rows are automatic with a named image (original), so this read tests the original path's alpha; the RN
#      template F5 path is not on this page (see the doc).
# [CN] 为 HarmonyOS TintCheck 页面（test-fixtures/tint-check/TintCheck.ets，测试夹具，由 prepare-scratch.py 加入临时副本）的六个图标行评分（一张快照）。
#      用法：py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/harmonyos-tint-score.py <快照.jpeg> <素材目录>（需要 Pillow）。
#      快照由模拟器上的 `snapshot_display -f <路径>.jpeg` 生成（Mate 70 Pro 上为 1316x2832）。标签栏位置按该设备固定：
#      行 y 2538..2734，每个标签宽 219 px，x 为 0、219、439、658、877、1097。
#      通过规则（五点读取，替代 2026-12-28 的两占比规则，后者看不出 alpha）：对每个标签，先在标签栏背景上找图标内容框，
#      再按内容中心与内容框尺度把素材（F1..F6.png，48 px）配准到该框。在 48 px 画布的五个取样点（左 (14,24)、右 (34,24)、
#      环 (24,6)、外 (6,6)、中心 (24,24)）读取标签栏像素，与期望像素比较：期望像素为素材像素按其自身 alpha 叠在标签栏背景上。
#      每行的每个点在每个通道上与期望相差不超过 TOL 即通过。TOL = 32 级：把 50% alpha 画成不透明会使 G、B 相差约 128 级，
#      会判失败；快照 JPEG 噪声与亚像素配准在图标内部远小于 32。两占比数字仅作信息输出。
#      鸿蒙上的六行都是 automatic 加具名图片（原图），因此本读取检验的是原图路径的 alpha；RN 的模板 F5 路径不在此页上（见文档）。
import sys
from PIL import Image, ImageChops

SHOT, FIX_DIR = sys.argv[1], sys.argv[2]
TABS = [('f1', 0, 'selected'), ('f2', 219, 'unselected'), ('f3', 439, 'unselected'), ('f4', 658, 'unselected'),
        ('f5', 877, 'unselected'), ('f6', 1097, 'unselected')]
Y0, Y1, TAB_W = 2538, 2734, 219
MASK_T = 8
POINTS = [('left', 14, 24), ('right', 34, 24), ('ring', 24, 6), ('outside', 6, 6), ('centre', 24, 24)]
TOL = 32


def mask_of(img, bg):
    m = ImageChops.difference(img, Image.new('RGB', img.size, bg)).convert('L').point(lambda v: 255 if v > MASK_T else 0)
    w, h = m.size
    px = m.load()
    for y in range(h):
        if sum(1 for x in range(w) if px[x, y]) > 0.8 * w:
            for x in range(w):
                px[x, y] = 0
    return m


def fractions(img):
    raw = img.tobytes()
    n = len(raw) // 3
    blue = sum(1 for i in range(0, 3 * n, 3) if raw[i + 2] - max(raw[i], raw[i + 1]) > 60)
    red = sum(1 for i in range(0, 3 * n, 3) if raw[i] - max(raw[i + 1], raw[i + 2]) > 60)
    return blue / n, red / n


shot = Image.open(SHOT).convert('RGB')
print(f'screenshot {shot.size}  rule: five points, each channel within {TOL}')
allok = True
for i, (ident, x0, state) in enumerate(TABS):
    tab = shot.crop((x0, Y0, x0 + TAB_W, Y1))
    bg = max(tab.getcolors(1 << 24), key=lambda c: c[0])[1]
    box = mask_of(tab, bg).getbbox()
    scr = tab.crop(box)
    fix = Image.open(f'{FIX_DIR}/F{i + 1}.png').convert('RGBA')
    comp = Image.new('RGB', fix.size, bg)
    comp.paste(fix, (0, 0), fix)
    fb = mask_of(comp, bg).getbbox()
    exp_img = comp.crop(fb).resize(scr.size, Image.BILINEAR)
    # [EN] Registration: content centre and content-box scale (mean of the two axes). [CN] 配准：内容中心与内容框尺度（两轴平均）。
    scale = ((box[2] - box[0]) / (fb[2] - fb[0]) + (box[3] - box[1]) / (fb[3] - fb[1])) / 2.0
    scx, scy = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
    fcx, fcy = (fb[0] + fb[2]) / 2.0, (fb[1] + fb[3]) / 2.0
    row_ok = True
    lines = []
    for name, ox, oy in POINTS:
        fr, fgc, fbc, fa = fix.getpixel((ox, oy))
        a = fa / 255.0
        exp = tuple(round(a * c + (1 - a) * bg[k]) for k, c in enumerate((fr, fgc, fbc)))
        tx = scx + (ox + 0.5 - fcx) * scale
        ty = scy + (oy + 0.5 - fcy) * scale
        read = tab.getpixel((int(tx), int(ty)))
        diff = max(abs(read[k] - exp[k]) for k in range(3))
        row_ok &= diff <= TOL
        lines.append(f'   {name:8s} read {read} expected {exp} max|diff| {diff}')
    allok &= row_ok
    rb, rr = fractions(scr)
    eb, er = fractions(exp_img)
    print(f'{ident} {state:10s} bg={bg} box={box} scale={scale:.3f} '
          f'info: blue={rb:.3f}/{eb:.3f} red={rr:.3f}/{er:.3f} => {"PASS" if row_ok else "FAIL"}')
    for line in lines:
        print(line)
print('ALL PASS' if allok else 'SOME FAIL')
