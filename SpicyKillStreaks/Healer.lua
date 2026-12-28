-- Spicy Kill Streaks: rewards for healers.
-- The combat log is blocked, so the addon can't see heals land. So:
--  * At the end of a battleground, the final scoreboard's healing: our share of our team's, our
--    place on the team, "TOP HEALER!" when we healed the most (profile.dohealer), and records.
--  * A probe for the debug log (/sks debug): what the game lets us read for healing in combat
--    (our casts, our group's health, incoming heals, absorbs) and the "saves" it would count, to
--    find out in game which healer ideas can work.
-- Talks to SpicyKillStreaks.lua through ns.core.
local _, ns = ...

local healer = {}
ns.healer = healer

local function core() return ns.core end
local function S() return ns.core.special end
local function isSecret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function usable(v) return type(v) == "string" and not isSecret(v) and v ~= "" end
local function readable(v) return type(v) == "number" and not isSecret(v) end
local function shown(v) return isSecret(v) and "<secret>" or tostring(v) end
local function log(...)
	local c = ns.core
	if not (c and c.isDebugOn and c.isDebugOn()) then return end
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = shown((select(i, ...))) end
	c.debugLog.add(table.concat(parts, " "))
end

-- ---------------------------------------------------------------------------------------------
-- The end of a match: our healing on the final scoreboard
-- ---------------------------------------------------------------------------------------------
healer.MIN_TEAM = 3      -- players on our team for a place to mean something (not 2v2)
healer.MIN_SHARE = 0.20  -- of the team's healing, for TOP HEALER (a team with no healers doesn't crown a warrior)

-- Our healing against our team's, from the scoreboard rows: { mine, team, share, rank, of } or nil
-- when it can't be read (hidden values, no row of ours, no healing)
function healer.fromRows(rows, isMe)
	local mine, faction
	for _, info in ipairs(rows) do
		if type(info) == "table" and type(info.name) == "string" and not isSecret(info.name) and isMe(info.name) then
			mine, faction = info.healingDone, info.faction
		end
	end
	if not readable(mine) or not readable(faction) or mine <= 0 then return nil end
	local team, of, rank = 0, 0, 1
	for _, info in ipairs(rows) do
		if type(info) == "table" and readable(info.faction) and info.faction == faction then
			local h = info.healingDone
			if not readable(h) then return nil end
			team, of = team + h, of + 1
			if h > mine then rank = rank + 1 end
		end
	end
	if team <= 0 then return nil end
	return { mine = mine, team = team, share = mine / team, rank = rank, of = of }
end

function healer.scoreRows()
	local rows = {}
	local okN, count = pcall(GetNumBattlefieldScores)
	if not (okN and readable(count) and C_PvP and C_PvP.GetScoreInfo) then return rows end
	for i = 1, count do
		local ok, info = pcall(C_PvP.GetScoreInfo, i)
		if ok and type(info) == "table" then rows[#rows + 1] = info end
	end
	return rows
end

-- Is this TOP HEALER?
function healer.isTop(heal)
	return heal ~= nil and heal.rank == 1 and heal.of >= healer.MIN_TEAM and heal.share >= healer.MIN_SHARE
end

-- The match card's line: "38% of your team's (1st of 10)"
function healer.shareText(heal)
	local n = heal.rank
	local suffix = (n % 100 >= 11 and n % 100 <= 13) and "th" or ({ "st", "nd", "rd" })[n % 10] or "th"
	return string.format("%d%% of your team's (%d%s of %d)", math.floor(heal.share * 100 + 0.5), n, suffix, heal.of)
end

-- From SPECIAL.matchEnd, after the scoreboard was read; before the card shows
function healer.onMatch(match, rows)
	local heal = healer.fromRows(rows or healer.scoreRows(), S().isMe)
	match.heal = heal
	if not heal then
		log("healer: no readable healing on the scoreboard for us and our team")
		return
	end
	log("healer: healed", heal.mine, "of the team's", heal.team, string.format("(%.0f%%)", heal.share * 100),
		"- place", heal.rank, "of", heal.of)
	local top = healer.isTop(heal)
	S().feat("heal", { amount = heal.mine, share = heal.share, top = top })
	if not top or not core().db().profile.dohealer then return end
	local p = core().db().profile
	if p.doscreen then core().showText("TOP HEALER!", "rank", 5) end
	if ns.stingers then pcall(ns.stingers.play, p.healset or "stars", 5) end
	core().celebrate("other")
	core().chat("Top healer: " .. healer.shareText(heal) .. ".")
end

-- ---------------------------------------------------------------------------------------------
-- The probe (only with /sks debug on): what can be read for healing, in game
-- ---------------------------------------------------------------------------------------------
healer.SAVE_LOW, healer.SAVE_BACK, healer.SAVE_WITHIN = 0.20, 0.50, 6 -- a "save": under 20%, back over 50% within 6 s

local probe = { units = {}, casts = 0, lastHeal = nil }
healer.probe = probe
local f = CreateFrame("Frame")

-- The group's units (not us), at most 5 of them
function healer.groupUnits()
	local out = {}
	local okR, raid = pcall(IsInRaid)
	local n = 0
	if okR and raid then
		for i = 1, 40 do
			local u = "raid" .. i
			local okE, exists = pcall(UnitExists, u)
			local okP, me = pcall(UnitIsUnit, u, "player")
			if okE and exists == true and not (okP and me == true) then
				out[#out + 1] = u
				n = n + 1
				if n >= 5 then break end
			end
		end
	else
		for i = 1, 4 do
			local u = "party" .. i
			local okE, exists = pcall(UnitExists, u)
			if okE and exists == true then out[#out + 1] = u end
		end
	end
	return out
end

-- One unit: health, max, incoming heals, absorbs; and whether each could be read
function healer.read(unit)
	local function get(fn, ...)
		if type(fn) ~= "function" then return nil, "missing" end
		local ok, v = pcall(fn, ...)
		if not ok then return nil, "error" end
		if v == nil then return nil, "nil" end
		if isSecret(v) then return nil, "secret" end
		return v, "ok"
	end
	local r = {}
	r.hp, r.hpState = get(UnitHealth, unit)
	r.max, r.maxState = get(UnitHealthMax, unit)
	r.inc, r.incState = get(UnitGetIncomingHeals, unit)
	r.abs, r.absState = get(UnitGetTotalAbsorbs, unit)
	r.dead, r.deadState = get(UnitIsDeadOrGhost, unit)
	if readable(r.hp) and readable(r.max) and r.max > 0 then r.pct = r.hp / r.max end
	return r
end

local function where()
	local ok, inInstance, kind = pcall(IsInInstance)
	if not ok then return "?" end
	return inInstance and tostring(kind) or "world"
end

-- A snapshot of everyone in the group: logged at the start of a fight, then only when what can be
-- read changes; with a tally at the end
function healer.sample(force)
	local units = healer.groupUnits()
	local now = GetTime()
	for _, unit in ipairs(units) do
		local r = healer.read(unit)
		local state = r.hpState .. "/" .. r.maxState .. "/" .. r.incState .. "/" .. r.absState .. "/" .. r.deadState
		local u = probe.units[unit] or {}
		probe.units[unit] = u
		u.samples, u.readable = (u.samples or 0) + 1, (u.readable or 0) + (r.pct and 1 or 0)
		u.deadReadable = (u.deadReadable or 0) + (r.deadState == "ok" and 1 or 0)
		-- a teammate dying (when that can be read): with our last cast, to see if "kept alive" could work
		if r.deadState == "ok" then
			if r.dead == true and u.wasAlive then
				local c = probe.lastHeal
				log("heal probe:", unit, "died", c and string.format("- our last cast %.1f s before (%s on %s)", now - c.at, c.spell, c.target) or "")
			end
			u.wasAlive = r.dead ~= true
		end
		if force or u.state ~= state then
			log("heal probe:", where(), unit, "health", r.hpState, "max", r.maxState, "incoming", r.incState,
				"absorbs", r.absState, "dead", r.deadState, r.pct and string.format("(%.0f%%)", r.pct * 100) or "")
			u.state = state
		end
		-- A save, as it would be counted
		if r.pct then
			local okD, dead = pcall(UnitIsDeadOrGhost, unit)
			dead = okD and dead == true
			if dead then
				if u.lowAt then log("heal probe:", unit, "died after dropping low: no save") end
				u.lowAt = nil
			elseif r.pct < healer.SAVE_LOW then
				if not u.lowAt then u.lowAt, u.lowPct = now, r.pct end
				u.lowPct = math.min(u.lowPct or r.pct, r.pct)
			elseif u.lowAt and r.pct >= healer.SAVE_BACK then
				local took = now - u.lowAt
				local heal = probe.lastHeal
				if took <= healer.SAVE_WITHIN then
					log("heal probe: would be a SAVE:", unit, string.format("from %.0f%% to %.0f%% in %.1f s;", u.lowPct * 100, r.pct * 100, took),
						heal and string.format("our last cast %.1f s before (%s on %s)", now - heal.at, heal.spell, heal.target) or "no cast of ours")
				end
				u.lowAt = nil
			elseif u.lowAt and now - u.lowAt > healer.SAVE_WITHIN then
				u.lowAt = nil
			end
		end
	end
	if #units == 0 and force then log("heal probe:", where(), "no group: nothing to read (join a party or a battleground)") end
end

function healer.startProbe()
	if not (core() and core().isDebugOn()) then return end
	probe.units, probe.casts, probe.events, probe.secretEvents = {}, 0, 0, 0
	local okP, myHp = pcall(UnitHealth, "player")
	log("heal probe: fight started in", where(), "- our own health", okP and shown(myHp) or "error")
	healer.sample(true)
	if probe.ticker then probe.ticker:Cancel() end
	pcall(f.RegisterEvent, f, "UNIT_HEALTH") -- (only while probing: it fires for every nameplate)
	probe.ticker = C_Timer.NewTicker(0.5, function() healer.sample(false) end)
end

function healer.stopProbe()
	if probe.ticker then probe.ticker:Cancel() probe.ticker = nil end
	pcall(f.UnregisterEvent, f, "UNIT_HEALTH")
	if not (core() and core().isDebugOn()) then return end
	for unit, u in pairs(probe.units) do
		log("heal probe: fight over:", unit, "health readable in", u.readable or 0, "of", u.samples or 0,
			"samples - dead or alive readable in", u.deadReadable or 0)
	end
	log("heal probe: our casts", probe.casts, "- group UNIT_HEALTH events", probe.events or 0,
		"(" .. (probe.secretEvents or 0) .. " with hidden health)")
end

-- ---------------------------------------------------------------------------------------------
-- In combat: SAVED! and the lifeline streak (profile.dolifeline)
-- Health is hidden in battlegrounds, but who our target is (UnitIsUnit on raidN) and whether a
-- teammate is dead (UnitIsDeadOrGhost) can be read. So: heal a teammate and they're still alive
-- WATCH seconds later = one more for the lifeline streak; a big defensive on them and they live
-- SAVE_WATCH seconds = SAVED!; a teammate we healed dying in that time ends the streak.
-- Spells go by name (C_Spell.GetSpellName): English clients only, for now.
-- ---------------------------------------------------------------------------------------------
healer.WATCH, healer.SAVE_WATCH = 10, 8
-- A teammate counts only if they needed this many heals from us in one watch (their health is hidden,
-- so this is how we tell a fight from a top-up; dispels keep the watch going but aren't heals)
healer.MIN_HEALS = 2
healer.HEALS = {}
for _, n in ipairs({ "Flash of Light", "Holy Light", "Holy Shock", "Word of Glory", "Heal", "Greater Heal", "Lesser Heal",
	"Flash Heal", "Renew", "Power Word: Shield", "Penance", "Binding Heal", "Prayer of Mending", "Holy Word: Serenity",
	"Healing Touch", "Regrowth", "Rejuvenation", "Swiftmend", "Lifebloom", "Nourish", "Healing Wave",
	"Lesser Healing Wave", "Chain Heal", "Riptide", "Earth Shield", "Healing Surge" }) do healer.HEALS[n] = true end
healer.DISPELS = {}
for _, n in ipairs({ "Cleanse", "Purify", "Dispel Magic", "Cure Poison", "Abolish Poison", "Remove Curse", "Cure Disease",
	"Abolish Disease", "Purify Spirit", "Nature's Cure", "Remove Corruption" }) do healer.DISPELS[n] = true end
healer.DEFENSIVES = {}
for _, n in ipairs({ "Blessing of Protection", "Hand of Protection", "Blessing of Sacrifice", "Hand of Sacrifice",
	"Lay on Hands", "Divine Intervention", "Pain Suppression", "Guardian Spirit", "Ironbark", "Life Cocoon",
	"Spirit Link Totem" }) do healer.DEFENSIVES[n] = true end
healer.LIFELINES = { [5] = "LIFELINE!", [10] = "GUARDIAN ANGEL!", [20] = "MIRACLE WORKER!", [30] = "UNTOUCHABLE!" }

local watching = {} -- unit -> { id, save }
healer.watching = watching
healer.REPEAT = 20       -- seconds before the same teammate counts again
healer.countedAt = {}    -- unit -> GetTime() they last counted

healer.streak = 0

function healer.spellName(spellID)
	if not readable(spellID) then return nil end
	local ok, name = pcall(function() return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID) end)
	if ok and type(name) == "string" and not isSecret(name) then return name end
	return nil
end

-- Which group member our target is, without names: "raid3" / "party2" / "player", or nil; and why
function healer.targetMember()
	local okS, self = pcall(UnitIsUnit, "target", "player")
	if okS and not isSecret(self) and self == true then return "player", "ok" end
	local okR, raid = pcall(IsInRaid)
	local prefix, count = (okR and raid) and "raid" or "party", (okR and raid) and 40 or 4
	for i = 1, count do
		local okU, same = pcall(UnitIsUnit, "target", prefix .. i)
		if not okU then return nil, "error" end
		if isSecret(same) then return nil, "secret" end
		if same == true then return prefix .. i, "ok" end
	end
	return nil, "no match"
end

local function isDead(unit)
	local ok, dead = pcall(UnitIsDeadOrGhost, unit)
	if not ok or isSecret(dead) then return nil end
	return dead == true
end

-- A heal or defensive on a teammate: watch them
function healer.track(spell, unit)
	if not (spell and unit and unit ~= "player") or not core().db().profile.dolifeline then return end
	local save = healer.DEFENSIVES[spell]
	local heal = healer.HEALS[spell]
	if not (save or heal or healer.DISPELS[spell]) then return end
	local dead = isDead(unit)
	if dead == true then log("lifeline:", unit, "- dead, not watched"); return end
	if dead == nil then
		-- (log what the game gave, to see why; the watch still runs, and resolve decides)
		local ok, v = pcall(UnitIsDeadOrGhost, unit)
		log("lifeline:", unit, "- dead or alive not readable now:", ok and (isSecret(v) and "<secret>" or tostring(v)) or "error")
	end
	-- One window per watch, from the first heal: healing them again doesn't push it back (a tank
	-- healed all pull long would otherwise count once a pull). A defensive starts its own.
	local w = watching[unit]
	local fresh = not w or (save and not w.save)
	if not w then
		w = {}
		watching[unit] = w
	end
	if fresh then w.id = (w.id or 0) + 1 end
	w.save = w.save or save
	if save then w.saveSpell = spell end
	-- (their name, when the game shows it: in battlegrounds it sometimes hides it)
	local name = healer.castName
	if not usable(name) then
		local okN, tname = pcall(UnitName, "target")
		name = okN and tname or nil
	end
	if usable(name) then w.name = (name:gsub("%-[^%s%-]+$", "")) end
	if heal then w.heals = (w.heals or 0) + 1 elseif healer.DISPELS[spell] then w.dispels = (w.dispels or 0) + 1 end
	for _, t in ipairs({ healer.pull or false, healer.dungeon or false }) do
		if t then
			if heal then t.heals = t.heals + 1 elseif healer.DISPELS[spell] then t.dispels = t.dispels + 1 end
		end
	end
	w.first = w.first or GetTime()
	if not fresh then log("lifeline:", unit, "-", spell, "(" .. (w.heals or 0) .. " heals this watch)") return end
	local id = w.id
	log("lifeline: watching", unit, "for", save and healer.SAVE_WATCH or healer.WATCH, "s (" .. spell .. ")")
	C_Timer.After(save and healer.SAVE_WATCH or healer.WATCH, function() healer.resolve(unit, id) end)
end

-- A teammate's killing blow: if it was someone we're keeping alive (MIN_HEALS heals this watch), it's
-- our assist too (ASSIST!, as SPECIAL.assist). attackerGUID: readable outside battlegrounds, so exact;
-- nil where the game hides who it was (battlegrounds): then any teammate we're healing hard counts,
-- a guess. The usual assist check (our target died) skips a kill this already counted.
healer.ASSIST_GAP = 2
function healer.teammateKill(attackerGUID)
	local sp = S()
	if not (sp.assistsHere and sp.assistsHere()) then return end
	local who
	for unit, w in pairs(watching) do
		if (w.heals or 0) >= healer.MIN_HEALS and isDead(unit) == false then
			if attackerGUID == nil then who = unit; break end
			local ok, guid = pcall(UnitGUID, unit)
			if ok and type(guid) == "string" and not isSecret(guid) and guid == attackerGUID then who = unit; break end
		end
	end
	if not who then return end
	local now = GetTime()
	if sp.assistAt and now - sp.assistAt < healer.ASSIST_GAP then return end -- (already counted)
	log("assist:", who, "got a killing blow while we kept them alive" .. (attackerGUID == nil and " (a guess: the game hides who)" or ""))
	healer.assistAt = now
	healer.runOf(now).assists = healer.runOf(now).assists + 1
	sp.assist(who)
end

-- The watch is over: alive, one more; dead, the streak ends
function healer.resolve(unit, id)
	local w = watching[unit]
	if not w or w.id ~= id then return end -- (healed again since: the later heal decides)
	watching[unit] = nil
	local okE, exists = pcall(UnitExists, unit)
	if not (okE and exists == true) then log("lifeline:", unit, "left the group: not counted"); return end
	local dead = isDead(unit)
	if dead == nil then log("lifeline:", unit, "- can't tell if they're alive: not counted"); return end
	if not dead and not w.save and (w.heals or 0) < healer.MIN_HEALS then
		log("lifeline:", unit, "still alive, but only", w.heals or 0, "heal(s) from us: not counted")
		return
	end
	-- (the same teammate counts again only REPEAT seconds after they last counted)
	local last = healer.countedAt[unit]
	if not dead and not w.save and last and GetTime() - last < healer.REPEAT then
		log("lifeline:", unit, "still alive, but counted", math.floor(GetTime() - last), "s ago: not again yet")
		return
	end
	if not dead then healer.countedAt[unit] = GetTime() end
	log("lifeline:", unit, dead and "died: streak over at " .. healer.streak or ("still alive" .. (w.save and " (a save)" or "") .. ": streak " .. (healer.streak + 1)))
	if dead then healer.lost() else healer.kept(w.save, w) end
end

-- Under SAVED!: who, and with what ("Orcbro - Blessing of Protection"); nil if neither is known
function healer.savedLine(w)
	if not w then return nil end
	local name = type(w.name) == "string" and w.name:gsub("|", "||") or nil
	local spell = type(w.saveSpell) == "string" and w.saveSpell or nil
	if name and spell then return name .. " - " .. spell end
	return name or spell
end

-- under: a smaller white line under the callout (who we saved, and with what)
local function shout(text, level, under)
	local p = core().db().profile
	if p.doscreen then
		core().showText(text, "rank", level)
		if under then core().showText(under, "taunt", level) end
	end
	if ns.stingers then pcall(ns.stingers.play, p.healset or "stars", math.min(level, 5)) end
	core().celebrate("other")
end

function healer.kept(save, w)
	healer.streak = healer.streak + 1
	for _, t in ipairs({ healer.pull or false, healer.dungeon or false }) do
		if t then
			t.kept = t.kept + 1
			if save then t.saves = t.saves + 1 end
		end
	end
	local n = healer.streak
	local run = healer.runOf(w and w.first)
	run.heals = run.heals + (w and w.heals or 0)
	run.dispels = run.dispels + (w and w.dispels or 0)
	if save then run.saves = run.saves + 1 end
	local m = S().match
	if m then m.lifeline = math.max(m.lifeline or 0, n) end
	S().feat("lifeline", { streak = n })
	if save then
		if m then m.saves = (m.saves or 0) + 1 end
		S().feat("save", {})
		shout("SAVED!", 4, healer.savedLine(w))
		return
	end
	local text = healer.LIFELINES[n] or (n > 30 and n % 10 == 0 and ("UNTOUCHABLE x" .. n))
	if text then healer.lifelineCallout(text, n, run) end
end

-- After a fight (a pull, a skirmish): a small, quiet summary on the card, once the last watches
-- have had their say. Only when someone was kept alive in it. The pull's numbers, from
-- healer.track and healer.kept, while healer.pull is set (from PLAYER_REGEN_DISABLED).
healer.PULL_WAIT = 11 -- seconds after the fight (WATCH, and a moment)
function healer.pullStart()
	if not healer.pull then healer.pull = { heals = 0, dispels = 0, kept = 0, saves = 0 } end
	healer.pullToken = (healer.pullToken or 0) + 1 -- (a summary waiting from before is off)
end
function healer.pullEnd()
	if not healer.pull then return end
	local token = healer.pullToken
	C_Timer.After(healer.PULL_WAIT, function()
		if healer.pullToken ~= token then return end
		local okC, fighting = pcall(InCombatLockdown)
		if okC and fighting == true then return end
		healer.pullSummary()
	end)
end
function healer.pullLines(pull)
	local lines = {}
	local function count(k, one, many) return k .. " " .. (k == 1 and one or many) end
	lines[1] = "Kept teammates alive " .. pull.kept .. (pull.kept == 1 and " time" or " times")
	local parts = {}
	if pull.heals > 0 then parts[#parts + 1] = count(pull.heals, "heal", "heals") end
	if pull.dispels > 0 then parts[#parts + 1] = count(pull.dispels, "dispel", "dispels") end
	if #parts > 0 then lines[#lines + 1] = table.concat(parts, " and ") end
	if pull.saves > 0 then lines[#lines + 1] = count(pull.saves, "save", "saves") end
	-- (the streak, when it goes back further than this fight)
	local n = healer.streak
	if n > pull.kept then lines[#lines + 1] = n .. " in a row without losing anyone" end
	return lines
end
-- Its title: the next of these, in turn
healer.PULL_TITLES = {
	"WELL HEALED", "NICE JOB", "PATCHED UP", "TOP NOTCH TRIAGE", "STILL STANDING", "DOCTOR'S ORDERS",
	"BANDAGED AND BACK", "STEADY HANDS", "CLEAN BILL OF HEALTH", "GOOD AS NEW", "MEDIC!", "NOT ON MY WATCH",
}
function healer.nextTitle()
	healer.titleAt = (healer.titleAt or math.random(#healer.PULL_TITLES)) % #healer.PULL_TITLES + 1
	return healer.PULL_TITLES[healer.titleAt]
end
function healer.pullSummary(preview)
	local pull = healer.pull
	healer.pull = nil
	if not pull or pull.kept == 0 then return end
	healer.lifelineCallout(healer.nextTitle(), 1, nil, preview, true, healer.pullLines(pull))
end

-- ---------------------------------------------------------------------------------------------
-- A whole dungeon without a death: EVERYONE MADE IT, when the game says it's done (a dungeon
-- finder run's reward, a scenario, a keystone). Deaths: the group checked every second inside.
-- healer.dungeon: { id, heals, dispels, kept, saves, deaths, started }
-- ---------------------------------------------------------------------------------------------
healer.DUNGEON_EVENTS = { "LFG_COMPLETION_REWARD", "SCENARIO_COMPLETED", "CHALLENGE_MODE_COMPLETED" }
local function instanceNow()
	local okI, inside, kind = pcall(IsInInstance)
	if not (okI and inside and kind == "party") then return nil end
	local okG, _, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
	return okG and id or 0
end
local deadBefore = {}
function healer.checkDeaths()
	local d = healer.dungeon
	if not d then return end
	for _, unit in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
		local dead = isDead(unit)
		local okE, exists = pcall(UnitExists, unit)
		if okE and exists == true and dead ~= nil then
			if dead and not deadBefore[unit] then
				d.deaths = d.deaths + 1
				log("dungeon:", unit, "died (" .. d.deaths .. " deaths this run)")
			end
			deadBefore[unit] = dead
		end
	end
end
function healer.zoneCheck()
	local id = instanceNow()
	if healer.deathTicker then healer.deathTicker:Cancel(); healer.deathTicker = nil end
	if not id then return end
	if not healer.dungeon or healer.dungeon.id ~= id then
		healer.dungeon = { id = id, heals = 0, dispels = 0, kept = 0, saves = 0, deaths = 0, started = GetTime() }
		wipe(deadBefore)
		log("dungeon: a new run (instance", tostring(id) .. ")")
	end
	healer.deathTicker = C_Timer.NewTicker(1, healer.checkDeaths)
end
function healer.dungeonDone(event, preview)
	local d = healer.dungeon
	if preview then d = { heals = 182, dispels = 9, kept = 41, saves = 2, deaths = 0, started = GetTime() - 1680 } end
	if not d then return end
	healer.checkDeaths()
	log("dungeon: done (" .. tostring(event) .. "),", d.deaths, "deaths,", d.kept, "kept alive")
	if not preview then healer.dungeon = nil end
	if d.deaths > 0 or d.kept == 0 or not core().db().profile.dolifeline then return end
	local lines = { "Not one death, start to finish" }
	for _, line in ipairs(healer.pullLines({ kept = d.kept, heals = d.heals, dispels = d.dispels, saves = d.saves })) do
		lines[#lines + 1] = line
	end
	local secs = GetTime() - (d.started or GetTime())
	if secs >= 60 then lines[#lines + 1] = string.format("%d:%02d of dungeon", secs / 60, secs % 60) end
	healer.lifelineCallout("EVERYONE MADE IT", 10, nil, preview, false, lines, true)
end

-- The streak so far, for the lifeline card's lines: heals and dispels on the teammates who counted,
-- saves, assists, and when it started (the first heal of its first teammate)
function healer.runOf(started)
	local run = healer.run
	if not run then
		run = { heals = 0, dispels = 0, saves = 0, assists = 0, started = started or GetTime() }
		healer.run = run
	end
	return run
end

-- What the streak was, as the card's "+" lines
function healer.runLines(n, run)
	local lines = {}
	local function add(text) lines[#lines + 1] = text end
	local function count(k, one, many) return k .. " " .. (k == 1 and one or many) end
	add("Kept teammates alive " .. n .. (n == 1 and " time" or " times"))
	if run then
		local parts = {}
		if (run.heals or 0) > 0 then parts[#parts + 1] = count(run.heals, "heal", "heals") end
		if (run.dispels or 0) > 0 then parts[#parts + 1] = count(run.dispels, "dispel", "dispels") end
		if #parts > 0 then add(table.concat(parts, " and ")) end
		if (run.saves or 0) > 0 then add(count(run.saves, "save", "saves")) end
		if (run.assists or 0) > 0 then add(count(run.assists, "assist", "assists")) end
		local secs = run.started and math.floor(GetTime() - run.started) or 0
		if secs >= 30 then add(string.format("%d:%02d without losing anyone", math.floor(secs / 60), secs % 60)) end
	end
	return lines
end

-- The lifeline card: the callout in blue at the left or right of the screen (profile.healside),
-- sliding in from that edge, with what the streak was under it in smaller "+" lines
healer.CARD_COLOR = { 0.4, 0.75, 1 }
healer.CARD_LIFE, healer.CARD_IN, healer.CARD_OUT = 5, 0.35, 0.8
healer.SMALL_LIFE = 3
healer.CARD_SLIDE = 70
healer.CARD_MAX = 5
function healer.cardFrame()
	if healer.card then return healer.card end
	local f = CreateFrame("Frame", "SpicyKillStreaksLifeline", UIParent)
	f:SetSize(380, 190)
	f:SetFrameStrata("HIGH")
	f:Hide()
	f.title = f:CreateFontString(nil, "OVERLAY")
	f.lines = {}
	for i = 1, healer.CARD_MAX do f.lines[i] = f:CreateFontString(nil, "OVERLAY") end
	f:SetScript("OnUpdate", function(self, dt) healer.cardStep(self, dt) end)
	-- (moving it: healer.unlock shows it with this behind, to drag; right-click to finish)
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints()
	f.bg:SetColorTexture(0.25, 0.55, 0.9, 0.25)
	f.bg:Hide()
	f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, 6)
	f.hint:SetText("Drag to move - right-click when done")
	f.hint:Hide()
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint(1)
		if point then core().db().profile.healpoint = { point, rel or point, x, y } end
	end)
	f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then healer.unlock(false) end end)
	healer.card = f
	return f
end

-- Where the card sits once slid in: where the player put it (profile.healpoint), or halfway
-- between the middle of the screen and its edge on our side. off: the slide, outwards.
function healer.placeCard(f, off)
	local pt = core().db().profile.healpoint
	local out = f.side == "left" and -1 or 1
	f:ClearAllPoints()
	if type(pt) == "table" and pt[1] then
		f:SetPoint(pt[1], UIParent, pt[2] or pt[1], (tonumber(pt[3]) or 0) + out * (off or 0), tonumber(pt[4]) or 0)
	else
		local w = UIParent:GetWidth() or 1920
		f:SetPoint("CENTER", UIParent, "CENTER", out * (w / 4 + (off or 0)), 60)
	end
end

-- Moving the card: shown with sample lines and a backdrop, held still until right-clicked or
-- unlocked again (the Healers page's Move button)
function healer.unlock(on)
	local f = healer.cardFrame()
	if on then
		healer.lifelineCallout("GUARDIAN ANGEL!", 10, healer.sampleRun(10), true, true)
		f.moving = true
		f.bg:Show()
		f.hint:Show()
		f:EnableMouse(true)
		f:SetAlpha(1)
		healer.placeCard(f, 0)
	else
		f.moving = false
		f.bg:Hide()
		f.hint:Hide()
		f:EnableMouse(false)
		f:Hide()
	end
end

function healer.resetCard()
	core().db().profile.healpoint = nil
	local f = healer.card
	if f and f:IsShown() then healer.placeCard(f, 0) end
end

function healer.sampleRun(n)
	return { heals = n * 3 + 2, dispels = 4, saves = 1, assists = 2, started = GetTime() - n * 38 }
end

local function cardFont(fs, size)
	fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "THICKOUTLINE")
	local fx = core().db().profile.fx or {}
	local path = S().fontPath and S().fontPath(fx.font)
	if path then pcall(fs.SetFont, fs, path, size, "THICKOUTLINE") end
end

function healer.cardStep(f, dt)
	if f.moving then return end
	f.t = (f.t or 0) + (dt or 0)
	local t = f.t
	local life = f.life or healer.CARD_LIFE
	if t >= life then f:Hide(); return end
	local x = math.min(t / healer.CARD_IN, 1)
	local ease = 1 - (1 - x) * (1 - x) * (1 - x)
	local alpha = x
	if t > life - healer.CARD_OUT then alpha = (life - t) / healer.CARD_OUT end
	healer.placeCard(f, (1 - ease) * healer.CARD_SLIDE)
	f:SetAlpha(math.max(alpha, 0))
end

-- small: these lines instead of the run's, smaller (the after-fight summary), unless big
function healer.lifelineCallout(text, n, run, preview, still, small, big)
	local p = core().db().profile
	if ns.stingers and not still then pcall(ns.stingers.play, p.healset or "stars", n >= 20 and 5 or (n >= 10 and 4 or 3), preview) end
	if not p.doscreen and not preview then return end
	if S().quietScreen and S().quietScreen() and not preview then return end
	local f = healer.cardFrame()
	local right = (p.healside or "right") ~= "left"
	local scale = (p.fx and p.fx.scale) or 1
	local c = healer.CARD_COLOR
	local just, point = right and "RIGHT" or "LEFT", right and "TOPRIGHT" or "TOPLEFT"
	cardFont(f.title, ((small and not big) and 22 or (n >= 10 and 40 or 34)) * scale)
	f.title:SetTextColor(c[1], c[2], c[3])
	f.title:SetJustifyH(just)
	f.title:ClearAllPoints()
	f.title:SetPoint(point, f, point, 0, 0)
	f.title:SetText(text)
	-- Modern (a style other than the Original): a soft blue glow behind the title
	local modern = ns.ui and ns.ui.theme and ns.ui.theme() == "spicy" and not (ns.ui.kit and ns.ui.kit.plain and ns.ui.kit.plain())
	if modern and not f.aura then
		f.aura = f:CreateTexture(nil, "BACKGROUND", nil, -2)
		f.aura:SetTexture("Interface\\AddOns\\SpicyKillStreaks\\Media\\Heat\\glow")
		f.aura:SetBlendMode("ADD")
	end
	if f.aura then
		f.aura:SetShown(modern and true or false)
		f.aura:ClearAllPoints()
		f.aura:SetPoint("CENTER", f.title, right and "RIGHT" or "LEFT", right and -90 or 90, -2)
		f.aura:SetSize(320, 110)
		f.aura:SetVertexColor(c[1], c[2], c[3], 0.4)
	end
	local plus = string.format("|cff%02x%02x%02x+|r ", c[1] * 255, c[2] * 255, c[3] * 255)
	local lines, prev = small or healer.runLines(n, run), f.title
	for i, fs in ipairs(f.lines) do
		local line = lines[i]
		fs:ClearAllPoints()
		if line then
			cardFont(fs, ((small and not big) and 13 or 15) * scale)
			fs:SetTextColor(0.85, 0.93, 1)
			fs:SetJustifyH(just)
			fs:SetPoint(point, prev, right and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, i == 1 and -6 or -3)
			fs:SetText(plus .. line)
			fs:Show()
			prev = fs
		else
			fs:Hide()
		end
	end
	-- (as wide as its text, so halfway out means the text's middle is halfway out)
	local okW, width = pcall(f.title.GetStringWidth, f.title)
	width = okW and tonumber(width) or 0
	for i, fs in ipairs(f.lines) do
		if lines[i] then
			local ok, lw = pcall(fs.GetStringWidth, fs)
			if ok and tonumber(lw) and lw > width then width = lw end
		end
	end
	f:SetWidth(math.max(width + 8, 160))
	f:SetHeight(f.moving and 210 or 190)
	f.side = right and "right" or "left"
	if f.moving then healer.placeCard(f, 0); f:Show(); return end -- (being moved: stays put)
	f.life = (small and not big) and healer.SMALL_LIFE or healer.CARD_LIFE
	f.t = 0
	healer.cardStep(f, 0)
	f:Show()
end

-- The settings page's previews: the callout, nothing counted
function healer.preview(what)
	if what == "save" then shout("SAVED!", 4, healer.savedLine({ name = "Orcbro", saveSpell = "Blessing of Protection" }))
	elseif what == "top" then shout("TOP HEALER!", 5)
	else
		local n = tonumber(what) or 5
		healer.lifelineCallout(healer.LIFELINES[n] or "LIFELINE!", n, healer.sampleRun(n), true)
	end
end

function healer.lost()
	local n = healer.streak
	healer.streak = 0
	healer.run = nil
	healer.countedAt = {}
	if healer.pull then healer.pull.lost = true end
	if n >= 5 then core().chat("Lifeline streak over at " .. n .. ": a teammate you healed died.") end
end

-- Our casts: track heals, and (with /sks debug) log what can be read
-- UNIT_SPELLCAST_SENT names who the spell goes to, also for mouseover and party-frame casts
-- (when the game lets us read it): kept by cast for the SUCCEEDED that follows
healer.sentTo = {}
function healer.onSent(unit, target, castGUID)
	if unit ~= "player" or not usable(target) or not usable(castGUID) then return end
	local sent = healer.sentTo
	sent[castGUID] = target
	sent[#sent + 1] = castGUID
	if #sent > 10 then sent[table.remove(sent, 1)] = nil end
end

-- The group member with this name (with or without the realm or family name), or nil
function healer.memberByName(name)
	if not usable(name) then return nil end
	local want = strlower((name:gsub("%-.*$", "")))
	local wantFirst = strmatch(want, "^(%S+)")
	local okR, raid = pcall(IsInRaid)
	local prefix, count = (okR and raid) and "raid" or "party", (okR and raid) and 40 or 4
	local byFirst
	for i = 1, count do
		local unit = prefix .. i
		local ok, n = pcall(UnitName, unit)
		if ok and usable(n) then
			local have = strlower((n:gsub("%-.*$", "")))
			if have == want then return unit end
			if strmatch(have, "^(%S+)") == wantFirst then byFirst = byFirst or unit end
		end
	end
	return byFirst
end

function healer.onCast(unit, castGUID, spellID)
	if unit ~= "player" then return end
	local spell = healer.spellName(spellID)
	local sentName = usable(castGUID) and healer.sentTo[castGUID] or nil
	local member, how = nil, "no match"
	if sentName then
		local okS, me = pcall(UnitName, "player")
		if okS and usable(me) and strlower(me) == strlower((sentName:gsub("%-.*$", ""))) then
			member, how = "player", "ok (sent)"
		else
			member = healer.memberByName(sentName)
			how = member and "ok (sent)" or "no match"
		end
	end
	if not member then member, how = healer.targetMember() end
	healer.castName = sentName
	pcall(healer.track, spell, member)
	healer.castName = nil
	if not core().isDebugOn() then return end
	local okT, target = pcall(UnitName, "target")
	local okF, friend = pcall(UnitIsFriend, "player", "target")
	local tname = okT and target ~= nil and shown(target) or "none"
	probe.casts = (probe.casts or 0) + 1
	probe.lastHeal = { at = GetTime(), spell = spell or tostring(spellID), target = tname }
	if InCombatLockdown() then
		log("heal probe: cast", spell or "?", "(id " .. shown(spellID) .. ") on", tname, okF and friend == true and "(friendly)" or "",
			"- group member:", member or "none", "(" .. how .. ")")
	end
end

-- UNIT_HEALTH for our group: does it come, and is the health readable?
function healer.onHealth(unit)
	if not probe.ticker or type(unit) ~= "string" or isSecret(unit) then return end
	if not (unit:match("^party%d") or unit:match("^raid%d")) then return end
	probe.events = (probe.events or 0) + 1
	local ok, hp = pcall(UnitHealth, unit)
	if not ok or isSecret(hp) then probe.secretEvents = (probe.secretEvents or 0) + 1 end
end

-- /sks healprobe: a snapshot now (in or out of combat)
function healer.snapshot()
	log("heal probe: snapshot in", where(), "- in combat:", InCombatLockdown() and "yes" or "no")
	healer.sample(true)
end

f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
for _, event in ipairs(healer.DUNGEON_EVENTS) do pcall(f.RegisterEvent, f, event) end
pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")
pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SENT", "player")
f:SetScript("OnEvent", function(_, event, ...)
	if not (ns.core and ns.core.db and ns.core.db()) then return end
	if event == "PLAYER_REGEN_DISABLED" then
		healer.startProbe()
		healer.pullStart()
	elseif event == "PLAYER_REGEN_ENABLED" then
		healer.stopProbe()
		healer.pullEnd()
	elseif event == "ZONE_CHANGED_NEW_AREA" then
		healer.streak, healer.run, healer.pull = 0, nil, nil
		wipe(watching)
		healer.countedAt = {}
	elseif event == "PLAYER_ENTERING_WORLD" then
		healer.zoneCheck()
	elseif healer.DUNGEON_EVENTS[1] == event or healer.DUNGEON_EVENTS[2] == event or healer.DUNGEON_EVENTS[3] == event then
		healer.dungeonDone(event)
	elseif event == "UNIT_SPELLCAST_SENT" then
		pcall(healer.onSent, ...)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		pcall(healer.onCast, ...)
	elseif event == "UNIT_HEALTH" then
		pcall(healer.onHealth, ...)
	end
end)
