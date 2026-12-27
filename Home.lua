-- Home: the home screen, the lock screen and the recent apps
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts
local COLS, ROWS, CELL_W, CELL_H, ICON, SIDE, TOP = 4, 5, 82, 88, 58, 16, 178
local PER = COLS * ROWS

---------------------------------------------------------------------------
-- The home screen
---------------------------------------------------------------------------
local icons, page, pages = {}, 1, 1 -- icons[app] = its button

local function makeIcon(parent, app)
	local b = P.AppIcon(parent, ICON, "Button")
	b:SetApp(app)
	b.label = P.Text(b, app.name, { size = 11, weight = "medium", color = "white", justify = "CENTER", width = CELL_W - 4 })
	b.label:SetPoint("TOP", b, "BOTTOM", 0, -5)
	b.label:SetShadowOffset(0, -1)
	b.label:SetShadowColor(0, 0, 0, .5)
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetPoint("CENTER", b, "TOPRIGHT", -4, -4)
	b.badge:SetSize(20, 20)
	P.Round(b.badge, 10, "danger")
	b.badge.n = P.Text(b.badge, "", { size = 11, weight = "bold", color = "white", justify = "CENTER" })
	b.badge.n:SetPoint("CENTER")
	function b:Badge()
		local n = app.badge
		self.badge:SetShown(n > 0)
		self.badge.n:SetText(n > 99 and "99+" or n)
		self.badge:SetWidth(n > 99 and 32 or n > 9 and 26 or 20)
	end
	b:Badge()
	return P.Press(b, function() Phone.OpenApp(app.id) end)
end

local function toPage(n)
	n = math.max(1, math.min(pages, n))
	local h, from, to = ph.homeScreen, ph.homeScreen.x or 0, -(n - 1) * P.W
	page, h.x = n, to
	for i, d in ipairs(h.dots) do d:SetAlpha(i == n and 1 or .35) end
	P.Tween("page", .28, function(t) h.grid:SetPoint("TOPLEFT", h, "TOPLEFT", P.Lerp(from, to, t), 0) end)
end

local function fill()
	local h = ph.homeScreen
	if not h then return end
	for _, b in pairs(icons) do b:Hide() end
	local dock, grid = {}, {}
	for _, app in ipairs(P.order) do
		if P.Enabled(app) then table.insert((app.system and #dock < 4) and dock or grid, app) end
	end
	table.sort(grid, function(a, b) return a.name:lower() < b.name:lower() end)
	local function put(app, parent, x, y)
		local b = icons[app] or makeIcon(parent, app)
		icons[app] = b
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
		b:Show()
		return b
	end
	for i, app in ipairs(grid) do
		local k = (i - 1) % PER
		local x = math.floor((i - 1) / PER) * P.W + SIDE + (k % COLS) * CELL_W + (CELL_W - ICON) / 2
		put(app, h.grid, x, TOP + math.floor(k / COLS) * CELL_H)
	end
	local gap = (328 - #dock * ICON) / (#dock + 1)
	for i, app in ipairs(dock) do put(app, h.dock, gap * i + ICON * (i - 1), 13).label:Hide() end
	h.empty:SetShown(#grid == 0)
	pages = math.max(1, math.ceil(#grid / PER))
	for i = 1, math.max(pages, #h.dots) do
		local d = h.dots[i] or P.Circle(h, 7, "white", "OVERLAY")
		h.dots[i] = d
		d:SetShown(pages > 1 and i <= pages)
		d:SetPoint("CENTER", h, "BOTTOM", (i - (pages + 1) / 2) * 15, 132)
	end
	toPage(math.min(page, pages))
end

-- where an app's icon is: left, top (from the screen's top left) and size
function P.IconRect(app)
	local b = icons[app]
	if b and b:IsShown() and b:GetLeft() then
		local x, y = b:GetLeft() - ph.screen:GetLeft(), ph.screen:GetTop() - b:GetTop()
		if x > -10 and x < P.W then return x, y, ICON end
	end
	return (P.W - ICON) / 2, P.H / 2, ICON
end

function P.BuildHome()
	local h = Phone.Layer("home")
	ph.homeScreen, h.dots = h, {}
	h:EnableMouseWheel(true)
	h:SetScript("OnMouseWheel", function(_, d) toPage(page - d) end)
	h.time = P.Text(h, "", { size = 46, weight = "medium", color = "white" })
	h.time:SetPoint("TOPLEFT", h, "TOPLEFT", 26, -66)
	h.day = P.Text(h, "", { size = 15, weight = "medium", color = "white", alpha = .92 })
	h.day:SetPoint("TOPLEFT", h, "TOPLEFT", 28, -122)
	h.zone = P.Text(h, "", { size = 13, color = "white", alpha = .72, width = 300 })
	h.zone:SetPoint("TOPLEFT", h, "TOPLEFT", 28, -144)
	for _, t in ipairs({ h.time, h.day, h.zone }) do t:SetShadowOffset(0, -1) t:SetShadowColor(0, 0, 0, .35) end
	h.grid = CreateFrame("Frame", nil, h)
	h.grid:SetSize(P.W, P.H)
	h.grid:SetPoint("TOPLEFT")
	h.empty = P.Text(h, "Apps you install as addons show up here.", { size = 13, color = "white", alpha = .7, justify = "CENTER", width = 260, lines = 2 })
	h.empty:SetPoint("TOP", h, "TOP", 0, -TOP - 20)
	h.dock = CreateFrame("Frame", nil, h)
	h.dock:SetSize(328, 84)
	h.dock:SetPoint("BOTTOM", h, "BOTTOM", 0, 30)
	P.Round(h.dock, 30, "white", .16)
	fill()
end
local function words()
	local h, l = ph.homeScreen, ph.lock
	local zone, sub = P.Readable(GetZoneText()) or "", P.Readable(GetSubZoneText()) or ""
	local day = date("%A, %B %d"):gsub(" 0", " ")
	h.time:SetText(P.Clock())
	h.day:SetText(day)
	h.zone:SetText(sub ~= "" and sub ~= zone and (sub .. ", " .. zone) or zone)
	l.time:SetText(P.Clock())
	l.day:SetText(day)
end
P.Watch("TICK", words)
P.Watch("APPS", fill)
P.Watch("BADGE", function(app) if icons[app] then icons[app]:Badge() end end)

---------------------------------------------------------------------------
-- The lock screen
---------------------------------------------------------------------------
function P.BuildLock()
	local l = Phone.Layer("lock")
	ph.lock = l
	l:EnableMouse(true)
	l:RegisterForDrag("LeftButton")
	l.wall = P.Tex(l, "wall\\" .. P.db.wallpaper, "BACKGROUND", -5)
	l.wall:SetAllPoints(l)
	l.glyph = P.Glyph(l, "lock", 18, "white", "OVERLAY", .85)
	l.glyph:SetPoint("TOP", l, "TOP", 0, -64)
	l.day = P.Text(l, "", { size = 16, weight = "medium", color = "white", justify = "CENTER" })
	l.day:SetPoint("TOP", l, "TOP", 0, -98)
	l.time = P.Text(l, "", { size = 78, weight = "bold", color = "white", justify = "CENTER" })
	l.time:SetPoint("TOP", l, "TOP", 0, -120)
	l.notes = CreateFrame("Frame", nil, l)
	l.notes:SetPoint("TOPLEFT", l, "TOPLEFT", 16, -250)
	l.notes:SetSize(328, 300)
	l.hint = P.Text(l, "Click or swipe up to open", { size = 13, weight = "medium", color = "white", alpha = .85, justify = "CENTER" })
	l.hint:SetPoint("BOTTOM", l, "BOTTOM", 0, 34)
	l:SetScript("OnMouseUp", function() Phone.Unlock() end)
	l:SetScript("OnDragStart", function() Phone.Unlock() end)
	l:Hide()
	Phone.locked = false
end
function Phone.SetLocked(on)
	P.EndTween("lock")
	Phone.locked = on
	ph.lock:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", 0, 0)
	ph.lock:SetPoint("BOTTOMRIGHT", ph.screen, "BOTTOMRIGHT", 0, 0)
	ph.lock:SetShown(on)
	if on then P.FillLock() end
	if Phone.win:IsShown() then Phone.PaintStatus() end
end
function Phone.Unlock()
	if not Phone.locked then return end
	Phone.locked = false
	P.Sound("unlock")
	Phone.PaintStatus()
	local l = ph.lock
	P.Tween("lock", .32, function(t)
		l:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", 0, P.H * t)
		l:SetPoint("BOTTOMRIGHT", ph.screen, "BOTTOMRIGHT", 0, P.H * t)
	end, function() l:Hide() P.Emit("MOVED") end, "inout")
end

---------------------------------------------------------------------------
-- Recent apps (right-click the home bar)
---------------------------------------------------------------------------
local recent = {}
function P.Recent(app, remove)
	for i = #recent, 1, -1 do if recent[i] == app then table.remove(recent, i) end end
	if not remove then table.insert(recent, 1, app) end
end
function P.RecentShown() return ph.recent ~= nil and ph.recent:IsShown() end

function P.BuildRecent()
	local r = Phone.Layer("recent")
	ph.recent, r.cards = r, {}
	r:EnableMouse(true)
	P.Round(r, 40, { .04, .04, .06, .97 })
	local title = P.Text(r, "Recent apps", { size = 24, weight = "bold", color = "white" })
	title:SetPoint("TOPLEFT", r, "TOPLEFT", 22, -58)
	r.none = P.Text(r, "Nothing is open.", { size = 14, color = "white", alpha = .6 })
	r.none:SetPoint("TOPLEFT", r, "TOPLEFT", 22, -100)
	r:SetScript("OnMouseUp", function() P.ToggleRecent(false) end)
	r:Hide()
end
local function fillRecent()
	local r = ph.recent
	for i = 1, math.max(6, #r.cards) do
		local app = i <= 6 and recent[i]
		local c = r.cards[i]
		if app and not c then
			c = CreateFrame("Button", nil, r)
			c:SetSize(328, 84)
			c:SetPoint("TOPLEFT", r, "TOPLEFT", 16, -104 - (i - 1) * 94)
			c.bg = P.Round(c, 20, "white", .12)
			c.icon = P.AppIcon(c, 54)
			c.icon:SetPoint("LEFT", c, "LEFT", 15, 0)
			c.name = P.Text(c, "", { size = 16, weight = "medium", color = "white", width = 180 })
			c.name:SetPoint("LEFT", c, "LEFT", 84, 9)
			c.sub = P.Text(c, "", { size = 12, color = "white", alpha = .6, width = 180 })
			c.sub:SetPoint("LEFT", c, "LEFT", 84, -11)
			P.Press(c, function() P.ToggleRecent(false) Phone.OpenApp(c.app.id) end)
			local x = P.UI.IconButton(c, { glyph = "close", size = 34, glyphSize = 14, color = "white", background = "white", backgroundAlpha = .14, onClick = function()
				P.Recent(c.app, true)
				if Phone.current == c.app then Phone.GoHome() end
				fillRecent()
			end })
			x:SetPoint("RIGHT", c, "RIGHT", -14, 0)
			r.cards[i] = c
		end
		if c then
			c:SetShown(app and true or false)
			if app then
				c.app = app
				c.icon:SetApp(app)
				c.name:SetText(app.name)
				c.sub:SetText(app.shown and app.shown.def.title or "Open")
			end
		end
	end
	r.none:SetShown(#recent == 0)
end
function P.ToggleRecent(on)
	local r = ph.recent
	if not r then return end
	if on == nil then on = not r:IsShown() end
	if on == r:IsShown() then return end
	if on then
		P.ToggleCenter(false)
		P.HideSecure()
		fillRecent()
		r:Show()
		P.Tween("recent", .22, function(t) r:SetAlpha(t) for i, c in ipairs(r.cards) do c:SetPoint("TOPLEFT", r, "TOPLEFT", 16, -104 - (i - 1) * 94 - (1 - t) * 30 * i) end end)
	else
		P.EndTween("recent")
		r:Hide()
		P.Emit("MOVED")
	end
	Phone.PaintStatus()
end
