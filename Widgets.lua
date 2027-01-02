-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Widgets: what apps build their screens from (WoWMobile.UI, documented in DEVELOPERS.md).
-- A widget's callback runs under P.Guard and is charged to the app whose screen it sits on.
local _, P = ...
local UI = P.UI

-- the app a frame belongs to (Apps.lua marks each app's root frame)
function P.OwnerOf(f)
	while f do
		if f.wmApp then return f.wmApp end
		f = f.GetParent and f:GetParent()
	end
end
local function run(f, where, fn, ...) if fn then return P.Guard(P.OwnerOf(f), where, fn, ...) end end
P.Run = run

UI.Text, UI.Paint = P.Text, P.Paint
function UI.IsGlass() return P.IsGlass() end -- which of the two styles the player has
-- how wide a thing is that fills the page it is on, with the usual 16 at each side
function UI.Wide(parent) return P.PageWidth(P.OwnerOf(parent)) - 32 end
function UI.Color(name, alpha) return P.Rgba(name, alpha) end
-- UI.Hair(texture): makes it a line one dot of the monitor high, for between two rows. Hang it up by its TOPLEFT and TOPRIGHT, and paint it.
function UI.Hair(what) return P.Hair(what) end
function UI.Glyph(parent, name, size, colour) return P.Glyph(parent, name, size or 20, colour) end
-- "sheet": for what lies over a page and has to hide it
function UI.Box(parent, radius, colour, alpha)
	if colour == "sheet" then
		if P.IsGlass() then return P.GlassBox(parent, "card", 20, 23, true) end
		colour = "raised"
	end
	return P.Round(parent, radius or 14, colour or "surface", alpha)
end
-- UI.Icon(parent, size) -> a texture for one of the game's icons: round corners, and with the Glass look the edge of a piece of glass
function UI.Icon(parent, size)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	return P.GlassPicture(parent, t, size)
end
-- A picture that looks like an app's icon in either style: icon:SetApp({ icon = file, mark = file, marks = true }), as in RegisterApp
function UI.AppIcon(parent, size) return P.AppIcon(parent, size) end
-- a line around something: what is chosen
function UI.Ring(parent, radius, colour, alpha) return P.Outline(parent, radius or 14, colour or P.IsGlass() and "print" or "accent", alpha) end
-- The mark on what is chosen among pictures: a small round check. It hides and shows with :SetShown
function UI.Chosen(parent, size)
	local d = CreateFrame("Frame", nil, parent)
	size = size or 26
	d:SetSize(size, size)
	P.Circle(d, size, "accent", "ARTWORK"):SetPoint("CENTER")
	if P.IsGlass() then
		P.Tex(d, "glass\\round", "ARTWORK", 2):SetAllPoints(d)
		P.Shade(d, "round", size)
	end
	P.Glyph(d, "check", size * .58, "on"):SetPoint("CENTER")
	return d
end
-- UI.WallTile(parent, width, height): a background in the shape of a phone's screen. tile:SetWall(id), tile:Choose(on)
function UI.WallTile(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local r = w / 8 -- how round halo_mask is at this size
	local pic = f:CreateTexture(nil, "ARTWORK")
	pic:SetAllPoints(f)
	if f.CreateMaskTexture then
		local m = f:CreateMaskTexture()
		m:SetTexture(P.MEDIA .. "model\\halo_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(pic)
		pic:AddMaskTexture(m)
	end
	if P.IsGlass() then
		P.Shade(f, "small", r)
		P.Rim(P.Nine(f, "round", .375, r, "BACKGROUND", -7), f, "box", r, "OVERLAY"):SetColor("back")
	end
	local over = CreateFrame("Frame", nil, f)
	over:SetPoint("TOPLEFT", -3, 3)
	over:SetPoint("BOTTOMRIGHT", 3, -3)
	local ring, check = UI.Ring(over, r + 3), UI.Chosen(over)
	check:SetPoint("BOTTOM", f, "BOTTOM", 0, 10)
	function f:SetWall(id) P.PaintWall(pic, id, w, h) end
	function f:Choose(on) ring:SetShown(on) check:SetShown(on) end
	f:Choose(false)
	return f
end
-- UI.Window(name, width, height): the phone lying on its side, for what needs more room than a page. It has the player's finish and wallpaper,
-- can be dragged by its edge, and Escape closes it. -> window, window.screen (what to build on), window.wide and window.high (its size)
function UI.Window(name, w, h)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetFrameStrata("HIGH")
	f:SetSize(w, h)
	f:SetPoint("CENTER")
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	if UISpecialFrames then table.insert(UISpecialFrames, name) end
	P.Shadow(f, 26, .5)
	local metal = P.Round(f, 46, P.Finish(P.db.finish))
	local black = CreateFrame("Frame", nil, f)
	black:SetPoint("TOPLEFT", 3, -3)
	black:SetPoint("BOTTOMRIGHT", -3, 3)
	P.Round(black, 43, "black")
	local s = CreateFrame("Frame", nil, f)
	s:SetPoint("TOPLEFT", 12, -12)
	s:SetSize(w - 24, h - 24)
	f.screen, f.wide, f.high = s, w - 24, h - 24
	if P.IsGlass() then P.PageBox(s, 34, f.wide, f.high) else P.Round(s, 34, "bg") end
	f:HookScript("OnShow", function() metal:SetColor(P.Finish(P.db.finish)) end)
	f:Hide()
	return f
end
-- UI.Model(parent, width, height): a picture of a phone or tablet with the player's own wallpaper on its screen. picture:SetModel(id)
local SMALL = 250 / 930 -- the pictures in Media/model are drawn at this size, 256 high
function UI.Model(parent, boxW, boxH)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(boxW, boxH)
	local wall, pic = f:CreateTexture(nil, "ARTWORK", nil, 0), f:CreateTexture(nil, "ARTWORK", nil, 1)
	pic:SetPoint("CENTER")
	local mask = f.CreateMaskTexture and f:CreateMaskTexture()
	if mask then mask:SetAllPoints(wall) wall:AddMaskTexture(mask) end
	function f:SetModel(id)
		local m = P.MODELS[id]
		local i, k = m.inset -- k: how large one unit of the real thing is here
		local w, h = m.w or 360, m.h or 760
		if m.own then
			local wide = math.min(boxW, boxH * m.ratio)
			pic:SetSize(wide, wide / m.ratio)
			k = wide / (w + i[1] + i[3])
		else
			local file = m.tablet and 256 or 128
			local high = math.min(boxH * 256 / 250, boxW / ((w + i[1] + i[3]) * SMALL) * 256)
			pic:SetSize(high * file / 256, high)
			k = SMALL * high / 256
		end
		pic:SetTexture(m.file or P.MEDIA .. "model\\" .. id .. "_small")
		wall:SetSize(w * k, h * k)
		wall:SetPoint("CENTER", pic, "CENTER", (i[1] - i[3]) / 2 * k, (i[4] - i[2]) / 2 * k)
		P.PaintWall(wall, P.db.wallpaper, w * k, h * k)
		if mask then
			local shape = m.mask or id == "halo" and P.MEDIA .. "model\\halo_mask"
			mask:SetTexture(shape or "Interface\\Buttons\\WHITE8X8", shape and "CLAMPTOBLACKADDITIVE" or "CLAMP", shape and "CLAMPTOBLACKADDITIVE" or "CLAMP")
		end
	end
	return f
end

-- a button that dims while it is pressed
local function press(b, onClick)
	b:RegisterForClicks("LeftButtonUp")
	-- down at once, back up softly; an app's icon also sinks a little
	b.sunk = 0
	local function at(k)
		b:SetAlpha(1 - .35 * k)
		if b.sinks then
			b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", 3.5 * k, -3.5 * k)
			b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3.5 * k, 3.5 * k)
		end
	end
	b:SetScript("OnMouseDown", function(self) P.Move(self, "sunk", 1, .07, at) end)
	b:SetScript("OnMouseUp", function(self) P.Move(self, "sunk", 0, .22, at) end)
	b:SetScript("OnHide", function(self) P.Move(self, "sunk", 0, 0, at) end)
	b:SetScript("OnClick", function(self, ...)
		P.Sound("tap")
		run(self, "OnClick", onClick, self, ...)
	end)
	return b
end
P.Press = press

-- UI.Button(parent, { text, style = "primary" | "soft" | "danger" | "plain", width, height, onClick })
function UI.Button(parent, o)
	local b = CreateFrame("Button", nil, parent)
	local h = o.height or P.IsGlass() and 48 or 44
	b:SetSize(o.width or UI.Wide(parent), h)
	local look = ({ primary = { "accent", "white" }, danger = { "danger", "white" }, soft = { "raised", "text" }, plain = { nil, "accent" } })[o.style or "primary"]
	local glass = P.IsGlass() and look[1]
	if glass and look[1] == "danger" then look = { "danger", "danger" } end -- clear glass with red words: it warns, and doesn't shout
	if glass then
		b.bg = P.Piece(b, look[1] == "accent" and "lit" or "clear", math.min(h, 52))
		P.Glow(b, math.min(h, 52) / 2)
	elseif look[1] then b.bg = P.Round(b, math.min(14, h / 2), look[1]) end
	b.label = P.Text(b, o.text, { size = o.size or 15, weight = "medium", color = look[1] == "accent" and "on" or look[2], justify = "CENTER" })
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
	press(b, o.onClick)
	function b:SetText(t) self.label:SetText(t) end
	return b
end

-- UI.IconButton(parent, { glyph, size, color, background, onClick })
function UI.IconButton(parent, o)
	local b = CreateFrame("Button", nil, parent)
	local s = o.size or 36
	b:SetSize(s, s)
	if o.background then b.bg = P.Circle(b, s, o.background == "raised" and "clear" or o.background, "BACKGROUND", 0, o.backgroundAlpha) b.bg:SetPoint("CENTER") end
	if o.background and P.IsGlass() then
		b.rim = P.Tex(b, "glass\\round", "BORDER")
		b.rim:SetAllPoints(b)
		b.shade = P.Shade(b, "round", s)
		P.Glow(b, s / 2)
	end
	-- on: it shines in the main colour, with its picture in the ink for that
	function b:Lit(on)
		self.lit = on
		if self.bg then P.Paint(self.bg, "SetVertexColor", on and "accent" or P.IsGlass() and "clear" or o.background) end
		P.Paint(self.glyph, "SetVertexColor", on and "on" or o.color or "text")
	end
	function b:SetBack(on) if self.bg then self.bg:SetShown(on) end if self.rim then self.rim:SetShown(on) self.shade:SetShown(on) end end -- the circle behind it
	b.glyph = P.Glyph(b, o.glyph, o.glyphSize or s * .55, o.color == "white" and o.background == "accent" and "on" or o.color or "text")
	b.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
	function b:SetGlyph(name) P.SetGlyph(self.glyph, name) end
	return press(b, o.onClick)
end

-- UI.Toggle(parent, { get, set }) : get() -> bool, set(bool)
function UI.Toggle(parent, o)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(P.IsGlass() and 50 or 46, P.IsGlass() and 30 or 28)
	if P.IsGlass() then b.off, b.on = P.Piece(b, "well", 30), P.Rim(P.Round(b, 15, "accent", nil, "BORDER"), b, "groove", 15, "BORDER")
	else b.off, b.on = P.Round(b, 14, "faint", .55, "BACKGROUND"), P.Round(b, 14, "accent", nil, "BORDER") end
	b.knob = P.Circle(b, P.IsGlass() and 24 or 22, "white", "OVERLAY")
	if P.IsGlass() then
		local edge = P.Tex(b, "glass\\round", "OVERLAY", 2)
		edge:SetAllPoints(b.knob)
	end
	local function place(k)
		b.knob:SetPoint("LEFT", b, "LEFT", 3 + (P.IsGlass() and 20 or 18) * k, 0)
		b.on:SetAlpha(k)
	end
	function b:Refresh(animate)
		local ok, v = run(self, "toggle", o.get)
		v = ok and v and 1 or 0
		if animate and self.v ~= v then
			local from = self.v or 0
			P.Tween(self, .16, function(t) place(P.Lerp(from, v, t)) end)
		else
			place(v)
		end
		self.v = v
	end
	press(b, function(self)
		local _, v = run(self, "toggle", o.get)
		run(self, "toggle", o.set, not v)
		self:Refresh(true)
	end)
	b:Refresh()
	return b
end

-- UI.Check(parent, { size, get, set }): a round box to tick, the same size on and off
function UI.Check(parent, o)
	local b = CreateFrame("Button", nil, parent)
	local s = o.size or 26
	b:SetSize(s, s)
	if P.IsGlass() then 
		b.off, b.on = P.Piece(b, "well", s), P.Piece(b, "lit", s, "BORDER", true)
		P.Outline(b, s / 2, "sub", .6, "BACKGROUND", 6) -- so that an empty one is seen too
	else b.off, b.on = P.Outline(b, s / 2, "faint", nil, "BACKGROUND"), P.Round(b, s / 2, "accent", nil, "BORDER") end
	b.mark = P.Glyph(b, "check", s * .6, "on")
	b.mark:SetPoint("CENTER")
	function b:Refresh()
		local ok, v = run(self, "check", o.get)
		v = ok and v and true or false
		self.on:SetShown(v)
		self.mark:SetShown(v)
	end
	press(b, function(self)
		local _, v = run(self, "check", o.get)
		run(self, "check", o.set, not v)
		self:Refresh()
	end)
	b:Refresh()
	return b
end

-- UI.Slider(parent, { min, max, step, width, get, set })
function UI.Slider(parent, o)
	local s = CreateFrame("Frame", nil, parent)
	local w, lo, hi = o.width or 296, o.min or 0, o.max or 1
	s:SetSize(w, 28)
	s:EnableMouse(true)
	local glass = P.IsGlass()
	local kn = glass and 38 or 22 -- how wide the knob is
	local rail = CreateFrame("Frame", nil, s)
	rail:SetPoint("LEFT", s, "LEFT", 0, 0)
	rail:SetSize(w, 6)
	P.Round(rail, 3, glass and "ink" or "faint", glass and .2 or .45)
	local fill = CreateFrame("Frame", nil, s)
	fill:SetPoint("LEFT", rail, "LEFT", 0, 0)
	fill:SetSize(6, 6)
	P.Round(fill, 3, glass and "print" or "accent")
	local knob = CreateFrame("Frame", nil, s)
	knob:SetSize(kn, glass and 26 or 22)
	if glass then P.Piece(knob, "clear", 26) -- a clear drop: the bar shows through it
	else
		P.Shadow(knob, 5, .4)
		P.Circle(knob, 22, "white"):SetPoint("CENTER")
	end
	function s:Refresh(v)
		if v == nil then local _, got = run(self, "slider", o.get) v = got end
		v = math.max(lo, math.min(hi, tonumber(v) or lo))
		self.value = v
		local x = (v - lo) / (hi - lo) * (w - kn)
		knob:SetPoint("LEFT", s, "LEFT", x, 0)
		fill:SetWidth(math.max(6, x + kn / 2))
	end
	local function follow(self)
		local x = GetCursorPosition() / self:GetEffectiveScale() - self:GetLeft() - kn / 2
		local v = lo + math.max(0, math.min(1, x / (w - kn))) * (hi - lo)
		if o.step then v = lo + math.floor((v - lo) / o.step + .5) * o.step end
		if v ~= self.value then
			self:Refresh(v)
			if not o.onRelease then run(self, "slider", o.set, v) end
		end
	end
	local function stop(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		if o.onRelease then run(self, "slider", o.set, self.value) end
	end
	s:SetScript("OnMouseDown", function(self) follow(self) self:SetScript("OnUpdate", follow) end)
	s:SetScript("OnMouseUp", stop)
	s:SetScript("OnHide", stop)
	s:Refresh()
	return s
end

-- UI.Input(parent, { hint, width, max, clear, onEnter(text), onChange(text) }). clear: a button at its end that empties it
function UI.Input(parent, o)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(o.width or UI.Wide(parent), 44)
	local pad = 14
	if P.IsGlass() then pad = 18 e:SetHeight(46) P.Piece(e, "well", 46) else P.Round(e, 14, "raised") end
	P.SetFont(e, 15)
	P.Paint(e, "SetTextColor", "text")
	e:SetTextInsets(pad, o.clear and 42 or pad, 0, 0)
	if o.clear then -- a dark circle with a cross in the color of the field: there for who looks for it
		local c = CreateFrame("Button", nil, e)
		c:SetSize(34, 44)
		c:SetPoint("RIGHT", e, "RIGHT", -4, 0)
		local dot = P.Tex(c, "circle", "ARTWORK")
		dot:SetSize(20, 20)
		dot:SetPoint("CENTER")
		P.Paint(dot, "SetVertexColor", P.IsGlass() and "sub" or "bg")
		P.Glyph(c, "close", 12, P.IsGlass() and "back" or "raised"):SetPoint("CENTER")
		press(c, function() e:SetText("") e:SetFocus() end)
		c:Hide()
		e.clear = c
	end
	e:SetAutoFocus(false)
	if o.max then e:SetMaxLetters(o.max) end
	e.hint = P.Text(e, o.hint, { size = 15, color = "sub" })
	e.hint:SetPoint("LEFT", e, "LEFT", pad, 0)
	if o.search then (P.OwnerOf(parent) and parent or e).wmSearch = e end -- ready to type in as soon as its page opens (Apps.lua)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnHide", e.ClearFocus)
	e:SetScript("OnTextChanged", function(self)
		self.hint:SetShown(self:GetText() == "")
		if self.clear then self.clear:SetShown(self:GetText() ~= "") end
		run(self, "OnTextChanged", o.onChange, self:GetText())
	end)
	e:SetScript("OnEnterPressed", function(self)
		if o.onEnter then run(self, "OnEnterPressed", o.onEnter, self:GetText()) else self:ClearFocus() end
	end)
	return e
end

-- UI.Segment(parent, { options = { { value, "Label" }, ... }, width, get, set })
function UI.Segment(parent, o)
	local f = CreateFrame("Frame", nil, parent)
	local n, w = #o.options, o.width or 296
	local h = o.height or P.IsGlass() and 40 or 34
	f:SetSize(w, h)
	if P.IsGlass() then P.Piece(f, "well", h) else P.Round(f, 11, "raised") end
	local mark = CreateFrame("Frame", nil, f)
	mark:SetSize((w - 6) / n, h - 6)
	if P.IsGlass() then P.Piece(mark, "lit", h - 6) else P.Round(mark, 9, "accent") end
	local labels, gaps = {}, {}
	function f:Refresh(animate)
		local _, v = run(self, "segment", o.get)
		for i, g in pairs(gaps) do g:SetShown(o.options[i][1] ~= v and o.options[i - 1][1] ~= v) end
		for i, opt in ipairs(o.options) do
			local on = opt[1] == v
			P.Paint(labels[i], "SetTextColor", on and "on" or P.IsGlass() and "text" or "sub")
			if on then
				local to, from = 3 + (i - 1) * (w - 6) / n, self.x
				self.x = to
				P.Tween(mark, (animate and from) and .18 or 0, function(t) mark:SetPoint("LEFT", f, "LEFT", P.Lerp(from or to, to, t), 0) end)
			end
		end
	end
	for i, opt in ipairs(o.options) do
		local b = CreateFrame("Button", nil, f)
		b:SetFrameLevel(mark:GetFrameLevel() + 1)
		b:SetSize((w - 6) / n, h - 6)
		if P.IsGlass() and i > 1 then -- a hairline between two that are not chosen
			gaps[i] = P.Fill(f, "ink", .2, "ARTWORK")
			gaps[i]:SetSize(1, 14)
			gaps[i]:SetPoint("CENTER", f, "LEFT", 3 + (i - 1) * (w - 6) / n, 0)
		end
		b:SetPoint("LEFT", f, "LEFT", 3 + (i - 1) * (w - 6) / n, 0)
		labels[i] = P.Text(b, opt[2], { size = 13, weight = "medium", justify = "CENTER" })
		labels[i]:SetPoint("CENTER")
		press(b, function() run(f, "segment", o.set, opt[1]) f:Refresh(true) end)
	end
	local wide = 0 -- many words on a narrow phone: all of them a little smaller, so that none touches the next
	for _, l in ipairs(labels) do wide = math.max(wide, l:GetStringWidth() or 0) end
	local size = math.max(10, math.floor(13 * ((w - 6) / n - 10) / math.max(wide, 1)))
	if size < 13 then for _, l in ipairs(labels) do P.SetFont(l, size, "medium") end end
	f:Refresh()
	return f
end

-- UI.Scroll(parent): fills its parent. scroll:Add(widget, gap, left) stacks widgets downwards; scroll:Layout() measures again
-- after a widget changed its height or was hidden. Mouse wheel or drag moves it.
function UI.Scroll(parent)
	local s = CreateFrame("Frame", nil, parent)
	s:SetAllPoints(parent)
	s:SetClipsChildren(true)
	s:EnableMouse(true)
	s:EnableMouseWheel(true)
	local body = CreateFrame("Frame", nil, s)
	body:SetSize(math.max(1, parent:GetWidth()), 1)
	body:SetPoint("TOPLEFT", s, "TOPLEFT", 0, 0)
	s.body, s.items, s.at, s.total, s.isScroll = body, {}, 0, 0, true
	do -- its page ends softly (Apps.lua)
		local p = parent
		while p and not p.wmPage do p = p:GetParent() end
		if p and not p.scrolls then p.scrolls = s end
	end
	local function range() return math.max(0, s.total - s:GetHeight()) end
	local function put(y)
		s.at = y
		body:SetPoint("TOPLEFT", s, "TOPLEFT", 0, y)
	end
	local function within(y) return math.max(0, math.min(range(), y)) end
	local function moving(on) -- (Secure.lua keeps its buttons away meanwhile)
		if on then P.moving = s elseif P.moving == s then P.moving = nil end
		P.Emit("MOVED")
	end
	local function rest()
		s:SetScript("OnUpdate", nil)
		s.goal = nil
		moving(false)
	end
	function s:ScrollTo(y, instant)
		self:SetScript("OnUpdate", nil)
		self.goal = within(y)
		moving(true)
		P.Move(self, "at", self.goal, instant and 0 or .3, put, rest)
	end
	s:SetScript("OnMouseWheel", function(self, d) self:ScrollTo((self.goal or self.at) - d * 70) end)
	s:RegisterForDrag("LeftButton")
	-- a drag holds the page to the pointer, more loosely past its ends. Let go, and it glides on and comes to rest.
	local speed, last = 0, 0
	s:SetScript("OnDragStart", function(self)
		P.Settle(self, "at")
		local _, y0 = GetCursorPosition()
		local from = self.at
		speed, last = 0, from
		moving(true)
		self:SetScript("OnUpdate", function(_, dt)
			local _, y = GetCursorPosition()
			local want = from + (y - y0) / self:GetEffectiveScale()
			local held = within(want)
			if dt > 0 then speed = P.Lerp(speed, (want - last) / dt, .35) end
			last = want
			put(held + (want - held) * .35)
		end)
	end)
	s:SetScript("OnDragStop", function(self)
		if P.db.reduceMotion then put(within(self.at)) return rest() end
		self:SetScript("OnUpdate", function(_, dt)
			dt = math.min(dt, .05)
			local y = self.at + speed * dt
			local past = y - within(y)
			if past ~= 0 then -- beyond an end: slow down hard and be drawn back
				speed = speed * math.exp(-22 * dt)
				y = y - past * (1 - math.exp(-11 * dt))
			else
				speed = speed * math.exp(-3.6 * dt)
			end
			put(y)
			if math.abs(speed) < 12 and math.abs(y - within(y)) < .4 then put(within(y)) rest() end
		end)
	end)
	s:SetScript("OnHide", function(self)
		P.Settle(self, "at")
		if self:GetScript("OnUpdate") then put(within(self.at)) rest() end
	end)
	function s:Layout()
		local y = 0
		for _, it in ipairs(self.items) do
			local w = it.w
			if w:IsShown() then
				y = y + (y == 0 and math.min(it.gap, 10) or it.gap) -- every page begins at the same height
				w:ClearAllPoints()
				w:SetPoint("TOPLEFT", body, "TOPLEFT", it.left, -y)
				y = y + (w.GetStringHeight and w:GetStringHeight() or w:GetHeight())
			end
		end
		self.total = y + 20
		body:SetHeight(math.max(1, self.total))
		if not self:GetScript("OnUpdate") then put(within(self.at)) end
	end
	function s:Add(widget, gap, left)
		self.items[#self.items + 1] = { w = widget, gap = gap or 12, left = left or 16 }
		self:Layout()
		return widget
	end
	-- a small heading over what follows
	function s:Heading(text) return self:Add(P.Text(body, text, { size = 13, weight = "medium", color = "sub" }), 20, 20) end
	function s:Paragraph(text) return self:Add(P.Text(body, text, { size = 13, color = "sub", width = UI.Wide(body) - 8, lines = 12 }), 8, 20) end
	-- the small print at the end of a page
	function s:Note(text) return self:Add(P.Text(body, text, { size = 11, color = "faint", width = UI.Wide(body) - 8, justify = "CENTER", lines = 6 }), 18, 20) end
	return s
end

---------------------------------------------------------------------------
-- Pictures and colors that mean something
---------------------------------------------------------------------------
-- UI.GameIcon("Name", "Another", ...) -> the file of the first of these icons that this game has; the last one is taken as it is
function UI.GameIcon(...)
	local there, n = rawget(_G, "GetFileIDFromPath"), select("#", ...)
	for i = 1, n do
		local file = "Interface\\Icons\\" .. (select(i, ...))
		if i == n then return file end
		local ok, id = pcall(there or error, file)
		if ok and id then return file end
	end
end
-- the classes, by their English names: their color, and a picture
local CLASS = {
	Warrior = { .78, .61, .43, "ClassIcon_Warrior", "Ability_Warrior_SavageBlow" }, Paladin = { .96, .55, .73, "ClassIcon_Paladin", "Spell_Holy_DevotionAura" },
	Hunter = { .67, .83, .45, "ClassIcon_Hunter", "Ability_Marksmanship" }, Rogue = { 1, .96, .41, "ClassIcon_Rogue", "Ability_BackStab" },
	Priest = { 1, 1, 1, "ClassIcon_Priest", "Spell_Holy_WordFortitude" }, Shaman = { .15, .5, 1, "ClassIcon_Shaman", "Spell_Nature_Lightning" },
	Mage = { .25, .78, .92, "ClassIcon_Mage", "Spell_Holy_MagicalSentry" }, Warlock = { .55, .55, .95, "ClassIcon_Warlock", "Spell_Shadow_DeathCoil" },
	Druid = { 1, .49, .04, "ClassIcon_Druid", "Ability_Racial_BearForm" },
}
function UI.ClassColor(name) -- darker where the page is light. What is no class: "text"
	local c = CLASS[name]
	if not c then return "text" end
	local k = P.Rgba("bg") > .5 and .42 or 1
	return { c[1] * k, c[2] * k, c[3] * k }
end
function UI.ClassIcon(name) local c = CLASS[name] return c and UI.GameIcon(c[4], c[5]) end
local function face(t, file) -- without the border the game's icons have
	t:SetTexture(file)
	t:SetTexCoord(.07, .93, .07, .93)
end
-- one of the game's icons with round corners and a glass edge: UI.Icon with its file. icon:SetFile(file) shows another
function UI.Picture(parent, size, file)
	local t = UI.Icon(parent, size)
	t.SetFile = face
	if file then face(t, file) end
	return t
end
-- a glyph on a small tile, as in the rows of a group. Instead of a glyph: an app, for its own mark. Either takes its color from the wallpaper.
function UI.Tile(parent, size, glyph, colour)
	local tile = CreateFrame("Frame", nil, parent)
	tile:SetSize(size, size)
	P.Round(tile, size * .3, P.IsGlass() and "raised" or colour or "accent")
	tile.glyph = P.Glyph(tile, glyph, math.floor(size * .6), P.IsGlass() and "accent" or "white")
	tile.glyph:SetPoint("CENTER")
	if type(glyph) == "table" and glyph.mark then
		local s = math.floor(size * .68)
		tile.glyph:SetTexture(P.MarkFile(glyph, s))
		tile.glyph:SetTexCoord(0, 1, 0, 1)
		tile.glyph:SetSize(s, s)
	end
	function tile:SetGlyph(name) P.SetGlyph(self.glyph, name) end
	return tile
end

-- UI.Warning(parent, width, { title, text, button, onClick }): the one thing a page has to say before anything else. Amber on every wallpaper, so nobody
-- takes it for one more card. It is as high as its words.
function UI.Warning(parent, width, o)
	local f = CreateFrame("Frame", nil, parent)
	local DARK, AMBER = { .13, .08, .01 }, { .97, .7, .2 }
	f:SetWidth(width)
	local bg = P.Round(f, 20, AMBER)
	if P.IsGlass() then P.Rim(bg, f, "card", 20) P.Shade(f, "card", 20) end
	local sign = P.Circle(f, 34, DARK, "ARTWORK")
	sign:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
	P.Glyph(f, "exclaim", 22, AMBER):SetPoint("CENTER", sign, "CENTER", 0, 0)
	P.Text(f, "ATTENTION", { size = 12, weight = "bold", color = DARK }):SetPoint("TOPLEFT", f, "TOPLEFT", 62, -15)
	f.title = P.Text(f, o.title, { size = 18, weight = "bold", color = DARK, width = width - 78, lines = 2 })
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -31)
	local y = math.max(62, 31 + f.title:GetStringHeight() + 10)
	f.text = P.Text(f, o.text, { size = 14, color = DARK, width = width - 32, lines = 8 })
	f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -y)
	y = y + f.text:GetStringHeight() + 16
	if o.button then
		local b = CreateFrame("Button", nil, f)
		b:SetSize(width - 32, 44)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -y + 2)
		P.Round(b, 22, DARK)
		b.label = P.Text(b, o.button, { size = 15, weight = "medium", color = { 1, .93, .8 }, justify = "CENTER" })
		b.label:SetPoint("CENTER")
		press(b, o.onClick)
		f.button = b
		y = y + 58
	end
	f:SetHeight(y)
	return f
end

-- Glass for what lies on the game's own screen, not on the phone: it is dark, and the world shows through. kind: "card", or "small" for a low one
function UI.Over(frame, radius, alpha, kind)
	kind = kind or "card"
	P.Shade(frame, kind, radius)
	local p = P.Nine(frame, "round", .375, radius, "BACKGROUND", 1)
	p:SetColor({ .035, .06, .075 }, alpha or .58)
	return P.Rim(p, frame, kind, radius)
end
-- the edge of a round piece of glass, like the one around a portrait
function UI.GlassRing(parent, size)
	local t = P.Exact(P.Tex(parent, "glass\\round", "OVERLAY", 2))
	t:SetSize(size, size)
	return t
end

-- another picture for one made with UI.Glyph
function UI.SetGlyph(glyph, name) P.SetGlyph(glyph, name) end
-- Writes every text anew. The game loads a font when it is first needed, and what was written before that can stay empty. For what an app shows
-- outside the phone right at login: call it a second or two later. UI.Rewrite(text) for one
function UI.Rewrite(one) P.Rewrite(one) end

-- UI.Steps(parent, width, { "Asked", "Invited", ... }): how far something is. :Set(k) the step it is at; :Set(k, true) that one is done too
function UI.Steps(parent, width, names)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(width, 34)
	local dots, each = {}, width / #names
	for i, name in ipairs(names) do
		local d = CreateFrame("Frame", nil, f)
		d:SetSize(16, 16)
		d:SetPoint("CENTER", f, "TOPLEFT", (i - .5) * each, -8)
		if i > 1 then
			d.line = P.Fill(f, "faint", nil, "BORDER")
			d.line:SetHeight(2)
			d.line:SetPoint("LEFT", dots[i - 1], "RIGHT", 4, 0)
			d.line:SetPoint("RIGHT", d, "LEFT", -4, 0)
		end
		d.off, d.on = P.Circle(d, 8, "faint"), P.Circle(d, 16, "up")
		d.off:SetPoint("CENTER") d.on:SetPoint("CENTER")
		d.now = P.Circle(d, 6, "bg", "OVERLAY")
		d.now:SetPoint("CENTER")
		d.check = P.Glyph(d, "check", 11, "bg")
		d.check:SetPoint("CENTER")
		d.word = P.Text(f, name, { size = 11, weight = "medium", color = "faint", justify = "CENTER", width = each })
		d.word:SetPoint("TOP", d, "BOTTOM", 0, -5)
		dots[i] = d
	end
	function f:Set(k, done)
		for i, d in ipairs(dots) do
			local reached, past = i <= k, i < k or done and i == k or false
			d.on:SetShown(reached) d.off:SetShown(not reached) d.check:SetShown(past) d.now:SetShown(reached and not past)
			P.Paint(d.word, "SetTextColor", i == k and "text" or reached and "sub" or "faint")
			if d.line then P.Paint(d.line, "SetVertexColor", reached and "up" or "faint", reached and 1 or .5) end
		end
	end
	f:Set(1)
	return f
end

-- UI.Meter(parent, width, most): so many of so many, as a row of small bars. :Set(n)
function UI.Meter(parent, width, most, high)
	local f, gap = CreateFrame("Frame", nil, parent), 4
	high = high or 8
	f:SetSize(width, high)
	for i = 1, most do
		local b = CreateFrame("Frame", nil, f)
		b:SetSize((width - gap * (most - 1)) / most, high)
		b:SetPoint("LEFT", f, "LEFT", (i - 1) * ((width - gap * (most - 1)) / most + gap), 0)
		P.Round(b, high / 2, "faint", .4)
		b.on = CreateFrame("Frame", nil, b)
		b.on:SetAllPoints(b)
		P.Round(b.on, high / 2, "up")
		f[i] = b
	end
	function f:Set(n) for i = 1, most do self[i].on:SetShown(i <= n) end end
	return f
end

-- UI.Empty(parent, width, icon): what a page says while it has nothing to show. icon: a game icon's file, or what AppIcon takes. :Say(title, text)
function UI.Empty(parent, width, icon)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(width, 170)
	if type(icon) == "table" then
		f.icon = P.AppIcon(f, 60)
		f.icon:SetApp(icon)
	else
		f.icon = UI.Picture(f, 56, icon)
	end
	f.icon:SetPoint("TOP", f, "TOP", 0, -20)
	f.title = P.Text(f, "", { size = 17, weight = "bold", justify = "CENTER", width = width - 24, lines = 2 })
	f.title:SetPoint("TOP", f, "TOP", 0, -94)
	f.text = P.Text(f, "", { size = 13, color = "sub", justify = "CENTER", width = width - 48, lines = 6 })
	f.text:SetPoint("TOP", f.title, "BOTTOM", 0, -6)
	function f:Say(title, text)
		self.title:SetText(title)
		self.text:SetText(text or "")
		self:SetHeight(94 + self.title:GetStringHeight() + 6 + (text and self.text:GetStringHeight() or 0) + 12)
	end
	return f
end

-- UI.Lines(parent, width, most): a log that is easy to read, with the time in front. :Fill({ { "17:26", text }, ... })
function UI.Lines(parent, width, most)
	local f, rows = CreateFrame("Frame", nil, parent), {}
	f:SetSize(width, 1)
	P.Round(f, P.IsGlass() and 20 or 14, "surface")
	function f:Fill(list)
		local y = 14
		for i = 1, math.max(math.min(#list, most), #rows) do
			local r, l = rows[i], i <= most and list[i] or nil
			if not r then
				r = { P.Text(f, "", { size = 11, color = "faint", width = 40 }), P.Text(f, "", { size = 12, width = width - 72, lines = 8 }) }
				rows[i] = r
			end
			r[1]:SetShown(l ~= nil) r[2]:SetShown(l ~= nil)
			if l then
				r[1]:SetText(l[1]) r[2]:SetText(l[2])
				r[1]:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -y)
				r[2]:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -y)
				y = y + r[2]:GetStringHeight() + 8
			end
		end
		f:SetHeight(y + 6)
		f:SetShown(#list > 0)
	end
	return f
end

-- UI.Group(parent, width): a card of rows. group:Row({ glyph, glyphColor, icon, picture, title, sub, value, strong, big, toggle = { get, set }, chevron, onClick })
-- picture: the file of one of the game's icons. strong: the value is what counts in this list, like a price. big: a taller row, for the few things a page is about.
-- Rows come back as frames with :Set({ title, sub, value, picture }); hide one and call group:Layout().
function UI.Group(parent, width)
	local g = CreateFrame("Frame", nil, parent)
	g:SetSize(width or UI.Wide(parent), 1)
	g.bg, g.rows = P.Round(g, P.IsGlass() and 20 or 14, "surface"), {}
	function g:Layout()
		local y, last = 0
		for _, r in ipairs(self.rows) do
			if r:IsShown() then
				r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
				r.line:SetShown(last ~= nil)
				y, last = y + r:GetHeight(), r
			end
		end
		self:SetHeight(math.max(1, y))
		self.bg:SetShown(y > 0)
	end
	function g:Row(o)
		local r = CreateFrame(o.onClick and "Button" or "Frame", nil, self)
		local w = self:GetWidth()
		r:SetSize(w, P.IsGlass() and (o.height and o.height + 4 or o.big and 80 or o.picture and 64 or o.sub and 62 or 54) or o.height or (o.big and 76 or o.picture and 62 or o.sub and 58 or 50))
		r.line = P.Fill(r, "line", nil, "BORDER")
		P.Hair(r.line)
		local x = 16
		if o.icon then
			r.icon = P.AppIcon(r, o.big and 50 or 34)
			r.icon:SetApp(o.icon)
			r.icon:SetPoint("LEFT", r, "LEFT", o.big and 14 or 12, 0)
			x = o.big and 78 or 58
		elseif o.picture then
			r.picture = UI.Picture(r, 38, o.picture)
			r.picture:SetPoint("LEFT", r, "LEFT", 13, 0)
			x = 63
		elseif o.glyph then
			r.tile = UI.Tile(r, 30, o.glyph, o.glyphColor)
			r.tile:SetPoint("LEFT", r, "LEFT", 12, 0)
			x = 54
		end
		r.line:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
		r.line:SetPoint("TOPRIGHT", r, "TOPRIGHT", P.IsGlass() and -14 or 0, 0)
		local right = 14
		if o.chevron then
			P.Glyph(r, "chevron", 14, "faint"):SetPoint("RIGHT", r, "RIGHT", -12, 0)
			right = 32
		elseif o.toggle then
			r.toggle = UI.Toggle(r, o.toggle)
			r.toggle:SetPoint("RIGHT", r, "RIGHT", -12, 0)
			right = 68
		end
		local hasValue = o.value ~= nil
		r.title = P.Text(r, o.title, { size = o.big and 17 or 15, weight = o.big and "medium" or nil, color = o.color, width = w - x - right - (hasValue and 100 or 0) })
		if hasValue then
			r.value = P.Text(r, o.value, { size = o.strong and 15 or 14, weight = o.strong and "medium" or nil, color = o.strong and "text" or "sub", justify = "RIGHT", width = 96 })
			r.value:SetPoint("RIGHT", r, "RIGHT", -right, 0)
		end
		if o.sub then
			r.title:SetPoint("LEFT", r, "LEFT", x, o.big and 11 or 10)
			r.sub = P.Text(r, o.sub, { size = o.big and 13 or 12, color = "sub", width = w - x - right })
			r.sub:SetPoint("LEFT", r, "LEFT", x, o.big and -12 or -10)
		else
			r.title:SetPoint("LEFT", r, "LEFT", x, 0)
		end
		function r:Set(n)
			if n.picture and self.picture then self.picture:SetFile(n.picture) end
			for k, v in pairs(n) do if self[k] and self[k].SetText then self[k]:SetText(v) end end
			if self.toggle then self.toggle:Refresh() end
		end
		if o.onClick then press(r, o.onClick) end
		self.rows[#self.rows + 1] = r
		self:Layout()
		return r
	end
	return g
end

-- An app's mark for a place of this size: "mark", or the "_s" and "_xs" beside it (64 and 32 dots) that an app of the phone's kind may have
function P.MarkFile(app, size)
	local dots = size * P.Dots()
	return app.mark .. (app.marks and (dots < 30 and "_xs" or dots < 60 and "_s") or "")
end
-- An app's icon with round corners, whatever picture the developer gives (128 x 128 looks best)
-- With the Glass look its mark lies on clear glass, as on the home screen (which passes own and does that itself).
function P.AppIcon(parent, size, kind, name, own)
	local f = CreateFrame(kind or "Frame", name, parent)
	f:SetSize(size, size)
	if P.IsGlass() and not own then
		f.under, f.edge, f.mark = P.Tex(f, "glass\\tile_mask", "BACKGROUND"), P.Tex(f, "glass\\tile", "ARTWORK", 2), f:CreateTexture(nil, "ARTWORK", nil, 1)
		P.Paint(f.under, "SetVertexColor", "raised")
		f.under:SetAllPoints(f)
		f.edge:SetAllPoints(f)
		f.mark:SetPoint("CENTER")
		P.Paint(f.mark, "SetVertexColor", "ink")
	end
	function f:Fit(s)
		self:SetSize(s, s)
		if self.mark and not own then self.mark:SetSize(s * .62, s * .62) end
	end
	f:Fit(size)
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.tex:SetAllPoints(f)
	f.sinks = true
	if f.CreateMaskTexture then
		f.mask = f:CreateMaskTexture()
		f.mask:SetTexture(P.MEDIA .. "squircle", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		f.mask:SetAllPoints(f.tex)
		f.tex:AddMaskTexture(f.mask)
	end
	function f:SetApp(app)
		if self.under then
			for _, t in ipairs({ self.under, self.mark }) do t:SetShown(app.mark ~= nil) end -- (the edge is there for a picture too)
			self.tex:SetShown(app.mark == nil)
			if app.mark then return self.mark:SetTexture(P.MarkFile(app, self:GetWidth() * .62)) end
		end
		self.tex:SetTexture(app.icon)
		-- the game's own icons have a baked border: cut it off
		if type(app.icon) == "number" or tostring(app.icon):lower():find("^interface\\icons\\") then self.tex:SetTexCoord(.08, .92, .08, .92) else self.tex:SetTexCoord(0, 1, 0, 1) end
	end
	return f
end
