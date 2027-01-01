-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Notify: notifications (banner in the phone, card on the game screen while it is away, list) and the panel under the status bar
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts
local notes = {} -- newest first, this session only
P.notes = notes
-- how many the player hasn't seen yet: of one app, or of all. Seen is what was on the screen: in the panel, or with its app open
function P.Unseen(app)
	local n = 0
	for _, x in ipairs(notes) do if not x.seen and (not app or x.app == app) then n = n + 1 end end
	return n
end
function P.Seen(app)
	if P.Unseen(app) == 0 then return end
	for _, x in ipairs(notes) do if not app or x.app == app then x.seen = true end end
	P.Emit("NOTES")
end
-- What came in, kept over a /reload: Settings, Notifications, What came in. { when, app, title, text }, the newest first
local MOST = 50
local function keep(n)
	local log = P.db.noteLog
	table.insert(log, 1, { time(), n.app.name, P.Readable(n.title) or "", P.Readable(n.text) or "" })
	while #log > MOST do table.remove(log) end
end

local function ago(t)
	local s = GetTime() - t
	return s < 60 and "now" or s < 3600 and math.floor(s / 60) .. "m" or math.floor(s / 3600) .. "h"
end

local function noteCard(parent, dark, wide)
	local c = CreateFrame("Button", nil, parent)
	wide = wide or 328
	c:SetSize(wide, 66)
	if P.IsGlass() then
		if parent == UIParent then P.Rim(P.Round(c, 20, "back", .97), c, "card", 20) -- over the game: nothing of the phone's is behind it
		elseif dark then P.GlassBox(c, "card", 20, 23, true)
		else P.Round(c, 20, "surface") end
	elseif dark then P.Round(c, 20, { .1, .1, .14 }) else P.Round(c, 20, "white", .14) end
	c.icon = P.AppIcon(c, 40)
	c.icon:SetPoint("LEFT", c, "LEFT", 13, 0)
	c.title = P.Text(c, "", { size = 14, weight = "medium", color = "ink", width = wide - 123 })
	c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 64, -11)
	c.text = P.Text(c, "", { size = 12, color = "ink", alpha = .8, width = wide - 78, lines = 2 })
	c.text:SetPoint("TOPLEFT", c, "TOPLEFT", 64, -29)
	c.at = P.Text(c, "", { size = 11, color = "ink", alpha = .6, justify = "RIGHT" })
	c.at:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -13)
	function c:SetNote(n)
		self.note = n
		self.icon:SetApp(n.app)
		self.title:SetText(n.title)
		self.text:SetText(n.text)
		self.at:SetText(ago(n.at))
		-- one line of text: both sit in the middle
		local down = self.text:GetStringHeight() < 24 and 4 or 0
		self.title:SetPoint("TOPLEFT", self, "TOPLEFT", 64, -11 - down)
		self.text:SetPoint("TOPLEFT", self, "TOPLEFT", 64, -30 - down)
		self.at:SetPoint("TOPRIGHT", self, "TOPRIGHT", -14, -13 - down)
	end
	return P.Press(c, function(self) P.OpenNote(self.note) end)
end

local function drop(n)
	for i = #notes, 1, -1 do if notes[i] == n then table.remove(notes, i) end end
	P.Emit("NOTES")
end
function P.OpenNote(n)
	drop(n)
	if ph.banner then ph.banner:Hide() end
	Phone.OpenApp(n.app.id, n.screen, n.arg)
end

---------------------------------------------------------------------------
-- Arriving
---------------------------------------------------------------------------
local away
local function slide(f, key, y0, y1, point)
	local fresh = not f:IsShown()
	f:Show()
	f.token = (f.token or 0) + 1
	local token = f.token
	local function at(y) f:SetPoint("TOP", f:GetParent(), "TOP", 0, y) P.Follow() end
	if fresh then f.y = y0 end -- one that is up already just changes its words
	f:SetAlpha(1)
	P.Move(f, "y", y1, .42, at, nil, "spring")
	P.After(5, function()
		if f.token ~= token or not f:IsShown() then return end
		P.Move(f, "y", y0, .26, at, function() f:Hide() end, "away")
	end)
end

-- -> true when it was kept (false: the player muted this app)
function P.Notify(app, o)
	if not P.db or P.db.muted[app.id] then return false end
	local n = { app = app, title = tostring(o.title or app.name), text = tostring(o.text or ""), at = GetTime(), screen = o.screen, arg = o.arg }
	table.insert(notes, 1, n)
	if #notes > 30 then notes[31] = nil end
	n.seen = Phone.IsShown() and not Phone.locked and (Phone.current == app or P.CenterShown()) or nil
	keep(n)
	P.Emit("NOTES")
	if P.db.dnd and not o.urgent then return true end
	if not o.silent then P.Sound("note") end
	if Phone.IsShown() then
		if Phone.locked or P.CenterShown() or not P.db.banners then return true end -- the list on screen has it
		if not ph.banner then
			local layer = Phone.Layer("banner")
			ph.banner = noteCard(layer, true)
			P.Shadow(ph.banner, 12, .5)
			ph.banner:Hide()
		end
		ph.banner:SetNote(n)
		slide(ph.banner, "banner", 70, -48)
	elseif P.db.awayBanners and (o.urgent or not P.InCombat()) then
		if not away then
			away = noteCard(UIParent, true)
			away:SetFrameStrata("DIALOG")
			P.Shadow(away, 12, .5)
			away:Hide()
		end
		away:SetNote(n)
		slide(away, "away", 80, -90)
	end
	return true
end
P.Watch("PHONE", function(on)
	if on and away then away:Hide() end
	if on and Phone.current and not Phone.locked then P.Seen(Phone.current) end
end)

---------------------------------------------------------------------------
-- Lists: on the lock screen and in the panel
---------------------------------------------------------------------------
function P.FillLock()
	local l = ph.lock
	l.cards = l.cards or {}
	for i = 1, 4 do
		local n = notes[i]
		if n and not l.cards[i] then
			l.cards[i] = P.Dressed(P.IsGlass() and P.LockLook or nil, noteCard, l.notes, false, P.W - 32)
			l.cards[i]:SetPoint("TOPLEFT", l.notes, "TOPLEFT", 0, -(i - 1) * 74)
		end
		if l.cards[i] then
			l.cards[i]:SetShown(n ~= nil)
			if n then l.cards[i]:SetNote(n) end
		end
	end
end

function P.CenterShown() return ph.center ~= nil and ph.center.open == true end

local function fillCenter()
	local c = ph.center
	for i = 1, math.max(#notes, #c.cards) do
		local card, n = c.cards[i], notes[i]
		if not card then
			card = noteCard(c.scroll.body, false, P.W - 32)
			c.cards[i] = card
			c.scroll:Add(card, i == 1 and 0 or 8)
		end
		card:SetShown(n ~= nil)
		if n then card:SetNote(n) end
	end
	c.scroll:Layout()
	c.none:SetShown(#notes == 0)
	c.clear:SetShown(#notes > 0)
end

function P.BuildCenter()
	local c = Phone.Layer("center")
	ph.center, c.cards = c, {}
	c:EnableMouse(true)
	c:SetClipsChildren(true)
	-- what is in it is uncovered as the lower edge comes down
	local inner = CreateFrame("Frame", nil, c)
	inner:SetSize(P.W, P.H)
	inner:SetPoint("TOPLEFT")
	c.inner = inner
	if P.IsGlass() then
		local back = CreateFrame("Frame", nil, c) -- (a frame of its own, or the lower edge wouldn't cut it)
		back:SetFrameLevel(c:GetFrameLevel())
		back:SetAllPoints(ph.screen)
		P.PagePicture(back)
	else P.Glass(c, { .05, .05, .08 }) end
	local tiles = {
		{ "moon", "Quiet", function() return P.db.dnd end, function() P.Set("dnd", not P.db.dnd) end },
		{ "sound", "Sound", function() return P.db.sound end, function() P.Set("sound", not P.db.sound) end },
		P.IsGlass() and { "palette", "Look", function() return false end, function() Phone.OpenApp("settings", "look") end }
			or { "sun", "Light", function() return P.db.theme == "light" end, function() P.Set("theme", P.db.theme == "light" and "dark" or "light") end },
		{ "gear", "Settings", function() return false end, function() Phone.OpenApp("settings") end },
	}
	c.tiles = {}
	local step = (P.W - 24) / 4
	for i, t in ipairs(tiles) do
		local b = CreateFrame("Button", nil, inner)
		b:SetSize(step - 8, 76)
		b:SetPoint("TOPLEFT", inner, "TOPLEFT", 16 + (i - 1) * step, -58)
		b.off, b.on = P.IsGlass() and P.Round(b, 20, "surface") or P.Round(b, 20, "white", .13), P.Round(b, 20, "accent", nil, "BORDER")
		if P.IsGlass() then P.Rim(b.on, b, "card", 20, "BORDER") end
		local pic, word = P.Glyph(b, t[1], 26, "ink"), P.Text(b, t[2], { size = 11, weight = "medium", color = "ink" })
		pic:SetPoint("TOP", b, "TOP", 0, -14)
		word:SetPoint("BOTTOM", b, "BOTTOM", 0, 11)
		function b:Refresh()
			local on = t[3]()
			self.on:SetShown(on)
			P.Paint(pic, "SetVertexColor", on and "on" or "ink")
			P.Paint(word, "SetTextColor", on and "on" or "ink")
		end
		P.Press(b, function() t[4]() for _, x in ipairs(c.tiles) do x:Refresh() end end)
		c.tiles[i] = b
	end
	P.Text(inner, "Notifications", { size = 18, weight = "bold", color = "ink" }):SetPoint("TOPLEFT", inner, "TOPLEFT", 20, -156)
	c.clear = P.UI.Button(inner, { text = "Clear", style = P.IsGlass() and "soft" or "plain", width = 62, height = 30, size = 13, onClick = function() wipe(notes) P.Emit("NOTES") end })
	c.clear:SetPoint("TOPRIGHT", inner, "TOPRIGHT", -16, -151)
	c.none = P.Text(inner, "No new notifications.", { size = 14, color = "ink", alpha = .55 })
	c.none:SetPoint("TOPLEFT", inner, "TOPLEFT", 20, -192)
	local area = CreateFrame("Frame", nil, inner)
	area:SetSize(P.W, P.H - 190 - P.HOME)
	area:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, -190)
	c.scroll = P.UI.Scroll(area)
	c:Hide()
end
-- k: how far it is down. Its top edge stays put, so its round corners stay in the phone's; the lower edge comes down.
local function centerAt(k)
	local c = ph.center
	c:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", 0, 0)
	c:SetPoint("BOTTOMRIGHT", ph.screen, "BOTTOMRIGHT", 0, P.H - math.max(100, P.H * k))
	c:SetAlpha(P.Part(k, 0, .12))
	c.inner:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 14 * (1 - k)) -- no further, or it would run into the clock
	c.inner:SetAlpha(P.Part(k, .15, .6))
end
function P.ToggleCenter(on)
	local c = ph.center
	if not c then return end
	if on == nil then on = not c.open end
	if on == (c.open or false) then return end
	c.open = on
	if on then
		P.ToggleRecent(false)
		P.HideSecure()
		for _, b in ipairs(c.tiles) do b:Refresh() end
		c:Show()
		fillCenter()
		P.Seen()
		if ph.banner then ph.banner:Hide() end
		P.Move(c, "k", 1, .44, centerAt, nil, "swift")
	else
		P.Move(c, "k", 0, .26, centerAt, function() c:Hide() P.Emit("MOVED") end)
	end
	Phone.PaintStatus()
end
P.Watch("NOTES", function()
	if not ph.center then return end
	if P.CenterShown() then fillCenter() end
	if Phone.locked then P.FillLock() end
end)
