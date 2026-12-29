-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Camera: a full-screen camera. The phone and the whole interface go away (as Alt-Z does), a slim bar with the shutter and what a picture
-- can have on it (CameraLook.lua) stays at the bottom, and that goes too for the moment the picture is taken. Only the world and the chosen look are in it.
--
-- The one thing that must never fail is getting the interface back. restore() does that and nothing else. It runs when the camera
-- closes, when a fight starts (the event comes just before the game locks frames), at a loading screen, on any error in here, and
-- the game's own Alt-Z and Escape show the interface too, which goes back to this app on the phone.
local _, P = ...
local UI = P.UI
local ROLL = 60
local cam = P.Camera
local LOOKS = 5 -- looks of their own a player can keep

local NAMES = { "UnitNameOwn", "UnitNameNPC", "UnitNameFriendlyPlayerName", "UnitNameFriendlyPetName", "UnitNameFriendlyGuardianName", "UnitNameFriendlyTotemName",
	"UnitNameEnemyPlayerName", "UnitNameEnemyPetName", "UnitNameEnemyGuardianName", "UnitNameEnemyTotemName", "UnitNamePlayerGuild", "UnitNamePlayerPVPTitle",
	"UnitNameNonCombatCreatureName", "UnitNameFriendlySpecialNPCName", "UnitNameHostleNPC", "UnitNameInteractiveNPC" }

local LIGHTING = { "Brightness", "Contrast" } -- the game's own, moved while the camera is open and then put back
local POSES = { { "WAVE", "Wave" }, { "CHEER", "Cheer" }, { "FLEX", "Flex" }, { "SALUTE", "Salute" }, { "BOW", "Bow" }, { "POINT", "Point" }, { "KNEEL", "Kneel" }, { "SIT", "Sit" }, { "SLEEP", "Sleep" }, { "DANCE", "Dance" }, { "STAND", "Stand" } }

local app = P.API:RegisterApp({ id = "camera", name = "Camera", icon = P.MEDIA .. "app\\camera", mark = P.MEDIA .. "app\\camera_mark", marks = true, color = { .373, .29, .451 }, version = P.VERSION, system = true, start = "roll",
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
	for _, n in ipairs(LIGHTING) do was[n] = getVar(n) end
	app.db.names = was
	for _, n in ipairs(NAMES) do if was[n] and was[n] ~= "0" then setVar(n, "0") end end
end
local function showNames()
	local was = app.db and app.db.names
	if not was then return end
	for n, v in pairs(was) do setVar(n, v) end
	app.db.names = nil
end
-- 0 to 1, .5 is how the player has it
local function lighting()
	local was = app.db.names
	if not was then return end
	for _, n in ipairs(LIGHTING) do
		local base, look = tonumber(was[n]), n == "Contrast" and cam.LookContrast() or 0
		if base then setVar(n, tostring(math.floor(math.max(0, math.min(100, base + ((cam.set[n] or .5) - .5) * 80 + look)) + .5))) end
	end
end
-- what other addons draw outside the interface (Alt-Z leaves it on the screen)
local strays = {}
local function hideStrays()
	local walk = global("EnumerateFrames")
	if not walk then return end
	local f = walk()
	while f do
		if not (f.IsForbidden and f:IsForbidden()) and f:GetParent() == nil and f ~= UIParent and f ~= WorldFrame and f ~= cam.look and f ~= cam.bar and f ~= cam.top and f ~= cam.handle and f:IsShown() and f:GetAlpha() > 0 then
			strays[f] = f:GetAlpha()
			f:SetAlpha(0)
		end
		f = walk(f)
	end
end
local function showStrays()
	for f, a in pairs(strays) do if f:GetAlpha() == 0 then f:SetAlpha(a) end end
	wipe(strays)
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
	pcall(showStrays)
end

---------------------------------------------------------------------------
-- Settings of the picture, and looks the player keeps
---------------------------------------------------------------------------
local function copy(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and copy(v) or v end return o end
local FRESH = { filter = "none", strength = 1, scene = "auto", light = {}, lightX = .8, lightY = .84, frame = "none", caption = true, fx = {}, Brightness = .5, Contrast = .5 }
local function settings(db)
	if type(db.set) ~= "table" then
		db.set = copy(FRESH)
		db.set.filter = cam.Filter(db.filter).id
		db.set.strength = tonumber(db.strength) or 1
	end
	for k, v in pairs(FRESH) do if type(db.set[k]) ~= type(v) then db.set[k] = type(v) == "table" and {} or v end end
	db.filter, db.strength, db.effects = nil, nil, nil -- (before alpha7)
	if type(db.looks) ~= "table" then db.looks = {} end
	-- weather is gone (alpha9): what was kept with it stays, without it
	db.set.air, db.set.airAmount = nil, nil
	for _, l in ipairs(db.looks) do l.air, l.airAmount = nil, nil end
	cam.set = db.set
end
local function change() app.db.kept = nil cam.Paint() end -- it is no longer the kept look it came from
local function useLook(i)
	local look = app.db.looks[i]
	if not look then return end
	local scene = cam.set.scene
	app.db.set = copy(look)
	settings(app.db)
	cam.set.scene, app.db.kept = scene, i
	cam.Paint()
end
local function keepLook()
	local db = app.db
	if db.kept then -- again: it is taken off
		table.remove(db.looks, db.kept)
		db.kept = nil
		cam.bar.hint:SetText("Look removed.")
	elseif #db.looks >= LOOKS then
		cam.bar.hint:SetText("You have " .. LOOKS .. " looks. Pick one and click the star to make room.")
	else
		table.insert(db.looks, copy(cam.set))
		db.kept = #db.looks
		cam.bar.hint:SetText("Look saved. It's with the filters.")
	end
	cam.Paint()
end
local function pick(list) return list[math.random(#list)] end
local function shuffle()
	local s = cam.set
	s.filter, s.strength = cam.FILTERS[math.random(2, #cam.FILTERS)].id, .7 + math.random() * .3
	s.light = {}
	if math.random() < .5 then s.light[pick(cam.LIGHT).id] = .4 + math.random() * .4 end
	s.lightX, s.lightY = .12 + math.random() * .76, .62 + math.random() * .3
	s.fx = { bars = math.random() < .2 or nil }
	change()
end

---------------------------------------------------------------------------
-- The bar at the bottom
---------------------------------------------------------------------------
local THUMB, STEP = 58, 66
local TABS = { { "filters", "Filters" }, { "light", "Light" }, { "frames", "Frames" }, { "adjust", "Adjust" }, { "pose", "Pose" } }

P.Watch("SETTING", function(k) if k == "style" and cam.bar and not cam.on then cam.bar = nil end end) -- made anew in the other style
local function buildBar()
	local b = CreateFrame("Frame", nil, nil)
	cam.bar = b
	b.wmApp = app
	b:SetFrameStrata("DIALOG")
	b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	b:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
	b:SetHeight(300)
	b:EnableMouse(false) -- a drag on the world still turns the view
	local dark = P.Tex(b, "fade", "BACKGROUND")
	dark:SetAllPoints(b)
	dark:SetVertexColor(0, 0, 0, .8)
	b.pages, b.chips = {}, {}
	local function page(name, width)
		local f = CreateFrame("Frame", nil, b)
		f:SetSize(width, 90)
		f:SetPoint("BOTTOM", b, "BOTTOM", 0, 158)
		f.wide = width
		b.pages[name] = f
		return f
	end
	local function chip(parent, text, w, fn)
		local c = CreateFrame("Button", nil, parent)
		c:SetSize(w, 38)
		c.off, c.on = P.Round(c, 19, "white", .18), P.Round(c, 19, "accent", nil, "BORDER")
		if P.IsGlass() then P.Rim(c.off, c, "pill", 19) P.Rim(c.on, c, "pill", 19, "BORDER") end
		function c:Lit(on, alpha)
			self.on:SetShown(on)
			self.on:SetAlpha(alpha or 1)
			P.Paint(self.label, "SetTextColor", on and (alpha or 1) > .8 and "on" or "white")
		end
		c.label = P.Text(c, text, { size = 13, weight = "medium", color = "white", justify = "CENTER" })
		c.label:SetPoint("CENTER")
		c.on:SetShown(false)
		return P.Press(c, fn)
	end
	local function chipRow(name, list, w, fn)
		local f = page(name, #list * (w + 10))
		b.chips[name] = {}
		for i, e in ipairs(list) do
			local id, text = e.id or e[1], e.name or e[2]
			local c = chip(f, text, w, function() fn(id) end)
			c:SetPoint("LEFT", f, "LEFT", (i - 1) * (w + 10) + 5, -6)
			b.chips[name][id] = c
		end
		return f
	end

	-- filters: little pictures of what each does, then the player's own looks
	local filters = page("filters", (#cam.FILTERS + LOOKS) * STEP)
	b.thumbs, b.looks = {}, {}
	local function thumb(i, name, fn)
		local t = CreateFrame("Button", nil, filters)
		t:SetSize(THUMB, THUMB)
		t:SetPoint("TOPLEFT", filters, "TOPLEFT", (i - 1) * STEP + (STEP - THUMB) / 2, -4)
		local out = P.IsGlass() and 3 or 4
		t.ring = P.Tex(t, "squircle", "BACKGROUND")
		P.Paint(t.ring, "SetVertexColor", P.IsGlass() and P.OverLook().hi or "accent")
		t.ring:SetPoint("TOPLEFT", t, "TOPLEFT", -out, out)
		t.ring:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", out, -out)
		t.pic = P.Tex(t, "cam\\f_none")
		t.pic:SetAllPoints(t)
		if P.IsGlass() then P.GlassPicture(t, t.pic, THUMB) end
		t.label = P.Text(t, name, { size = 10, weight = "medium", color = "white", justify = "CENTER" })
		t.label:SetPoint("TOP", t, "BOTTOM", 0, -6)
		return P.Press(t, fn)
	end
	for i, f in ipairs(cam.FILTERS) do
		local t = thumb(i, f.name, function() cam.set.filter = f.id change() end)
		t.pic:SetTexture(P.MEDIA .. "cam\\f_" .. f.id) -- drawn by tools/make_art.py from the numbers in CameraLook.lua
		b.thumbs[f.id] = t
	end
	for i = 1, LOOKS do
		local t = thumb(#cam.FILTERS + i, "Look " .. i, function() useLook(i) end)
		t.star = P.Glyph(t, "star", 20, "white")
		t.star:SetPoint("CENTER")
		b.looks[i] = t
	end

	chipRow("light", cam.LIGHT, 118, function(id)
		local l = cam.set.light
		-- on and chosen; chosen already: off
		if l[id] and cam.lightPick == id then l[id] = nil else l[id] = l[id] or .6 end
		cam.lightPick = id
		change()
	end)
	local frames = chipRow("frames", cam.FRAMES, 112, function(id) cam.set.frame = id change() end)
	frames:SetWidth(frames.wide + 122)
	frames.wide = frames.wide + 122
	b.caption = chip(frames, "Words", 112, function() cam.set.caption = not cam.set.caption change() end)
	b.caption:SetPoint("LEFT", frames, "LEFT", #cam.FRAMES * 122 + 5, -6)
	-- adjust: what goes over any filter
	local list = {}
	for _, n in ipairs(LIGHTING) do if getVar(n) then list[#list + 1] = { n, n, function(v) cam.set[n] = v lighting() end, function() return cam.set[n] end } end end
	for _, e in ipairs({ { "vignette", "Vignette" }, { "grain", "Film grain" }, { "haze", "Haze" } }) do
		list[#list + 1] = { e[1], e[2], function(v) cam.set.fx[e[1]] = v > 0 and v or nil cam.PaintLook() end, function() return cam.set.fx[e[1]] or 0 end }
	end
	local adjust = page("adjust", #list * 146 + 260)
	b.sliders = {}
	for i, e in ipairs(list) do
		local sl = UI.Slider(adjust, { min = 0, max = 1, step = .05, width = 126, get = e[4], set = function(v) app.db.kept = nil e[3](v) end })
		sl:SetPoint("LEFT", adjust, "LEFT", (i - 1) * 146 + 8, -14)
		P.Text(adjust, e[2], { size = 12, weight = "medium", color = "white", alpha = .85 }):SetPoint("BOTTOMLEFT", sl, "TOPLEFT", 0, 1)
		b.sliders[e[1]] = sl
	end
	b.scene = chip(adjust, "", 132, function() cam.set.scene = ({ auto = "dark", dark = "bright", bright = "auto" })[cam.set.scene] cam.Paint() end)
	b.scene:SetPoint("LEFT", adjust, "LEFT", #list * 146 + 4, -6)
	b.bars = chip(adjust, "Cinema bars", 112, function() cam.set.fx.bars = not cam.set.fx.bars or nil change() end)
	b.bars:SetPoint("LEFT", b.scene, "RIGHT", 10, 0)
	-- poses: the character's own emotes
	local pose = chipRow("pose", POSES, 74, function(id)
		local C, do_ = rawget(_G, "C_ChatInfo"), global("DoEmote")
		if C and type(C.PerformEmote) == "function" then pcall(C.PerformEmote, id) elseif do_ then pcall(do_, id) end
	end)
	pose:SetWidth(pose.wide + 146)
	pose.wide = pose.wide + 146
	b.weapon = chip(pose, "Weapon in or out", 136, function() local f = global("ToggleSheath") if f then pcall(f) end end)
	b.weapon:SetPoint("LEFT", pose, "LEFT", #POSES * 84 + 5, -6)

	b.tabs = UI.Segment(b, { width = 560, options = TABS, get = function() return cam.tab end, set = function(v) cam.tab = v cam.Paint() end })
	b.tabs:SetPoint("BOTTOM", b, "BOTTOM", 0, 116)

	-- the row at the very bottom
	b.shutter = CreateFrame("Button", nil, b)
	b.shutter:SetSize(72, 72)
	b.shutter:SetPoint("BOTTOM", b, "BOTTOM", 0, 28)
	P.Circle(b.shutter, 72, "white", "BACKGROUND"):SetPoint("CENTER")
	P.Circle(b.shutter, 64, "black", "BORDER"):SetPoint("CENTER")
	P.Circle(b.shutter, 57, "white", "ARTWORK"):SetPoint("CENTER")
	P.Press(b.shutter, function() cam.Press() end)
	local function round(glyph, x, tipText, fn)
		local r = UI.IconButton(b, { glyph = glyph, size = 42, glyphSize = 21, color = "white", background = "white", backgroundAlpha = .18, onClick = fn })
		r:SetPoint("BOTTOM", b, "BOTTOM", x, 43)
		r:HookScript("OnEnter", function() b.hint:SetText(tipText) end) -- (the game's own tooltip is hidden with the interface)
		return r
	end
	b.shuffle = round("dice", -92, "Surprise me: a random look.", shuffle)
	b.keep = round("star", -146, "Keep this look, or remove a kept one.", keepLook)
	b.timer = chip(b, "", 96, function() app.db.timer = ({ [0] = 3, [3] = 10, [10] = 0 })[app.db.timer] or 0 cam.Paint() end)
	b.timer:SetPoint("BOTTOM", b, "BOTTOM", 114, 45)
	-- one slider for what is chosen on the page that is up: the filter, or a light
	b.amount = UI.Slider(b, { min = 0, max = 1, step = .05, width = 150, get = function()
		if cam.tab == "light" then return cam.set.light[cam.lightPick] or 0 end
		return cam.set.strength
	end, set = function(v)
		app.db.kept = nil
		if cam.tab == "light" then cam.set.light[cam.lightPick] = v else cam.set.strength = v lighting() end
		cam.PaintLook()
	end })
	b.amount:SetPoint("BOTTOM", b, "BOTTOM", 262, 43)
	b.amountName = P.Text(b, "", { size = 11, weight = "medium", color = "white", alpha = .8 })
	b.amountName:SetPoint("BOTTOMLEFT", b.amount, "TOPLEFT", 0, -1)
	b.pictures = UI.IconButton(b, { glyph = "image", size = 42, color = "white", background = "white", backgroundAlpha = .18, onClick = function() cam.Leave() app:Open("roll") end })
	b.pictures:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 28, 43)
	b.close = UI.IconButton(b, { glyph = "close", size = 42, glyphSize = 17, color = "white", background = "white", backgroundAlpha = .18, onClick = function() cam.Leave(true) end })
	b.close:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -28, 43)
	b.hint = P.Text(b, "", { size = 12, color = "white", alpha = .75, justify = "CENTER" })
	b.hint:SetPoint("BOTTOM", b, "BOTTOM", 0, 6)
	b:Hide()

	-- where the light comes from
	local h = CreateFrame("Button", nil, nil)
	cam.handle = h
	h.wmApp = app
	h:SetFrameStrata("HIGH")
	h:SetSize(46, 46)
	if P.IsGlass() then
		P.Shade(h, "round", 46)
		P.Circle(h, 46, "black", "BACKGROUND", 0, .4):SetPoint("CENTER")
		P.Tex(h, "glass\\round", "BORDER"):SetAllPoints(h)
	else
		P.Circle(h, 46, "white", "BACKGROUND", 0, .35):SetPoint("CENTER")
		P.Circle(h, 38, "black", "BORDER", 0, .45):SetPoint("CENTER")
	end
	P.Glyph(h, "sun", 22, "white"):SetPoint("CENTER")
	h:SetScript("OnMouseDown", function(self)
		self:SetScript("OnUpdate", function()
			local x, y = GetCursorPosition()
			local s = self:GetEffectiveScale()
			cam.set.lightX = math.max(0, math.min(1, x / s / cam.look:GetWidth()))
			cam.set.lightY = math.max(0, math.min(1, y / s / cam.look:GetHeight()))
			app.db.kept = nil
			cam.PaintLook()
			cam.PlaceHandle()
		end)
	end)
	local function drop(self) self:SetScript("OnUpdate", nil) end
	h:SetScript("OnMouseUp", drop)
	h:SetScript("OnHide", drop)
	h:Hide()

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

function cam.PlaceHandle()
	local h, s = cam.handle, cam.set
	h:SetShown(cam.on and not cam.shooting and cam.tab == "light" and next(s.light) ~= nil)
	h:SetPoint("CENTER", cam.look, "BOTTOMLEFT", s.lightX * cam.look:GetWidth(), s.lightY * cam.look:GetHeight())
end
-- a row is made smaller where it is wider than the screen, and keeps its distance to the tabs below it
local function fitRow(p)
	local k = math.min(1, (UIParent:GetWidth() - 30) / p.wide)
	p:SetScale(k)
	p:SetPoint("BOTTOM", cam.bar, "BOTTOM", 0, 162 / k)
end
function cam.Paint()
	local b, s, db = cam.bar, cam.set, app.db
	cam.PaintLook()
	for id, t in pairs(b.thumbs) do
		local on = id == s.filter and not db.kept
		t.ring:SetShown(on)
		P.Paint(t.label, "SetTextColor", "white", on and 1 or .7)
	end
	for i, t in ipairs(b.looks) do
		local look = db.looks[i]
		t:SetShown(look ~= nil)
		if look then
			t.pic:SetTexture(P.MEDIA .. "cam\\f_" .. cam.Filter(look.filter).id)
			t.ring:SetShown(db.kept == i)
			P.Paint(t.label, "SetTextColor", "white", db.kept == i and 1 or .7)
		end
	end
	-- the filters stay in the middle whatever number of looks follows them
	b.pages.filters.wide = (#cam.FILTERS + #db.looks) * STEP
	b.pages.filters:SetWidth(b.pages.filters.wide)
	fitRow(b.pages.filters)
	for id, c in pairs(b.chips.light) do c:Lit(s.light[id] ~= nil, cam.lightPick == id and 1 or .55) end
	for id, c in pairs(b.chips.frames) do c:Lit(s.frame == id) end
	b.caption:Lit(s.caption)
	b.caption:SetShown(s.frame ~= "none" and s.frame ~= "border")
	for name, p in pairs(b.pages) do p:SetShown(cam.tab == name) end
	for _, sl in pairs(b.sliders) do sl:Refresh() end
	b.bars:Lit(s.fx.bars or false)
	b.scene.label:SetText(({ auto = "Scene: auto", dark = "Scene: dark", bright = "Scene: bright" })[s.scene])
	b.timer.label:SetText(db.timer == 0 and "Timer off" or "Timer " .. db.timer .. "s")
	b.timer:Lit(db.timer > 0)
	P.Paint(b.keep.glyph, "SetVertexColor", db.kept and "warn" or "white")
	local name
	if cam.tab == "filters" then name = s.filter ~= "none" and "Filter strength"
	elseif cam.tab == "light" then
		for _, l in ipairs(cam.LIGHT) do if l.id == cam.lightPick and s.light[l.id] then name = l.name .. " strength" end end
	end
	b.amount:SetShown(name and true or false)
	b.amountName:SetShown(name and true or false)
	if name then b.amountName:SetText(name) b.amount:Refresh() end
	lighting()
	cam.PlaceHandle()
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
	for _, f in ipairs({ cam.look or false, cam.bar or false, cam.top or false, cam.handle or false }) do if f then f:Hide() end end
	-- the text of the last picture must not come up now
	P.After(1, function() if not cam.on then captured(true) end end)
	if back then P.Phone.Show(true) end
end

local function enter()
	if not cam.look then cam.BuildLook() end
	if not cam.bar then P.Dressed(P.IsGlass() and P.OverLook or nil, buildBar) end
	local s = UIParent:GetEffectiveScale()
	for _, f in ipairs({ cam.look, cam.bar, cam.top, cam.handle }) do f:SetScale(s) end
	-- everything must fit across the screen
	for _, p in pairs(cam.bar.pages) do fitRow(p) end
	cam.tab = "filters"
	cam.bar.tabs:Refresh()
	cam.on = true
	UIParent:Hide()
	local vis = global("SetUIVisibility") -- nameplates
	if vis then pcall(vis, false) end
	hideNames()
	captured(false)
	hideStrays()
	cam.look:Show()
	cam.top:Show()
	cam.bar:Show()
	cam.Paint()
	cam.bar.hint:SetText("Drag to look around, scroll to zoom. Escape goes back to your phone.")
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
	cam.PlaceHandle()
	if not ok then return cam.bar.hint:SetText("The game didn't take that one. Try again in a moment.") end
	local roll = app.db.roll
	table.insert(roll, 1, { t = time(), zone = P.Readable(GetZoneText()) or "", sub = P.Readable(GetSubZoneText()) or "", who = P.Readable(UnitName("player")) or "", look = cam.set.filter ~= "none" and cam.Filter(cam.set.filter).name or nil })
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
	cam.handle:Hide()
	pcall(hideStrays) -- some may have come up since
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
	settings(db)
	db.timer = tonumber(db.timer) or 0
	showNames() -- the game closed with the camera open last time
	app:RegisterEvent("SCREENSHOT_SUCCEEDED", function() finished(true) end)
	app:RegisterEvent("SCREENSHOT_FAILED", function() finished(false) end)
	if not cam.hooked then
		cam.hooked = true
		UIParent:HookScript("OnShow", function() -- Alt-Z or Escape: out of the lens, but not out of the app
			if not cam.on then return end
			P.Guard(nil, "camera", cam.Leave)
			P.After(.05, function() -- (not in the same key press: that would put the phone away again)
				if cam.on or cam.opening or P.InCombat() or P.Phone.IsShown() then return end
				P.Phone.OpenApp("camera", "roll")
				P.Phone.SettleApp()
			end)
		end)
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
