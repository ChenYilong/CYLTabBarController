#!/usr/bin/env python3
# [EN] Scores the six icon rows of the HarmonyOS TintCheck page (test-fixtures/tint-check/TintCheck.ets, a test fixture: prepare-scratch.py adds it to a scratch copy) from one snapshot.
#      Usage: py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/harmonyos-tint-score.py <snapshot.jpeg> <fixture dir>   (needs Pillow)
#      The snapshot is `snapshot_display -f <path>.jpeg` on the emulator (1316x2832 on the Mate 70 Pro). The tab rects are fixed
#      for that device: rows at y 2538..2734, one 219 px wide tab per row (x 0, 219, 439, 658, 877, 1097). For each tab the icon box
#      is found on the bar background, the fixture (F1..F6.png) is composited over the same background and cropped to its own box,
#      both are resampled to one size, and the fraction of blue (B - max(R, G) > 60) and red (R - max(G, B) > 60) pixels is compared.
#      Pass when both fractions match the expected ones within 0.03. A tint shows as a large blue or red fraction on an
#      unselected row (blue is the unselected tint) and a red one on the selected row (red). MAE is reported, not a pass rule.
# [CN] 为 HarmonyOS TintCheck 页面（test-fixtures/tint-check/TintCheck.ets，测试夹具，由 prepare-scratch.py 加入临时副本）的六个图标行评分（一张快照）。
#      用法：py -3 CrossPlatform/harmonyos-cyltabbar/test-fixtures/tint-check/harmonyos-tint-score.py <快照.jpeg> <素材目录>（需要 Pillow）。
#      快照由模拟器上的 `snapshot_display -f <路径>.jpeg` 生成（Mate 70 Pro 上为 1316x2832）。标签栏位置按该设备固定：
#      行 y 2538..2734，每个标签宽 219 px，x 为 0、219、439、658、877、1097。对每个标签，先在标签栏背景上找图标框，
#      把素材（F1..F6.png）叠在同一背景上并裁成自己的框，两者缩放到同一尺寸，再比较蓝色（B - max(R, G) > 60）和红色
#      （R - max(G, B) > 60）像素的占比。两个占比都与期望值相差在 0.03 以内即通过。未选中的行带蓝色着色，选中的行带红色着色；
#      着色会使对应颜色的占比明显变大。平均绝对误差（MAE）只报告，不作为通过条件。
import sys
from PIL import Image, ImageChops

SHOT, FIX_DIR = sys.argv[1], sys.argv[2]
TABS = [('f1', 0, 'selected'), ('f2', 219, 'unselected'), ('f3', 439, 'unselected'), ('f4', 658, 'unselected'),
        ('f5', 877, 'unselected'), ('f6', 1097, 'unselected')]
Y0, Y1, TAB_W = 2538, 2734, 219
MASK_T = 8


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
    d = list(img.getdata())
    n = len(d)
    blue = sum(1 for r, g, b in d if b - max(r, g) > 60)
    red = sum(1 for r, g, b in d if r - max(g, b) > 60)
    return blue / n, red / n


shot = Image.open(SHOT).convert('RGB')
print(f'screenshot {shot.size}')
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
    exp = comp.crop(fb).resize(scr.size, Image.BILINEAR)
    rb, rr = fractions(scr)
    eb, er = fractions(exp)
    mae = sum(sum(p) for p in ImageChops.difference(scr, exp).getdata()) / (3.0 * scr.size[0] * scr.size[1])
    ok = abs(rb - eb) <= 0.03 and abs(rr - er) <= 0.03
    allok &= ok
    print(f'{ident} {state:10s} bg={bg} box={box} size={scr.size} read: blue={rb:.3f} red={rr:.3f} | '
          f'expected: blue={eb:.3f} red={er:.3f} | MAE={mae:.1f} {"PASS" if ok else "FAIL"}')
print('ALL PASS' if allok else 'SOME FAIL')
