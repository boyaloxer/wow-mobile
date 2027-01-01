-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Home: the home screen, the lock screen and the recent apps
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts
local CELL_H, ICON, SIDE = 90, 58, 16
-- four across on a phone, six on a tablet
local function columns() local n = math.floor((P.W - 2 * SIDE) / 82) return n, (P.W - 2 * SIDE) / n end
local function dockRoom() return P.IsTablet() and 6 or 4 end
-- where the apps start and how many rows fit, with and without the widgets above them
local function room()
	local top = P.db.widgets and 274 or 132
	return top, math.max(1, math.floor((P.H - top - 126) / 90))
end

---------------------------------------------------------------------------
-- The home screen
---------------------------------------------------------------------------
local icons, page, pages = {}, 1, 1 -- icons[app] = its button
local grid, dock = {}, {} -- the apps, in the order they stand in
local held -- the icon under the pointer, while it is being moved
local EDGE, HOLD = 26, .45
local fill, startEdit, pick, words
local edit = false
function P.Editing() return edit end
function P.ForgetHome() icons, page, pages, held, edit = {}, 1, 1, nil, false end

local function makeIcon(parent, app)
	local b = P.AppIcon(parent, ICON, "Button", nil, true)
	b:SetApp(app)
	b.app = app
	-- its name stands on a frame of its own under it
	b.under = CreateFrame("Frame", nil, b)
	b.under:SetSize(84, 16)
	b.under:SetPoint("TOP", b, "BOTTOM", 0, -4)
	b.label = P.Text(b.under, app.name, { size = 11, weight = "medium", color = "white", justify = "CENTER" })
	if b.label:GetStringWidth() > 84 then b.label:SetWidth(84) end
	b.label:SetPoint("CENTER", b.under, "CENTER", 0, 0)
	b.label:SetShadowOffset(0, -1)
	for _, sec in ipairs({ .6, 3 }) do P.After(sec, function() P.Rewrite(b.label) end) end -- (Theme.lua says why)
	if P.IsGlass() then
		-- a tile of clear glass; on it the app's mark in one colour, or its whole icon when it has none
		P.GlassTile(b, b.tex)
		b.shade = P.Tex(b, "shadow", "BACKGROUND", -7)
		b.shade:SetPoint("CENTER", b.under, "CENTER", 0, 0)
		b.shade:SetSize(104, 44)
		b.under:SetScript("OnShow", function() b.shade:Show() end)
		b.under:SetScript("OnHide", function() b.shade:Hide() end)
		if app.mark then
			b.tex:SetAlpha(0)
			b.mark = b:CreateTexture(nil, "ARTWORK", nil, 2)
			b.mark:SetTexture(P.MarkFile(app, ICON - 22))
			b.mark:SetPoint("TOPLEFT", b.tex, "TOPLEFT", 11, -11)
			b.mark:SetPoint("BOTTOMRIGHT", b.tex, "BOTTOMRIGHT", -11, 11)
		end
	end
	b.badge = CreateFrame("Frame", nil, b)
	b.badge:SetPoint("CENTER", b, "TOPRIGHT", -4, -4)
	b.badge:SetSize(20, 20)
	b.badge.bg = P.Round(b.badge, 10, "danger")
	if P.IsGlass() then P.Rim(b.badge.bg, b.badge, "small", 10, "BORDER") P.Shade(b.badge, "small", 10) end
	b.badge.n = P.Text(b.badge, "", { size = 11, weight = "bold", color = "white", justify = "CENTER" })
	b.badge.n:SetPoint("CENTER")
	function b:Badge()
		local n = P.News(app)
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
	-- in the colours of the wallpaper
	function b:Dress()
		local look = P.WallLook()
		local ink, c = look.ink, look.cover
		P.Paint(self.label, "SetTextColor", ink)
		self.label:SetShadowColor(c[1], c[2], c[3], .6)
		if not P.IsGlass() then return end
		P.Paint(self.shade, "SetVertexColor", c, look.shade)
		if self.mark then P.Paint(self.mark, "SetVertexColor", ink) end
		self.badge.bg:SetColor(look.acc)
		P.Paint(self.badge.n, "SetTextColor", look.on)
	end
	b:Dress()
	b:Badge()
	P.Press(b, function(self)
		if edit or self.moved == GetTime() then return end -- while they are being arranged a click opens nothing
		Phone.OpenApp(app.id)
	end)
	-- hold it, or just drag it: then the apps can be moved
	local press = 0
	b:HookScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then return end
		press = press + 1
		local mine = press
		P.After(edit and .12 or HOLD, function()
			if mine == press and self:IsVisible() and not Phone.current and IsMouseButtonDown("LeftButton") then self.began = not edit startEdit() pick(self) end
		end)
	end)
	b:HookScript("OnMouseUp", function() press = press + 1 end)
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnDragStart", function(self) press = press + 1 if not Phone.current and not held then self.began = not edit startEdit() pick(self) end end)
	return b
end

-- What became of the names, for finding out why the game leaves some of them empty. It goes into the saved settings; to be taken out again.
function P.ProbeHome()
	local l = {}
	for app, b in pairs(icons) do
		local n = b.label
		l[app.id] = ("%s w%.1f of %.1f h%.1f %s%s a%.2f x%.2f %s"):format(P.Readable(n:GetText()) or "?", n:GetStringWidth() or -1, n:GetWidth() or -1, n:GetHeight() or -1,
			n:IsShown() and "S" or "-", n:IsVisible() and "V" or "-", n:GetAlpha(), n:GetLeft() or -1, tostring((n:GetFont())):match("[^\\/]*$"))
	end
	P.root.probe = l
end

local function toPage(n)
	n = math.max(1, math.min(pages, n))
	local h = ph.homeScreen
	page = n
	for i, d in ipairs(h.dots) do d:SetAlpha(i == n and 1 or .35) end
	P.Move(h, "x", -(n - 1) * P.W, .38, function(x) h.grid:SetPoint("TOPLEFT", h, "TOPLEFT", x, 0) P.Follow() end, nil, "swift")
end

-- The order: what the player made of it, then what is new, by name. An app that is off or not installed keeps its place.
local function order()
	local seen = {}
	grid, dock = {}, {}
	for where, l in pairs({ dock = dock, grid = grid }) do
		for _, id in ipairs(P.db[where]) do
			local app = P.apps[id]
			if app and not seen[id] and P.Enabled(app) then seen[id] = true table.insert((where == "dock" and #dock >= dockRoom()) and grid or l, app) end
		end
	end
	local arranged = #P.db.dock + #P.db.grid > 0
	local new = {}
	for _, app in ipairs(P.order) do
		if P.Enabled(app) and not seen[app.id] then table.insert((app.system and not arranged and #dock < 4) and dock or new, app) end
	end
	table.sort(new, function(a, b) return a.name:lower() < b.name:lower() end)
	for _, app in ipairs(new) do grid[#grid + 1] = app end
end
local function remember()
	local on = {}
	for where, l in pairs({ dock = dock, grid = grid }) do
		local ids = {}
		for i, app in ipairs(l) do ids[i] = app.id on[app.id] = true end
		on[where] = ids
	end
	for _, where in ipairs({ "dock", "grid" }) do -- those that aren't here now go to the end, not away
		for _, id in ipairs(P.db[where]) do if not on[id] and not (P.apps[id] and P.Enabled(P.apps[id])) then table.insert(on.grid, id) end end
	end
	P.db.dock, P.db.grid = on.dock, on.grid
end
function P.ResetHome()
	P.db.dock, P.db.grid = {}, {}
	fill()
end

local function put(app, parent, x, y, slide)
	local b = icons[app] or makeIcon(parent, app)
	icons[app] = b
	if b == held then return b end
	local function at() b:ClearAllPoints() b:SetPoint("TOPLEFT", b:GetParent(), "TOPLEFT", b.x, -b.y) end
	if b:GetParent() ~= parent then
		b:SetParent(parent)
		b:SetFrameLevel(parent:GetFrameLevel() + 2)
		slide = false
	end
	if slide and b.x and b:IsShown() and (b.x ~= x or b.y ~= y) then
		local x0, y0 = b.x, b.y
		P.Tween(b, .22, function(t) b.x, b.y = P.Lerp(x0, x, t), P.Lerp(y0, y, t) at() end)
	else
		P.EndTween(b)
		b.x, b.y = x, y
		at()
	end
	b:Show()
	return b
end
local function lay(slide)
	local h = ph.homeScreen
	local TOP, ROWS = room()
	local COLS, CELL_W = columns()
	local PER = COLS * ROWS
	h.widgets:SetShown(P.db.widgets)
	h.empty:SetPoint("TOP", h, "TOP", 0, -TOP - 20)
	for i, app in ipairs(grid) do
		local k = (i - 1) % PER
		local x = math.floor((i - 1) / PER) * P.W + SIDE + (k % COLS) * CELL_W + (CELL_W - ICON) / 2
		put(app, h.grid, x, TOP + math.floor(k / COLS) * CELL_H, slide).under:Show()
	end
	h.dock:SetWidth(math.max(ICON + 40, #dock * (ICON + 20) + 20)) -- as wide as what is in it
	h.dock:SetShown(#dock > 0 or edit)
	for i, app in ipairs(dock) do put(app, h.dock, 20 + (ICON + 20) * (i - 1), 13, slide).under:SetShown(icons[app] == held) end
	h.empty:SetShown(#grid == 0 and not edit)
	pages = math.max(1, math.ceil(#grid / PER))
	for i = 1, math.max(pages, #h.dots) do
		local d = h.dots[i] or P.Circle(h, 7, P.WallLook().ink, "OVERLAY")
		h.dots[i] = d
		d:SetShown(pages > 1 and i <= pages)
		d:SetPoint("CENTER", h, "BOTTOM", (i - (pages + 1) / 2) * 15, 132)
	end
end
function fill()
	local h = ph.homeScreen
	if not h then return end
	for _, b in pairs(icons) do if b ~= held then b:Hide() end end
	order()
	lay()
	toPage(math.min(page, pages))
end

---------------------------------------------------------------------------
-- Moving the apps: hold one (or drag it) and they come loose. Done, the home bar or a click beside them ends it.
---------------------------------------------------------------------------
-- where the pointer is on the screen, from its top left
local function pointer()
	local x, y = GetCursorPosition()
	local s = ph.screen:GetEffectiveScale()
	return x / s - ph.screen:GetLeft(), ph.screen:GetTop() - y / s
end
-- the place it points at: the list and the number in it
local function target(x, y)
	if y > P.H - 122 and (#dock < dockRoom() or held.from == dock) then
		local n = #dock + (held.from == dock and 0 or 1)
		local left = (P.W - (n * (ICON + 20) + 20)) / 2 + 10
		return dock, math.max(1, math.min(n, math.floor((x - left) / (ICON + 20)) + 1))
	end
	local TOP, ROWS = room()
	local COLS, CELL_W = columns()
	local c = math.max(0, math.min(COLS - 1, math.floor((x - SIDE) / CELL_W)))
	local r = math.max(0, math.min(ROWS - 1, math.floor((y - TOP + 12) / CELL_H)))
	return grid, math.max(1, math.min(#grid + (held.from == grid and 0 or 1), (page - 1) * COLS * ROWS + r * COLS + c + 1))
end
-- Off the phone goes only a likeness of it. On its way out the others made room for it, here and there: all of that is undone, and it stands faintly
-- where it was when it was picked up, so it's plain that it stays there.
local function leave()
	local b = held
	if b.away then return end
	b.away, b.edge = true, nil
	grid, dock = { unpack(b.home.grid) }, { unpack(b.home.dock) }
	b.from = b.home.docked and dock or grid
	held, b.x = nil, nil
	lay(true)
	held = b
	if page ~= b.home.page then toPage(b.home.page) end
	b:SetAlpha(0)
	P.Tween(b.under, .22, function(t) b:SetAlpha(.4 * t) end)
end
local function comeBack()
	held.away = nil
	P.EndTween(held.under)
	P.EndTween(held)
	held:SetParent(ph.homeScreen)
	held:SetFrameLevel(ph.homeScreen:GetFrameLevel() + 12)
	held:SetAlpha(.85)
	held.under:Show()
end
local function follow()
	local x, y = pointer()
	-- off the phone: it becomes a shortcut there, and keeps its place here
	local start
	if not held.away then
		local s = held:GetEffectiveScale() / UIParent:GetEffectiveScale()
		start = { (held:GetLeft() + held:GetRight()) / 2 * s, (held:GetTop() + held:GetBottom()) / 2 * s, ICON * s / 46 }
	end
	held.out = P.BesidePhone() and P.GhostShortcut(held.app, nil, start) or nil
	if held.out then return leave() end
	P.GhostShortcut()
	if held.away then comeBack() end
	held:ClearAllPoints()
	held:SetPoint("TOPLEFT", ph.homeScreen, "TOPLEFT", x - held.dx, -(y - held.dy))
	-- at the edge of the screen the next page comes
	local way = x < EDGE and -1 or x > P.W - EDGE and 1 or nil
	if way and pages > 1 then
		held.edge = held.edge or GetTime()
		if GetTime() - held.edge > .6 then held.edge = GetTime() toPage(page + way) end
	else
		held.edge = nil
	end
	local list, i = target(x, y)
	if list ~= held.from or list[i] ~= held.app then
		for n, app in ipairs(held.from) do if app == held.app then table.remove(held.from, n) break end end
		table.insert(list, i, held.app)
		held.from = list
		lay(true)
	end
end
local function letGo()
	local b = held
	held = nil
	b.moved = GetTime()
	if b.away then
		local out = b.out
		b.away, b.out = nil, nil
		if out and P.Shortcut(b.app, out) then P.SettleGhost() else P.GhostShortcut() end
		-- it is in its place already: there it comes back to full strength
		P.EndTween(b.under)
		local a = b:GetAlpha()
		P.Tween(b.under, .25, function(t) b:SetAlpha(P.Lerp(a, 1, t)) end)
		remember()
		P.Sound("tap")
		if b.began then P.EndEdit() end -- the apps came loose only for this one
		return
	end
	b:SetAlpha(1)
	P.GhostShortcut()
	-- it glides from the pointer to its place
	local x, y = b:GetLeft(), b:GetTop()
	local parent = b.from == dock and ph.homeScreen.dock or ph.homeScreen.grid
	b:SetParent(parent)
	b:SetFrameLevel(parent:GetFrameLevel() + 2)
	b.x, b.y = x - parent:GetLeft(), parent:GetTop() - y
	lay(true)
	remember()
	P.Sound("tap")
end
function pick(b)
	if held or not edit then return end
	local x, y = pointer()
	P.EndTween(b)
	b.dx, b.dy = x - (b:GetLeft() - ph.screen:GetLeft()), y - (ph.screen:GetTop() - b:GetTop())
	b.from = grid
	for _, app in ipairs(dock) do if app == b.app then b.from = dock end end
	b.home = { grid = { unpack(grid) }, dock = { unpack(dock) }, docked = b.from == dock, page = page } -- how it all stood
	P.EndTween(b.under)
	held = b
	b:SetParent(ph.homeScreen)
	b:SetFrameLevel(ph.homeScreen:GetFrameLevel() + 12)
	b:SetAlpha(.85)
	follow()
end
local function wiggle(_, dt)
	if held then if IsMouseButtonDown("LeftButton") then follow() else letGo() end end
	if P.db.reduceMotion then return end
	local t, i = GetTime() * 15, 0
	for _, l in ipairs({ grid, dock }) do
		for _, app in ipairs(l) do
			i = i + 1
			local b = icons[app]
			local x, y = b == held and 0 or 1.1 * math.sin(t + i * 1.9), b == held and 0 or .8 * math.cos(t * .83 + i * 2.7)
			b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", x, y)
			b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", x, y)
		end
	end
end
function startEdit()
	if edit or Phone.locked or Phone.current then return end
	edit = true
	local h = ph.homeScreen
	h.done:Show()
	h.back:Show()
	lay()
	words()
	h.done:SetScript("OnUpdate", wiggle)
end
function P.EndEdit()
	if not edit then return end
	local h = ph.homeScreen
	if held then letGo() end
	edit = false
	h.done:SetScript("OnUpdate", nil)
	h.done:Hide()
	h.back:Hide()
	for _, b in pairs(icons) do
		b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	end
	lay(true) -- (those still on their way get there)
	words()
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
	h.back = CreateFrame("Button", nil, h) -- while apps are being moved: a click beside them ends it
	h.back:SetAllPoints(h)
	h.back:SetFrameLevel(h:GetFrameLevel())
	h.back:RegisterForClicks("LeftButtonUp")
	h.back:SetScript("OnClick", function() if not held then P.EndEdit() end end)
	h.back:Hide()
	h.done = P.UI.Button(h, { text = "Done", width = 70, height = 32, size = 14, onClick = function() P.EndEdit() end })
	h.done:SetPoint("TOPRIGHT", h, "TOPRIGHT", -16, -50)
	h.done:SetFrameLevel(h:GetFrameLevel() + 8)
	h.done:Hide()
	h.day = P.Text(h, "", { size = 23, weight = "bold", color = "white" })
	h.day:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -52)
	h.zone = P.Text(h, "", { size = 14, color = "white", alpha = .8, width = 320 })
	h.zone:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -81)
	h.server = P.Text(h, "", { size = 12, weight = "medium", color = "white", alpha = .7, width = 320 })
	h.server:SetPoint("TOPLEFT", h, "TOPLEFT", 20, -100)
	for _, t in ipairs({ h.day, h.zone, h.server }) do t:SetShadowOffset(0, -1) t:SetShadowColor(0, 0, 0, .35) end
	h.widgets = CreateFrame("Frame", nil, h)
	h.widgets:SetSize(P.W - 32, 134)
	h.widgets:SetPoint("TOPLEFT", h, "TOPLEFT", 16, -122)
	h.cards = {}
	local cw = (P.W - 42) / 2
	for i, w in ipairs({ { "money", "coin", { 1, .8, .32 } }, { "bags", "bag", { .72, .8, 1 } }, { "gear", "shield", { .5, .9, .7 } }, { "level", "star", { .8, .68, 1 } } }) do
		local c = CreateFrame("Frame", nil, h.widgets)
		c:SetSize(cw, 62)
		c:SetPoint("TOPLEFT", h.widgets, "TOPLEFT", (i - 1) % 2 * (cw + 10), -math.floor((i - 1) / 2) * 72)
		c.glyph = P.Glyph(c, w[2], 22, w[3])
		c.glyph:SetPoint("LEFT", c, "LEFT", 13, P.IsGlass() and 2 or 0)
		if P.IsGlass() then P.GlassBox(c, "card", 20, 23) else P.Round(c, 18, { .05, .05, .09 }, .42) end
		c.value = P.Text(c, "", { size = 16, weight = "bold", color = "white", width = cw - 53 })
		c.value:SetPoint("LEFT", c, "LEFT", 45, P.IsGlass() and 11 or 9)
		c.label = P.Text(c, "", { size = 11, color = "white", alpha = .75, width = cw - 51 })
		c.label:SetPoint("LEFT", c, "LEFT", 45, P.IsGlass() and -7 or -11)
		if P.IsGlass() and i > 1 then -- how full, at the foot of the card
			local bar, full = CreateFrame("Frame", nil, c), CreateFrame("Frame", nil, c)
			bar:SetSize(cw - 32, 3)
			bar:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 16, 7)
			full:SetHeight(3)
			full:SetPoint("LEFT", bar, "LEFT", 0, 0)
			c.rail, c.full, c.long = P.Round(bar, 1.5, "white"), P.Round(full, 1.5, "white"), cw - 32
			function c:Fill(k) full:SetShown(k > .01) full:SetWidth(math.max(3, math.min(1, k) * self.long)) end
		end
		h.cards[w[1]] = c
	end
	h.grid = CreateFrame("Frame", nil, h)
	h.grid:SetSize(P.W, P.H)
	h.grid:SetPoint("TOPLEFT")
	h.empty = P.Text(h, "Apps you install as addons show up here.", { size = 13, color = "white", alpha = .7, justify = "CENTER", width = 260, lines = 2 })
	h.dock = CreateFrame("Frame", nil, h)
	h.dock:SetSize(328, 84)
	h.dock:SetPoint("BOTTOM", h, "BOTTOM", 0, 30)
	if P.IsGlass() then P.GlassBox(h.dock, "dock", 30, 32) else P.Round(h.dock, 30, "white", .16) end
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
	local function set(id, value, label, part)
		local c = cards[id]
		c.value:SetText(value)
		c.label:SetText(label)
		if c.Fill then c:Fill(part or 1) end
	end
	local copper = read(GetMoney) or 0
	local gold = math.floor(copper / 10000)
	if gold > 0 then set("money", commas(gold) .. "g", ("%ds %dc"):format(copper / 100 % 100, copper % 100))
	else set("money", ("%ds %dc"):format(copper / 100, copper % 100), "Money") end
	local C, free, all = rawget(_G, "C_Container") or _G, 0, 0
	for bag = 0, 4 do free, all = free + (read(C.GetContainerNumFreeSlots, bag) or 0), all + (read(C.GetContainerNumSlots, bag) or 0) end
	set("bags", free .. " free", "of " .. all .. " bag slots", all > 0 and (all - free) / all or 0)
	set("gear", ("%d%%"):format((ph.wear or 1) * 100), "Gear durability", ph.wear or 1)
	local level, xp, need = read(UnitLevel, "player") or 1, read(UnitXP, "player") or 0, read(UnitXPMax, "player") or 0
	local rested = read(rawget(_G, "GetXPExhaustion")) or 0
	if need <= 0 or level >= (read(rawget(_G, "GetMaxPlayerLevel")) or 999) then set("level", "Level " .. level, "Top level")
	else set("level", "Level " .. level, ("%d%%"):format(xp / need * 100) .. (rested > 0 and (", rested %d%%"):format(rested / need * 100) or " to next"), xp / need) end
end
-- everything that stands on the bare wallpaper, in the colours that go with it
function P.PaintHome()
	local h, l = ph.homeScreen, ph.lock
	if not h then return end
	local look = P.WallLook()
	local head, ink, c, dark = look.head, look.ink, look.cover, look.head[1] < .5
	for t, a in pairs({ [h.day] = 1, [h.zone] = .85, [h.server] = .8 }) do
		P.Paint(t, "SetTextColor", head, a)
		t:SetShadowColor(dark and 1 or 0, dark and 1 or 0, dark and 1 or 0, dark and .25 or .35)
	end
	P.Paint(h.empty, "SetTextColor", ink, .8)
	for _, d in ipairs(h.dots) do P.Paint(d, "SetVertexColor", ink) end
	for _, b in pairs(icons) do b:Dress() end
	if P.IsGlass() then
		for _, card in pairs(h.cards) do
			P.Paint(card.glyph, "SetVertexColor", look.mark or look.hi)
			P.Paint(card.value, "SetTextColor", ink)
			P.Paint(card.label, "SetTextColor", ink, .88)
			if card.rail then card.rail:SetColor(ink, .22) card.full:SetColor(look.mark or look.hi) end
		end
	end
	local on = P.WallLook(P.LockWall()).head
	for t, a in pairs({ [l.day] = 1, [l.time] = 1, [l.hint] = .85 }) do P.Paint(t, "SetTextColor", on, a) end
	P.Paint(l.glyph, "SetVertexColor", on, .85)
	if Phone.win:IsShown() then Phone.PaintStatus() end
end
function words()
	local h, l = ph.homeScreen, ph.lock
	local zone, sub = P.Readable(GetZoneText()) or "", P.Readable(GetSubZoneText()) or ""
	local day = date("%A, %B %d"):gsub(" 0", " ")
	if P.db.widgets then fillWidgets(h.cards) end
	h.day:SetText(edit and "Move your apps" or day)
	h.zone:SetText(edit and "Drag one off the phone to keep it on screen." or sub ~= "" and sub ~= zone and (sub .. ", " .. zone) or zone)
	h.server:SetText(P.Server().text)
	l.time:SetText(P.Clock())
	l.day:SetText(day)
end
P.Watch("TICK", words)
P.Watch("APPS", fill)
P.Watch("SETTING", function(k) if k == "widgets" and ph.homeScreen then fill() words() end end)
P.Watch("BADGE", function(app) if icons[app] then icons[app]:Badge() end end)
P.Watch("NOTES", function() for _, b in pairs(icons) do b:Badge() end end)

---------------------------------------------------------------------------
-- The lock screen
---------------------------------------------------------------------------
function P.BuildLock()
	local l = Phone.Layer("lock")
	ph.lock = l
	l:EnableMouse(true)
	l:RegisterForDrag("LeftButton")
	l.wall = l:CreateTexture(nil, "BACKGROUND", nil, -5)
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
	l.notes:SetSize(P.W - 32, 300)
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
	r.back = P.IsGlass() and P.PagePicture(r) or P.Glass(r, { .045, .045, .065 })
	r.inner = CreateFrame("Frame", nil, r)
	r.inner:SetSize(P.W, P.H)
	r.inner:SetPoint("TOPLEFT")
	local title = P.Text(r.inner, "Recent apps", { size = P.IsGlass() and 26 or 24, weight = "bold", color = "ink" })
	title:SetPoint("LEFT", r, "TOPLEFT", 20, -(P.STATUS + (P.IsGlass() and 27 or 24)))
	r.none = P.Text(r.inner, "Nothing is open.", { size = 14, color = "ink", alpha = .6 })
	r.none:SetPoint("TOPLEFT", r, "TOPLEFT", 20, -106)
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
			c:SetSize(P.W - 32, 84)
			c:SetPoint("TOPLEFT", r, "TOPLEFT", 16, -104 - (i - 1) * 94)
			c.bg = P.IsGlass() and P.Round(c, 20, "surface") or P.Round(c, 20, "white", .12)
			c.icon = P.AppIcon(c, 54)
			c.icon:SetPoint("LEFT", c, "LEFT", 15, 0)
			c.name = P.Text(c, "", { size = 16, weight = "medium", color = "ink", width = P.W - 180 })
			c.name:SetPoint("LEFT", c, "LEFT", 84, 9)
			c.sub = P.Text(c, "", { size = 12, color = "ink", alpha = .75, width = P.W - 180 })
			c.sub:SetPoint("LEFT", c, "LEFT", 84, -11)
			P.Press(c, function() P.ToggleRecent(false) Phone.OpenApp(c.app.id) end)
			local x = P.UI.IconButton(c, { glyph = "close", size = 34, glyphSize = 14, color = "ink", background = P.IsGlass() and "raised" or "white", backgroundAlpha = not P.IsGlass() and .14 or nil, onClick = function()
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
