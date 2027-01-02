-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Phone: the handset, its status bar and live pill, opening and closing it, and moving between home and apps.
local _, P = ...
local Phone = {}
P.Phone = Phone
-- The handsets. inset: left, top, right, bottom, from the outline to the screen. px: the corner cell of its pictures (tools/make_art.py).
-- corner: how round what fills the glass must be; where the front covers the screen's corners it hardly matters.
-- w, h: the size of the screen, where it isn't a phone's 360 x 760.
-- round: its outer corners. rim: how wide its metal is. gloss: how much of the lamp shows in its front (LOOK in tools/make_frames.py has the same numbers).
-- camera: what is cut out of the screen: "pill", "hole", or nothing when it sits in the front above it.
P.MODELS = {
	halo = { name = "Halo", round = 56, rim = 5.4, gloss = .55, inset = { 12, 12, 12, 12 }, px = 64, corner = 40, camera = "pill" },
	slate = { name = "Slate", round = 34, rim = 4.6, gloss = .55, inset = { 10, 10, 10, 10 }, px = 64, corner = 12, camera = "hole" },
	classic = { name = "Classic", round = 52, rim = 5.6, gloss = 1, inset = { 14, 70, 14, 88 }, px = 100, corner = 4, button = true },
	clear = { name = "Clear", round = 46, inset = { 20, 58, 20, 62 }, px = 90, corner = 6, inside = true },
	tank = { name = "Tank", round = 44, rim = 15, gloss = .6, inset = { 25, 25, 25, 25 }, px = 64, corner = 8, camera = "hole" },
	canvas = { name = "Canvas", round = 44, rim = 5.2, gloss = .9, tablet = true, w = 570, h = 760, inset = { 24, 24, 24, 24 }, px = 64, corner = 12 },
	folio = { name = "Folio", round = 46, rim = 5.6, gloss = 1, tablet = true, w = 570, h = 760, inset = { 24, 58, 24, 84 }, px = 100, corner = 4, button = true },
}
P.MODEL_ORDER = { "halo", "slate", "classic", "tank", "clear", "canvas", "folio" }
P.FINISHES = { graphite = { .56, .58, .64 }, silver = { 1, 1, 1 }, gold = { 1, .82, .5 }, rose = { 1, .7, .7 }, blue = { .5, .68, 1 }, green = { .52, .82, .64 }, grape = { .68, .46, 1 } }
P.FINISH_ORDER = { "graphite", "silver", "gold", "rose", "blue", "green", "grape", "class" }
function P.Finish(id)
	if id ~= "class" then return P.FINISHES[id] or P.FINISHES.graphite end
	local _, class = UnitClass("player")
	local c = (rawget(_G, "RAID_CLASS_COLORS") or {})[P.Readable(class) or ""]
	return c and { c.r, c.g, c.b } or P.FINISHES.silver
end
local function model() return P.MODELS[P.db.model] or P.MODELS.halo end
local function screenSize() local m = model() return m.w or 360, m.h or 760 end
function P.IsTablet() return model().tablet or false end
local LEVEL = { home = 5, card = 22, host = 30, recent = 125, alert = 140, center = 160, lock = 180, status = 200, banner = 218, bezel = 230 }
P.LEVEL = LEVEL
local win, ph = nil, {}
Phone.parts = ph

function Phone.IsShown() return win ~= nil and win:IsShown() and not Phone.closing end
function Phone.Covered() return not Phone.IsShown() or Phone.locked or P.CenterShown() or P.RecentShown() or (ph.alert and ph.alert:IsShown()) or false end

---------------------------------------------------------------------------
-- Size and place
---------------------------------------------------------------------------
local function scale()
	local m, k = model(), UIParent:GetHeight() * .8 / (P.H + 24)
	if m.own then -- somebody's art may reach far beyond the screen: the whole of it counts
		k = math.min(UIParent:GetHeight() * .86 / (P.H + m.inset[2] + m.inset[4]), UIParent:GetWidth() * .9 / (P.W + m.inset[1] + m.inset[3]))
	end
	return math.max(m.own and .1 or .4, k * P.db.size)
end
-- Phone.out: how far the phone is out, from 0 (below the edge of the game's screen) to 1
Phone.out = 1
local function place()
	local s, uw, uh = win:GetScale(), UIParent:GetWidth(), UIParent:GetHeight()
	local i = model().inset
	local left, top, right, bottom = (P.W / 2 + i[1]) * s, (P.H / 2 + i[2]) * s, (P.W / 2 + i[3]) * s, (P.H / 2 + i[4]) * s
	local x, y = P.db.x or uw * .76, P.db.y or uh * .5
	x, y = math.max(left, math.min(uw - right, x)), math.max(bottom, math.min(uh - top, y))
	win:ClearAllPoints()
	win:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, (y - (1 - Phone.out) * (y + top + 30)) / s)
end
function Phone.ApplySize()
	if not win then return end
	win:SetScale(scale())
	P.Hairs()
	place()
	P.Emit("MOVED")
end
local function dragFrom(f)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() P.HideSecure() Phone.busy = true win:SetClampedToScreen(true) win:StartMoving() end)
	f:SetScript("OnDragStop", function()
		if not win then return end
		win:StopMovingOrSizing()
		win:SetClampedToScreen(false) -- it has to be free to leave the screen when it is put away
		local x, y = win:GetCenter()
		if x then P.db.x, P.db.y = x * win:GetScale(), y * win:GetScale() end
		Phone.busy = false
		place()
		P.Emit("MOVED")
	end)
end

local function tip(f, title, text)
	f:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		local t, x = title, text
		if type(t) == "function" then t, x = t() end
		GameTooltip:SetText(t)
		if x then GameTooltip:AddLine(x, .8, .8, .8, true) end
		GameTooltip:Show()
	end)
	f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
P.Tip = tip

local function layer(name, parent)
	local f = CreateFrame("Frame", nil, parent or ph.screen)
	f:SetFrameLevel(win:GetFrameLevel() + LEVEL[name])
	f:SetAllPoints(ph.screen)
	return f
end
Phone.Layer = layer

---------------------------------------------------------------------------
-- Building it (the first time it opens)
---------------------------------------------------------------------------
local CHARGE = 13.7 -- how wide a full battery's bar is
local function buildStatus()
	local bar = CreateFrame("Button", nil, win)
	bar:SetFrameLevel(win:GetFrameLevel() + LEVEL.status)
	bar:SetPoint("TOPLEFT") bar:SetPoint("TOPRIGHT")
	bar:SetHeight(P.STATUS)
	bar:RegisterForClicks("LeftButtonUp")
	bar:SetScript("OnClick", function() if not Phone.locked then P.ToggleCenter() end end)
	dragFrom(bar)
	ph.clock = P.Text(bar, "", { size = 14, weight = "bold", justify = "CENTER" })
	ph.clock:SetPoint("CENTER", bar, "LEFT", P.IsTablet() and 42 or 58, -3)
	-- signal: the connection to the game. battery: the wear on your gear.
	ph.signal, ph.battery = P.Glyph(bar, "signal", 17, "text"), P.Glyph(bar, "battery", 25, "text")
	ph.battery:SetPoint("RIGHT", bar, "RIGHT", -30, -3)
	ph.signal:SetPoint("RIGHT", ph.battery, "LEFT", -5, 0)
	-- the charge: a rounded bar with the same gap to the shell on every side when it is full
	local charge = CreateFrame("Frame", nil, bar)
	charge:SetPoint("LEFT", ph.battery, "LEFT", 4.75, 0)
	charge:SetSize(CHARGE, 6.4)
	charge.bar = P.Round(charge, 2, "text", nil, "OVERLAY")
	ph.charge = charge
	local hover = CreateFrame("Frame", nil, bar)
	hover:SetPoint("RIGHT", bar, "RIGHT", -26, -3)
	hover:SetSize(56, 24)
	hover:EnableMouse(true)
	hover:SetScript("OnMouseUp", function() if not Phone.locked then P.ToggleCenter() end end)
	dragFrom(hover)
	tip(hover, function() return "Your phone", ("Signal: %d ms to the game\nBattery: your gear is at %d%% durability"):format(ph.ms or 0, (ph.wear or 1) * 100) end)
	-- the pill
	local pill = CreateFrame("Button", nil, bar)
	pill:SetFrameLevel(bar:GetFrameLevel() + 3)
	pill:SetSize(92, 26)
	pill:SetPoint("CENTER", bar, "CENTER", 0, -3)
	P.Round(pill, 13, "black")
	pill.lens = P.Circle(pill, 9, { .1, .11, .17 }, "ARTWORK")
	pill.lens:SetPoint("RIGHT", pill, "RIGHT", -9, 0)
	pill.dot = P.Circle(pill, 7, "accent", "OVERLAY")
	pill.dot:SetPoint("LEFT", pill, "LEFT", 11, 0)
	pill.left = P.Text(pill, "", { size = 11, weight = "medium", color = "white" })
	pill.left:SetPoint("LEFT", pill, "LEFT", 23, 0)
	pill.right = P.Text(pill, "", { size = 11, weight = "bold", color = "white", justify = "RIGHT" })
	pill.right:SetPoint("RIGHT", pill, "RIGHT", -12, 0)
	pill:RegisterForClicks("LeftButtonUp")
	pill:SetScript("OnClick", function()
		local l = P.live
		if l and not Phone.locked then Phone.OpenApp(l.app.id, l.screen, l.arg) elseif not Phone.locked then P.ToggleCenter() end
	end)
	dragFrom(pill)
	ph.status, ph.pill = bar, pill
end

local listed
local function build()
	P.W, P.H = screenSize()
	win = CreateFrame("Frame", "WoWMobilePhone", UIParent)
	Phone.win = win
	win:Hide()
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetSize(P.W, P.H)
	win:SetMovable(true)
	win:EnableMouse(true)
	if not listed then listed = true tinsert(UISpecialFrames, "WoWMobilePhone") end -- Escape puts it away
	local shell = CreateFrame("Frame", nil, win)
	ph.shell = shell
	shell:SetFrameLevel(win:GetFrameLevel() + LEVEL.bezel)
	-- The shadow it stands in: close and dark at its edge, and a wide soft one that falls away from the lamp above on the left
	local falls = CreateFrame("Frame", nil, win)
	falls:SetPoint("TOPLEFT", shell, "TOPLEFT", 12, -24)
	falls:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", 12, -20)
	local shadows = { P.Nine(win, "model\\shadow_far", 100 / 256, 100, "BACKGROUND", -8, 40, falls), P.Nine(win, "model\\shadow_near", 100 / 256, 100, "BACKGROUND", -7, 40, shell) }
	function shadows:Fit(round) for _, s in ipairs(self) do s.out = 40 * round / 50 s:SetRadius(2 * round) end end -- their corners are the model's
	ph.shadow = { SetAlpha = function(_, a) shadows[1]:SetColor("black", .62 * a) shadows[2]:SetColor("black", .7 * a) end, SetShown = function(_, on) for _, s in ipairs(shadows) do s:SetShown(on) end end, Fit = function(_, round) shadows:Fit(round) end }
	for _, k in ipairs({ { "LEFT", 150, 28 }, { "LEFT", 200, 56 }, { "LEFT", 266, 56 }, { "RIGHT", 210, 84 } }) do
		local key = CreateFrame(k[1] == "RIGHT" and "Button" or "Frame", nil, win)
		key:SetFrameLevel(win:GetFrameLevel())
		key:SetSize(8, k[3])
		key:SetPoint("TOP" .. k[1], shell, "TOP" .. k[1], k[1] == "LEFT" and -3.4 or 3.4, -k[2])
		key.tex = P.Tex(key, "model\\key_" .. (k[1] == "RIGHT" and "side" or k[3] < 40 and "short" or "long"), "BACKGROUND", -6)
		key.tex:SetAllPoints(key)
		ph.keys = ph.keys or {}
		ph.keys[#ph.keys + 1] = key.tex
		if k[1] == "RIGHT" then
			ph.side = key
			key.tex = ph.keys[#ph.keys]
			key:SetHitRectInsets(-2, -6, 0, 0)
			key:SetScript("OnClick", function() Phone.Hide() end)
			tip(key, "Side button", "Puts your phone away.")
		end
	end
	ph.fronts = {}
	-- grips on the frame: drag to move
	ph.grips = {}
	for i, g in ipairs({ { "TOPLEFT", "BOTTOMLEFT" }, { "TOPLEFT", "TOPRIGHT" }, { "TOPRIGHT", "BOTTOMRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do -- the order of a model's insets
		local grip = CreateFrame("Frame", nil, shell)
		grip:SetPoint(g[1]) grip:SetPoint(g[2])
		grip:EnableMouse(true)
		dragFrom(grip)
		ph.grips[i] = grip
	end

	ph.screen = CreateFrame("Frame", nil, win)
	ph.screen:SetAllPoints(win)
	ph.screen:SetClipsChildren(true)
	ph.wall = ph.screen:CreateTexture(nil, "BACKGROUND", nil, -5)
	ph.wall:SetAllPoints(ph.screen)
	P.WallMask(ph.screen, ph.wall)
	Phone.host = layer("host")
	Phone.host:SetClipsChildren(true)
	if P.IsGlass() then P.BuildOpening() end
	P.BuildHome()
	-- what an app's icon grows into while it opens
	local card = layer("card")
	card:ClearAllPoints()
	card.bg = P.Round(card, 13, "bg")
	card.icon = P.AppIcon(card, 60)
	card.icon:SetPoint("CENTER")
	card:Hide()
	ph.card = card
	P.BuildRecent()
	P.BuildCenter()
	P.BuildLock()
	buildStatus()

	local home = CreateFrame("Button", nil, win)
	home:SetFrameLevel(win:GetFrameLevel() + LEVEL.status)
	home:SetPoint("BOTTOM", win, "BOTTOM", 0, 0)
	home:SetSize(190, P.HOME)
	home.bar = CreateFrame("Frame", nil, home)
	home.bar:SetSize(120, 5)
	home.bar:SetPoint("BOTTOM", home, "BOTTOM", 0, 8)
	home.fill = P.Round(home.bar, 2.5, "text", .8, "ARTWORK")
	local function goHome(self, button)
		if self.dragged then return end
		if Phone.locked then return Phone.Unlock() end
		if P.Editing() then return P.EndEdit() end
		if button == "RightButton" then return P.ToggleRecent() end
		if P.CenterShown() then return P.ToggleCenter(false) end
		if P.RecentShown() then return P.ToggleRecent(false) end
		if Phone.current then Phone.GoHome() else Phone.Hide() end
	end
	home:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	home:SetScript("OnClick", goHome)
	-- the Classic's real button, and the earpiece above its screen
	local button = CreateFrame("Button", nil, shell)
	button:SetFrameLevel(shell:GetFrameLevel() + 4)
	button:SetSize(58, 58)
	button.tex = P.Tex(button, "model\\homebutton", "OVERLAY")
	button.tex:SetAllPoints(button)
	button.ring = P.Tex(button, "model\\homering", "OVERLAY", 1) -- of the frame's metal
	button.ring:SetAllPoints(button)
	P.Press(button, goHome)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	P.DragHome(button)
	tip(button, "Home button", "Click: home, then put the phone away.\nRight-click: recent apps.\nDrag it onto your screen or an action bar to open your phone from there.")
	button.ear = CreateFrame("Frame", nil, shell)
	button.ear:SetSize(64, 8)
	button.ear:SetPoint("CENTER", shell, "TOP", 0, -37)
	P.Tex(button.ear, "model\\earpiece"):SetAllPoints(button.ear)
	button.eye = P.Tex(button.ear, "model\\lens")
	button.eye:SetSize(12, 12)
	button.eye:SetPoint("CENTER", button.ear, "LEFT", -20, 0)
	ph.button = button
	ph.eye = P.Tex(shell, "model\\lens", "OVERLAY")
	ph.eye:SetSize(12, 12) -- a tablet's camera, in its frame
	home:SetScript("OnEnter", function(self) self.bar:SetWidth(136) end)
	home:SetScript("OnLeave", function(self) self.bar:SetWidth(120) end)
	P.DragHome(home)
	tip(home, "Home bar", "Click: home, then put the phone away.\nRight-click: recent apps.\nDrag it onto your screen or an action bar to open your phone from there.")
	ph.home = home

	win:SetScript("OnHide", function()
		P.HideSecure()
		Phone.closing = false
		Phone.awayAt = GetTime()
		P.Settle(Phone, "out")
		Phone.SettleApp()
		local app = Phone.current
		if app and app.onClose then P.Guard(app, "onClose", app.onClose, app) end
		P.Emit("PHONE", false)
	end)
	local wait = 0
	win:SetScript("OnUpdate", function(_, dt)
		wait = wait + dt
		if wait < 1 then return end
		wait = 0
		Phone.Tick()
	end)
	Phone.ApplyModel()
	P.PaintWalls()
	win:SetScale(scale())
	P.Emit("BUILT")
end

-- Puts the player's handset round the screen. Nothing inside it moves.
local masks, shape = {}
-- A square screen needs no shape. Its white picture must not run out into black at its edges: stretched over the screen that would be a wide shade.
local SQUARE = "Interface\\Buttons\\WHITE8X8"
local function wrap() return shape == SQUARE and "CLAMP" or "CLAMPTOBLACKADDITIVE" end
function P.ScreenShape() return shape or SQUARE, (shape or SQUARE) == SQUARE end
function P.WallMask(host, tex, at) -- at: what has the shape, when that is not the picture itself
	if not host.CreateMaskTexture then return end
	local m = host:CreateMaskTexture()
	m:SetAllPoints(at or tex)
	tex:AddMaskTexture(m)
	masks[#masks + 1] = m
	if shape then m:SetTexture(shape, wrap(), wrap()) end
end
function Phone.ApplyModel()
	local id = P.MODELS[P.db.model] and P.db.model or "halo"
	local m, i, shell = P.MODELS[id], P.MODELS[id].inset, ph.shell
	shell:SetPoint("TOPLEFT", win, "TOPLEFT", -i[1], i[2])
	shell:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", i[3], -i[4])
	local front = ph.fronts[id]
	if not front and m.own then
		local pic = shell:CreateTexture(nil, "ARTWORK")
		pic:SetTexture(m.file)
		pic:SetAllPoints(shell)
		front = { { pic = pic, middle = { Hide = function() end }, SetShown = function(self, on) self.pic:SetShown(on) end } }
		ph.fronts[id] = front
	elseif not front then
		front = { P.Nine(shell, "model\\" .. id .. "_glass", m.px / 204.8, m.px, "ARTWORK", 0), P.Nine(shell, "model\\" .. id .. "_metal", m.px / 204.8, m.px, "ARTWORK", 2) }
		ph.fronts[id] = front
		-- The straight parts of both pictures are stretched, so nothing changes along them. What does is laid over them: the lamp in the glass
		-- above the screen and on its left, and the light and shade along the polished rim.
		if m.rim then
			local px, near, far = m.px, m.rim + 1.6, 1.6
			local function lay(file, order, alpha, a, ax, ay, b, bx, by)
				local t = P.Exact(P.Tex(shell, "model\\" .. file, "ARTWORK", order))
				t:SetPoint("TOPLEFT", shell, a, ax, ay)
				t:SetPoint("BOTTOMRIGHT", shell, b, bx, by)
				t:SetAlpha(alpha)
				front.over[#front.over + 1] = t
			end
			front.over = {}
			lay("gloss_h", 1, m.gloss, "TOPLEFT", px, -near, "TOPRIGHT", -px, far - i[2])
			lay("gloss_v", 1, m.gloss, "TOPLEFT", near, -px, "BOTTOMLEFT", i[1] - far, px)
			lay("rim_h", 3, 1, "TOPLEFT", px, 0, "TOPRIGHT", -px, -m.rim)
			lay("rim_h", 3, .7, "BOTTOMLEFT", px, m.rim, "BOTTOMRIGHT", -px, 0)
			lay("rim_v", 3, 1, "TOPLEFT", 0, -px, "BOTTOMLEFT", m.rim, px)
			lay("rim_v", 3, .8, "TOPRIGHT", -m.rim, -px, "BOTTOMRIGHT", 0, px)
		end
		if m.inside then -- what shows through see-through plastic, under both
			ph.inside = CreateFrame("Frame", nil, shell)
			ph.inside:SetAllPoints(shell)
			ph.inside:SetFrameLevel(shell:GetFrameLevel() - 1)
			for _, p in ipairs({ { "top", "TOPLEFT", "TOPRIGHT", i[2] }, { "bottom", "BOTTOMLEFT", "BOTTOMRIGHT", i[4] }, { "left", i[1] }, { "right", i[3] } }) do
				local t = P.Tex(ph.inside, "model\\" .. id .. "_" .. p[1], "BACKGROUND")
				if p[4] then
					t:SetPoint(p[2]) t:SetPoint(p[3])
					t:SetHeight(p[4])
				else
					local side = p[1] == "left" and "LEFT" or "RIGHT"
					t:SetPoint("TOP" .. side, ph.inside, "TOP" .. side, 0, -i[2])
					t:SetPoint("BOTTOM" .. side, ph.inside, "BOTTOM" .. side, 0, i[4])
					t:SetWidth(p[2])
				end
			end
		end
	end
	for k, f in pairs(ph.fronts) do
		for _, panel in ipairs(f) do panel:SetShown(k == id) panel.middle:Hide() end
		for _, t in ipairs(f.over or {}) do t:SetShown(k == id) end
	end
	if ph.inside then ph.inside:SetShown(m.inside or false) end
	ph.shadow:Fit(m.round or 46)
	ph.shadow:SetAlpha(m.own and 0 or m.inside and .35 or 1) -- its plastic lets the shadow behind through
	local tint = P.Finish(P.db.finish)
	if front[2] then front[2]:SetColor(tint) end
	P.Paint(ph.button.ring, "SetVertexColor", tint)
	for _, key in ipairs(ph.keys) do P.Paint(key, "SetVertexColor", tint) key:SetShown(not m.own or key == ph.side.tex) end
	for n, grip in ipairs(ph.grips) do if n % 2 == 1 then grip:SetWidth(math.max(12, i[n])) else grip:SetHeight(math.max(8, i[n])) end end
	P.SetCorner(m.corner)
	shape = m.mask or id == "halo" and P.MEDIA .. "model\\halo_mask" or SQUARE
	for _, mask in ipairs(masks) do mask:SetTexture(shape, wrap(), wrap()) end
	P.ShapeOpening(1)
	ph.button.ear:SetShown(m.button and not m.tablet or false)
	ph.eye:SetShown(m.tablet and not m.own or false)
	ph.eye:SetPoint("CENTER", shell, "TOP", 0, -i[2] / 2 - 1)
	P.PlaceButtons()
	ph.pill.rest = m.camera == "pill" and 92 or 26
	ph.pill.none = not m.camera
	Phone.PaintPill()
	place()
	P.Emit("MOVED")
end

-- From a phone to a tablet or back: another size of screen, so everything on it is built anew. The apps keep running, and what was
-- open is open again.
function Phone.Rebuild(anyway)
	local w, h = screenSize()
	if not win or (not anyway and w == P.W and h == P.H) then return end
	local was, app = Phone.IsShown(), Phone.current
	local at, pages = app and app:CurrentScreen(), app and app.stack
	P.HideSecure()
	P.EndEdit()
	Phone.SettleApp()
	P.Settle(Phone, "out")
	for _, name in ipairs({ "center", "recent", "lock" }) do P.Settle(ph[name], "k") end
	P.EndTween("pill")
	P.EndTween("alert")
	win:Hide()
	for _, a in ipairs(P.order) do P.Settle(a, "slide") P.Unbuild(a) end
	masks = {}
	P.ForgetGlass()
	P.ForgetPanes()
	P.ForgetHome()
	wipe(ph)
	win, Phone.win, Phone.host, Phone.current, Phone.clear, Phone.growing, Phone.busy = nil, nil, nil, nil, nil, nil, false
	Phone.out = 1
	if not was then return end
	Phone.Show(true)
	if app and at then
		app:Resume(at, pages[#pages] and pages[#pages][2]) -- what the page was about, too
		if app:CurrentScreen() == at and #pages > 0 then app.stack = pages end
	end
end

---------------------------------------------------------------------------
-- The status bar
---------------------------------------------------------------------------
function P.Clock()
	local s = date(P.db.clock24 and "%H:%M" or "%I:%M")
	return P.db.clock24 and s or (s:gsub("^0", ""))
end
local function wear()
	local low
	for slot = 1, 18 do
		local ok, now, max = pcall(GetInventoryItemDurability, slot)
		now, max = ok and P.Readable(now), ok and P.Readable(max)
		if now and max and max > 0 then low = math.min(low or 1, now / max) end
	end
	return low or 1
end
function Phone.Tick()
	ph.clock:SetText(P.Clock())
	local _, _, home, world = GetNetStats()
	ph.ms = math.max(tonumber(home) or 0, tonumber(world) or 0)
	ph.signal:SetAlpha(ph.ms < 150 and 1 or ph.ms < 400 and .65 or .35)
	ph.wear = wear()
	ph.charge:SetWidth(math.max(4, CHARGE * ph.wear)) -- (4: its two round ends)
	Phone.PaintStatus()
	P.Emit("TICK")
end
-- white over pictures, the theme's text colour over an app's page
function Phone.PaintStatus()
	local c = (Phone.current and (ph.k or 1) > .6 and not Phone.clear and not Phone.locked and not P.CenterShown() and not P.RecentShown()) and "text" or "white"
	-- on the bare wallpaper: in the ink that can be read on it
	if P.IsGlass() and (P.CenterShown() or P.RecentShown()) then c = "ink"
	elseif c == "white" and not (Phone.clear or P.CenterShown() or P.RecentShown()) then c = P.WallLook(Phone.locked and P.LockWall() or nil).head end
	P.Paint(ph.clock, "SetTextColor", c)
	P.Paint(ph.signal, "SetVertexColor", c)
	P.Paint(ph.battery, "SetVertexColor", c, .5) -- the shell steps back behind the charge
	ph.charge.bar:SetColor(ph.wear and ph.wear < .2 and "danger" or c)
	ph.home.fill:SetColor(c, .8)
end
-- a clear app (Camera) shows the game world through the glass
function Phone.Transparent(on)
	Phone.clear = on and true or false
	ph.wall:SetShown(not Phone.clear)
	ph.shadow:SetShown(not Phone.clear) -- it lies under the glass too and would darken the view
	Phone.PaintStatus()
end

-- The live pill: grows to hold what an app says is going on
function P.SetLive(app, o)
	if o then
		P.live = { app = app, left = tostring(o.left or ""), right = tostring(o.right or ""), color = o.color, screen = o.screen, arg = o.arg }
	elseif P.live and P.live.app == app then
		P.live = nil
	else
		return
	end
	Phone.PaintPill()
end
function Phone.PaintPill()
	if not win then return end
	local pill, l = ph.pill, P.live
	pill.left:SetText(l and l.left or "")
	pill.right:SetText(l and l.right or "")
	pill.dot:SetShown(l ~= nil)
	pill.lens:SetShown(l == nil)
	pill.lens:SetPoint("RIGHT", pill, "RIGHT", pill.rest == 92 and -9 or -8.5, 0)
	pill:SetShown(l ~= nil or not pill.none)
	if l then P.Paint(pill.dot, "SetVertexColor", l.color or P.IsGlass() and P.OverLook().hi or "accent") end
	local both = l and l.left ~= "" and l.right ~= ""
	local to = l and math.min(190, 23 + pill.left:GetStringWidth() + (both and 14 or 0) + pill.right:GetStringWidth() + 12) or pill.rest
	local from = pill:GetWidth()
	if math.abs(to - from) < 3 then return end
	P.Tween("pill", .35, function(t)
		pill:SetWidth(P.Lerp(from, to, t))
		local a = l and math.max(0, t * 2 - 1) or 0
		pill.left:SetAlpha(math.min(1, a)) pill.right:SetAlpha(math.min(1, a))
	end, nil, "spring")
end

---------------------------------------------------------------------------
-- Opening and putting away
---------------------------------------------------------------------------
function Phone.Show(noLock)
	if not P.db then return end
	if not win then
		if not P.Guard(nil, "building the phone", build) then
			P.Print("couldn't start, sorry. |cffffd100/phone errors|r shows why.")
			if win then win:Hide() end
			return
		end
		P.After(.5, function() P.ProbeHome() P.Rewrite() end)
		P.After(2.5, P.Rewrite)
	end
	if Phone.IsShown() then return end
	local function up()
		Phone.busy = true
		P.Move(Phone, "out", 1, .46, place, function() Phone.busy = false P.Emit("MOVED") end, "swift")
	end
	if Phone.closing then -- on its way out: it turns round
		Phone.closing = false
		P.Sound("open")
		return up()
	end
	Phone.out = 0
	Phone.ApplySize()
	-- the lock screen greets you after a while away; it must not cost a click every time
	local rested = not Phone.awayAt or GetTime() - Phone.awayAt > 600
	if P.db.lock and not noLock and rested then Phone.SetLocked(true) else Phone.SetLocked(false) end
	win:Show()
	Phone.Tick()
	Phone.PaintPill()
	P.Sound("open")
	up()
	local app = Phone.current
	if app then
		if app.broken or not app.root then Phone.GoHome(true)
		elseif app.onOpen then P.Guard(app, "onOpen", app.onOpen, app) end
	end
	P.Emit("PHONE", true)
end
function Phone.Hide()
	if not Phone.IsShown() then return end
	P.HideSecure()
	P.EndEdit()
	P.Sound("close")
	Phone.closing = true
	P.Move(Phone, "out", 0, .24, place, function()
		Phone.closing, Phone.busy = false, false
		win:Hide()
		Phone.out = 1
	end, "away")
end
function Phone.Toggle()
	if Phone.IsShown() then Phone.Hide() else Phone.Show() end
end

-- For apps with a window of their own: the phone makes room, and comes back where it was
function WoWMobile:Hide() Phone.Hide() end
function WoWMobile:Show() Phone.Show(true) end

-- A click on nothing, beside the phone, puts it away. We only hear of the click; one that is meant for something leaves the phone where it is:
-- a button, a window, somebody or something in the world, the place for a spell.
-- Turning the camera is a press that moves or lasts, so it doesn't count. Nor does a click that is meant for the phone: linking
-- something with Shift, or carrying something over to it.
local press
local function beside(x, y)
	local s = ph.shell:GetEffectiveScale()
	return x < ph.shell:GetLeft() * s - 10 or x > ph.shell:GetRight() * s + 10 or y < ph.shell:GetBottom() * s - 10 or y > ph.shell:GetTop() * s + 10
end
local function takesClicks(f)
	if f == WorldFrame or f == UIParent then return false end
	if f.IsForbidden and f:IsForbidden() then return true end -- the game's own, and not ours to ask
	if f.IsMouseClickEnabled then return f:IsMouseClickEnabled() end -- (some only want to know that the pointer is there: the click goes through them)
	return true
end
local function onSomething()
	for _, f in ipairs(GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }) do
		local ok, takes = pcall(takesClicks, f)
		if takes or not ok then return true end
	end
	if UnitExists("mouseover") or SpellIsTargeting and SpellIsTargeting() then return true end
	return GameTooltip and GameTooltip:IsShown() and GameTooltip:GetAlpha() > .9 or false -- a mailbox, an herb: all the game tells is its name (it fades when the pointer has left)
end
P.On("GLOBAL_MOUSE_DOWN", function(button)
	press = nil
	if button ~= "LeftButton" or not Phone.IsShown() or not win:IsVisible() or not P.db.tapAway then return end
	if ph.alert and ph.alert:IsShown() or P.Prompting() then return end -- it asks something
	if P.held and P.held == Phone.current then return end
	if IsModifierKeyDown() or GetCursorInfo() then return end
	local x, y = GetCursorPosition()
	if beside(x, y) and not onSomething() then press = { x = x, y = y, at = GetTime() } end
end)
P.On("GLOBAL_MOUSE_UP", function(button)
	local p = press
	press = nil
	if not p or button ~= "LeftButton" or not Phone.IsShown() then return end
	local x, y = GetCursorPosition()
	if GetTime() - p.at > .35 or math.abs(x - p.x) + math.abs(y - p.y) > 8 then return end
	Phone.Hide()
end)
P.On("PLAYER_REGEN_DISABLED", function() if P.db and P.db.combatHide then Phone.Hide() end end)
P.On("UI_SCALE_CHANGED", function() if win then Phone.ApplySize() end end)
P.On("DISPLAY_SIZE_CHANGED", function() if win then Phone.ApplySize() end end)
P.Watch("SETTING", function(key, v)
	if not win then return end
	if key == "model" then
		local w, h = screenSize()
		if w ~= P.W or h ~= P.H then P.After(0, Phone.Rebuild) else Phone.ApplySize() Phone.ApplyModel() end -- (not from inside the page that is about to go)
	elseif key == "finish" then Phone.ApplyModel()
	elseif key == "font" then P.After(0, function() Phone.Rebuild(true) end) -- every page is measured anew
	elseif key == "size" then Phone.ApplySize()
	elseif key == "clock24" then Phone.Tick() end
end)

---------------------------------------------------------------------------
-- Between home and apps
---------------------------------------------------------------------------
-- An app opens out of its icon. ph.k says how far it is open: 0 is the icon, 1 the whole screen. The card is the icon's shape
-- growing and turning into the page; the app itself shows in it, in its place, through an opening of the same size (Phone.host).
local function openAt(app, k)
	local c, root = ph.card, app.root
	local x, y, size = P.IconRect(app)
	local w, h = P.Lerp(size, P.W, k), P.Lerp(size, P.H, k)
	for _, f in ipairs({ c, Phone.host }) do
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", ph.screen, "TOPLEFT", P.Lerp(x, 0, k), -P.Lerp(y, 0, k))
		f:SetSize(w, h)
	end
	local glass = ph.backing ~= nil -- how this phone was made: the style may have been changed since
	c.bg:SetRadius(P.Lerp(glass and 16 or 13, P.Corner() + 4, k))
	local s, turn, seen = P.Lerp(size, 96, k), P.Part(k, .3, .85), P.Part(k, .5, .92)
	c.icon:Fit(s)
	c.icon:SetAlpha(1 - P.Part(k, .25, .6))
	local r, g, b = P.Rgba("back")
	if glass then c.bg:Each("SetVertexColor", r, g, b, 1)
	else c.bg:Each("SetVertexColor", P.Lerp(app.color[1], r, turn), P.Lerp(app.color[2], g, turn), P.Lerp(app.color[3], b, turn), 1) end
	c:SetAlpha(P.Part(k, 0, .06) * (ph.toClear and 1 - seen or 1))
	if glass then
		-- the picture is there at once; the page rides in it, held by the opening's upper edge
		c:SetAlpha(P.Part(k, 0, .06))
		local clear = ph.toClear and 1 - P.Part(k, .5, .92) or 1
		ph.backing:SetAlpha(P.Part(k, 0, .2) * clear)
		seen = P.Part(k, .14, .6)
		P.ShapeOpening(k)
		ph.edge:SetShown(k > 0 and k < 1)
		ph.edge:SetAlpha(P.Part(k, 0, .08) * (1 - P.Part(k, .82, 1)))
		ph.edge.rim:SetRadius(P.Lerp(18, math.max(20, P.Corner()) * 1.1, k))
		if root then root:SetPoint("TOPLEFT", Phone.host, "TOPLEFT", (w - P.W) / 2, 0) end
	end
	if root then root:SetAlpha(seen) end
	ph.homeScreen:SetAlpha(1 - P.Part(k, .1, .75))
	if (k > .6) ~= ph.over then ph.over = k > .6 Phone.PaintStatus() end
end
-- while it grows the card is the page's background, with its round corners
local function backs(app, on)
	if not app.root then return end
	local s = app.shown
	app.root.bg:SetShown((on or P.IsGlass()) and not (s and s.def.transparent))
	if s and s.fill then s.fill:SetShown(on) end
end
local function grow(app, to, dur)
	Phone.growing, Phone.busy = app, true
	backs(app, false)
	ph.card.icon:SetApp(app)
	ph.card:Show()
	ph.homeScreen:Show()
	if app.root then app.root:Show() end
	P.Move(ph, "k", to, dur, function(k) openAt(app, k) end, function()
		Phone.growing, Phone.busy, ph.toClear = nil, false, nil
		ph.card:Hide()
		Phone.host:SetAllPoints(ph.screen)
		backs(app, true)
		if app.root then
			app.root:SetAlpha(1)
			if to == 0 then app.root:Hide() end
		end
		if to == 1 then ph.homeScreen:Hide() end
		Phone.PaintStatus()
		P.Emit("MOVED")
	end, "swift")
end
function Phone.SettleApp() P.Settle(ph, "k") end

local function closeOverlays()
	P.ToggleCenter(false)
	P.ToggleRecent(false)
	if ph.alert then ph.alert:Hide() end
end

-- -> true when the app is up
function Phone.OpenApp(id, screen, arg)
	local app = P.apps[id]
	if not app or not P.db or not P.Enabled(app) then return false end
	P.Seen(app)
	if app.launch and not screen then -- it has a view of its own, outside the phone
		P.Boot(app)
		return (P.Guard(app, "launch", app.launch, app))
	end
	if not Phone.IsShown() then Phone.Show(true) end
	if Phone.locked then Phone.SetLocked(false) end
	P.EndEdit()
	closeOverlays()
	-- its card may still be on the way home: then it turns round
	local turned = Phone.growing == app
	if not turned then Phone.SettleApp() end
	if Phone.current == app and app.shown then
		if screen then return app:Open(screen, arg) end
		return true
	end
	local old = Phone.current
	if old then
		Phone.current = nil
		if old.root then old.root:Hide() end
		if old.onClose then P.Guard(old, "onClose", old.onClose, old) end
	end
	Phone.current = app
	if not P.Prepare(app, screen, arg) then
		Phone.current = nil
		Phone.Transparent(false)
		ph.homeScreen:Show()
		return false
	end
	P.Recent(app)
	if not turned then ph.k = 0 end
	ph.toClear = Phone.clear
	grow(app, 1, .42)
	if app.onOpen then P.Guard(app, "onOpen", app.onOpen, app) end
	return true
end

function Phone.GoHome(instant)
	local app = Phone.current
	if not win then Phone.current = nil return end
	closeOverlays()
	if not app then return end
	P.HideSecure()
	local turned = Phone.growing == app
	if not turned then Phone.SettleApp() ph.k = 1 end
	Phone.current = nil
	if app.onClose then P.Guard(app, "onClose", app.onClose, app) end
	ph.toClear = Phone.clear
	Phone.Transparent(false)
	grow(app, 0, instant and 0 or .36)
	P.Emit("MOVED")
end

---------------------------------------------------------------------------
-- A question in the middle of the screen: { title, text, small, app, buttons = { { "Label", fn, primary, danger }, ... } }
---------------------------------------------------------------------------
function Phone.Alert(o)
	if not win then
		return P.Print((o.title or "") .. ". " .. (o.text or ""))
	end
	if ph.alert then ph.alert:Hide() end
	local a = layer("alert")
	a:EnableMouse(true)
	P.Glass(a, "black", .5)
	local box = CreateFrame("Frame", nil, a)
	if P.IsGlass() then P.GlassBox(box, "card", 24, 27.6, true) else P.Round(box, 22, "surface") end
	local title = P.Text(box, o.title, { size = 17, weight = "bold", justify = "CENTER", width = 250, lines = 2 })
	title:SetPoint("TOP", box, "TOP", 0, -22)
	local text = P.Text(box, o.text or "", { size = o.small and 11 or 14, color = "sub", justify = o.small and "LEFT" or "CENTER", width = 252, lines = 14 })
	text:SetPoint("TOP", title, "BOTTOM", 0, -8)
	local list = o.buttons or { { "OK", primary = true } }
	local n = #list
	if n > 2 and list[n].primary and not list[1].primary then -- under each other, what one mostly wants is on top and Close at the bottom
		local turned = {}
		for i = n, 1, -1 do turned[#turned + 1] = list[i] end
		list = turned
	end
	for i, b in ipairs(list) do
		local w = n == 2 and 126 or 260
		local btn = P.UI.Button(box, { text = b[1], width = w, height = 42, style = b.danger and "danger" or b.primary and "primary" or "soft",
			onClick = function()
				if ph.alert ~= a then return end
				ph.alert = nil
				P.Tween(a, .14, function(t) a:SetAlpha(1 - t) end, function() a:Hide() end)
				P.Emit("MOVED")
				if b[2] then P.Guard(o.app, "alert", b[2]) end
			end })
		if n == 2 then btn:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 14 + (i - 1) * 134, 14)
		else btn:SetPoint("BOTTOM", box, "BOTTOM", 0, 14 + (n - i) * 50) end
	end
	box:SetSize(288, 22 + title:GetStringHeight() + 8 + text:GetStringHeight() + 22 + (n == 2 and 42 or n * 50 - 8) + 14)
	ph.alert = a
	P.HideSecure()
	P.Tween("alert", .2, function(t) a:SetAlpha(t) box:SetPoint("CENTER", a, "CENTER", 0, -16 * (1 - t)) end)
end
