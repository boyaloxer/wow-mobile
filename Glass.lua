-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Glass: a look in which the whole phone is made of clear pieces. The game can't blur or bend what is behind something, so each
-- wallpaper comes with a second picture of itself, out of focus (tools/make_glass.py). A piece shows the part of that picture that
-- lies exactly under it, wherever it is moved, with light on its edges.
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts

function P.IsGlass() return P.db.style == "glass" end
-- The colours that go with a wallpaper. ink: words. head: words at the top of the bare picture. acc, on: the main colour, and words on it.
-- hi: the main colour as print. cover: what is laid under words. A picture nobody measured gets dark glass with white words.
local PLAIN = { ink = { 1, 1, 1 }, head = { 1, 1, 1 }, acc = { .9, .91, .94 }, on = { .09, .09, .11 }, hi = { .9, .92, .97 }, cover = { .04, .04, .06 }, back = { .11, .11, .13 }, shade = .3, plain = true }
local dark = {}
function P.Darkened(look) -- white words, and still its own main colour
	if not dark[look] then
		local d = {}
		for k, v in pairs(PLAIN) do d[k] = v end
		d.acc, d.on = look.acc, look.on
		dark[look] = d
	end
	return dark[look]
end
function P.WallLook(id)
	id = id or P.db.wallpaper
	local look, fit = P.WALL_LOOKS[id], P.db.fit[id]
	if look and look.ink[1] < .5 and fit and (fit.dim or 0) > .3 then return P.Darkened(look) end -- a light picture the player made dark
	return look or PLAIN
end

-- what is laid over the game itself, or over pictures, can't go by the wallpaper: white words, dark glass, and its main colour
local over = {}
function P.OverLook()
	local w = P.WallLook()
	over[w] = over[w] or { ink = PLAIN.ink, head = PLAIN.head, acc = w.acc, on = w.on, hi = w.ink[1] < .5 and PLAIN.hi or w.hi, cover = PLAIN.cover, back = PLAIN.back, shade = 0 }
	return over[w]
end
function P.LockLook() return P.WallLook(P.LockWall()) end

-- The light on the edge of a panel. kind -> how much of a corner its picture shows, for each unit of radius
local EDGE = { card = 23 / 20, panel = 24 / 20, box = 18 / 14, pill = 20 / 22, small = 13 / 14, well = 20 / 22, groove = 14 / 15 }
function P.Rim(panel, host, kind, radius, layer, anchor)
	panel.edge = EDGE[kind]
	panel.rim = P.Nine(host, "glass\\" .. kind, .375, radius * panel.edge, layer or "BACKGROUND", 5, 0, anchor)
	return panel
end
-- The soft shadow beside a piece of glass; none of it lies under the piece. kind -> how large its corners were drawn, and for which radius; it went 16 out
local SHADE = { card = { 36, 20 }, pill = { 36, 22 }, small = { 28, 14 }, dock = { 46, 30 } }
function P.Shade(host, kind, radius, anchor)
	local e = SHADE[kind]
	if e then return P.Nine(host, "glass\\shade_" .. kind, .375, radius * e[1] / e[2], "BACKGROUND", -8, 16 * radius / e[2], anchor) end
	-- "round" and "tile": one picture, for a square piece. radius: how large it is
	local t, o = P.Exact(P.Tex(host, "glass\\shade_" .. kind, "BACKGROUND", -8)), radius * (kind == "tile" and 16 / 58 or 16 / 40)
	t:SetPoint("TOPLEFT", anchor or host, "TOPLEFT", -o, o)
	t:SetPoint("BOTTOMRIGHT", anchor or host, "BOTTOMRIGHT", o, -o)
	return t
end
-- A control. kind: "clear", "lit" (the main colour), "danger", or "well" (a groove: what is typed or moved in). layer: BACKGROUND
local FILL = { clear = "clear", lit = "accent", danger = "danger", well = "well" }
function P.Piece(host, kind, height, layer, flat)
	local r = height / 2
	if kind ~= "well" and not flat then P.Shade(host, height < 36 and "small" or "pill", r) end
	local p = P.Nine(host, "round", .375, r, layer or "BACKGROUND", 1)
	p:SetColor(FILL[kind], (kind == "lit" or kind == "danger") and .9 or nil)
	return P.Rim(p, host, kind == "well" and (height < 38 and "groove" or "well") or height < 36 and "small" or "pill", r, layer)
end
-- brightens a button while the pointer is on it
function P.Glow(b, radius)
	local g = P.Round(b, radius, "ink", .1, "BORDER", 6)
	g:SetShown(false)
	b:HookScript("OnEnter", function() g:SetShown(true) end)
	b:HookScript("OnLeave", function() g:SetShown(false) end)
	b:HookScript("OnHide", function() g:SetShown(false) end)
end

-- Behind a page: the wallpaper, much softer. It fills host between top and bottom (from the screen's top; the whole screen when left out).
local pages, panes = {}, {}
local boxes = {} -- the same in windows of their own, which stay when the phone is built anew
function P.ForgetPanes() pages, panes = {}, {} end
function P.PagePicture(host, top, bottom)
	local t = host:CreateTexture(nil, "BACKGROUND", nil, -6)
	t:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(top or 0))
	t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", P.W, -(bottom or P.H))
	pages[#pages + 1] = { t, (top or 0) / P.H, (bottom or P.H) / P.H }
	if not top then P.WallMask(host, t) end
	P.PaintPages()
	return t
end
-- which part of the picture is under a piece
local shown = {}
local function follow(p, all)
	all = all or not p.x
	local s = ph.screen
	local x0, y0, k0 = s and s:GetLeft(), s and s:GetTop(), s and s:GetEffectiveScale()
	if not x0 or not shown.across then return end
	local k = p.host:GetEffectiveScale() / k0
	local x, y = p.at:GetLeft(), p.at:GetTop()
	if not x or not (all or math.abs(x * k - x0 - p.x) > .02 or math.abs(y * k - y0 - p.y) > .02 or p.at:GetWidth() ~= p.w or p.at:GetHeight() ~= p.h) then return end
	p.x, p.y, p.w, p.h = x * k - x0, y * k - y0, p.at:GetWidth(), p.at:GetHeight()
	for _, t in ipairs(p) do
		local l, r, top, b = t:GetLeft(), t:GetRight(), t:GetTop(), t:GetBottom()
		if l then t:SetTexCoord(shown.left + (l * k - x0) / P.W * shown.across, shown.left + (r * k - x0) / P.W * shown.across,
			shown.top + (y0 - top * k) / P.H * shown.down, shown.top + (y0 - b * k) / P.H * shown.down) end
	end
end
-- all at once: for what moves them, so that glass and frame are never a moment apart
function P.Follow() for _, p in ipairs(panes) do if p.host:IsVisible() then follow(p) end end end
local function picture(p)
	for _, t in ipairs(p) do t:SetTexture(p.page and shown.page or shown.file) local v = p.page and shown.pageV or shown.v t:SetVertexColor(v, v, v) end
end
-- keeps a piece in step as long as it is there to see
local function watch(p)
	panes[#panes + 1] = p
	local f = CreateFrame("Frame", nil, p.host)
	f:SetScript("OnUpdate", function() follow(p) end)
	f:SetScript("OnShow", function() follow(p, true) end)
	if shown.file then picture(p) follow(p, true) end
	return p
end
local function face(host, mask)
	local t = P.Exact(host:CreateTexture(nil, "BACKGROUND", nil, 1))
	if mask and host.CreateMaskTexture then
		local m = host:CreateMaskTexture()
		m:SetTexture(P.MEDIA .. "glass\\" .. mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
	end
	return t
end
-- A box of glass over all of host. edge: "card" or "dock", radius: its corners, px: how much of the edge's picture is a corner
-- page: it shows the softer picture that is behind pages: for what lies over one and has to hide it
function P.GlassBox(host, edge, radius, px, page)
	local r, pane = radius, { host = host, at = host, page = page }
	local mid, left, right = face(host), face(host), face(host)
	-- they lie over each other a little, or the background would shine through where they meet
	local o = r - 1
	mid:SetPoint("TOPLEFT", host, "TOPLEFT", o, 0)
	mid:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -o, 0)
	left:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -o)
	left:SetPoint("BOTTOMRIGHT", host, "BOTTOMLEFT", r, o)
	right:SetPoint("TOPLEFT", host, "TOPRIGHT", -r, -o)
	right:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, o)
	for i, t in ipairs({ mid, left, right }) do pane[i] = t end
	for k, where in pairs({ tl = "TOPLEFT", tr = "TOPRIGHT", bl = "BOTTOMLEFT", br = "BOTTOMRIGHT" }) do
		local t = face(host, "corner_" .. k)
		t:SetSize(r, r)
		t:SetPoint(where, host, where, 0, 0)
		pane[#pane + 1] = t
	end
	P.Shade(host, edge, radius)
	P.Nine(host, "glass\\" .. edge, .375, px, "BORDER")
	return watch(pane)
end
-- An app's tile, lying where its icon is
function P.GlassTile(host, at)
	local t = face(host, "tile_mask")
	t:SetAllPoints(at)
	P.Shade(host, "tile", 58, at)
	local edge = P.Exact(P.Tex(host, "glass\\tile", "ARTWORK", 3))
	edge:SetAllPoints(at)
	watch({ t, host = host, at = at })
end

-- A picture from the game, or any other square one, under glass: round corners, light on its edge and a shadow. The rest follows the picture
-- when that is shown or hidden.
function P.GlassPicture(host, t, size)
	local glass = P.IsGlass()
	if host.CreateMaskTexture then
		local m = host:CreateMaskTexture()
		m:SetTexture(P.MEDIA .. (glass and "glass\\tile_mask" or "squircle"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
	end
	if not glass then return t end
	local edge = P.Exact(P.Tex(host, size > 32 and "glass\\icon" or "glass\\chip", "OVERLAY", 1))
	edge:SetAllPoints(t)
	local shade = size > 32 and P.Shade(host, "tile", size, t)
	local show, hide = t.Show, t.Hide
	function t:SetShown(on)
		for _, r in ipairs({ edge, shade or nil }) do r:SetShown(on and true or false) end
		if on then show(self) else hide(self) end
	end
	function t:Show() self:SetShown(true) end
	function t:Hide() self:SetShown(false) end
	return t
end
-- Where a page ends above the tabs or the home strip, what scrolls there grows faint instead of being cut
function P.Fade(host, at)
	local t = P.PagePicture(host, at - 34, at)
	if not host.CreateMaskTexture then t:Hide() return t end
	local m = host:CreateMaskTexture()
	m:SetTexture(P.MEDIA .. "glass\\fade", "CLAMP", "CLAMP")
	m:SetAllPoints(t)
	t:AddMaskTexture(m)
	P.PagePicture(host, at - 3, at + 6) -- and goes on a little under the tabs: rounded to whole dots, a line of the page could show between the two
	return t
end

-- What an app opens in. It is there from the first moment and has the shape of the opening, so the picture, its round corners and the
-- light on its edge grow with it as one thing. ph.back: the picture. ph.edge: the light.
function P.BuildOpening()
	local f = CreateFrame("Frame", nil, Phone.host)
	f:SetAllPoints(Phone.host)
	f:SetFrameLevel(Phone.host:GetFrameLevel())
	f:SetAlpha(0) -- until an app opens, or it would lie over the home screen
	local t = P.Exact(f:CreateTexture(nil, "BACKGROUND", nil, -6))
	t:SetAllPoints(f)
	pages[#pages + 1] = { t, 0, 1 }
	if f.CreateMaskTexture then f.shape = f:CreateMaskTexture() t:AddMaskTexture(f.shape) end
	ph.back, ph.backing = t, f
	local edge = CreateFrame("Frame", nil, ph.screen)
	edge:SetFrameLevel(Phone.host:GetFrameLevel() + 90)
	edge:SetAllPoints(Phone.host)
	edge.rim = P.Nine(edge, "glass\\card", .375, 23, "OVERLAY")
	edge:Hide()
	ph.edge = edge
	P.PaintPages()
	P.ShapeOpening(1)
end
-- square corners are round while it is small, and move out of sight as it fills the screen
function P.ShapeOpening(k)
	local m = ph.backing and ph.backing.shape
	if not m then return end
	local shape, square = P.ScreenShape()
	local o = square and 90 * k * k or 0
	local file = square and P.MEDIA .. "model\\halo_mask" or shape
	if m.wmFile ~= file then m.wmFile = file m:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", ph.back, "TOPLEFT", -o, o * 2)
	m:SetPoint("BOTTOMRIGHT", ph.back, "BOTTOMRIGHT", o, -o * 2)
end
-- a new wallpaper, or another part of it: file, the part that shows and how dark the player made it
function P.PaintGlass(left, across, top, down, dim)
	shown.left, shown.across, shown.top, shown.down = left, across, top, down
	local id = P.walls[P.db.wallpaper] and P.db.wallpaper or "dusk"
	-- without softer copies of its own a picture is shown as it is, but darker
	local w, plain, bright = P.walls[id], P.WallLook(id).plain, 1 - dim
	shown.file, shown.v = w.glass or w.file, bright * (plain and .42 or 1)
	shown.page, shown.pageV = w.page or w.file, bright * (plain and .3 or 1)
	for _, p in ipairs(panes) do picture(p) follow(p, true) end
	P.PaintPages()
end
-- the soft wallpaper with round corners, for a window beside the phone. w, h: how large it is
function P.PageBox(host, radius, w, h)
	local r, b = radius, {}
	local function part(x0, y0, x1, y1, mask)
		local t = face(host, mask)
		t:SetPoint("TOPLEFT", host, "TOPLEFT", x0, -y0)
		t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", x1, -y1)
		b[#b + 1] = { t, x0 / w, x1 / w, y0 / h, y1 / h }
	end
	part(r - 1, 0, w - r + 1, h) part(0, r - 1, r, h - r + 1) part(w - r, r - 1, w, h - r + 1) -- (over each other a little, as above)
	part(0, 0, r, r, "corner_tl") part(w - r, 0, w, r, "corner_tr") part(0, h - r, r, h, "corner_bl") part(w - r, h - r, w, h, "corner_br")
	boxes[#boxes + 1] = b
	P.PaintPages()
end
function P.PaintPages()
	if not shown.page then return end
	for _, b in ipairs(boxes) do
		for _, p in ipairs(b) do
			p[1]:SetTexture(shown.page)
			p[1]:SetVertexColor(shown.pageV, shown.pageV, shown.pageV)
			p[1]:SetTexCoord(shown.left + p[2] * shown.across, shown.left + p[3] * shown.across, shown.top + (.15 + p[4] * .6) * shown.down, shown.top + (.15 + p[5] * .6) * shown.down)
		end
	end
	for _, p in ipairs(pages) do
		p[1]:SetTexture(shown.page)
		p[1]:SetVertexColor(shown.pageV, shown.pageV, shown.pageV)
		p[1]:SetTexCoord(shown.left, shown.left + shown.across, shown.top + p[2] * shown.down, shown.top + p[3] * shown.down)
	end
end
