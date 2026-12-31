# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws the handsets the way a lamp above on the left would show them. Run: python3 tools/make_frames.py  (after make_art.py)
The outline of a phone is a rounded box; every point knows how deep it lies in it and which way the surface leans there, and so what it mirrors.
A handset in the game is a nine-slice: its straight parts are stretched, so nothing may change along them. What does (gloss, the light along the
rim) are strips of their own, laid over the straight parts in Phone.lua."""
import os, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_art import MODELS, OUT, save
SS = 3 # drawn this much larger, then made smaller

# m: how wide the metal is; face: light of the glass above, left, right, below (0 to 255); gloss: how much the lamp shows in it
LOOK = {"halo": dict(m=5.4, face=(21, 19, 13, 11), gloss=.55), "slate": dict(m=4.6, face=(22, 19, 13, 11), gloss=.55),
        "classic": dict(m=5.6, face=(43, 36, 30, 29), gloss=1), "canvas": dict(m=5.2, face=(38, 33, 27, 26), gloss=.9),
        "folio": dict(m=5.6, face=(43, 36, 30, 29), gloss=1), "tank": dict(m=15, face=(24, 21, 15, 13), gloss=.6)}

def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
def lamp(nx, ny, nz):
    """What polished metal that leans this way mirrors, 0 to 1: a wide lamp above on the left, a narrow one on the right, a dark floor"""
    rx, ry, rz = 2 * nz * nx, 2 * nz * ny, 2 * nz * nz - 1
    def soft(d, lo, hi):
        d = np.array(d) / np.linalg.norm(d); return step(lo, hi, rx * d[0] + ry * d[1] + rz * d[2])
    v = .2 + .2 * step(.9, -.9, ry) + .1 * step(-.2, 1, rz)
    v = v + .78 * soft((-.62, -.62, .42), .45, .97) + .34 * soft((.93, -.1, .3), .72, .98) + .16 * soft((.35, .9, .2), .7, .99)
    return np.clip(v * (1 - .45 * soft((-.1, 1, -.25), .5, 1)), 0, 1)
def box(x, y, w, h, R):
    """How deep in a rounded box, and the way out of it"""
    px, py = x - w / 2, y - h / 2; qx, qy = np.abs(px) - (w / 2 - R), np.abs(py) - (h / 2 - R)
    cx, cy = np.maximum(qx, 0), np.maximum(qy, 0); far = np.hypot(cx, cy)
    d = R - far - np.minimum(np.maximum(qx, qy), 0); flat = far < 1e-6
    nx = np.where(flat, (qx > qy) * 1., cx / np.maximum(far, 1e-6)); ny = np.where(flat, (qx <= qy) * 1., cy / np.maximum(far, 1e-6))
    return d, nx * np.sign(px), ny * np.sign(py)
def lean(t, knots): # degrees at depths
    a = np.radians(np.interp(t, [k[0] for k in knots], [k[1] for k in knots])); return np.sin(a), np.cos(a)

def metal(d, nx, ny, m, tank=False):
    """The rim across its width: a round outer edge, a flat, a polished inner lip, and the groove the glass sits in"""
    if tank: knots = [(0, 72), (1.4, 48), (2.6, 10), (5, 3), (9.4, 3), (10.4, -30), (12.4, -42), (13.4, -8), (m, 0)]
    else: knots = [(0, 80), (m * .16, 58), (m * .34, 24), (m * .5, 7), (m * .62, -4), (m * .74, -36), (m * .86, -52), (m, -20)]
    s, c = lean(d, knots); v = lamp(nx * s, ny * s, c)
    v = mix(v, v * v * (3 - 2 * v), .55) # more of a contrast, as polished metal has
    if not tank: v = v * mix(1, .3, step(m * .86, m * .97, d))
    else: v = mix(v, .56 + .1 * -ny + .06 * -nx, step(2.4, 4, d) * step(10.4, 9, d) * .8) # blasted, not polished
    return v * mix(.35, 1, step(0, .9, d)) # its far edge turns away
def face(x, y, d, nx, ny, w, h, M, L):
    l, t, r, b = M["inset"]; m = L["m"]; up, left, right, down = L["face"]
    # which side of the screen: only top above it, only left beside it, and from one into the other around its corner
    ox = np.where(x < l, l - x, np.where(x > w - r, x - (w - r), 0)); oy = np.where(y < t, t - y, np.where(y > h - b, y - (h - b), 0))
    turn = np.arctan2(oy, np.maximum(ox, 1e-6)) / (np.pi / 2); turn = np.where((ox == 0) & (oy == 0), .5, turn); turn = turn * turn * (3 - 2 * turn)
    side, end = np.where(x < w / 2, left, right), np.where(y < h / 2, up, down); v = mix(side, end, turn).astype(float)
    # it is brighter to the edge above and darker below, as the glass bends away
    depth = np.clip((d - m) / max(4, min(t, b, 40) - m), 0, 1); v = v * mix(1.18, .74, depth)
    s, c = lean(d - m, [(0, 62), (1.1, 40), (2.4, 10), (3.4, 0)]); e = lamp(nx * s, ny * s, c); bend = step(3.4, .9, d - m)
    v = v + bend * np.maximum(e - .33, 0) * 190 * (.65 + .35 * L["gloss"]) # the curve at the edge of the glass
    # the black border the picture lies in, and a hair of light on the far lips of its opening
    ds, sx, sy = box(x - l, y - t, w - l - r, h - t - b, M["r"]); v = mix(v, 4, step(-2.2, -1.2, ds) * .85); v = v + np.where((ds > -.7) & (ds < 0), np.clip(sy * .7 + sx * .5, 0, 1) * 34, 0)
    v = v * step(0, 1.1, d - m) # the seam
    return np.stack([v * .97, v * .985, v * 1.05], -1), ds
def shrink(a, n=SS): return a.reshape(a.shape[0] // n, n, a.shape[1] // n, n, -1).mean((1, 3))
def image(rgb, a):
    """rgb and coverage, made smaller without a dark seam where it ends"""
    A = shrink(a[..., None]); C = shrink(rgb * a[..., None]) / np.maximum(A, 1e-4)
    return Image.fromarray(np.dstack([np.clip(C, 0, 255), np.clip(A, 0, 1) * 255]).round().astype(np.uint8), "RGBA")
def image1(a): return image2(shrink(a[..., :3] * a[..., 3:], 2), shrink(a[..., 3:], 2))
def image2(c, a): return Image.fromarray(np.dstack([c / np.maximum(a, 1e-4), a]).round().clip(0, 255).astype(np.uint8), "RGBA")
def grid(W, H, k): # W x H dots, k dots to a unit
    y, x = np.mgrid[0:H * SS, 0:W * SS]; return (x + .5) / SS / k, (y + .5) / SS / k
def cover(d, k): return np.clip(d * k * SS + .5, 0, 1)
def screw(x, y, v, cx, cy):
    q = np.hypot(x - cx, y - cy); a = np.arctan2(y - cy, x - cx); s, c = lean(q, [(0, 0), (2.3, 4), (3.2, 40), (3.8, 70)])
    lit = lamp(np.cos(a) * s, np.sin(a) * s, c); u, w = (x - cx + y - cy) / 1.414, (x - cx - y + cy) / 1.414
    slot = ((np.abs(u) < .55) & (np.abs(w) < 2.3)) | ((np.abs(w) < .55) & (np.abs(u) < 2.3))
    v = np.where(q < 4.8, v * mix(.25, 1, step(3.9, 4.8, q)), v); return np.where(q < 3.8, np.where(slot, .1, lit), v)
def parts(n, W, H, k, w, h):
    """The two pictures of a handset: its metal (gray, the finish colors it) and its glass"""
    M, L = MODELS[n], LOOK[n]; m = L["m"]; x, y = grid(W, H, k); d, nx, ny = box(x, y, w, h, M["R"])
    v = metal(np.clip(d, 0, m), nx, ny, m, n == "tank")
    if n == "tank":
        for cx in (17, w - 17):
            for cy in (17, h - 17): v = screw(x, y, v, cx, cy)
    f, ds = face(x, y, d, nx, ny, w, h, M, L); g = np.repeat(v[..., None] * 255, 3, -1)
    return image(g, cover(d, k) * (1 - cover(d - m, k))), image(f, cover(d - m + .4, k) * (1 - cover(ds, k)))

# --- the strips -------------------------------------------------------------------------------------------------------------
def gloss(along, across, slant):
    """A lamp in the glass. Its light grows from nothing to a clean edge, and after a gap comes a narrow second band. Both edges lie on one
    line that runs from the front above the screen to the front on its left"""
    t = along + slant * (across - .5); a = .125 * step(0, .53, t) ** 1.4 * step(.532, .518, t) + .06 * step(.56, .572, t) * step(.625, .61, t); return a * mix(1, .7, across)
def strip(W, H, fn, white=True):
    y, x = np.mgrid[0:H * SS, 0:W * SS]; a = fn((x + .5) / SS / W, (y + .5) / SS / H); rgb = np.full(a.shape + (3,), 255. if white else 0.)
    return image(rgb, np.clip(a, 1e-6, 1))
def along_rim(t): # light and shade on a long polished edge: over 0 light, under it shade
    return .34 * np.exp(-((t - .2) / .1) ** 2) - .3 * np.exp(-((t - .47) / .13) ** 2) + .26 * np.exp(-((t - .74) / .085) ** 2)
def rim(W, H, flat):
    y, x = np.mgrid[0:H, 0:W]; t = ((x + .5) / W) if flat else ((y + .5) / H); a = along_rim(t) * step(0, .1, t) * step(1, .9, t)
    return Image.fromarray(np.dstack([np.where(a > 0, 255, 0)] * 3 + [np.abs(a) * 255]).round().astype(np.uint8), "RGBA")

# --- small parts ------------------------------------------------------------------------------------------------------------
def button():
    """The home button: a dish pressed into the glass, and the ring of metal round it"""
    k = 128 / 58; x, y = grid(128, 128, k); dx, dy = x - 29, y - 29; q = np.hypot(dx, dy); a = np.arctan2(dy, dx); d = 28.6 - q; ux, uy = np.cos(a), np.sin(a)
    s, c = lean(d, [(0, 62), (.8, 34), (1.5, 4), (2.2, -34), (3, -55)]); v = lamp(ux * s, uy * s, c); v = mix(v, v * v * (3 - 2 * v), .5)
    sweep = .5 + .5 * np.cos(2 * (a + 2.2)); v = np.clip(v * mix(.72, 1.18, sweep), 0, 1) # turned on a lathe: the light runs round it
    ring = image(np.repeat(v[..., None] * 255, 3, -1), cover(d, k) * (1 - cover(d - 3, k)))
    e = 25.2 - q; s, c = lean(q, [(0, 0), (14, -9), (22, -24), (25, -52)]); v = np.maximum(lamp(ux * s, uy * s, c) - .2, 0) * 74 + 10 + 9 * dy / 25
    v = v * step(0, 1.6, e) # the shade under the ring
    qx, qy = np.abs(dx) - 7.4, np.abs(dy) - 7.4; r = 4.2; m = np.hypot(np.maximum(qx + r, 0), np.maximum(qy + r, 0)) + np.minimum(np.maximum(qx + r, qy + r), 0) - r
    v = v + 92 * step(.95, .45, np.abs(m)) * mix(.75, 1, step(-8, 8, dy))
    dish = image(np.stack([v * .97, v * .985, v * 1.05], -1), cover(e + .9, k)); return dish, ring
def key(long, right):
    """A key at the side, 8 wide. Only what stands out beyond the phone is seen of it"""
    H = {28: 128, 56: 256, 84: 256}[long]; W = 32; y, x = np.mgrid[0:H * SS, 0:W * SS]; x, y = (x + .5) / SS / W * 8, (y + .5) / SS / H * long
    d, nx, ny = box(x, y, 16, long, 1.5) if not right else box(x + 8, y, 16, long, 1.5)
    s, c = lean(d, [(0, 78), (.7, 50), (1.5, 20), (2.4, 6), (4, 0)]); v = lamp(nx * s, ny * s, c); v = mix(v, v * v * (3 - 2 * v), .5)
    v = v * mix(.4, 1, step(0, .7, d)) * mix(1, .45, step(3.0, 4.4, 8 - x if right else x)) # and it goes into the dark where it enters the phone
    return image(np.repeat(v[..., None] * 255, 3, -1), np.clip(d * 6 + .5, 0, 1))
def loose():
    """The side button where a player puts it on the face of a frame: all of it is seen, 9 wide, and it lies in a groove"""
    x, y = grid(36, 336, 4); d, nx, ny = box(x, y, 9, 84, 3.4); s, c = lean(d - .9, [(0, 74), (.8, 46), (1.7, 14), (2.6, 0)]); v = lamp(nx * s, ny * s, c); v = mix(v, v * v * (3 - 2 * v), .5) * step(.5, 1.2, d)
    return image(np.repeat(v[..., None] * 255, 3, -1), cover(d, 4)).resize((32, 256), Image.LANCZOS)
def lens():
    """A camera in the front: a black well, a rim that catches the light, a coated lens"""
    k = 64 / 12; x, y = grid(64, 64, k); dx, dy = x - 6, y - 6; q = np.hypot(dx, dy); a = np.arctan2(dy, dx); lit = .5 - .5 * (np.cos(a) * .62 + np.sin(a) * .78)
    v = np.where(q > 4.7, 5 + 44 * (1 - lit) ** 2, 6.); rgb = np.stack([v] * 3, -1)
    well = step(4.5, 3.6, q)[..., None]; coat = np.stack([14 + 20 * lit, 17 + 24 * lit, 34 + 62 * lit], -1); rgb = mix(rgb, coat, well)
    rgb = mix(rgb, np.array([7., 8, 13]), step(2.3, 1.7, q)[..., None]); shine = np.exp(-(((dx + 1.5) / .75) ** 2 + ((dy + 1.7) / .55) ** 2)); rgb = rgb + shine[..., None] * np.array([190, 205, 235.])
    rgb = rgb + (np.exp(-(((dx - 1.3) / .9) ** 2 + ((dy - 1.6) / .6) ** 2)) * 70)[..., None] * np.array([.75, .5, 1]); return image(rgb, cover(5.5 - q, k))
def earpiece():
    """The slot one listens at: deep, with a fine mesh, and light on its lower lip"""
    kx, ky = 4, 4; y, x = np.mgrid[0:32 * SS, 0:256 * SS]; x, y = (x + .5) / SS / kx, (y + .5) / SS / ky; d, nx, ny = box(x, y, 64, 8, 4)
    v = 9 + 15 * step(1.4, 3, d) * ((np.sin(x * 2 * np.pi / 1.6) * np.sin(y * 2 * np.pi / 1.6)) > 0); v = np.where(d < 1.1, 10 + 62 * np.clip(ny, 0, 1) + 4 * np.clip(-ny, 0, 1), v)
    return image(np.stack([v, v, v * 1.05], -1), np.clip(d * 4 + .5, 0, 1))

# --- a whole one, as the game puts it together: for the pictures in Settings, and to look at -----------------------------------
def over(a, b, at=(0, 0), k=1.):
    t = Image.new("RGBA", a.size, (0, 0, 0, 0)); b = b if k == 1 else Image.merge("RGBA", (*b.split()[:3], b.getchannel("A").point(lambda v: round(v * k)))); t.paste(b, at); return Image.alpha_composite(a, t)
def tint(im, c): r, g, b, a = im.split(); return Image.merge("RGBA", [q.point(lambda v, f=f: round(v * f)) for q, f in zip((r, g, b), c)] + [a])
CUT = {"halo": 64, "slate": 64, "classic": 100, "tank": 64, "canvas": 64, "folio": 100} # as px in Phone.lua
def whole(n, k, color=(1, 1, 1), keys=True):
    """color: of the finish. Returns the picture with 8 units of room at every side"""
    M, L = MODELS[n], LOOK[n]; l, t, r, b = M["inset"]; sw, sh = M.get("size", (360, 760)); w, h = sw + l + r, sh + t + b; W, H = round(w * k), round(h * k); e = round(8 * k); m, px = L["m"], CUT[n]
    me, gl = parts(n, W, H, k, w, h); im = over(Image.new("RGBA", (W + 2 * e, H + 2 * e), (0, 0, 0, 0)), gl, (e, e))
    def lay(pic, x, y, pw, ph, a=1.):
        nonlocal im; im = over(im, pic.resize((max(1, round(pw * k)), max(1, round(ph * k))), Image.LANCZOS), (e + round(x * k), e + round(y * k)), a)
    a, c = m + 1.6, 1.6; g = L["gloss"]
    lay(GLOSS_H, px, a, w - 2 * px, t - a - c, g); lay(GLOSS_V, a, px, l - a - c, h - 2 * px, g)
    im = over(im, tint(me, color), (e, e)); lay(RIM_H, px, 0, w - 2 * px, m); lay(RIM_H, px, h - m, w - 2 * px, m, .7); lay(RIM_V, 0, px, m, h - 2 * px); lay(RIM_V, w - m, px, m, h - 2 * px, .8)
    if n in ("classic", "folio"): dish, ring = button(); lay(dish, w / 2 - 29, h - 44 - 29, 58, 58); lay(tint(ring, color), w / 2 - 29, h - 44 - 29, 58, 58)
    if n == "classic": lay(earpiece(), w / 2 - 32, 33, 64, 8); lay(lens(), w / 2 - 58, 31, 12, 12)
    if n in ("canvas", "folio"): lay(lens(), w / 2 - 6, t / 2 - 5, 12, 12)
    if keys:
        under = Image.new("RGBA", im.size, (0, 0, 0, 0))
        for right, y, long in ((False, 150, 28), (False, 200, 56), (False, 266, 56), (True, 210, 84)):
            p = tint(key(long, right), color).resize((round(8 * k), round(long * k)), Image.LANCZOS); under = over(under, p, (e + round((w - 4.6) * k) if right else e - round(3.4 * k), e + round(y * k)))
        im = Image.alpha_composite(under, im)
    return im
GLOSS_H = strip(512, 64, lambda x, y: gloss(x, y, .09)); GLOSS_V = strip(64, 512, lambda x, y: gloss(y, x, .035)); RIM_H, RIM_V = rim(256, 8, True), rim(8, 256, False)
def shadow(soft):
    """What a phone with corners of 50 throws, 1 dot to a unit, with 40 of room round it; Phone.lua sizes it to the model's corners"""
    y, x = np.mgrid[0:256, 0:256] + .5; d, _, _ = box(x - 40, y - 40, 176, 176, 50); a = Image.fromarray((np.clip(d + .5, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft))
    o = Image.new("RGBA", (256, 256), (255, 255, 255, 0)); o.putalpha(a); return o
def make():
    save(shadow(4.5), "model/shadow_near"); save(shadow(15), "model/shadow_far")
    for n in LOOK:
        me, gl = parts(n, 512, 512, 2.5, 204.8, 204.8); save(me, f"model/{n}_metal"); save(gl, f"model/{n}_glass")
        o = Image.new("RGBA", (256, 256), (255, 255, 255, 0)); o.putalpha(ImageChops.lighter(me.getchannel("A"), gl.getchannel("A")).point(lambda v: min(255, v * 4)).resize((256, 256), Image.LANCZOS)); save(o, f"model/{n}_shape")
        M = MODELS[n]; l, t, r, b = M["inset"]; sw, sh = M.get("size", (360, 760)); k = 250 / 930; big = whole(n, k * 4, keys=False)
        small = big.resize((round(big.width / 4), round(big.height / 4)), Image.LANCZOS); pw = 256 if "size" in M else 128; o = Image.new("RGBA", (pw, 256), (0, 0, 0, 0)); x, y = (pw - small.width) // 2, (256 - small.height) // 2
        if small.width > pw: small = small.crop(((small.width - pw) // 2, 0, (small.width - pw) // 2 + pw, small.height)); x = 0
        o.paste(small, (x, y))
        d = ImageDraw.Draw(o); cx = pw / 2; top = 128 - (sh + t + b) * k / 2 + t * k
        if n == "halo": d.rounded_rectangle((cx - 46 * k, top + 12 * k, cx + 46 * k, top + 38 * k), 13 * k, fill=(0, 0, 0, 255))
        if n == "slate": d.ellipse((cx - 11 * k, top + 14 * k, cx + 11 * k, top + 36 * k), fill=(0, 0, 0, 255))
        save(o, f"model/{n}_small")
    save(GLOSS_H, "model/gloss_h"); save(GLOSS_V, "model/gloss_v"); save(RIM_H, "model/rim_h"); save(RIM_V, "model/rim_v")
    dish, ring = button(); save(dish, "model/homebutton"); save(ring, "model/homering"); save(lens(), "model/lens"); save(earpiece(), "model/earpiece")
    save(key(28, False), "model/key_short"); save(key(56, False), "model/key_long"); save(key(84, True), "model/key_side"); save(loose(), "sidekey")
    # the game shrinks a picture badly, so what has fine lines exists in half the size too (P.Fine in Theme.lua)
    for f in [f"model/{n}_{p}" for n in MODELS for p in ("glass", "metal")] + ["model/" + n for n in ("homebutton", "homering", "lens", "earpiece", "key_short", "key_long", "key_side")] + ["sidekey"]:
        a = np.asarray(Image.open(os.path.join(OUT, f + ".tga")).convert("RGBA")).astype(float); save(image1(a), f + "_s")
if __name__ == "__main__": make()
