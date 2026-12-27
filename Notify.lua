-- Notify: notifications (banner in the phone, card on the game screen while it is away, list) and the panel under the status bar
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts
local notes = {} -- newest first, this session only
P.notes = notes

local function ago(t)
	local s = GetTime() - t
	return s < 60 and "now" or s < 3600 and math.floor(s / 60) .. "m" or math.floor(s / 3600) .. "h"
end

local function noteCard(parent, dark)
	local c = CreateFrame("Button", nil, parent)
	c:SetSize(328, 66)
	if dark then P.Round(c, 20, { .1, .1, .14 }) else P.Round(c, 20, "white", .14) end
	c.icon = P.AppIcon(c, 40)
	c.icon:SetPoint("LEFT", c, "LEFT", 13, 0)
	c.title = P.Text(c, "", { size = 14, weight = "medium", color = "white", width = 205 })
	c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 64, -11)
	c.text = P.Text(c, "", { size = 12, color = "white", alpha = .75, width = 250, lines = 2 })
	c.text:SetPoint("TOPLEFT", c, "TOPLEFT", 64, -29)
	c.at = P.Text(c, "", { size = 11, color = "white", alpha = .5, justify = "RIGHT" })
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
	f:Show()
	f.token = (f.token or 0) + 1
	local token = f.token
	local function at(y) f:SetPoint("TOP", f:GetParent(), "TOP", 0, y) end
	P.Tween(key, .32, function(t) at(P.Lerp(y0, y1, t)) f:SetAlpha(math.min(1, t * 2)) end, nil, "spring")
	P.After(5, function()
		if f.token ~= token or not f:IsShown() then return end
		P.Tween(key, .22, function(t) at(P.Lerp(y1, y0, t)) f:SetAlpha(1 - t) end, function() if f.token == token then f:Hide() end end)
	end)
end

-- -> true when it was kept (false: the player muted this app)
function P.Notify(app, o)
	if not P.db or P.db.muted[app.id] then return false end
	local n = { app = app, title = tostring(o.title or app.name), text = tostring(o.text or ""), at = GetTime(), screen = o.screen, arg = o.arg }
	table.insert(notes, 1, n)
	if #notes > 30 then notes[31] = nil end
	P.Emit("NOTES")
	if P.db.dnd and not o.urgent then return true end
	if not o.silent then P.Sound("note") end
	if Phone.IsShown() then
		if Phone.locked or P.CenterShown() or not P.db.banners then return true end -- the list on screen has it
		if not ph.banner then
			local layer = Phone.Layer("banner")
			ph.banner = noteCard(layer, true)
			P.Shadow(ph.banner, 12, .5)
		end
		ph.banner:SetNote(n)
		slide(ph.banner, "banner", 70, -48)
	elseif P.db.awayBanners and (o.urgent or not P.InCombat()) then
		if not away then
			away = noteCard(UIParent, true)
			away:SetFrameStrata("DIALOG")
			P.Shadow(away, 12, .5)
		end
		away:SetNote(n)
		slide(away, "away", 80, -90)
	end
	return true
end
P.Watch("PHONE", function(on) if on and away then away:Hide() end end)

---------------------------------------------------------------------------
-- Lists: on the lock screen and in the panel
---------------------------------------------------------------------------
function P.FillLock()
	local l = ph.lock
	l.cards = l.cards or {}
	for i = 1, 4 do
		local n = notes[i]
		if n and not l.cards[i] then
			l.cards[i] = noteCard(l.notes)
			l.cards[i]:SetPoint("TOPLEFT", l.notes, "TOPLEFT", 0, -(i - 1) * 74)
		end
		if l.cards[i] then
			l.cards[i]:SetShown(n ~= nil)
			if n then l.cards[i]:SetNote(n) end
		end
	end
end

function P.CenterShown() return ph.center ~= nil and ph.center:IsShown() end

local function fillCenter()
	local c = ph.center
	for i = 1, math.max(#notes, #c.cards) do
		local card, n = c.cards[i], notes[i]
		if not card then
			card = noteCard(c.scroll.body)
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
	P.Glass(c, { .05, .05, .08 })
	local tiles = {
		{ "moon", "Quiet", function() return P.db.dnd end, function() P.Set("dnd", not P.db.dnd) end },
		{ "sound", "Sound", function() return P.db.sound end, function() P.Set("sound", not P.db.sound) end },
		{ "sun", "Light", function() return P.db.theme == "light" end, function() P.Set("theme", P.db.theme == "light" and "dark" or "light") end },
		{ "gear", "Settings", function() return false end, function() Phone.OpenApp("settings") end },
	}
	c.tiles = {}
	for i, t in ipairs(tiles) do
		local b = CreateFrame("Button", nil, c)
		b:SetSize(76, 76)
		b:SetPoint("TOPLEFT", c, "TOPLEFT", 16 + (i - 1) * 84, -58)
		b.off, b.on = P.Round(b, 20, "white", .13), P.Round(b, 20, "accent", nil, "BORDER")
		P.Glyph(b, t[1], 26, "white"):SetPoint("TOP", b, "TOP", 0, -14)
		P.Text(b, t[2], { size = 11, weight = "medium", color = "white" }):SetPoint("BOTTOM", b, "BOTTOM", 0, 11)
		function b:Refresh() self.on:SetShown(t[3]()) end
		P.Press(b, function() t[4]() for _, x in ipairs(c.tiles) do x:Refresh() end end)
		c.tiles[i] = b
	end
	P.Text(c, "Notifications", { size = 18, weight = "bold", color = "white" }):SetPoint("TOPLEFT", c, "TOPLEFT", 20, -156)
	c.clear = P.UI.Button(c, { text = "Clear", style = "plain", width = 60, height = 30, size = 14, onClick = function() wipe(notes) P.Emit("NOTES") end })
	c.clear:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -152)
	c.none = P.Text(c, "No new notifications.", { size = 14, color = "white", alpha = .55 })
	c.none:SetPoint("TOPLEFT", c, "TOPLEFT", 20, -192)
	local area = CreateFrame("Frame", nil, c)
	area:SetSize(P.W, P.H - 190 - P.HOME)
	area:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -190)
	c.scroll = P.UI.Scroll(area)
	c:Hide()
end
function P.ToggleCenter(on)
	local c = ph.center
	if not c then return end
	if on == nil then on = not c:IsShown() end
	if on == c:IsShown() then return end
	local function at(y) c:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", 0, y) c:SetPoint("BOTTOMRIGHT", ph.screen, "BOTTOMRIGHT", 0, y) end
	if on then
		P.ToggleRecent(false)
		P.HideSecure()
		for _, b in ipairs(c.tiles) do b:Refresh() end
		c:Show()
		fillCenter()
		if ph.banner then ph.banner:Hide() end
		P.Tween("center", .3, function(t) at(P.H * (1 - t)) end)
	else
		P.EndTween("center")
		c:Hide()
		P.Emit("MOVED")
	end
	Phone.PaintStatus()
end
P.Watch("NOTES", function()
	if not ph.center then return end
	if P.CenterShown() then fillCenter() end
	if Phone.locked then P.FillLock() end
end)
