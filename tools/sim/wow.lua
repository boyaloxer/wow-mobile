-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- A small stand-in for the WoW client: frames, anchors, scripts, timers, combat lockdown. measure(text, size, weight) comes from Python.
local measure = ...
SIM = { t = 1000, combat = false, errors = {}, sent = {}, printed = {}, timers = {}, all = {}, seq = 0, cursor = { 0, 0 }, sounds = 0, events = {} }
local function fail(e) SIM.errors[#SIM.errors + 1] = tostring(e) end
local R, F, T, S, M = {}, {}, {}, {}, {} -- region, frame, texture, fontstring, mask
local function inherit(c, p) for k, v in pairs(p) do if c[k] == nil then c[k] = v end end c.__index = c end
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
local PT = { TOPLEFT = { 0, 1 }, TOP = { .5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, .5 }, CENTER = { .5, .5 }, RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { .5, 0 }, BOTTOMRIGHT = { 1, 0 } }

local function guard(o, what) if o.secure and SIM.combat then fail("ADDON_ACTION_BLOCKED: " .. what .. " in combat") return true end end
local function num(v, what) if type(v) ~= "number" or v ~= v then error(what .. ": number expected, got " .. type(v), 3) end return v end
function R:GetObjectType() return self.kind end
function R:GetParent() return self.parent end
function R:SetSize(w, h) num(w, "SetSize") num(h, "SetSize") if guard(self, "SetSize") then return end self.w, self.h = w, h end
function R:SetWidth(w) self.w = num(w, "SetWidth") end
function R:SetHeight(h) self.h = num(h, "SetHeight") end
function R:ClearAllPoints() if guard(self, "ClearAllPoints") then return end self.points = {} end
function R:SetAllPoints(o) self.points = {} self:SetPoint("TOPLEFT", o or self.parent, "TOPLEFT", 0, 0) self:SetPoint("BOTTOMRIGHT", o or self.parent, "BOTTOMRIGHT", 0, 0) end
function R:SetPoint(p, a, b, c, d)
	if guard(self, "SetPoint") then return end
	if not PT[p] then error("SetPoint: bad point " .. tostring(p), 2) end
	local rel, rp, x, y
	if type(a) == "number" then rel, rp, x, y = self.parent, p, a, b
	elseif type(b) == "number" then rel, rp, x, y = a, p, b, c
	else rel, rp, x, y = a or self.parent, b or p, c or 0, d or 0 end
	num(x, "SetPoint x") num(y, "SetPoint y")
	if not PT[rp] then error("SetPoint: bad point " .. tostring(rp), 2) end
	local o = rel while o do if o == self then error("SetPoint: anchored to itself", 2) end o = o.points and o.points[1] and o.points[1].rel end
	for i, q in ipairs(self.points) do if q.p == p then self.points[i] = { p = p, rel = rel, rp = rp, x = x, y = y } return end end
	self.points[#self.points + 1] = { p = p, rel = rel, rp = rp, x = x, y = y }
end
function R:EffScale() local s, o = 1, self while o do s = s * (o.scale or 1) o = o.parent end return s end
function R:Rect() -- left, bottom, right, top in screen units
	if self == UIParent or self == WorldFrame then return 0, 0, SIM.w, SIM.h end
	if #self.points == 0 then return nil end
	local s, xs, ys = self:EffScale(), {}, {}
	for _, q in ipairs(self.points) do
		local l, b, r, t = (q.rel or UIParent):Rect()
		if not l then return nil end
		local rp, p = PT[q.rp], PT[q.p]
		local px, py = l + (r - l) * rp[1] + q.x * s, b + (t - b) * rp[2] + q.y * s
		xs[p[1]] = xs[p[1]] or px ys[p[2]] = ys[p[2]] or py
	end
	local function axis(m, size)
		size = (size or 0) * s
		if m[0] and m[1] then return m[0], m[1] end
		if m[0] then return m[0], m[0] + size elseif m[1] then return m[1] - size, m[1] end
		return m[.5] - size / 2, m[.5] + size / 2
	end
	local w, h = self.w, self.h
	if self.kind == "FontString" then w, h = self.w or self:GetStringWidth(), self.h or self:GetStringHeight() end
	local l, r = axis(xs, w) local b, t = axis(ys, h)
	return l, b, r, t
end
local function side(i) return function(self) local v = select(i, self:Rect()) return v and v / self:EffScale() end end
R.GetLeft, R.GetBottom, R.GetRight, R.GetTop = side(1), side(2), side(3), side(4)
function R:GetWidth() local l, _, r = self:Rect() if l then return (r - l) / self:EffScale() end return self.w or 0 end
function R:GetHeight() local _, b, _, t = self:Rect() if b then return (t - b) / self:EffScale() end return self.h or 0 end
function R:GetCenter() local l, b, r, t = self:Rect() local s = self:EffScale() return (l + r) / 2 / s, (b + t) / 2 / s end
function R:GetEffectiveScale() return self:EffScale() end
function R:IsShown() return self.shown end
function R:IsVisible() local o = self while o do if not o.shown then return false end o = o.parent end return true end
function R:SetAlpha(a) self.alpha = math.max(0, math.min(1, num(a, "SetAlpha"))) end
function R:GetAlpha() return self.alpha end
local function tell(f, script)
	if f.scripts and f.scripts[script] then SIM.run(f, script) end
	for _, c in ipairs(f.children or {}) do if c.shown then tell(c, script) end end
end
function R:Show() if guard(self, "Show") or self.shown then return end self.shown = true if self:IsVisible() then tell(self, "OnShow") end end
function R:Hide() if guard(self, "Hide") or not self.shown then return end local v = self:IsVisible() self.shown = false if v then tell(self, "OnHide") end end
function R:SetShown(on) if on then self:Show() else self:Hide() end end

function SIM.run(f, script, ...)
	for _, fn in ipairs(f.scripts[script] or {}) do
		local a = { ... }
		local ok, e = xpcall(function() return fn(f, unpack(a)) end, function(e) return tostring(e) .. "\n" .. debug.traceback("", 2) end)
		if not ok then fail(e) end
	end
end
local OKSCRIPT = {} for s in ("OnShow OnHide OnUpdate OnEvent OnClick OnMouseDown OnMouseUp OnEnter OnLeave OnDragStart OnDragStop OnReceiveDrag OnMouseWheel OnTextChanged OnEnterPressed OnEscapePressed OnSizeChanged OnEditFocusGained OnEditFocusLost"):gmatch("%S+") do OKSCRIPT[s] = true end
function F:SetScript(s, fn)
	if not OKSCRIPT[s] or (s == "OnClick" and self.kind ~= "Button") or ((s:find("Pressed") or s:find("EditFocus")) and self.kind ~= "EditBox") then error(self.kind .. " has no script " .. s, 2) end
	self.scripts[s] = fn and { fn } or nil
end
function F:HookScript(s, fn) if not OKSCRIPT[s] then error("no script " .. s, 2) end self.scripts[s] = self.scripts[s] or {} table.insert(self.scripts[s], fn) end
function F:GetScript(s) return self.scripts[s] and self.scripts[s][1] end
function F:GetChildren() return unpack(self.children) end function F:GetRegions() return unpack(self.regions) end
function F:GetFrameLevel() return self.level end
function F:SetFrameLevel(n) local d = n - self.level local function go(f) f.level = f.level + d for _, c in ipairs(f.children) do go(c) end end go(self) end
function F:SetFrameStrata(s) assert(STRATA[s], "bad strata") local function go(f) f.strata = s for _, c in ipairs(f.children) do go(c) end end go(self) end
function F:SetScale(s) self.scale = num(s, "SetScale") end
function F:IsMouseOver() local x, y = GetCursorPosition() local s, l = self:GetEffectiveScale(), self:GetLeft() return l ~= nil and x >= l * s and x <= self:GetRight() * s and y >= self:GetBottom() * s and y <= self:GetTop() * s end
function R:SetParent(p) for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i) break end end self.parent = p table.insert(p.children, self) end
function F:GetScale() return self.scale end
function F:SetClipsChildren(v) self.clips = v end
function F:RegisterEvent(e) SIM.events[e] = SIM.events[e] or {} SIM.events[e][self] = true end
function F:UnregisterEvent(e) if SIM.events[e] then SIM.events[e][self] = nil end end
function F:UnregisterAllEvents() for _, l in pairs(SIM.events) do l[self] = nil end end
for n in ("EnableMouse EnableMouseWheel SetToplevel SetMovable SetClampedToScreen RegisterForDrag SetHitRectInsets StartMoving StopMovingOrSizing"):gmatch("%S+") do F[n] = function() end end
local B = { RegisterForClicks = function() end, SetAttribute = function(self, k, v) if guard(self, "SetAttribute") then return end self.attr[k] = v end, GetAttribute = function(self, k) return self.attr[k] end }
local E = { SetTextInsets = function() end, SetAutoFocus = function() end, SetMaxLetters = function(self, n) self.max = n end, ClearFocus = function(self) if SIM.focus == self then SIM.focus = nil end end, HasFocus = function(self) return SIM.focus == self end, HighlightText = function() end, SetFocus = function(self) SIM.focus = self end, SetTextColor = function(self, ...) self.color = { ... } end,
	SetFont = function(self, p, s) self.font, self.size = p, s return true end, GetFont = function(self) return self.font end, SetSpacing = function() end,
	SetText = function(self, t) self.text = tostring(t) SIM.run(self, "OnTextChanged") end, GetText = function(self) return self.text or "" end }
local function region(f, kind, class, layer, sub)
	SIM.seq = SIM.seq + 1
	local r = setmetatable({ kind = kind, parent = f, points = {}, shown = true, alpha = 1, layer = LAYER[layer or "ARTWORK"] or error("bad layer " .. tostring(layer), 3), sub = sub or 0, seq = SIM.seq, color = { 1, 1, 1, 1 }, tc = { 0, 1, 0, 1 } }, class)
	if r.sub < -8 or r.sub > 7 then error("sublevel out of range", 3) end
	f.regions[#f.regions + 1] = r
	return r
end
function F:CreateTexture(_, layer, _, sub) return region(self, "Texture", T, layer, sub) end
function F:CreateFontString(_, layer) return region(self, "FontString", S, layer) end
function F:CreateMaskTexture() local m = region(self, "Mask", M) return m end
function T:SetTexture(p) self.file = p if type(p) == "string" and p:find("AddOns") then SIM.files[p] = true end return true end
function M:SetTexture(p, w) self.wrap = w return T.SetTexture(self, p) end
function T:GetTexture() return self.file end
function T:SetSnapToPixelGrid() end
function T:SetTexelSnappingBias() end
function GetPhysicalScreenSize() return 1920, SIM.dots or 1080 end
function T:SetTexCoord(a, b, c, d, e, _, _, h) if h then a, b, c, d = a, e, b, h end self.tc = { num(a, "tc"), num(b, "tc"), num(c, "tc"), num(d, "tc") } end
function T:SetVertexColor(r, g, b, a) self.color = { num(r, "color"), num(g, "color"), num(b, "color"), a or 1 } end
function T:SetBlendMode(b) assert(({ BLEND = 1, ADD = 1, MOD = 1 })[b]) self.blend = b end
function T:SetDesaturated(on) self.gray = on and true or false end
function T:SetRotation(a) self.rot = num(a, "SetRotation") end
function T:AddMaskTexture(m) self.mask = m end function T:RemoveMaskTexture(m) if self.mask == m then self.mask = nil end end function T:GetTexCoord() local c = self.tc or { 0, 1, 0, 1 } return c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4] end
function R:GetSize() return self:GetWidth(), self:GetHeight() end function R:GetNumPoints() return #self.points end function R:GetPoint(i) local q = self.points[i or 1] if q then return q.p, q.rel, q.rp, q.x, q.y end end
function T:SetParent(f) for i, r in ipairs(self.parent.regions) do if r == self then table.remove(self.parent.regions, i) break end end self.parent = f f.regions[#f.regions + 1] = self end
function S:SetFormattedText(f, ...) self:SetText(f:format(...)) end
SIM.files = {}
local L = {}
function F:CreateLine(_, layer) return region(self, "Line", L, layer) end
function L:SetTexture(p) self.file = p end
function L:SetThickness(n) self.th = num(n, "thickness") end
function L:SetVertexColor(r, g, b, a) self.color = { num(r, "color"), g, b, a or 1 } end
function L:SetStartPoint(p, rel, x, y) self.s0 = { PT[p], rel, num(x, "x"), num(y, "y") } end
function L:SetEndPoint(p, rel, x, y) self.s1 = { PT[p], rel, num(x, "x"), num(y, "y") } end
function L:Ends()
	local s, o = self:EffScale(), {}
	for _, e in ipairs({ self.s0, self.s1 }) do local l, b, r, t = e[2]:Rect() o[#o + 1] = l + (r - l) * e[1][1] + e[3] * s o[#o + 1] = b + (t - b) * e[1][2] + e[4] * s end
	return unpack(o)
end
function L:Rect() if not self.s0 then return end local a, b, c, d = self:Ends() return math.min(a, c), math.min(b, d), math.max(a, c), math.max(b, d) end
function S:SetFont(p, s) assert(num(s, "font size") > 0) self.font, self.size = p, s SIM.files[p] = true return true end
function S:GetFont() return self.font, self.size end
function S:SetSpacing(n) self.spacing = n end
function S:SetTextColor(r, g, b, a) self.color = { num(r, "color"), g, b, a or 1 } end
function S:SetJustifyH(v) self.justify = v end
function S:SetJustifyV(v) self.justifyV = v end
function S:SetWordWrap(v) self.wrap = v end
function S:SetMaxLines(n) self.max = n end
function S:SetShadowOffset() end function S:SetShadowColor() end
function S:SetText(t) if t ~= nil and type(t) ~= "string" and type(t) ~= "number" then error("SetText: bad value " .. type(t), 2) end if not self.font then error("SetText: Font not set", 2) end self.text = t and tostring(t) or "" end
function S:GetText() return self.text end
local function width(self, s) return measure(s, self.size, self.font) end
function S:SetWidth(w) num(w, "SetWidth") self.w = w > 0 and w or nil end -- as in the game: 0 is no limit
function S:Lines()
	local out = {}
	for para in ((self.text or "") .. "\n"):gmatch("(.-)\n") do
		if not (self.w and self.wrap) then out[#out + 1] = para else
			local line = ""
			for word in para:gmatch("%S+") do
				local try = line == "" and word or line .. " " .. word
				if width(self, try) > self.w and line ~= "" then out[#out + 1] = line line = word else line = try end
			end
			out[#out + 1] = line
		end
	end
	while self.max and #out > self.max do self.cut = true out[#out] = nil end
	if self.w then for i, l in ipairs(out) do if width(self, l) > self.w + .5 then self.cut = true while #l > 1 and width(self, l .. "...") > self.w do l = l:gsub("[%z\1-\127\192-\255][\128-\191]*$", "") end out[i] = l .. "..." end end end
	return out
end
function S:GetStringWidth() local w = 0 for _, l in ipairs(self:Lines()) do w = math.max(w, width(self, l)) end return w end
function S:GetStringHeight() if (self.text or "") == "" then return 0 end local n = #self:Lines() return n * self.size * 1.2 + (n - 1) * (self.spacing or 0) end
function F:IsMouseClickEnabled() return not self.noclicks end
inherit(F, R) inherit(T, R) inherit(S, R) inherit(M, T)
local BC, EC = {}, {} inherit(BC, B) inherit(BC, F) inherit(EC, E) inherit(EC, F)
inherit(L, R)
function CreateFrame(kind, name, parent, template)
	SIM.seq = SIM.seq + 1
	local class = ({ Frame = F, Button = BC, EditBox = EC, GameTooltip = F })[kind] or error("CreateFrame: " .. tostring(kind))
	local f = setmetatable({ kind = kind, name = name, parent = parent, points = {}, shown = true, alpha = 1, scale = 1, children = {}, regions = {}, scripts = {}, attr = {}, seq = SIM.seq,
		level = parent and parent.level + 1 or 0, strata = parent and parent.strata or "MEDIUM", secure = template and template:find("Secure") ~= nil }, class)
	if parent then parent.children[#parent.children + 1] = f end
	if name then _G[name] = f end
	SIM.all[#SIM.all + 1] = f
	return f
end
SIM.w, SIM.h = 1365, 768
UIParent = CreateFrame("Frame", "UIParent")
UIParent.secure = true
WorldFrame = CreateFrame("Frame", "WorldFrame")
SIM.vars = { UnitNameOwn = "0", UnitNameNPC = "1", UnitNameFriendlyPlayerName = "1", UnitNamePlayerGuild = "1", Brightness = "50", Contrast = "55" }
C_CVar = { GetCVar = function(n) return SIM.vars[n] end, SetCVar = function(n, v) assert(SIM.vars[n], "unknown CVar") SIM.vars[n] = v return true end }
SIM.plates = true
function SetUIVisibility(v) if SIM.combat and not v then SIM.errors[#SIM.errors + 1] = "SetUIVisibility(false) blocked in combat" return end SIM.plates = v end
ActionStatus = CreateFrame("Frame", "ActionStatus") ActionStatus:Hide()
for _, e in ipairs({ "SCREENSHOT_STARTED", "SCREENSHOT_SUCCEEDED", "SCREENSHOT_FAILED" }) do ActionStatus:RegisterEvent(e) end
ActionStatus:SetScript("OnEvent", function() SIM.captured = (SIM.captured or 0) + 1 end)
Minimap = CreateFrame("Frame", "Minimap", UIParent) Minimap:SetSize(140, 140) Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent) GameTooltip:Hide()
function GameTooltip:SetItemByID(id) SIM.tip = id end
for n in ("SetOwner SetText AddLine"):gmatch("%S+") do GameTooltip[n] = function() end end

-- the globals the addon uses
tinsert, strtrim = table.insert, function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
math.atan2 = math.atan2 or math.atan
UISpecialFrames, SlashCmdList = {}, {}
function print(...) SIM.printed[#SIM.printed + 1] = table.concat({ ... }, " ") end
function GetTime() return SIM.t end
time = os.time
function date(f, t) return os.date(f, t or os.time({ year = 2026, month = 12, day = 27, hour = 21, min = 41 })) end
function ReloadUI() SIM.reloaded = true end
function BreakUpLargeNumbers(n) return (("%d"):format(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
function InCombatLockdown() return SIM.combat end
function UnitName() if SIM.name then return unpack(SIM.name) end return "Jaina" end function GetRealmName() return "Proudmoore" end function GetLocale() return "enUS" end
function GetZoneText() return "Dustwallow Marsh" end function GetSubZoneText() return "Theramore Isle" end
function GetNetStats() return 0, 0, 42, 58 end
function GetInventoryItemDurability(s) if s == 5 then return 74, 100 end end
function GetCursorPosition() return SIM.cursor[1], SIM.cursor[2] end
function IsMouseButtonDown() return SIM.down or false end
function IsModifierKeyDown() return SIM.shift or false end function GetCursorInfo() return SIM.carry end
function GetMouseFoci() return SIM.over and { SIM.over } or { WorldFrame } end
UnitExists = UnitExists or function(u) return u == "mouseover" and SIM.unit or false end
function SIM.tap(x, y, hold, dx) SIM.cursor = { x, y } SIM.fire("GLOBAL_MOUSE_DOWN", "LeftButton") if hold then SIM.go(hold) end SIM.cursor = { x + (dx or 0), y } SIM.fire("GLOBAL_MOUSE_UP", "LeftButton") end
function PlaySound() SIM.sounds = SIM.sounds + 1 end
function GetMoney() return 12847362 end function UnitLevel() return 42 end function UnitXP() return 31000 end function UnitXPMax() return 50000 end function GetXPExhaustion() return 21000 end function GetMaxPlayerLevel() return 60 end
C_Container = { GetContainerNumFreeSlots = function(b) return ({ [0] = 3, 6, 2, 8, 4 })[b], 0 end, GetContainerNumSlots = function() return 16 end }
function UnitClass() return "Mage", "MAGE" end RAID_CLASS_COLORS = { MAGE = { r = .25, g = .78, b = .92 } }
function EnumerateFrames(f) local n = 1 if f then for i, x in ipairs(SIM.all) do if x == f then n = i + 1 end end end return SIM.all[n] end
function GetGameTime() return SIM.hour or 12, 0 end function IsIndoors() return false end
function DoEmote(e) SIM.emote = e end function ToggleSheath() SIM.sheath = true end
function IsInGroup() return SIM.group end function IsInRaid() return false end
function debugstack() return "" end
function Screenshot() SIM.shots = (SIM.shots or 0) + 1 SIM.shot = SIM.draws() SIM.shotUI, SIM.shotPlates, SIM.shotNames, SIM.shotBar = UIParent:IsVisible(), SIM.plates, SIM.vars.UnitNameNPC, P.Camera.bar:IsVisible() or P.Camera.handle:IsVisible() SIM.fire("SCREENSHOT_SUCCEEDED") end
function CameraZoomIn() end function CameraZoomOut() end
function GetCurrentRegion() return SIM.region or 1 end function UnitFactionGroup() return SIM.faction or "Alliance", SIM.faction or "Alliance" end
SIM.rules = { [101] = true } C_GameRules = { IsGameRuleActive = function(id) assert(type(id) == "number", "no such rule") return SIM.rules[id] or false end }
Enum = { GameRule = { PvPRuleset = 101, RPRuleset = 102, HardcoreRuleset = 103 }, SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 8 } }
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function(...) SIM.sent[#SIM.sent + 1] = { ... } return 0 end }
C_Timer = { After = function(s, fn) SIM.timers[#SIM.timers + 1] = { at = SIM.t + s, fn = fn } end }

function SIM.fire(e, ...) for f in pairs(SIM.events[e] or {}) do SIM.run(f, "OnEvent", e, ...) end end
function SIM.go(sec)
	local stop = SIM.t + sec
	while SIM.t < stop - 1e-6 do
		SIM.t = SIM.t + 1 / 60
		local due = {}
		for i = #SIM.timers, 1, -1 do if SIM.timers[i].at <= SIM.t then table.insert(due, 1, table.remove(SIM.timers, i)) end end
		for _, d in ipairs(due) do local ok, e = pcall(d.fn) if not ok then fail(e) end end
		for i = 1, #SIM.all do local f = SIM.all[i] if f.scripts.OnUpdate and f:IsVisible() then SIM.run(f, "OnUpdate", 1 / 60) end end
	end
end
function SIM.click(f, button)
	assert(f and f:IsVisible(), "click: not visible")
	for _, s in ipairs({ "OnMouseDown", "OnMouseUp", "OnClick" }) do SIM.run(f, s, button or "LeftButton") end
end
-- press on a frame, move over the points (from the top left of the phone's screen), let go
function SIM.drag(f, hold, ...)
	local l, b, r, t = f:Rect()
	SIM.cursor, SIM.down = { (l + r) / 2, (b + t) / 2 }, true
	SIM.run(f, "OnMouseDown", "LeftButton")
	if hold then SIM.go(hold) else SIM.run(f, "OnDragStart", "LeftButton") end
	local sc = P.Phone.parts.screen
	for _, p in ipairs({ ... }) do local x0, _, _, y1 = sc:Rect() local k = sc:EffScale() SIM.cursor = { x0 + p[1] * k, y1 - p[2] * k } SIM.go(p[3] or .3) end
	SIM.down = false
	SIM.run(f, "OnMouseUp", "LeftButton") SIM.go(.4)
end
-- the topmost shown frame with this label on it
function SIM.find(text, root)
	local best
	local function go(f)
		if not f.shown then return end
		for _, r in ipairs(f.regions) do if r.kind == "FontString" and r.shown and r.text == text and (not best or f.level >= best.level) then best = f end end
		for _, c in ipairs(f.children) do go(c) end
	end
	if root then go(root) else for _, f in ipairs(SIM.all) do if not f.parent then go(f) end end end
	return best
end
function SIM.press(text) local f = SIM.find(text) assert(f, "no '" .. text .. "' on screen") while f and not f.scripts.OnClick do f = f.parent end SIM.click(f) end

-- everything to draw, back to front
function SIM.draws()
	local out = {}
	local function go(f, alpha, clip)
		if not f.shown then return end
		alpha = alpha * f.alpha
		if f.clips then
			local l, b, r, t = f:Rect()
			clip = clip and { math.max(l, clip[1]), math.max(b, clip[2]), math.min(r, clip[3]), math.min(t, clip[4]) } or { l, b, r, t }
		end
		for _, r in ipairs(f.regions) do
			if r.shown and r.kind ~= "Mask" and not (r.kind == "FontString" and (r.text or "") == "") and alpha * r.alpha > .004 then
				local l, b, R_, t = r:Rect()
				if l then
					local e = r.kind == "Line" and { r:Ends() } or {}
					out[#out + 1] = { x0 = e[1], y0 = e[2], x1 = e[3], y1 = e[4], th = r.th, kind = r.kind, l = l, b = b, r = R_, t = t, a = alpha * r.alpha * (r.color[4] or 1), c = r.color, clip = clip, file = r.file, tc = r.tc, mask = r.mask and r.mask.file, mr = r.mask and { r.mask:Rect() }, mw = r.mask and r.mask.wrap, blend = r.blend, rot = r.rot, gray = r.gray, s = r:EffScale(),
						lines = r.kind == "FontString" and r:Lines(), size = r.size, font = r.font, justify = r.justify, spacing = r.spacing, key = { STRATA[f.strata], f.level, r.layer, r.kind == "FontString" and 1 or 0, r.sub, r.seq } }
				end
			end
		end
		if f.kind == "EditBox" and (f.text or "") ~= "" then
			local l, b, R_, t = f:Rect()
			out[#out + 1] = { kind = "FontString", l = l + 14 * f:EffScale(), b = b, r = R_, t = t, a = alpha, c = f.color, clip = clip, s = f:EffScale(), lines = { f.text }, size = f.size, font = f.font, justify = "LEFT", spacing = 0, key = { STRATA[f.strata], f.level, 4, 1, 0, f.seq } }
		end
		for _, c in ipairs(f.children) do go(c, alpha, clip) end
	end
	for _, f in ipairs(SIM.all) do if not f.parent then go(f, 1) end end
	table.sort(out, function(x, y) for i = 1, 6 do if x.key[i] ~= y.key[i] then return x.key[i] < y.key[i] end end return false end)
	return out
end
