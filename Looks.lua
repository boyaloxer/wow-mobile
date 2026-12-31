-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Looks: pictures behind the screen, frames made by others, and where the frame's two buttons are.
-- Any addon can add pictures and frames (DEVELOPERS.md); the Custom Art app does it with the player's own.
local _, P = ...
local API, Phone = P.API, P.Phone
local ph = Phone.parts

---------------------------------------------------------------------------
-- Wallpapers. file: the whole path. w, h: the shape it is meant to have, whatever the file's own.
---------------------------------------------------------------------------
P.walls, P.wallOrder = {}, {}
local function addWall(id, name, file, w, h, own, glass, page)
	if not P.walls[id] then P.wallOrder[#P.wallOrder + 1] = id end
	P.walls[id] = { id = id, name = name, file = file, w = w, h = h, own = own, glass = glass, page = page }
end
for _, id in ipairs(P.WALLPAPERS) do addWall(id, (id:gsub("^%l", string.upper)), P.MEDIA .. "wall\\" .. id, 360, 760, nil, P.MEDIA .. "glass\\" .. id, P.MEDIA .. "glass\\page_" .. id) end

-- how the player wants a picture: x, y (0 to 1, which part stays when it is cut), zoom (from 1), dim (0 to .8)
local function fit(id)
	local f = P.db and P.db.fit[id] or {}
	return { x = f.x or .5, y = f.y or P.walls[id] and P.walls[id].y or (P.walls[id] and not P.walls[id].own and .6) or .5, zoom = f.zoom or 1, dim = f.dim or 0 }
end
-- the picture fills a w by h room; what doesn't fit is cut, never squeezed
function P.PaintWall(tex, id, w, h)
	local p = P.walls[id] or P.walls.dusk
	local f = fit(p.id)
	tex:SetTexture(p.file)
	local pic, room = p.w / p.h, w / h
	local across, down = math.min(1, room / pic) / f.zoom, math.min(1, pic / room) / f.zoom
	local left, top = (1 - across) * f.x, (1 - down) * f.y
	tex:SetTexCoord(left, left + across, top, top + down)
	tex:SetVertexColor(1 - f.dim, 1 - f.dim, 1 - f.dim)
	return left, across, top, down, f.dim
end
function P.LockWall() return P.walls[P.db.lockWall] and P.db.lockWall or P.db.wallpaper end
function P.PaintWalls()
	if not ph.wall then return end
	P.PaintGlass(P.PaintWall(ph.wall, P.db.wallpaper, P.W, P.H))
	if P.IsGlass() then P.Repaint() end
	P.PaintHome()
	if ph.lock then P.PaintWall(ph.lock.wall, P.LockWall(), P.W, P.H) end
end

local function need(o, what, ...)
	if type(o) ~= "table" then error("WoWMobile:" .. what .. " needs a table", 3) end
	if type(o.id) ~= "string" or not o.id:match("^[%w_%-]+$") or #o.id > 40 then error(what .. ": id must be 1 to 40 letters, digits, _ or -", 3) end
	if type(o.file) ~= "string" then error(what .. ": file is missing", 3) end
	for _, k in ipairs({ ... }) do if type(o[k]) ~= "number" or o[k] <= 0 then error(what .. ": " .. k .. " must be a number above 0", 3) end end
end
-- glass, page: two softer copies of the picture, and look: the colours that go with it (all from the Charging Dock, or tools/make_glass.py).
-- Any part of it that is wrong counts as none: then the picture gets plain dark glass.
local function colours(l)
	if type(l) ~= "table" or type(l.shade) ~= "number" then return nil end
	local o = { shade = math.max(0, math.min(1, l.shade)) }
	for _, k in ipairs({ "ink", "head", "acc", "on", "hi", "mark", "cover", "back" }) do
		local c = l[k]
		if type(c) ~= "table" then return nil end
		o[k] = {}
		for i = 1, 3 do
			if type(c[i]) ~= "number" or not (c[i] >= 0 and c[i] <= 1) then return nil end
			o[k][i] = c[i]
		end
	end
	return o
end
-- WoWMobile:RegisterWallpaper({ id, name, file, width, height, glass, page, look, y })  y: which part stays when it is cut, 0 the top, 1 the bottom
function API:RegisterWallpaper(o)
	need(o, "RegisterWallpaper", "width", "height")
	if P.walls[o.id] and not P.walls[o.id].own then error("RegisterWallpaper: '" .. o.id .. "' is one of the phone's own", 2) end
	local look = type(o.glass) == "string" and type(o.page) == "string" and colours(o.look) or nil
	addWall(o.id, tostring(o.name or o.id), o.file, o.width, o.height, true, look and o.glass, look and o.page)
	P.walls[o.id].y = tonumber(o.y) and math.max(0, math.min(1, o.y)) or nil
	P.WALL_LOOKS[o.id] = look
	if P.db and (P.db.wallpaper == o.id or P.db.lockWall == o.id) then P.PaintWalls() end
end

---------------------------------------------------------------------------
-- Frames. A picture with a hole for the screen; it lies over the screen, so its hole may have any shape.
-- WoWMobile:RegisterModel({ id, name, file, width, height, screen = { left, top, right, bottom }, corner, mask, button })
-- All in the picture's pixels, from its top left. corner: how round the hole's corners are. mask: a picture of the hole's shape,
-- a little larger than the hole, stretched over the screen. button: { x, y, how wide } of a home button painted on it: there it works.
---------------------------------------------------------------------------
function API:RegisterModel(o)
	need(o, "RegisterModel", "width", "height")
	local s = o.screen
	if type(s) ~= "table" or not (tonumber(s[1]) and tonumber(s[2]) and tonumber(s[3]) and tonumber(s[4])) or s[3] - s[1] < 8 or s[4] - s[2] < 8 then
		error("RegisterModel: screen must be { left, top, right, bottom }", 2)
	end
	if P.MODELS[o.id] and not P.MODELS[o.id].own then error("RegisterModel: '" .. o.id .. "' is one of the phone's own", 2) end
	-- the screen takes the shape of the hole: a phone's width when it is slim, a tablet's height when it isn't
	local shape = (s[3] - s[1]) / (s[4] - s[2])
	local w, h = 360, 360 / shape
	if shape > .6 then h = shape > 1 and 640 or 760 w = h * shape end
	w, h = math.floor(w + .5), math.floor(h + .5)
	local kx, ky = w / (s[3] - s[1]), h / (s[4] - s[2])
	if not P.MODELS[o.id] then P.ownModels[#P.ownModels + 1] = o.id end
	local at = type(o.button) == "table" and tonumber(o.button[1]) and tonumber(o.button[2]) and tonumber(o.button[3]) and o.button
	P.MODELS[o.id] = { name = tostring(o.name or o.id), own = true, painted = at and { at[1] / o.width, at[2] / o.height, at[3] * kx / 58 } or nil, file = o.file, mask = o.mask, w = w, h = h, tablet = w >= 500, ratio = o.width / o.height,
		inset = { s[1] * kx, s[2] * ky, (o.width - s[3]) * kx, (o.height - s[4]) * ky }, corner = math.min(w / 2, h / 2, math.max(4, (tonumber(o.corner) or 0) * kx)) }
	if P.db and P.db.model == o.id then P.After(0, function() Phone.Rebuild() if ph.shell then Phone.ApplyModel() end end) end
end
P.ownModels = {}

---------------------------------------------------------------------------
-- The two buttons on the frame. look: "drawn", "clear" (there to click, not to see: for a button that is part of the art) or "off".
-- x, y: the middle, from 0 to 1 across and down the whole frame; nil where the model has it.
---------------------------------------------------------------------------
local function modelId() return P.MODELS[P.db.model] and P.db.model or "halo" end
local function buttonsOf()
	local id = modelId()
	local m, own = P.MODELS[id], P.db.buttons[id] or {}
	local side, home = own.side or {}, own.home or {}
	-- on somebody's frame they start in the middle of the frame's right side and of what is under the screen
	local i, w, h = m.inset, P.W + m.inset[1] + m.inset[3], P.H + m.inset[2] + m.inset[4]
	local right, middle, under = 1 - i[3] / 2 / w, (i[1] + P.W / 2) / w, 1 - i[4] / 2 / h
	return { side = { look = side.look or (m.own and "off" or "drawn"), x = side.x or (m.own and right or nil), y = side.y or (m.own and .35 or nil), size = side.size or 1 },
		home = { look = home.look or (m.button and "drawn" or m.painted and "clear" or "off"), x = home.x or (m.painted and m.painted[1]) or (not m.button and middle or nil), y = home.y or (m.painted and m.painted[2]) or (not m.button and under or nil), size = home.size or (m.painted and m.painted[3]) or 1 } }
end
P.ButtonsOf = buttonsOf
function P.PlaceButtons()
	local shell, m, b = ph.shell, P.MODELS[modelId()], buttonsOf()
	if not shell then return end
	local w, h = P.W + m.inset[1] + m.inset[3], P.H + m.inset[2] + m.inset[4]
	local side, home = ph.side, ph.button
	side:SetShown(b.side.look ~= "off")
	side:ClearAllPoints()
	side.tex:SetAlpha(b.side.look == "clear" and 0 or 1)
	side.tex:SetTexture(P.MEDIA .. P.Fine(b.side.x and "sidekey" or "model\\key_side")) -- on the frame all of it is seen, at its edge only what stands out
	if b.side.x then
		side:SetFrameLevel(shell:GetFrameLevel() + 4)
		side:SetSize(9 * b.side.size, 84 * b.side.size)
		side:SetPoint("CENTER", shell, "TOPLEFT", b.side.x * w, -b.side.y * h)
	else
		side:SetFrameLevel(Phone.win:GetFrameLevel())
		side:SetSize(8, 84 * b.side.size)
		side:SetPoint("TOPRIGHT", shell, "TOPRIGHT", 3.4, -210)
	end
	home:SetShown(b.home.look ~= "off")
	ph.home:SetShown(b.home.look == "off") -- the bar on the screen, when the frame has no button
	home:ClearAllPoints()
	home:SetSize(58 * b.home.size, 58 * b.home.size)
	home.tex:SetAlpha(b.home.look == "clear" and 0 or 1)
	home.ring:SetAlpha(b.home.look == "clear" and 0 or 1)
	if b.home.x then home:SetPoint("CENTER", shell, "TOPLEFT", b.home.x * w, -b.home.y * h)
	else home:SetPoint("CENTER", shell, "BOTTOM", 0, m.inset[4] / 2) end
	if ph.handles then for _, k in ipairs({ "side", "home" }) do ph.handles[k]:SetShown(ph.handles.on and b[k].look ~= "off") end end
end

-- what is meant lights up in one colour for a moment: the frame, or a button on it. One that is lit already doesn't start from dark again
local LIT = .6
local function light(g)
	local lit = g:IsShown() and 1 or 0
	P.EndTween(g)
	g:Show()
	g:SetAlpha(LIT)
	g.n = (g.n or 0) + 1
	if P.db.reduceMotion then
		local n = g.n
		return P.After(1.8, function() if g.n == n then g:Hide() end end)
	end
	P.Tween(g, 2, function(t) g:SetAlpha(LIT * math.max(lit, P.Part(t, 0, .08)) * (1 - P.Part(t, .55, 1))) end, function() g:Hide() end, "linear")
end
local function dark(g)
	g.n = (g.n or 0) + 1
	P.EndTween(g)
	g:Hide()
end

-- Handles over the buttons, to drag them, as long as this app's page is open. They light up when the page opens, when something about them is changed,
-- and under the pointer.
local function handles()
	if ph.handles then return ph.handles end
	local set = {}
	for _, k in ipairs({ "side", "home" }) do
		local at = k == "side" and ph.side or ph.button
		local f = CreateFrame("Frame", nil, ph.shell)
		f:SetFrameLevel(ph.shell:GetFrameLevel() + 40)
		f:SetPoint("TOPLEFT", at, "TOPLEFT", -8, 8)
		f:SetPoint("BOTTOMRIGHT", at, "BOTTOMRIGHT", 8, -8)
		f:EnableMouse(true)
		local g = CreateFrame("Frame", nil, f)
		f.glow = g
		g:SetPoint("TOPLEFT", at, "TOPLEFT", 0, 0)
		g:SetPoint("BOTTOMRIGHT", at, "BOTTOMRIGHT", 0, 0)
		if k == "home" then
			local t = P.Tex(g, "circle", "ARTWORK")
			t:SetAllPoints(g)
			P.Paint(t, "SetVertexColor", "accent")
		else P.Round(g, 4, "accent") end
		g:Hide()
		P.Tip(f, k == "side" and "Side button" or "Home button", "Drag it to where you want it.")
		local dx, dy
		local function follow()
			if not IsMouseButtonDown("LeftButton") then
				f:SetScript("OnUpdate", nil)
				f.drag = nil
				if not f.over then light(g) end
				return
			end
			local x, y = GetCursorPosition()
			local s = ph.shell:GetEffectiveScale()
			API:SetButton(k, { x = math.max(0, math.min(1, (x / s - ph.shell:GetLeft() - dx) / ph.shell:GetWidth())), y = math.max(0, math.min(1, (ph.shell:GetTop() - y / s - dy) / ph.shell:GetHeight())) })
		end
		f:SetScript("OnMouseDown", function()
			local x, y = GetCursorPosition()
			local s, cx, cy = ph.shell:GetEffectiveScale(), at:GetCenter()
			dx, dy = x / s - cx, cy - y / s
			f.drag = true
			f:SetScript("OnUpdate", follow)
		end)
		f:HookScript("OnEnter", function()
			f.over = true
			dark(g)
			g:SetAlpha(LIT)
			g:Show()
		end)
		f:HookScript("OnLeave", function()
			f.over = nil
			if not f.drag then light(g) end
		end)
		f:SetScript("OnHide", function()
			f:SetScript("OnUpdate", nil)
			f.over, f.drag = nil, nil
			dark(g)
		end)
		set[k] = f
	end
	ph.handles = set
	return set
end
function API:ShowButtonHandles(on)
	if not ph.shell then return end
	local h = handles()
	h.on = on and Phone.current or nil
	P.PlaceButtons()
	if on then for _, k in ipairs({ "side", "home" }) do if h[k]:IsShown() then light(h[k].glow) end end end
end
-- WoWMobile:HighlightFrame(): the frame in use lights up for a moment, to say "this one". HighlightFrame(false) ends it early.
function API:HighlightFrame(on)
	if not ph.shell then return end
	local id = modelId()
	ph.glows = ph.glows or {}
	for _, o in pairs(ph.glows) do dark(o) end
	if on == false then return end
	local g = ph.glows[id]
	if not g then
		local m = P.MODELS[id]
		g = CreateFrame("Frame", nil, ph.shell)
		g:SetAllPoints(ph.shell)
		g:SetFrameLevel(ph.shell:GetFrameLevel() + 30)
		if m.own then -- one color, in the shape of the picture
			local t, mask = P.Fill(g, "accent", nil, "ARTWORK"), g.CreateMaskTexture and g:CreateMaskTexture()
			t:SetAllPoints(g)
			if mask then
				mask:SetTexture(m.file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
				mask:SetAllPoints(t)
				t:AddMaskTexture(mask)
			end
		else
			P.Nine(g, "model\\" .. id .. "_shape", m.px / 204.8, m.px, "ARTWORK"):SetColor("accent")
		end
		ph.glows[id] = g
	end
	light(g)
end
P.Watch("MOVED", function() -- the app that asked for them is gone
	local h = ph.handles
	if h and h.on and Phone.current ~= h.on then h.on = nil P.PlaceButtons() end
end)

---------------------------------------------------------------------------
-- Asking and choosing, for apps
---------------------------------------------------------------------------
function API:GetLook() return { model = modelId(), wallpaper = P.walls[P.db.wallpaper] and P.db.wallpaper or "dusk", lockWallpaper = P.walls[P.db.lockWall] and P.db.lockWall or nil, font = P.FontWorks(P.db.font) and P.db.font or "inter" } end
-- lockWallpaper = false: the same as the home screen
function API:SetLook(o)
	if o.wallpaper and P.walls[o.wallpaper] then P.Set("wallpaper", o.wallpaper) end
	if o.lockWallpaper == false then P.Set("lockWall", "") elseif o.lockWallpaper and P.walls[o.lockWallpaper] then P.Set("lockWall", o.lockWallpaper) end
	if o.font and P.fonts[o.font] then P.Set("font", o.font) end
	if o.model and P.MODELS[o.model] then P.Set("model", o.model) end
end
function API:GetWallpapers() local l = {} for i, id in ipairs(P.wallOrder) do local w = P.walls[id] l[i] = { id = id, name = w.name, own = w.own or false } end return l end
-- file and ratio (width / height): a picture to show
function API:GetModels()
	local l = {}
	for _, ids in ipairs({ P.MODEL_ORDER, P.ownModels }) do for _, id in ipairs(ids) do local m = P.MODELS[id] l[#l + 1] = { id = id, name = m.name, own = m.own or false, tablet = m.tablet or false, file = m.file or P.MEDIA .. "model\\" .. id .. "_small", ratio = m.ratio or m.tablet and 1 or .5 } end end
	return l
end
function API:PaintWallpaper(texture, id, width, height) P.PaintWall(texture, id, width, height) end
function API:GetPicture(id) return fit(id) end
function API:SetPicture(id, o)
	local f = P.db.fit[id] or {}
	P.db.fit[id] = f
	for k, r in pairs({ x = { 0, 1 }, y = { 0, 1 }, zoom = { 1, 4 }, dim = { 0, .8 } }) do if tonumber(o[k]) then f[k] = math.max(r[1], math.min(r[2], o[k])) end end
	P.PaintWalls()
end
function API:GetButtons() return buttonsOf() end
-- WoWMobile:SetButton("side" or "home", { look, x, y, size }), for the frame in use. nil instead of the table: as the model has it.
function API:SetButton(which, o)
	if which ~= "side" and which ~= "home" then error('SetButton("side" or "home", { look, x, y, size })', 2) end
	local id = modelId()
	local all = P.db.buttons[id] or {}
	P.db.buttons[id] = all
	if not o then all[which] = nil else
		local b = all[which] or {}
		all[which] = b
		if o.look == "drawn" or o.look == "clear" or o.look == "off" then b.look = o.look end
		b.x, b.y, b.size = tonumber(o.x) or b.x, tonumber(o.y) or b.y, tonumber(o.size) and math.max(.4, math.min(3, o.size)) or b.size
	end
	P.PlaceButtons()
	local h = ph.handles and ph.handles.on and ph.handles[which]
	if h and h:IsShown() and not h.drag and not h.over then light(h.glow) end
end

---------------------------------------------------------------------------
-- Fonts. WoWMobile:RegisterFont({ id, name, regular, medium, bold, cyrillic, fit })
-- regular, medium, bold: files; without the last two the first is used. cyrillic = false: it has no Russian letters.
-- fit = true: it is a font as it comes; the phone makes it small enough for its pages. Without it the font has Inter's measure already.
---------------------------------------------------------------------------
function API:RegisterFont(o)
	if type(o) ~= "table" or type(o.id) ~= "string" or type(o.regular) ~= "string" then error("RegisterFont({ id, name, regular, medium, bold })", 2) end
	if o.id == "inter" then error("RegisterFont: 'inter' is the phone's own", 2) end
	P.AddFont(o.id, tostring(o.name or o.id), { regular = o.regular, medium = o.medium, bold = o.bold }, { own = true, cyrillic = o.cyrillic, fit = o.fit })
end
function API:GetFonts() local l = {} for _, id in ipairs(P.fontOrder) do if P.FontWorks(id) then l[#l + 1] = { id = id, name = P.fonts[id].name, own = P.fonts[id].own or false } end end return l end
function API:PaintFont(text, id, size, weight) P.ShowFont(text, id, size or 14, weight) end
P.Watch("SETTING", function(key) if key == "wallpaper" or key == "lockWall" then P.PaintWalls() end end)
function API:HasLockScreen() return P.db.lock end
