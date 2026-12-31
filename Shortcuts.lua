-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Shortcuts: an app's icon on the game screen, one click away, with a red number when there is something new in it.
-- Hold an app on the home screen, drag it off the phone and let go. Or switch it on in Settings, on the app's page.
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

local function make(app)
	local b = CreateFrame("Button", nil, UIParent)
	b.app = app
	b:SetSize(SIZE, SIZE)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(20)
	P.Dressed(P.OverLook, face, b, app)
	-- red, in either style and on every wallpaper: that is what everybody looks for
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetFrameLevel(b:GetFrameLevel() + 3)
	b.badge:SetPoint("CENTER", b, "TOPRIGHT", -4, -4)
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
			self.badge:SetPoint("CENTER", self, "TOPRIGHT", -4 / s, -4 / s)
		end, nil, "spring")
	end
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
		if Phone.current == app and (Phone.JustTapped() or Phone.IsShown()) then return Phone.Hide() end -- (a click beside the phone put it away already)
		Phone.OpenApp(app.id)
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
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) self:SetAlpha(1) end)
	P.Tip(b, app.name, "Click to open it, and again to put it away.\nDrag to move. Right-click to take it off your screen.")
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
	elseif on then on.x, on.y = snap(app.id, on.x, on.y) end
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
	ghost:ClearAllPoints()
	ghost:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
	return { x = x, y = y }
end

P.On("PLAYER_LOGIN", function() P.After(0, fill) end)
P.Watch("APPS", fill)
P.Watch("BADGE", function(app) if all[app.id] then all[app.id]:Badge() end end)
P.Watch("NOTES", function() for _, b in pairs(all) do b:Badge() end end)
P.Watch("SETTING", function(k) if k == "size" then fill() end end)
