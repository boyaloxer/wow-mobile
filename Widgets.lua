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
-- how wide a thing is that fills the page it is on, with the usual 16 at each side
function UI.Wide(parent) return P.PageWidth(P.OwnerOf(parent)) - 32 end
function UI.Color(name, alpha) return P.Rgba(name, alpha) end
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
-- a line around something: what is chosen
function UI.Ring(parent, radius, colour, alpha) return P.Outline(parent, radius or 14, colour or "accent", alpha) end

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
	if glass then
		b.bg = P.Piece(b, ({ accent = "lit", danger = "danger" })[look[1]] or "clear", math.min(h, 52))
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
	P.Round(fill, 3, "accent")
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
				y = y + it.gap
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
	return s
end

-- UI.Group(parent, width): a card of rows. group:Row({ glyph, glyphColor, icon, title, sub, value, toggle = { get, set }, chevron, onClick })
-- Rows come back as frames with :Set({ title, sub, value }); hide one and call group:Layout().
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
		r:SetSize(w, P.IsGlass() and (o.height and o.height + 4 or o.sub and 62 or 54) or o.height or (o.sub and 58 or 50))
		r.line = P.Fill(r, "line", nil, "BORDER")
		r.line:SetHeight(1)
		local x = 16
		if o.icon then
			r.icon = P.AppIcon(r, 34)
			r.icon:SetApp(o.icon)
			r.icon:SetPoint("LEFT", r, "LEFT", 12, 0)
			x = 58
		elseif o.glyph then
			local tile = CreateFrame("Frame", nil, r)
			tile:SetSize(30, 30)
			tile:SetPoint("LEFT", r, "LEFT", 12, 0)
			if P.IsGlass() then P.Round(tile, 9, "raised") else P.Round(tile, 9, o.glyphColor or "accent") end
			P.Glyph(tile, o.glyph, 18, P.IsGlass() and "accent" or "white"):SetPoint("CENTER")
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
		r.title = P.Text(r, o.title, { size = 15, color = o.color, width = w - x - right - (hasValue and 100 or 0) })
		if hasValue then
			r.value = P.Text(r, o.value, { size = 14, color = "sub", justify = "RIGHT", width = 96 })
			r.value:SetPoint("RIGHT", r, "RIGHT", -right, 0)
		end
		if o.sub then
			r.title:SetPoint("LEFT", r, "LEFT", x, 10)
			r.sub = P.Text(r, o.sub, { size = 12, color = "sub", width = w - x - right })
			r.sub:SetPoint("LEFT", r, "LEFT", x, -10)
		else
			r.title:SetPoint("LEFT", r, "LEFT", x, 0)
		end
		function r:Set(n)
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
		self.tex:SetTexture(app.icon or (P.MEDIA .. "app\\generic"))
		-- the game's own icons have a baked border: cut it off
		if type(app.icon) == "number" or tostring(app.icon):lower():find("^interface\\icons\\") then self.tex:SetTexCoord(.08, .92, .08, .92) else self.tex:SetTexCoord(0, 1, 0, 1) end
	end
	return f
end
