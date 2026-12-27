-- Camera: a full-screen camera. The phone and the whole interface go away (as Alt-Z does), a slim bar with filters and the shutter
-- stays at the bottom, and that goes too for the moment the picture is taken. Only the world and the chosen look are in it.
--
-- WoW lets no addon read or change the picture itself. A look is made of see-through layers over the world, which a screenshot
-- does record: one that multiplies (tints, darkens), one that adds (lifts, warms), and vignette, light, grain, bars and border.
--
-- The one thing that must never fail is getting the interface back. restore() does that and nothing else. It runs when the camera
-- closes, when a fight starts (the event comes just before the game locks frames), at a loading screen, on any error in here, and
-- the game's own Alt-Z and Escape show the interface too, which closes the camera.
local _, P = ...
local UI = P.UI
local ROLL = 60
local cam = { on = false }
P.Camera = cam

-- m: multiply, a: add (red, green, blue). vignette, light, grain: what the look brings along
local FILTERS = {
	{ id = "none", name = "Original", m = { 1, 1, 1 }, a = { 0, 0, 0 } },
	{ id = "golden", name = "Golden", m = { 1, .89, .66 }, a = { .07, .035, 0 }, vignette = .35, light = .35 },
	{ id = "ember", name = "Ember", m = { 1, .84, .7 }, a = { 0, .045, .085 }, vignette = .3 },
	{ id = "frost", name = "Frost", m = { .8, .92, 1 }, a = { .03, .055, .1 }, vignette = .2 },
	{ id = "faded", name = "Faded", m = { .82, .8, .78 }, a = { .115, .1, .11 }, grain = .25 },
	{ id = "rose", name = "Rose", m = { 1, .82, .88 }, a = { .08, .02, .055 }, light = .2 },
	{ id = "fel", name = "Fel", m = { .76, 1, .66 }, a = { .01, .055, 0 }, vignette = .5 },
	{ id = "twilight", name = "Twilight", m = { .82, .7, 1 }, a = { .05, .005, .1 }, vignette = .4 },
	{ id = "night", name = "Moonlit", m = { .42, .52, .8 }, a = { .005, .012, .05 }, vignette = .6 },
	{ id = "drama", name = "Dramatic", m = { .74, .72, .72 }, a = { 0, 0, 0 }, vignette = 1 },
	{ id = "tale", name = "Old Tale", m = { .98, .87, .66 }, a = { .06, .045, .015 }, vignette = .55, grain = .5 },
}
local EFFECTS = { { "vignette", "Vignette" }, { "light", "Light leak" }, { "grain", "Film grain" }, { "bars", "Cinema bars" }, { "border", "Border" } }
local NAMES = { "UnitNameOwn", "UnitNameNPC", "UnitNameFriendlyPlayerName", "UnitNameFriendlyPetName", "UnitNameFriendlyGuardianName", "UnitNameFriendlyTotemName",
	"UnitNameEnemyPlayerName", "UnitNameEnemyPetName", "UnitNameEnemyGuardianName", "UnitNameEnemyTotemName", "UnitNamePlayerGuild", "UnitNamePlayerPVPTitle",
	"UnitNameNonCombatCreatureName", "UnitNameFriendlySpecialNPCName", "UnitNameHostleNPC", "UnitNameInteractiveNPC" }

local app = P.API:RegisterApp({ id = "camera", name = "Camera", icon = P.MEDIA .. "app\\camera", color = { .95, .5, .28 }, version = P.VERSION, system = true, start = "roll",
	launch = function() cam.Enter() end })

---------------------------------------------------------------------------
-- Hiding everything, and getting it back
---------------------------------------------------------------------------
local function global(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function getVar(n)
	local C = rawget(_G, "C_CVar")
	local ok, v = pcall(C and C.GetCVar or GetCVar, n)
	return ok and v or nil
end
local function setVar(n, v) local C = rawget(_G, "C_CVar") pcall(C and C.SetCVar or SetCVar, n, v) end

-- the names over people's heads. What they were is saved, so a crash or a disconnect in the camera can't lose it.
local function hideNames()
	if app.db.names then return end
	local was = {}
	for _, n in ipairs(NAMES) do was[n] = getVar(n) end
	app.db.names = was
	for n, v in pairs(was) do if v ~= "0" then setVar(n, "0") end end
end
local function showNames()
	local was = app.db and app.db.names
	if not was then return end
	for n, v in pairs(was) do setVar(n, v) end
	app.db.names = nil
end
-- the game's "Screen Captured" in the middle of the screen
local CAPTURED = { "SCREENSHOT_STARTED", "SCREENSHOT_SUCCEEDED", "SCREENSHOT_FAILED" }
local function captured(on)
	local f = rawget(_G, "ActionStatus")
	if type(f) ~= "table" then return end
	for _, e in ipairs(CAPTURED) do pcall(on and f.RegisterEvent or f.UnregisterEvent, f, e) end
	if not on then pcall(f.Hide, f) end
end

local function restore()
	cam.on = false
	local vis = global("SetUIVisibility")
	if vis then pcall(vis, true) end
	if not UIParent:IsShown() then UIParent:Show() end
	pcall(showNames)
end

---------------------------------------------------------------------------
-- The look
---------------------------------------------------------------------------
local function filter() for _, f in ipairs(FILTERS) do if f.id == app.db.filter then return f end end return FILTERS[1] end
local function mix(f, k)
	local m, a = f.m, f.a
	return 1 + (m[1] - 1) * k, 1 + (m[2] - 1) * k, 1 + (m[3] - 1) * k, a[1] * k, a[2] * k, a[3] * k
end
local function buildLook()
	local w = CreateFrame("Frame", nil, nil) -- no parent: UIParent is hidden, and everything under it
	cam.look = w
	w:SetFrameStrata("BACKGROUND")
	w:SetAllPoints(WorldFrame)
	w:EnableMouse(false)
	local function full(file, sub, blend)
		local t = w:CreateTexture(nil, "BACKGROUND", nil, sub)
		t:SetTexture(file == "white" and "Interface\\Buttons\\WHITE8X8" or P.MEDIA .. "cam\\" .. file)
		t:SetBlendMode(blend)
		t:SetAllPoints(w)
		return t
	end
	w.mul, w.add = full("white", 1, "MOD"), full("white", 2, "ADD")
	w.light, w.vignette = full("light", 3, "ADD"), full("vignette", 4, "BLEND")
	w.grain = w:CreateTexture(nil, "BACKGROUND", nil, 5)
	w.grain:SetTexture(P.MEDIA .. "cam\\grain", "REPEAT", "REPEAT")
	w.grain:SetAllPoints(w)
	w.top, w.bottom = full("white", 6, "BLEND"), full("white", 6, "BLEND")
	for _, t in ipairs({ w.top, w.bottom }) do t:SetVertexColor(0, 0, 0, 1) end
	w.edges = {}
	for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = full("white", 7, "BLEND")
		t:SetVertexColor(.965, .955, .93, 1)
		t:ClearAllPoints()
		t:SetPoint(e[1], w, e[1], 0, 0)
		t:SetPoint(e[2], w, e[2], 0, 0)
		w.edges[i] = t
	end
	w:Hide()
end
function cam.PaintLook()
	local w, db = cam.look, app.db
	local f, k = filter(), db.strength
	local mr, mg, mb, ar, ag, ab = mix(f, k)
	w.mul:SetVertexColor(mr, mg, mb, 1)
	w.add:SetVertexColor(ar, ag, ab, 1)
	-- an effect switched on by hand is at full strength; else what the filter brings
	local function part(name) return math.max(db.effects[name] and .8 or 0, (f[name] or 0) * k) end
	w.vignette:SetAlpha(part("vignette"))
	w.light:SetAlpha(part("light"))
	w.grain:SetAlpha(part("grain") * .5)
	local W, H = w:GetWidth(), w:GetHeight()
	w.grain:SetTexCoord(0, W / 256, 0, H / 256)
	-- bars: the picture becomes 2.39 to 1
	local bar = math.max(H * .06, (H - W / 2.39) / 2)
	for _, t in ipairs({ w.top, w.bottom }) do
		local p = t == w.top and "TOP" or "BOTTOM"
		t:ClearAllPoints()
		t:SetPoint(p .. "LEFT", w, p .. "LEFT", 0, 0)
		t:SetPoint(p .. "RIGHT", w, p .. "RIGHT", 0, 0)
		t:SetHeight(bar)
		t:SetShown(db.effects.bars or false)
	end
	for i, t in ipairs(w.edges) do
		if i <= 2 then t:SetHeight(H * .028) else t:SetWidth(H * .028) end
		t:SetShown(db.effects.border or false)
	end
end

---------------------------------------------------------------------------
-- The bar at the bottom
---------------------------------------------------------------------------
local THUMB, STEP = 62, 74
local function buildBar()
	local b = CreateFrame("Frame", nil, nil)
	cam.bar = b
	b.wmApp = app
	b:SetFrameStrata("DIALOG")
	b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	b:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
	b:SetHeight(250)
	b:EnableMouse(false) -- a drag on the world still turns the view
	local dark = P.Tex(b, "fade", "BACKGROUND")
	dark:SetAllPoints(b)
	dark:SetVertexColor(0, 0, 0, .78)
	local mid = CreateFrame("Frame", nil, b)
	mid:SetSize(#FILTERS * STEP, 250)
	mid:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
	b.mid = mid

	-- filters: little pictures of what each does
	b.filters = CreateFrame("Frame", nil, mid)
	b.filters:SetAllPoints(mid)
	b.thumbs = {}
	for i, f in ipairs(FILTERS) do
		local t = CreateFrame("Button", nil, b.filters)
		t:SetSize(THUMB, THUMB)
		t:SetPoint("BOTTOMLEFT", mid, "BOTTOMLEFT", (i - 1) * STEP + (STEP - THUMB) / 2, 148)
		t.ring = P.Fill(t, "accent", nil, "BACKGROUND")
		t.ring:SetPoint("TOPLEFT", t, "TOPLEFT", -3, 3)
		t.ring:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 3, -3)
		local function lay(file, sub, blend)
			local x = t:CreateTexture(nil, "ARTWORK", nil, sub)
			x:SetTexture(file)
			x:SetBlendMode(blend)
			x:SetAllPoints(t)
			return x
		end
		lay(P.MEDIA .. "cam\\sample", 0, "BLEND")
		local mr, mg, mb, ar, ag, ab = mix(f, 1)
		lay("Interface\\Buttons\\WHITE8X8", 1, "MOD"):SetVertexColor(mr, mg, mb, 1)
		lay("Interface\\Buttons\\WHITE8X8", 2, "ADD"):SetVertexColor(ar, ag, ab, 1)
		lay(P.MEDIA .. "cam\\vignette", 3, "BLEND"):SetAlpha((f.vignette or 0) * .8)
		t.label = P.Text(t, f.name, { size = 11, weight = "medium", color = "white", justify = "CENTER" })
		t.label:SetPoint("TOP", t, "BOTTOM", 0, -6)
		P.Press(t, function() app.db.filter = f.id cam.Paint() end)
		b.thumbs[f.id] = t
	end

	-- effects: on or off, over whatever filter is chosen
	b.effects = CreateFrame("Frame", nil, mid)
	b.effects:SetAllPoints(mid)
	b.chips = {}
	local function chip(parent, text, w, fn)
		local c = CreateFrame("Button", nil, parent)
		c:SetSize(w, 38)
		c.off, c.on = P.Round(c, 19, "white", .18), P.Round(c, 19, "accent", nil, "BORDER")
		c.label = P.Text(c, text, { size = 13, weight = "medium", color = "white", justify = "CENTER" })
		c.label:SetPoint("CENTER")
		return P.Press(c, fn)
	end
	for i, e in ipairs(EFFECTS) do
		local c = chip(b.effects, e[2], 116, function() app.db.effects[e[1]] = not app.db.effects[e[1]] or nil cam.Paint() end)
		c:SetPoint("BOTTOM", mid, "BOTTOM", (i - (#EFFECTS + 1) / 2) * 126, 156)
		b.chips[e[1]] = c
	end
	b.effects:Hide()

	-- the row under it
	b.tabs = UI.Segment(b, { width = 190, options = { { "filters", "Filters" }, { "effects", "Effects" } }, get = function() return cam.tab end, set = function(v) cam.tab = v cam.Paint() end })
	b.tabs:SetPoint("BOTTOM", b, "BOTTOM", -230, 48)
	b.shutter = CreateFrame("Button", nil, b)
	b.shutter:SetSize(76, 76)
	b.shutter:SetPoint("BOTTOM", b, "BOTTOM", 0, 26)
	P.Circle(b.shutter, 76, "white", "BACKGROUND"):SetPoint("CENTER")
	P.Circle(b.shutter, 67, "black", "BORDER"):SetPoint("CENTER")
	P.Circle(b.shutter, 60, "white", "ARTWORK"):SetPoint("CENTER")
	P.Press(b.shutter, function() cam.Press() end)
	b.timer = chip(b, "", 96, function() app.db.timer = ({ [0] = 3, [3] = 10, [10] = 0 })[app.db.timer] or 0 cam.Paint() end)
	b.timer:SetPoint("BOTTOM", b, "BOTTOM", 110, 45)
	b.strengthName = P.Text(b, "Strength", { size = 11, weight = "medium", color = "white", alpha = .75 })
	b.strength = UI.Slider(b, { min = 0, max = 1, step = .05, width = 130, get = function() return app.db.strength end, set = function(v) app.db.strength = v cam.PaintLook() end })
	b.strength:SetPoint("BOTTOM", b, "BOTTOM", 246, 43)
	b.strengthName:SetPoint("BOTTOMLEFT", b.strength, "TOPLEFT", 0, -1)
	b.pictures = UI.IconButton(b, { glyph = "image", size = 42, color = "white", background = "white", backgroundAlpha = .18, onClick = function() cam.Leave() app:Open("roll") end })
	b.pictures:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 28, 43)
	b.close = UI.IconButton(b, { glyph = "close", size = 42, glyphSize = 17, color = "white", background = "white", backgroundAlpha = .18, onClick = function() cam.Leave(true) end })
	b.close:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -28, 43)
	b.hint = P.Text(b, "", { size = 12, color = "white", alpha = .75, justify = "CENTER" })
	b.hint:SetPoint("BOTTOM", b, "BOTTOM", 0, 6)
	b:Hide()

	local top = CreateFrame("Frame", nil, nil) -- the countdown and the flash
	cam.top = top
	top:SetFrameStrata("FULLSCREEN")
	top:SetAllPoints(WorldFrame)
	top:EnableMouse(false)
	top.flash = P.Fill(top, "white", nil, "ARTWORK")
	top.flash:SetAllPoints(top)
	top.flash:Hide()
	top.big = P.Text(top, "", { size = 150, weight = "bold", color = "white", justify = "CENTER" })
	top.big:SetPoint("CENTER", top, "CENTER", 0, 40)
	top.big:SetShadowOffset(0, -2)
	top.big:SetShadowColor(0, 0, 0, .5)
	top:Hide()
end
function cam.Paint()
	local b, db = cam.bar, app.db
	cam.PaintLook()
	for id, t in pairs(b.thumbs) do
		t.ring:SetShown(id == filter().id)
		P.Paint(t.label, "SetTextColor", "white", id == filter().id and 1 or .7)
	end
	for id, c in pairs(b.chips) do c.on:SetShown(db.effects[id] or false) end
	b.filters:SetShown(cam.tab == "filters")
	b.effects:SetShown(cam.tab == "effects")
	b.timer.label:SetText(db.timer == 0 and "Timer off" or "Timer " .. db.timer .. "s")
	b.timer.on:SetShown(db.timer > 0)
	local original = filter().id == "none"
	b.strength:SetShown(not original)
	b.strengthName:SetShown(not original)
end

---------------------------------------------------------------------------
-- In and out
---------------------------------------------------------------------------
local function stopCountdown()
	if cam.count then cam.count:Cancel() cam.count = nil end
	if cam.top then cam.top.big:SetText("") end
end

-- back: take the phone out again
function cam.Leave(back)
	if not cam.on and UIParent:IsShown() then return end
	cam.shooting = nil
	restore()
	pcall(stopCountdown)
	P.EndTween("flash")
	for _, f in ipairs({ cam.look or false, cam.bar or false, cam.top or false }) do if f then f:Hide() end end
	-- the text of the last picture must not come up now
	P.After(1, function() if not cam.on then captured(true) end end)
	if back then P.Phone.Show(true) end
end

local function enter()
	if not cam.bar then buildLook() buildBar() end
	local s = UIParent:GetEffectiveScale()
	for _, f in ipairs({ cam.look, cam.bar, cam.top }) do f:SetScale(s) end
	-- everything must fit across the screen
	local fit = math.min(1, UIParent:GetWidth() / (#FILTERS * STEP + 40))
	cam.bar.mid:SetScale(fit)
	cam.tab = "filters"
	cam.bar.tabs:Refresh()
	cam.bar.strength:Refresh()
	cam.on = true
	UIParent:Hide()
	local vis = global("SetUIVisibility") -- nameplates
	if vis then pcall(vis, false) end
	hideNames()
	captured(false)
	cam.look:Show()
	cam.top:Show()
	cam.bar:Show()
	cam.Paint()
	cam.bar.hint:SetText("Drag to look around, scroll to zoom. Escape closes the camera.")
	P.Tween("camera", .35, function(t)
		cam.bar:SetAlpha(t)
		cam.bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, -60 * (1 - t))
		cam.bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, -60 * (1 - t))
	end)
end
function cam.Enter()
	if cam.on or cam.opening then return end
	if P.InCombat() then return app:Alert({ title = "Not during a fight", text = "The camera hides your interface, so it waits until you're out of combat." }) end
	cam.opening = true
	P.Phone.Hide()
	P.After(.25, function()
		cam.opening = nil
		if P.InCombat() then return P.Phone.Show(true) end
		if not P.Guard(app, "camera", enter) then cam.on = true cam.Leave(true) end
	end)
end

---------------------------------------------------------------------------
-- The picture
---------------------------------------------------------------------------
local function finished(ok)
	if not cam.shooting then return end
	cam.shooting = nil
	if not cam.on then return end
	cam.bar:Show()
	if not ok then return cam.bar.hint:SetText("The game didn't take that one. Try again in a moment.") end
	local roll = app.db.roll
	table.insert(roll, 1, { t = time(), zone = P.Readable(GetZoneText()) or "", sub = P.Readable(GetSubZoneText()) or "", who = P.Readable(UnitName("player")) or "", look = filter().id ~= "none" and filter().name or nil })
	if #roll > ROLL then roll[ROLL + 1] = nil end
	cam.bar.hint:SetText("Saved to your Screenshots folder.")
	cam.top.flash:Show()
	P.Tween("flash", .4, function(t) cam.top.flash:SetAlpha(.85 * (1 - t)) end, function() cam.top.flash:Hide() end)
end
local function shoot()
	local take = global("Screenshot")
	if cam.shooting or not cam.on then return end
	if not take then return cam.bar.hint:SetText("This version of the game doesn't let addons take screenshots.") end
	local this = {}
	cam.shooting = this
	P.EndTween("flash")
	P.EndTween("camera")
	cam.bar:Hide()
	pcall(GameTooltip.Hide, GameTooltip)
	-- a few frames later, so the bar has really left the screen
	P.After(.12, function() if cam.shooting == this and not pcall(take) then finished(false) end end)
	P.After(2.5, function() if cam.shooting == this then finished(false) end end) -- whatever happens the bar comes back
end
cam.Shoot = shoot
function cam.Press()
	if cam.count then return stopCountdown() end
	local left = app.db.timer
	if left == 0 then return shoot() end
	local function tick()
		if left == 0 then stopCountdown() return shoot() end
		cam.top.big:SetText(left)
		P.Sound("tap")
		left = left - 1
	end
	tick()
	cam.count = app:Every(1, tick)
end

app.onStop = function() if cam.on then cam.Leave() end end
app.onInit = function()
	local db = app.db
	if type(db.roll) ~= "table" then db.roll = {} end
	if type(db.effects) ~= "table" then db.effects = {} end
	db.filter, db.strength, db.timer = db.filter or "none", tonumber(db.strength) or 1, tonumber(db.timer) or 0
	showNames() -- the game closed with the camera open last time
	app:RegisterEvent("SCREENSHOT_SUCCEEDED", function() finished(true) end)
	app:RegisterEvent("SCREENSHOT_FAILED", function() finished(false) end)
	if not cam.hooked then
		cam.hooked = true
		UIParent:HookScript("OnShow", function() if cam.on then P.Guard(nil, "camera", cam.Leave) end end) -- Alt-Z or Escape
	end
end
-- on the phone's own event frame, so they work whatever state the app is in
P.On("PLAYER_REGEN_DISABLED", function()
	if not cam.on then return end
	cam.Leave()
	P.Print("The camera closed because a fight started.")
end)
P.On("PLAYER_LEAVING_WORLD", function() if cam.on then cam.Leave() end end)
P.On("PLAYER_LOGOUT", function() if app.db then showNames() end end)

---------------------------------------------------------------------------
-- The list of pictures, in the phone
---------------------------------------------------------------------------
app:AddScreen("roll", { title = "Pictures",
	build = function(body)
		local s = UI.Scroll(body)
		body.s, body.rows = s, {}
		s:Add(UI.Button(s.body, { text = "Open camera", onClick = function() cam.Enter() end }), 8)
		body.info = s:Paragraph("")
		body.g = s:Add(UI.Group(s.body), 14)
	end,
	onShow = function(body)
		local roll = app.db.roll
		body.info:SetText(#roll == 0 and "Pictures you take are listed here." or "The game saves the pictures in its Screenshots folder. Addons can't show them, so this lists where you took them.")
		for i = 1, math.max(#roll, #body.rows) do
			local r, p = body.rows[i], roll[i]
			if not r then
				r = body.g:Row({ glyph = "image", glyphColor = { .95, .5, .28 }, title = "", sub = "" })
				body.rows[i] = r
			end
			r:SetShown(p ~= nil)
			if p then r:Set({ title = p.sub ~= "" and p.sub or p.zone, sub = date("%b %d, %H:%M", p.t) .. (p.look and ", " .. p.look or "") .. ", " .. p.who }) end
		end
		body.g:Layout()
		body.s:Layout()
	end,
})
