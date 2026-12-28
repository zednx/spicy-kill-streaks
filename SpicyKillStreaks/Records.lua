-- Spicy Kill Streaks: personal records (the Records page). All-time bests per character, kept
-- by GUID in db.global.records (db.char is shared by characters with the same first name).
-- Fed by SPECIAL.feat (SpicyKillStreaks.lua): kills, deaths, kudos, help.
local _, ns = ...
local records = {}
ns.records = records

local function core() return ns.core end
local function S() return ns.core.special end

local VICTIMS_MAX = 300 -- players remembered per character for "most killed" / "killed you most"
local ANNOUNCE_FROM = 3  -- a new best streak below this isn't worth a callout

local function zone()
	local ok, z = pcall(GetRealZoneText)
	if ok and type(z) == "string" and z ~= "" then return z end
	return nil
end

local function today() return date("%Y-%m-%d") end

-- This character's records (nil before login gives us a GUID)
function records.mine()
	local guid = core().playerGUID()
	if type(guid) ~= "string" or guid == "" then return nil end
	local g = core().db().global
	g.records = g.records or {}
	local r = g.records[guid]
	if not r then
		r = { since = time(), victims = {}, killers = {}, fresh = {} }
		g.records[guid] = r
	end
	r.victims, r.killers, r.fresh = r.victims or {}, r.killers or {}, r.fresh or {}
	return r
end

-- Count a name in a list, dropping the smallest when it's full
local function tally(list, name)
	if type(name) ~= "string" or name == "" or name == "Unknown" then return end
	name = strmatch(name, "^([^%-]+)") or name
	if not list[name] then
		local n, smallest, smallKey = 0, math.huge, nil
		for k, v in pairs(list) do
			n = n + 1
			if v < smallest then smallest, smallKey = v, k end
		end
		if n >= VICTIMS_MAX and smallKey then list[smallKey] = nil end
	end
	list[name] = (list[name] or 0) + 1
end

-- A best: { v, at, where }. Returns true when it was beaten.
local function best(r, key, value, extra)
	local old = r[key]
	if old and (old.v or 0) >= value then return false end
	r[key] = { v = value, at = time(), where = zone() }
	if extra then for k, v in pairs(extra) do r[key][k] = v end end
	return true, old and old.v or 0
end

local function count(r, key)
	local c = r[key] or { v = 0 }
	c.v, c.at = (c.v or 0) + 1, time()
	r[key] = c
end

-- "NEW RECORD!": a callout once a best is beaten, and its tile gold until the page is seen
local function newRecord(r, key, what)
	r.fresh[key] = true
	if core().db().profile.doscreen then core().showText("NEW RECORD: " .. what .. "!", "rank", 5) end
	core().chat("New record: " .. what .. ".")
	if ns.ui and ns.ui.refreshRecords then pcall(ns.ui.refreshRecords) end
end

function records.on(name, data)
	local r = records.mine()
	if not r then return end
	if name == "kill" or name == "gank" then
		tally(r.victims, data.victim)
		-- (a callout once: the first kill past the best as it was when the day or streak began)
		local day = today()
		if r.todayDay ~= day then r.todayDay, r.todayKills, r.dayStartBest = day, 0, (r.dayKills and r.dayKills.v or 0) end
		r.todayKills = (r.todayKills or 0) + 1
		best(r, "dayKills", r.todayKills)
		local was = r.dayStartBest or 0
		if was >= ANNOUNCE_FROM and r.todayKills == was + 1 then newRecord(r, "dayKills", "most kills in a day") end
		if name == "gank" then return end
		if (data.streak or 0) <= 1 then r.streakStartBest = r.streak and r.streak.v or 0 end
		best(r, "streak", data.streak or 0)
		was = r.streakStartBest or 0
		if was >= ANNOUNCE_FROM and data.streak == was + 1 then newRecord(r, "streak", "best kill streak") end
		local beat, before
		if (data.multi or 0) > 0 then
			beat, before = best(r, "multi", data.multi)
			if beat and before > 0 then newRecord(r, "multi", "biggest multikill") end
		end
		if data.bigGame and data.bigGame ~= -1 then
			best(r, "bigGame", data.bigGame, { mine = data.myLevel })
		end
		if data.grudge == "nemesis" then count(r, "nemeses") end
		if data.grudge then count(r, "grudges") end
		if data.avenged then count(r, "avenged") end
	elseif name == "death" then
		best(r, "deathStreak", data.streak or 0)
		tally(r.killers, data.killer)
	elseif name == "heal" then
		-- (a match's healing, from the final scoreboard: Healer.lua)
		if type(data.amount) == "number" then
			local beat, before = best(r, "healMatch", math.floor(data.amount))
			if beat and before > 0 then
				r.fresh.healMatch = true
				core().chat("New record: most healing in a match.")
			end
		end
		if data.top then count(r, "topHealer") end
	elseif name == "lifeline" then
		local beat, before = best(r, "lifeline", data.streak or 0)
		if beat and before >= 5 and data.streak == before + 1 then
			r.fresh.lifeline = true
			core().chat("New record: best lifeline streak.")
		end
	elseif name == "save" then
		count(r, "saves")
	elseif name == "teamCombo" then
		-- (a team combo with the party: Combo.lua)
		local beat, before = best(r, "teamCombo", data.n or 0)
		if beat and before >= 2 then
			r.fresh.teamCombo = true
			core().chat("New record: biggest team combo.")
		end
	elseif name == "kudosGot" then
		best(r, "kudosOne", data.count or 0, { deed = data.deed })
	end
end

-- The top name in a tally: name, count
function records.top(list)
	local name, n = nil, 0
	for k, v in pairs(list or {}) do
		if v > n or (v == n and name and k < name) then name, n = k, v end
	end
	return name, n
end

-- The Records page has been seen: the gold marks go
function records.seen()
	local r = records.mine()
	if r then r.fresh = {} end
end
