-- Spicy Kill Streaks: At War. Guild officers declare war on another guild; killing its members
-- earns personal reputation (Scoville, in chilli tiers) and counts towards the guild's kill count
-- for that war (one way: their kills aren't counted); meeting one alerts you. A war ends when an
-- officer ends it, or at its kill goal or end time if it was given one.
--
-- Guild messages ("Z", version, kind, our guild, ...), guild channel only, with guild sharing on:
--   "+"  war declared: enemy guild, kill target (0 = none), end time (0 = none), declared at  (officers)
--   "-"  war ended by an officer: enemy guild                                                (officers)
--   "L"  at login: the wars we know, "name:target:until:at:kills;..." (officers' are taken;
--        anyone's raise the kill counts), answered once by officers with theirs ("R", same format)
--   "K"  a guildmate killed a member of an enemy guild: enemy guild, victim GUID
-- "Officer": the Guild Master or the rank directly below (guild rank index 0 or 1). The sender's
-- addon checks its own rank; receivers turn down "+", "-", "L" or "R" only from someone their
-- guild roster shows below officer (by GUID, sent last from 2.13), and trust it when unsure.
local _, ns = ...
local war = {}
ns.war = war

local function core() return ns.core end
local function log(...)
	local c = ns.core
	if not (c and c.isDebugOn and c.isDebugOn()) then return end
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
	c.debugLog.add("war: " .. table.concat(parts, " "))
end
local function cfg() return ns.core.db().profile.war end

local OFFICER_RANK = 1     -- rank indexes 0 (Guild Master) and 1 count as officers
local SIGHT_EVERY = 120    -- seconds between two alerts for the same player
local SIGHT_GAP = 10       -- seconds between any two alerts (a city full of nameplates)
local SAME_VICTIM = 600    -- seconds: killing the same player again within this earns little
local HISTORY_MAX = 20
local NAME_MAX = 40
war.TIERS = {
	{ name = "Bell Pepper", at = 0 }, { name = "Jalapeño", at = 100 }, { name = "Habanero", at = 400 },
	{ name = "Ghost Pepper", at = 1000 }, { name = "Carolina Reaper", at = 2500 },
}
war.POINTS = { kill = 10, kos = 5, bigGame = 10, again = 2 }
war.DURATIONS = { 0, 1, 3, 7, 14 } -- days (0 = until it's ended)
-- Sounds (the game's own files), on top of the usual kill sounds
war.SOUNDS = {
	declared = 2177534,                          -- War Mode switching on
	kill = 566261,                               -- a sizzle: Scoville for a war kill
	tier = { 1030922, 1030923, 1030924 },        -- war horns, in turn: a new Scoville tier
	goal = 567423,                               -- flag captured: the kill goal is reached
	ended = 2177533,                             -- War Mode switching off: a war is over
}
local hornTurn = 0
-- forced: a preview or the Sound board (plays even with sounds off, muted or snoozed)
function war.play(what, forced)
	if not forced and not cfg().sounds then return end
	local id = war.SOUNDS[what]
	if type(id) == "table" then
		hornTurn = hornTurn % #id + 1
		id = id[hornTurn]
	end
	if not id then return end
	local special = core().special
	special.soundOnce = true
	if forced then pcall(special.playForced, id) else pcall(core().playSound, id) end
	special.soundOnce = false
end

-- Something changed: the At War page (if open) shows it
function war.onChange() if ns.ui and ns.ui.refreshWar then ns.ui.refreshWar() end end

local function usable(value)
	if issecretvalue and issecretvalue(value) then return false end
	return type(value) == "string" and value ~= ""
end

-- A guild name as stored and sent: no escape codes, separators or line breaks, capped
local function cleanGuild(name)
	if not usable(name) then return nil end
	name = strtrim((name:gsub("[|:;\t\r\n]", "")))
	if name == "" then return nil end
	return strsub(name, 1, NAME_MAX)
end
local function guildKey(name)
	local clean = cleanGuild(name)
	return clean and strlower(clean) or nil
end
war.cleanGuild, war.guildKey = cleanGuild, guildKey

-- A player's key: the first name, lower case (family names come and go, see Levels.key)
local function playerKey(name)
	if not usable(name) then return nil end
	local first = strmatch(name, "^([^%s%-]+)")
	return first and strlower(first) or nil
end

local function isPlayerGUID(guid)
	return usable(guid) and #guid <= 40 and guid:match("^Player%-[%w%-]+$") ~= nil
end

-- ---------------------------------------------------------------------------------------------
-- Saved data: our guild's wars (account-wide), and our own reputation (this character)
-- ---------------------------------------------------------------------------------------------
local function ourGuild() return core().special.guildName() end

local function store()
	local guild = ourGuild()
	if not guild then return nil end
	local g = core().db().global
	g.wars = g.wars or {}
	g.wars[guild] = g.wars[guild] or { active = {}, history = {} }
	return g.wars[guild]
end
war.store = store

-- Our Scoville per enemy guild, for this character: by GUID in db.global.warRep (db.char is
-- shared by characters with the same first name). The first character to log in after 2.0.0
-- takes over what was in db.char.
local function rep()
	local guid = core().playerGUID()
	local c = core().db().char
	if type(guid) ~= "string" or guid == "" then
		c.warRep = c.warRep or {}
		return c.warRep
	end
	local g = core().db().global
	g.warRep = g.warRep or {}
	if not g.warRep[guid] then
		g.warRep[guid] = (not c.warRepOwner and c.warRep) or {}
		c.warRepOwner = guid
	end
	return g.warRep[guid]
end
war.rep = rep

function war.tierOf(points)
	local tier, nextTier = war.TIERS[1], nil
	for i, t in ipairs(war.TIERS) do
		if points >= t.at then tier, nextTier = t, war.TIERS[i + 1] end
	end
	return tier, nextTier
end

-- The active war against this guild (by name), or nil
function war.against(guildName)
	local s = store()
	local key = guildKey(guildName)
	return s and key and s.active[key] or nil, key
end

function war.sortedActive()
	local s, out = store(), {}
	for key, w in pairs(s and s.active or {}) do out[#out + 1] = { key = key, war = w } end
	table.sort(out, function(a, b) return (a.war.at or 0) > (b.war.at or 0) end)
	return out
end

-- ---------------------------------------------------------------------------------------------
-- Officers
-- ---------------------------------------------------------------------------------------------
-- A player's whole name, lower case, without the realm ("spicy bubbletea")
local function fullKey(name)
	if not usable(name) then return nil end
	local full = strtrim((name:gsub("%-[^%s%-]+$", "")))
	return full ~= "" and strlower(full) or nil
end
war.fullKey = fullKey

local roster, rosterAt
-- Guild members' rank indexes, read at most every 30 seconds: by whole name (roster.full), and by
-- first name (roster.first: the best rank among everyone with it, for a sender whose name comes
-- without its family name). By whole name first: many characters can share a first name, and
-- keying only by it let a low-ranked alt hide an officer.
-- The game fills the roster only after something asks for it (the Guild window does): ask
function war.requestRoster()
	local ask = (C_GuildInfo and C_GuildInfo.GuildRoster) or rawget(_G, "GuildRoster")
	if type(ask) == "function" then pcall(ask) end
end

local function rosterRanks()
	local now = GetTime()
	if roster and rosterAt and now - rosterAt < 30 then return roster end
	roster, rosterAt = { full = {}, first = {}, guid = {}, count = 0 }, now
	if type(GetNumGuildMembers) ~= "function" or type(GetGuildRosterInfo) ~= "function" then return roster end
	pcall(function()
		for i = 1, GetNumGuildMembers() or 0 do
			local name, _, rankIndex, _, _, _, _, _, _, _, _, _, _, _, _, _, guid = GetGuildRosterInfo(i)
			if type(rankIndex) == "number" then
				if isPlayerGUID(guid) then roster.guid[guid] = rankIndex end
				local full, first = fullKey(name), playerKey(name)
				if full then roster.full[full] = rankIndex; roster.count = roster.count + 1 end
				if first and (roster.first[first] == nil or rankIndex < roster.first[first]) then roster.first[first] = rankIndex end
			end
		end
	end)
	-- (not loaded yet: ask for it, and don't keep the empty one)
	if roster.count == 0 then rosterAt = nil; war.requestRoster() end
	return roster
end
war.forgetRoster = function() roster = nil end

-- true or false; nil when they aren't in the roster we have (it may not be loaded yet).
-- By GUID when the message carries one (names come in several forms, see Levels.key)
function war.isOfficer(name, guid)
	local r = rosterRanks()
	local rank = isPlayerGUID(guid) and r.guid[guid] or nil
	if rank ~= nil then return rank <= OFFICER_RANK end
	rank = r.full[fullKey(name) or ""]
	if rank == nil then rank = r.first[playerKey(name) or ""] end
	if rank == nil then return nil end
	-- (a GUID we didn't find: a name can match someone else, so it can say yes but not no)
	if rank > OFFICER_RANK and isPlayerGUID(guid) then return nil end
	return rank <= OFFICER_RANK
end

function war.iAmOfficer()
	if not ourGuild() then return false end
	local ok, _, _, rankIndex = pcall(GetGuildInfo, "player")
	return ok and type(rankIndex) == "number" and rankIndex <= OFFICER_RANK
end

-- ---------------------------------------------------------------------------------------------
-- Messages
-- ---------------------------------------------------------------------------------------------
local function sharing()
	return cfg().enabled and core().db().profile.sync.shareguild and ourGuild() ~= nil and not core().inPvP()
end

local function send(kind, ...)
	if not sharing() then return end
	local fields = { "Z", core().VERSION, kind, cleanGuild(ourGuild()) or "" }
	for i = 1, select("#", ...) do fields[#fields + 1] = tostring((select(i, ...))) end
	-- (the sender's GUID last, from 2.13: matched in the roster by it)
	local guid = core().playerGUID()
	if isPlayerGUID(guid) then fields[#fields + 1] = guid end
	core().sendAddonMessage(table.concat(fields, "\t"), "GUILD")
end

local function warList()
	-- (as many as fit in one 255-byte message, next to the header and the GUID)
	local items, size = {}, 0
	for _, item in ipairs(war.sortedActive()) do
		local w = item.war
		local one = table.concat({ w.name, w.target or 0, w.untilTime or 0, w.at or 0, w.ours or 0 }, ":")
		if size + #one + 1 > war.LIST_BYTES then break end
		items[#items + 1], size = one, size + #one + 1
	end
	return table.concat(items, ";")
end

function war.sendList(kind)
	send(kind, warList())
end

-- ---------------------------------------------------------------------------------------------
-- Starting and ending wars
-- ---------------------------------------------------------------------------------------------
local function startWar(name, target, untilTime, at, by)
	local s, key = store(), guildKey(name)
	if not s or not key then return nil end
	if not s.active[key] then
		s.active[key] = { name = cleanGuild(name), by = by, at = at or time(), target = target, untilTime = untilTime,
			ours = 0, members = {} }
	end
	return s.active[key]
end

-- A war's top killers: "Bob 30, Ann 22, Cora 15"
function war.topLine(w, count)
	local top = {}
	for who, n in pairs(w.members or {}) do top[#top + 1] = { who = who, n = n } end
	table.sort(top, function(a, b) return a.n > b.n end)
	local parts = {}
	for i = 1, math.min(count or 3, #top) do parts[i] = top[i].who .. " " .. top[i].n end
	return table.concat(parts, ", ")
end

-- How long a war ran, in words ("4 days", "1 day", "5 hours")
function war.lasted(h)
	local secs = math.max(0, (h.ended or 0) - (h.at or 0))
	local days = math.floor(secs / 86400 + 0.5)
	if days >= 1 then return days .. (days == 1 and " day" or " days") end
	local hours = math.max(1, math.floor(secs / 3600 + 0.5))
	return hours .. (hours == 1 and " hour" or " hours")
end

-- The line Post to guild sends
function war.recapLine(h)
	return "{skull} War with " .. h.name .. " is over: " .. (h.ours or 0) .. " kills in " .. war.lasted(h) .. "!"
		.. ((h.top and h.top ~= "") and (" Top: " .. h.top) or "")
end

-- The war is over: into the history, and say so. Officers get a card to post it in guild chat
-- (the game only lets a chat message go out from a click).
local function endWar(key, why)
	local s = store()
	local w = s and s.active[key]
	if not w then return end
	s.active[key] = nil
	local kills, top = w.ours or 0, war.topLine(w, 3)
	-- the recap: the top ten, our share, our Scoville from this war and where it stands now
	local list = {}
	for who, n in pairs(w.members or {}) do list[#list + 1] = { who = who, n = n } end
	table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.who < b.who end)
	local me, myPlace = war.myMemberKey(), nil
	for i, e in ipairs(list) do if e.who == me then myPlace = i end end
	local members = {}
	for i = 1, math.min(10, #list) do members[i] = list[i] end
	local entry = { name = w.name, at = w.at, ended = time(), ours = kills, why = why, top = top,
		target = tonumber(w.target) or 0, members = members, people = #list, me = me, myPlace = myPlace,
		myKills = (w.members or {})[me] or 0, myPoints = w.myPoints or 0, myScoville = rep()[key] or 0 }
	table.insert(s.history, 1, entry)
	while #s.history > HISTORY_MAX do table.remove(s.history) end
	core().chat("The war with " .. w.name .. " is over (" .. why .. "): " .. kills .. " kills."
		.. (top ~= "" and (" Top: " .. top .. ".") or ""))
	if why == "kill goal reached" then
		core().showText("KILL GOAL REACHED!", "rank", 6)
		core().celebrate("rank", 6)
		war.play("goal")
	else
		war.play("ended")
	end
	-- the recap, for everyone (with Post to guild: the game only lets a chat line go out from a click)
	if ns.ui and ns.ui.warRecap then pcall(ns.ui.warRecap, entry) end
	if war.onChange then pcall(war.onChange) end
end
war.endWar = endWar

-- A war's kill target or end time reached?
function war.checkEnds()
	local s = store()
	if not s then return end
	local now = time()
	for key, w in pairs(s.active) do
		local target = tonumber(w.target) or 0
		if target > 0 and (w.ours or 0) >= target then
			endWar(key, "kill goal reached")
		elseif (tonumber(w.untilTime) or 0) > 0 and now >= w.untilTime then
			endWar(key, "time's up")
		end
	end
end

-- An officer declares war (from the page or /sks war): days = 0 for no end time
function war.declare(name, target, days)
	if not ourGuild() then return false, "you're not in a guild" end
	if not war.iAmOfficer() then return false, "only officers can declare war" end
	local clean = cleanGuild(name)
	if not clean then return false, "no guild name" end
	if guildKey(clean) == guildKey(ourGuild()) then return false, "that's your own guild" end
	if war.against(clean) then return false, "already at war with " .. clean end
	target = math.max(0, math.min(9999, math.floor(tonumber(target) or 0)))
	days = math.max(0, math.min(60, math.floor(tonumber(days) or 0)))
	local untilTime = days > 0 and (time() + days * 86400) or 0
	local w = startWar(clean, target, untilTime, time(), UnitName("player"))
	send("+", w.name, target, untilTime, w.at)
	core().showText("AT WAR WITH " .. strupper(w.name) .. "!", "rank", 5)
	war.play("declared")
	if war.onChange then pcall(war.onChange) end
	return true
end

function war.makePeace(name)
	if not war.iAmOfficer() then return false, "only officers can end a war" end
	local w, key = war.against(name)
	if not w then return false, "not at war with " .. tostring(name) end
	send("-", w.name)
	endWar(key, "ended by an officer")
	return true
end

-- ---------------------------------------------------------------------------------------------
-- Seeing players: their guild (remembered by GUID and name), sighting alerts
-- ---------------------------------------------------------------------------------------------
local guildOfGUID, guildOfName, seenCount = {}, {}, 0
local lastAlert, lastAnyAlert = {}, nil

local function unitGuild(unit)
	local ok, guid, name, guild = pcall(function()
		if not UnitExists(unit) or not UnitIsPlayer(unit) then return nil end
		return UnitGUID(unit), UnitName(unit), (GetGuildInfo(unit))
	end)
	if not ok then return nil end
	return (isPlayerGUID(guid) and guid or nil), (usable(name) and name or nil), cleanGuild(guild)
end

function war.note(unit)
	local guid, name, guild = unitGuild(unit)
	if not guild then return nil end
	seenCount = seenCount + 1
	if seenCount > 500 then wipe(guildOfGUID) wipe(guildOfName) seenCount = 0 end
	if guid then guildOfGUID[guid] = guild end
	local key = playerKey(name)
	if key then guildOfName[key] = guild end
	return guid, name, guild
end

function war.guildOf(guid, name)
	return (guid and guildOfGUID[guid]) or guildOfName[playerKey(name) or ""]
end

function war.sight(unit)
	if not cfg().enabled or not cfg().sightings then return end
	local guid, name, guild = war.note(unit)
	if not guild or not war.against(guild) then return end
	local okEnemy, enemy = pcall(UnitCanAttack, "player", unit)
	if not okEnemy or not enemy then return end
	-- (on our own lists: those alerts and reminders win)
	if ns.kos and ((guid and ns.kos.entry(guid)) or ns.kos.dnkFind(guid, name)) then return end
	if not cfg().resting and type(IsResting) == "function" and IsResting() then return end
	local now, key = GetTime(), guid or playerKey(name) or "?"
	if lastAlert[key] and now - lastAlert[key] < SIGHT_EVERY then return end
	if lastAnyAlert and now - lastAnyAlert < SIGHT_GAP then return end
	lastAlert[key], lastAnyAlert = now, now
	local line = "AT WAR: " .. tostring(name or "?") .. " of " .. guild .. " nearby!"
	core().showText(line, "death")
	core().chat(line)
	if cfg().sightsound and ns.kos then ns.kos.playSight(cfg().sightkit) end
end

-- The guild of the enemy player we have targeted (to fill in Declare war), or nil
function war.targetGuild()
	local ok, enemy = pcall(UnitCanAttack, "player", "target")
	if not ok or not enemy then return nil end
	local _, _, guild = unitGuild("target")
	return guild
end

function war.tooltipLine(unit)
	if not cfg().enabled then return nil end
	local _, _, guild = unitGuild(unit)
	if guild and war.against(guild) then return "At war: " .. guild, 1, 0.25, 0.25 end
	return nil
end

-- ---------------------------------------------------------------------------------------------
-- Kills and deaths
-- ---------------------------------------------------------------------------------------------
local lastKilled = {} -- victim GUID -> time() we last got reputation for them

-- A member's name in a war's tally: the full name ("Cora Nado"), without the realm
local function memberKey(who)
	if not usable(who) then return "?" end
	return strtrim(strmatch(who, "^([^%-]+)") or who)
end
local function myMemberKey()
	return memberKey(core().special.myFullName() or UnitName("player"))
end
war.myMemberKey = myMemberKey

local function addKill(w, who)
	w.ours = (w.ours or 0) + 1
	w.members = w.members or {}
	local key = memberKey(who)
	-- (a first name alone joins the one full name it can mean, as on the guild board)
	if not strfind(key, " ", 1, true) then
		local found, n = nil, 0
		for k in pairs(w.members) do
			if strmatch(k, "^([^%s]+)") == key and k ~= key then found, n = k, n + 1 end
		end
		if n == 1 then key = found end
	end
	w.members[key] = (w.members[key] or 0) + 1
end

-- We killed a player (from registerKill; not a duel, test or NPC). Reputation and the guild count.
function war.onKill(victim, guid)
	if not cfg().enabled or core().inPvP() then return end
	local guild = war.guildOf(guid, victim)
	local w, key = war.against(guild)
	if not w then return end
	local now = time()
	local points = war.POINTS.kill
	if guid and lastKilled[guid] and now - lastKilled[guid] < SAME_VICTIM then
		points = war.POINTS.again
	else
		if guid and ns.kos and ns.kos.entry(guid) then points = points + war.POINTS.kos end
		if core().special.bigGameLevel(victim) then points = points + war.POINTS.bigGame end
	end
	if guid then lastKilled[guid] = now end
	local r = rep()
	local before = r[key] or 0
	r[key] = before + points
	addKill(w, myMemberKey())
	core().showText("+" .. points .. " Scoville (" .. w.name .. ")", "kudos", 2)
	war.play("kill")
	local oldTier = war.tierOf(before)
	local newTier = war.tierOf(r[key])
	if newTier ~= oldTier then
		core().showText(strupper(newTier.name) .. "!", "rank", 6)
		core().celebrate("rank", 6)
		war.play("tier")
		core().chat("You've reached |cffff8a4a" .. newTier.name .. "|r in the war against " .. w.name .. "!")
	end
	w.myPoints = (w.myPoints or 0) + points
	core().special.feat("warKill", { guild = w.name, points = points })
	send("K", w.name, guid or "")
	war.checkEnds()
	if war.onChange then pcall(war.onChange) end
end

-- ---------------------------------------------------------------------------------------------
-- Guild messages
-- ---------------------------------------------------------------------------------------------
local seenKills = {} -- victim GUID .. sender -> time(): the same kill reported twice counts once
local replyPending = false

local function number(value, maxValue)
	local n = tonumber(value)
	if not n or n < 0 or n > maxValue then return nil end
	return math.floor(n)
end

-- "name:target:until:at:kills;...": take the wars (if allowed) and raise the kill counts
local function readList(payload, fromOfficer)
	local count = 0
	for item in (payload or ""):gmatch("[^;]+") do
		count = count + 1
		if count > 6 then break end
		local name, target, untilTime, at, ours = strmatch(item, "^([^:]+):(%d+):(%d+):(%d+):(%d+)$")
		name = cleanGuild(core().safeText(name))
		if name then
			local w = war.against(name)
			if not w and fromOfficer then
				w = startWar(name, number(target, 9999) or 0, number(untilTime, 4102444800) or 0, number(at, 4102444800), "an officer")
			end
			if w then
				w.ours = math.max(w.ours or 0, number(ours, 99999) or 0)
			end
		end
	end
end

-- Where the sender's GUID sits in each kind of message (after the fields older versions send)
war.GUID_AT = { ["+"] = 9, ["-"] = 6, L = 6, R = 6, K = 7 }

function war.receive(sender, channel, fields)
	if channel ~= "GUILD" then return end
	if not sharing() then log("ignored from", sender, ": At War or guild sharing is off, or in PvP") return end
	if fields[4] ~= cleanGuild(ourGuild()) then log("ignored from", sender, ": another guild") return end
	local kind = fields[3]
	local guid = fields[war.GUID_AT[kind] or 0]
	local officer = war.isOfficer(sender, guid)
	-- Not in our roster: it may not be loaded yet. Ask for it, and try once more when it comes
	-- (or after ROSTER_WAIT seconds).
	if officer == nil and kind ~= "K" and not fields.retry then
		fields.retry = true
		war.requestRoster()
		war.pending[#war.pending + 1] = { sender = sender, channel = channel, fields = fields }
		C_Timer.After(war.ROSTER_WAIT, war.flushPending)
		return
	end
	-- The sender's addon only lets officers declare; we turn a message down only when our roster
	-- says for sure they aren't one (someone sending war messages by hand). Can't tell: trust it.
	if officer == nil and kind ~= "K" then log(sender, "isn't in our guild roster (" .. rosterRanks().count .. " members read): trusted") end
	officer = officer ~= false
	if (kind == "+" or kind == "-") and not officer then log("ignored", kind, "from", sender, ": not an officer") end
	if kind == "+" then
		if not officer then return end
		local name = cleanGuild(core().safeText(fields[5]))
		if not name or war.against(name) then return end
		startWar(name, number(fields[6], 9999) or 0, number(fields[7], 4102444800) or 0, number(fields[8], 4102444800),
			core().safeText(core().shortName(sender)))
		core().showText("AT WAR WITH " .. strupper(name) .. "!", "rank", 5)
		war.play("declared")
		core().chat((core().safeText(core().shortName(sender)) or "An officer") .. " declared war on " .. name .. "!")
	elseif kind == "-" then
		if not officer then return end
		local _, key = war.against(fields[5])
		if key then endWar(key, "ended by an officer") end
	elseif kind == "L" or kind == "R" then
		readList(fields[5], officer)
		if kind == "L" and war.iAmOfficer() and not replyPending then
			replyPending = true
			C_Timer.After(1 + math.random() * 4, function()
				replyPending = false
				war.sendList("R")
			end)
		end
	elseif kind == "K" then
		local w = war.against(fields[5])
		if not w then return end
		local victim = isPlayerGUID(fields[6]) and fields[6] or "?"
		local seenKey = victim .. "|" .. sender
		if seenKills[seenKey] and time() - seenKills[seenKey] < 10 then return end
		seenKills[seenKey] = time()
		addKill(w, core().safeText(core().shortName(sender)))
	else
		return
	end
	war.checkEnds()
	if war.onChange then pcall(war.onChange) end
end

-- Messages waiting for the roster: try them again (each only once more)
war.ROSTER_WAIT = 5
war.LIST_BYTES = 160
war.pending = {}
function war.flushPending()
	if #war.pending == 0 then return end
	local list = war.pending
	war.pending = {}
	roster = nil
	for _, m in ipairs(list) do pcall(war.receive, m.sender, m.channel, m.fields) end
end

-- ---------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------
local watch = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "PLAYER_ENTERING_WORLD",
	"GUILD_ROSTER_UPDATE" }) do
	pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(_, event, a, b)
	if not (ns.core and ns.core.db()) then return end
	if event == "PLAYER_TARGET_CHANGED" then
		pcall(war.sight, "target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		pcall(war.sight, "mouseover")
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		if usable(a) then pcall(war.sight, a) end
	elseif event == "GUILD_ROSTER_UPDATE" then
		roster = nil
		if #war.pending > 0 then war.flushPending() end
	elseif event == "PLAYER_ENTERING_WORLD" and (a or b) then
		war.requestRoster() -- (loaded by the time anyone's war messages arrive)
		-- login or /reload: wars that ran out while we were away end; tell the guild what we know
		C_Timer.After(20, function()
			if not (ns.core and ns.core.db()) or not cfg().enabled then return end
			pcall(war.checkEnds)
			war.sendList("L")
		end)
	end
end)
