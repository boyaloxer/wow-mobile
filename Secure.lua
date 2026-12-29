-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Secure: buttons that cast, target or run a macro. The game lets no addon show, move or hide such a button in combat, and one inside
-- the phone would freeze the whole phone in a fight. So the real button lies loose on UIParent, exactly over the app's own button,
-- and is put there only while that button is on screen, still, and out of combat.
--   local cast = app:SecureButton(myButton, { type = "spell", spell = "Ritual of Summoning" })
--   cast:SetAttributes({ ... })   cast:SetEnabled(false)   cast:OnClick(function() end)  (after the click)
-- myButton is what the player sees; in combat a click reaches it instead, so it can say why nothing happens.
local _, P = ...
local list, count = {}, 0

local function place(h)
	local b, a = h.button, h.anchor
	local ok = h.enabled and not P.moving and not P.Phone.busy and P.Phone.current == h.app and not P.Phone.Covered() and a:IsVisible()
	if ok then
		-- not where a scrolling page has cut it off
		local top, bottom, f = a:GetTop(), a:GetBottom(), a:GetParent()
		while f and top and bottom do
			if f.isScroll and (top > f:GetTop() + 1 or bottom < f:GetBottom() - 1) then ok = false break end
			f = f:GetParent()
		end
		ok = ok and top ~= nil and bottom ~= nil
	end
	if not ok then
		if b:IsShown() then b:Hide() end
		return
	end
	local k = a:GetEffectiveScale() / UIParent:GetEffectiveScale()
	b:ClearAllPoints()
	b:SetSize(a:GetWidth() * k, a:GetHeight() * k)
	b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", a:GetLeft() * k, a:GetBottom() * k)
	b:Show()
end
function P.SyncSecure()
	if P.InCombat() then return end
	for _, h in ipairs(list) do place(h) end
end
function P.HideSecure()
	if P.InCombat() then return end
	for _, h in ipairs(list) do h.button:Hide() end
end

local function apply(h)
	if P.InCombat() then h.dirty = true return end
	h.dirty = nil
	for k, v in pairs(h.attributes) do h.button:SetAttribute(k, v) end
end

function P.SecureButton(app, anchor, attributes)
	if type(anchor) ~= "table" or not anchor.GetEffectiveScale then error("SecureButton(anchor frame, attributes)", 3) end
	if P.InCombat() then return nil, "combat" end
	count = count + 1
	local b = CreateFrame("Button", "WoWMobileSecure" .. count, UIParent, "SecureActionButtonTemplate")
	b:SetFrameStrata("DIALOG")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:Hide()
	local h = { app = app, button = b, anchor = anchor, attributes = attributes or {}, enabled = true }
	function h:SetAttributes(t) for k, v in pairs(t) do self.attributes[k] = v end apply(self) end
	function h:SetEnabled(on) self.enabled = on and true or false P.SyncSecure() end
	function h:OnClick(fn) self.after = fn end
	b:HookScript("OnClick", function(_, _, down) if not down then P.Guard(app, "OnClick", h.after or function() end) end end)
	b:HookScript("OnMouseDown", function() anchor:SetAlpha(.6) end)
	b:HookScript("OnMouseUp", function() anchor:SetAlpha(1) end)
	list[#list + 1] = h
	apply(h)
	P.After(0, P.SyncSecure)
	return h
end
function P.SecureDrop(app)
	for i = #list, 1, -1 do
		local h = list[i]
		if h.app == app then
			h.enabled = false
			if not P.InCombat() then h.button:Hide() table.remove(list, i) end
		end
	end
end

P.Watch("MOVED", P.SyncSecure)
P.On("PLAYER_REGEN_DISABLED", P.HideSecure) -- comes just before the game locks these buttons
P.On("PLAYER_REGEN_ENABLED", function()
	for _, h in ipairs(list) do if h.dirty then apply(h) end end
	P.SyncSecure()
end)
