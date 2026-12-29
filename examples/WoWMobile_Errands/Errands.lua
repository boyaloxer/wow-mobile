-- Errands: a small, complete WoW Mobile app. Copy it to start your own.
-- It uses only the public kit: WoWMobile:RegisterApp and WoWMobile.UI (DEVELOPERS.md).
local UI = WoWMobile.UI

local app = WoWMobile:RegisterApp({
	id = "errands",               -- never change this: your saved data is kept under it
	name = "Errands",
	icon = "Interface\\AddOns\\WoWMobile_Errands\\icon",
	mark = "Interface\\AddOns\\WoWMobile_Errands\\mark", marks = true, -- the drawing on it alone, white on nothing: for the Glass look
	color = { .4, .455, .184 },   -- the card your app opens from
	version = "1.5",
	author = "WoW Mobile",
	tablet = true,                -- its pages ask body:GetWidth(), so a tablet may give them more
	onInit = function(app)        -- once per session, when your saved data is ready
		app.charDB.list = app.charDB.list or {}
		app:UpdateBadge()
		-- errands another player shares with you
		app:OnMessage("share", function(text, sender)
			local item = app:Add(text:sub(1, 80))
			app:Notify({ title = "Errand from " .. sender:match("^[^-]+"), text = item.text, screen = "detail", arg = item })
		end)
	end,
})

-- Your own functions can live on the app
function app:UpdateBadge()
	local left = 0
	for _, item in ipairs(self.charDB.list) do if not item.done then left = left + 1 end end
	self:SetBadge(left)
	return left
end
function app:Add(text)
	local item = { text = text, done = false }
	table.insert(self.charDB.list, 1, item)
	self:Changed()
	return item
end
function app:Remove(item)
	for i, it in ipairs(self.charDB.list) do
		if it == item then table.remove(self.charDB.list, i) break end
	end
	self:Changed()
end
function app:Changed()
	self:UpdateBadge()
	if self.Redraw then self.Redraw() end
end

-- The first screen. build runs once; body is the room you have: 360 wide on a phone, more on a tablet.
app:AddScreen("main", {
	title = "Errands",
	build = function(body)
		local input = UI.Input(body, { hint = "Add an errand", max = 80, onEnter = function(text)
			text = strtrim(text)
			if text ~= "" then app:Add(text) end
			body.input:SetText("")
		end })
		input:SetPoint("TOP", body, "TOP", 0, -6)
		body.input = input

		local area = CreateFrame("Frame", nil, body)
		area:SetPoint("TOPLEFT", 0, -60)
		area:SetSize(body:GetWidth(), body:GetHeight() - 60)
		local scroll = UI.Scroll(area)
		local empty = scroll:Paragraph("Nothing to do. Type something above and press Enter.")
		local group = scroll:Add(UI.Group(scroll.body), 6)
		local rows = {}

		function app.Redraw()
			local list = app.charDB.list
			for i = 1, math.max(#list, #rows) do
				local item, row = list[i], rows[i]
				if not row then
					row = group:Row({ title = "", chevron = true, onClick = function(self) app:Open("detail", self.item) end })
					row.title:SetPoint("LEFT", row, "LEFT", 52, 0)
					row.title:SetWidth(group:GetWidth() - 92)
					local check = UI.IconButton(row, { glyph = "check", size = 26, glyphSize = 20, color = "white", background = "accent", onClick = function()
						row.item.done = not row.item.done
						app:Changed()
					end })
					check:SetPoint("LEFT", row, "LEFT", 14, 0)
					row.check = check
					rows[i] = row
				end
				row.item = item
				row:SetShown(item ~= nil)
				if item then
					row:Set({ title = item.text })
					UI.Paint(row.title, "SetTextColor", item.done and "faint" or "text")
					row.check:SetBack(item.done)
					row.check:SetGlyph(item.done and "check" or "circle")
					UI.Paint(row.check.glyph, "SetVertexColor", item.done and "on" or "sub")
				end
			end
			empty:SetShown(#list == 0)
			group:Layout()
			scroll:Layout()
		end
	end,
	onShow = function() app.Redraw() end, -- every time the screen comes up
})

-- A second screen. app:Open("detail", item) brings it in with a back button.
app:AddScreen("detail", {
	title = "Errand",
	-- after a /reload the phone opens this page again: which errand was it?
	keep = function(item) for i, it in ipairs(app.charDB.list) do if it == item then return i end end end,
	restore = function(i) return app.charDB.list[i] end,
	build = function(body)
		local scroll = UI.Scroll(body)
		body.scroll = scroll
		body.text = scroll:Add(UI.Text(scroll.body, "", { size = 20, weight = "bold", width = body:GetWidth() - 40, lines = 5 }), 12, 20)
		scroll:Add(UI.Button(scroll.body, { text = "Remind me in 5 minutes", onClick = function() app:Remind(body.item, 300) end }), 22)
		scroll:Add(UI.Button(scroll.body, { text = "Share with my group", style = "soft", onClick = function()
			if not IsInGroup() then return app:Alert({ title = "You're not in a group", text = "Join one, and everyone in it with Errands on their phone gets this." }) end
			local ok = app:Send("share", body.item.text, IsInRaid() and "RAID" or "PARTY")
			app:Notify({ title = ok and "Shared" or "Not shared", text = ok and body.item.text or "Try again in a moment.", silent = true })
		end }), 10)
		scroll:Add(UI.Button(scroll.body, { text = "Delete", style = "plain", onClick = function()
			app:Alert({ title = "Delete this errand?", text = body.item.text, buttons = { { "Cancel" }, { "Delete", function() app:Remove(body.item) app:Back() end, danger = true } } })
		end }), 6)
	end,
	onShow = function(body, item)
		body.item = item or body.item
		body.text:SetText(body.item.text)
		body.scroll:Layout()
	end,
})

-- A countdown in the pill at the top of the phone, then a notification. Timers stop by themselves if the app is switched off.
function app:Remind(item, seconds)
	if self.timer then self.timer:Cancel() end
	local ends = GetTime() + seconds
	local function tick()
		local left = math.ceil(ends - GetTime())
		if left > 0 then
			return self:SetLive({ left = "Errand", right = ("%d:%02d"):format(left / 60, left % 60), screen = "detail", arg = item })
		end
		self.timer:Cancel()
		self:ClearLive()
		self:Notify({ title = "Don't forget", text = item.text, screen = "detail", arg = item })
	end
	self.timer = self:Every(1, tick)
	tick()
end
