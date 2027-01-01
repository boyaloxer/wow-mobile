-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Return: after a /reload the phone is out again if it was out, on the page it was on. It works for any reload and any app.
-- A page that was opened with a number or a word comes back by itself. One that was opened with a table says how to find it again:
--   keep(arg, body) -> what to write down, extra      (numbers, words, or tables of them)
--   restore(kept) -> arg                              (nil: it is gone; the page before it is opened instead)
--   returned(body, extra)                             (afterwards: what was typed, for one)
local _, P = ...
local Phone = P.Phone

-- a copy that can be saved, or nil when it holds something that can't
local function plain(v, deep, room)
	local kind = type(v)
	if kind == "string" or kind == "number" or kind == "boolean" then return v end
	if kind ~= "table" or deep > 5 then return nil end
	local o = {}
	for k, x in pairs(v) do
		room.n = room.n + 1
		local a, b = plain(k, deep + 1, room), plain(x, deep + 1, room)
		if a == nil or b == nil or type(k) == "table" or room.n > 300 then return nil end
		o[a] = b
	end
	return o
end
local function scrollIn(f)
	if f.isScroll then return f end
	for _, c in ipairs({ f:GetChildren() }) do
		local s = c:IsShown() and scrollIn(c)
		if s then return s end
	end
end

local function save()
	if not P.db then return end
	P.db.open = nil
	if not Phone.IsShown() or Phone.locked then return end
	local app = Phone.current
	local o = { at = time(), app = app and app.id }
	if app and app.shown then
		o.pages = {}
		for _, page in ipairs(app.stack) do
			local name, arg = page[1], page[2]
			local def, s = app.defs[name] or {}, app.screens[name]
			local entry = { name = name }
			if def.keep then
				local ok, kept, extra = P.Guard(app, "keep", def.keep, arg, s and s.body)
				if not ok then break end
				entry.kept, entry.extra = plain(kept, 1, { n = 0 }), plain(extra, 1, { n = 0 })
				if entry.kept == nil and (kept ~= nil or arg ~= nil) then break end -- it can't be written down, or what it showed is gone
			elseif type(arg) == "table" or type(arg) == "function" then
				break -- it doesn't say how to find this again: the page before it, then
			else
				entry.kept = arg
			end
			o.pages[#o.pages + 1] = entry
			if s == app.shown then local f = scrollIn(s.body) entry.at = f and math.floor(f.at) or nil end
		end
	end
	P.db.open = o
end
P.On("PLAYER_LOGOUT", save) -- (also comes before a reload)

local back
function back(o, tries)
	local app = o.app and P.apps[o.app]
	if app and not app.booted and P.Enabled(app) and tries < 10 then return P.After(.2, function() back(o, tries + 1) end) end -- still starting
	if app and not (app.booted and P.Enabled(app) and not app.broken) then app = nil end
	if not app then
		if not Phone.IsShown() then Phone.Show(true) P.Settle(Phone, "out") end
		return
	end
	local stack, last = {}, nil
	for _, page in ipairs(type(o.pages) == "table" and o.pages or {}) do
		local def = app.defs[page.name]
		if not def then break end
		local arg = page.kept
		if def.restore and arg ~= nil then
			local ok, found = P.Guard(app, "restore", def.restore, arg)
			if not ok or found == nil then break end
			arg = found
		end
		stack[#stack + 1], last = { page.name, arg }, page
	end
	if not last then app:Resume(app.start) return end
	-- an app may have come back by itself already (Logs, with what it asked for)
	if not app:IsOpen() then app:Resume(last.name, stack[#stack][2]) end
	if not app:IsOpen() or app:CurrentScreen() ~= last.name then return end
	app.stack = stack
	local s = app.shown
	if last.extra ~= nil and s.def.returned then P.Guard(app, "returned", s.def.returned, s.body, last.extra) end
	local f = last.at and scrollIn(s.body)
	if f then f:ScrollTo(last.at, true) end
end
P.On("PLAYER_ENTERING_WORLD", function(_, reload)
	local o = P.db and P.db.open
	if not P.db then return end
	P.db.open = nil
	if not reload or type(o) ~= "table" or time() - (tonumber(o.at) or 0) > 600 then return end
	P.After(.1, function() P.Guard(nil, "coming back", back, o, 0) end)
end)
