# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Makes what the Glass look needs. Run: python3 tools/make_glass.py, or with a picture of your own behind it  (needs pillow, numpy, scipy, playwright for the app marks)

The game can't read a picture's pixels or bend light, so it is worked out here, once for each wallpaper:
- Media/glass/<wallpaper>: the wallpaper as it looks through the glass, out of focus and covered just enough to read on
- Media/glass/page_<wallpaper>: the same, much softer, behind the pages of apps
- Media/glass/card, box, pill, well and so on: the light and the dark on the edges, laid over that. They fit any colour.
- WallLooks.lua: the colours that go with each wallpaper
- Media/wall/brass, slate, sand: three wallpapers made for it. chrome, bloom, midnight and print are made by tools/make_walls.py."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); OUT = os.path.join(ROOT, "Media")
W, H = 512, 1024 # a wallpaper's file; it stands for 360 x 760

def hexc(h): return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], float) / 255
def ss(a, b, x): t = np.clip((x - a) / (b - a + 1e-9), 0, 1); return t * t * (3 - 2 * t)
def bump(t, at, w): return np.exp(-((t - at) / w) ** 2)
def blur(a, s): return np.stack([gaussian_filter(a[..., i], (s * H / 760, s * W / 360), mode="nearest") for i in range(3)], -1)
def save(a, name, alpha=None):
    os.makedirs(os.path.dirname(f"{OUT}/{name}"), exist_ok=True); a = (np.clip(a, 0, 1) * 255).round().astype(np.uint8)
    if alpha is not None: a = np.dstack([a, (np.clip(alpha, 0, 1) * 255).round().astype(np.uint8)])
    Image.fromarray(a, "RGB" if alpha is None else "RGBA").save(f"{OUT}/{name}.tga")

# ---------------------------------------------------------------- wallpapers: folds of cloth, far out of focus
def folds(stops, seed, angle):
    k = 4; w, h = 270, 570; r = np.random.default_rng(seed); y, x = np.mgrid[0:h, 0:w].astype(float) / h
    n = lambda s: (lambda z: (z - z.mean()) / z.std())(gaussian_filter(r.standard_normal((h, w)), s * h, mode="reflect"))
    f = x * np.cos(angle) + y * np.sin(angle) + .085 * n(.13) + .03 * n(.06)
    v = np.clip((.5 + .5 * np.sin(f * 7.4 + 1.2 * np.sin(f * 3.1 + seed))) * .82 + .09 + .09 * n(.16), 0, 1)
    c = np.array([hexc(q) for _, q in stops]); a = np.stack([gaussian_filter(np.interp(v, [p for p, _ in stops], c[:, i]), .012 * h, mode="nearest") for i in range(3)], -1)
    yy, xx = np.mgrid[0:H, 0:W]; a = np.stack([map_coordinates(a[..., i], [yy * h / H, xx * w / W], order=1, mode="nearest") for i in range(3)], -1)
    return np.clip(a + r.normal(0, .006, a.shape[:2])[..., None], 0, 1)
NEW = {} if len(sys.argv) > 1 else {"brass": folds([(0, "#17141C"), (.35, "#2B262B"), (.62, "#4D3E38"), (.85, "#7E6345"), (1, "#A18458")], 5, -.75), "slate": folds([(0, "#333B4B"), (.35, "#475165"), (.65, "#65718A"), (1, "#8490A6")], 3, -.5),
       "sand": folds([(0, "#A89A92"), (.3, "#C4B8B0"), (.6, "#D9D3CD"), (.82, "#E6D9C3"), (1, "#D39C70")], 8, -.9)}
# for these the colours were chosen by eye
CHOSEN = {"chrome": dict(ink="#F7F5FF", acc="#C7B5FF", on="#17122B", hi="#DDD2FF", cover="#0D0B18"), "bloom": dict(ink="#FAF6FB", acc="#F39BEA", on="#2A0D28", hi="#F9BDF3", cover="#0C0A0D"),
          "midnight": dict(ink="#F4F6FF", acc="#FF9C33", on="#231203", hi="#FFBE78", cover="#050A20"), "print": dict(ink="#1A1214", acc="#D81414", on="#FFFFFF", hi="#A80B0B", cover="#F4F2F1"),
          "brass": dict(ink="#FAF5EC", acc="#D8AE6C", on="#231A10", hi="#F0CD92", cover="#0A0710"), "slate": dict(ink="#FFFFFF", acc="#2F6BA3", on="#FFFFFF", hi="#C4E0FF", cover="#121826"),
          "sand": dict(ink="#2A1F1B", acc="#9C4A26", on="#FFFFFF", hi="#7E3717", cover="#F8F4EF")}

# ---------------------------------------------------------------- colours from a picture (in OKLab, where equal steps look equal)
M1 = np.array([[.4122214708, .5363325363, .0514459929], [.2119034982, .6806995451, .1073969566], [.0883024619, .2817188376, .6299787005]])
M2 = np.array([[.2104542553, .7936177850, -.0040720468], [1.9779984951, -2.4285922050, .4505937099], [.0259040371, .7827717662, -.8086757660]])
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); gam = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - .055)
lab = lambda c: np.cbrt(lin(c) @ M1.T) @ M2.T
def rgb(L, C, h):
    while True: # as much colour as a screen can show
        v = gam((np.array([L, C * np.cos(h), C * np.sin(h)]) @ np.linalg.inv(M2).T) ** 3 @ np.linalg.inv(M1).T)
        if v.min() > -.002 and v.max() < 1.002 or C < .002: return np.clip(v, 0, 1)
        C *= .95
lum = lambda c: lin(np.asarray(c, float)) @ np.array([.2126, .7152, .0722])
con = lambda a, b: (np.maximum(a, b) + .05) / (np.minimum(a, b) + .05)
def need(px, cover, ink, goal): # how much cover it takes until 98 of 100 points behind the words are readable on
    for a in np.arange(0, .92, .02):
        if np.percentile(con(lum(px * (1 - a) + cover * a), lum(ink)), 2) >= goal: return float(a)
    return .92
def colours(img):
    s = blur(img, 8)[::8, ::8].reshape(-1, 3); q = lab(s); L, C, h = q[:, 0], np.hypot(q[:, 1], q[:, 2]), np.arctan2(q[:, 2], q[:, 1]); light = np.median(L) > .68
    # the main colour is the hue that catches the eye, not the one that covers most
    n, bins = np.histogram(h, np.linspace(-np.pi, np.pi, 73), weights=C ** 2.3 * L); n = np.convolve(np.r_[n[-3:], n, n[:3]], [.1, .2, .4, .6, .4, .2, .1], "same")[3:-3]; hue = (bins[n.argmax()] + bins[n.argmax() + 1]) / 2
    chroma = float(np.percentile(C[np.abs(np.angle(np.exp(1j * (h - hue)))) < .45], 85)); grey = chroma < .022; base = float(np.average(h, weights=C + 1e-4)); tone = min(float(C.mean()), .03)
    ink = rgb(.24, min(tone, .025), base) if light else rgb(.97, min(tone, .012), base); cover = rgb(.95, min(tone, .012), base) if light else rgb(.16, tone, base)
    c = 0 if grey else np.clip(chroma * 1.15, .07, .13); pale, deep, pg = rgb(.78, c, hue), rgb(.50, c, hue), float(np.median(lum(s)))
    acc = ink if grey else (deep if con(lum(deep), pg) > 1.35 else rgb(.42, c, hue)) if light else (pale if con(lum(pale), pg) > 1.9 or con(lum(pale), pg) > con(lum(deep), pg) else deep)
    on = np.ones(3) if con(1, lum(acc)) >= 4.5 else rgb(.2, min(c, .03), hue)
    if con(lum(on), lum(acc)) < 4.5: acc, on = rgb(.50, c, hue), np.ones(3)
    a = max(need(s, cover, ink, 4.6), .1); behind = s * (1 - a) + cover * a
    for l in np.arange(.48, .2, -.01) if light else np.arange(.80, .99, .01):
        hi = rgb(l, c, hue)
        if np.percentile(con(lum(behind), lum(hi)), 4) >= 4.5: break
    return dict(ink=ink, acc=acc, on=on, hi=hi, cover=cover)
def look(name, img):
    o = {k: hexc(v) for k, v in CHOSEN[name].items()} if name in CHOSEN else colours(img); soft = blur(img, 6)
    k = max(need(soft[::6, ::6].reshape(-1, 3), o["cover"], o["ink"], 4.6), .10)
    yy, xx = np.mgrid[0:H // 2, 0:W // 2] * 2 + .5; seen = np.stack([map_coordinates(soft[..., i], [yy, xx], order=1, mode="nearest") for i in range(3)], -1) * (1 - k) + o["cover"] * k
    save(seen + np.random.default_rng(1).uniform(-.5, .5, seen.shape) / 255, "glass/" + name)
    # words that stand on the bare picture: the date may need the other ink; the names of the apps get a shade behind them
    top, mid = (img[int(a * H):int(b * H), int(c * W):int(d * W)][::4, ::4].reshape(-1, 3) for a, b, c, d in ((.015, .17, .04, .96), (.40, .92, .04, .96)))
    k0 = need(top, o["cover"], o["ink"], 4.5); other = hexc("#1B1D22") if lum(o["ink"]) > .5 else hexc("#FBFBFC"); k1 = need(top, 1 - other, other, 4.5)
    far = blur(img, 18); kp = max(need(far[::6, ::6].reshape(-1, 3), o["cover"], o["ink"], 5.6), .06); page = far[4::8, 4::8] * (1 - kp) + o["cover"] * kp
    save(page + np.random.default_rng(2).uniform(-.5, .5, page.shape) / 255, "glass/page_" + name); o["back"] = page.mean((0, 1))
    o["head"] = other if k1 < k0 - .12 else o["ink"]; o["shade"] = need(mid, o["cover"], o["ink"], 3.2)
    # the main colour for print on a page: as much of it as can still be read there, and seen on the home screen's glass
    o["mark"] = o["hi"]
    if name not in CHOSEN and lum(o["ink"]) > .5:
        L, a_, b_ = lab(o["acc"]); C, h = np.hypot(a_, b_), np.arctan2(b_, a_)
        for l in np.arange(max(L, .74), .99, .01):
            o["mark"] = rgb(l, max(C, .1) if C > .03 else C, h)
            if np.percentile(con(lum(page.reshape(-1, 3)), lum(o["mark"])), 3) >= 4.5 and np.percentile(con(lum(seen[::8, ::8].reshape(-1, 3)), lum(o["mark"])), 10) >= 3: break
    print(f"{name:9} cover {k:.2f}  names {o['shade']:.2f}  date {min(k0, k1):.2f}"); return o

# ---------------------------------------------------------------- edges: two lamps, a large one up on the left and its light coming through at the lower right
def rim(w, h, r, bevel, power, gloss, q=8, sunk=False):
    Y, X = np.mgrid[0:h * q, 0:w * q]; X = (X + .5) / q - w / 2; Y = (Y + .5) / q - h / 2; qx, qy = np.abs(X) - (w / 2 - r), np.abs(Y) - (h / 2 - r); ox, oy = np.maximum(qx, 0), np.maximum(qy, 0); o = np.hypot(ox, oy)
    d = o + np.minimum(np.maximum(qx, qy), 0) - r; side = qx > qy; gx = np.where(o > 1e-6, ox / np.maximum(o, 1e-6), side * 1.) * np.sign(X); gy = np.where(o > 1e-6, oy / np.maximum(o, 1e-6), (~side) * 1.) * np.sign(Y); t = -d; ux, uy = X / (w / 2), Y / (h / 2)
    a1 = np.clip(-.62 * gx - .78 * gy, 0, 1) ** 2.4 * np.clip(.62 - .5 * ux - .12 * uy, 0, 1) ** 1.3; a2 = np.clip(.55 * gx + .84 * gy, 0, 1) ** 3 * np.clip(.58 + .5 * ux + .1 * uy, 0, 1) ** 1.5
    # light, dark, light, each about a pixel; a little wider than on paper, since the phone is drawn small
    dark = np.clip((bump(t, 1.65, .75) * (.07 + .38 * np.clip(a1 + a2, 0, 1)) + bump(t, 3.2, 1.7) * (.03 + .10 * a2)) * power, 0, .8)
    line = bump(t, .55, .52) * (.05 + 1.0 * a1 + .85 * a2) + bump(t, 2.8, .62) * (.60 * a2 + .12 * a1)
    light = np.clip(line * power + ss(bevel * 1.15, 1.8, t) * ss(1.2, 2.6, t) * a2 * .27 * gloss + ss(1.8, 3, t) * ss(bevel, 2.6, t) * a1 * .17 * gloss + (np.clip(-uy * .5 - ux * .22, 0, 1) * .07 + np.clip(uy - .2, 0, 1) * .035) * gloss, 0, 1)
    if sunk: # a groove: the shade falls from its upper edge, the light catches its lower one
        up = np.clip(-gy * .8 - gx * .35, 0, 1); dark = np.clip(bump(t, .6, .7) * (.16 + .34 * up) + ss(7, 0, t) * .24 * np.clip(up + .1, 0, 1), 0, .8) * power; light = np.clip(bump(t, .5, .5) * (.10 + .42 * a2 + .20 * np.clip(gy, 0, 1)), 0, 1) * power
    cov = np.clip(.5 - d * q, 0, 1); A = 1 - (1 - dark) * (1 - light) # both in one picture: what it hides, and how bright it is there
    return np.where(A > 1e-4, light / np.maximum(A, 1e-4), 1), A * cov, q
def shrink(c, a, w, h): # with the colour weighed by how much of it there is
    im = lambda z: np.asarray(Image.fromarray(z.astype(np.float32)).resize((w, h), Image.BOX)); A = im(a); return np.where(A > 1e-4, im(c * a) / np.maximum(A, 1e-4), 1), A
def nine(name, w, h, r, px, bevel, power, gloss, size=256, sunk=False): # corners px wide; the sides between them, with their falloff, squeezed into the middle
    c, a, q = rim(w, h, r, bevel, power, gloss, sunk=sunk); cut = int(size * .375); mid = size - 2 * cut; p = px * q; C, A = np.zeros((size, size)), np.zeros((size, size))
    xs, ys = [(0, p, 0, cut), (p, w * q - p, cut, mid), (w * q - p, w * q, cut + mid, cut)], [(0, p, 0, cut), (p, h * q - p, cut, mid), (h * q - p, h * q, cut + mid, cut)]
    for y0, y1, y, dy in ys:
        for x0, x1, x, dx in xs: C[y:y+dy, x:x+dx], A[y:y+dy, x:x+dx] = shrink(c[y0:y1, x0:x1], a[y0:y1, x0:x1], dx, dy)
    save(np.repeat(C[..., None], 3, -1), "glass/" + name, A)

def half(name): # half as large, for a phone that is drawn small: the game shrinks from four dots and drops what lies between
    i = Image.open(f"{OUT}/{name}.tga").convert("RGBA"); a = np.asarray(i).astype(np.float32); h, w = a.shape[0] // 2, a.shape[1] // 2; al = a[..., 3:]; f = lambda z: z.reshape(h, 2, w, 2, -1).mean((1, 3))
    A = f(al); C = np.where(A > 0, f(a[..., :3] * al) / np.maximum(A, 1e-3), 255); Image.fromarray(np.dstack([C, A]).round().astype(np.uint8), "RGBA").save(f"{OUT}/{name}_s.tga")
def shade(name, w, h, r, px, k, size, m=16): # the soft shadow beside a piece: nothing of it lies under the piece, or it would show through
    q = 4; W2, H2 = w + 2 * m, h + 2 * m; Y, X = np.mgrid[0:H2 * q, 0:W2 * q]; X, Y = (X + .5) / q - W2 / 2, (Y + .5) / q - H2 / 2
    def d(dx, dy): x, y = np.abs(X - dx) - (w / 2 - r), np.abs(Y - dy) - (h / 2 - r); return np.hypot(np.maximum(x, 0), np.maximum(y, 0)) + np.minimum(np.maximum(x, y), 0) - r
    a = (ss(9 * k, -7 * k, d(2 * k, 4.5 * k)) * .42 + ss(2.4, -1, d(.3, .9)) * .26) * np.clip(.5 + d(0, 0) * q, 0, 1)
    if px is None: z = shrink(a * 0, a, size, size)[1]
    else: # as in nine()
        cut = int(size * .375); mid = size - 2 * cut; p = px * q; z = np.zeros((size, size))
        for y0, y1, y, dy in ((0, p, 0, cut), (p, H2 * q - p, cut, mid), (H2 * q - p, H2 * q, cut + mid, cut)):
            for x0, x1, x, dx in ((0, p, 0, cut), (p, W2 * q - p, cut, mid), (W2 * q - p, W2 * q, cut + mid, cut)): z[y:y+dy, x:x+dx] = shrink(a[y0:y1, x0:x1] * 0, a[y0:y1, x0:x1], dx, dy)[1]
    save(np.zeros((size, size, 3)), "glass/" + name, z)
def corners():
    n, q = 64, 4; Y, X = np.mgrid[0:n * q, 0:n * q]; d = np.hypot(X + .5 - n * q, Y + .5 - n * q) / q; a = np.clip(n + .5 - d, 0, 1).reshape(n, q, n, q).mean((1, 3)); one = np.ones((n, n, 3))
    for k, z in (("tl", a), ("tr", a[:, ::-1]), ("bl", a[::-1]), ("br", a[::-1, ::-1])): save(one, "glass/corner_" + k, z)
def marks(): # the drawing on an app's icon by itself, white
    from playwright.sync_api import sync_playwright
    to = {"settings": f"{OUT}/app/settings_mark", "generic": f"{OUT}/app/generic_mark", "camera": f"{OUT}/app/camera_mark", "phone": f"{OUT}/logo", "errands": f"{ROOT}/examples/WoWMobile_Errands/mark"}
    for a, d in (("market", "market"), ("logs", "logs"), ("customart", "custom-art"), ("layers", "layers"), ("services", "services")): to[a] = f"{ROOT}/../wow-mobile-{d}/mark"
    with sync_playwright() as p:
        g = p.chromium.launch().new_page(viewport=dict(width=512, height=512))
        for n, f in to.items():
            if not os.path.isdir(os.path.dirname(f)): continue
            g.set_content('<body style="margin:0;background:transparent">' + open(f"{ROOT}/art/svg/{n}.svg").read().replace("#14161a", "#fff")); g.screenshot(path="/tmp/mark.png", omit_background=True)
            a = np.asarray(Image.open("/tmp/mark.png").convert("RGBA").resize((128, 128), Image.LANCZOS))[..., 3] / 255; Image.fromarray(np.dstack([np.full((128, 128, 3), 255, np.uint8), (a * 255).round().astype(np.uint8)]), "RGBA").save(f + ".tga")
            for n2, k in ((64, "_s"), (32, "_xs")): z = a.reshape(n2, 128 // n2, n2, 128 // n2).mean((1, 3)); Image.fromarray(np.dstack([np.full((n2, n2, 3), 255, np.uint8), (z * 255).round().astype(np.uint8)]), "RGBA").save(f + k + ".tga")

def one(f): # somebody's own picture: the copies go beside it
    global OUT
    n = os.path.splitext(os.path.basename(f))[0]; OUT = os.path.dirname(os.path.abspath(f)); i = Image.open(f).convert("RGB"); w, h = i.size
    k = max(360 / w, 760 / h); x, y = 360 / k, 760 / k; i = i.crop((round((w - x) / 2), round((h - y) / 2), round((w + x) / 2), round((h + y) / 2))).resize((W, H), Image.LANCZOS); a = np.asarray(i).astype(float) / 255 # as much of it as a phone shows
    o = look(n, a); save(a, n); at = "Interface\\\\AddOns\\\\MyAddon\\\\"
    print(f'WoWMobile:RegisterWallpaper({{ id = "myaddon-{n}", name = "{n}", file = "{at}{n}", width = 360, height = 760, glass = "{at}glass\\\\{n}", page = "{at}glass\\\\page_{n}",\n\tlook = {{ ' + ", ".join(f"{k} = {{ " + ", ".join(f"{v:.3f}" for v in o[k]) + " }" for k in ("ink", "head", "acc", "on", "hi", "mark", "cover", "back")) + f", shade = {o['shade']:.2f} }} }})")

if __name__ == "__main__" and len(sys.argv) > 1: one(sys.argv[1]); sys.exit()
if __name__ == "__main__":
    for n, a in NEW.items(): save(a, "wall/" + n)
    for size, s in ((256, ""), (128, "_s")):
        n9 = lambda name, *a, **k: nine(name + s, *a, size=size, **k)
        n9("card", 159, 62, 20, 23, 10, .85, .7); n9("dock", 196, 84, 30, 32, 12, 1.05, 1)
        n9("box", 200, 60, 14, 18, 8, .62, .4); n9("panel", 328, 160, 20, 24, 9, .58, .4); n9("pill", 160, 44, 22, 20, 10, 1, 1); n9("small", 90, 28, 14, 13, 8, .95, .9)
        n9("well", 300, 44, 22, 20, 8, 1, 0, sunk=True); n9("groove", 90, 30, 15, 14, 7, 1, 0, sunk=True)
        c, a, q = rim(40, 40, 20, 12, 1, 1); c, a = shrink(c, a, size // 2, size // 2); save(np.repeat(c[..., None], 3, -1), "glass/round" + s, a)
    c, a, q = rim(58, 58, 16, 12, 1, 1); full = c, a
    for size, t in ((256, ""), (128, "_s")): c, a = shrink(*full, size, size); save(np.repeat(c[..., None], 3, -1), "glass/tile" + t, a)
    # over a picture: the game's icons. "icon" for about 42, "chip" for about 26
    for n, w, r, b, z, sz in (("icon", 42, 11.6, 9, 1.05, 128), ("chip", 26, 7.2, 6, .8, 64)):
        full = rim(w, w, r, b, z, 1.5 if n == "icon" else 1)[:2]
        for size, t in ((sz, ""), (sz // 2, "_s")): c, a = shrink(*full, size, size); save(np.repeat(c[..., None], 3, -1), "glass/" + n + t, a)
    y, x = np.mgrid[0:64, 0:8]; save(np.ones((64, 8, 3)), "glass/fade", ss(0, 56, y + .5)) # nothing at the top, all of it at the bottom
    q = 8; Y, X = np.mgrid[0:58 * q, 0:58 * q]; X, Y = np.abs((X + .5) / q - 29) - 13, np.abs((Y + .5) / q - 29) - 13; d = np.hypot(np.maximum(X, 0), np.maximum(Y, 0)) + np.minimum(np.maximum(X, Y), 0) - 16; m = np.clip(.5 - d * q, 0, 1); save(np.ones((128, 128, 3)), "glass/tile_mask", shrink(m, m * 0 + 1, 128, 128)[0])
    shade("shade_card", 159, 90, 20, 36, 1, 128); shade("shade_pill", 160, 44, 22, 36, .8, 128); shade("shade_small", 90, 28, 14, 28, .5, 128); shade("shade_dock", 196, 84, 30, 46, 1, 128)
    shade("shade_round", 40, 40, 20, None, .75, 128); shade("shade_tile", 58, 58, 16, None, .85, 128)
    corners(); marks(); rows = []
    for n in ("glyphs", "round", "round_line", "circle", "squircle"): half(n)
    for n in ("water", "chrome", "bloom", "midnight", "print", "dusk", "aurora", "tide", "graphite", "brass", "slate", "sand"):
        o = look(n, np.asarray(Image.open(f"{OUT}/wall/{n}.tga").convert("RGB")).astype(float) / 255)
        rows.append(f"\t{n} = {{ " + ", ".join(f"{k} = {{ " + ", ".join(f"{v:.3f}" for v in o[k]) + " }" for k in ("ink", "head", "acc", "on", "hi", "mark", "cover", "back")) + f", shade = {o['shade']:.2f} }},")
    open(f"{ROOT}/WallLooks.lua", "w").write("-- Copyright (C) 2026 boyaloxer\n-- SPDX-License-Identifier: GPL-2.0-only\n-- The colours that go with each wallpaper. Made by tools/make_glass.py from the pictures; change them there.\nlocal _, P = ...\nP.WALL_LOOKS = {\n" + "\n".join(rows) + "\n}\n")
