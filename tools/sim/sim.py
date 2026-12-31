# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Runs the addons in a simulated WoW client. python3 tools/sim/sim.py [folder for screenshots]"""
import os, sys, functools, numpy as np
from lupa import lua51
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.join(HERE, "..", "..")
PLACES = {"WoWMobile": REPO, "WoWMobile_Errands": os.path.join(REPO, "examples", "WoWMobile_Errands")}
if os.environ.get("WOWICONS"): PLACES["Interface"] = os.environ["WOWICONS"] # stand-ins for the game's own pictures: <folder>/Icons/<name>.tga
FONTS = os.path.join(REPO, "Media", "fonts")
@functools.lru_cache(None)
def font(name, px): # a file as the game names it; the game's own fonts aren't here
    return ImageFont.truetype(disk(name) if name and "AddOns" in name else f"{FONTS}/Inter-Regular.ttf", px)
@functools.lru_cache(None)
def step(name, px, ch): return int(np.ceil(font(name, 2048).getlength(ch) * px / 2048 - 1e-6))
def steps(name, px, s): return [step(name, px, ch) for ch in s] # as the game does it (measured in a screenshot): whole dots, each letter rounded up
def disk(p):
    p = p.replace("\\", "/").split("AddOns/")[-1]; a, p = p.split("/", 1); p = os.path.join(PLACES[a], p)
    return p if os.path.splitext(p)[1] else p + ".tga"
@functools.lru_cache(None)
def tex(p): return Image.open(disk(p)).convert("RGBA")

def sample(im, size, box, black=False):
    """As a graphics card shrinks a picture without smaller copies of it: from its four nearest dots, whatever lies between.
    black: outside the picture there is nothing (a mask), and its outermost half dot runs out into that."""
    a = np.asarray(im).astype(np.float32); H, W = a.shape[:2]; w, h = size
    x = (np.arange(w) + .5) / w * (box[2] - box[0]) + box[0] - .5; y = (np.arange(h) + .5) / h * (box[3] - box[1]) + box[1] - .5
    if black: a = np.pad(a, ((1, 1), (1, 1)) + ((0, 0),) * (a.ndim - 2)); x, y = np.clip(x + 1, 0, W + 1), np.clip(y + 1, 0, H + 1); H, W = H + 2, W + 2
    else: x, y = np.clip(x, 0, W - 1), np.clip(y, 0, H - 1)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int); x1, y1 = np.minimum(x0 + 1, W - 1), np.minimum(y0 + 1, H - 1); s = (1, -1) + (1,) * (a.ndim - 2); t = (-1, 1) + (1,) * (a.ndim - 2)
    fx, fy = (x - x0).reshape(s), (y - y0).reshape(t)
    v = (a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx) * (1 - fy) + (a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx) * fy
    return v

class Sim:
    def __init__(self, saved=None, addons=("WoWMobile", "WoWMobile_Errands")):
        self.addons, self.extra = addons, None
        self.lua = L = lua51.LuaRuntime(unpack_returned_tuples=True)
        dots = 1080 * .8 / 784; measure = lambda s, size, w: sum(steps(w, max(1, round(size * dots)), s)) / dots
        L.eval("function(s, m) assert(loadstring(s, '@wow.lua'))(m) end")(open(f"{HERE}/wow.lua").read(), measure)
        if saved: L.execute(saved)
        for a in addons: self.load(a)
        L.execute("SIM.fire('PLAYER_LOGIN') SIM.go(.2)")
    def load(self, addon):
        toc = [l.strip().replace("\\", "/") for l in open(f"{PLACES[addon]}/{addon}.toc")]
        run = self.lua.eval("function(src, name, addon, ns) local f = assert(loadstring(src, name)) f(addon, ns) end"); ns = self.lua.table()
        if addon == "WoWMobile": self.lua.globals().P = ns
        for f in toc:
            if f.endswith(".lua"): run(open(f"{PLACES[addon]}/{f}", encoding="utf8").read(), f"@{addon}/{f}", addon, ns)
        if addon == "WoWMobile" and os.environ.get("STYLE"): self.lua.execute(f"P.ACCOUNT_KEYS.style='{os.environ['STYLE']}'") # what a new player gets
        if addon == "WoWMobile" and os.environ.get("WALL"): self.lua.execute(f"P.ACCOUNT_KEYS.wallpaper='{os.environ['WALL']}'")
        self.lua.execute(f"SIM.fire('ADDON_LOADED', '{addon}')")
    def reload(self, *addons, login=False): # logs out, writes the saved data and starts the game anew with it
        self.lua.execute("SIM.fire('PLAYER_LOGOUT')")
        text = self.lua.eval('''(function() local function w(v) if type(v)=="table" then local o={} for k,x in pairs(v) do o[#o+1]="["..w(k).."]="..w(x) end return "{"..table.concat(o,",").."}" end return type(v)=="string" and ("%q"):format(v) or tostring(v) end return w(WoWMobileDB) end)()''')
        s = Sim(saved=(self.extra or "") + " WoWMobileDB=" + text, addons=addons or self.addons); s.do(f"SIM.go(.1) SIM.fire('PLAYER_ENTERING_WORLD',{str(login).lower()},{str(not login).lower()}) SIM.go(.3)"); return s
    def do(self, code): return self.lua.execute(code)
    def errors(self): return list(self.lua.eval("SIM.errors").values()) + [f"{e['app']}: {e['where']}: {e['text']}" for e in self.lua.eval("P.errors").values()]
    def shot(self, name, out, crop=True, k=float(os.environ.get("K", 1.40625)), back=None, draws=None):
        W, H = int(self.lua.eval('SIM.w')*k), int(self.lua.eval('SIM.h')*k)
        if back is None:
            y = np.linspace(0, 1, H)[:, None, None]; bg = np.array([96, 124, 130])*(1-y)+np.array([62, 74, 52])*y; back = Image.fromarray(np.repeat(bg, W, 1).astype(np.uint8)).convert("RGBA")
        im = back.copy()
        for d in (draws or self.lua.eval("SIM.draws()")).values():
            l, t, r, b = d["l"]*k, H-d["t"]*k, d["r"]*k, H-d["b"]*k; a = d["a"]; c = [d["c"][i] for i in (1, 2, 3)]
            cl = d["clip"]; box = (cl[1]*k, H-cl[4]*k, cl[3]*k, H-cl[2]*k) if cl else (0, 0, W, H)
            if d["kind"] == "Line":
                import cairocffi as ca
                x0, y0, x1, y1 = d["x0"]*k, H-d["y0"]*k, d["x1"]*k, H-d["y1"]*k; th = d["th"]*d["s"]*k; ox, oy = int(min(x0, x1)-th-2), int(min(y0, y1)-th-2)
                sf = ca.ImageSurface(ca.FORMAT_A8, int(abs(x1-x0)+2*th+6), int(abs(y1-y0)+2*th+6)); q = ca.Context(sf); q.set_line_width(th); q.move_to(x0-ox, y0-oy); q.line_to(x1-ox, y1-oy); q.stroke(); sf.flush()
                m = np.frombuffer(sf.get_data(), np.uint8).reshape(sf.get_height(), sf.get_stride())[:, :sf.get_width()]
                lay = Image.new("RGBA", (m.shape[1], m.shape[0]), tuple(int(v*255) for v in c)+(255,)); lay.putalpha(Image.fromarray(m.copy())); pos = (ox, oy)
            elif d["kind"] == "FontString":
                px = d["size"]*d["s"]*k; px = max(1, round(px)); f = font(d["font"], px)
                high = px*1.2 + (d["spacing"] or 0)*d["s"]*k; lines = list(d["lines"].values())
                y = (t+b)/2 - (len(lines)*high-(d["spacing"] or 0)*d["s"]*k)/2
                lay = Image.new("RGBA", (max(1, int(r-l)+80), max(1, int(len(lines)*high)+40)), tuple(int(v*255) for v in c)+(0,)); dr = ImageDraw.Draw(lay)
                for i, s in enumerate(lines):
                    ws = steps(d["font"], px, s); lw = sum(ws); x = 40+((r-l-lw) if d["justify"] == "RIGHT" else (r-l-lw)/2 if d["justify"] == "CENTER" else 0)
                    x = round(x)
                    for ch, q in zip(s, ws): dr.text((x, 20+i*high+px*.6), ch, font=f, anchor="lm", fill=tuple(int(v*255) for v in c)+(255,)); x += q
                pos = (int(l)-40, int(round(y))-20)
            else:
                x0, y0, x1, y1 = round(l), round(t), round(r), round(b)
                if x1 <= x0 or y1 <= y0: continue
                size = (x1-x0, y1-y0); p = d["file"]
                if not isinstance(p, str) or "AddOns" not in p and not ("Interface" in PLACES and p.startswith("Interface\\Icons") and os.path.exists(disk(p))): lay = Image.new("RGBA", size, "white")
                else:
                    s = tex(p)
                    tc = [d["tc"][i] for i in (1, 2, 3, 4)]
                    if max(tc) > 1.001 or min(tc) < -.001: # repeats
                        a, c0 = np.floor(min(tc[:2])), np.floor(min(tc[2:])); tc = [tc[0]-a, tc[1]-a, tc[2]-c0, tc[3]-c0]
                        nx, ny = int(np.ceil(max(tc[:2])))+1, int(np.ceil(max(tc[2:])))+1; s2 = Image.new("RGBA", (s.width*nx, s.height*ny)); [s2.paste(s, (gx*s.width, gy*s.height)) for gx in range(nx) for gy in range(ny)]; tc = [tc[0]/nx, tc[1]/nx, tc[2]/ny, tc[3]/ny]; s = s2
                    if tc[2] > tc[3]: s = s.transpose(Image.FLIP_TOP_BOTTOM); tc[2:] = [1-tc[2], 1-tc[3]]
                    lay = Image.fromarray(sample(s, size, (tc[0]*s.width, tc[2]*s.height, tc[1]*s.width, tc[3]*s.height)).round().astype(np.uint8), "RGBA")
                if d["mask"]:
                    m = tex(d["mask"]).getchannel("A") if "AddOns" in d["mask"] else Image.new("L", (8, 8), 255); q = [d["mr"][i]*k for i in (1, 2, 3, 4)]; q = (q[0], H-q[3], q[2], H-q[1]); kx, ky = m.width/max(q[2]-q[0], 1e-3), m.height/max(q[3]-q[1], 1e-3)
                    cut = sample(m, size, ((x0-q[0])*kx, (y0-q[1])*ky, (x1-q[0])*kx, (y1-q[1])*ky), d["mw"] != "CLAMP"); lay.putalpha(Image.fromarray((np.asarray(lay)[..., 3].astype(float)*cut/255).astype(np.uint8)))
                arr = np.asarray(lay).astype(float)
                if d["gray"]: arr[..., :3] = (arr[..., :3] @ [.3, .59, .11])[..., None]
                arr[..., :3] *= c; lay = Image.fromarray(arr.astype(np.uint8), "RGBA"); pos = (x0, y0)
                if d["rot"]: lay = lay.rotate(np.degrees(d["rot"]), Image.BICUBIC, expand=True); pos = ((x0+x1-lay.width)//2, (y0+y1-lay.height)//2)
            if d["blend"] in ("MOD", "ADD"):
                if lay.width*lay.height > 9e6 and (pos[0] < 0 or pos[1] < 0): q = (max(0, -pos[0]), max(0, -pos[1]), min(lay.width, W-pos[0]), min(lay.height, H-pos[1])); lay = lay.crop(q); pos = (pos[0]+q[0], pos[1]+q[1])
                under = np.asarray(im.crop((pos[0], pos[1], pos[0]+lay.width, pos[1]+lay.height)).convert("RGB")).astype(float); src = np.asarray(lay).astype(float)
                res = under*src[..., :3]/255 if d["blend"] == "MOD" else under+src[..., :3]*src[..., 3:]/255*a
                lay = Image.fromarray(np.clip(res, 0, 255).astype(np.uint8), "RGB").convert("RGBA"); a = 1
            cx0, cy0, cx1, cy1 = max(pos[0], round(box[0]), 0), max(pos[1], round(box[1]), 0), min(pos[0]+lay.width, round(box[2]), W), min(pos[1]+lay.height, round(box[3]), H)
            if cx1 <= cx0 or cy1 <= cy0: continue
            lay = lay.crop((cx0-pos[0], cy0-pos[1], cx1-pos[0], cy1-pos[1]))
            if a < 1: lay.putalpha(lay.getchannel("A").point(lambda v: int(v*a)))
            im.alpha_composite(lay, (cx0, cy0))
        if crop:
            x, y = self.lua.eval("WoWMobilePhone:GetCenter()"); s = self.lua.eval("WoWMobilePhone:GetScale()"); x, y = x*s*k, H-y*s*k; w, h = (self.lua.eval("P.W")/2+42)*s*k, 470*s*k
            im = im.crop((int(x-w), int(max(0, y-h)), int(x+w), int(min(H, y+h))))
        os.makedirs(out, exist_ok=True); im.convert("RGB").save(f"{out}/{name}.png"); return im
