-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Shortcuts: an app's icon on the game screen, one click away, with a red number when there is something new in it.
-- Hold an app on the home screen, drag it off the phone and let go. Or switch it on in Settings, on the app's page.
-- Let go over a button of an action bar, and it locks in there (see further down).
-- P.db.shortcuts[app id] = { x, y }: its middle, in the game screen's units from below on the left.
local _, P = ...
local Phone = P.Phone
local SIZE, NEAR, GAP = 46, 9, 8
local all, ghost = {}, nil

local function news(app) -- the number, and whether there is something without one
	if app.badge > 0 then return app.badge end
	for _, n in ipairs(P.notes) do if n.app == app then return 0, true end end
	return 0, false
end
local function face(host, app)
	P.Shade(host, "tile", SIZE)
	local function tile(file, layer, order, color, alpha)
		local t = P.Tex(host, file, layer, order)
		t:SetAllPoints(host)
		if color then P.Paint(t, "SetVertexColor", color, alpha) end
		return t
	end
	tile("glass\\tile_mask", "BACKGROUND", 1, "back", .92)
	tile("glass\\tile_mask", "BACKGROUND", 2, "accent", .45)
	tile("glass\\tile", "ARTWORK", 3)
	local pic = host:CreateTexture(nil, "ARTWORK", nil, 1)
	pic:SetPoint("CENTER")
	if app.mark then
		pic:SetTexture(P.MarkFile(app, 28))
		pic:SetSize(28, 28)
		P.Paint(pic, "SetVertexColor", "ink")
	else
		pic:SetTexture(app.icon)
		pic:SetSize(34, 34)
	end
end
local function place(b)
	local at, w, h = b.at, UIParent:GetWidth(), UIParent:GetHeight()
	at.x, at.y = math.max(SIZE / 2 + 2, math.min(w - SIZE / 2 - 2, at.x)), math.max(SIZE / 2 + 2, math.min(h - SIZE / 2 - 2, at.y))
	b:ClearAllPoints()
	b:SetPoint("CENTER", UIParent, "BOTTOMLEFT", at.x, at.y)
end
local function pointer()
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	return x / s, y / s
end
-- it lines up with the ones it comes close to
local function snap(id, x, y)
	for other, b in pairs(all) do
		if other ~= id and b:IsShown() then
			local dx, dy = x - b.at.x, y - b.at.y
			if math.abs(dx) < SIZE + GAP + NEAR and math.abs(dy) < SIZE + GAP + NEAR then
				if math.abs(dx) < NEAR then x = b.at.x elseif math.abs(math.abs(dx) - SIZE - GAP) < NEAR then x = b.at.x + (dx > 0 and 1 or -1) * (SIZE + GAP) end
				if math.abs(dy) < NEAR then y = b.at.y elseif math.abs(math.abs(dy) - SIZE - GAP) < NEAR then y = b.at.y + (dy > 0 and 1 or -1) * (SIZE + GAP) end
			end
		end
	end
	return x, y
end

local function badge(b, corner, x, y) -- red, in either style and on every wallpaper: that is what everybody looks for
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetFrameLevel(b:GetFrameLevel() + 3)
	b.badge:SetPoint("CENTER", b, corner, x, y)
	b.badge.bg = P.Round(b.badge, 9, { .93, .19, .17 })
	b.badge.n = P.Text(b.badge, "", { size = 11, weight = "bold", color = { 1, 1, 1 }, justify = "CENTER" })
	b.badge.n:SetPoint("CENTER")
	function b:Badge()
		local n, dot = news(self.app)
		local grown = self.count and (n > self.count or dot and not self.dot)
		self.count, self.dot = n, dot
		self.badge:SetShown(n > 0 or dot or false)
		self.badge.n:SetText(n > 0 and (n > 99 and "99+" or n) or "")
		self.badge:SetSize(n > 99 and 30 or n > 9 and 24 or 18, 18)
		if not grown then return end
		P.Tween(self.badge, .4, function(t)
			local s = math.max(.3, P.Lerp(.3, 1, t))
			self.badge:SetScale(s)
			self.badge:SetPoint("CENTER", self, corner, x / s, y / s)
		end, nil, "spring")
	end
end
-- open it, or put it away if it's what is open
function P.Flip(app)
	if Phone.current == app and (Phone.JustTapped() or Phone.IsShown()) then return Phone.Hide() end -- (a click beside the phone put it away already)
	Phone.OpenApp(app.id)
end

---------------------------------------------------------------------------
-- On an action bar. A slot there takes only spells, items and macros: so the app gets a small macro that opens it, "/phone market", and that goes in
-- the slot like any other: it moves, has a key and comes off as everything there does. The game can't show our icon for it, so we lay it on the button.
-- Nothing is written into the game's buttons.
---------------------------------------------------------------------------
local BARS = { { "ActionButton", "MainActionBar" }, { "MultiBarBottomLeftButton", "MultiBarBottomLeft" }, { "MultiBarBottomRightButton", "MultiBarBottomRight" }, { "MultiBarRightButton", "MultiBarRight" },
	{ "MultiBarLeftButton", "MultiBarLeft" }, { "MultiBar5Button", "MultiBar5" }, { "MultiBar6Button", "MultiBar6" }, { "MultiBar7Button", "MultiBar7" } }
local faces = {}
local function plain(v) if rawget(_G, "issecretvalue") and issecretvalue(v) then return nil end return v end
local function eachButton(fn)
	for _, d in ipairs(BARS) do
		local bar = rawget(_G, d[2])
		for i = 1, 12 do
			local b = rawget(_G, d[1] .. i)
			if b and b:IsVisible() or b and bar and bar:IsVisible() and i <= (tonumber(plain(bar.numButtonsShowable)) or 0) then
				local r = fn(b)
				if r then return r end
			end
		end
	end
end
-- all macros: those that open an app, and the names that are taken. A macro counts by what it does, whatever it's called
local function macros()
	local ours, names = {}, {}
	if not rawget(_G, "GetNumMacros") or not rawget(_G, "GetMacroInfo") then return ours, names end
	local all_, own = GetNumMacros()
	local first = rawget(_G, "MAX_ACCOUNT_MACROS") or 120
	local function read(i)
		local name, _, body = GetMacroInfo(i)
		name, body = plain(name), plain(body)
		if not name then return end
		local id = type(body) == "string" and body:match("^/phone (%S+)%s*$")
		for _, app in ipairs(id and P.order or {}) do if app.id:lower() == id:lower() then ours[app.id] = ours[app.id] or { i, name } names[name] = names[name] or app return end end
		names[name] = false
	end
	for i = 1, all_ or 0 do read(i) end
	for i = first + 1, first + (own or 0) do read(i) end
	return ours, names
end
local function slotOf(b) return tonumber(plain(b.action)) end
-- the button under the pointer that could take an app now
local function slotUnder()
	if InCombatLockdown() or not (rawget(_G, "PlaceAction") and rawget(_G, "PickupMacro") and rawget(_G, "CreateMacro")) then return end
	local x, y = GetCursorPosition()
	return eachButton(function(b)
		local s, l = b:GetEffectiveScale(), b:GetLeft()
		if l and slotOf(b) and x >= l * s and x <= b:GetRight() * s and y >= b:GetBottom() * s and y <= b:GetTop() * s then return b end
	end)
end
local function lay()
	for _, f in pairs(faces) do f.keep = nil end
	local _, names = macros()
	if next(names) ~= nil and rawget(_G, "GetActionInfo") then
		local text = rawget(_G, "C_ActionBar") and C_ActionBar.GetActionText or rawget(_G, "GetActionText")
		eachButton(function(b)
			local slot = slotOf(b)
			local name = slot and plain((GetActionInfo(slot))) == "macro" and text and plain(text(slot))
			local app = name and names[name]
			if not app or not P.Enabled(app) then return end
			local f = faces[b]
			if not f then
				f = CreateFrame("Frame", nil, b)
				f:SetPoint("CENTER")
				f:SetSize(SIZE, SIZE)
				f:SetFrameLevel(b:GetFrameLevel() + 1) -- over the picture and the macro's name, under the key
				f.looks = {}
				badge(f, "TOPLEFT", 6, -6) -- (the key is at the right)
				f:SetScript("OnUpdate", function(self) self:SetAlpha(b.GetButtonState and b:GetButtonState() == "PUSHED" and .7 or 1) self.light:SetShown(b:IsMouseOver()) end)
				f.light = P.Tex(f, "glass\\tile_mask", "OVERLAY")
				f.light:SetAllPoints(f)
				f.light:SetVertexColor(1, 1, 1, .16)
				f.light:Hide()
				faces[b] = f
			end
			f:SetScale((b:GetWidth() or SIZE) / SIZE)
			if f.app ~= app then
				f.app, f.count, f.dot = app, nil, nil
				for _, h in pairs(f.looks) do h:Hide() end
				local h = f.looks[app.id]
				if not h then
					h = CreateFrame("Frame", nil, f)
					h:SetAllPoints(f)
					h:SetFrameLevel(f:GetFrameLevel())
					local t = P.Tex(h, "glass\\tile_mask", "BACKGROUND", 0) -- nothing of the macro's own picture shines through
					t:SetAllPoints(h)
					t:SetVertexColor(0, 0, 0)
					P.Dressed(P.OverLook, face, h, app)
					f.looks[app.id] = h
				end
				h:Show()
			end
			f.keep = true
			f:Badge()
		end)
	end
	for _, f in pairs(faces) do f:SetShown(f.keep or false) end
end
local soon
local function laySoon()
	if soon then return end
	soon = true
	P.After(.05, function() soon = nil lay() end)
end
-- true when it's in. What was in that slot is then on the pointer, as always in the game
local function lock(app, b)
	local slot = slotOf(b)
	if InCombatLockdown() or not slot then return false end
	local ours, names = macros()
	if not ours[app.id] then
		local name = app.name:sub(1, 16)
		if names[name] ~= nil then name = ("App " .. app.name):sub(1, 16) end
		local body = "/phone " .. app.id:lower()
		if not pcall(CreateMacro, name, "INV_Misc_PocketWatch_01", body) then pcall(CreateMacro, name, "INV_Misc_PocketWatch_01", body, true) end
		ours = macros()
		if not ours[app.id] then P.Print("There is no room for another macro, and " .. app.name .. " needs one to stand on an action bar. Delete one you don't use, then try again.") return false end
	end
	if rawget(_G, "ClearCursor") then ClearCursor() end
	PickupMacro(ours[app.id][1])
	PlaceAction(slot)
	laySoon()
	return true
end
P.faces = faces
for e in ("ACTIONBAR_SLOT_CHANGED ACTIONBAR_PAGE_CHANGED UPDATE_BONUS_ACTIONBAR UPDATE_MACROS UPDATE_SHAPESHIFT_FORM PLAYER_ENTERING_WORLD EDIT_MODE_LAYOUTS_UPDATED"):gmatch("%S+") do P.On(e, laySoon) end

local function make(app)
	local b = CreateFrame("Button", nil, UIParent)
	b.app = app
	b:SetSize(SIZE, SIZE)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(20)
	P.Dressed(P.OverLook, face, b, app)
	badge(b, "TOPRIGHT", -4, -4)
	-- a right-click brings up a small cross to take it away with
	b.away = P.UI.IconButton(b, { glyph = "close", size = 20, glyphSize = 10, color = { 1, 1, 1 }, onClick = function() P.Shortcut(app, false) end })
	P.Circle(b.away, 20, { .1, .1, .12 }, "BACKGROUND"):SetPoint("CENTER")
	b.away:SetPoint("CENTER", b, "TOPLEFT", 3, -3)
	b.away:SetFrameLevel(b:GetFrameLevel() + 4)
	b.away:Hide()
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			self.away:SetShown(not self.away:IsShown())
			self.token = (self.token or 0) + 1
			local mine = self.token
			return P.After(5, function() if self.token == mine then self.away:Hide() end end)
		end
		self.away:Hide()
		P.Flip(app)
	end)
	b:SetScript("OnMouseDown", function(self) self:SetAlpha(.75) end)
	b:SetScript("OnMouseUp", function(self) self:SetAlpha(1) end)
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnDragStart", function(self)
		local x, y = pointer()
		local dx, dy = x - self.at.x, y - self.at.y
		self:SetScript("OnUpdate", function()
			local px, py = pointer()
			self.at.x, self.at.y = snap(app.id, px - dx, py - dy)
			place(self)
			self.over = slotUnder()
			self:SetAlpha(self.over and 0 or 1)
			P.GhostShortcut(self.over and app or nil)
		end)
	end)
	b:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		self:SetAlpha(1)
		P.GhostShortcut()
		if self.over and lock(app, self.over) then P.Shortcut(app, false) end
		self.over = nil
	end)
	P.Tip(b, app.name, "Click to open it, and again to put it away.\nDrag to move, also onto an action bar. Right-click to take it off your screen.")
	return b
end

local function fill()
	if not P.db then return end
	for id, b in pairs(all) do if not P.db.shortcuts[id] or not P.apps[id] or not P.Enabled(P.apps[id]) then b:Hide() end end
	for id, at in pairs(P.db.shortcuts) do
		local app = P.apps[id]
		if app and P.Enabled(app) then
			all[id] = all[id] or make(app)
			all[id].at = at
			place(all[id])
			all[id].away:Hide()
			all[id]:Badge()
			all[id]:Show()
		end
	end
end
-- on: true, or where: { x, y }. false: away with it
function P.Shortcut(app, on)
	if on == true then -- under each other, beside the middle of the screen on the left
		local n = 0
		for _ in pairs(P.db.shortcuts) do n = n + 1 end
		on = { x = 60 + math.floor(n / 6) * (SIZE + GAP), y = UIParent:GetHeight() * .62 - n % 6 * (SIZE + GAP) }
	elseif on and on.slot and lock(app, on.slot) then return
	elseif on then on.slot = nil on.x, on.y = snap(app.id, on.x, on.y) end
	P.db.shortcuts[app.id] = on or nil
	fill()
end
function P.HasShortcut(app) return P.db.shortcuts[app.id] ~= nil end
P.shortcuts = all

-- While an app is dragged off the phone (Home.lua): what it will be there. Is the pointer beside the phone?
function P.BesidePhone()
	local shell = Phone.parts.shell
	local x, y = GetCursorPosition()
	local s = shell:GetEffectiveScale()
	return x < shell:GetLeft() * s - 6 or x > shell:GetRight() * s + 6 or y < shell:GetBottom() * s - 6 or y > shell:GetTop() * s + 6
end
function P.GhostShortcut(app)
	if ghost and ghost.app ~= app then ghost:Hide() ghost = nil end
	if not app then return end
	if not ghost then
		ghost = CreateFrame("Frame", nil, UIParent)
		ghost.app = app
		ghost:SetSize(SIZE, SIZE)
		ghost:SetFrameStrata("DIALOG")
		ghost:SetAlpha(.85)
		P.Dressed(P.OverLook, face, ghost, app)
	end
	local x, y = snap(app.id, pointer())
	local over, k = slotUnder(), 1
	if over then -- it shows where it would lock in
		local s = over:GetEffectiveScale() / UIParent:GetEffectiveScale()
		k = over:GetWidth() * s / SIZE
		x, y = (over:GetLeft() + over:GetRight()) / 2 * s, (over:GetTop() + over:GetBottom()) / 2 * s
	end
	ghost:SetScale(k)
	ghost:SetAlpha(over and 1 or .85)
	ghost:ClearAllPoints()
	ghost:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k, y / k)
	return { x = x, y = y, slot = over }
end

P.On("PLAYER_LOGIN", function() P.After(0, fill) end)
P.Watch("APPS", function() fill() laySoon() end)
P.Watch("BADGE", function(app) if all[app.id] then all[app.id]:Badge() end for _, f in pairs(faces) do if f.app == app then f:Badge() end end end)
P.Watch("NOTES", function() for _, b in pairs(all) do b:Badge() end for _, f in pairs(faces) do if f.app then f:Badge() end end end)
P.Watch("SETTING", function(k) if k == "size" then fill() end end)
