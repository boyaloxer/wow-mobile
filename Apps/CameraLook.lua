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

-- Weather. n: how many at full amount, size, fall and drift (units a second), sway, spin, col, blend, glow: how it twinkles
cam.AIR = {
	{ id = "snow", name = "Snow", pic = "flake", n = 130, size = { 7, 30 }, fall = { 38, 95 }, drift = { -26, 14 }, sway = 22, col = { 1, 1, 1 }, alpha = { .45, .95 } },
	{ id = "embers", name = "Embers", pic = "dot", n = 95, size = { 12, 40 }, fall = { -95, -34 }, drift = { -8, 40 }, sway = 26, col = { 1, .5, .14 }, alpha = { .5, 1 }, blend = "ADD", glow = 3.2 },
	{ id = "fireflies", name = "Fireflies", pic = "dot", n = 46, size = { 26, 70 }, fall = { -9, 9 }, drift = { -14, 14 }, sway = 34, col = { .78, 1, .36 }, alpha = { .5, 1 }, blend = "ADD", glow = 1.5, low = .62 },
	{ id = "petals", name = "Petals", pic = "petal", n = 52, size = { 13, 38 }, fall = { 34, 82 }, drift = { 24, 74 }, sway = 40, spin = 1.6, col = { 1, .74, .83 }, alpha = { .75, 1 } },
	{ id = "leaves", name = "Leaves", pic = "leaf", n = 36, size = { 18, 46 }, fall = { 42, 96 }, drift = { 34, 96 }, sway = 44, spin = 2, col = { .93, .56, .2 }, alpha = { .8, 1 } },
	{ id = "dust", name = "Dust", pic = "dot", n = 90, size = { 8, 34 }, fall = { -7, 9 }, drift = { -5, 14 }, sway = 12, col = { 1, .92, .74 }, alpha = { .16, .55 }, blend = "ADD", glow = .8 },
	{ id = "rain", name = "Rain", pic = "streak", n = 170, size = { 50, 130 }, fall = { 900, 1500 }, drift = { -120, -90 }, col = { .8, .88, 1 }, alpha = { .22, .6 }, thin = .04 },
	{ id = "fog", name = "Fog", fog = true },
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
	for i = 1, 2 do
		local t = air:CreateTexture(nil, "BACKGROUND", nil, i - 1)
		t:SetTexture(P.MEDIA .. "cam\\fog", "REPEAT", "REPEAT")
		t:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 0, 0)
		t:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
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
-- Weather: a few dozen small pictures that move. Nothing is made while it runs.
---------------------------------------------------------------------------
local rand = math.random
local function between(r) return r[1] + (r[2] - r[1]) * rand() end
local kind, W, H, clock = nil, 1, 1, 0

function cam.PaintAir(w, h)
	W, H = w, h
	local look, s = cam.look, cam.set
	local new
	for _, a in ipairs(cam.AIR) do if a.id == s.air then new = a end end
	local count = new and not new.fog and math.floor(new.n * (.2 + .8 * s.airAmount)) or 0
	look.air:SetShown(new ~= nil)
	for _, t in ipairs(look.fog) do t:SetShown(new ~= nil and new.fog == true) t:SetHeight(H * .8) t:SetAlpha(.2 + .6 * s.airAmount) end
	for i = 1, math.max(count, #look.bits) do
		local t = look.bits[i]
		if i <= count and not t then
			t = look.air:CreateTexture(nil, "ARTWORK", nil, 0)
			look.bits[i] = t
		end
		if i <= count and (t.kind ~= new or not t:IsShown()) then
			local near = rand() -- near ones are bigger, faster and softer
			t.kind = new
			t:SetTexture(P.MEDIA .. "cam\\" .. new.pic)
			t:SetBlendMode(new.blend or "BLEND")
			local size = new.size[1] + (new.size[2] - new.size[1]) * near * near
			t:SetSize(new.thin and math.max(1.4, size * new.thin) or size, size)
			t.x, t.y = rand() * W, rand() * H * (new.low or 1)
			t.vy = -(new.fall[1] + (new.fall[2] - new.fall[1]) * (.35 * rand() + .65 * near))
			t.vx, t.phase, t.pace = between(new.drift), rand() * 6.28, .5 + rand() * .9
			t.a = between(new.alpha) * (new.thin and 1 or 1 - .35 * near * near)
			t.turn = new.spin and (rand() * 2 - 1) * new.spin or 0
			local v = .82 + .18 * rand()
			t:SetVertexColor(new.col[1] * v, new.col[2] * v, new.col[3] * v, 1)
			t:SetRotation(new.thin and -.09 or 0)
			t:SetAlpha(t.a)
		end
		if t then t:SetShown(i <= count) end
	end
	kind = new
	if new then cam.Drift(0) end
end

function cam.Drift(dt)
	if not kind then return end
	clock = clock + dt
	local look = cam.look
	if kind.fog then
		local span = W / (H * 1.6)
		for i, t in ipairs(look.fog) do
			local at = clock * (i == 1 and .012 or -.02) % 1
			t:SetTexCoord(at, at + span * (i == 1 and 1 or .7), i == 1 and 0 or .0, 1)
		end
		return
	end
	local top = H * (kind.low or 1)
	for i = 1, #look.bits do
		local t = look.bits[i]
		if t:IsShown() then
			t.y, t.x = t.y + t.vy * dt, t.x + t.vx * dt
			if t.y < -30 then t.y, t.x = top + 30, rand() * W elseif t.y > top + 30 then t.y, t.x = -30, rand() * W end
			if t.x < -40 then t.x = W + 40 elseif t.x > W + 40 then t.x = -40 end
			local p = t.phase + clock * t.pace
			t:SetPoint("CENTER", look, "BOTTOMLEFT", t.x + (kind.sway or 0) * math.sin(p), t.y)
			if t.turn ~= 0 then t:SetRotation(p * t.turn) end
			if kind.glow then t:SetAlpha(t.a * (.55 + .45 * math.sin(p * kind.glow))) end
		end
	end
end
