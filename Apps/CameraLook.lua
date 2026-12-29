-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- CameraLook: what lies over the world in a picture. Camera.lua has the controls and takes the picture.
-- WoW lets no addon read or change the picture itself, so a look is made of see-through layers, which a screenshot does record:
-- multiply (tints and darkens), add (lifts and warms), tints that fade in from the top or the bottom, light and frames.
local _, P = ...
local cam = P.Camera or { on = false }
P.Camera = cam
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- m: multiply. a: add. sky and ground: a tint { r, g, b, how much } from the top and from the bottom. sun and deep: light added there.
-- band: a glow along the horizon { r, g, b, how much, how high (0 is the bottom) }. lights: soft light added at a place { r, g, b, x, y, how wide }:
-- a flash on whoever stands in the middle, or a window. contrast: the game's own, moved by so many points (Camera.lua does it).
-- vignette, grain: what the look brings along. (tools/make_art.py reads this table for the little pictures on the buttons.)
cam.FILTERS = {
	{ id = "none", name = "Original", m = { 1, 1, 1 }, a = { 0, 0, 0 } },
	{ id = "bluehour", name = "Blue Hour", m = { .66, .82, 1 }, a = { .016, .036, .1 }, sky = { .2, .36, .68, .28 }, band = { 1, .77, .62, .27, .66 }, ground = { .02, .07, .25, .48 }, lights = { { .14, .1, .04, .5, .46, 1 } }, vignette = .4, contrast = -8 },
	{ id = "evergreen", name = "Evergreen", m = { .74, 1, .84 }, a = { 0, .012, .012 }, sky = { .02, .3, .24, .22 }, ground = { 0, .08, .07, .42 }, lights = { { .86, .95, .66, .02, 1.02, .85 }, { .1, .17, .11, .1, .92, 1.9 }, { .13, .09, .04, .5, .44, .7 } }, vignette = .4, contrast = 16 },
	{ id = "indie", name = "Dark Indie", m = { .92, .89, .68 }, a = { .018, .025, .012 }, sky = { .27, .4, .62, .28 }, ground = { .13, .15, .08, .22 }, contrast = -6, grain = .1 },
	{ id = "flash", name = "Flash Film", m = { .92, 1, .95 }, a = { 0, .028, .026 }, sky = { .1, .48, .58, .4 }, ground = { .03, .13, .08, .34 }, lights = { { .22, .195, .15, .5, .45, .62 } }, vignette = .62, grain = .6 },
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
	w.up, w.down = sheet(w, "ramp", "BACKGROUND", 3), sheet(w, "ramp", "BACKGROUND", 3) -- the horizon: strongest in the middle, fading both ways
	w.down:SetTexCoord(0, 1, 1, 0)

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

	-- vignette and grain over all of it, then the frame
	local o = CreateFrame("Frame", nil, w)
	o:SetFrameLevel(w:GetFrameLevel() + 2)
	o:SetAllPoints(w)
	w.haze = sheet(o, "ramp", "BACKGROUND", 0)
	w.haze:SetVertexColor(.84, .88, .93, 1)
	w.vignette = sheet(o, "vignette", "BACKGROUND", 1)
	w.lamps = {} -- over the vignette, or a light in a corner would burn out to grey and not to white
	for i = 1, 3 do w.lamps[i] = sheet(o, "leak", "BACKGROUND", 2, "ADD") end
	w.grain = o:CreateTexture(nil, "BACKGROUND", nil, 3)
	w.grain:SetTexture(P.MEDIA .. "cam\\grain", "REPEAT", "REPEAT")
	w.grain:SetAllPoints(w)
	w.bars = {}
	for i = 1, 2 do w.bars[i] = sheet(o, "white", "BACKGROUND", 4) w.bars[i]:SetVertexColor(0, 0, 0, 1) end

	local fr = CreateFrame("Frame", nil, w)
	fr:SetFrameLevel(w:GetFrameLevel() + 3)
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

-- the horizon of a look, and the light that is part of it
local function paintOwn(w, W, H, f, k, ak)
	local b = f.band
	for i, t in ipairs({ w.up, w.down }) do
		t:SetShown(b ~= nil and k > .01)
		if b then
			local p = i == 1 and "BOTTOM" or "TOP"
			t:ClearAllPoints()
			t:SetPoint(p .. "LEFT", w, "BOTTOMLEFT", 0, H * b[5])
			t:SetPoint(p .. "RIGHT", w, "BOTTOMRIGHT", 0, H * b[5])
			t:SetHeight(H * (i == 1 and .36 or .28))
			t:SetVertexColor(b[1], b[2], b[3], 1)
			t:SetAlpha(b[4] * k)
		end
	end
	for i, t in ipairs(w.lamps) do
		local l = f.lights and f.lights[i]
		t:SetShown(l ~= nil and ak > .01)
		if l then
			t:ClearAllPoints()
			t:SetPoint("CENTER", w, "BOTTOMLEFT", W * l[4], H * l[5])
			t:SetSize(H * l[6], H * l[6])
			t:SetVertexColor(l[1], l[2], l[3], 1)
			t:SetAlpha(ak)
		end
	end
end
-- how far a look moves the game's own contrast
function cam.LookContrast() return (cam.Filter(cam.set.filter).contrast or 0) * cam.set.strength * (cam.Dark() and .5 or 1) end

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
	paintOwn(w, W, H, f, k * (dark and .55 or 1), ak)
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
end
