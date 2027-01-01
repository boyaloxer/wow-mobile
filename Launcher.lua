-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Launcher: the ways to open the phone outside it: /phone, a key, the minimap button and the addon menu by the minimap
local _, P = ...
BINDING_HEADER_WOWMOBILE = "WoW Mobile"
BINDING_NAME_WOWMOBILE_TOGGLE = "Take out or put away your phone"

function WoWMobile_Compartment() P.Phone.Toggle() end

SLASH_WOWMOBILE1, SLASH_WOWMOBILE2 = "/phone", "/wowmobile" -- (not /wm: that is the game's own world marker command)
SlashCmdList.WOWMOBILE = function(msg)
	if not P.db then return P.Print("Your phone is still starting. Try again in a moment.") end
	local cmd, rest = tostring(msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if cmd == "" then return P.Phone.Toggle() end
	if cmd == "reset" then
		P.db.x, P.db.y = nil, nil
		P.Set("size", 1)
		P.Phone.Show(true)
		P.Phone.ApplySize()
		return
	end
	if cmd == "errors" then
		for _, e in ipairs(P.errors) do P.Print((e.app or "phone") .. ", " .. e.where .. ": " .. e.text) end
		return P.Print(#P.errors .. " error(s) since you logged in.")
	end
	for _, app in ipairs(P.order) do
		if app.id:lower() == cmd or app.name:lower() == (cmd .. (rest ~= "" and " " .. rest or "")) then return P.Flip(app) end
	end
	P.Print("/phone opens your phone. /phone <app> opens an app, and again puts it away. /phone reset brings it back if you lost it. /phone errors lists errors.")
end

local b
local function place()
	local a = math.rad(P.db.minimapAngle)
	local r = Minimap:GetWidth() / 2 + 8
	b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
local function build()
	if b or not Minimap then return end
	b = CreateFrame("Button", "WoWMobileMinimapButton", Minimap) -- addons that gather minimap buttons go by the name
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
	b:SetSize(32, 32)
	b.icon = P.Tex(b, "minimap")
	b.icon:SetAllPoints(b)
	-- with the Glass look: a drop of dark glass in the wallpaper's colours, with our phone on it
	b.glass = P.Dressed(P.OverLook, function()
		local g = CreateFrame("Frame", nil, b)
		g:SetAllPoints(b)
		P.Shade(g, "round", 32)
		P.Circle(g, 32, "back", "BACKGROUND", 1, .92):SetPoint("CENTER")
		g.tint = P.Circle(g, 32, "accent", "BACKGROUND", 2, .45)
		g.tint:SetPoint("CENTER")
		P.Tex(g, "glass\\round", "BORDER"):SetAllPoints(g)
		g.logo = P.Tex(g, "logo" .. (22 * P.Dots() < 30 and "_xs" or "_s"), "ARTWORK") -- the drawing of our own icon
		g.logo:SetSize(22, 22)
		g.logo:SetPoint("CENTER")
		P.Paint(g.logo, "SetVertexColor", "ink")
		return g
	end)
	b.over = CreateFrame("Frame", nil, b)
	b.over:SetAllPoints(b)
	b.dot = P.Circle(b.over, 10, "danger", "OVERLAY")
	b.dot:SetPoint("CENTER", b, "TOPRIGHT", -4, -4)
	b.dot:Hide()
	P.Press(b, function() P.Phone.Toggle() end)
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local x, y = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local s = Minimap:GetEffectiveScale()
			P.db.minimapAngle = math.deg(math.atan2(cy / s - y, cx / s - x))
			place()
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	P.Tip(b, "WoW Mobile")
	place()
end
local function dress()
	local glass = P.IsGlass()
	b.glass:SetShown(glass)
	b.icon:SetShown(not glass)
	P.Paint(b.dot, "SetVertexColor", glass and P.OverLook().hi or "danger")
end
local function show() build() if b then b:SetShown(P.db.minimap) dress() end end
P.On("PLAYER_LOGIN", function()
	show()
	-- the first times: say it is here and how to open it
	P.db.logins = P.db.logins + 1
	if P.db.logins <= 3 then P.After(4, function() P.Print("is ready. Type |cffffd100/phone|r or click the phone icon at your minimap.") end) end
	if P.db.welcomed then return end
	-- the very first time the phone comes out by itself, once the player is in the world and not fighting
	local function welcome()
		if P.db.welcomed then return end
		if P.InCombat() then return P.After(5, welcome) end
		P.Phone.Show(true)
		if not P.Phone.IsShown() then return end
		P.db.welcomed = true
		P.After(.5, function()
			P.Phone.Alert({ title = "Welcome to your phone", text = "Click an app to open it.\n\nClick the bar at the bottom to go home, and again to put the phone away.\n\nDrag the top edge to move it. Type /phone or use the minimap icon to bring it back.", buttons = { { "Get started", primary = true } } })
		end)
	end
	P.After(4, welcome)
end)
P.Watch("SETTING", function(k) if k == "minimap" or b and (k == "style" or k == "wallpaper") then show() end end)
P.Watch("NOTES", function() if b then b.dot:SetShown(P.Unseen() > 0 and not P.Phone.IsShown()) end end)
P.Watch("PHONE", function(on) if on and b then b.dot:Hide() end end)
