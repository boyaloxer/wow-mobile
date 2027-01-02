-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Settings: built with the same kit as any other app (it only reaches into P for the phone's own switches)
local _, P = ...
local UI = P.UI
local app = P.API:RegisterApp({ id = "settings", name = "Settings", icon = P.MEDIA .. "app\\settings", mark = P.MEDIA .. "app\\settings_mark", marks = true, color = { .298, .333, .376 }, version = P.VERSION, system = true })

local function wide() return P.W - 32 end -- a page of this size of screen
local function bool(key) return { get = function() return P.db[key] end, set = function(v) P.Set(key, v) end } end

-- Everything there is to find: { title, page it is on, words it is looked for with, glyph, screen or switch }
local FIND = {
	{ "Phone or tablet", nil, "model device halo slate classic clear tank canvas folio frame", "phone", "model" },
	{ "Finish", "Phone or tablet", "color colour frame case class silver", "phone", "model" },
	{ "Look", nil, "theme appearance design", "palette", "look" },
	{ "Style", "Look", "glass classic theme", "palette", "look" },
	{ "Theme", "Look", "dark light mode night", "sun", "look", classic = true },
	{ "Accent color", "Look", "colour theme", "palette", "look", classic = true },
	{ "Wallpaper", "Look", "background picture image", "image", "look" },
	{ "Size", "Look", "scale bigger smaller large small zoom", "phone", "look" },
	{ "Reduce motion", "Look", "animation animations slide", "flip", bool = "reduceMotion" },
	{ "Home screen widgets", nil, "clock cards", "grid", bool = "widgets" },
	{ "Lock screen", nil, "away unlock sleep", "lock", bool = "lock" },
	{ "Sounds", nil, "mute volume audio noise", "sound", bool = "sound" },
	{ "24-hour clock", nil, "time am pm", "timer", bool = "clock24" },
	{ "Minimap button", nil, "icon map", "phone", bool = "minimap" },
	{ "Click away to close", nil, "outside tap beside", "share", bool = "tapAway" },
	{ "Put away in combat", nil, "fight hide close", "close", bool = "combatHide" },
	{ "Notifications", nil, "alerts messages banner", "bell", "notify" },
	{ "What came in", "Notifications", "history log notifications list past", "bell", "came" },
	{ "Quiet", "Notifications", "do not disturb mute silent dnd", "bell", bool = "dnd" },
	{ "Banners in the phone", "Notifications", "alerts", "bell", bool = "banners" },
	{ "Banners while it's put away", "Notifications", "alerts closed", "bell", bool = "awayBanners" },
	{ "Apps", nil, "extensions addons installed", "grid", "apps" },
	{ "Reset the home screen", "Apps", "order icons arrange", "grid", "apps" },
}
local function finder(body, s, all) -- all: what the page shows otherwise
	local found, rows, none = nil, {}
	local function build()
		found = UI.Group(s.body)
		for _, f in ipairs(FIND) do
			if not (f.classic and P.IsGlass()) then
				local r = found:Row({ glyph = f[4], title = f[1], sub = f[2], toggle = f.bool and bool(f.bool) or nil, chevron = not f.bool, onClick = not f.bool and function() app:Open(f[5]) end or nil })
				rows[#rows + 1] = { r, f[1]:lower(), ((f[2] or "") .. " " .. f[3]):lower() }
			end
		end
		for _, a in ipairs(P.order) do
			rows[#rows + 1] = { found:Row({ icon = a, title = a.name, sub = "Apps", chevron = true, onClick = function() app:Open("app", a) end }), a.name:lower(), "app " .. a.id:lower() }
		end
		none = UI.Empty(s.body, wide(), app)
		none:Say("Nothing found", "Try another word.")
		s:Add(found, 14) s:Add(none, 14)
	end
	return function(text)
		local words = {}
		for w in text:lower():gmatch("%S+") do words[#words + 1] = w end
		local on, n = #words > 0, 0
		if on and not found then build() end
		for _, g in ipairs(all) do g:SetShown(not on) end
		if found then
			for _, r in ipairs(rows) do
				local fits = on
				for _, w in ipairs(words) do -- every word begins one of its own
					if not ((" " .. r[2] .. " " .. r[3]):find(" " .. w, 1, true)) then fits = false end
				end
				r[1]:SetShown(fits)
				if fits then n = n + 1 r[1]:Set({}) end
			end
			found:Layout()
			found:SetShown(n > 0)
			none:SetShown(on and n == 0)
		end
		s:Layout()
		s:ScrollTo(0, true)
	end
end

app:AddScreen("main", { title = "Settings",
	build = function(body)
		local s = UI.Scroll(body)
		local all = {}
		local find = finder(body, s, all)
		body.search = s:Add(UI.Input(s.body, { hint = "Search", max = 30, clear = true, width = wide(), onChange = function(t) find(t) end }), 8)
		local look = s:Add(UI.Group(s.body), 14)
		look:Row({ glyph = "phone", glyphColor = { .1, .68, .62 }, title = "Phone or tablet", chevron = true, onClick = function() app:Open("model") end })
		look:Row({ glyph = "palette", glyphColor = { .55, .36, .95 }, title = "Look", chevron = true, onClick = function() app:Open("look") end })
		look:Row({ glyph = "bell", glyphColor = { .96, .35, .32 }, title = "Notifications", chevron = true, onClick = function() app:Open("notify") end })
		look:Row({ glyph = "grid", glyphColor = { .2, .52, .98 }, title = "Apps", chevron = true, onClick = function() app:Open("apps") end })
		s:Layout()
		local use = s:Add(UI.Group(s.body), 18)
		use:Row({ glyph = "grid", glyphColor = { .55, .36, .95 }, title = "Home screen widgets", toggle = bool("widgets") })
		use:Row({ glyph = "lock", glyphColor = { .16, .7, .47 }, title = "Lock screen", sub = "After ten minutes away", toggle = bool("lock") })
		use:Row({ glyph = "sound", glyphColor = { .95, .3, .5 }, title = "Sounds", toggle = bool("sound") })
		use:Row({ glyph = "timer", glyphColor = { .95, .6, .15 }, title = "24-hour clock", toggle = bool("clock24") })
		use:Row({ glyph = "phone", glyphColor = { .45, .48, .56 }, title = "Minimap button", toggle = bool("minimap") })
		use:Row({ glyph = "share", glyphColor = { .2, .52, .98 }, title = "Click away to close", sub = "On an empty part of the screen", toggle = bool("tapAway") })
		use:Row({ glyph = "close", glyphColor = { .45, .48, .56 }, title = "Put away in combat", sub = "Closes when a fight starts", toggle = bool("combatHide") })
		s:Layout()
		local about = s:Add(UI.Group(s.body), 18)
		local server = P.Server().text
		if server ~= "" then about:Row({ glyph = "circle", glyphColor = { .2, .52, .98 }, title = "Playing on", sub = server }) end
		about:Row({ glyph = "info", glyphColor = { .45, .48, .56 }, title = "Version", value = P.VERSION })
		s:Layout()
		body.rows = { use }
		all[1], all[2], all[3] = look, use, about
	end,
	onShow = function(body) for _, g in ipairs(body.rows) do for _, r in ipairs(g.rows) do r:Set({}) end end end,
})

app:AddScreen("look", { title = "Look", build = function(body)
	local s = UI.Scroll(body)
	s:Heading("Style")
	local style -- the one being changed to. What is on the screen stays in the old one until all of it is made anew, once the switch has moved
	s:Add(UI.Segment(s.body, { width = wide(), options = { { "glass", "Glass" }, { "classic", "Classic" } }, get = function() return style or P.db.style end, set = function(v)
		if not style then P.After(.25, function()
			local to = style
			style = nil
			if to == P.db.style then return end
			P.Set("style", to)
			P.Phone.Rebuild(true)
		end) end
		style = v
	end }), 8)
	if P.IsGlass() then s:Paragraph("Everything takes its colors from the wallpaper.") else
		s:Heading("Theme")
		local theme = s:Add(UI.Segment(s.body, { width = wide(), options = { { "dark", "Dark" }, { "light", "Light" } }, get = function() return P.db.theme end, set = function(v) P.Set("theme", v) end }), 8)
		P.Watch("THEME", function() theme:Refresh() end) -- also changed from the panel under the status bar
		s:Heading("Accent color")
		local row = CreateFrame("Frame", nil, s.body)
		row:SetSize(wide(), 44)
		local rings = {}
		local function mark() for k, r in pairs(rings) do r:SetShown(P.db.accent == k) end end
		for i, k in ipairs(P.ACCENT_ORDER) do
			local b = CreateFrame("Button", nil, row)
			b:SetSize(40, 40)
			b:SetPoint("LEFT", row, "LEFT", 4 + (i - 1) * 56, 0)
			P.Circle(b, 34, P.ACCENTS[k]):SetPoint("CENTER")
			rings[k] = P.Glyph(b, "check", 18, "on")
			rings[k]:SetPoint("CENTER")
			P.Press(b, function() P.Set("accent", k) mark() end)
		end
		mark()
		s:Add(row, 6)
	end
	s:Heading("Wallpaper")
	local walls, picks = CreateFrame("Frame", nil, s.body), {}
	local across = math.floor((wide() + 10) / 82)
	local step = (wide() + 10) / across -- from one to the next: they fill the page from side to side
	local high = math.floor((step - 10) * 2.1)
	walls:SetSize(wide(), math.ceil(#P.wallOrder / across) * (high + 12) - 12)
	local function pick() for k, p in pairs(picks) do p:Choose(P.db.wallpaper == k) end end
	body.pick = pick
	for i, k in ipairs(P.wallOrder) do
		local b = CreateFrame("Button", nil, walls)
		b:SetSize(step - 10, high)
		b:SetPoint("TOPLEFT", walls, "TOPLEFT", (i - 1) % across * step, -math.floor((i - 1) / across) * (high + 12))
		picks[k] = UI.WallTile(b, step - 10, high)
		picks[k]:SetPoint("TOPLEFT")
		picks[k]:SetWall(k)
		P.Press(b, function() P.Set("wallpaper", k) pick() end)
	end
	pick()
	s:Add(walls, 8)
	s:Heading("Size")
	s:Add(UI.Slider(s.body, { min = .7, max = 1.3, step = .05, width = wide() - 8, onRelease = true, get = function() return P.db.size end, set = function(v) P.Set("size", v) end }), 6, 20)
	local g = s:Add(UI.Group(s.body), 18)
	g:Row({ title = "Reduce motion", sub = "Turns the animations off", toggle = bool("reduceMotion") })
	s:Layout()
end, onShow = function(body) body.pick() end })

app:AddScreen("model", { title = "Phone or tablet", build = function(body)
	local s = UI.Scroll(body)
	local picks, dots = {}, {}
	local function mark()
		for id, p in pairs(picks) do
			local on = P.db.model == id
			p.on:SetShown(on)
			P.Paint(p.name, "SetTextColor", on and "text" or "sub")
		end
		for id, d in pairs(dots) do d:SetShown(P.db.finish == id) end
	end
	local pics = {}
	body.pics = pics
	local function shelf(tablets, across, own) -- side by side, over the whole width
		local gap = 6
		local w = (wide() - gap * (across - 1)) / across
		local row, n = CreateFrame("Frame", nil, s.body), 0
		row:SetSize(wide(), 164)
		for _, id in ipairs(own or P.MODEL_ORDER) do
			if own or (P.MODELS[id].tablet or false) == tablets then
				local b = CreateFrame("Button", nil, row)
				b:SetSize(w, 164)
				b:SetPoint("TOPLEFT", row, "TOPLEFT", n % across * (w + gap), -math.floor(n / across) * 172)
				row:SetHeight(math.floor(n / across) * 172 + 164)
				n = n + 1
				P.Round(b, 14, "surface")
				b.on = UI.Ring(b, 14)
				local pic = UI.Model(b, w - 10, own and 116 or 122)
				pic:SetPoint("TOP", b, "TOP", 0, -9)
				pic:SetModel(id)
				pics[id] = pic
				b.name = P.Text(b, P.MODELS[id].name, { size = 12, weight = "medium", justify = "CENTER", width = w - 4 })
				b.name:SetPoint("BOTTOM", b, "BOTTOM", 0, 11)
				P.Press(b, function() P.Set("model", id) mark() end)
				picks[id] = b
			end
		end
		return row
	end
	s:Heading("Phones")
	s:Add(shelf(false, 5), 8)
	s:Heading("Tablets")
	s:Add(shelf(true, 2), 8)
	if #P.ownModels > 0 then
		s:Heading("Your own")
		s:Add(shelf(true, P.IsTablet() and 5 or 3, P.ownModels), 8)
	end
	s:Paragraph("A tablet shows more at once. An app that was made for phones only keeps its width there.")
	s:Heading("Finish")
	local swatches = CreateFrame("Frame", nil, s.body)
	swatches:SetSize(wide(), 44)
	for i, id in ipairs(P.FINISH_ORDER) do
		local b = CreateFrame("Button", nil, swatches)
		b:SetSize(37, 40)
		b:SetPoint("LEFT", swatches, "LEFT", (i - 1) * 41.5, 0)
		if P.IsGlass() then
			P.Shade(b, "round", 35)
			P.Circle(b, 35, P.Finish(id), "ARTWORK", 0):SetPoint("CENTER")
			local edge = P.Tex(b, "glass\\round", "ARTWORK", 2)
			edge:SetSize(35, 35)
			edge:SetPoint("CENTER")
		else
			P.Circle(b, 35, "faint", "BACKGROUND"):SetPoint("CENTER")
			P.Circle(b, 32, P.Finish(id)):SetPoint("CENTER")
		end
		dots[id] = P.Glyph(b, "check", 18, { .08, .08, .1 })
		dots[id]:SetPoint("CENTER")
		P.Press(b, function() P.Set("finish", id) mark() end)
	end
	s:Add(swatches, 6)
	s:Paragraph("The last one is your class color.")
	body.mark = mark
	mark()
	P.Watch("SETTING", function(k) if (k == "model" or k == "finish") and body:IsVisible() then mark() end end)
end, onShow = function(body)
	for id, p in pairs(body.pics) do p:SetModel(id) end -- (the wallpaper may be another now)
	body.mark()
end })

app:AddScreen("notify", { title = "Notifications",
	build = function(body)
		local s = UI.Scroll(body)
		local g = s:Add(UI.Group(s.body), 8)
		g:Row({ title = "Quiet", sub = "They wait in the list, no banner", toggle = bool("dnd"), height = 62 })
		g:Row({ title = "Banners in the phone", toggle = bool("banners") })
		g:Row({ title = "Banners while it's put away", sub = "Held back in combat unless urgent", toggle = bool("awayBanners"), height = 62 })
		g:Row({ title = "What came in", sub = "The last 50, also from before a /reload", chevron = true, height = 62, onClick = function() app:Open("came") end })
		s:Layout()
		s:Heading("Allowed to notify you")
		body.list, body.s, body.rows, body.top = s:Add(UI.Group(s.body), 8), s, {}, g
	end,
	onShow = function(body)
		for _, r in ipairs(body.top.rows) do r:Set({}) end
		for _, a in ipairs(P.order) do
			if not a.system and not body.rows[a] then
				body.rows[a] = body.list:Row({ icon = a, title = a.name, toggle = { get = function() return not P.db.muted[a.id] end, set = function(v) P.db.muted[a.id] = (not v) or nil end } })
			end
		end
		body.s:Layout()
	end,
})

app:AddScreen("came", { title = "What came in",
	build = function(body)
		local s = UI.Scroll(body)
		body.s = s
		body.none = s:Add(UI.Empty(s.body, wide(), app), 14)
		body.none:Say("Nothing yet", "Notifications from your apps are listed here.")
		body.lines = s:Add(UI.Lines(s.body, wide(), 50), 8)
		body.clear = s:Add(UI.Button(s.body, { text = "Clear the list", style = "soft", onClick = function() wipe(P.db.noteLog) body.Fill() end }), 14)
		function body.Fill()
			local l, today = {}, date("%m-%d")
			for i, n in ipairs(P.db.noteLog) do
				local t = tonumber(n[1]) or 0
				l[i] = { date(date("%m-%d", t) == today and "%H:%M" or "%m-%d", t), ("%s: %s%s"):format(tostring(n[2]), tostring(n[3]), (n[4] or "") ~= "" and ". " .. tostring(n[4]) or "") }
			end
			body.none:SetShown(#l == 0) body.lines:SetShown(#l > 0) body.clear:SetShown(#l > 0)
			body.lines:Fill(l)
			s:Layout()
		end
	end,
	onShow = function(body) body.Fill() end,
})
P.Watch("NOTES", function() local d = app:CurrentScreen() == "came" and app.screens.came if d then d.body.Fill() end end)

local function status(a)
	if not P.Enabled(a) then return "Off" end
	if a.broken then return "Stopped" end
	return a.system and "Built in" or "On"
end
app:AddScreen("apps", { title = "Apps",
	build = function(body)
		local s = UI.Scroll(body)
		body.s, body.rows, body.list = s, {}, s:Add(UI.Group(s.body), 8)
		s:Paragraph("To add an app, install its addon like any other. To remove one, delete the addon.")
		s:Paragraph("To move one, hold it on the home screen and drag it where you want it, also into the dock.")
		s:Add(UI.Button(s.body, { text = "Reset the home screen", style = "soft", onClick = function()
			app:Alert({ title = "Reset the home screen?", text = "Your apps go back to the order they came in.", buttons = { { "Cancel" }, { "Reset", P.ResetHome, primary = true } } })
		end }), 14)
	end,
	onShow = function(body)
		for _, a in ipairs(P.order) do
			local r = body.rows[a] or body.list:Row({ icon = a, title = a.name, value = "", chevron = true, onClick = function() app:Open("app", a) end })
			body.rows[a] = r
			r:Set({ value = status(a) })
		end
		body.s:Layout()
	end,
})

app:AddScreen("app", { title = "App info",
	keep = function(a, body) a = a or body.a return a and a.id end, restore = function(id) return P.apps[id] end,
	build = function(body)
		local s = UI.Scroll(body)
		body.s = s
		local head = CreateFrame("Frame", nil, s.body)
		head:SetSize(wide(), 124)
		body.icon = P.AppIcon(head, 72)
		body.icon:SetPoint("TOP", head, "TOP", 0, -4)
		body.name = P.Text(head, "", { size = 20, weight = "bold", justify = "CENTER" })
		body.name:SetPoint("TOP", head, "TOP", 0, -86)
		s:Add(head, 4)
		body.g = s:Add(UI.Group(s.body), 8)
		body.on = body.g:Row({ title = "Use this app", toggle = { get = function() return body.a and P.Enabled(body.a) end, set = function(v) P.SetEnabled(body.a, v) end } })
		body.short = body.g:Row({ title = "On your game screen", sub = "Or drag it onto an action bar", toggle = { get = function() return body.a and P.HasShortcut(body.a) or false end, set = function(v) P.Shortcut(body.a, v) end } })
		body.version = body.g:Row({ title = "Version", value = "" })
		body.author = body.g:Row({ title = "Made by", value = "" })
		s:Layout()
		body.err = s:Paragraph("")
		body.clear = s:Add(UI.Button(s.body, { text = "Erase this app's data", style = "danger", onClick = function()
			local a = body.a
			app:Alert({ title = "Erase " .. a.name .. "'s data?", text = "Everything it saved, for all your characters, is deleted. This can't be undone.", buttons = { { "Cancel" }, { "Erase", danger = true, function()
				P.Stop(a)
				P.root.apps[a.id] = nil
				for _, c in pairs(P.root.chars) do c[a.id] = nil end
				P.Boot(a)
			end } } })
		end }), 16)
	end,
	onShow = function(body, a)
		body.a = a or body.a
		a = body.a
		if not a then return app:Back() end
		body.icon:SetApp(a)
		body.name:SetText(a.name)
		body.on:SetShown(not a.system)
		body.clear:SetShown(not a.system)
		body.on:Set({})
		body.short:Set({})
		body.version:Set({ value = a.version })
		body.author:SetShown(a.author ~= nil)
		body.author:Set({ value = a.author or "" })
		body.err:SetShown(a.lastError ~= nil)
		body.err:SetText(a.lastError and ("Last error: " .. a.lastError:sub(1, 400)) or "")
		body.g:Layout()
		body.s:Layout()
	end,
})
