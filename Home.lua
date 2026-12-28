-- Home: the home screen, the lock screen and the recent apps
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts
local COLS, CELL_W, CELL_H, ICON, SIDE = 4, 82, 90, 58, 16
-- where the apps start and how many rows fit, with and without the widgets above them
local function room() if P.db.widgets then return 274, 4 end return 132, 5 end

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
		-- a higher number pops
		if n > (self.count or 0) and self:IsVisible() then
			local d = self.badge
			P.Tween(d, .34, function(t)
				local s = math.max(.3, P.Lerp(.3, 1, t))
				d:SetScale(s)
				d:SetPoint("CENTER", self, "TOPRIGHT", -4 / s, -4 / s)
			end, nil, "spring")
		end
		self.count = n
		self.badge:SetShown(n > 0)
		self.badge.n:SetText(n > 99 and "99+" or n)
		self.badge:SetWidth(n > 99 and 32 or n > 9 and 26 or 20)
	end
	b:Badge()
	return P.Press(b, function() Phone.OpenApp(app.id) end)
end

local function toPage(n)
	n = math.max(1, math.min(pages, n))
	local h = ph.homeScreen
	page = n
	for i, d in ipairs(h.dots) do d:SetAlpha(i == n and 1 or .35) end
	P.Move(h, "x", -(n - 1) * P.W, .38, function(x) h.grid:SetPoint("TOPLEFT", h, "TOPLEFT", x, 0) end, nil, "swift")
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
	local TOP, ROWS = room()
	local PER = COLS * ROWS
	h.widgets:SetShown(P.db.widgets)
	h.empty:SetPoint("TOP", h, "TOP", 0, -TOP - 20)
	for i, app in ipairs(grid) do
		local k = (i - 1) % PER
		local x = math.floor((i - 1) / PER) * P.W + SIDE + (k % COLS) * CELL_W + (CELL_W - ICON) / 2
		put(app, h.grid, x, TOP + math.floor(k / COLS) * CELL_H)
	end
	h.dock:SetWidth(#dock * (ICON + 20) + 20) -- as wide as what is in it
	for i, app in ipairs(dock) do put(app, h.dock, 20 + (ICON + 20) * (i - 1), 13).label:Hide() end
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
	h.day = P.Text(h, "", { size = 23, weight = "bold", color = "white" })
	h.day:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -52)
	h.zone = P.Text(h, "", { size = 14, color = "white", alpha = .8, width = 320 })
	h.zone:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -81)
	h.server = P.Text(h, "", { size = 12, weight = "medium", color = "white", alpha = .7, width = 320 })
	h.server:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -100)
	for _, t in ipairs({ h.day, h.zone, h.server }) do t:SetShadowOffset(0, -1) t:SetShadowColor(0, 0, 0, .35) end
	h.widgets = CreateFrame("Frame", nil, h)
	h.widgets:SetSize(328, 134)
	h.widgets:SetPoint("TOPLEFT", h, "TOPLEFT", 16, -122)
	h.cards = {}
	for i, w in ipairs({ { "money", "coin", { 1, .8, .32 } }, { "bags", "bag", { .72, .8, 1 } }, { "gear", "shield", { .5, .9, .7 } }, { "level", "star", { .8, .68, 1 } } }) do
		local c = CreateFrame("Frame", nil, h.widgets)
		c:SetSize(159, 62)
		c:SetPoint("TOPLEFT", h.widgets, "TOPLEFT", (i - 1) % 2 * 169, -math.floor((i - 1) / 2) * 72)
		P.Round(c, 18, { .05, .05, .09 }, .42)
		P.Glyph(c, w[2], 22, w[3]):SetPoint("LEFT", c, "LEFT", 13, 0)
		c.value = P.Text(c, "", { size = 16, weight = "bold", color = "white", width = 106 })
		c.value:SetPoint("LEFT", c, "LEFT", 45, 9)
		c.label = P.Text(c, "", { size = 11, color = "white", alpha = .75, width = 108 })
		c.label:SetPoint("LEFT", c, "LEFT", 45, -11)
		h.cards[w[1]] = c
	end
	h.grid = CreateFrame("Frame", nil, h)
	h.grid:SetSize(P.W, P.H)
	h.grid:SetPoint("TOPLEFT")
	h.empty = P.Text(h, "Apps you install as addons show up here.", { size = 13, color = "white", alpha = .7, justify = "CENTER", width = 260, lines = 2 })
	h.dock = CreateFrame("Frame", nil, h)
	h.dock:SetSize(328, 84)
	h.dock:SetPoint("BOTTOM", h, "BOTTOM", 0, 30)
	P.Round(h.dock, 30, "white", .16)
	fill()
end
local function commas(n)
	local s = tostring(math.floor(n))
	while true do
		local t, more = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		s = t
		if more == 0 then return s end
	end
end
local function read(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, ...)
	return ok and tonumber(P.Readable(v)) or nil
end
local function fillWidgets(cards)
	local function set(id, value, label) cards[id].value:SetText(value) cards[id].label:SetText(label) end
	local copper = read(GetMoney) or 0
	local gold = math.floor(copper / 10000)
	if gold > 0 then set("money", commas(gold) .. "g", ("%ds %dc"):format(copper / 100 % 100, copper % 100))
	else set("money", ("%ds %dc"):format(copper / 100, copper % 100), "Money") end
	local C, free, all = rawget(_G, "C_Container") or _G, 0, 0
	for bag = 0, 4 do free, all = free + (read(C.GetContainerNumFreeSlots, bag) or 0), all + (read(C.GetContainerNumSlots, bag) or 0) end
	set("bags", free .. " free", "of " .. all .. " bag slots")
	set("gear", ("%d%%"):format((ph.wear or 1) * 100), "Gear durability")
	local level, xp, need = read(UnitLevel, "player") or 1, read(UnitXP, "player") or 0, read(UnitXPMax, "player") or 0
	local rested = read(rawget(_G, "GetXPExhaustion")) or 0
	if need <= 0 or level >= (read(rawget(_G, "GetMaxPlayerLevel")) or 999) then set("level", "Level " .. level, "Top level")
	else set("level", "Level " .. level, ("%d%%"):format(xp / need * 100) .. (rested > 0 and (", rested %d%%"):format(rested / need * 100) or " to next")) end
end
local function words()
	local h, l = ph.homeScreen, ph.lock
	local zone, sub = P.Readable(GetZoneText()) or "", P.Readable(GetSubZoneText()) or ""
	local day = date("%A, %B %d"):gsub(" 0", " ")
	if P.db.widgets then fillWidgets(h.cards) end
	h.day:SetText(day)
	h.zone:SetText(sub ~= "" and sub ~= zone and (sub .. ", " .. zone) or zone)
	h.server:SetText(P.Server().text)
	l.time:SetText(P.Clock())
	l.day:SetText(day)
end
P.Watch("TICK", words)
P.Watch("APPS", fill)
P.Watch("SETTING", function(k) if k == "widgets" and ph.homeScreen then fill() words() end end)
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
	P.WallMask(l, l.wall)
	-- the words and notifications move; the picture is the home screen's own, so it can stay
	local c = CreateFrame("Frame", nil, l)
	c:SetSize(P.W, P.H)
	c:SetPoint("TOPLEFT")
	l.content = c
	l.glyph = P.Glyph(c, "lock", 18, "white", "OVERLAY", .85)
	l.glyph:SetPoint("TOP", c, "TOP", 0, -64)
	l.day = P.Text(c, "", { size = 16, weight = "medium", color = "white", justify = "CENTER" })
	l.day:SetPoint("TOP", c, "TOP", 0, -98)
	l.time = P.Text(c, "", { size = 78, weight = "bold", color = "white", justify = "CENTER" })
	l.time:SetPoint("TOP", c, "TOP", 0, -120)
	l.notes = CreateFrame("Frame", nil, c)
	l.notes:SetPoint("TOPLEFT", c, "TOPLEFT", 16, -250)
	l.notes:SetSize(328, 300)
	l.hint = P.Text(c, "Click or swipe up to open", { size = 13, weight = "medium", color = "white", alpha = .85, justify = "CENTER" })
	l.hint:SetPoint("BOTTOM", c, "BOTTOM", 0, 34)
	-- the screen follows the pointer; let go past a quarter of the way, or with a flick, and it opens
	local y0, last, speed
	local function follow(_, dt)
		local _, y = GetCursorPosition()
		y = y / l:GetEffectiveScale()
		if dt > 0 then speed = P.Lerp(speed, (y - last) / dt, .4) end
		last = y
		l.k = math.max(0, math.min(1, (y - y0) / 300))
		P.LockAt(l.k)
	end
	l:SetScript("OnDragStart", function()
		if not Phone.locked then return end
		P.Settle(l, "k")
		local _, y = GetCursorPosition()
		y0, speed = y / l:GetEffectiveScale(), 0
		last = y0
		l:SetScript("OnUpdate", follow)
	end)
	local function release()
		local dragged = l:GetScript("OnUpdate")
		l:SetScript("OnUpdate", nil)
		if not Phone.locked then return end
		if dragged and l.k < .25 and speed < 500 then return P.Move(l, "k", 0, .3, P.LockAt, nil, "spring") end
		Phone.Unlock()
	end
	l:SetScript("OnMouseUp", release)
	l:SetScript("OnDragStop", function() if l:GetScript("OnUpdate") then release() end end)
	l:SetScript("OnHide", function() l:SetScript("OnUpdate", nil) end)
	l:Hide()
	Phone.locked = false
end
-- k: how far it is open. First the words leave, then what is under it comes, so the two never lie over each other.
function P.LockAt(k)
	local l, h = ph.lock, ph.homeScreen
	local come = P.Part(k, .4, 1)
	l.content:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 170 * k)
	l.content:SetAlpha(1 - P.Part(k, .05, .45))
	l.wall:SetAlpha(1 - come)
	h:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", 0, -34 * (1 - come))
	h:SetPoint("BOTTOMRIGHT", ph.screen, "BOTTOMRIGHT", 0, -34 * (1 - come))
end
function Phone.SetLocked(on)
	P.Settle(ph.lock, "k")
	Phone.locked = on
	ph.lock.k = on and 0 or 1
	P.LockAt(ph.lock.k)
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
	P.Move(l, "k", 1, .24 + .2 * (1 - (l.k or 0)), P.LockAt, function() l:Hide() P.Emit("MOVED") end, "out")
end

---------------------------------------------------------------------------
-- Recent apps (right-click the home bar)
---------------------------------------------------------------------------
local recent = {}
function P.Recent(app, remove)
	for i = #recent, 1, -1 do if recent[i] == app then table.remove(recent, i) end end
	if not remove then table.insert(recent, 1, app) end
end
function P.RecentShown() return ph.recent ~= nil and ph.recent.open == true end

function P.BuildRecent()
	local r = Phone.Layer("recent")
	ph.recent, r.cards = r, {}
	r:EnableMouse(true)
	r.back = P.Glass(r, { .045, .045, .065 })
	r.inner = CreateFrame("Frame", nil, r)
	r.inner:SetSize(P.W, P.H)
	r.inner:SetPoint("TOPLEFT")
	local title = P.Text(r.inner, "Recent apps", { size = 24, weight = "bold", color = "white" })
	title:SetPoint("TOPLEFT", r, "TOPLEFT", 22, -58)
	r.none = P.Text(r.inner, "Nothing is open.", { size = 14, color = "white", alpha = .6 })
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
			c = CreateFrame("Button", nil, r.inner)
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
local function recentAt(k)
	local r = ph.recent
	r.back:SetAlpha(P.Part(k, 0, .55))
	r.inner:SetAlpha(P.Part(k, .4, 1))
	for i, c in ipairs(r.cards) do c:SetPoint("TOPLEFT", r, "TOPLEFT", 16, -104 - (i - 1) * 94 - (1 - k) * (24 + 16 * i)) end
end
function P.ToggleRecent(on)
	local r = ph.recent
	if not r then return end
	if on == nil then on = not r.open end
	if on == (r.open or false) then return end
	r.open = on
	if on then
		P.ToggleCenter(false)
		P.HideSecure()
		fillRecent()
		r:Show()
		P.Move(r, "k", 1, .34, recentAt)
	else
		P.Move(r, "k", 0, .2, recentAt, function() r:Hide() P.Emit("MOVED") end)
	end
	Phone.PaintStatus()
end
