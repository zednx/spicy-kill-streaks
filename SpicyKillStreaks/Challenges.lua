-- Spicy Kill Streaks: daily and weekly challenges (the Challenges page).
-- Three of each, picked from POOL by the date (UTC), so everyone with the same features on gets
-- the same ones and nothing has to be sent around. Progress is kept per character by GUID in
-- db.global.challenges. Fed by SPECIAL.feat (SpicyKillStreaks.lua). Finishing one: a callout, a
-- card, a loot jingle, and (if sharing) a "C" message so party, guild and friends see a small line.
local _, ns = ...
local challenges = {}
ns.challenges = challenges

local function core() return ns.core end
local function P() return ns.core.db().profile end

local PER_SET = 3
local DAY = 86400
local TUESDAY = 5 -- days from 1 Jan 1970 (a Thursday) to the first Tuesday: weeks start on Tuesdays

-- needs: the feature it uses must be on. max: progress is the best value seen (a streak), not a count.
local function on(t, key) return function() local p = P() return (t and p[t] or p)[key] and true or false end end
local function atWar() return ns.war and #ns.war.sortedActive() > 0 or false end
local function kill(data) return 1 end
challenges.POOL = {
	daily = {
		{ id = "d_kills5", text = "Get 5 killing blows", n = 5, on = { kill = kill, gank = kill } },
		{ id = "d_kills10", text = "Get 10 killing blows", n = 10, on = { kill = kill, gank = kill } },
		{ id = "d_streak3", text = "Reach a 3 kill streak", n = 3, max = true, on = { kill = function(d) return d.streak end } },
		{ id = "d_streak5", text = "Reach a 5 kill streak", n = 5, max = true, on = { kill = function(d) return d.streak end } },
		{ id = "d_double", text = "Get a double kill", n = 1, on = { kill = function(d) return (d.multi or 0) > 0 and 1 or 0 end } },
		{ id = "d_biggame", text = "Take down a player 10+ levels above you", n = 1, needs = on(nil, "dobiggame"),
			on = { kill = function(d) return d.bigGame and 1 or 0 end } },
		{ id = "d_retri", text = "Get a Retribution", n = 1, on = { kill = function(d) return d.retribution and 1 or 0 end } },
		{ id = "d_bg3", text = "Get 3 killing blows in a battleground", n = 3, on = { kill = function(d) return d.pvp and 1 or 0 end } },
		{ id = "d_flag", text = "Capture a flag", n = 1, on = { flag = kill } },
		{ id = "d_duel2", text = "Win 2 duels", n = 2, on = { duel = kill } },
		{ id = "d_kudos3", text = "Give 3 kudos to friends", n = 3, needs = on("kudos", "give"), on = { kudosGiven = kill } },
		{ id = "d_gotkudos", text = "Get 5 kudos from friends", n = 5, needs = on("kudos", "give"), on = { kudosGot = kill } },
		{ id = "d_help", text = "Answer a call for help", n = 1, needs = on("aid", "enabled"), on = { help = kill } },
		{ id = "d_grudge", text = "Settle a grudge on your KOS list", n = 1, needs = on("kos", "enabled"),
			on = { kill = function(d) return d.grudge and 1 or 0 end } },
		{ id = "d_war2", text = "Get 2 kills in a guild war", n = 2, needs = atWar, on = { warKill = kill } },
	},
	weekly = {
		{ id = "w_kills25", text = "25 killing blows", n = 25, on = { kill = kill, gank = kill } },
		{ id = "w_kills50", text = "50 killing blows", n = 50, on = { kill = kill, gank = kill } },
		{ id = "w_streak7", text = "Reach a 7 kill streak", n = 7, max = true, on = { kill = function(d) return d.streak end } },
		{ id = "w_multi3", text = "Get 3 multikills", n = 3, on = { kill = function(d) return (d.multi or 0) > 0 and 1 or 0 end } },
		{ id = "w_bg10", text = "10 killing blows in battlegrounds", n = 10, on = { kill = function(d) return d.pvp and 1 or 0 end } },
		{ id = "w_kudos10", text = "Give 10 kudos to friends", n = 10, needs = on("kudos", "give"), on = { kudosGiven = kill } },
		{ id = "w_avenge", text = "Avenge a friend who asked for help", n = 1, needs = on("aid", "enabled"),
			on = { kill = function(d) return d.avenged and 1 or 0 end } },
		{ id = "w_nemesis", text = "Slay a nemesis", n = 1, needs = on("kos", "enabled"),
			on = { kill = function(d) return d.grudge == "nemesis" and 1 or 0 end } },
		{ id = "w_biggame3", text = "Take down 3 players 10+ levels above you", n = 3, needs = on(nil, "dobiggame"),
			on = { kill = function(d) return d.bigGame and 1 or 0 end } },
		{ id = "w_duel5", text = "Win 5 duels", n = 5, on = { duel = kill } },
		{ id = "w_war15", text = "15 kills in a guild war", n = 15, needs = atWar, on = { warKill = kill } },
		{ id = "w_combo4", text = "Land a TEAM COMBO x4 with your party", n = 4, max = true, needs = on("combo", "enabled"),
			on = { teamCombo = function(d) return d.n end } },
	},
}
local byId = {}
for _, list in pairs(challenges.POOL) do for _, c in ipairs(list) do byId[c.id] = c end end
challenges.byId = byId

-- The day and week numbers (UTC), and seconds until each resets
function challenges.dayNumber() return math.floor(time() / DAY) end
function challenges.weekNumber() return math.floor((challenges.dayNumber() - TUESDAY) / 7) end
function challenges.untilDaily() return DAY - (time() % DAY) end
function challenges.untilWeekly()
	local days = challenges.dayNumber() - TUESDAY
	return (7 - (days % 7)) * DAY - (time() % DAY)
end

-- The same order for everyone on the same day: a shuffle seeded by the number
local function pick(list, seed)
	local order = {}
	for i = 1, #list do order[i] = i end
	local x = (seed * 2654435761) % 4294967296
	for i = #order, 2, -1 do
		x = (x * 1103515245 + 12345) % 2147483648
		local j = (x % i) + 1
		order[i], order[j] = order[j], order[i]
	end
	local out = {}
	for _, i in ipairs(order) do
		local c = list[i]
		if not c.needs or c.needs() then out[#out + 1] = { id = c.id, p = 0 } end
		if #out == PER_SET then break end
	end
	return out
end

-- This character's challenges, picked again when the day or week has turned
function challenges.state()
	local guid = core().playerGUID()
	if type(guid) ~= "string" or guid == "" then return nil end
	local g = core().db().global
	g.challenges = g.challenges or {}
	local s = g.challenges[guid] or {}
	g.challenges[guid] = s
	local day, week = challenges.dayNumber(), challenges.weekNumber()
	if s.day ~= day then s.day, s.daily = day, pick(challenges.POOL.daily, day) end
	if s.week ~= week then s.week, s.weekly = week, pick(challenges.POOL.weekly, week * 7 + 3) end
	local month = date("%Y-%m")
	if s.month ~= month then s.month, s.monthDone = month, 0 end
	return s
end

function challenges.enabled() return P().challenges and P().challenges.enabled end

-- "2/3": how many of a set are done
function challenges.doneCount(set)
	local n = 0
	for _, e in ipairs(set or {}) do if e.done then n = n + 1 end end
	return n
end

-- The jingles (the game's files): ours, and a smaller one for a friend's
challenges.SOUND = 1600378        -- sound/interface/ui_72_artifact_forge_final_trait_unlocked.ogg
challenges.FRIEND_SOUND = 1489460 -- sound/interface/ui_70_artifact_forge_trait_unlock.ogg
-- (once, at the game's own volume; muted, snoozed and Play sounds off as usual)
local function playOnce(file)
	local special = core().special
	special.soundOnce = true
	pcall(core().playSound, file)
	special.soundOnce = false
end
local function jingle() playOnce(challenges.SOUND) end
challenges.jingle = jingle

-- Finished one: callout, card, jingle, and tell the others
local function finished(entry, def, set, weekly)
	local s = challenges.state()
	s.monthDone = (s.monthDone or 0) + 1
	if P().doscreen then
		-- (its sparkles when the line shows: it may cascade in after a kill's callouts)
		core().showText("CHALLENGE COMPLETE!", "done", nil, { onShow = function() core().celebrate("rank", 3) end })
	end
	jingle()
	local left = PER_SET - challenges.doneCount(set)
	local nextOne
	for _, e in ipairs(set) do if not e.done and byId[e.id] then nextOne = byId[e.id].text break end end
	local line = left == 0 and (weekly and "All three done this week!" or "All three done today!")
		or ((weekly and "This week: " or "One more today: ") .. (nextOne or ""))
	if left > 1 and not weekly then line = left .. " more today. Next: " .. (nextOne or "") end
	challenges.card(def.text, line)
	core().chat("Challenge complete: " .. def.text .. ".")
	if P().challenges.share and core().special.sendChallenge then core().special.sendChallenge(def.id) end
	if ns.ui and ns.ui.refreshChallenges then pcall(ns.ui.refreshChallenges) end
end

-- The card in the Kudos stack (green)
function challenges.card(title, line)
	local cards = ns.kudos and ns.kudos.cards
	if not cards then return end
	local row = cards.newRow(48, "sent")
	row.label:SetText("|cff5aff7aChallenge complete:|r |cffffffff" .. title .. "|r")
	local sub = cards.fontString(row, 11, 0.66, 0.61, 0.56)
	sub:SetPoint("TOPLEFT", cards.TEXT_X, -27)
	sub:SetPoint("RIGHT", -10, 0)
	sub:SetText(line or "")
	cards.expireAfter(row, 8, true)
end

function challenges.on(name, data)
	if not challenges.enabled() then return end
	local s = challenges.state()
	if not s then return end
	for _, setName in ipairs({ "daily", "weekly" }) do
		local set = s[setName]
		for _, entry in ipairs(set or {}) do
			local def = byId[entry.id]
			local f = def and not entry.done and def.on[name]
			if f then
				local amount = tonumber(f(data)) or 0
				if amount > 0 then
					if def.max then entry.p = math.max(entry.p or 0, amount) else entry.p = (entry.p or 0) + amount end
					if entry.p >= def.n then
						entry.p, entry.done = def.n, true
						finished(entry, def, set, setName == "weekly")
					elseif ns.ui and ns.ui.refreshChallenges then
						pcall(ns.ui.refreshChallenges)
					end
				end
			end
		end
	end
end

-- A friend finished one ("C" message): a small blue line, by the settings for where it came from
local heard = {} -- who|id -> time(): the same news by party and by guild (or whisper) counts once
function challenges.receive(who, id, source)
	local def = byId[id]
	if not def or not who then return end
	local key = strlower(strmatch(who, "^([^%s%-]+)") or who) .. "|" .. id
	if heard[key] and time() - heard[key] < 120 then return end
	heard[key] = time()
	local line = who .. " finished a challenge: " .. def.text
	if source.text and P().doscreen then core().showText(line, "note") end
	if source.feed then core().chat("|cff8ccfff" .. line .. "|r") end
	if source.sound then playOnce(challenges.FRIEND_SOUND) end
end
