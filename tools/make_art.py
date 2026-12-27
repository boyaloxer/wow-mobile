"""Draws every WoW Mobile texture from scratch. Run: python3 tools/make_art.py  (needs pillow, numpy, cairocffi)"""
import math, os
import numpy as np, cairocffi as cairo
from PIL import Image, ImageFilter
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

# --- the handset: a nine-slice, 64 px corners drawn from 160/512 of the picture ----------------
def handset():
    s, c = surf(512, 512); k = 2.5; R = 56*k
    def ring(inset, col):
        i = inset*k; rr(c, i, i, 512-2*i, 512-2*i, R-i); c.set_source(col) if hasattr(col, "add_color_stop_rgba") else c.set_source_rgb(*hexc(col)); c.fill()
    ring(0.4, lin(0, 0, 0, 512, [(0, "#54575f"), (.5, "#30323a"), (1, "#1c1d22")]))
    ring(1.2, lin(0, 0, 0, 512, [(0, "#e9ebf0"), (.3, "#a5a9b4"), (.7, "#7d818d"), (1, "#5a5d68")]))
    ring(2.2, lin(0, 0, 0, 512, [(0, "#a9adb8"), (.45, "#7a7e8a"), (1, "#4b4e58")]))
    ring(3.6, lin(0, 0, 0, 512, [(0, "#6b6f7a"), (1, "#33353d")]))
    ring(4.3, "#050507"); ring(5.2, "#0c0d11"); ring(6.2, "#020203")
    i = 12*k; c.set_operator(cairo.OPERATOR_CLEAR); rr(c, i, i, 512-2*i, 512-2*i, R-i); c.fill()
    c.set_operator(cairo.OPERATOR_OVER); rr(c, i-.8, i-.8, 512-2*i+1.6, 512-2*i+1.6, R-i); c.set_line_width(1.2); c.set_source_rgba(1, 1, 1, .07); c.stroke()
    save(toim(s), "handset")
    s, c = surf(16, 64); rr(c, 0, 0, 16, 64, 5)
    c.set_source(lin(0, 0, 16, 0, [(0, "#3a3c44"), (.35, "#b4b8c3"), (.7, "#7f838f"), (1, "#4a4d57")])); c.fill(); save(toim(s), "sidekey")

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
    s, c = surf(W, H); c.scale(W/360, H/760); rr(c, 0, 0, 360, 760, 45); c.set_source_rgb(1, 1, 1); c.fill(); mask = toim(s).getchannel("A")
    r = np.random.RandomState(1)
    def out(img, name):
        img = np.clip(img*255 + r.rand(H, W, 1)*1.6-.8, 0, 255).astype(np.uint8); im = Image.fromarray(img, "RGB").convert("RGBA"); im.putalpha(mask); save(im, "wall/"+name)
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
    y, x = np.mgrid[0:512, 0:512]/511.0*2-1; d = np.sqrt((x*.98)**2+(y*.98)**2)
    v = np.zeros((512, 512, 4), np.uint8); r = np.random.RandomState(2); t = np.clip((d-.42)/.98, 0, 1); t = t*t*(3-2*t)
    v[..., 3] = np.clip(t*238+r.rand(512, 512)-.5, 0, 255); save(Image.fromarray(v, "RGBA"), "cam/vignette")
    g = r.normal(0, 1, (256, 256)); w = np.zeros((256, 256, 4), np.uint8); w[..., :3] = np.where(g > 0, 255, 0)[..., None]; w[..., 3] = np.clip(np.abs(g)*46, 0, 150); save(Image.fromarray(w, "RGBA"), "cam/grain")
    y, x = np.mgrid[0:512, 0:512]/511.0; L = np.zeros((512, 512, 3))
    for cx, cy, sx, sy, col, a in [(1.05, .1, .45, .55, "#ff8a3c", .85), (1.0, .55, .22, .5, "#ff4d4d", .45), (-.05, .95, .3, .35, "#ffb45e", .4)]:
        L += np.exp(-((x-cx)/sx)**2-((y-cy)/sy)**2)[..., None]*a*np.array(hexc(col))
    L = np.clip(L*255+r.rand(512, 512, 1)-.5, 0, 255).astype(np.uint8); save(Image.fromarray(L, "RGB").convert("RGBA"), "cam/light")
    # the little scene on the filter buttons
    n = 128; q = np.linspace(0, 1, n); sky = np.stack([np.interp(q, [0, .6], [hexc("#4a8fd0")[i], hexc("#cfe6ee")[i]]) for i in range(3)], 1)[:, None].repeat(n, 1)
    for f, amp, b, c0, c1 in [(1.1, .10, .50, "#7f97a8", "#93a9b2"), (1.6, .06, .66, "#5d8a4e", "#3f6b3a"), (.9, .05, .82, "#c49a5c", "#8a6236")]:
        e = b+amp*np.sin(q*2*np.pi*f+f*3); m = np.clip((q[:, None]-e[None])*n, 0, 1)[..., None]; k = np.clip((q[:, None]-e[None])*3, 0, 1)[..., None]; sky = sky*(1-m)+m*(np.array(hexc(c0))*(1-k)+np.array(hexc(c1))*k)
    save(Image.fromarray((sky*255).astype(np.uint8), "RGB").convert("RGBA"), "cam/sample")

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
    def battery(c): c.set_line_width(1.5); rr(c, 1.5, 6.5, 19, 11, 3.2); c.stroke(); rr(c, 21.6, 10, 1.6, 4, .8); c.fill()
    def phone(c): rr(c, 6, 2.5, 12, 19, 3); c.stroke(); line(c, (10.6, 18.6), (13.4, 18.6)); c.stroke()
    def share(c): line(c, (12, 15), (12, 3.6)); c.stroke(); line(c, (8, 7.4), (12, 3.6), (16, 7.4)); c.stroke(); line(c, (6, 11), (5, 11), (5, 20.4), (19, 20.4), (19, 11), (18, 11)); c.stroke()
    G = [("back", st(lambda c: line(c, (15, 4.5), (7.5, 12), (15, 19.5)))), ("chevron", st(lambda c: line(c, (9, 5), (16, 12), (9, 19)))), ("close", st(lambda c: (line(c, (6, 6), (18, 18)), line(c, (18, 6), (6, 18))))),
         ("check", st(lambda c: line(c, (5, 12.6), (10, 17.6), (19, 7)))), ("plus", st(lambda c: (line(c, (12, 5), (12, 19)), line(c, (5, 12), (19, 12))))), ("gear", gear), ("camera", camera), ("bell", bell),
         ("moon", moon), ("sun", sun), ("flip", flip), ("timer", timer), ("palette", palette), ("image", image), ("sound", sound), ("trash", trash),
         ("info", info), ("grid", grid), ("lock", lock), ("signal", signal), ("battery", battery), ("phone", phone), ("share", share), ("list", st(lambda c: [line(c, (9, y), (20, y)) or line(c, (4, y), (4.4, y)) for y in (6, 12, 18)]))]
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
    shapes(); handset(); wallpapers(); camera_layers(); g, names = glyphs()
    def big(n, k=3.2):
        def d(c): c.translate(64-12*k, 64-12*k); c.scale(k, k); c.set_line_width(2.1); c.set_line_cap(1); c.set_line_join(1); g[n](c)
        return d
    icon("app/settings", "#8d93a3", "#4a4f5e", big("gear", 3.5)); icon("app/camera", "#ffb45e", "#f0603f", big("camera")); icon("app/generic", "#6f7f98", "#3c475c", big("grid"))
    icon("icon", "#8576ff", "#4a37c9", big("phone", 3.7))
    def errands(c):
        c.set_line_cap(1); c.set_line_join(1)
        for i, y in enumerate((40, 64, 88)):
            c.set_line_width(7); c.set_source_rgba(1, 1, 1, .55 if i < 2 else 1); c.move_to(60, y); c.line_to(98, y); c.stroke(); c.set_source_rgb(1, 1, 1)
            if i < 2: c.set_line_width(6); c.move_to(28, y); c.line_to(35, y+7); c.line_to(47, y-8); c.stroke()
            else: c.set_line_width(5); c.arc(37, y, 8, 0, 7); c.stroke()
    icon("icon", "#3fd0a4", "#138a77", errands, os.path.join(ROOT, "examples", "WoWMobile_Errands"))
    print("glyph order:", " ".join(names))
