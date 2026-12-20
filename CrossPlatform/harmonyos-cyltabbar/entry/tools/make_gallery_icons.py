# [EN] Draws the ten tab icons `{video,camera,heart,cart,book}_{normal,highlight}.png` of the gallery scene into the folder given as the first argument
#      (the committed copies are in `entry/src/main/resources/base/media/`): 66 x 66 RGBA, drawn at 8 times the size and reduced with `Image.LANCZOS`,
#      stroke #222222, selected icons filled #FFDE44. Pillow only, no downloaded assets.
#      Usage: py -3 CrossPlatform/harmonyos-cyltabbar/entry/tools/make_gallery_icons.py <output folder>
# [CN] 把画廊场景的十个 Tab 图标 `{video,camera,heart,cart,book}_{normal,highlight}.png` 画到第一个参数给出的目录
#      （提交的副本在 `entry/src/main/resources/base/media/`）：66 x 66 RGBA，按 8 倍尺寸绘制后用 `Image.LANCZOS` 缩小，
#      描边 #222222，选中图标填充 #FFDE44。只用 Pillow，没有下载任何素材。
#      用法：py -3 CrossPlatform/harmonyos-cyltabbar/entry/tools/make_gallery_icons.py <输出目录>
import sys
from PIL import Image, ImageDraw
S = 8; N = 66; INK = (34, 34, 34, 255); FILL = (255, 222, 68, 255); W = 4
def scaled(*v): return [x * S for x in v]
def new(): return Image.new('RGBA', (N * S, N * S), (0, 0, 0, 0))
def done(im, path): im.resize((N, N), Image.LANCZOS).save(path, optimize=True)
def rr(d, box, r, sel):
    d.rounded_rectangle(scaled(*box), radius=r * S, outline=INK, width=W * S, fill=FILL if sel else None)
def line(d, pts, w=W): d.line(scaled(*pts), fill=INK, width=w * S, joint='curve')
def dot(d, x, y, r, col=INK): d.ellipse(scaled(x - r, y - r, x + r, y + r), fill=col)
def video(sel):
    im = new(); d = ImageDraw.Draw(im)
    rr(d, (5, 12, 61, 54), 9, sel)
    tri = scaled(27, 24, 27, 42, 43, 33)
    d.polygon(tri, fill=INK) if sel else d.polygon(tri, outline=INK, width=W * S // 2 * 1)
    if not sel: d.line(tri + tri[:2], fill=INK, width=3 * S, joint='curve')
    return im
def camera(sel):
    im = new(); d = ImageDraw.Draw(im)
    d.polygon(scaled(22, 12, 44, 12, 48, 19, 22, 19), fill=INK)  # [EN] viewfinder bump [CN] 取景器凸起
    rr(d, (5, 17, 61, 54), 8, sel)
    d.ellipse(scaled(21, 25, 45, 49), outline=INK, width=W * S, fill=(255, 255, 255, 255) if sel else None)
    return im
def heart(sel):
    im = new(); d = ImageDraw.Draw(im)
    pts = []
    import math
    for i in range(361):
        t = math.radians(i)
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((33 + x * 1.75, 31 - y * 1.75))
    flat = [c * S for p in pts for c in p]
    if sel: d.polygon(flat, fill=FILL)
    d.line(flat + flat[:2], fill=INK, width=W * S, joint='curve')
    return im
def cart(sel):
    im = new(); d = ImageDraw.Draw(im)
    body = scaled(18, 20, 58, 20, 53, 40, 22, 40)
    if sel: d.polygon(body, fill=FILL)
    line(d, (4, 9, 12, 9, 22, 44, 52, 44))
    d.line(body + body[:2], fill=INK, width=W * S, joint='curve')
    dot(d, 25, 54, 4.5); dot(d, 48, 54, 4.5)
    return im
def book(sel):
    im = new(); d = ImageDraw.Draw(im)
    left = scaled(33, 18, 20, 12, 6, 15, 6, 52, 20, 49, 33, 55)
    right = scaled(33, 18, 46, 12, 60, 15, 60, 52, 46, 49, 33, 55)
    if sel: d.polygon(left, fill=FILL); d.polygon(right, fill=FILL)
    for p in (left, right): d.line(p + p[:2], fill=INK, width=W * S, joint='curve')
    return im
if len(sys.argv) != 2:
    sys.stderr.write('[EN] usage: make_gallery_icons.py <output folder> [CN] 用法：make_gallery_icons.py <输出目录>\n')
    sys.exit(2)
out = sys.argv[1]
for name, fn in (('video', video), ('camera', camera), ('heart', heart), ('cart', cart), ('book', book)):
    done(fn(False), f'{out}/{name}_normal.png'); done(fn(True), f'{out}/{name}_highlight.png')
