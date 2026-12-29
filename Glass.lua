-- Glass: a look in which the home screen is made of clear pieces. The game can't blur or bend what is behind something, so each
-- wallpaper comes with a second picture of itself, out of focus (tools/make_glass.py). A piece shows the part of that picture that
-- lies exactly under it, wherever it is moved, with light on its edges.
local _, P = ...
local Phone = P.Phone
local ph = Phone.parts

function P.IsGlass() return P.db.style == "glass" end
-- The colours that go with a wallpaper. ink: words. head: words at the top of the bare picture. acc, on: the main colour, and words on it.
-- hi: the main colour as print. cover: what is laid under words. A picture nobody measured gets dark glass with white words.
local PLAIN = { ink = { 1, 1, 1 }, head = { 1, 1, 1 }, acc = { .9, .91, .94 }, on = { .09, .09, .11 }, hi = { .9, .92, .97 }, cover = { .04, .04, .06 }, shade = .3, plain = true }
function P.WallLook(id)
	id = id or P.db.wallpaper
	local look, fit = P.WALL_LOOKS[id], P.db.fit[id]
	if look and look.ink[1] < .5 and fit and (fit.dim or 0) > .3 then return PLAIN end -- a light picture the player made dark
	return look or PLAIN
end

local panes = {}
function P.ForgetPanes() panes = {} end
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
-- a shadow whose corners are as round as what throws it
local function shadow(host, at, out, radius, alpha) P.Nine(host, "shadow", .45, out + radius * .9, "BACKGROUND", -8, out, at):SetColor("black", alpha) end
-- A box of glass over all of host. edge: "card" or "dock", radius: its corners, px: how much of the edge's picture is a corner
function P.GlassBox(host, edge, radius, px)
	local r, pane = radius, { host = host, at = host }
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
	panes[#panes + 1] = pane
	return pane
end
-- An app's tile, lying where its icon is
function P.GlassTile(host, at)
	local t = face(host, "tile_mask")
	t:SetAllPoints(at)
	shadow(host, at, 7, 16, .32)
	local edge = P.Tex(host, "glass\\tile", "ARTWORK", 3)
	edge:SetAllPoints(at)
	panes[#panes + 1] = { t, host = host, at = at }
end

-- which part of the picture is under each piece
local shown = {}
local function follow(self, all)
	local s = ph.screen
	local x0, y0, k0 = s:GetLeft(), s:GetTop(), s:GetEffectiveScale()
	if not x0 or not shown.across then return end
	for _, p in ipairs(panes) do
		if p.host:IsVisible() then
			local k = p.host:GetEffectiveScale() / k0
			local x, y = p.at:GetLeft(), p.at:GetTop()
			if x and (all or x * k - x0 ~= p.x or y * k - y0 ~= p.y or p.at:GetWidth() ~= p.w) then
				p.x, p.y, p.w = x * k - x0, y * k - y0, p.at:GetWidth()
				for _, t in ipairs(p) do
					local l, r, top, b = t:GetLeft(), t:GetRight(), t:GetTop(), t:GetBottom()
					if l then t:SetTexCoord(shown.left + (l * k - x0) / P.W * shown.across, shown.left + (r * k - x0) / P.W * shown.across,
						shown.top + (y0 - top * k) / P.H * shown.down, shown.top + (y0 - b * k) / P.H * shown.down) end
				end
			end
		end
	end
end
-- keeps the pieces in step while the home screen is there to see
function P.GlassWatch(h)
	local f = CreateFrame("Frame", nil, h)
	f:SetScript("OnUpdate", function(self) follow(self) end)
	f:SetScript("OnShow", function(self) follow(self, true) end)
	P.glassWatch = f
end
-- a new wallpaper, or another part of it: file, the part that shows and how dark the player made it
function P.PaintGlass(left, across, top, down, dim)
	shown.left, shown.across, shown.top, shown.down = left, across, top, down
	local id = P.walls[P.db.wallpaper] and P.db.wallpaper or "dusk"
	local own = P.WallLook(id).plain
	local file, v = own and P.walls[id].file or P.MEDIA .. "glass\\" .. id, (1 - dim) * (own and .42 or 1)
	for _, p in ipairs(panes) do
		for _, t in ipairs(p) do t:SetTexture(file) t:SetVertexColor(v, v, v) end
	end
	follow(nil, true)
end
