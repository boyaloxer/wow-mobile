"""Makes tiles and the sheets of STYLE.md from the drawings in svg/.  (needs pillow and rsvg-convert)
  python3 make_icons.py tile svg/market.svg teal market.tga [round]   one icon; a color of icons.json or #rrggbb; round: with round corners, for an addon's own Icon.tga
  python3 make_icons.py sheets                                         style-icons.png and style-rules.png, after a new line in icons.json"""
import io, json, os, re, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); DATA = json.load(open(os.path.join(HERE, "icons.json"))); COLORS = DATA["colors"]
LIGHT, DARK, PAGE, GRAY = "#f4f5f3", "#14161a", "#f4f1ea", "#77746f"
ROOM = 20 / 136         # empty space on every side
CORNER = .24            # radius of the corners

def color(c): return COLORS.get(c, c)
def ink(c): r, g, b = (int(color(c)[i:i + 2], 16) for i in (1, 3, 5)); return DARK if .3 * r + .59 * g + .11 * b > 140 else LIGHT
def drawing(svg, size): # how much of each pixel the shape covers; a drawing is 96 x 96 with 20 around it
    s = open(os.path.join(HERE, svg)).read(); s = re.sub(r'(<svg[^>]*?) width="[^"]*" height="[^"]*" viewBox="[^"]*"', rf'\1 width="{size}" height="{size}" viewBox="-20 -20 136 136"', s, count=1)
    return Image.open(io.BytesIO(subprocess.run(["rsvg-convert"], input=s.encode(), capture_output=True, check=True).stdout)).convert("RGBA").getchannel("A")
def tile(svg, c, size, corners=True):
    k = 4 if size < 200 else 2; z = size * k; out = Image.new("RGBA", (z, z), color(c)); m = drawing(svg, z)
    out.paste(Image.new("RGBA", (z, z), ink(c)), (0, 0), m); out = out.resize((size, size), Image.LANCZOS)
    if corners: a = Image.new("L", (size * 4,) * 2); ImageDraw.Draw(a).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), size * 4 * CORNER, fill=255); out.putalpha(a.resize((size, size), Image.LANCZOS))
    return out
def font(w, s): return ImageFont.truetype(os.path.join(HERE, "..", "Media", "fonts", f"Inter-{w}.ttf"), s)
def wrap(d, text, f, width):
    lines = [""]
    for w in text.split():
        t = (lines[-1] + " " + w).strip()
        if d.textlength(t, font=f) > width and lines[-1]: lines.append(w)
        else: lines[-1] = t
    return lines

def icons():
    groups = []; [groups.append(i["group"]) for i in DATA["icons"] if i["group"] not in groups]; W, M = 1800, 70; y = 190; todo = []
    for g in groups:
        L = [i for i in DATA["icons"] if i["group"] == g]; big = any("idea" in i for i in L); cols, z = (5, 190) if big else (10, 112); step = (W - 2 * M) / cols; todo.append(("h", g, M, y)); y += 62; row = z + (118 if big else 74)
        for n, i in enumerate(L): todo.append(("i", i, M + n % cols * step, y + n // cols * row, z, step))
        y += (len(L) + cols - 1) // cols * row + 46
    im = Image.new("RGB", (W, y + 10), PAGE); d = ImageDraw.Draw(im); d.text((M, 58), "Our icons", font=font("Bold", 64), fill=DARK)
    for t in todo:
        if t[0] == "h": d.text((t[2], t[3]), t[1], font=font("Bold", 30), fill=DARK); d.line((M, t[3] + 46, W - M, t[3] + 46), fill=DARK, width=2); continue
        _, i, x, y0, z, step = t; p = tile(f"svg/{i['file']}.svg", i["color"], z); im.paste(p, (round(x), round(y0)), p); big = z > 150
        d.text((x, y0 + z + 10), i["name"], font=font("SemiBold", 21 if big else 17), fill=DARK); y1 = y0 + z + (38 if big else 32)
        if "idea" in i:
            for l in wrap(d, i["idea"], font("Regular", 17), step - 34)[:3]: d.text((x, y1), l, font=font("Regular", 17), fill=GRAY); y1 += 21
        else: d.text((x, y1), color(i["color"]), font=font("Regular", 14), fill=GRAY)
    im.save(os.path.join(HERE, "style-icons.png"), optimize=True)

def rules():
    W, M = 1800, 70; im = Image.new("RGB", (W, 1830), PAGE); d = ImageDraw.Draw(im); H = lambda t, y: (d.text((M, y), t, font=font("Bold", 30), fill=DARK), d.line((M, y + 46, W - M, y + 46), fill=DARK, width=2)); T = lambda t, x, y, w=520, s=20, f="Regular", c=GRAY: [d.text((x, y + k * (s + 7)), l, font=font(f, s), fill=c) for k, l in enumerate(wrap(d, t, font(f, s), w))]
    def put(svg, c, size, x, y): p = tile(svg, c, size); im.paste(p, (x, y), p)
    d.text((M, 58), "How they are made", font=font("Bold", 64), fill=DARK)
    H("Colors", 190); w = (W - 2 * M - 8 * 16) / 9
    for n, (k, c) in enumerate(COLORS.items()): x = M + n * (w + 16); d.rounded_rectangle((x, 262, x + w, 262 + 120), 18, fill=c); d.text((x + 14, 278), "Aa", font=font("Bold", 30), fill=ink(c)); d.text((x, 394), k.capitalize(), font=font("SemiBold", 20), fill=DARK); d.text((x, 421), c, font=font("Regular", 17), fill=GRAY)
    H("Measures", 500); z = 360; x, y = M, 576; put("svg/poisonvendor.svg", "#4b7d2e", z, x, y); r = round(z * ROOM); d.rectangle((x + r, y + r, x + z - r, y + z - r), outline="#ffd94a", width=2)
    X = x + z + 50
    for k, (a, b) in enumerate((("Room", "The yellow line: 15% from every side. The drawing stays inside it; only a tip may stick out."), ("Corners", "24% of the width. On the phone the phone rounds them, so tiles for it are square."), ("Lines", "What matters is about 6% of the width or thicker. Small cuts, like the teeth, may be thinner if it also works without them."), ("Ink", "#f4f5f3, nearly white. On amber it is #14161a, nearly black."))): d.text((X, y + k * 92), a, font=font("SemiBold", 22), fill=DARK); T(b, X + 110, y + 1 + k * 92, 500)
    X = 1190; d.text((X, y), "Look at it small", font=font("SemiBold", 22), fill=DARK); xx = X
    for s in (128, 64, 36, 22): put("svg/poisonvendor.svg", "#4b7d2e", s, xx, y + 40); put("svg/market.svg", "teal", s, xx, y + 190); d.text((xx, y + 332), str(s), font=font("Regular", 17), fill=GRAY); xx += s + 34
    H("Like this", 1000)
    for n, (f, c, a, b) in enumerate((("market", "teal", "One thing, one idea", "A coin that is also a chart. You need no words for it."), ("goodriddance", "#4a5568", "Funny beats clever", "What is thrown away here is a fish. Everybody gets it."), ("layers", "green", "The shape tells it", "Solid, seen from the side or the front, with what it does cut out of it."), ("service-buffs", "amber", "The diamond", "Many carry this small cut. It is the dot of the mark on WoW Mobile's own icon."))): x = M + n * 420; put(f"svg/{f}.svg", c, 190, x, 1072); d.text((x, 1276), a, font=font("SemiBold", 21), fill=DARK); T(b, x, 1306, 380, 18)
    H("Not like this", 1410)
    for n, (f, c, a, b) in enumerate((("battery", "#8e2f2b", "Looks like something else", "Meant as a cast that is cut short. Everybody sees a battery."), ("boot", "#8e2f2b", "The wrong thing in the middle", "KickScope aims at the spell, not at the boot. The picture has to say what the addon does."), ("sheep", "#8e2f2b", "Too much for a small one", "Nice when it is big. At 22 pixels it is a white blot."))): x = M + n * 560; put(f"mockups/style/{f}.svg", c, 190, x, 1482); put(f"mockups/style/{f}.svg", c, 36, x + 210, 1482); put(f"mockups/style/{f}.svg", c, 22, x + 210, 1530); d.text((x, 1686), a, font=font("SemiBold", 21), fill=DARK); T(b, x, 1716, 500, 18)
    im.save(os.path.join(HERE, "style-rules.png"), optimize=True)

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["sheets"]: icons(); rules()
    elif a[:1] == ["tile"] and len(a) > 3: tile(os.path.abspath(a[1]), a[2], 128, "round" in a).save(a[3])
    else: print(__doc__)
