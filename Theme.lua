-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Theme: colours, type and the drawing pieces. Anything painted with a named colour follows theme changes by itself.
local _, P = ...

P.THEMES = {
	dark = { bg = { .043, .047, .063 }, surface = { .098, .106, .133 }, raised = { .157, .169, .208 }, line = { 1, 1, 1, .08 },
		text = { .955, .96, .975 }, sub = { .62, .645, .7 }, faint = { .42, .445, .5 } },
	light = { bg = { .945, .949, .965 }, surface = { 1, 1, 1 }, raised = { .89, .9, .927 }, line = { 0, 0, 0, .08 },
		text = { .078, .086, .106 }, sub = { .37, .4, .46 }, faint = { .6, .62, .67 } },
}
P.ACCENTS = { violet = { .487, .425, 1 }, blue = { .2, .5, 1 }, teal = { .08, .66, .6 }, coral = { .96, .38, .31 }, gold = { .8, .55, .09 } }
P.ACCENT_ORDER = { "violet", "blue", "teal", "coral", "gold" }
P.WALLPAPERS = { "water", "chrome", "midnight", "bloom", "print", "dusk", "aurora", "tide", "graphite", "brass", "slate", "sand" }
local FIXED = { white = { 1, 1, 1 }, black = { 0, 0, 0 }, danger = { .97, .33, .31 }, good = { .16, .74, .46 }, warn = { .96, .68, .2 }, on = { 1, 1, 1 }, ink = { 1, 1, 1 }, up = { .16, .74, .46 }, down = { .97, .33, .31 }, glass = { .06, .06, .09, .55 } }

-- With the Glass look the same names mean the colours of the wallpaper (WallLooks.lua). Two or three, and no more: what rises, is good
-- or needs a look is the main colour. What falls is a soft red, the one exception: a loss has to be seen. surface and raised are glass: they let the page through.
local named = {}
local function mix(a, b, k) return { P.Lerp(a[1], b[1], k), P.Lerp(a[2], b[2], k), P.Lerp(a[3], b[3], k) } end
local function glassNames(look)
	local n = named[look]
	if n then return n end
	local ink, back, cover = look.ink, look.back, look.cover
	local light = ink[1] < .5 -- a light wallpaper with dark words
	local function thin(c, a) return { c[1], c[2], c[3], a } end
	n = { text = ink, ink = ink, sub = mix(ink, back, .2), faint = mix(ink, back, .42), line = thin(ink, .13), bg = cover, back = back,
		down = light and { .68, .05, .16 } or { 1, .6, .56 },
		surface = light and { 1, 1, 1, .3 } or thin(cover, .3), raised = light and thin(ink, .07) or thin(ink, .09), clear = light and { 1, 1, 1, .36 } or thin(ink, .09), well = light and thin(ink, .07) or thin(cover, .34),
		accent = look.acc, on = look.on, print = look.mark or look.hi, -- mark: on pages, where it can have more colour
		 good = look.mark or look.hi, warn = look.mark or look.hi, up = look.mark or look.hi, danger = { .72, .2, .19 }, alarm = light and { .62, .1, .08 } or { 1, .64, .59 } }
	named[look] = n
	return n
end
P.dress = nil -- a function that gives the look for what is made meanwhile, when it isn't the home screen's wallpaper's
function P.Dressed(look, fn, ...)
	local was = P.dress
	P.dress = look
	local r = fn(...)
	P.dress = was
	return r
end

-- P.Rgba("text", alpha) or P.Rgba({ r, g, b, a }, alpha) -> r, g, b, a
function P.Rgba(c, alpha, dress)
	if type(c) ~= "table" then
		local db = P.db or P.ACCOUNT_KEYS
		if P.db and P.IsGlass() then
			dress = dress or P.dress
			c = glassNames(dress and dress() or P.WallLook())[c] or c
			if type(c) == "table" then return c[1], c[2], c[3], alpha or c[4] or 1 end
		end
		if c == "print" then c = "accent" elseif c == "alarm" then c = "danger" elseif c == "well" or c == "clear" then c = "raised" elseif c == "back" then c = "bg" end
		if c == "accent" then c = P.ACCENTS[db.accent] or P.ACCENTS.violet
		else c = FIXED[c] or (P.THEMES[db.theme] or P.THEMES.dark)[c] or FIXED.white end
	end
	return c[1], c[2], c[3], alpha or c[4] or 1
end

local painted = setmetatable({}, { __mode = "k" })
function P.Paint(obj, method, colour, alpha)
	-- as print, the main colour and red have a shade of their own: one that can be read
	if method == "SetTextColor" or obj.wmGlyph then colour = colour == "accent" and "print" or colour == "danger" and "alarm" or colour end
	local dress = P.dress or painted[obj] and painted[obj][4]
	painted[obj] = { method, colour, alpha, dress }
	obj[method](obj, P.Rgba(colour, alpha, dress))
end
function P.Repaint()
	for obj, p in pairs(painted) do obj[p[1]](obj, P.Rgba(p[2], p[3], p[4])) end
	P.Emit("THEME")
end
P.Watch("SETTING", function(key)
	if key ~= "theme" and key ~= "accent" then return end
	P.Repaint()
end)

---------------------------------------------------------------------------
-- Pictures
---------------------------------------------------------------------------
P.GLYPHS = {}
for i, n in ipairs({ "back", "chevron", "close", "check", "plus", "gear", "camera", "bell", "moon", "sun", "flip", "timer", "palette", "image",
	"sound", "trash", "info", "grid", "lock", "signal", "battery", "phone", "share", "circle", "coin", "bag", "shield", "star", "cloud", "dice", "list", "text", "person", "minus",
	"wrench", "news", "chat", "clock", "layers", "search", "calendar", "hammer", "book", "target", "flag", "eye", "horseshoe", "cart", "question", "exclaim", "down", "up",
	"sims", "character", "saved", "sliders" }) do
	local x, y = (i - 1) % 8 / 8, math.floor((i - 1) / 8) / 8
	P.GLYPHS[n] = { x, x + 1 / 8, y, y + 1 / 8 }
end

-- How many dots of the monitor one unit of the phone is: 1.1 at 1080, 1.5 at 1440, 2.2 at 2160
function P.Dots()
	local _, high = (rawget(_G, "GetPhysicalScreenSize") or function() end)()
	return (tonumber(high) or 1080) * .8 / 784 * (P.db and P.db.size or 1)
end
-- The game shrinks a picture badly: a fine line comes out broken. So these exist in half the size too, for a phone that is drawn small.
local HALF = { glyphs = true, round = true, round_line = true, circle = true, squircle = true }
for _, n in ipairs({ "card", "dock", "box", "panel", "pill", "small", "well", "groove", "round", "tile", "icon", "chip" }) do HALF["glass\\" .. n] = true end
for _, n in ipairs({ "homebutton", "homering", "lens", "earpiece", "key_short", "key_long", "key_side" }) do HALF["model\\" .. n] = true end
for id in pairs({ halo = 1, slate = 1, classic = 1, tank = 1, clear = 1, canvas = 1, folio = 1 }) do HALF["model\\" .. id .. "_glass"], HALF["model\\" .. id .. "_metal"] = true, true end
HALF.sidekey = true
function P.Fine(file) return HALF[file] and P.Dots() < 1.8 and file .. "_s" or file end
-- lies where it is told to, not on the nearest dot: pieces that touch would come apart
function P.Exact(t)
	if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
	if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
	return t
end
local WHITE = "Interface\\Buttons\\WHITE8X8"
local function picture(host, path, depth, order)
	local pic = host:CreateTexture(nil, depth, nil, order or 0)
	pic:SetTexture(path)
	return pic
end
function P.Tex(host, file, depth, order) return picture(host, P.MEDIA .. P.Fine(file), depth or "ARTWORK", order) end
function P.Fill(host, colour, alpha, depth, order)
	local pic = picture(host, WHITE, depth or "BACKGROUND", order)
	P.Paint(pic, "SetVertexColor", colour, alpha)
	return pic
end
-- A line between two rows, one dot of the monitor high. Not a texture that is one dot high itself: the game moves the edges of a texture to whole
-- dots, and where both edges move to the same one the line is gone. So it is a picture of a line, 8 dots high and else empty.
-- what: a texture, hung up by its top and its two sides
local hairs = setmetatable({}, { __mode = "k" })
local function hair(what)
	local _, high = (rawget(_G, "GetPhysicalScreenSize") or function() end)()
	local dots = what:GetEffectiveScale() * (tonumber(high) or 768) / 768
	what:SetHeight((what.SetTexture and 8 or 1) * (dots > .05 and 1 / dots or 1)) -- (a frame is only made that high)
end
function P.Hair(what)
	if what.SetTexture then what:SetTexture(P.MEDIA .. "hair") end
	hairs[what] = true
	hair(what)
	return what
end
function P.Hairs() for what in pairs(hairs) do hair(what) end end -- the phone has another size now
function P.SetGlyph(t, name)
	local g = P.GLYPHS[name] or P.GLYPHS.grid
	t:SetTexCoord(g[1], g[2], g[3], g[4])
end
function P.Glyph(parent, name, size, colour, layer, alpha)
	local t = P.Tex(parent, "glyphs", layer or "OVERLAY")
	t:SetSize(size, size)
	t.wmGlyph = true
	P.SetGlyph(t, name)
	P.Paint(t, "SetVertexColor", colour or "text", alpha)
	return t
end
function P.Circle(parent, size, colour, layer, sub, alpha)
	local t = P.Tex(parent, "circle", layer or "ARTWORK", sub)
	t:SetSize(size, size)
	P.Paint(t, "SetVertexColor", colour or "white", alpha)
	return t
end

-- Panels: a box with corners that keep their size. The picture is cut in a 3 by 3 grid; the outer cells are px wide on screen and
-- the ones between stretch. Every cell hangs on the anchor by itself, so a panel can be laid out again at any time (SetRadius).
-- cut: the outer cells' share of the picture. out: how far the panel reaches past its anchor.
local Panel = {}
Panel.__index = Panel

-- where a grid line is: which edge of the anchor it is measured from (0 or 1), and how far in from there
local function gridLine(i, px, out)
	if i == 0 then return 0, -out end
	if i == 1 then return 0, px - out end
	if i == 2 then return 1, px - out end
	return 1, -out
end
local CORNER = { [0] = { [0] = "TOPLEFT", "BOTTOMLEFT" }, { [0] = "TOPRIGHT", "BOTTOMRIGHT" } } -- [across][down]

local function pin(cell, own, anchor, column, row, px, out)
	local across, x = gridLine(column, px, out)
	local down, y = gridLine(row, px, out)
	cell:SetPoint(own, anchor, CORNER[across][down], across == 0 and x or -x, down == 0 and -y or y)
end
function Panel:SetRadius(px)
	for n, cell in ipairs(self) do
		local column, row = (n - 1) % 3, math.floor((n - 1) / 3)
		pin(cell, "TOPLEFT", self.anchor, column, row, px, self.out)
		pin(cell, "BOTTOMRIGHT", self.anchor, column + 1, row + 1, px, self.out)
	end
	if self.rim and self.edge then self.rim:SetRadius(px * self.edge) end
end
function Panel:Each(method, ...) for _, cell in ipairs(self) do cell[method](cell, ...) end end
function Panel:SetAlpha(a) self:Each("SetAlpha", a) if self.rim then self.rim:SetAlpha(a) end if self.shade then self.shade:SetAlpha(a) end end
function Panel:SetShown(on)
	self:Each("SetShown", on)
	if self.hollow then self.middle:Hide() end
	if self.rim then self.rim:SetShown(on) end
	if self.shade then self.shade:SetShown(on) end
end
function Panel:SetColor(colour, alpha) for _, cell in ipairs(self) do P.Paint(cell, "SetVertexColor", colour, alpha) end end

function P.Nine(host, file, cut, px, depth, order, out, anchor)
	local panel = setmetatable({ anchor = anchor or host, out = out or 0 }, Panel)
	local cuts = { 0, cut, 1 - cut, 1 }
	for n = 1, 9 do
		local column, row = (n - 1) % 3 + 1, math.floor((n - 1) / 3) + 1
		local cell = P.Exact(P.Tex(host, file, depth or "BACKGROUND", order))
		cell:SetTexCoord(cuts[column], cuts[column + 1], cuts[row], cuts[row + 1])
		panel[n] = cell
	end
	panel.middle = panel[5]
	panel:SetRadius(px)
	return panel
end
-- Backgrounds that fill the whole glass: their corners follow the phone model's
local glasses, corner = {}, 40
function P.Glass(host, colour, alpha)
	local g = P.Nine(host, "round", .375, corner, "BACKGROUND")
	g:SetColor(colour, alpha)
	glasses[#glasses + 1] = g
	return g
end
function P.SetCorner(px)
	corner = px
	for _, g in ipairs(glasses) do g:SetRadius(px) end
end
function P.Corner() return corner end
function P.ForgetGlass() glasses = {} end
-- A rounded box. radius must be at most half the shorter side.
function P.Round(frame, radius, colour, alpha, layer, sub, anchor, out)
	local s = P.Nine(frame, "round", .375, radius, layer, sub, out, anchor)
	s:SetColor(colour, alpha)
	-- glass has light on its edges
	if colour == "surface" and radius >= 10 and P.db and P.IsGlass() then P.Rim(s, frame, radius > 16 and "panel" or "box", radius, layer, anchor) if not layer then s.shade = P.Shade(frame, "card", radius, anchor) end end
	return s
end
function P.Outline(frame, radius, colour, alpha, layer, sub)
	local s = P.Nine(frame, "round_line", .375, radius, layer or "BORDER", sub)
	s.hollow = true
	s.middle:Hide()
	s:SetColor(colour, alpha)
	return s
end
function P.Shadow(frame, spread, alpha, anchor)
	local s = P.Nine(frame, "shadow", .45, spread * 2, "BACKGROUND", -8, spread, anchor)
	s:SetColor("black", alpha)
	return s
end

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------
-- Fonts. The phone is laid out for Inter; others are brought to its measure before they come here (Custom Art, tools/make_fonts.py).
P.fonts, P.fontOrder = {}, {}
function P.AddFont(id, name, files, o)
	if not P.fonts[id] then P.fontOrder[#P.fontOrder + 1] = id end
	P.fonts[id] = { id = id, name = name, files = files, own = o and o.own, cyrillic = not o or o.cyrillic ~= false, fit = o and o.fit }
end
P.AddFont("inter", "Inter", { regular = P.MEDIA .. "fonts\\Inter-Regular.ttf", medium = P.MEDIA .. "fonts\\Inter-Medium.ttf", semibold = P.MEDIA .. "fonts\\Inter-SemiBold.ttf", bold = P.MEDIA .. "fonts\\Inter-Bold.ttf" })
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, ptBR = true, itIT = true, ruRU = true }
function P.FontWorks(id) local f = P.fonts[id] return f and LATIN[GetLocale()] and (f.cyrillic or GetLocale() ~= "ruRU") or false end

-- a font that comes as it is: drawn as small as it takes for no text to be wider than in Inter
local ruler
local function scale(f)
	if not f.fit or f.scale then return f.scale or 1 end
	ruler = ruler or CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
	local function wide(file)
		if ruler:SetFont(file, 60, "") == false then return nil end
		ruler:SetText("The quick brown fox jumps over 0123456789 Auction House Prices")
		local w = ruler:GetStringWidth()
		ruler:SetText("")
		return w
	end
	local a, b = wide(P.fonts.inter.files.regular), wide(f.files.regular)
	if not (a and b and a > 0 and b > 0) then return 1 end -- not read yet: measured the next time
	f.scale = math.max(.6, math.min(1.15, a / b))
	return f.scale
end
local function draw(fs, f, size, weight)
	if size <= 13 then size = size + 1 end -- the phone is drawn smaller than the game's own windows: small print needs the help
	local ok
	if weight == "bold" and f.files.semibold and P.db and P.IsGlass() then weight = "semibold" end -- on glass print is lighter
	local file = f.files[weight or "regular"] or f.files.regular
	-- the game rounds the width of every letter up to whole dots: small print has a copy that allows for it (tools/make_text_font.py)
	if f == P.fonts.inter and size * P.Dots() <= 32 then file = file:gsub("Inter%-", "Inter-Text-") end
	if LATIN[GetLocale()] then ok = fs:SetFont(file, size * scale(f), "") end -- Inter has no Chinese or Korean letters
	if ok == false or not fs:GetFont() then fs:SetFont(rawget(_G, "STANDARD_TEXT_FONT") or "Fonts\\FRIZQT__.TTF", size, "") end
	fs:SetSpacing(math.floor(size * .22))
end
local samples = setmetatable({}, { __mode = "k" }) -- texts in a font of their own: { font, size, weight }
local texts = setmetatable({}, { __mode = "k" }) -- what follows the font the player chose
function P.SetFont(fs, size, weight)
	texts[fs], samples[fs] = { size, weight }, nil
	local id = P.db and P.db.font
	draw(fs, id and P.FontWorks(id) and P.fonts[id] or P.fonts.inter, size, weight)
end
-- The game loads a font when it is first needed. A text that was written before that can stay empty until it is written again, and some are
-- written only once: the names of the apps. So everything is written anew a moment after the phone was made.
local function anew(fs)
	local t = not fs.SetAutoFocus and P.Readable(fs:GetText()) -- (not what is typed in)
	if type(t) == "string" and t ~= "" then fs:SetText("") fs:SetText(t) end
end
function P.Rewrite(one)
	if one then return anew(one) end
	for fs in pairs(texts) do anew(fs) end
	for fs, s in pairs(samples) do draw(fs, P.fonts[s[1]] or P.fonts.inter, s[2], s[3]) anew(fs) end
end
-- fonts were just asked for: written again while the game reads them
local asked
local function soon()
	if asked then return end
	asked = true
	P.After(0, function() asked = nil P.Rewrite() end)
	for _, sec in ipairs({ .1, .3, .7, 1.5, 3, 6 }) do P.After(sec, P.Rewrite) end
end
-- and the fonts are asked for as early as can be: as soon as it is known which one the player chose
P.Watch("DB", function()
	local f = CreateFrame("Frame")
	for _, w in ipairs({ "regular", "medium", "bold" }) do
		for _, size in ipairs({ 11, 14, 16 }) do
			local fs = f:CreateFontString(nil, "OVERLAY")
			P.SetFont(fs, size, w)
			fs:SetText("ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789")
			fs:GetStringWidth()
		end
	end
end)
-- one text in one font, whatever the player chose
function P.ShowFont(fs, id, size, weight)
	texts[fs], samples[fs] = nil, { id, size, weight }
	draw(fs, P.fonts[id] or P.fonts.inter, size, weight)
	soon()
end
P.Watch("SETTING", function(key) if key == "font" then for fs, t in pairs(texts) do P.SetFont(fs, t[1], t[2]) end soon() end end)
-- opts: size, weight, color, alpha, justify, width, lines (more than one line wraps)
function P.Text(parent, text, opts)
	opts = opts or {}
	local fs = parent:CreateFontString(nil, "OVERLAY")
	P.SetFont(fs, opts.size or 14, opts.weight)
	P.Paint(fs, "SetTextColor", opts.color or "text", opts.alpha)
	fs:SetJustifyH(opts.justify or "LEFT")
	fs:SetJustifyV(opts.lines and "TOP" or "MIDDLE")
	fs:SetWordWrap(opts.lines ~= nil)
	if opts.lines and fs.SetMaxLines then fs:SetMaxLines(opts.lines) end
	if opts.width then fs:SetWidth(opts.width) end
	fs:SetText(text or "")
	return fs
end
