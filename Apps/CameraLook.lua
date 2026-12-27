-- CameraLook: what lies over the world in a picture. Camera.lua has the controls and takes the picture.
-- WoW lets no addon read or change the picture itself, so a look is made of see-through layers, which a screenshot does record:
-- multiply (tints and darkens), add (lifts and warms), tints that fade in from the top or the bottom, light, weather and frames.
local _, P = ...
local cam = P.Camera or { on = false }
P.Camera = cam
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- m: multiply. a: add. sky and ground: a tint { r, g, b, how much } from the top and from the bottom. sun and deep: light added there.
-- vignette, grain: what the look brings along. (tools/make_art.py reads this table for the little pictures on the buttons.)
cam.FILTERS = {
	{ id = "none", name = "Original", m = { 1, 1, 1 }, a = { 0, 0, 0 } },
	{ id = "golden", name = "Golden", m = { 1, .92, .74 }, a = { .035, .018, 0 }, sky = { 1, .72, .36, .2 }, sun = { .16, .075, 0 }, ground = { .3, .1, .08, .16 }, vignette = .25 },
	{ id = "ember", name = "Ember", m = { 1, .8, .64 }, a = { .03, .008, .012 }, sky = { .62, .12, .1, .26 }, sun = { .12, .02, 0 }, ground = { .1, .03, .12, .3 }, vignette = .4 },
	{ id = "cinema", name = "Cinema", m = { 1, .94, .84 }, a = { .004, .014, .022 }, sky = { 1, .62, .34, .13 }, ground = { 0, .2, .26, .3 }, vignette = .35 },
	{ id = "frost", name = "Frost", m = { .84, .95, 1 }, a = { .012, .03, .055 }, sky = { .62, .84, 1, .22 }, ground = { .3, .42, .74, .16 }, vignette = .2 },
	{ id = "north", name = "Northern", m = { .8, .9, .98 }, a = { 0, .012, .03 }, sky = { .02, .2, .3, .2 }, sun = { 0, .17, .1 }, ground = { .14, .06, .32, .3 }, vignette = .35 },
	{ id = "rose", name = "Rose", m = { 1, .88, .92 }, a = { .03, .006, .02 }, sky = { 1, .62, .72, .22 }, sun = { .07, .01, .03 }, ground = { .34, .14, .36, .16 } },
	{ id = "dream", name = "Dream", m = { .86, .82, .9 }, a = { .07, .06, .09 }, sky = { 1, .8, .92, .2 }, sun = { .06, .04, .07 }, ground = { .5, .56, .86, .15 } },
	{ id = "fel", name = "Fel", m = { .82, 1, .72 }, a = { .004, .025, 0 }, sky = { .12, .34, .06, .24 }, deep = { .02, .13, 0 }, ground = { .04, .12, .02, .2 }, vignette = .45 },
	{ id = "twilight", name = "Twilight", m = { .9, .8, 1 }, a = { .02, .004, .045 }, sky = { .3, .12, .56, .28 }, deep = { .11, .02, .07 }, vignette = .35 },
	{ id = "night", name = "Moonlit", m = { .62, .72, .95 }, a = { .004, .012, .04 }, sky = { .04, .09, .28, .34 }, sun = { .02, .04, .09 }, ground = { .02, .04, .14, .22 }, vignette = .4 },
	{ id = "storm", name = "Storm", m = { .86, .9, .95 }, a = { .008, .014, .024 }, sky = { .1, .13, .19, .5 }, ground = { .08, .12, .16, .16 }, vignette = .4 },
	{ id = "drama", name = "Dramatic", m = { .95, .92, .9 }, a = { 0, 0, 0 }, sky = { .02, .02, .05, .34 }, ground = { .02, .01, .02, .34 }, vignette = .85 },
	{ id = "faded", name = "Faded", m = { .84, .83, .84 }, a = { .075, .07, .078 }, sky = { .74, .72, .66, .16 }, ground = { .2, .26, .34, .12 }, grain = .3 },
	{ id = "tale", name = "Old Tale", m = { .9, .8, .62 }, a = { .085, .062, .03 }, sky = { .8, .66, .42, .24 }, ground = { .3, .18, .08, .24 }, vignette = .5, grain = .45 },
}

-- Weather. Each kind is made of layers at different distances: d is how near (far ones are small, faint and slow; near ones big, soft
-- and quick). n: how many at the full amount. pics: which pictures. size, fall (units a second), alpha: from .. to. way: how it moves (WAYS).
cam.AIR = {
	{ id = "snow", name = "Snow", wind = -26, layers = {
		{ way = "float", n = 105, d = .3, pics = { "soft" }, size = { 5, 10 }, fall = { 26, 44 }, alpha = { .5, .9 }, sway = 16 },
		{ way = "float", n = 62, d = .7, pics = { "snow1", "snow1", "snow2", "snow2", "snow3" }, size = { 17, 36 }, fall = { 52, 84 }, alpha = { .7, 1 }, sway = 30, spin = .7 },
		{ way = "float", n = 12, d = 1.6, pics = { "bokeh" }, size = { 46, 104 }, fall = { 120, 185 }, alpha = { .1, .24 }, sway = 44 } } },
	{ id = "embers", name = "Embers", wind = 22, layers = {
		{ way = "ember", n = 70, d = .5, pics = { "soft" }, size = { 6, 12 }, fall = { 60, 130 }, alpha = { .85, 1 }, sway = 34, life = { 4, 8 } },
		{ way = "ember", n = 46, d = 1, pics = { "spark" }, size = { 15, 30 }, fall = { 130, 270 }, alpha = { .9, 1 }, sway = 60, life = { 2.4, 5 }, streak = true },
		{ way = "ember", n = 7, d = 1.7, pics = { "bokeh" }, size = { 40, 90 }, fall = { 110, 190 }, alpha = { .14, .28 }, sway = 60, life = { 3, 6 } } } },
	{ id = "fireflies", name = "Fireflies", wind = 0, layers = {
		{ way = "fly", n = 30, d = .4, pics = { "glow2" }, size = { 14, 26 }, fall = { 10, 24 }, alpha = { .6, .95 }, low = { .1, .62 } },
		{ way = "fly", n = 22, d = 1, pics = { "glow2" }, size = { 40, 78 }, fall = { 20, 46 }, alpha = { .75, 1 }, low = { .06, .55 } },
		{ way = "fly", n = 3, d = 1.8, pics = { "bokeh" }, size = { 60, 120 }, fall = { 20, 40 }, alpha = { .14, .26 }, low = { 0, .7 } } } },
	{ id = "petals", name = "Petals", wind = 52, cols = { { 1, .74, .84 }, { 1, .86, .91 }, { 1, .6, .76 } }, layers = {
		{ way = "tumble", n = 46, d = .4, pics = { "petal1", "petal2" }, size = { 10, 17 }, fall = { 26, 42 }, alpha = { .7, .95 }, sway = 30, spin = 1.3 },
		{ way = "tumble", n = 34, d = 1, pics = { "petal1", "petal2", "petal3" }, size = { 24, 42 }, fall = { 52, 86 }, alpha = { .92, 1 }, sway = 54, spin = 1.6 },
		{ way = "tumble", n = 5, d = 1.8, pics = { "blurleaf" }, size = { 80, 140 }, fall = { 130, 190 }, alpha = { .22, .4 }, sway = 80, spin = 1.2 } } },
	{ id = "leaves", name = "Leaves", wind = 62, cols = { { .95, .58, .16 }, { .86, .34, .12 }, { .98, .76, .28 }, { .68, .3, .12 }, { .78, .66, .22 } }, layers = {
		{ way = "tumble", n = 40, d = .4, pics = { "leaf1", "leaf2" }, size = { 14, 23 }, fall = { 30, 52 }, alpha = { .75, 1 }, sway = 34, spin = 1.5 },
		{ way = "tumble", n = 30, d = 1, pics = { "leaf1", "leaf2", "leaf3" }, size = { 34, 60 }, fall = { 62, 104 }, alpha = { .95, 1 }, sway = 66, spin = 1.9 },
		{ way = "tumble", n = 4, d = 1.8, pics = { "blurleaf" }, size = { 100, 170 }, fall = { 150, 220 }, alpha = { .26, .46 }, sway = 90, spin = 1.4 } } },
	{ id = "dust", name = "Dust", wind = 7, layers = {
		{ way = "mote", n = 90, d = .4, pics = { "soft" }, size = { 3, 7 }, fall = { -4, 6 }, alpha = { .3, .8 }, sway = 9 },
		{ way = "mote", n = 30, d = 1, pics = { "soft", "bokeh" }, size = { 10, 24 }, fall = { -7, 9 }, alpha = { .16, .42 }, sway = 16 },
		{ way = "mote", n = 8, d = 1.7, pics = { "bokeh" }, size = { 46, 92 }, fall = { -10, 12 }, alpha = { .06, .15 }, sway = 24 } } },
	{ id = "rain", name = "Rain", wind = -120, mist = .3, layers = {
		{ way = "fall", n = 100, d = .5, pics = { "streak" }, size = { 26, 52 }, fall = { 760, 960 }, alpha = { .35, .6 }, thin = 4 },
		{ way = "fall", n = 60, d = 1, pics = { "streak" }, size = { 80, 140 }, fall = { 1250, 1600 }, alpha = { .5, .85 }, thin = 6.5 },
		{ way = "fall", n = 9, d = 1.7, pics = { "streak" }, size = { 220, 340 }, fall = { 2100, 2600 }, alpha = { .16, .3 }, thin = 16 },
		{ way = "splash", n = 46, d = 1, pics = { "ring" }, size = { 30, 72 }, fall = { 0, 0 }, alpha = { .8, 1 }, life = { .28, .5 } } } },
	{ id = "fog", name = "Fog", fog = true, layers = {} },
}
-- Fog in sheets, far to near: from and to (shares of the height), how wide its pattern is, how it drifts, how thick, and its breath
cam.MIST = { { .34, .74, .6, .006, .55, .21 }, { .16, .64, .75, -.01, .7, .16 }, { -.02, .52, .95, .017, .85, .27 }, { -.24, .42, 1.3, -.036, .75, .33 } }
cam.LIGHT = { { id = "rays", name = "Sun rays" }, { id = "flare", name = "Lens flare" }, { id = "glow", name = "Soft glow" }, { id = "leak", name = "Light leak" } }
cam.FRAMES = { { id = "none", name = "None" }, { id = "border", name = "Border" }, { id = "instant", name = "Instant photo" }, { id = "film", name = "Film strip" }, { id = "postcard", name = "Postcard" }, { id = "wanted", name = "Wanted" } }

function cam.Filter(id)
	for _, f in ipairs(cam.FILTERS) do if f.id == id then return f end end
	return cam.FILTERS[1]
end

---------------------------------------------------------------------------
-- Building the layers
---------------------------------------------------------------------------
function cam.BuildLook()
	local w = CreateFrame("Frame", nil, nil) -- no parent: UIParent is hidden, and everything under it
	cam.look = w
	w:SetFrameStrata("BACKGROUND")
	w:SetAllPoints(WorldFrame)
	w:EnableMouse(false)
	local function sheet(host, file, layer, sub, blend)
		local t = host:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(file == "white" and WHITE or P.MEDIA .. "cam\\" .. file)
		t:SetBlendMode(blend or "BLEND")
		t:SetAllPoints(w)
		return t
	end
	w.mul, w.add = sheet(w, "white", "BACKGROUND", 1, "MOD"), sheet(w, "white", "BACKGROUND", 2, "ADD")
	-- from the top and from the bottom, each fading out past the middle
	local function part(top, sub, blend)
		local t = sheet(w, "ramp", "BACKGROUND", sub, blend)
		t:ClearAllPoints()
		local p = top and "TOP" or "BOTTOM"
		t:SetPoint(p .. "LEFT", w, p .. "LEFT", 0, 0)
		t:SetPoint(p .. "RIGHT", w, p .. "RIGHT", 0, 0)
		if top then t:SetTexCoord(0, 1, 1, 0) end
		return t
	end
	w.sky, w.ground, w.sun, w.deep = part(true, 3), part(false, 3), part(true, 4, "ADD"), part(false, 4, "ADD")

	-- light: everything hangs on one point the player can drag
	local l = CreateFrame("Frame", nil, w)
	l:SetFrameLevel(w:GetFrameLevel() + 1)
	l:SetAllPoints(w)
	w.lit = {}
	for _, n in ipairs({ "leak", "glow", "rays", "core" }) do
		w.lit[n] = sheet(l, n == "core" and "glow" or n, "BACKGROUND", 0, "ADD")
		w.lit[n]:ClearAllPoints()
	end
	w.ghosts = {}
	-- where along the line from the light through the middle, how big, which colour, how strong
	for i, g in ipairs({ { .45, .06, { 1, .6, .25 }, .34 }, { .72, .035, { .3, .8, 1 }, .4 }, { 1.24, .1, { .35, 1, .5 }, .17 }, { 1.5, .05, { 1, .35, .7 }, .32 }, { 1.9, .19, { .3, .5, 1 }, .15 } }) do
		local t = sheet(l, "ghost", "BACKGROUND", 1, "ADD")
		t:ClearAllPoints()
		t.at, t.big, t.col, t.k = g[1], g[2], g[3], g[4]
		w.ghosts[i] = t
	end

	-- weather
	local air = CreateFrame("Frame", nil, w)
	air:SetFrameLevel(w:GetFrameLevel() + 2)
	air:SetAllPoints(w)
	w.air, w.bits = air, {}
	w.fog = {}
	for i = 1, #cam.MIST do
		local t = air:CreateTexture(nil, "BACKGROUND", nil, i - 1)
		t:SetTexture(P.MEDIA .. "cam\\fog", "REPEAT", "CLAMP")
		w.fog[i] = t
	end
	air:SetScript("OnUpdate", function(_, dt) cam.Drift(math.min(dt, .05)) end)
	air:Hide()

	-- vignette and grain over all of it, then the frame
	local o = CreateFrame("Frame", nil, w)
	o:SetFrameLevel(w:GetFrameLevel() + 3)
	o:SetAllPoints(w)
	w.haze = sheet(o, "ramp", "BACKGROUND", 0)
	w.haze:SetVertexColor(.84, .88, .93, 1)
	w.vignette = sheet(o, "vignette", "BACKGROUND", 1)
	w.grain = o:CreateTexture(nil, "BACKGROUND", nil, 2)
	w.grain:SetTexture(P.MEDIA .. "cam\\grain", "REPEAT", "REPEAT")
	w.grain:SetAllPoints(w)
	w.bars = {}
	for i = 1, 2 do w.bars[i] = sheet(o, "white", "BACKGROUND", 3) w.bars[i]:SetVertexColor(0, 0, 0, 1) end

	local fr = CreateFrame("Frame", nil, w)
	fr:SetFrameLevel(w:GetFrameLevel() + 4)
	fr:SetAllPoints(w)
	w.frame, w.edges = fr, {}
	for i = 1, 4 do w.edges[i] = sheet(fr, "white", "BACKGROUND", 0) end
	w.film = {}
	for i = 1, 2 do
		local t = fr:CreateTexture(nil, "BORDER", nil, 0)
		t:SetTexture(P.MEDIA .. "cam\\film", "REPEAT", "CLAMP")
		w.film[i] = t
	end
	w.poster = sheet(fr, "wanted", "ARTWORK", 0)
	local function words(size, weight)
		local t = P.Text(fr, "", { size = size, weight = weight, color = "white", justify = "CENTER" })
		return t
	end
	w.line1, w.line2, w.line3 = words(34, "bold"), words(20, "medium"), words(18, "regular")
	w:Hide()
end

---------------------------------------------------------------------------
-- Painting them
---------------------------------------------------------------------------
-- A dark scene: a look that darkens would swallow it. Auto goes by the game's clock, and by being indoors.
function cam.Dark()
	local mode = cam.set.scene
	if mode ~= "auto" then return mode == "dark" end
	local ok, hour = pcall(GetGameTime)
	hour = ok and tonumber(P.Readable(hour)) or 12
	local inside = type(IsIndoors) == "function" and P.Readable(IsIndoors())
	return hour >= 20 or hour < 6 or (inside and true or false)
end

local function tint(t, c, k, H)
	t:SetShown(c ~= nil and k > .01)
	if not c then return end
	t:SetHeight(H * .62)
	t:SetVertexColor(c[1], c[2], c[3], 1)
	t:SetAlpha((c[4] or 1) * k)
end

local function paintLight(w, W, H)
	local s = cam.set
	local x, y = s.lightX * W, s.lightY * H
	local fx = s.light
	local function put(t, size, col, a)
		t:SetShown(a > .01)
		t:SetSize(size, size)
		t:SetPoint("CENTER", w, "BOTTOMLEFT", x, y)
		t:SetVertexColor(col[1], col[2], col[3], 1)
		t:SetAlpha(a)
	end
	put(w.lit.leak, H * 1.9, { 1, .5, .25 }, (fx.leak or 0) * .62) -- soft enough that a bright sky keeps its colour
	put(w.lit.glow, H * 1.25, { 1, .86, .62 }, (fx.glow or 0) * .6)
	put(w.lit.rays, H * 2.5, { 1, .88, .64 }, (fx.rays or 0) * .75)
	put(w.lit.core, H * .42, { 1, .95, .84 }, math.max((fx.flare or 0) * .95, (fx.rays or 0) * .45))
	local dx, dy, k = W / 2 - x, H / 2 - y, fx.flare or 0
	for _, g in ipairs(w.ghosts) do
		g:SetShown(k > .01)
		g:SetSize(H * g.big * 2, H * g.big * 2)
		g:SetPoint("CENTER", w, "BOTTOMLEFT", x + dx * g.at, y + dy * g.at)
		g:SetVertexColor(g.col[1], g.col[2], g.col[3], 1)
		g:SetAlpha(g.k * k)
	end
end

-- what is written on a frame
function cam.Words()
	local zone, sub = P.Readable(GetZoneText()) or "", P.Readable(GetSubZoneText()) or ""
	return P.Readable(UnitName("player")) or "", sub ~= "" and sub or zone, zone, (date("%B %d, %Y"):gsub(" 0", " "))
end
local GAME_FONT = "Fonts\\MORPHEUS.TTF" -- the game's own storybook letters
local function say(t, text, size, col, fancy, point, x, y, justify)
	t:Show()
	if not (fancy and t:SetFont(GAME_FONT, size, "") ~= false and t:GetFont()) then P.SetFont(t, size, "bold") end
	t:SetJustifyH(justify or "CENTER")
	t:SetTextColor(col[1], col[2], col[3], 1)
	t:ClearAllPoints()
	t:SetPoint(point, cam.look, point, x, y)
	t:SetText(text)
	t:SetShadowOffset(0, col[1] > .8 and -2 or 0)
	t:SetShadowColor(0, 0, 0, .55)
end
local function paintFrame(w, W, H)
	local kind, words = cam.set.frame, cam.set.caption
	for _, t in ipairs({ w.line1, w.line2, w.line3, w.poster, w.film[1], w.film[2] }) do t:Hide() end
	local function edges(top, side, bottom, col)
		for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT", top }, { "BOTTOMLEFT", "BOTTOMRIGHT", bottom }, { "TOPLEFT", "BOTTOMLEFT", side }, { "TOPRIGHT", "BOTTOMRIGHT", side } }) do
			local t = w.edges[i]
			t:SetShown(top ~= nil)
			if top then
				t:ClearAllPoints()
				t:SetPoint(e[1], w, e[1], 0, 0)
				t:SetPoint(e[2], w, e[2], 0, 0)
				if i <= 2 then t:SetHeight(e[3]) else t:SetWidth(e[3]) end
				t:SetVertexColor(col[1], col[2], col[3], 1)
			end
		end
	end
	edges()
	local who, place, zone, day = cam.Words()
	local PAPER, INK = { .965, .955, .93 }, { .2, .18, .17 }
	if kind == "border" then
		edges(H * .028, H * .028, H * .028, PAPER)
	elseif kind == "instant" then
		edges(H * .05, H * .05, H * .17, PAPER)
		if words then
			say(w.line1, who .. ", " .. place, H * .05, INK, true, "BOTTOM", 0, H * .082)
			say(w.line2, day, H * .026, { .45, .42, .4 }, false, "BOTTOM", 0, H * .036)
		end
	elseif kind == "film" then
		local h = H * .105
		for i, t in ipairs(w.film) do
			local p = i == 1 and "TOP" or "BOTTOM"
			t:Show()
			t:ClearAllPoints()
			t:SetPoint(p .. "LEFT", w, p .. "LEFT", 0, 0)
			t:SetPoint(p .. "RIGHT", w, p .. "RIGHT", 0, 0)
			t:SetHeight(h)
			t:SetTexCoord(0, W / h, 0, 1)
		end
		if words then say(w.line2, who:upper() .. "   " .. place:upper() .. "   " .. day:upper(), H * .02, { 1, .72, .3 }, false, "BOTTOMRIGHT", -H * .04, h + H * .016, "RIGHT") end
	elseif kind == "postcard" then
		edges(H * .035, H * .035, H * .035, PAPER)
		if words then
			say(w.line2, "Greetings from", H * .046, { 1, 1, 1 }, true, "BOTTOMLEFT", H * .085, H * .185, "LEFT")
			say(w.line1, place, H * .105, { 1, .95, .82 }, true, "BOTTOMLEFT", H * .08, H * .072, "LEFT")
		end
	elseif kind == "wanted" then
		w.poster:Show()
		local ink = { .24, .13, .07 }
		say(w.line1, "WANTED", H * .115, ink, true, "TOP", 0, -H * .052)
		say(w.line2, who, H * .066, ink, true, "BOTTOM", 0, H * .108)
		say(w.line3, words and "Last seen in " .. place or "Dead or alive", H * .032, ink, true, "BOTTOM", 0, H * .056)
	end
end

function cam.PaintLook()
	local w, s = cam.look, cam.set
	local W, H = w:GetWidth(), w:GetHeight()
	local f, k = cam.Filter(s.filter), s.strength
	-- in the dark: tint less, darken less, and leave the edges visible
	local dark = cam.Dark()
	local mk, ak, vk = k * (dark and .5 or 1), k * (dark and .75 or 1), dark and .5 or 1
	local top = math.max(f.m[1], f.m[2], f.m[3])
	local function m(i) local v = dark and f.m[i] / top or f.m[i] return 1 + (v - 1) * mk end
	w.mul:SetVertexColor(m(1), m(2), m(3), 1)
	w.add:SetVertexColor(f.a[1] * ak, f.a[2] * ak, f.a[3] * ak, 1)
	tint(w.sky, f.sky, k * (dark and .55 or 1), H)
	tint(w.ground, f.ground, k * (dark and .55 or 1), H)
	tint(w.sun, f.sun, ak, H)
	tint(w.deep, f.deep, ak, H)
	w.vignette:SetAlpha(math.max(s.fx.vignette or 0, (f.vignette or 0) * k * vk))
	w.grain:SetAlpha(math.max(s.fx.grain or 0, (f.grain or 0) * k) * .5)
	w.grain:SetTexCoord(0, W / 256, 0, H / 256)
	w.haze:SetAlpha((s.fx.haze or 0) * .62)
	-- bars: the picture becomes 2.39 to 1
	local bar = math.max(H * .06, (H - W / 2.39) / 2)
	for i, t in ipairs(w.bars) do
		local p = i == 1 and "TOP" or "BOTTOM"
		t:ClearAllPoints()
		t:SetPoint(p .. "LEFT", w, p .. "LEFT", 0, 0)
		t:SetPoint(p .. "RIGHT", w, p .. "RIGHT", 0, 0)
		t:SetHeight(bar)
		t:SetShown(s.fx.bars or false)
	end
	paintLight(w, W, H)
	paintFrame(w, W, H)
	cam.PaintAir(W, H)
end

---------------------------------------------------------------------------
-- Weather: small pictures that move. They share one wind, with gusts and slow swirls, so neighbours move together; they turn with
-- the character. The pictures and their tables are made once and used again: nothing new is made while it runs.
---------------------------------------------------------------------------
local rand, sin, cos, abs, min, max = math.random, math.sin, math.cos, math.abs, math.min, math.max
local function between(r) return r[1] + (r[2] - r[1]) * rand() end
local kind, W, H, clock, gust, turned, lastFacing = nil, 1, 1, 0, 0, 0, nil

-- the air at a place: slow swirls as wide as a third of the screen
local function swirl(t) return sin(t.y * .0062 + clock * .55 + t.seed) , cos(t.x * .0048 - clock * .4 + t.seed * .7) end

-- puts one at the start of its way. first: anywhere along it, so the air is full from the first moment
local WAYS, START = {}, {}
local function wrap(t, edge)
	if t.x < -edge then t.x = W + edge elseif t.x > W + edge then t.x = -edge end
	if t.y < -edge then t.y, t.x = H + edge, rand() * W elseif t.y > H + edge then t.y, t.x = -edge, rand() * W end
end

-- snow: sinks, carried by the air
function WAYS.float(t, l, dt)
	local u, v = swirl(t)
	t.x = t.x + (kind.wind * l.d * (1 + gust) + u * l.sway) * dt
	t.y = t.y - (t.fall - v * l.sway * .45) * dt
	wrap(t, t.size)
	if t.spin ~= 0 then t.turn = t.turn + t.spin * dt t:SetRotation(t.turn) end
	t:SetAlpha(t.a * (.86 + .14 * sin(clock * 1.7 + t.seed * 9)))
end

-- dust: hangs in the air and glints as it turns. It is seen where there is light.
function WAYS.mote(t, l, dt)
	local u, v = swirl(t)
	t.x = t.x + (kind.wind * l.d * (1 + gust) + u * l.sway) * dt
	t.y = t.y - (t.fall - v * l.sway) * dt
	wrap(t, t.size)
	local lit = 1
	if next(cam.set.light) then
		local dx, dy = (t.x / W - cam.set.lightX) * W / H, t.y / H - cam.set.lightY
		lit = .22 + 1.1 * max(0, 1 - (dx * dx + dy * dy) * .95)
	end
	local g = sin(clock * t.pace + t.seed * 7)
	t:SetAlpha(min(1, t.a * lit * (.35 + .65 * g * g)))
end

-- petals and leaves: they turn over as they fall. Flat they glide, on edge they drop, and each swing takes them to the side.
function WAYS.tumble(t, l, dt)
	local u, v = swirl(t)
	t.flip = t.flip + t.rate * (1 + gust * .8) * dt
	local face = cos(t.flip)
	local flat = abs(face)
	t.x = t.x + (kind.wind * l.d * (1 + gust * 1.6) + u * l.sway * .6 + sin(t.flip * .5 + t.seed) * l.sway) * dt
	t.y = t.y - (t.fall * (1.45 - .85 * flat) - v * l.sway * .4 - gust * 26 * l.d) * dt
	wrap(t, t.size)
	t.turn = t.turn + (t.spin + cos(t.flip * .5 + t.seed) * 1.1) * dt
	t:SetSize(t.size * max(.14, flat), t.size)
	t:SetRotation(t.turn)
	local s = face > 0 and .74 + .26 * flat or .56 + .2 * flat -- its back is darker
	t:SetVertexColor(t.r * s, t.g * s, t.b * s, 1)
	t:SetAlpha(t.a)
end

-- embers: thrown up from below, they curl in the heat, flicker, cool from yellow to dark red and go out
function START.ember(t, l, first)
	t.life = between(l.life)
	t.age = first and rand() * t.life or 0
	t.x = (rand() * .8 + rand() * .4 - .1) * W
	t.y = -20 + (first and t.age * t.fall or rand() * H * .06)
	t.vx = 0
end
function WAYS.ember(t, l, dt)
	t.age = t.age + dt
	if t.age > t.life then START.ember(t, l) end
	local k = t.age / t.life
	local u, v = swirl(t)
	local vx = kind.wind * l.d * (1 + gust * 1.5) + u * l.sway + sin(clock * t.pace * 3 + t.seed * 9) * l.sway * .5
	local vy = t.fall * (1.25 - .6 * k) + v * l.sway * .5
	t.x, t.y = t.x + vx * dt, t.y + vy * dt
	-- hot, warm, cooling
	local r, g, b
	if k < .4 then local q = k / .4 r, g, b = 1, .86 - .38 * q, .5 - .4 * q else local q = (k - .4) / .6 r, g, b = 1 - .35 * q, .48 - .38 * q, .1 - .07 * q end
	t:SetVertexColor(r, g, b, 1)
	local flick = .72 + .28 * sin(clock * (9 + t.pace * 6) + t.seed * 20)
	t:SetAlpha(t.a * flick * min(1, t.age * 5) * min(1, (1 - k) * 2.6))
	local s = t.size * (1 - .45 * k)
	if l.streak then -- drawn out along its way
		t:SetSize(s * .42, s * (.8 + vy / 130))
		t:SetRotation(-math.atan2(vx, max(1, vy)))
	else
		t:SetSize(s, s)
	end
end

-- fireflies: each goes its own way, stops, turns, and lights up now and then: quickly on, slowly off
function START.fly(t, l) t.x, t.y, t.vx, t.vy = rand() * W, between(l.low) * H, 0, 0 end
function WAYS.fly(t, l, dt)
	local a = t.seed * 6.28 + sin(clock * .43 * t.pace + t.seed * 11) * 2.4 + sin(clock * 1.13 * t.pace + t.seed * 5) * 1.3
	local go = t.fall * max(0, .35 + .9 * sin(clock * .6 * t.pace + t.seed * 17))
	-- kept in its part of the picture
	local lo, hi = l.low[1] * H, l.low[2] * H
	local pull = t.y < lo and 1 or t.y > hi and -1 or 0
	t.vx = t.vx + (cos(a) * go * 1.5 - t.vx) * min(1, dt * 2.2)
	t.vy = t.vy + (sin(a) * go * .8 + pull * 14 - t.vy) * min(1, dt * 2.2)
	t.x, t.y = t.x + t.vx * dt, t.y + t.vy * dt
	if t.x < -t.size then t.x = W + t.size elseif t.x > W + t.size then t.x = -t.size end
	local q = (clock * .3 * t.pace + t.seed * 3) % 1
	local on = q < .1 and q / .1 or q < .22 and 1 or q < .62 and (1 - (q - .22) / .4) ^ 2 or 0
	t:SetVertexColor(.62 + .3 * on, 1, .22 + .3 * on, 1)
	t:SetAlpha(t.a * (.07 + .93 * on))
end

-- rain: straight and fast, slanted by the wind, in sheets that come and go
function WAYS.fall(t, l, dt)
	local slant = kind.wind * (1 + gust * .9) / 1000
	t.y = t.y - t.fall * dt
	t.x = t.x + t.fall * slant * dt
	if t.y < -t.size then t.y, t.x = H + t.size + rand() * 60, rand() * W * 1.25 - W * .05 end
	t:SetRotation(math.atan2(slant, 1))
	t:SetAlpha(t.a * (.7 + .3 * sin(t.x * .006 + clock * 1.6)))
end
-- and where it lands: rings that open on the ground, flat and small far away, larger near
function START.splash(t, l, first)
	local near = rand()
	t.life = between(l.life)
	t.age = first and rand() * t.life or -rand() * .25
	t.x, t.y, t.near = rand() * W, H * (.36 - .34 * near), near
end
function WAYS.splash(t, l, dt)
	t.age = t.age + dt
	if t.age > t.life then START.splash(t, l) end
	local k = max(0, t.age / t.life)
	local s = t.size * (.35 + .65 * t.near) * (.25 + .75 * k)
	t:SetSize(max(1, s), max(1, s * .34))
	t:SetAlpha(t.age < 0 and 0 or t.a * (1 - k))
end

local GLOWS = { embers = true, fireflies = true, dust = true } -- light, not matter
function cam.PaintAir(w, h)
	W, H = w, h
	local look, s = cam.look, cam.set
	local new
	for _, a in ipairs(cam.AIR) do if a.id == s.air then new = a end end
	look.air:SetShown(new ~= nil)
	local fresh = new ~= kind
	if fresh and new then -- it comes up softly
		look.air:SetAlpha(0)
		P.Tween(look.air, .7, function(t) look.air:SetAlpha(t) end)
	end
	kind = new
	local mist = new and (new.fog and .35 + .65 * s.airAmount or (new.mist or 0) * s.airAmount) or 0
	look.mist = mist
	for i, t in ipairs(look.fog) do
		local m = cam.MIST[i]
		t:SetShown(mist > 0)
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", look, "BOTTOMLEFT", 0, H * m[1])
		t:SetPoint("BOTTOMRIGHT", look, "BOTTOMRIGHT", 0, H * m[1])
		t:SetHeight(H * (m[2] - m[1]))
	end
	local i = 0
	for _, l in ipairs(new and new.layers or {}) do
		for _ = 1, math.max(1, math.floor(l.n * (.2 + .8 * s.airAmount))) do
			i = i + 1
			local t = look.bits[i]
			if not t then
				t = look.air:CreateTexture(nil, "ARTWORK", nil, 0)
				look.bits[i] = t
			end
			if t.band ~= l or not t:IsShown() then
				t.band, t.seed, t.pace = l, rand(), .7 + rand() * .9
				t:SetTexture(P.MEDIA .. "cam\\" .. l.pics[rand(#l.pics)])
				t:SetBlendMode(GLOWS[new.id] and "ADD" or "BLEND")
				t.size, t.fall, t.a = between(l.size), between(l.fall), between(l.alpha)
				t:SetSize(l.thin or t.size, t.size)
				t.x, t.y, t.age, t.life = rand() * W, rand() * H, 0, 1
				t.flip, t.rate, t.turn = rand() * 6.28, 1.6 + rand() * 2.6, rand() * 6.28
				t.spin = (l.spin or 0) * (rand() * 2 - 1)
				local c = new.cols and new.cols[rand(#new.cols)] or new.id == "dust" and { 1, .9, .7 } or new.id == "rain" and { .84, .91, 1 } or { 1, 1, 1 }
				t.r, t.g, t.b = c[1], c[2], c[3]
				t:SetVertexColor(c[1], c[2], c[3], 1)
				t:SetRotation(0)
				if START[l.way] then START[l.way](t, l, true) end
				t:SetPoint("CENTER", look, "BOTTOMLEFT", t.x, t.y)
				t:SetAlpha(0)
			end
			t:Show()
		end
	end
	cam.bitCount = i
	for k = i + 1, #look.bits do look.bits[k]:Hide() end
	if new then cam.Drift(0) end
end

function cam.Drift(dt)
	if not kind then return end
	dt = min(dt, .1) -- after a hitch it goes on, it does not jump
	clock = clock + dt
	-- gusts: calm most of the time, then a push that comes and goes
	local g = .5 * sin(clock * .37) + .32 * sin(clock * .83 + 1.3) + .18 * sin(clock * 1.9 + 4)
	gust = max(-.35, g > .12 and (g - .12) * 2.6 or g * .4)
	-- turning the character turns the view: what hangs in the air goes past, near things faster
	local shift, now = 0, type(GetPlayerFacing) == "function" and tonumber(P.Readable(GetPlayerFacing())) or nil
	if now and lastFacing then
		local d = (now - lastFacing + math.pi) % (2 * math.pi) - math.pi
		if abs(d) < .6 then shift = d * W / 1.45 end
	end
	lastFacing, turned = now, turned + shift / W
	local look = cam.look
	if (look.mist or 0) > 0 then
		for i, t in ipairs(look.fog) do
			local m = cam.MIST[i]
			local at = (clock * m[4] + i * .37 - turned * W / (H * m[3] * 1.6) * (.4 + i * .15)) % 1
			local span = W / (H * m[3] * 1.6)
			t:SetTexCoord(at, at + span, 0, 1)
			t:SetAlpha(m[5] * look.mist * (.78 + .22 * sin(clock * m[6] * 2 + i * 2)))
		end
	end
	for i = 1, cam.bitCount or 0 do
		local t = look.bits[i]
		local l = t.band
		if shift ~= 0 then t.x = t.x + shift * min(1.5, .45 + l.d * .5) end
		WAYS[l.way](t, l, dt)
		t:SetPoint("CENTER", look, "BOTTOMLEFT", t.x, t.y)
	end
end
