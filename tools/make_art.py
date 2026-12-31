# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Draws every WoW Mobile texture from scratch. Run: python3 tools/make_art.py  (needs pillow, numpy, cairocffi)"""
import math, os
import numpy as np, cairocffi as cairo
from PIL import Image, ImageChops, ImageFilter
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "Media")

def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)
def toim(s):
    a = np.frombuffer(s.get_data(), np.uint8).reshape(s.get_height(), s.get_stride() // 4, 4).astype(np.float32)
    al = a[..., 3:4]; rgb = np.where(al > 0, a[..., 2::-1] * 255 / np.maximum(al, 1), 255)
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), al]).round().astype(np.uint8), "RGBA")
def save(im, name, root=OUT):
    os.makedirs(os.path.dirname(os.path.join(root, name)), exist_ok=True); im.save(os.path.join(root, name + ".tga"))
def rr(c, x, y, w, h, r):
    c.new_sub_path(); c.arc(x+w-r, y+r, r, -math.pi/2, 0); c.arc(x+w-r, y+h-r, r, 0, math.pi/2)
    c.arc(x+r, y+h-r, r, math.pi/2, math.pi); c.arc(x+r, y+r, r, math.pi, 1.5*math.pi); c.close_path()
def hexc(h): h = h.lstrip("#"); return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))
def lin(x0, y0, x1, y1, stops):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for p, col, *a in stops: g.add_color_stop_rgba(p, *hexc(col), a[0] if a else 1)
    return g
def squircle(c, x, y, s, n=5.0):
    c.new_path(); k = s/2
    for i in range(241):
        t = i/240*2*math.pi; ct, st = math.cos(t), math.sin(t)
        c.line_to(x+k+k*math.copysign(abs(ct)**(2/n), ct), y+k+k*math.copysign(abs(st)**(2/n), st))
    c.close_path()

# --- shapes -----------------------------------------------------------------
def shapes():
    s, c = surf(128, 128); rr(c, 0, 0, 128, 128, 48); c.set_source_rgb(1, 1, 1); c.fill(); save(toim(s), "round")
    s, c = surf(128, 128); rr(c, 2, 2, 124, 124, 46); c.set_source_rgb(1, 1, 1); c.set_line_width(3); c.stroke(); save(toim(s), "round_line")
    s, c = surf(128, 128); squircle(c, 1, 1, 126); c.set_source_rgb(1, 1, 1); c.fill(); save(toim(s), "squircle")
    s, c = surf(64, 64); c.arc(32, 32, 31, 0, 7); c.set_source_rgb(1, 1, 1); c.fill(); save(toim(s), "circle")
    s, c = surf(128, 128); rr(c, 40, 40, 48, 48, 20); c.set_source_rgb(1, 1, 1); c.fill()
    im = toim(s); a = im.getchannel("A").filter(ImageFilter.GaussianBlur(14)); w = Image.new("RGBA", im.size, (255, 255, 255, 0)); w.putalpha(a); save(w, "shadow")
    ramp = np.zeros((128, 8, 4), np.uint8); ramp[..., :3] = 255; ramp[..., 3] = np.linspace(0, 255, 128)[:, None] ; save(Image.fromarray(ramp, "RGBA"), "fade")
    side = np.zeros((8, 64, 4), np.uint8); side[..., :3] = 255; side[..., 3] = (np.linspace(0, 1, 64)**2*255)[None]; save(Image.fromarray(side, "RGBA"), "side")

# --- the handsets. Each is two pictures for a nine-slice: the metal (gray, tinted by the finish) and the glass front ---------
# R: outer corner, m: how thick the metal is, inset: left, top, right, bottom from the edge to the screen, r: the screen's corner
MODELS = {"halo": dict(R=56, m=4.3, inset=(12, 12, 12, 12), r=44), "slate": dict(R=34, m=3.0, inset=(10, 10, 10, 10), r=24),
          "classic": dict(R=52, m=5.0, inset=(14, 70, 14, 88), r=2.5), "tank": dict(R=44, m=15, inset=(25, 25, 25, 25), r=15),
          "clear": dict(R=46, m=4, inset=(20, 58, 20, 62), r=9),
          "canvas": dict(R=44, m=3.6, inset=(24, 24, 24, 24), r=16, size=(570, 760)), "folio": dict(R=46, m=4.4, inset=(24, 58, 24, 84), r=2.5, size=(570, 760))}
def shell(c, w, h, M):
    """Clear's plastic: what is behind it shows through, its rim and the edge round the screen catch the light"""
    R = M["R"]; l, t, rt, b = M["inset"]
    def box(i): rr(c, i, i, w-2*i, h-2*i, max(1, R-i))
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    def body(src, i=.6, o=4): box(i); c.new_sub_path(); rr(c, l-o, t-o, w-l-rt+2*o, h-t-b+2*o, M["r"]+o); c.set_source(src); c.fill()
    body(lin(0, 0, 0, h, [(0, "#ffffff", .42), (.12, "#e4e4ea", .3), (.85, "#c9c9d2", .32), (1, "#8d8d98", .5)]))
    for i, wd, a0, a1 in ((.9, 1.0, .95, .35), (2.6, 2.2, .5, .18), (6.2, .8, .4, .12)):
        box(i); c.set_line_width(wd); c.set_source(lin(0, 0, 0, h, [(0, "#ffffff", a0), (.5, "#ffffff", (a0+a1)/2.6), (1, "#ffffff", a1)])); c.stroke()
    box(.3); c.set_line_width(.7); c.set_source_rgba(.1, .1, .14, .75); c.stroke()
    c.set_fill_rule(cairo.FILL_RULE_WINDING)
def inside(c, w, h, M):
    """Clear's works, seen through the shell"""
    R = M["R"]; l, t, rt, b = M["inset"]; r = np.random.RandomState(11)
    rr(c, 1, 1, w-2, h-2, R-1); c.clip(); c.set_source_rgba(.05, .055, .08, .62); c.paint()
    def part(x, y, pw, ph, col, rad=1.2, edge="#000000"): rr(c, x, y, pw, ph, rad); c.set_source_rgb(*hexc(col)); c.fill_preserve(); c.set_line_width(.6); c.set_source_rgba(*hexc(edge), .6); c.stroke()
    def traces(x0, y0, x1, y1, n):
        c.set_line_width(.75); c.set_line_cap(1); c.set_line_join(1)
        for i in range(n):
            y = y0+(y1-y0)*(i+.5)/n; x = x0+r.rand()*18; e = x1-r.rand()*18; k = (r.randint(3)-1)*(y1-y0)/n*.9; mid = x+(e-x)*(.25+r.rand()*.5)
            c.move_to(x, y); c.line_to(mid, y); c.line_to(mid+abs(k), y+k); c.line_to(e, y+k); c.set_source_rgba(*hexc("#d8b25a"), .8); c.stroke()
            for px, py in ((x, y), (e, y+k)): c.arc(px, py, 1.15, 0, 7); c.set_source_rgb(*hexc("#ecd08a")); c.fill()
    def chip(x, y, pw, ph, pins=6):
        for i in range(pins):
            px = x+pw*(i+.5)/pins; c.rectangle(px-.8, y-2, 1.6, ph+4); c.set_source_rgb(*hexc("#c9ccd4")); c.fill()
        part(x, y, pw, ph, "#17181d"); c.arc(x+3, y+3, .9, 0, 7); c.set_source_rgba(1, 1, 1, .45); c.fill()
        c.rectangle(x+pw*.3, y+ph*.5-.5, pw*.45, 1); c.set_source_rgba(1, 1, 1, .28); c.fill()
    def screw(x, y):
        c.arc(x, y, 5, 0, 7); c.set_source_rgb(*hexc("#2a2b30")); c.fill(); c.arc(x, y, 4, 0, 7); c.set_source(lin(0, y-4, 0, y+4, [(0, "#f4f5f8"), (1, "#7b7e87")])); c.fill()
        c.set_line_width(1.2); c.set_source_rgb(*hexc("#33353b")); c.move_to(x-2.4, y); c.line_to(x+2.4, y); c.move_to(x, y-2.4); c.line_to(x, y+2.4); c.stroke()
    def parts(x, y, n, dx):
        for i in range(n): part(x+i*dx, y, 3.6, 6, ("#c8925a", "#3a3c44", "#d9d4c4")[i % 3], .6)
    # top board: earpiece, camera, chips
    part(26, 9, w-52, t-15, "#125a48", 5); traces(34, 13, w-34, t-9, 6)
    chip(66, 19, 44, 17, 8); chip(w-128, 17, 30, 22, 5); parts(118, 40, 5, 6); parts(w-92, 41, 4, 6)
    part(w/2-34, 15, 68, 16, "#8f939d", 8)
    for i in range(9): c.arc(w/2-26+i*6.5, 23, 1.7, 0, 7); c.set_source_rgb(*hexc("#22242a")); c.fill()
    c.arc(w/2+60, 24, 9.5, 0, 7); c.set_source_rgb(*hexc("#babdc6")); c.fill(); c.arc(w/2+60, 24, 7.6, 0, 7); c.set_source_rgb(*hexc("#08090d")); c.fill(); c.arc(w/2+60, 24, 4.4, 0, 7); c.set_source_rgb(*hexc("#20305e")); c.fill(); c.arc(w/2+58, 22, 1.4, 0, 7); c.set_source_rgba(1, 1, 1, .8); c.fill()
    # bottom board: speaker, battery, connector
    y = h-b
    part(26, y+7, w-52, b-16, "#125a48", 5); traces(34, y+10, w-34, h-13, 6)
    part(70, y+12, 116, 33, "#d5d8df", 4); part(70, y+12, 9, 33, "#e0b03c", 2); part(84, y+17, 60, 11, "#2f6fd6", 2)
    c.set_line_width(1.5); c.set_line_cap(1); c.set_source_rgba(.2, .22, .28, .75)
    for i, ln in enumerate((78, 56)): c.move_to(86, y+34+i*5); c.line_to(86+ln, y+34+i*5); c.stroke()
    c.arc(w-106, y+29, 21, 0, 7); c.set_source_rgb(*hexc("#9da1ab")); c.fill(); c.arc(w-106, y+29, 18, 0, 7); c.set_source(lin(0, y+11, 0, y+47, [(0, "#1a1b20"), (1, "#3b3d45")])); c.fill(); c.arc(w-106, y+29, 7, 0, 7); c.set_source_rgb(*hexc("#54575f")); c.fill()
    c.set_line_width(.7); c.set_source_rgba(1, 1, 1, .16); [(c.arc(w-106, y+29, q, 0, 2*math.pi), c.stroke()) for q in (10.5, 14)]
    chip(200, y+15, 32, 18, 6); parts(200, y+40, 6, 6); part(w/2-15, h-13, 30, 7, "#c3c6ce", 2)
    c.set_line_width(1.8); c.set_source_rgb(*hexc("#d8433c")); c.move_to(186, y+20); c.curve_to(194, y+8, 214, y+8, 232, y+9); c.curve_to(250, y+8, w-140, y+6, w-124, y+18); c.stroke()
    # sides: ribbon cables
    for x, col in ((8, "#5a4128"), (w-14, "#5a4128")):
        c.rectangle(x, t-10, 6, h-t-b+20); c.set_source_rgb(*hexc(col)); c.fill(); c.set_line_width(.6); c.set_source_rgba(1, .85, .55, .38)
        for i in range(3): c.move_to(x+1.2+i*1.8, t-10); c.line_to(x+1.2+i*1.8, h-b+10); c.stroke()
    for x, q in ((31, 21), (w-31, 21), (31, h-21), (w-31, h-21)): screw(x+8 if x < 99 else x-8, q+4 if q < 99 else q-6)
def metal(c, w, h, M, name):
    R, m = M["R"], M["m"]
    if name == "clear": return shell(c, w, h, M)
    def ring(i, stops, a=1): rr(c, i, i, w-2*i, h-2*i, max(1, R-i)); c.set_source(lin(0, 0, 0, h, stops)); c.fill()
    if name == "tank":
        ring(.4, [(0, "#77797d"), (1, "#2c2d30")]); ring(1.6, [(0, "#d9dbdf"), (.4, "#a9abb0"), (1, "#77797e")]); ring(4.5, [(0, "#a4a6ab"), (1, "#5d5f64")]); ring(6, [(0, "#8b8d92"), (.5, "#7a7c81"), (1, "#54565b")])
        for x in (19, w-19):
            for y in (19, h-19):
                c.arc(x, y, 4.6, 0, 7); c.set_source_rgb(*hexc("#3c3d41")); c.fill(); c.arc(x, y, 3.7, 0, 7); c.set_source(lin(0, y-4, 0, y+4, [(0, "#f2f3f5"), (1, "#85878c")])); c.fill()
                c.move_to(x-2.1, y-2.1); c.line_to(x+2.1, y+2.1); c.set_line_width(1.1); c.set_source_rgb(*hexc("#3c3d41")); c.stroke()
    else:
        ring(.4, [(0, "#6b6d73"), (.5, "#44464b"), (1, "#26272a")]); ring(1.2, [(0, "#ffffff"), (.3, "#c4c6cb"), (.7, "#96989d"), (1, "#6e7075")])
        ring(2.2, [(0, "#c2c4c9"), (.45, "#92949a"), (1, "#5c5e63")])
        if m > 3.4: ring(3.6, [(0, "#808287"), (1, "#3f4044")])
    c.set_operator(cairo.OPERATOR_CLEAR); rr(c, m, m, w-2*m, h-2*m, max(1, R-m)); c.fill(); c.set_operator(cairo.OPERATOR_OVER)
def glass(c, w, h, M, name):
    R, m, r = M["R"], M["m"], M["r"]; l, t, rt, b = M["inset"]
    if name == "clear": # only the lip round the screen
        rr(c, l-4, t-4, w-l-rt+8, h-t-b+8, r+4); c.set_source_rgb(*hexc("#08080b")); c.fill()
        c.set_operator(cairo.OPERATOR_CLEAR); rr(c, l, t, w-l-rt, h-t-b, r); c.fill(); c.set_operator(cairo.OPERATOR_OVER); return
    def ring(i, col): rr(c, i, i, w-2*i, h-2*i, max(1, R-i)); c.set_source_rgb(*hexc(col)); c.fill()
    ring(m-.3, "#050507"); ring(m+.7, "#101116" if name not in ("classic", "folio") else "#17181c"); ring(m+1.7, "#030304" if name not in ("classic", "folio") else "#0d0e11")
    c.set_operator(cairo.OPERATOR_CLEAR); rr(c, l, t, w-l-rt, h-t-b, r); c.fill(); c.set_operator(cairo.OPERATOR_OVER)
    rr(c, l-.3, t-.3, w-l-rt+.6, h-t-b+.6, r); c.set_line_width(.5); c.set_source_rgba(1, 1, 1, .07); c.stroke()
def homebutton(c, x, y, s):
    c.arc(x, y, s, 0, 7); c.set_source(lin(0, y-s, 0, y+s, [(0, "#4a4c52"), (.5, "#1c1d21"), (1, "#5c5e65")])); c.fill(); c.arc(x, y, s-1.6, 0, 7); c.set_source(lin(0, y-s, 0, y+s, [(0, "#08090b"), (1, "#1b1c20")])); c.fill()
    c.move_to(x-s*.3, y); c.line_to(x+s*.3, y); c.set_line_cap(1); c.set_line_width(s*.09); c.set_source_rgba(1, 1, 1, .55); c.stroke()
def handsets():
    for n, M in MODELS.items():
        for part, f in (("metal", metal), ("glass", glass)):
            s, c = surf(512, 512); c.scale(2.5, 2.5); f(c, 204.8, 204.8, M, n); save(toim(s), f"model/{n}_{part}")
        A = [Image.open(os.path.join(OUT, "model", f"{n}_{part}.tga")).getchannel("A") for part in ("metal", "glass")]; o = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
        o.putalpha(ImageChops.lighter(*A).point(lambda v: min(255, v*4)).resize((256, 256), Image.LANCZOS)); save(o, f"model/{n}_shape") # its shape: what lights up (Looks.lua)
        # a small picture of the whole phone for Settings. Its screen is open: the player's wallpaper is laid behind it (Widgets.lua)
        l, t, rt, b = M["inset"]; sw, sh = M.get("size", (360, 760)); w, h = sw+l+rt, sh+t+b; k = 250/930; pw = 256 if "size" in M else 128; s, c = surf(pw, 256); c.translate(pw/2-w*k/2, 128-h*k/2); c.scale(k, k)
        if n == "clear":
            c.push_group(); inside(c, w, h, M); c.set_operator(cairo.OPERATOR_CLEAR); rr(c, l, t, sw, sh, M["r"]); c.fill(); c.set_operator(cairo.OPERATOR_OVER); c.pop_group_to_source(); c.paint()
        c.push_group(); glass(c, w, h, M, n); c.pop_group_to_source(); c.paint(); c.push_group(); metal(c, w, h, dict(M, m=M["m"]+(3 if n != "tank" else 0)), n); c.pop_group_to_source(); c.paint(); c.set_source_rgb(0, 0, 0)
        if n == "halo": rr(c, w/2-46, t+12, 92, 26, 13); c.fill()
        if n == "slate": c.arc(w/2, t+25, 11, 0, 7); c.fill()
        if n in ("classic", "folio"): homebutton(c, w/2, h-44, 29); c.set_source_rgb(.25, .26, .29); rr(c, w/2-32, 33, 64, 7, 3.5) if n == "classic" else c.arc(w/2, 29, 5, 0, 7); c.fill()
        if n == "canvas": c.arc(w/2, 13, 4, 0, 7); c.set_source_rgb(.16, .18, .26); c.fill()
        save(toim(s), f"model/{n}_small")
    # Clear's works in four strips round the screen, so they are sharp and never stretched
    M = MODELS["clear"]; l, t, rt, b = M["inset"]; w, h = 360+l+rt, 760+t+b
    for n, tw, th, x, y, sw, sh in (("top", 1024, 256, 0, 0, w, t), ("bottom", 1024, 256, 0, h-b, w, b), ("left", 64, 256, 0, t, l, 760), ("right", 64, 256, w-rt, t, rt, 760)):
        s, c = surf(tw, th); c.scale(tw/sw, th/sh); c.translate(-x, -y); inside(c, w, h, M); save(toim(s), "model/clear_"+n)
    s, c = surf(128, 128); homebutton(c, 64, 64, 62); save(toim(s), "model/homebutton")
    s, c = surf(16, 64); rr(c, 0, 0, 16, 64, 5); c.set_source(lin(0, 0, 16, 0, [(0, "#55575c"), (.35, "#e2e4e8"), (.7, "#a2a4a9"), (1, "#66686d")])); c.fill(); save(toim(s), "sidekey")
    s, c = surf(W, H); c.scale(W/360, H/760); rr(c, 0, 0, 360, 760, 45); c.set_source_rgb(1, 1, 1); c.fill(); save(toim(s), "model/halo_mask")
    # Media/minimap.tga (the button at the minimap in the classic style) is drawn by hand and not made here; the glass one shows Media/logo

# --- wallpapers: 360x760 baked with the screen's round corners --------------------------------
W, H = 512, 1024
def noise1(n, seed, octs):
    r = np.random.RandomState(seed); x = np.linspace(0, 1, n); y = np.zeros(n)
    for f, a in octs: y += a*np.sin(2*np.pi*(f*x + r.rand()))
    return y
def grad(stops):
    p = [s[0] for s in stops]; cs = np.array([hexc(s[1]) for s in stops]); y = np.linspace(0, 1, H)
    return np.repeat(np.stack([np.interp(y, p, cs[:, i]) for i in range(3)], 1)[:, None], W, 1)
def ridges(img, layers):
    yy = np.arange(H)[:, None]
    for seed, base, amp, top, bot in layers:
        e = (base + amp*noise1(W, seed, [(.8, .6), (1.7, .3), (3.3, .12)]))*H
        m = np.clip(yy-e[None], 0, 1)[..., None]; d = np.clip((yy-e[None])/(H*.42), 0, 1)[..., None]
        img = img*(1-m) + m*(np.array(hexc(top))*(1-d)+np.array(hexc(bot))*d)
    return img
def glow(img, cx, cy, r, col, a, sy=1.0):
    y, x = np.mgrid[0:H, 0:W]; asp = (760/H)/(360/W)
    d = np.sqrt((x-cx*W)**2 + ((y-cy*H)*asp*sy)**2)/(r*W); g = np.exp(-d*d*2)[..., None]*a
    return 1-(1-img)*(1-np.array(hexc(col))*g)
def stars(img, n, seed, ymax):
    r = np.random.RandomState(seed)
    for _ in range(n):
        x, y, b = r.randint(2, W-2), int(r.rand()**1.4*ymax*H)+2, r.rand()**3*.8+.12
        img[y, x] = np.minimum(1, img[y, x]+b); img[y, x+1] = np.minimum(1, img[y, x+1]+b*.35); img[y+1, x] = np.minimum(1, img[y+1, x]+b*.35)
    return img
def wallpapers():
    r = np.random.RandomState(1)
    def out(img, name):
        img = np.clip(img*255 + r.rand(H, W, 1)*1.6-.8, 0, 255).astype(np.uint8); save(Image.fromarray(img, "RGB").convert("RGBA"), "wall/"+name)
    d = grad([(0, "#141432"), (.3, "#3b2a63"), (.5, "#8a4a78"), (.62, "#e08a70"), (.7, "#f2b483"), (1, "#f2b483")])
    d = stars(d, 170, 3, .32); d = glow(d, .66, .585, .5, "#ffd9a0", .55); d = glow(d, .66, .585, .1, "#fff3d8", .95)
    out(ridges(d, [(4, .64, .035, "#a4617f", "#7c4a78"), (9, .71, .045, "#6c3f70", "#4c2f63"), (12, .80, .05, "#3e2857", "#241a40"), (21, .90, .04, "#1d1535", "#0e0b1f")]), "dusk")
    a = grad([(0, "#04101c"), (.5, "#07283a"), (1, "#041019")]); a = stars(a, 240, 8, .8)
    x = np.arange(W)
    for seed, col, base, amp, st in [(2, "#22e3a4", .40, .06, .60), (5, "#29a8d8", .33, .07, .42), (7, "#7a5cff", .47, .05, .36)]:
        e = (base+amp*noise1(W, seed, [(.7, .7), (1.9, .3)]))*H; y = np.arange(H)[:, None]; up = (e[None]-y)/(H*.30); dn = (y-e[None])/(H*.022)
        k = np.where(up >= 0, np.exp(-up*2.6)*(up < 9), np.exp(-dn**2)); k = k*(.72+.28*noise1(W, seed+30, [(9, .5), (17, .5)]))[None]
        a = 1-(1-a)*(1-np.clip(k, 0, 1)[..., None]*st*np.array(hexc(col)))
    out(ridges(a, [(3, .80, .04, "#062231", "#04141f"), (15, .89, .035, "#03111a", "#02090f")]), "aurora")
    t = grad([(0, "#0b2a4a"), (.45, "#14607d"), (.6, "#4fb3b0"), (1, "#0a2f4a")]); t = glow(t, .3, .3, .55, "#bff3e6", .35)
    out(ridges(t, [(31, .52, .02, "#3f9fae", "#2b7f98"), (33, .60, .03, "#2a7f9b", "#1f6484"), (35, .69, .035, "#1c5f81", "#164a6c"), (38, .79, .035, "#144668", "#0d3150"), (41, .90, .03, "#0c2c49", "#071a2f")]), "tide")
    g = grad([(0, "#1a1c22"), (1, "#0a0b0e")]); g = glow(g, .1, .12, .9, "#6d5cff", .30); g = glow(g, .95, .55, .8, "#ff6b57", .20); g = glow(g, .2, .98, .8, "#1fb8a6", .22)
    out(g, "graphite")

def camera_layers():
    def rgba(a, col=(255, 255, 255)): v = np.zeros(a.shape+(4,), np.uint8); v[..., :3] = col; v[..., 3] = np.clip(a*255+r.rand(*a.shape)-.5, 0, 255); return Image.fromarray(v, "RGBA")
    r = np.random.RandomState(2); y, x = np.mgrid[0:512, 0:512]/511.0*2-1; d = np.hypot(x, y); sm = lambda t: (lambda q: q*q*(3-2*q))(np.clip(t, 0, 1))
    save(rgba(sm((d*.98-.42)/.98)*.93, 0), "cam/vignette")
    g = r.normal(0, 1, (256, 256)); w = np.zeros((256, 256, 4), np.uint8); w[..., :3] = np.where(g > 0, 255, 0)[..., None]; w[..., 3] = np.clip(np.abs(g)*46, 0, 150); save(Image.fromarray(w, "RGBA"), "cam/grain")
    save(rgba(np.repeat(sm(np.linspace(0, 1, 256))[:, None], 16, 1)), "cam/ramp")
    # light, all centred on the point it comes from
    save(rgba(np.clip(np.exp(-(d*2.1)**2)-.012, 0, 1)), "cam/leak"); save(rgba(np.clip(.65*np.exp(-(d*3.1)**2)+.35*np.exp(-(d*11)**2)-.001, 0, 1)*sm((1-d)*6)), "cam/glow")
    ang = np.arctan2(y, x); beams = np.zeros_like(d)
    for _ in range(34):
        c0, wd, am = r.rand()*2*np.pi-np.pi, .02+r.rand()**2*.13, .3+.7*r.rand(); q = np.abs((ang-c0+np.pi)%(2*np.pi)-np.pi); beams = 1-(1-beams)*(1-am*np.exp(-(q/wd)**2))
    save(rgba(beams*np.clip(1-d, 0, 1)**1.5*sm(d*9)*.8), "cam/rays")
    save(rgba((sm((.96-d)*5.5)*(.36+.5*sm((d-.45)*2.2)))), "cam/ghost")
    # frames: one hole of a film strip, repeated; and the poster
    s, c = surf(64, 64); c.set_source_rgb(.035, .034, .04); c.paint(); c.set_operator(cairo.OPERATOR_CLEAR); rr(c, 17, 14, 30, 36, 6); c.fill(); c.set_operator(cairo.OPERATOR_OVER); rr(c, 17, 14, 30, 36, 6); c.set_source_rgba(.95, .93, .88, .93); c.fill(); save(toim(s), "cam/film")
    n = np.zeros((512, 1024)); 
    for k, a in ((6, .5), (14, .28), (40, .16), (120, .1)): n += a*np.asarray(Image.fromarray((r.rand(k//2+2, k+2)*255).astype(np.uint8)).resize((1024, 512), Image.BICUBIC)).astype(float)/255
    n = (n-n.min())/np.ptp(n); yy, xx = np.mgrid[0:512, 0:1024]; ex = np.minimum(xx, 1023-xx)/1023; ey = np.minimum(yy, 511-yy)/511; edge = np.minimum(ex*1.78, ey); burn = np.exp(-np.clip(edge+(n-.5)*.035, 0, 1)*13)
    col = (np.array(hexc("#d9b983"))*(.78+.34*n)[..., None])*(1-burn[..., None]*.75)+np.array(hexc("#3a1c0b"))*burn[..., None]*.75
    wob = (n-.5)*.012; X, Y = xx/1023, yy/511; inside = np.minimum(np.minimum(X-.27, .73-X)*1.78, np.minimum(Y-.215, .765-Y))+wob*.5; al = sm(-inside*260+.5); rim = np.exp(-np.clip(-inside, 0, 1)*70); col = col*(1-rim[..., None]*.55); al *= sm((edge+wob)*210-.6)
    out = np.dstack([np.clip(col*255, 0, 255), al*255]).astype(np.uint8); save(Image.fromarray(out, "RGBA"), "cam/wanted")
    # the little scene on the filter buttons
    n = 128; q = np.linspace(0, 1, n); sky = np.stack([np.interp(q, [0, .6], [hexc("#7fa6c4")[i], hexc("#f4e9d6")[i]]) for i in range(3)], 1)[:, None].repeat(n, 1)
    for f, amp, b, c0, c1 in [(1.1, .10, .50, "#7f97a8", "#93a9b2"), (1.6, .06, .66, "#5d8a4e", "#3f6b3a"), (.9, .05, .82, "#c49a5c", "#8a6236")]:
        e = b+amp*np.sin(q*2*np.pi*f+f*3); m = np.clip((q[:, None]-e[None])*n, 0, 1)[..., None]; k = np.clip((q[:, None]-e[None])*3, 0, 1)[..., None]; sky = sky*(1-m)+m*(np.array(hexc(c0))*(1-k)+np.array(hexc(c1))*k)
    # one for each filter in CameraLook.lua, worked out as the game will draw it
    import re
    from lupa import lua51
    src = open(os.path.join(ROOT, "Apps", "CameraLook.lua")).read(); T = lua51.LuaRuntime().execute("return "+re.search(r"cam\.FILTERS = (\{.*?\n\})", src, re.S)[1])
    m128, c = surf(128, 128); squircle(c, 1, 1, 126); c.set_source_rgb(1, 1, 1); c.fill(); mask = toim(m128).getchannel("A"); yy, xx = np.mgrid[0:n, 0:n]/(n-1)*2-1; vig = sm((np.hypot(xx, yy)*.98-.42)/.98)[..., None]*.93
    up = sm(1-(q/.62))[:, None, None]; dn = up[::-1]; arr = lambda t: np.array([t[1], t[2], t[3]])
    for f in T.values():
        im = np.clip(np.clip((sky-.5)*(1+(f.contrast or 0)/100)+.5, 0, 1)*arr(f.m)+arr(f.a), 0, 1)
        for t, g in ((f.sky, up), (f.ground, dn)): im = im if t is None else im*(1-g*t[4])+arr(t)*g*t[4]
        if f.band: h = (1-q-f.band[5])[:, None, None]; g = np.where(h > 0, sm(1-h/.36), sm(1+h/.28))*f.band[4]; im = im*(1-g)+arr(f.band)*g
        for t, g in ((f.sun, up), (f.deep, dn)): im = im if t is None else np.clip(im+arr(t)*g, 0, 1)
        im = im*(1-vig*(f.vignette or 0))
        for l in (f.lights.values() if f.lights else ()): e = np.hypot(q[None]-l[4], 1-q[:, None]-l[5])*2/l[6]; im = np.clip(im+arr(l)*np.clip(np.exp(-(e*2.1)**2)-.012, 0, 1)[..., None], 0, 1)
        im = Image.fromarray((im*255).astype(np.uint8), "RGB").convert("RGBA"); im.putalpha(mask); save(im, "cam/f_"+f.id)

# --- glyphs: 24-unit line icons, 64 px cells in one 512 sheet ----------------------------------
def glyphs():
    P = math.pi
    def line(c, *pts):
        c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]
    def gear(c, cx=12, cy=12, r=6.6, k=1.0):
        for i in range(8):
            a = i*P/4; c.save(); c.translate(cx, cy); c.rotate(a); rr(c, -1.7*k, -r-2.7*k, 3.4*k, 4*k, .9*k); c.fill(); c.restore()
        c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.arc(cx, cy, r, 0, 2*P); c.new_sub_path(); c.arc(cx, cy, r*.45, 0, 2*P); c.fill()
    def camera(c):
        c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); rr(c, 2, 6.5, 20, 14, 3.4); c.new_sub_path(); c.arc(12, 13.5, 4.9, 0, 2*P); c.fill()
        c.move_to(7.4, 7); c.line_to(9, 4); c.line_to(15, 4); c.line_to(16.6, 7); c.close_path(); c.fill(); c.arc(12, 13.5, 3.1, 0, 2*P); c.fill()
    def bell(c):
        c.move_to(5, 17); c.curve_to(7, 15, 6.4, 12, 6.6, 10); c.curve_to(7, 6, 9.4, 4.4, 12, 4.4); c.curve_to(14.6, 4.4, 17, 6, 17.4, 10); c.curve_to(17.6, 12, 17, 15, 19, 17); c.close_path(); c.stroke(); c.arc(12, 18.6, 2, .1, P-.1); c.stroke()
    def moon(c): c.arc(12, 12, 8, -P*.38, P*.88+P*.0); c.curve_to(8.5, 13.6, 14.2, 12.4, 14.9, 4.5); c.close_path(); c.fill()
    def sun(c):
        c.arc(12, 12, 4, 0, 7); c.stroke()
        for i in range(8): a = i*P/4; line(c, (12+7*math.cos(a), 12+7*math.sin(a)), (12+9.2*math.cos(a), 12+9.2*math.sin(a))); c.stroke()
    def flip(c):
        c.arc(12, 12, 7.6, P*1.1, P*1.86); c.stroke(); c.arc(12, 12, 7.6, P*.1, P*.86); c.stroke()
        line(c, (19.6, 4.6), (19.2, 9.2), (14.8, 8.4)); c.stroke(); line(c, (4.4, 19.4), (4.8, 14.8), (9.2, 15.6)); c.stroke()
    def st(f): return lambda c: (f(c), c.stroke())
    def timer(c): c.arc(12, 13.4, 7.4, 0, 7); c.stroke(); line(c, (12, 13.4), (12, 9.2)); c.stroke(); line(c, (9.6, 2.8), (14.4, 2.8)); c.stroke()
    def palette(c):
        c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.arc(12, 12, 9, 0, 2*P)
        for x, y in ((8, 9), (12, 7), (16, 9), (8, 14)): c.new_sub_path(); c.arc(x, y, 1.5, 0, 2*P)
        c.fill(); c.set_operator(cairo.OPERATOR_CLEAR); c.arc(16.6, 17, 3.1, 0, 7); c.fill()
    def image(c): rr(c, 3, 4.5, 18, 15, 3); c.stroke(); line(c, (4, 17), (9, 11.5), (13, 15.5), (15.5, 13.2), (20, 17)); c.stroke(); c.arc(15.6, 9, 1.4, 0, 7); c.fill()
    def sound(c): line(c, (3.5, 9.5), (7, 9.5), (11.5, 5.5), (11.5, 18.5), (7, 14.5), (3.5, 14.5)); c.close_path(); c.fill_preserve(); c.stroke(); c.arc(12, 12, 4.4, -.8, .8); c.stroke(); c.arc(12, 12, 8, -.8, .8); c.stroke()
    def trash(c): line(c, (4.5, 7), (19.5, 7)); c.stroke(); line(c, (9, 7), (9.6, 4), (14.4, 4), (15, 7)); c.stroke(); line(c, (6.4, 7), (7.4, 20), (16.6, 20), (17.6, 7)); c.stroke()
    def info(c): c.arc(12, 12, 8.6, 0, 7); c.stroke(); line(c, (12, 11.4), (12, 16.2)); c.stroke(); c.arc(12, 7.9, 1.3, 0, 7); c.fill()
    def grid(c):
        for x in (4, 13.4):
            for y in (4, 13.4): rr(c, x, y, 6.6, 6.6, 1.8); c.fill()
    def lock(c): rr(c, 5, 10.5, 14, 10, 2.6); c.fill(); c.move_to(8, 11); c.line_to(8, 8); c.arc(12, 8, 4, P, 0); c.line_to(16, 11); c.stroke()
    def signal(c):
        for i in range(4): h = 5+i*4.2; rr(c, 2+i*5.3, 20-h, 3.8, h, 1.2); c.fill()
    def battery(c): c.set_line_width(1.4); rr(c, 1.5, 6.5, 19, 11, 3.6); c.stroke(); rr(c, 21.7, 10, 1.5, 4, .75); c.fill()
    def phone(c): rr(c, 6, 2.5, 12, 19, 3); c.stroke(); line(c, (10.6, 18.6), (13.4, 18.6)); c.stroke()
    def share(c): line(c, (12, 15), (12, 3.6)); c.stroke(); line(c, (8, 7.4), (12, 3.6), (16, 7.4)); c.stroke(); line(c, (6, 11), (5, 11), (5, 20.4), (19, 20.4), (19, 11), (18, 11)); c.stroke()
    G = [("back", st(lambda c: line(c, (15, 4.5), (7.5, 12), (15, 19.5)))), ("chevron", st(lambda c: line(c, (9, 5), (16, 12), (9, 19)))), ("close", st(lambda c: (line(c, (6, 6), (18, 18)), line(c, (18, 6), (6, 18))))),
         ("check", st(lambda c: line(c, (5, 12.6), (10, 17.6), (19, 7)))), ("plus", st(lambda c: (line(c, (12, 5), (12, 19)), line(c, (5, 12), (19, 12))))), ("gear", gear), ("camera", camera), ("bell", bell),
         ("moon", moon), ("sun", sun), ("flip", flip), ("timer", timer), ("palette", palette), ("image", image), ("sound", sound), ("trash", trash),
         ("info", info), ("grid", grid), ("lock", lock), ("signal", signal), ("battery", battery), ("phone", phone), ("share", share), ("circle", st(lambda c: c.arc(12, 12, 9.2, 0, 7))), ("coin", lambda c: (c.arc(12, 12, 9, 0, 7), c.stroke(), c.arc(12, 12, 4.6, 0, 7), c.fill())), ("bag", lambda c: (rr(c, 4, 8.5, 16, 12, 3.4), c.fill(), c.arc(12, 8.5, 4, P, 0), c.stroke())), ("shield", lambda c: (c.move_to(12, 2.6), c.line_to(20, 5.6), c.curve_to(20.4, 13, 17.6, 18.4, 12, 21.4), c.curve_to(6.4, 18.4, 3.6, 13, 4, 5.6), c.close_path(), c.fill())), ("star", lambda c: ([(c.line_to if i else c.move_to)(12+(9.6 if i % 2 == 0 else 4.2)*math.sin(i*P/5), 12.6-(9.6 if i % 2 == 0 else 4.2)*math.cos(i*P/5)) for i in range(10)], c.close_path(), c.fill())), ("cloud", lambda c: (c.arc(8, 14.5, 4.6, 0, 7), c.fill(), c.arc(13.4, 11.4, 5.8, 0, 7), c.fill(), c.arc(17.6, 15.2, 3.9, 0, 7), c.fill(), rr(c, 7, 13, 12, 6.1, 3), c.fill())), ("dice", st(lambda c: (rr(c, 4, 4, 16, 16, 4), c.stroke(), [(c.arc(px, py, 1.35, 0, 7), c.fill()) for px, py in ((8.4, 8.4), (15.6, 8.4), (12, 12), (8.4, 15.6), (15.6, 15.6))]))), ("list", st(lambda c: [line(c, (9, y), (20, y)) or line(c, (4, y), (4.4, y)) for y in (6, 12, 18)])), ("text", st(lambda c: (line(c, (5, 7.5), (5, 5), (19, 5), (19, 7.5)), line(c, (12, 5), (12, 19)), line(c, (9, 19), (15, 19)))))]
    G += [("person", lambda c: (c.arc(12, 7.6, 4.3, 0, 7), c.fill(), c.move_to(3.8, 20.6), c.curve_to(3.8, 15.6, 7.2, 13.7, 12, 13.7), c.curve_to(16.8, 13.7, 20.2, 15.6, 20.2, 20.6), c.close_path(), c.fill())),
          ("minus", st(lambda c: line(c, (5, 12), (19, 12))))]
    def wrench(c): # a round head with a slot cut out of it, on a thick handle
        c.translate(12, 12); c.rotate(P/4); c.arc(0, -6, 5.6, 0, 7); c.fill(); rr(c, -2.3, -4, 4.6, 16, 2.3); c.fill()
        c.set_operator(cairo.OPERATOR_CLEAR); c.rectangle(-1.9, -14, 3.8, 9.2); c.fill(); c.arc(0, -5.4, 1.9, 0, P); c.fill()
    def news(c): # a folded newspaper: a big headline, and lines
        c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); rr(c, 2.4, 4, 19.2, 16, 2.8)
        for x, y, w, h in ((5.6, 7.4, 12.8, 2.5), (5.6, 12.4, 5.2, 4.4), (13, 12.4, 5.4, 1.5), (13, 15.3, 5.4, 1.5)): c.new_sub_path(); rr(c, x, y, w, h, .6)
        c.fill()
    def chat(c): rr(c, 2.4, 3.8, 19.2, 13.6, 5); c.fill(); c.move_to(6.4, 15); c.line_to(6, 21.4); c.line_to(13, 16.6); c.close_path(); c.fill()
    def clock(c): c.arc(12, 12, 8.8, 0, 7); c.stroke(); line(c, (12, 7), (12, 12), (15.4, 14)); c.stroke()
    def layers(c): # sheets over each other
        line(c, (12, 3.2), (21, 8), (12, 12.8), (3, 8)); c.close_path(); c.fill_preserve(); c.stroke()
        for y in (12.2, 16.4): line(c, (3, y), (12, y+4.8), (21, y)); c.stroke()
    G += [("wrench", wrench), ("news", news), ("chat", chat), ("clock", clock), ("layers", layers)]
    def cut(c, f): c.save(); c.set_operator(cairo.OPERATOR_CLEAR); f(); c.restore()
    def search(c): c.set_line_width(2.6); c.arc(10.4, 10.4, 6.4, 0, 7); c.stroke(); c.set_line_width(3.4); line(c, (15.6, 15.6), (20, 20)); c.stroke()
    def calendar(c):
        rr(c, 3, 4.6, 18, 16.4, 3.4); c.fill(); c.set_line_width(2.6); line(c, (8, 2.8), (8, 6)); c.stroke(); line(c, (16, 2.8), (16, 6)); c.stroke()
        def holes():
            c.rectangle(5.2, 9.6, 13.6, 1.4); c.fill()
            for x in (6.4, 10.7, 15): rr(c, x, 13.2, 2.7, 2.7, .6); c.fill()
            rr(c, 6.4, 17, 2.7, 1.9, .5); c.fill(); rr(c, 10.7, 17, 2.7, 1.9, .5); c.fill()
        cut(c, holes)
    def hammer(c): # its head across the top of a slanted handle
        c.translate(12, 12); c.rotate(P/4); rr(c, -1.7, -4, 3.4, 15, 1.6); c.fill(); c.move_to(-7.6, -9.4); c.line_to(5, -9.4); c.curve_to(7.4, -9, 8.4, -7.4, 8.8, -5.4); c.line_to(5, -5.8); c.line_to(5, -3.4); c.line_to(-7.6, -3.4); c.close_path(); c.fill()
    def book(c):
        c.move_to(12, 6.4); c.curve_to(9.4, 4.4, 6, 4, 2.4, 4.4); c.line_to(2.4, 18.4); c.curve_to(6, 18, 9.4, 18.4, 12, 20.6); c.curve_to(14.6, 18.4, 18, 18, 21.6, 18.4); c.line_to(21.6, 4.4); c.curve_to(18, 4, 14.6, 4.4, 12, 6.4); c.close_path(); c.fill()
        def holes():
            c.set_line_width(1.5); line(c, (12, 7.6), (12, 19)); c.stroke(); c.set_line_width(1.3)
            for y in (8.4, 11.4, 14.4): line(c, (5, y), (9.4, y+.9)); c.stroke(); line(c, (19, y), (14.6, y+.9)); c.stroke()
        cut(c, holes)
    def target(c): c.set_line_width(2.2); c.arc(12, 12, 9, 0, 7); c.stroke(); c.arc(12, 12, 4.7, 0, 7); c.stroke(); c.arc(12, 12, 1.7, 0, 7); c.fill()
    def flag(c): c.move_to(5, 2.8); c.line_to(19, 2.8); c.line_to(19, 20.8); c.line_to(12, 15.8); c.line_to(5, 20.8); c.close_path(); c.fill(); cut(c, lambda: (c.arc(12, 9, 2.7, 0, 7), c.fill()))
    def eye(c):
        c.move_to(1.8, 12); c.curve_to(6, 4.6, 18, 4.6, 22.2, 12); c.curve_to(18, 19.4, 6, 19.4, 1.8, 12); c.close_path(); c.fill(); cut(c, lambda: (c.arc(12, 12, 4.4, 0, 7), c.fill())); c.save(); c.translate(12, 12); c.scale(.42, 1); c.arc(0, 0, 3.4, 0, 7); c.restore(); c.fill()
    def horseshoe(c):
        c.set_line_width(4.6); c.set_line_cap(0); c.move_to(7.2, 21); c.curve_to(1.6, 12, 4.4, 4.6, 12, 4.6); c.curve_to(19.6, 4.6, 22.4, 12, 16.8, 21); c.stroke()
        rr(c, 4, 18.8, 6, 3, 1); c.fill(); rr(c, 14, 18.8, 6, 3, 1); c.fill()
        cut(c, lambda: [(c.arc(x, y, .85, 0, 7), c.fill()) for x, y in ((5.3, 13), (6.5, 8), (12, 4.8), (17.5, 8), (18.7, 13))])
    def cart(c):
        c.set_line_width(2.3); line(c, (2.4, 4), (5.4, 4), (7.8, 15), (18.4, 15)); c.stroke(); c.move_to(6.2, 6.4); c.line_to(21.4, 6.4); c.line_to(19.2, 13); c.line_to(7.6, 13); c.close_path(); c.fill()
        for x in (9.4, 17): c.arc(x, 19.2, 1.9, 0, 7); c.fill()
    def question(c): c.set_line_width(3); c.move_to(7.4, 8.4); c.curve_to(7.4, 1.6, 17, 1.8, 16.8, 8); c.curve_to(16.6, 11.4, 12, 11.4, 12, 15); c.stroke(); c.arc(12, 20, 2, 0, 7); c.fill()
    def exclaim(c): c.move_to(9, 2.6); c.line_to(15, 2.6); c.line_to(13.6, 14.6); c.line_to(10.4, 14.6); c.close_path(); c.fill_preserve(); c.set_line_width(1); c.stroke(); c.arc(12, 19.6, 2.2, 0, 7); c.fill()
    G += [("search", search), ("calendar", calendar), ("hammer", hammer), ("book", book), ("target", target), ("flag", flag), ("eye", eye), ("horseshoe", horseshoe), ("cart", cart), ("question", question), ("exclaim", exclaim),
          ("down", st(lambda c: line(c, (5, 8.6), (12, 15.6), (19, 8.6)))), ("up", st(lambda c: line(c, (5, 15.4), (12, 8.4), (19, 15.4))))]
    s, c = surf(512, 512)
    for i, (n, f) in enumerate(G):
        c.save(); c.translate(i % 8*64+4, i//8*64+4); c.scale(56/24, 56/24); c.rectangle(-1, -1, 26, 26); c.clip(); c.push_group()
        c.set_source_rgb(1, 1, 1); c.set_line_width(2.1); c.set_line_cap(1); c.set_line_join(1); f(c); c.pop_group_to_source(); c.paint(); c.restore()
    save(toim(s), "glyphs"); return dict(G), [n for n, _ in G]

def icon(name, top, bot, draw, root=OUT):
    s, c = surf(128, 128); squircle(c, 1, 1, 126); c.set_source(lin(0, 0, 0, 128, [(0, top), (1, bot)])); c.fill()
    c.push_group(); c.set_source_rgb(1, 1, 1); draw(c); c.pop_group_to_source(); c.paint()
    squircle(c, 2, 2, 124); c.set_source(lin(0, 0, 0, 128, [(0, "#ffffff", .38), (.35, "#ffffff", .04), (1, "#000000", .12)])); c.set_line_width(2); c.stroke(); save(toim(s), name, root)

if __name__ == "__main__":
    shapes(); handsets(); wallpapers(); camera_layers(); g, names = glyphs()
    def big(n, k=3.2):
        def d(c): c.translate(64-12*k, 64-12*k); c.scale(k, k); c.set_line_width(2.1); c.set_line_cap(1); c.set_line_join(1); g[n](c)
        return d
    icon("app/settings", "#8d93a3", "#4a4f5e", big("gear", 3.5)); icon("app/camera", "#ffb45e", "#f0603f", big("camera")); icon("app/generic", "#6f7f98", "#3c475c", big("grid"))
    # Media/icon.tga is the glass one now, and not made here
    # icon("icon", "#8576ff", "#4a37c9", big("phone", 3.7))
    def errands(c):
        c.set_line_cap(1); c.set_line_join(1)
        for i, y in enumerate((40, 64, 88)):
            c.set_line_width(7); c.set_source_rgba(1, 1, 1, .55 if i < 2 else 1); c.move_to(60, y); c.line_to(98, y); c.stroke(); c.set_source_rgb(1, 1, 1)
            if i < 2: c.set_line_width(6); c.move_to(28, y); c.line_to(35, y+7); c.line_to(47, y-8); c.stroke()
            else: c.set_line_width(5); c.arc(37, y, 8, 0, 7); c.stroke()
    icon("icon", "#3fd0a4", "#138a77", errands, os.path.join(ROOT, "examples", "WoWMobile_Errands"))
    print("glyph order:", " ".join(names))
