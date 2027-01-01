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
	if P.Prompting() then return true end -- a question is on the screen: nothing lies over it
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
-- A question with two buttons, in our look
---------------------------------------------------------------------------
-- The game asks in a window of its own, a summon or an invite. An app that brought it about shows it as a card of ours: in the middle of the phone, or
-- in the place of the game's window while the phone is away. Our two buttons press the game's two: what happens then, and when they can be pressed,
-- stays the game's business. An app can ask something of its own the same way, without which.
--   o: { which = the game's name for it, title, text or text(), note() = what stands at the right, picture, yes, no, alive() = false: it is over,
--        pressed(yes), gone(answered) } -> true when it is up
local WIDE = 360
local card, asks = {}, nil
local function theirs(which)
	if not which then return nil end
	local ok, _, d = pcall(rawget(_G, "StaticPopup_Visible") or error, which)
	return ok and type(d) == "table" and d.GetButton1 and d or nil
end
local function build()
	local c = CreateFrame("Button", nil, UIParent)
	c:SetSize(WIDE, 160)
	c:SetFrameStrata("FULLSCREEN_DIALOG")
	c:EnableMouse(true)
	if P.IsGlass() then P.Rim(P.Round(c, 22, "back", .97), c, "card", 22) else P.Round(c, 22, { .1, .1, .14 }) end
	P.Shadow(c, 14, .55)
	c.cover = CreateFrame("Frame", nil, c) -- over the game's window, which is there unseen: a click must not find it
	c.cover:SetFrameStrata("FULLSCREEN")
	c.cover:EnableMouse(true)
	c.picture = P.UI.Picture(c, 44)
	c.picture:SetPoint("TOPLEFT", c, "TOPLEFT", 16, -16)
	c.title = P.Text(c, "", { size = 17, weight = "bold", color = "ink", width = WIDE - 128 })
	c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 74, -17)
	c.note = P.Text(c, "", { size = 13, color = "ink", alpha = .6, justify = "RIGHT", width = 36 })
	c.note:SetPoint("TOPRIGHT", c, "TOPRIGHT", -16, -20)
	c.text = P.Text(c, "", { size = 14, color = "ink", alpha = .85, width = WIDE - 96, lines = 5 })
	c.text:SetPoint("TOPLEFT", c, "TOPLEFT", 74, -41)
	local function press(k)
		return function()
			local o = asks
			if not o then return end
			local d = theirs(o.which)
			if o.which and not d then return end
			local g = d and d["GetButton" .. k](d)
			if g and g.IsEnabled and not g:IsEnabled() then return end -- (the game doesn't take it now)
			c.answered = true
			if o.pressed then P.Guard(c.app, "prompt", o.pressed, k == 1) end
			if g then g:Click() end
			if asks == o then c:Hide() end
		end
	end
	c.no = P.UI.Button(c, { text = "", style = "soft", width = 150, onClick = press(2) })
	c.no:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 16, 16)
	c.yes = P.UI.Button(c, { text = "", width = 150, onClick = press(1) })
	c.yes:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -16, 16)
	function c:Say()
		self.title:SetText(asks.title)
		self.text:SetText(type(asks.text) == "function" and asks.text() or asks.text or "")
		self.note:SetText(asks.note and asks.note() or "")
		self:SetHeight(math.max(60, 41 + self.text:GetStringHeight()) + 16 + self.yes:GetHeight() + 16)
		for k, b in pairs({ [1] = self.yes, [2] = self.no }) do
			local g = self.dialog and self.dialog["GetButton" .. k](self.dialog)
			local on = not g or not g.IsEnabled or g:IsEnabled()
			b:SetAlpha(on and 1 or .4) b:EnableMouse(on and true or false)
		end
	end
	function c:Place() -- in the phone with the page dark behind it, or on the game screen
		local on = Phone.IsShown() and not Phone.closing
		self.inside = on
		if on and not self.dim then
			self.dim = Phone.Layer("alert")
			self.dim:EnableMouse(true)
			P.Glass(self.dim, "black", .5)
		end
		if self.dim then self.dim:SetShown(on) end
		local wide = on and math.min(WIDE, P.W - 24) or WIDE
		self:SetScale(on and ph.screen:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1)
		self:SetWidth(wide)
		self.title:SetWidth(wide - 128) self.text:SetWidth(wide - 96)
		self.yes:SetWidth((wide - 42) / 2) self.no:SetWidth((wide - 42) / 2)
		self:ClearAllPoints()
		if on then self:SetPoint("CENTER", ph.screen, "CENTER", 0, 0)
		elseif self.dialog then self:SetPoint("CENTER", self.dialog, "CENTER", 0, 0)
		else self:SetPoint("TOP", UIParent, "TOP", 0, -100) end
		self.cover:SetShown(self.dialog ~= nil)
		self.cover:ClearAllPoints()
		if self.dialog then self.cover:SetAllPoints(self.dialog) end
	end
	c:SetScript("OnUpdate", function(self, dt)
		self.t = (self.t or 0) + dt
		if not asks or asks.which and theirs(asks.which) ~= self.dialog or asks.alive and not asks.alive() then return self:Hide() end -- answered, run out, or taken back
		if self.inside ~= (Phone.IsShown() and not Phone.closing) then self:Place() self:Say() end
		if self.t > .2 then self.t = 0 self:Say() end
	end)
	c:SetScript("OnHide", function(self)
		if self.dialog then self.dialog:SetAlpha(1) end -- (the game uses the same window for other questions)
		if self.dim then self.dim:Hide() end
		local o = asks
		self.dialog, asks = nil, nil
		if o and o.gone then P.Guard(self.app, "prompt", o.gone, self.answered or false) end
	end)
	c:Hide()
	return c
end
function P.Prompting() return asks ~= nil end
function P.Prompt(app, o)
	local d = theirs(o.which)
	if o.which and not d or not o.which and P.db.muted[app.id] then return false end
	for _, c in pairs(card) do c:Hide() end
	local k = P.IsGlass() and 1 or 2
	card[k] = card[k] or build()
	local c = card[k]
	asks, c.app, c.dialog, c.t, c.answered = o, app, d, 0, nil
	c.picture:SetFile(o.picture)
	c.yes:SetText(o.yes or "Accept") c.no:SetText(o.no or "Decline")
	if d then d:SetAlpha(0) end
	c:Place()
	if away then away:Hide() end
	if ph.banner then ph.banner:Hide() end
	c:Say()
	c:Show()
	if not P.db.dnd then P.Sound("note") end
	return true, c
end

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
