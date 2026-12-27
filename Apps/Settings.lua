-- Settings: built with the same kit as any other app (it only reaches into P for the phone's own switches)
local _, P = ...
local UI = P.UI
local app = P.API:RegisterApp({ id = "settings", name = "Settings", icon = P.MEDIA .. "app\\settings", color = { .36, .38, .45 }, version = P.VERSION, system = true })

local function bool(key) return { get = function() return P.db[key] end, set = function(v) P.Set(key, v) end } end

app:AddScreen("main", { title = "Settings",
	build = function(body)
		local s = UI.Scroll(body)
		local look = s:Add(UI.Group(s.body), 8)
		look:Row({ glyph = "palette", glyphColor = { .55, .36, .95 }, title = "Look", chevron = true, onClick = function() app:Open("look") end })
		look:Row({ glyph = "bell", glyphColor = { .96, .35, .32 }, title = "Notifications", chevron = true, onClick = function() app:Open("notify") end })
		look:Row({ glyph = "grid", glyphColor = { .2, .52, .98 }, title = "Apps", chevron = true, onClick = function() app:Open("apps") end })
		s:Layout()
		local use = s:Add(UI.Group(s.body), 18)
		use:Row({ glyph = "lock", glyphColor = { .16, .7, .47 }, title = "Lock screen", sub = "After ten minutes away", toggle = bool("lock") })
		use:Row({ glyph = "sound", glyphColor = { .95, .3, .5 }, title = "Sounds", toggle = bool("sound") })
		use:Row({ glyph = "timer", glyphColor = { .95, .6, .15 }, title = "24-hour clock", toggle = bool("clock24") })
		use:Row({ glyph = "phone", glyphColor = { .45, .48, .56 }, title = "Minimap button", toggle = bool("minimap") })
		use:Row({ glyph = "close", glyphColor = { .45, .48, .56 }, title = "Put away in combat", sub = "Closes when a fight starts", toggle = bool("combatHide") })
		s:Layout()
		local about = s:Add(UI.Group(s.body), 18)
		about:Row({ glyph = "info", glyphColor = { .45, .48, .56 }, title = "Version", value = P.VERSION })
		s:Layout()
		body.rows = { use }
	end,
	onShow = function(body) for _, g in ipairs(body.rows) do for _, r in ipairs(g.rows) do r:Set({}) end end end,
})

app:AddScreen("look", { title = "Look", build = function(body)
	local s = UI.Scroll(body)
	s:Heading("Theme")
	local theme = s:Add(UI.Segment(s.body, { width = 328, options = { { "dark", "Dark" }, { "light", "Light" } }, get = function() return P.db.theme end, set = function(v) P.Set("theme", v) end }), 8)
	P.Watch("THEME", function() theme:Refresh() end) -- also changed from the panel under the status bar
	s:Heading("Accent color")
	local row = CreateFrame("Frame", nil, s.body)
	row:SetSize(328, 44)
	local rings = {}
	local function mark() for k, r in pairs(rings) do r:SetShown(P.db.accent == k) end end
	for i, k in ipairs(P.ACCENT_ORDER) do
		local b = CreateFrame("Button", nil, row)
		b:SetSize(40, 40)
		b:SetPoint("LEFT", row, "LEFT", 4 + (i - 1) * 56, 0)
		P.Circle(b, 34, P.ACCENTS[k]):SetPoint("CENTER")
		rings[k] = P.Glyph(b, "check", 18, "white")
		rings[k]:SetPoint("CENTER")
		P.Press(b, function() P.Set("accent", k) mark() end)
	end
	mark()
	s:Add(row, 6)
	s:Heading("Wallpaper")
	local walls, picks = CreateFrame("Frame", nil, s.body), {}
	walls:SetSize(328, 158)
	local function pick() for k, p in pairs(picks) do p:SetShown(P.db.wallpaper == k) end end
	for i, k in ipairs(P.WALLPAPERS) do
		local b = CreateFrame("Button", nil, walls)
		b:SetSize(74, 156)
		b:SetPoint("TOPLEFT", walls, "TOPLEFT", (i - 1) * 84.6, 0)
		P.Tex(b, "wall\\" .. k):SetAllPoints(b)
		local dot = CreateFrame("Frame", nil, b)
		dot:SetSize(26, 26)
		dot:SetPoint("BOTTOM", b, "BOTTOM", 0, 10)
		P.Circle(dot, 26, "accent"):SetPoint("CENTER")
		P.Glyph(dot, "check", 15, "white"):SetPoint("CENTER")
		picks[k] = dot
		P.Press(b, function() P.Set("wallpaper", k) pick() end)
	end
	pick()
	s:Add(walls, 8)
	s:Heading("Phone size")
	s:Add(UI.Slider(s.body, { min = .7, max = 1.3, step = .05, width = 320, onRelease = true, get = function() return P.db.size end, set = function(v) P.Set("size", v) end }), 6, 20)
	local g = s:Add(UI.Group(s.body), 18)
	g:Row({ title = "Reduce motion", sub = "Pages and apps change without animation", toggle = bool("reduceMotion") })
	s:Layout()
end })

app:AddScreen("notify", { title = "Notifications",
	build = function(body)
		local s = UI.Scroll(body)
		local g = s:Add(UI.Group(s.body), 8)
		g:Row({ title = "Quiet", sub = "They wait in the list, no banner", toggle = bool("dnd"), height = 62 })
		g:Row({ title = "Banners in the phone", toggle = bool("banners") })
		g:Row({ title = "Banners while it's put away", sub = "Held back in combat unless urgent", toggle = bool("awayBanners"), height = 62 })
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

app:AddScreen("app", { title = "App",
	build = function(body)
		local s = UI.Scroll(body)
		body.s = s
		local head = CreateFrame("Frame", nil, s.body)
		head:SetSize(328, 124)
		body.icon = P.AppIcon(head, 72)
		body.icon:SetPoint("TOP", head, "TOP", 0, -4)
		body.name = P.Text(head, "", { size = 20, weight = "bold", justify = "CENTER" })
		body.name:SetPoint("TOP", head, "TOP", 0, -86)
		s:Add(head, 4)
		body.g = s:Add(UI.Group(s.body), 8)
		body.on = body.g:Row({ title = "Use this app", toggle = { get = function() return body.a and P.Enabled(body.a) end, set = function(v) P.SetEnabled(body.a, v) end } })
		body.version = body.g:Row({ title = "Version", value = "" })
		body.author = body.g:Row({ title = "Made by", value = "" })
		s:Layout()
		body.err = s:Paragraph("")
		body.clear = s:Add(UI.Button(s.body, { text = "Erase this app's data", style = "soft", onClick = function()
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
		body.version:Set({ value = a.version })
		body.author:SetShown(a.author ~= nil)
		body.author:Set({ value = a.author or "" })
		body.err:SetShown(a.lastError ~= nil)
		body.err:SetText(a.lastError and ("Last error: " .. a.lastError:sub(1, 400)) or "")
		body.g:Layout()
		body.s:Layout()
	end,
})
