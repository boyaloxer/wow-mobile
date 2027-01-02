-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Core: errors, events, timers, saved data and the animation clock. Nothing here draws.
-- P is private to the phone. WoWMobile is the one public global: the developer kit (DEVELOPERS.md).
local ADDON, P = ...

WoWMobile = { API_VERSION = 10, UI = {} }
P.API, P.UI = WoWMobile, WoWMobile.UI
P.VERSION = "3.0.0-alpha66"
P.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

---------------------------------------------------------------------------
-- Errors. Every callback runs through P.Guard. An app's error is charged to that app
-- (Apps.lua closes an app that keeps failing); the phone's own errors are printed once.
---------------------------------------------------------------------------
P.errors = {}
local printed = {}

function P.Print(text) print("|cff8576ffWoW Mobile|r " .. tostring(text)) end

local function describe(err)
	local stack = type(debugstack) == "function" and debugstack(2, 6, 0) or ""
	return stack == "" and tostring(err) or tostring(err) .. "\n" .. stack
end
local function record(app, where, text)
	table.insert(P.errors, { at = GetTime(), app = app and app.id, where = where, text = text })
	if P.errors[41] then table.remove(P.errors, 1) end
	if app then return P.AppError(app, where, text) end
	if printed[text] then return end
	printed[text] = true
	P.Print("|cffff5a52error|r in " .. where .. ": " .. text:match("^[^\n]*"))
end

-- P.Guard(app or nil, where, fn, ...) -> true and up to four results, or false when it failed or there was nothing to run
function P.Guard(app, where, fn, ...)
	if type(fn) ~= "function" then return false end
	local n, given = select("#", ...), { ... } -- (plain Lua 5.1's xpcall passes no arguments on)
	local ok, a, b, c, d = xpcall(function() return fn(unpack(given, 1, n)) end, describe)
	if ok then return true, a, b, c, d end
	record(app, where, a)
	return false
end

-- Newer clients hide some values from addons ("secret"): comparing or joining one is an error. -> the value, or nil for a hidden one
function P.Readable(value)
	local hidden = rawget(_G, "issecretvalue")
	if hidden and hidden(value) then return nil end
	return value
end

---------------------------------------------------------------------------
-- Game events, and messages between the phone's own files
---------------------------------------------------------------------------
local Hub = {}
Hub.__index = Hub
local function newHub() return setmetatable({ lists = {} }, Hub) end
function Hub:Add(name, fn) -- -> true for the first one under this name
	local list = self.lists[name]
	if list then list[#list + 1] = fn return false end
	self.lists[name] = { fn }
	return true
end
function Hub:Send(name, ...)
	local list = self.lists[name]
	for i = 1, list and #list or 0 do P.Guard(nil, name, list[i], ...) end
end

local game, own, ear = newHub(), newHub(), CreateFrame("Frame")
ear:SetScript("OnEvent", function(_, ...) game:Send(...) end)
-- a game event; one this client doesn't know is skipped
function P.On(event, fn) if game:Add(event, fn) then pcall(ear.RegisterEvent, ear, event) end end
-- a signal between the phone's own files
function P.Watch(signal, fn) own:Add(signal, fn) end
function P.Emit(signal, ...) own:Send(signal, ...) end

function P.After(sec, fn) C_Timer.After(sec, function() P.Guard(nil, "timer", fn) end) end
function P.InCombat() return InCombatLockdown() and true or false end

---------------------------------------------------------------------------
-- Tweens: P.Tween(key, seconds, step(progress 0..1), done). One per key: a new one first puts the old one at its end,
-- so nothing is ever left half way. Reduce motion makes them all instant.
---------------------------------------------------------------------------
local tweens, clock = {}, CreateFrame("Frame")
local ease = {
	out = function(t) return 1 - (1 - t) ^ 3 end,
	inout = function(t) return t < .5 and 4 * t * t * t or 1 - (-2 * t + 2) ^ 3 / 2 end,
	spring = function(t) local u = t - 1 return 1 + 2.1 * u ^ 3 + 1.1 * u ^ 2 end,
	linear = function(t) return t end,
	-- starts gently, arrives softly: for things that travel
	swift = function(t) return 1 - (1 - t ^ 1.35) ^ 4 end,
	away = function(t) return t * t * (.4 + .6 * t) end,
}
local function endTween(key)
	local tw = tweens[key]
	if not tw then return end
	tweens[key] = nil
	P.Guard(nil, "animation", tw.step, 1)
	if tw.done then P.Guard(nil, "animation", tw.done) end
end
P.EndTween = endTween

clock:Hide()
clock:SetScript("OnUpdate", function(self, dt)
	local ready
	for key, tw in pairs(tweens) do
		tw.t = tw.t + math.min(dt, .05)
		if tw.t >= tw.dur then
			ready = ready or {}
			ready[#ready + 1] = key
		elseif tw.t > 0 then
			P.Guard(nil, "animation", tw.step, tw.ease(tw.t / tw.dur))
		end
	end
	for _, key in ipairs(ready or {}) do endTween(key) end
	if not next(tweens) then self:Hide() end
end)

function P.Tween(key, dur, step, done, how, delay)
	endTween(key)
	local tw = { t = -(delay or 0), dur = dur, step = step, done = done, ease = ease[how or "out"] }
	tweens[key] = tw
	if (P.db and P.db.reduceMotion) or dur <= 0 then return endTween(key) end
	step(0)
	clock:Show()
end
function P.Lerp(a, b, t) return a + (b - a) * t end
-- how far k is on its way from a to b, 0 to 1
function P.Part(k, a, b) return math.max(0, math.min(1, (k - a) / (b - a))) end

-- P.Move(object, "field", to, seconds, step(value), done): carries object[field] from where it is NOW. A new move for the same
-- field takes over in mid-air: the old one is dropped (its done too), so a change of mind turns round smoothly.
local moves = setmetatable({}, { __mode = "k" })
local function moveKey(obj, field)
	local m = moves[obj] or {}
	moves[obj] = m
	m[field] = m[field] or {}
	return m[field]
end
function P.Move(obj, field, to, dur, step, done, how)
	local key, from = moveKey(obj, field), obj[field] or 0
	tweens[key] = nil
	P.Tween(key, from == to and 0 or dur, function(t)
		obj[field] = P.Lerp(from, to, t)
		step(obj[field])
	end, done, how)
end
-- puts a move at its end at once
function P.Settle(obj, field) endTween(moveKey(obj, field)) end

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
local DEFAULTS = {
	theme = "dark", accent = "violet", wallpaper = "water", style = "glass", lockWall = "", font = "inter", model = "halo", finish = "graphite", widgets = true, size = 1, reduceMotion = false,
	lock = false, sound = true, dnd = false, banners = true, awayBanners = true, combatHide = false, tapAway = true, clock24 = false,
	minimap = true, minimapAngle = 215, welcomed = false, logins = 0, noLock = false,
}
P.ACCOUNT_KEYS = DEFAULTS

-- The whole name: Forever gives the surname apart from the first name
function P.FullName()
	local name, last = UnitName("player")
	name, last = P.Readable(name), P.Readable(last)
	if type(last) == "string" and last ~= "" and last ~= P.Readable(GetRealmName()) then return name .. " " .. last end
	return name
end
function P.CharKey()
	return (P.FullName() or "?") .. "-" .. (P.Readable(GetRealmName()) or "?")
end
-- until alpha14 the key had the first name only: two characters called "Black" shared one. Each gets a copy of that.
local function copy(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = copy(v) end return o end
function P.SplitChar()
	local name = P.Readable((UnitName("player")))
	local was, key = (name or "?") .. "-" .. (P.Readable(GetRealmName()) or "?"), P.CharKey()
	if name and key ~= was and type(P.root.chars[was]) == "table" and P.root.chars[key] == nil then P.root.chars[key] = copy(P.root.chars[was]) end
end

local function table_(t, k)
	if type(t[k]) ~= "table" then t[k] = {} end
	return t[k]
end

P.On("ADDON_LOADED", function(name)
	if name ~= ADDON or P.db then return end
	if type(WoWMobileDB) ~= "table" then WoWMobileDB = {} end
	local root = WoWMobileDB
	local db = table_(root, "phone")
	for k, v in pairs(DEFAULTS) do
		if type(db[k]) ~= type(v) then db[k] = v end
	end
	if not db.noLock then db.lock, db.noLock = false, true end -- the lock screen is something to choose since alpha12: off once for everyone
	table_(db, "disabled"); table_(db, "muted"); table_(root, "apps"); table_(root, "chars")
	table_(db, "fit"); table_(db, "buttons") -- how a picture lies, and the frame's buttons (Looks.lua)
	table_(db, "shortcuts") -- the apps on the game screen, and where (Shortcuts.lua)
	table_(db, "noteLog") -- the last notifications (Notify.lua)
	table_(db, "dock"); table_(db, "grid") -- where the player put the apps, by id
	P.root, P.db = root, db
	P.Emit("DB")
end)

---------------------------------------------------------------------------
-- Where this character plays. Forever has no realms: a region, a ruleset and a faction say who you meet and which auction house
-- is yours. What the game doesn't tell is nil.
---------------------------------------------------------------------------
local REGIONS = { "us", "kr", "eu", "tw", "cn" }
local NAMES = { us = "US", kr = "KR", eu = "EU", tw = "TW", cn = "CN", normal = "Normal", pvp = "PvP", rp = "Roleplay", rppvp = "Roleplay PvP", hardcore = "Hardcore",
	alliance = "Alliance", horde = "Horde" }
local function ruleset()
	local ask, rule = C_GameRules and C_GameRules.IsGameRuleActive, Enum and Enum.GameRule
	if not ask or not rule or not rule.PvPRuleset or not rule.RPRuleset then return nil end
	local function on(id)
		if not id then return false end
		local ok, v = pcall(ask, id)
		return ok and P.Readable(v) or false
	end
	if on(rule.HardcoreRuleset) then return "hardcore" end
	return (on(rule.RPRuleset) and "rp" or "") .. (on(rule.PvPRuleset) and "pvp" or "") -- "" is neither
end
function P.Server()
	local ok, region = pcall(GetCurrentRegion or function() end)
	local rules, faction = ruleset(), P.Readable((UnitFactionGroup("player")))
	local s = { region = ok and REGIONS[P.Readable(region) or 0] or nil, ruleset = rules == "" and "normal" or rules,
		faction = faction == "Alliance" and "alliance" or faction == "Horde" and "horde" or nil }
	local words = {}
	for _, k in ipairs({ "region", "ruleset", "faction" }) do if s[k] then words[#words + 1] = NAMES[s[k]] end end
	s.text = table.concat(words, " \194\183 ")
	return s
end
function WoWMobile:GetServer() return P.Server() end
function WoWMobile:GetPlayer() return P.FullName() end -- "Black Lotus": both names
-- kept for programs outside the game (the Charging Dock): the character played last
local function keep()
	local s = P.root and P.Server()
	if s and s.region and s.ruleset and s.faction then P.root.server = { region = s.region, ruleset = s.ruleset, faction = s.faction, name = P.FullName(), at = time() } end
end
P.On("PLAYER_LOGIN", keep)
P.On("PLAYER_LOGOUT", keep)

-- An app's own tables: account-wide, and for this character
function P.AppStore(id)
	P.SplitChar()
	return table_(P.root.apps, id), table_(table_(P.root.chars, P.CharKey()), id)
end

function P.Set(key, value)
	if P.db[key] == value then return end
	P.db[key] = value
	P.Emit("SETTING", key, value)
end

function P.Sound(name)
	if not (P.db and P.db.sound) then return end
	local kit = rawget(_G, "SOUNDKIT") or {}
	local id = ({ tap = kit.IG_MAINMENU_OPTION_CHECKBOX_ON or 856, open = kit.IG_CHARACTER_INFO_OPEN or 839,
		close = kit.IG_CHARACTER_INFO_CLOSE or 840, note = kit.TELL_MESSAGE or 3081, unlock = kit.IG_ABILITY_PAGE_TURN or 836 })[name] or name
	if type(id) == "number" then pcall(PlaySound, id) end
end
