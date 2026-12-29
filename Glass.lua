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
function P.WallLook(id)
	id = id or P.db.wallpaper
	local look, fit = P.WALL_LOOKS[id], P.db.fit[id]
	if look and look.ink[1] < .5 and fit and (fit.dim or 0) > .3 then return PLAIN end -- a light picture the player made dark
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
-- a shadow whose corners are as round as what throws it
local function shadow(host, at, out, radius, alpha) P.Nine(host, "shadow", .45, out + radius * .9, "BACKGROUND", -8, out, at):SetColor("black", alpha) end
-- A control. kind: "clear", "lit" (the main colour), "danger", or "well" (a groove: what is typed or moved in). layer: BACKGROUND
local FILL = { clear = "clear", lit = "accent", danger = "danger", well = "well" }
function P.Piece(host, kind, height, layer, flat)
	local r = height / 2
	if (kind == "lit" or kind == "danger") and not flat then shadow(host, host, 6, r, .28) end -- (under a clear one it would show through)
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
function P.ForgetPanes() pages, panes = {}, {} end
function P.PagePicture(host, top, bottom, maskTo)
	local t = host:CreateTexture(nil, "BACKGROUND", nil, -6)
	t:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -(top or 0))
	t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", P.W, -(bottom or P.H))
	pages[#pages + 1] = { t, (top or 0) / P.H, (bottom or P.H) / P.H }
	if not top then P.WallMask(host, t, maskTo) end
	P.PaintPages()
	return t
end
-- which part of the picture is under a piece
local shown = {}
local function follow(p, all)
	local s = ph.screen
	local x0, y0, k0 = s and s:GetLeft(), s and s:GetTop(), s and s:GetEffectiveScale()
	if not x0 or not shown.across then return end
	local k = p.host:GetEffectiveScale() / k0
	local x, y = p.at:GetLeft(), p.at:GetTop()
	if not x or not (all or x * k - x0 ~= p.x or y * k - y0 ~= p.y or p.at:GetWidth() ~= p.w or p.at:GetHeight() ~= p.h) then return end
	p.x, p.y, p.w, p.h = x * k - x0, y * k - y0, p.at:GetWidth(), p.at:GetHeight()
	for _, t in ipairs(p) do
		local l, r, top, b = t:GetLeft(), t:GetRight(), t:GetTop(), t:GetBottom()
		if l then t:SetTexCoord(shown.left + (l * k - x0) / P.W * shown.across, shown.left + (r * k - x0) / P.W * shown.across,
			shown.top + (y0 - top * k) / P.H * shown.down, shown.top + (y0 - b * k) / P.H * shown.down) end
	end
end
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
	local t = host:CreateTexture(nil, "BACKGROUND", nil, 1)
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
	mid:SetPoint("TOPLEFT", host, "TOPLEFT", r, 0)
	mid:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -r, 0)
	left:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -r)
	left:SetPoint("BOTTOMRIGHT", host, "BOTTOMLEFT", r, r)
	right:SetPoint("TOPLEFT", host, "TOPRIGHT", -r, -r)
	right:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, r)
	for i, t in ipairs({ mid, left, right }) do pane[i] = t end
	for k, where in pairs({ tl = "TOPLEFT", tr = "TOPRIGHT", bl = "BOTTOMLEFT", br = "BOTTOMRIGHT" }) do
		local t = face(host, "corner_" .. k)
		t:SetSize(r, r)
		t:SetPoint(where, host, where, 0, 0)
		pane[#pane + 1] = t
	end
	shadow(host, host, 9, radius, .34)
	P.Nine(host, "glass\\" .. edge, .375, px, "BORDER")
	return watch(pane)
end
-- An app's tile, lying where its icon is
function P.GlassTile(host, at)
	local t = face(host, "tile_mask")
	t:SetAllPoints(at)
	shadow(host, at, 7, 16, .32)
	local edge = P.Tex(host, "glass\\tile", "ARTWORK", 3)
	edge:SetAllPoints(at)
	watch({ t, host = host, at = at })
end

-- a new wallpaper, or another part of it: file, the part that shows and how dark the player made it
function P.PaintGlass(left, across, top, down, dim)
	shown.left, shown.across, shown.top, shown.down = left, across, top, down
	local id = P.walls[P.db.wallpaper] and P.db.wallpaper or "dusk"
	local own, bright = P.WallLook(id).plain, 1 - dim
	shown.file, shown.v = own and P.walls[id].file or P.MEDIA .. "glass\\" .. id, bright * (own and .42 or 1)
	shown.page, shown.pageV = own and P.walls[id].file or P.MEDIA .. "glass\\page_" .. id, bright * (own and .3 or 1)
	for _, p in ipairs(panes) do picture(p) follow(p, true) end
	P.PaintPages()
end
function P.PaintPages()
	if not shown.page then return end
	for _, p in ipairs(pages) do
		p[1]:SetTexture(shown.page)
		p[1]:SetVertexColor(shown.pageV, shown.pageV, shown.pageV)
		p[1]:SetTexCoord(shown.left, shown.left + shown.across, shown.top + p[2] * shown.down, shown.top + p[3] * shown.down)
	end
end
