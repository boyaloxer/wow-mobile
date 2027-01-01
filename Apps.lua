-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Apps: the registry and what an app may do. An app is a table made by WoWMobile:RegisterApp; its methods are below.
-- Everything an app gives us (screens, events, timers, messages) runs under P.Guard and is charged to it: an app that breaks
-- is closed by itself, and the phone and the other apps carry on.
local _, P = ...
local API = P.API
P.W, P.H, P.STATUS, P.HOME = 360, 760, 44, 26 -- the screen (Phone.lua sets it for the model), the status bar and the strip for the home bar
local PHONE = 360 -- how wide every phone is
local TABS = 56
local function HEAD() return P.IsGlass() and 54 or 48 end -- a page's title
local BUDGET, WINDOW = 3, 60 -- this many errors within this many seconds and the app is closed

P.apps, P.order = {}, {}
local App = {}
App.__index = App

---------------------------------------------------------------------------
-- Registering
---------------------------------------------------------------------------
-- WoWMobile:RegisterApp({ id, name, icon, mark, color, version, author, start, immersive, tablet, launch, onInit, onOpen, onClose, onStop }) -> app
function API:RegisterApp(o)
	if type(o) ~= "table" then error("WoWMobile:RegisterApp needs a table", 2) end
	if type(o.id) ~= "string" or not o.id:match("^[%w_]+$") or #o.id > 20 then error("RegisterApp: id must be 1 to 20 letters, digits or _", 2) end
	if type(o.name) ~= "string" or o.name == "" then error("RegisterApp: name is missing", 2) end
	if P.apps[o.id] then error("RegisterApp: an app with the id '" .. o.id .. "' is already installed", 2) end
	local app = setmetatable({ id = o.id, name = o.name, icon = o.icon or P.MEDIA .. "app\\generic", mark = o.mark or not o.icon and P.MEDIA .. "app\\generic_mark" or nil, marks = o.marks or not o.icon and not o.mark, color = type(o.color) == "table" and o.color or { .3, .36, .46 },
		version = tostring(o.version or "1.0"), author = o.author, start = o.start or "main", immersive = o.immersive, early = o.early, system = o.system, tablet = o.tablet or o.system,
		launch = o.launch, onStop = o.onStop, onInit = o.onInit, onOpen = o.onOpen, onClose = o.onClose,
		defs = {}, screens = {}, stack = {}, events = {}, handlers = {}, faults = {}, epoch = 0, badge = 0 }, App)
	P.apps[o.id] = app
	P.order[#P.order + 1] = app
	-- the next frame, so the rest of the developer's file (its AddScreen calls) has run
	if P.db then P.After(0, function() P.Boot(app) end) end
	return app
end

-- API level check for developers: WoWMobile:Supports(1)
function API:Supports(level) return self.API_VERSION >= (tonumber(level) or 1) end
function API:GetApp(id) return P.apps[id] end
function API:OpenApp(id, screen, arg) return P.Phone.OpenApp(id, screen, arg) end
function API:Toggle() return P.Phone.Toggle() end
function API:IsOpen() return P.Phone.IsShown() end

function P.Enabled(app) return app.system or not P.db.disabled[app.id] end

-- Gives an app its saved tables and runs its onInit, once per session (and again after it broke and is opened anew)
function P.Boot(app)
	if app.booted or not P.db or not P.Enabled(app) then return end
	app.booted, app.broken = true, nil
	app.db, app.charDB = P.AppStore(app.id)
	P.Emit("APPS")
	if app.onInit then P.Guard(app, "onInit", app.onInit, app) end
end
P.Watch("DB", function()
	-- the phone's own apps registered before the saved data was there
	P.After(0, function() for _, app in ipairs(P.order) do P.Boot(app) end end)
end)

-- early = true: started before the world is on the screen, for an app that changes what the player sees there. The others wait for the first picture
P.On("PLAYER_LOGIN", function() for _, app in ipairs(P.order) do if app.early then P.Boot(app) end end end)

-- Forgets an app's frames; they are built again when it opens. (Frames can't be deleted in WoW: the old ones stay hidden.)
function P.Unbuild(app)
	P.Settle(app, "slide") -- two pages may still be sliding
	if app.root then app.root:Hide() end
	app.pair, app.shown = nil, nil
	app.root, app.screens, app.stack = nil, {}, {}
	P.SecureDrop(app)
end
-- Stops all an app has running. Its saved data stays.
function P.Stop(app)
	if app.onStop and app.booted then P.Guard(app, "onStop", app.onStop, app) end
	app.epoch, app.booted = app.epoch + 1, false
	if app.frame then app.frame:UnregisterAllEvents() end
	app.events, app.handlers = {}, {}
	app:ClearLive()
	app:KeepOpen(false)
	app:SetBadge(0)
	if P.Phone.current == app then P.Phone.GoHome(true) end
	P.Phone.SettleApp()
	P.Unbuild(app)
	P.Recent(app, true)
end

function P.SetEnabled(app, on)
	if app.system then return end
	P.db.disabled[app.id] = (not on) or nil
	if on then P.Boot(app) else P.Stop(app) end
	P.Emit("APPS")
end

function P.AppError(app, where, err)
	local t = GetTime()
	local list = app.faults
	list[#list + 1] = { at = t, text = where .. ": " .. err }
	app.lastError = where .. ": " .. err
	if #list > 20 then table.remove(list, 1) end
	local recent = 0
	for _, f in ipairs(list) do if t - f.at < WINDOW then recent = recent + 1 end end
	if (recent >= BUDGET or where == "build") and not app.broken then
		app.broken = true
		-- not from inside the app's own code
		P.After(0, function()
			P.Stop(app)
			app.faults = {}
			P.Emit("APPS")
			P.Phone.Alert({ title = app.name .. " stopped working", text = "Your phone and other apps aren't affected.",
				buttons = { { "Details", function() P.Phone.Alert({ title = app.name, text = app.lastError, small = true, buttons = { { "Close" } } }) end }, { "OK", primary = true } } })
		end)
	end
end

---------------------------------------------------------------------------
-- Screens
---------------------------------------------------------------------------
-- app:AddScreen("main", { title, build = function(body, app), onShow = function(body, arg), onHide, transparent, back, corner })
-- corner: a small round button across from the title, { glyph = "list", open = "log" } or with onClick = function(body)
function App:AddScreen(name, def)
	if type(name) ~= "string" or type(def) ~= "table" or type(def.build) ~= "function" then error("AddScreen(name, { build = function })", 2) end
	self.defs[name] = def
	return self
end
-- app:SetTabs({ { screen = "main", label = "Home", glyph = "grid" }, ... }) : a bar at the bottom. Call it before the app opens.
function App:SetTabs(list) self.tabs = list return self end

local function isTab(app, name)
	for _, t in ipairs(app.tabs or {}) do if t.screen == name then return true end end
	return false
end

local function buildRoot(app)
	if app.root then return end
	local root = CreateFrame("Frame", nil, P.Phone.host)
	-- the size of the screen, not of the host: that is the opening the app is seen through while it grows
	root:SetSize(P.W, P.H)
	root:SetPoint("TOPLEFT", P.IsGlass() and P.Phone.host or P.Phone.parts.screen, "TOPLEFT", 0, 0)
	root.wmApp = app
	root.ends = P.H - math.max(P.HOME, P.Corner() * .5)
	root.bg = P.IsGlass() and P.Phone.parts.back or P.Glass(root, "bg") -- stays put while pages slide over it, so the round corners do too
	root:Hide()
	app.root = root
	if app.tabs then
		local bar = CreateFrame("Frame", nil, root)
		bar:SetFrameLevel(root:GetFrameLevel() + 40)
		bar:SetWidth(P.W)
		bar:SetPoint("BOTTOM", P.IsGlass() and P.Phone.host or root, "BOTTOM", 0, 0) -- (it rides on the opening's lower edge)
		bar:SetHeight(TABS + P.HOME)
		bar:EnableMouse(true)
		root.tabs, root.order = {}, {}
		local w, x, y = P.W / #app.tabs, 0, 0
		if P.IsGlass() then -- a bar of its own that floats over the page, and a drop on it for the tab that is open
			local long = math.min(P.W - 28, 118 * #app.tabs + 12)
			w, x, y = (long - 12) / #app.tabs, (P.W - long) / 2 + 6, 1
			local float = CreateFrame("Frame", nil, bar)
			float:SetSize(long, TABS)
			float:SetPoint("TOP", bar, "TOP", 0, 0)
			local p = P.Round(float, TABS / 2, "surface")
			p.rim:SetAlpha(0)
			P.Rim(p, float, "pill", TABS / 2)
			local drop = CreateFrame("Frame", nil, float)
			drop:SetSize(w, TABS - 10)
			P.Piece(drop, "clear", TABS - 10, nil, true)
			bar.drop, bar.dropAt = drop, function(k) -- k: at which tab, also between two
				local n = math.max(1, math.min(#app.tabs, math.floor(k)))
				local a, b = root.order[n], root.order[math.min(#app.tabs, n + 1)]
				drop:SetPoint("LEFT", float, "LEFT", P.Lerp(a.x, b.x, k - n), 0)
				drop:SetWidth(P.Lerp(a.w, b.w, k - n))
			end
			root.bar = bar
			root.pages = CreateFrame("Frame", nil, root) -- pages end where the bar begins, also while the app opens
			root.pages:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
			root.pages:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 0)
			root.pages:SetClipsChildren(true)
			root.ends = P.H - TABS - P.HOME
		else
			P.Glass(bar, "surface")
			local cover = P.Fill(bar, "surface", nil, "BACKGROUND", 1) -- squares off the round top corners
			cover:SetPoint("TOPLEFT") cover:SetPoint("TOPRIGHT") cover:SetHeight(42)
			local line = P.Fill(bar, "line", nil, "BORDER")
			line:SetPoint("TOPLEFT") line:SetPoint("TOPRIGHT") P.Hair(line)
		end
		for i, t in ipairs(app.tabs) do
			local b = CreateFrame("Button", nil, bar)
			b:SetSize(w, TABS)
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", x + (i - 1) * w, y)
			b:SetFrameLevel(bar:GetFrameLevel() + 6)
			b.n, b.x, b.w = i, 6 + (i - 1) * w, w
			b.g = P.Glyph(b, t.glyph or "grid", 22, "sub")
			if t.mark then -- a white drawing of the app's own, as for its icon
				b.g:SetTexture(P.MarkFile(t, 22))
				b.g:SetTexCoord(0, 1, 0, 1)
			end
			b.g:SetPoint("TOP", b, "TOP", 0, -9)
			b.l = P.Text(b, t.label, { size = 11, weight = "medium", color = "sub", justify = "CENTER" })
			b.l:SetPoint("TOP", b, "TOP", 0, -34)
			P.Press(b, function() app:Open(t.screen) end)
			root.tabs[t.screen], root.order[i] = b, b
		end
		if P.IsGlass() then -- a long word gets more room than a short one
			local all, tight = 0, false
			for _, b in ipairs(root.order) do
				b.need = b.l:GetStringWidth() + 18
				all, tight = all + b.need, tight or b.need > w
			end
			local at = 0
			for _, b in ipairs(tight and root.order or {}) do
				b.w = b.need + (w * #app.tabs - all) / #app.tabs
				b.x = 6 + at
				b:SetWidth(b.w)
				b:SetPoint("TOPLEFT", bar, "TOPLEFT", x + at, y)
				at = at + b.w
			end
		end
	end
	if P.IsGlass() then
		root.fade = CreateFrame("Frame", nil, root)
		root.fade:SetFrameLevel(root:GetFrameLevel() + 33) -- over what a page holds, under what floats on it
		root.fade:SetAllPoints(root)
		P.Fade(root.fade, root.ends)
		root.fade:SetScript("OnUpdate", function(self) -- only as long as there is more below
			local s = app.shown and app.shown.body.scrolls
			self:SetAlpha(s and s:IsVisible() and math.max(0, math.min(1, (s.total - s:GetHeight() - s.at) / 24)) or 0)
		end)
	end
end

-- How wide an app's pages are. One that doesn't say tablet = true was made for a phone: on a tablet it gets a phone's width in the middle.
function P.PageWidth(app) return (not app or app.tablet) and P.W or math.min(PHONE, P.W) end

-- a screen's frame, built the first time it is shown. nil when it can't be.
local function ensure(app, name)
	local s = app.screens[name]
	if s then return s end
	local def = app.defs[name]
	if not def then
		P.AppError(app, "Open", "there is no screen named '" .. tostring(name) .. "'")
		return nil
	end
	s = CreateFrame("Frame", nil, app.root.pages or app.root)
	s:SetSize(P.W, P.H)
	s:SetPoint("TOPLEFT", app.root, "TOPLEFT", 0, 0)
	s:EnableMouse(not def.transparent)
	s.name, s.def = name, def
	if not def.transparent then
		-- only between the status bar and the home strip: a square page may not reach the glass's round corners
		local high, low = math.max(P.STATUS, P.Corner() * .8), math.max(P.HOME, P.Corner() * .5)
		if P.IsGlass() then
			s.fill = P.PagePicture(s, high, P.H)
			P.WallMask(s, s.fill, P.Phone.parts.screen)
		else
			s.fill = P.Fill(s, "bg")
			s.fill:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -high)
			s.fill:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, low)
		end
	end
	local top, bottom = P.STATUS, P.HOME
	local wide = def.transparent and P.W or P.PageWidth(app)
	local side = (P.W - wide) / 2
	if def.title then
		s.title = P.Text(s, def.title, { size = isTab(app, name) and (P.IsGlass() and 26 or 24) or 17, weight = "bold", width = 230, justify = isTab(app, name) and "LEFT" or "CENTER" })
		if isTab(app, name) or name == app.start then
			s.title:SetJustifyH("LEFT")
			P.SetFont(s.title, P.IsGlass() and 26 or 24, "bold")
			s.title:SetPoint("LEFT", s, "TOPLEFT", side + 20, -(top + HEAD() / 2))
		else
			s.title:SetPoint("CENTER", s, "TOP", 0, -(top + HEAD() / 2))
		end
		top = top + HEAD()
	end
	if name ~= app.start and not isTab(app, name) and def.back ~= false then
		local round = P.IsGlass() and not def.transparent
		s.back = P.UI.IconButton(s, { glyph = "back", size = round and 38 or 40, glyphSize = round and 17 or 20, color = def.transparent and "white" or round and "text" or "accent", background = round and "raised" or nil, onClick = function() app:Back() end })
		s.back:SetPoint("LEFT", s, "TOPLEFT", side + (P.IsGlass() and 16 or 8), -(P.STATUS + HEAD() / 2))
	end
	if def.corner and def.title then -- something small across from the title, for what is seldom needed
		local c = def.corner
		s.corner = P.UI.IconButton(s, { glyph = c.glyph or "list", size = 34, glyphSize = 16, color = "sub", background = P.IsGlass() and "raised" or nil, onClick = function() if c.open then app:Open(c.open) elseif c.onClick then P.Guard(app, "corner", c.onClick, s.body) end end })
		s.corner:SetPoint("RIGHT", s, "TOPRIGHT", -(side + 16), -(P.STATUS + HEAD() / 2))
	end
	if app.tabs then bottom = bottom + TABS end -- (the bar stays on deeper pages too)
	if def.transparent then top, bottom = 0, 0 end -- the whole glass
	local body = CreateFrame("Frame", nil, s)
	body:SetSize(wide, P.H - top - bottom)
	body:SetPoint("TOPLEFT", s, "TOPLEFT", side, -top)
	body.app, body.name, body.wmPage, s.body = app, name, true, body
	function body:SetTitle(t) if s.title then s.title:SetText(t) end end
	if s.back then s.back:SetFrameLevel(body:GetFrameLevel() + 20) end
	if s.corner then s.corner:SetFrameLevel(body:GetFrameLevel() + 20) end
	app.screens[name] = s
	if not P.Guard(app, "build", def.build, body, app) then
		app.screens[name] = nil
		s:Hide()
		return nil
	end
	return s
end

local function shown(app, s, arg)
	P.Guard(app, "onShow", s.def.onShow or function() end, s.body, arg)
	if P.Phone.growing ~= app then app.root.bg:SetShown(not s.def.transparent) end
	P.Phone.Transparent(s.def.transparent)
	if app.root.fade then app.root.fade:SetShown(s.body.scrolls ~= nil) end
	for n, b in pairs(app.root.tabs or {}) do
		local from = app.stack[1] and app.stack[1][1] -- on a deeper page: the tab it was reached from
		local on = n == s.name or not app.root.tabs[s.name] and n == from
		local c = on and "accent" or P.IsGlass() and "text" or "sub"
		P.Paint(b.g, "SetVertexColor", c)
		P.Paint(b.l, "SetTextColor", c)
		if on and app.root.bar then
			local bar = app.root.bar
			if bar.k and bar:IsVisible() then P.Move(bar, "k", b.n, .3, bar.dropAt, nil, "swift") else bar.k = b.n bar.dropAt(b.n) end
		end
	end
	P.Emit("MOVED")
end

-- What gives a page depth while it slides: a shadow and a fine edge at its side, and a veil over the page it covers
local function depth(s)
	if s.veil then return end
	s.veil = CreateFrame("Frame", nil, s)
	s.veil:SetFrameLevel(s:GetFrameLevel() + 18)
	s.veil:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -P.STATUS)
	s.veil:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, P.IsGlass() and 0 or P.HOME)
	local dark = P.Fill(s.veil, "black")
	dark:SetAllPoints(s.veil)
	if P.IsGlass() then P.WallMask(s.veil, dark, P.Phone.parts.screen) end
	s.side = CreateFrame("Frame", nil, s)
	s.side:SetPoint("TOPRIGHT", s, "TOPLEFT", 0, -P.STATUS)
	s.side:SetPoint("BOTTOMRIGHT", s, "BOTTOMLEFT", 0, P.IsGlass() and 0 or P.HOME)
	s.side:SetWidth(26)
	local shade = P.Tex(s.side, "side", "BACKGROUND")
	shade:SetAllPoints(s.side)
	shade:SetVertexColor(0, 0, 0, .6)
	local line = P.Fill(s.side, "line", nil, "ARTWORK")
	line:SetPoint("TOPRIGHT") line:SetPoint("BOTTOMRIGHT")
	line:SetWidth(1)
end
-- k: how far the upper page is off to the right, 1 to 0
local function slideAt(app, k)
	local over, under = app.pair[1], app.pair[2]
	over:SetPoint("TOPLEFT", app.root, "TOPLEFT", P.W * k, 0)
	under:SetPoint("TOPLEFT", app.root, "TOPLEFT", -P.W * .3 * (1 - k), 0)
	under.veil:SetAlpha(.45 * (1 - k))
	over.side:SetAlpha(math.min(1, (1 - k) * 5) * math.min(1, k * 5))
end

local function swap(app, s, arg, dir)
	local old = app.shown
	if old == s then
		return shown(app, s, arg)
	end
	local visible = old and dir ~= 0 and app.root:IsVisible()
	local over, under = dir > 0 and s or old, dir > 0 and old or s
	-- turning back while these two are still sliding: go on from where they are
	local turned = visible and app.pair and app.pair[1] == over and app.pair[2] == under
	if not turned then P.Settle(app, "slide") end
	app.shown = s
	if old then P.Guard(app, "onHide", old.def.onHide or function() end, old.body) end
	s:Show()
	P.moving = visible and app or nil -- (Secure.lua keeps its buttons away while a page slides)
	shown(app, s, arg)
	if not app.root then return end
	if dir >= 0 or isTab(app, s.name) and not app.returning then P.Listen(app, s) end
	if not visible then
		s:SetPoint("TOPLEFT", app.root, "TOPLEFT", 0, 0)
		if s.veil then s.veil:Hide() s.side:Hide() end
		if old then old:Hide() end
		return P.Emit("MOVED")
	end
	app.pair = { over, under }
	for _, page in ipairs(app.pair) do depth(page) end
	over:SetFrameLevel(app.root:GetFrameLevel() + 20)
	under:SetFrameLevel(app.root:GetFrameLevel() + 1)
	over.veil:Hide() over.side:Show()
	under.veil:Show() under.side:Hide()
	if not turned then app.slide = dir > 0 and 1 or 0 end
	P.Move(app, "slide", dir > 0 and 0 or 1, .34, function(k) slideAt(app, k) end, function()
		for _, page in ipairs(app.pair) do
			page.veil:Hide() page.side:Hide()
			page:SetShown(page == app.shown)
		end
		app.pair = nil
		P.moving = nil
		P.Emit("MOVED")
	end, "swift")
end

-- A page with a search field: what is typed goes there at once. Not when that would take the keys from someone who needs them: in a
-- fight, on the move, or just back from a /reload. A click anywhere else, or being attacked, gives them back.
local typing
function P.Listen(app, s)
	local e = s.body and s.body.wmSearch
	if not e then return end
	C_Timer.After(0, function()
		if app.shown ~= s or not e:IsVisible() or app.resuming or P.InCombat() then return end
		if GetUnitSpeed and (P.Readable(GetUnitSpeed("player")) or 0) > 0 then return end
		typing = e
		e:SetFocus()
	end)
end
local function quiet() if typing then typing:ClearFocus() typing = nil end end
P.On("PLAYER_REGEN_DISABLED", quiet)
P.On("GLOBAL_MOUSE_DOWN", function() if typing and not typing:IsMouseOver() then quiet() end end)

-- Makes the app ready to be shown on a screen. false when it broke.
function P.Prepare(app, name, arg)
	if app.broken and not app.booted then app.broken = nil end -- opened anew after it was closed
	P.Boot(app)
	if app.broken then return false end
	buildRoot(app)
	if name or not app.shown or not app.stack[1] then
		name = name or app.start
		local s = ensure(app, name)
		if not s then return false end
		app.stack = (name == app.start or isTab(app, name)) and { { name, arg } } or { { app.start }, { name, arg } }
		swap(app, s, arg, 0)
	else
		shown(app, app.shown, nil)
		P.Listen(app, app.shown)
	end
	return not app.broken
end

-- app:Open("detail", arg): goes to a screen, on top of this one. Opens the phone and the app when they aren't up.
function App:Open(name, arg)
	if P.Phone.current ~= self then return P.Phone.OpenApp(self.id, name, arg) end
	name = name or self.start
	local s = ensure(self, name)
	if not s then return false end
	local st = self.stack
	if isTab(self, name) or name == self.start then
		local deep = #st > 1
		self.stack = { { name, arg } }
		swap(self, s, arg, deep and -1 or 0)
	else
		if st[#st] and st[#st][1] == name then st[#st][2] = arg else st[#st + 1] = { name, arg } end
		swap(self, s, arg, 1)
	end
	return true
end
-- app:Back(): the screen before this one; the home screen when there is none
-- like Open, but the phone and the page are simply there: for coming back to where the player was, after a /reload
function App:Resume(name, arg)
	self.resuming = true
	local ok = self:Open(name, arg)
	C_Timer.After(.1, function() self.resuming = nil end)
	P.Settle(P.Phone, "out")
	P.Phone.SettleApp()
	P.Settle(self, "slide")
	return ok
end
function App:Back()
	local st = self.stack
	if #st <= 1 then return P.Phone.GoHome() end
	st[#st] = nil
	local s = ensure(self, st[#st][1])
	self.returning = true
	if s then swap(self, s, st[#st][2], -1) end
	self.returning = nil
end
function App:Close() if P.Phone.current == self then P.Phone.GoHome() end end
function App:IsOpen() return P.Phone.current == self and P.Phone.IsShown() end
function App:CurrentScreen() return self.shown and self.shown.name end

---------------------------------------------------------------------------
-- Events and timers that stop with the app
---------------------------------------------------------------------------
function App:RegisterEvent(event, fn)
	if type(fn) ~= "function" then error("RegisterEvent(event, function)", 2) end
	if not self.frame then
		self.frame = CreateFrame("Frame")
		self.frame:SetScript("OnEvent", function(_, e, ...) if self.events[e] then P.Guard(self, e, self.events[e], ...) end end)
	end
	self.events[event] = fn
	return (pcall(self.frame.RegisterEvent, self.frame, event)) -- false: this client has no such event
end
function App:UnregisterEvent(event)
	self.events[event] = nil
	if self.frame then pcall(self.frame.UnregisterEvent, self.frame, event) end
end
-- app:After(seconds, fn) and app:Every(seconds, fn) -> timer; timer:Cancel()
function App:After(sec, fn)
	local h, epoch = { Cancel = function(t) t.off = true end }, self.epoch
	C_Timer.After(sec, function() if not h.off and self.epoch == epoch then P.Guard(self, "timer", fn) end end)
	return h
end
function App:Every(sec, fn)
	local h, epoch = { Cancel = function(t) t.off = true end }, self.epoch
	sec = math.max(.05, sec)
	local function tick()
		if h.off or self.epoch ~= epoch then return end
		P.Guard(self, "timer", fn)
		C_Timer.After(sec, tick)
	end
	C_Timer.After(sec, tick)
	return h
end

---------------------------------------------------------------------------
-- Telling the player something
---------------------------------------------------------------------------
-- app:Notify({ title, text, screen, arg, urgent, silent })
function App:Notify(o) return P.Notify(self, type(o) == "table" and o or { text = tostring(o) }) end
-- an app's red number: its own, or how many of its notifications the player hasn't seen, if those are more
function P.News(app) return math.max(app.badge, P.Unseen(app)) end
function App:SetBadge(n)
	n = math.max(0, math.floor(tonumber(n) or 0))
	if n == self.badge then return end
	self.badge = n
	P.Emit("BADGE", self)
end
-- app:SetLive({ left, right, color, screen, arg }): what is going on now, in the pill at the top of the phone. app:ClearLive()
function App:SetLive(o) P.SetLive(self, o) end
function App:ClearLive() P.SetLive(self, nil) end
-- app:Prompt({ which = "CONFIRM_SUMMON", title, text, note, picture, yes, no, pressed }): a question with two buttons, the game's or your own, see Notify.lua
function App:Prompt(o) return P.Prompt(self, o) end
function App:Prompting() return P.Prompting() end -- is one up? Another would take its place
-- app:KeepOpen(true): a click beside the phone doesn't put it away while this app is on it, for something the player does in the game meanwhile
function App:KeepOpen(on) P.held = on and self or P.held ~= self and P.held or nil end
-- app:Alert({ title, text, buttons = { { "Cancel" }, { "Delete", fn, danger = true } } })
function App:Alert(o) o.app = self P.Phone.Alert(o) end
function App:PlaySound(id) P.Sound(id) end
function App:Color(name) return P.Rgba(name) end
-- app:SecureButton(anchor, { type = "spell", spell = "Fireball" }): see Secure.lua
function App:SecureButton(anchor, attributes) return P.SecureButton(self, anchor, attributes) end
P.App = App
