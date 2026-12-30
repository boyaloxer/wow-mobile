-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Net: addon messages for apps. All apps share one game prefix, told apart by app id, and one queue that keeps to the game's limits.
--   app:Send("kind", "text", "PARTY")   app:Send("kind", "text", "WHISPER", "Name")   app:OnMessage("kind", function(text, sender, channel) end)
-- An app that must keep talking to an older addon uses that addon's own prefix instead:
--   app:UsePrefix("OLDPREFIX", function(text, sender, channel) end)   app:SendRaw("OLDPREFIX", text, channel, target)
local _, P = ...
local App, PREFIX, MAX = P.App, "WMOBILE1", 255
local queue, tokens, last, waiting = {}, 8, 0, false
local owners = {} -- prefix -> { app, fn }

local function register(prefix)
	local C = rawget(_G, "C_ChatInfo")
	if C and C.RegisterAddonMessagePrefix then pcall(C.RegisterAddonMessagePrefix, prefix) end
end
P.Watch("DB", function() register(PREFIX) end)

-- about one message a second after a burst of eight, which is what the game lets through
local function pump()
	waiting = false
	local t = GetTime()
	tokens, last = math.min(8, tokens + (t - last)), t
	while queue[1] and tokens >= 1 do
		local m = queue[1]
		local ok, result = pcall(C_ChatInfo.SendAddonMessage, m[1], m[2], m[3], m[4])
		local codes = type(Enum) == "table" and Enum.SendAddonMessageResult
		if ok and codes and (result == codes.AddonMessageThrottle or result == codes.ChannelThrottle) then
			tokens = 0
			break
		end
		tokens = tokens - 1
		table.remove(queue, 1)
		if m[6] then P.Guard(m[5], "message", m[6], ok and result or "error") end
	end
	if queue[1] and not waiting then
		waiting = true
		P.After(1, pump)
	end
end

local CHANNELS = { PARTY = true, RAID = true, GUILD = true, WHISPER = true, INSTANCE_CHAT = true, CHANNEL = true, OFFICER = true }
local function send(prefix, text, channel, target, app, done)
	if not CHANNELS[channel] then return false, "channel" end
	if (channel == "WHISPER" or channel == "CHANNEL") and not target then return false, "target" end
	if #text > MAX then return false, "too long" end
	if #queue >= 60 then return false, "busy" end
	queue[#queue + 1] = { prefix, text, channel, target, app, done }
	if not waiting then pump() end
	return true
end

-- -> true, or false and why: "channel", "target", "too long" (255 with the app's id and the kind), "busy"
function App:Send(kind, text, channel, target)
	kind = tostring(kind)
	if kind:find("\t", 1, true) then error("Send: a kind can't hold a tab", 2) end
	return send(PREFIX, self.id .. "\t" .. kind .. "\t" .. tostring(text or ""), channel, target)
end
function App:OnMessage(kind, fn) self.handlers[kind] = fn end
function App:UsePrefix(prefix, fn)
	if type(prefix) ~= "string" or #prefix > 16 or prefix == PREFIX then error("UsePrefix: 1 to 16 letters", 2) end
	if owners[prefix] and owners[prefix][1] ~= self then return false end
	owners[prefix] = { self, fn }
	register(prefix)
	return true
end
-- done(result), if given: what the game said when it went out. 0 is well, else a number of Enum.SendAddonMessageResult, or "error".
function App:SendRaw(prefix, text, channel, target, done)
	if not owners[prefix] or owners[prefix][1] ~= self then return false, "prefix" end
	return send(prefix, tostring(text), channel, target, self, done)
end

P.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
	prefix, text, sender = P.Readable(prefix), P.Readable(text), P.Readable(sender)
	if not (prefix and text and sender) then return end
	local own = owners[prefix]
	if own then
		if own[1].booted then P.Guard(own[1], "message", own[2], text, sender, channel) end
		return
	end
	if prefix ~= PREFIX then return end
	local id, kind, body = text:match("^([%w_]+)\t([^\t]*)\t(.*)$")
	local app = id and P.apps[id]
	if app and app.booted and app.handlers[kind] then P.Guard(app, "message", app.handlers[kind], body, sender, channel) end
end)
