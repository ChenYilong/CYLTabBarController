#!/usr/bin/env python3
"""Settle time of the Liquid Glass selection indicator, per tap, from an axe recording.
Usage: measure-v4.py VIDEO.mp4 ITEM_CX ITEM_Y ITEM_H   (points; the item selected at the END of the video)
Needs ffmpeg and ffprobe only (no numpy, no PIL). Prints one line per tap: index, settle_ms or unmeasured, tap frame, settle frame (30 fps, from 0).
Tap frame: the marker at (30,80,16,16) pt flips. Indicator: the top edge of the selection capsule, the longest
horizontal run of pixels that differ from the pixel 3 rows above. Icons, titles and the gradient are not on it."""
import os
import subprocess
import sys

SCREEN_W_PT = 402.0  # iPhone 18 Pro: 1206 px at 3x in the device type's profile.plist


# The video is passed as standard input (the seekable fd: protocol), so no command line argument comes from the caller's path.
def video_path(argument):
    """The resolved video path. Only files under the home folder are read."""
    base = os.path.realpath(os.path.expanduser("~"))
    path = os.path.realpath(argument)
    if not path.startswith(base + os.sep):
        sys.exit("unmeasured: the video must be under the home folder")
    return path


def probe(path):
    with open(path, "rb") as video:
        out = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                       "stream=width,height", "-of", "csv=p=0", "-fd", "0", "-i", "fd:"],
                                      stdin=video, text=True)
    width, height = out.strip().split(",")[:2]
    return int(width), int(height)


def frames(path, x, y, w, h):
    crop = f"fps=30,format=gray,crop={int(w)}:{int(h)}:{int(x)}:{int(y)}"
    with open(path, "rb") as video:
        proc = subprocess.Popen(["ffmpeg", "-v", "error", "-fd", "0", "-i", "fd:", "-vf", crop, "-f", "rawvideo", "-"],
                                stdin=video, stdout=subprocess.PIPE)
        while True:
            data = proc.stdout.read(w * h)
            if len(data) < w * h:
                break
            yield data
        proc.wait()


def longest_run(frame, width, row, gap):
    here = frame[row * width:(row + 1) * width]
    above = frame[(row - 3) * width:(row - 2) * width]
    best, start, last = None, None, None
    for x in range(width):
        if abs(here[x] - above[x]) > 12:
            if start is None or x - last > gap:
                start = x
            last = x
            if best is None or last - start > best[1] - best[0]:
                best = (start, last)
    return best


def indicator_row(last, width, band_h, cx, s):
    """Row of the capsule's top edge in the last frame."""
    gap, lo, hi = int(2 * s), 40 * s, 130 * s
    candidates = []
    for row in range(3, band_h):
        run = longest_run(last, width, row, gap)
        if run and lo <= run[1] - run[0] <= hi and abs((run[0] + run[1]) / 2 - cx * s) <= 25 * s:
            candidates.append((run[1] - run[0], row))
    if not candidates:
        sys.exit("unmeasured: indicator edge not found in the last frame; read the video by hand")
    return max(candidates)[1]


def edge_positions(band, width, band_h, row, s):
    """Left and right edge of the indicator in each frame, or None."""
    gap, lo, hi = int(2 * s), 40 * s, 130 * s
    positions = []
    for frame in band:
        runs = [longest_run(frame, width, r, gap) for r in range(max(3, row - 2), min(band_h, row + 3))]
        runs = [r for r in runs if r and lo <= r[1] - r[0] <= hi]
        positions.append(max(runs, key=lambda r: r[1] - r[0]) if runs else None)
    return positions


def settle_frames(window):
    """Frames from the tap to the settled indicator, or None when it cannot be measured."""
    tail = [p for p in window[-5:] if p]
    if len(tail) < 3:
        return None
    final = sorted(tail)[len(tail) // 2]
    moving = [i for i, p in enumerate(window)
              if p is None or abs(p[0] - final[0]) > 2 or abs(p[1] - final[1]) > 2]
    settle = moving[-1] + 1 if moving else 0
    return None if settle > len(window) - 3 else settle


def main():
    path, cx, iy, ih = video_path(sys.argv[1]), float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4])
    width, height = probe(path)
    s = width / SCREEN_W_PT
    print(f"scale {s:.2f} video {width}x{height}")
    marker = [f[len(f) // 2] > 128 for f in frames(path, int(34 * s), int(84 * s), int(8 * s), int(8 * s))]
    taps = [i for i in range(1, len(marker)) if marker[i] != marker[i - 1]]
    top = max(0, int((iy - 30) * s))
    band_h = min(height - top, int((30 + ih / 2) * s))
    band = list(frames(path, 0, top, width, band_h))
    if not band or not taps:
        sys.exit("unmeasured: no frames or no tap marker")
    row = indicator_row(band[-1], width, band_h, cx, s)
    print(f"indicator row {(top + row) / s:.1f}pt")
    positions = edge_positions(band, width, band_h, row, s)
    for n, tap in enumerate(taps):
        end = taps[n + 1] if n + 1 < len(taps) else len(positions)
        settle = settle_frames(positions[tap:end])
        if settle is None:
            print(n, "unmeasured", tap)
        else:
            print(n, f"{settle * 1000 / 30:.0f}", tap, tap + settle)


if __name__ == "__main__":
    main()
