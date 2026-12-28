-- Spicy Kill Streaks: guild bounties. Put a price on an enemy player's head; guildmates running
-- the addon see WANTED on their tooltip and the radar (and an alert when they're near), and whoever
-- lands the killing blow gets BOUNTY CLAIMED: the poster stamped, a shower of coins and a ka-ching,
-- while the rest of the guild is told who claimed it.
--
-- The gold is a promise, not a transfer (addons can't move gold): the poster owes it to the hunter,
-- and both see it on the Bounties page. At a mailbox, "Pay bounty" fills in the hunter's name, a
-- subject and the gold; the player checks it and presses Send themselves.
--
-- Guild messages ("H", version, kind, our guild, ..., the sender's GUID last), guild channel only,
-- with guild sharing on (and never from battlegrounds, where addon messages are locked):
--   "+"  a bounty: target GUID, target name, gold, posted at, ends at, class, note
--   "-"  taken down by its poster: target GUID
--   "C"  claimed by the sender: target GUID, target name, the gold claimed, claimed at
--   "P"  the sender paid their part of a claim: target GUID, claimed at, gold, the hunter's name
--   "L"  at login: guildmates answer with their own bounties ("+"), and their recent claims ("C")
--        and payments ("P"), so everyone's claim history and leaderboard fill in
-- Every claim goes in the guild's history (db.global.bounties[guild].history): who claimed whom,
-- for how much, and which posters have paid. The Bounties page's leaderboard is drawn from it.
-- One bounty per poster per target (a new one replaces it). A claim covers every bounty on that
-- target posted before it; a poster who was away hears of it from the hunter, whose addon answers
-- their stale "+" with the claim again.
local ADDON, ns = ...

local bounty = {}
ns.bounty = bounty

local function core() return ns.core end
local function cfg() return ns.core.db().profile.bounty end
local function log(...)
	local c = ns.core
	if not (c and c.isDebugOn and c.isDebugOn()) then return end
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
	c.debugLog.add("bounty: " .. table.concat(parts, " "))
end

bounty.MAX_GOLD = 99999   -- the most one bounty can promise
bounty.NOTE_MAX = 60      -- characters in a note ("ganked me at the flight master")
bounty.MINE_MAX = 5       -- bounties one player can have up at once
bounty.BOARD_MAX = 80     -- bounties kept from the guild
bounty.CLAIM_KEEP = 14 * 86400 -- seconds a claim is remembered (to answer stale posters)
bounty.SIGHT_EVERY = 180  -- seconds between two sighting alerts for the same player
bounty.SIGHT_GAP = 8      -- seconds between any two
bounty.NEW_RECENT = 900   -- seconds: a bounty posted within this gets a "new bounty" poster
bounty.LEDGER_MAX = 30
bounty.HISTORY_MAX = 100  -- claims kept in the guild's history
bounty.HISTORY_DAYS = 90  -- (and for this long)
bounty.FRESH = 900        -- seconds: a claim older than this (heard at login) comes in quietly
bounty.RESEND_MAX = 5     -- recent claims, and payments, each sent again in answer to a login
bounty.DAYS = { 1, 3, 7, 14 }
bounty.PRICES = { 0, 10, 25, 50, 100, 250, 500 }

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local ART = MEDIA .. "Bounty\\"
bounty.SOUNDS = { claimed = ART .. "claimed.ogg", wanted = ART .. "wanted.ogg" } -- tools/bounty/sounds.py
local INK = { 0.24, 0.13, 0.06 }

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function usable(v) return not isSecret(v) and type(v) == "string" and v ~= "" end
local function isPlayerGUID(guid)
	return usable(guid) and #guid <= 40 and guid:match("^Player%-[%w%-]+$") ~= nil
end
local function cleanText(s, max)
	if not usable(s) then return nil end
	s = strtrim((s:gsub("[|\r\n\t;]", "")))
	if s == "" then return nil end
	return strsub(s, 1, max or 40)
end
local function cleanName(s)
	local name = cleanText(s, 40)
	return name and (name:gsub("%-.*$", "")) or nil
end
local function field(s) return (tostring(s or ""):gsub("[\t|\r\n]", "")) end
bounty.cleanText = cleanText

-- "1,250g", or "for glory" for a bounty with no gold
function bounty.goldText(gold, colored)
	gold = tonumber(gold) or 0
	if gold <= 0 then return colored and "|cffffd100for glory|r" or "for glory" end
	local s = tostring(math.floor(gold))
	while true do
		local n
		s, n = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if n == 0 then break end
	end
	return colored and ("|cffffd100" .. s .. "|r|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t") or (s .. "g")
end
local goldText = bounty.goldText

-- On? (Simple mode turns it off; it needs a guild and guild sharing)
function bounty.on()
	local db = core() and core().db()
	if not db then return false end
	return cfg().enabled and db.profile.sync.shareguild and core().special.guildName() ~= nil or false
end

-- ---------------------------------------------------------------------------------------------
-- Saved data
--   db.global.bounties[guild] = { list = { [posterGUID .. ">" .. targetGUID] = bounty },
--                                 claims = { [targetGUID] = { t, hunter, gold, name, mine } } }
--   bounty = { target, name, gold, note, class, by (name), byGUID, at, ends, own (posted by one of
--   our characters) }
--   db.global.bountyLedger = { owe = { ... }, owed = { ... } }: gold promised, per claim
--   db.global.bountyStats[our GUID] = { claimed, gold, best }: this character's hunting
-- ---------------------------------------------------------------------------------------------
local function store()
	local guild = core().special.guildName()
	if not guild then return nil end
	local g = core().db().global
	g.bounties = g.bounties or {}
	local s = g.bounties[guild]
	if type(s) ~= "table" then s = { list = {}, claims = {} } g.bounties[guild] = s end
	s.list = s.list or {}
	s.claims = s.claims or {}
	s.history = s.history or {}
	return s
end
bounty.store = store

function bounty.ledger()
	local g = core().db().global
	g.bountyLedger = g.bountyLedger or {}
	local l = g.bountyLedger
	l.owe, l.owed = l.owe or {}, l.owed or {}
	return l
end

function bounty.stats()
	local g = core().db().global
	g.bountyStats = g.bountyStats or {}
	local guid = core().playerGUID()
	if type(guid) ~= "string" or guid == "" then guid = "?" end
	g.bountyStats[guid] = g.bountyStats[guid] or { claimed = 0, gold = 0, best = 0 }
	return g.bountyStats[guid]
end

local function keyOf(byGUID, target) return byGUID .. ">" .. target end

-- Ended ones go, and old claims
function bounty.prune(now)
	local s = store()
	if not s then return end
	now = now or time()
	for key, b in pairs(s.list) do
		if type(b) ~= "table" or not b.ends or b.ends <= now then s.list[key] = nil end
	end
	for guid, c in pairs(s.claims) do
		if type(c) ~= "table" or not c.t or now - c.t > bounty.CLAIM_KEEP then s.claims[guid] = nil end
	end
	for i = #s.history, 1, -1 do
		local h = s.history[i]
		if type(h) ~= "table" or not h.t or now - h.t > bounty.HISTORY_DAYS * 86400 then table.remove(s.history, i) end
	end
end

-- ---------------------------------------------------------------------------------------------
-- The guild's claim history: { target, name, t, hunter, mine, gold, posters = { [name] = { gold, paid } } },
-- newest first. Everyone keeps their own copy, from the claims and payments they hear.
-- ---------------------------------------------------------------------------------------------
function bounty.findClaim(target, t)
	local s = store()
	for _, h in ipairs(s and s.history or {}) do
		if h.target == target and math.abs((h.t or 0) - (t or 0)) <= 2 then return h end
	end
	return nil
end

-- Note a claim (posters: { { by, gold, paid } }), or add to the one we have; returns it, and
-- whether it's new to us
function bounty.record(target, name, t, hunter, gold, posters, mine)
	local s = store()
	if not s then return nil end
	local h = bounty.findClaim(target, t)
	local isNew = not h
	if isNew then
		h = { target = target, name = name, t = t, hunter = hunter, gold = gold, posters = {}, mine = mine or nil }
		local at = #s.history + 1
		for i, other in ipairs(s.history) do if (other.t or 0) < t then at = i break end end
		table.insert(s.history, at, h)
		while #s.history > bounty.HISTORY_MAX do table.remove(s.history) end
	end
	h.name, h.hunter = name or h.name, hunter or h.hunter
	if gold and gold > (h.gold or 0) then h.gold = gold end
	for _, p in ipairs(posters or {}) do
		if p.by then
			local e = h.posters[p.by] or {}
			e.gold = tonumber(p.gold) or e.gold or 0
			e.paid = e.paid or p.paid or nil
			h.posters[p.by] = e
		end
	end
	return h, isNew
end

-- The leaderboard: hunters by gold claimed, then by claims
function bounty.leaders(max)
	local s = store()
	local by, out = {}, {}
	for _, h in ipairs(s and s.history or {}) do
		local who = h.hunter or "?"
		local e = by[who]
		if not e then e = { who = who, claims = 0, gold = 0, best = 0 } by[who] = e out[#out + 1] = e end
		e.claims = e.claims + 1
		e.gold = e.gold + (tonumber(h.gold) or 0)
		if (tonumber(h.gold) or 0) > e.best then e.best, e.bestName = tonumber(h.gold) or 0, h.name end
	end
	table.sort(out, function(a, b)
		if a.gold ~= b.gold then return a.gold > b.gold end
		if a.claims ~= b.claims then return a.claims > b.claims end
		return a.who < b.who
	end)
	while max and #out > max do table.remove(out) end
	return out
end

-- How a claim stands: "paid", "part" (some posters paid), "unpaid", or "glory" (no gold);
-- and the posters, biggest first: { by, gold, paid }
function bounty.claimState(h)
	local list, owed, paid = {}, 0, 0
	for by, p in pairs(h.posters or {}) do
		list[#list + 1] = { by = by, gold = tonumber(p.gold) or 0, paid = p.paid and true or false }
		if (tonumber(p.gold) or 0) > 0 then
			owed = owed + 1
			if p.paid then paid = paid + 1 end
		end
	end
	table.sort(list, function(a, b) if a.gold ~= b.gold then return a.gold > b.gold end return a.by < b.by end)
	if owed == 0 then return (tonumber(h.gold) or 0) > 0 and "unknown" or "glory", list end
	if paid == owed then return "paid", list end
	return paid > 0 and "part" or "unpaid", list
end

-- The leaderboard in one guild chat line (from a click)
function bounty.leadersLine()
	local top = bounty.leaders(3)
	if #top == 0 then return nil end
	local parts = {}
	for i, e in ipairs(top) do parts[i] = i .. ". " .. e.who .. " (" .. goldText(e.gold) .. ", " .. e.claims .. (e.claims == 1 and " bounty)" or " bounties)") end
	return strsub("{skull} Top bounty hunters: " .. table.concat(parts, ", "), 1, 255)
end

-- The live bounties on a player: total gold, the list (biggest first); nil when there are none
function bounty.forTarget(guid)
	if not isPlayerGUID(guid) or not bounty.on() then return nil end
	local s = store()
	if not s then return nil end
	local now, total, out = time(), 0, {}
	for _, b in pairs(s.list) do
		if b.target == guid and (b.ends or 0) > now then
			out[#out + 1] = b
			total = total + (tonumber(b.gold) or 0)
		end
	end
	if #out == 0 then return nil end
	table.sort(out, function(a, c)
		if (a.gold or 0) ~= (c.gold or 0) then return (a.gold or 0) > (c.gold or 0) end
		return (a.at or 0) < (c.at or 0)
	end)
	return total, out
end

-- Everyone wanted, grouped by target, the biggest total first: { guid, name, class, total, list, note, ends }
function bounty.board()
	local s = bounty.on() and store()
	if not s then return {} end
	bounty.prune()
	local byTarget, out = {}, {}
	for _, b in pairs(s.list) do
		local t = byTarget[b.target]
		if not t then
			t = { guid = b.target, name = b.name, class = b.class, total = 0, list = {} }
			byTarget[b.target] = t
			out[#out + 1] = t
		end
		t.total = t.total + (tonumber(b.gold) or 0)
		t.list[#t.list + 1] = b
		t.class = t.class or b.class
		if (b.at or 0) >= (t.newest or 0) then t.newest, t.name = b.at or 0, b.name or t.name end
		if b.note and not t.note then t.note = b.note end
		t.ends = math.max(t.ends or 0, b.ends or 0)
	end
	for _, t in ipairs(out) do
		table.sort(t.list, function(a, c) return (a.gold or 0) > (c.gold or 0) end)
		t.note = t.list[1].note or t.note
	end
	table.sort(out, function(a, c)
		if a.total ~= c.total then return a.total > c.total end
		return (a.name or "") < (c.name or "")
	end)
	return out
end

-- Our own live bounties (posted by this character)
function bounty.mine()
	local s = store()
	local me = core().playerGUID()
	local out = {}
	if not s or not me then return out end
	local now = time()
	for _, b in pairs(s.list) do
		if b.byGUID == me and (b.ends or 0) > now then out[#out + 1] = b end
	end
	table.sort(out, function(a, c) return (a.at or 0) > (c.at or 0) end)
	return out
end

-- "Spicy, Bob +2": who's paying
function bounty.posters(list, max)
	max = max or 2
	local names = {}
	for i = 1, math.min(max, #list) do names[i] = list[i].by or "?" end
	return table.concat(names, ", ") .. (#list > max and (" +" .. (#list - max)) or "")
end

-- ---------------------------------------------------------------------------------------------
-- Posting and taking down
-- ---------------------------------------------------------------------------------------------
function bounty.myName()
	local name = (UnitName and UnitName("player")) or "You"
	return cleanName(name) or "You"
end

-- Post (or replace) our bounty on a player: true, or false and why
function bounty.post(guid, name, gold, note, days, class)
	if not cfg().enabled then return false, "bounties are switched off" end
	if not core().special.guildName() then return false, "you're not in a guild" end
	if not core().db().profile.sync.shareguild then return false, "guild sharing is off (Sharing page)" end
	if core().inPvP() then return false, "not from a battleground" end
	if not isPlayerGUID(guid) then return false, "target an enemy player (or pick one from your KOS list)" end
	name = cleanName(name)
	if not name then return false, "no name" end
	gold = math.floor(tonumber(gold) or -1)
	if gold < 0 or gold > bounty.MAX_GOLD then return false, "the reward should be 0 to " .. bounty.MAX_GOLD .. " gold" end
	local me = core().playerGUID()
	if not isPlayerGUID(me) then return false, "your character isn't loaded yet" end
	if guid == me then return false, "not on yourself" end
	local s = store()
	bounty.prune()
	local key = keyOf(me, guid)
	if not s.list[key] and #bounty.mine() >= bounty.MINE_MAX then
		return false, "you already have " .. bounty.MINE_MAX .. " bounties up (take one down first)"
	end
	days = tonumber(days) or cfg().days or 7
	local now = time()
	local b = {
		target = guid, name = name, gold = gold, note = cleanText(note, bounty.NOTE_MAX),
		class = cleanText(class, 12), by = bounty.myName(), byGUID = me, at = now,
		ends = now + math.max(1, math.min(14, days)) * 86400, own = true,
	}
	s.list[key] = b
	-- (an older claim on them doesn't cover this one)
	if s.claims[guid] and s.claims[guid].t and s.claims[guid].t >= now then s.claims[guid].t = now - 1 end
	-- they're on our KOS list too, for payback and sightings
	if ns.kos and ns.kos.entry and not ns.kos.entry(guid) and ns.kos.add then pcall(ns.kos.add, guid, name) end
	bounty.sendPost(b)
	bounty.changed()
	return true, b
end

function bounty.withdraw(guid)
	local s = store()
	local me = core().playerGUID()
	if not s or not me or not s.list[keyOf(me, guid)] then return false end
	s.list[keyOf(me, guid)] = nil
	bounty.send("-", { guid })
	bounty.changed()
	return true
end

-- Something changed: pages, the radar and tooltips follow
function bounty.changed()
	if ns.ui and ns.ui.refreshBounty then pcall(ns.ui.refreshBounty) end
	if ns.radar and ns.radar.retag then pcall(ns.radar.retag) end
end

-- ---------------------------------------------------------------------------------------------
-- Guild messages
-- ---------------------------------------------------------------------------------------------
function bounty.send(kind, parts)
	if not bounty.on() or core().inPvP() then return false end
	local me = core().playerGUID()
	if not isPlayerGUID(me) then return false end
	local fields = { "H", core().VERSION, kind, field(core().special.guildName()) }
	for _, p in ipairs(parts or {}) do fields[#fields + 1] = field(p) end
	fields[#fields + 1] = me
	local message = table.concat(fields, "\t")
	if #message > 255 then return false end
	log("send", kind, #message)
	return core().sendAddonMessage(message, "GUILD")
end

-- A bounty as a "+": the note is shortened to fit 255 bytes
function bounty.sendPost(b)
	local parts = { b.target, b.name, b.gold, b.at, b.ends, b.class or "", b.note or "" }
	local base = 4 + #core().VERSION + #field(core().special.guildName() or "") + 40 + 11
	for i = 1, 6 do base = base + #field(parts[i]) end
	local room = 255 - base
	if #parts[7] > room then parts[7] = strsub(parts[7], 1, math.max(0, room)) end
	return bounty.send("+", parts)
end

local replyPending = false
bounty.loginAt = 0 -- (GetTime() at login: the bounties replayed then get no posters)
function bounty.sendMine(gap)
	for i, b in ipairs(bounty.mine()) do
		C_Timer.After((i - 1) * (gap or 0.4), function() bounty.sendPost(b) end)
	end
end

local resent = {} -- target GUID -> true: our claim sent again this session

-- In answer to a login: our own recent claims and payments, a second apart (the guild's addons
-- take at most a few messages a second from one player)
function bounty.sendHistory()
	local s = store()
	if not s or not bounty.on() then return end
	local now, out = time(), {}
	local claims = 0
	for _, h in ipairs(s.history) do
		if h.mine and now - (h.t or 0) <= bounty.CLAIM_KEEP and claims < bounty.RESEND_MAX then
			claims = claims + 1
			out[#out + 1] = { "C", { h.target, h.name or "?", h.gold or 0, h.t } }
		end
	end
	local paid = 0
	for _, e in ipairs(bounty.ledger().owe) do
		if e.paid and e.guid and now - (e.t or 0) <= bounty.CLAIM_KEEP and paid < bounty.RESEND_MAX then
			paid = paid + 1
			out[#out + 1] = { "P", { e.guid, e.t, e.gold or 0, e.to or "?" } }
		end
	end
	for i, m in ipairs(out) do
		C_Timer.After((i - 1) * 1, function() bounty.send(m[1], m[2]) end)
	end
end

local function number(v, lo, hi)
	v = tonumber(v)
	if not v or v ~= v or v < lo or v > hi then return nil end
	return math.floor(v)
end

function bounty.receive(sender, channel, fields)
	if channel ~= "GUILD" or not bounty.on() then return end
	if fields[4] ~= field(core().special.guildName()) then return end
	local kind = fields[3]
	local who = cleanName(core().safeText(core().shortName(sender)))
	local s = store()
	if not who or not s then return end
	local now = time()
	local fromGUID = fields[#fields]
	if not isPlayerGUID(fromGUID) then return end
	if kind == "L" then
		if not replyPending then
			replyPending = true
			C_Timer.After(1 + math.random() * 4, function()
				replyPending = false
				bounty.sendMine()
				C_Timer.After(#bounty.mine() * 0.4 + 1, bounty.sendHistory)
			end)
		end
		return
	end
	if kind == "+" then
		if #fields < 12 then return end
		local target, name = fields[5], cleanName(core().safeText(fields[6]))
		local gold = number(fields[7], 0, bounty.MAX_GOLD)
		local at = number(fields[8], now - 15 * 86400, now + 86400)
		local ends = number(fields[9], now, now + 15 * 86400)
		local class = fields[10]
		if not isPlayerGUID(target) or not name or not gold or not at or not ends or target == fromGUID then return end
		if class ~= "" and not (class:match("^%u+$") and #class <= 12) then class = nil end
		if class == "" then class = nil end
		-- a claim already covers it: ignore it, and (if we claimed it) tell them again
		local claim = s.claims[target]
		if claim and claim.t and at <= claim.t + 5 then
			if claim.mine and not resent[target] then
				resent[target] = true
				C_Timer.After(1 + math.random() * 2, function()
					bounty.send("C", { target, claim.name or name, claim.gold or 0, claim.t })
				end)
			end
			return
		end
		local key = keyOf(fromGUID, target)
		local isNew = not s.list[key]
		if isNew then
			local count, theirs = 0, 0
			for _, b in pairs(s.list) do
				count = count + 1
				if b.byGUID == fromGUID then theirs = theirs + 1 end
			end
			if count >= bounty.BOARD_MAX or theirs >= bounty.MINE_MAX then return end
		end
		local raised = not isNew and gold > (tonumber(s.list[key].gold) or 0)
		s.list[key] = { target = target, name = name, gold = gold, at = at, ends = ends, class = class,
			note = cleanText(core().safeText(fields[11]), bounty.NOTE_MAX), by = who, byGUID = fromGUID }
		bounty.changed()
		-- a new one (not one replayed at login): a poster, and a line in chat
		if (isNew or raised) and now - at <= bounty.NEW_RECENT and GetTime() - bounty.loginAt > 20 then
			local total = bounty.forTarget(target) or gold
			if cfg().chat ~= false then
				core().chat(who .. (raised and " raised their bounty on " or " put a bounty on ") .. name .. ": " .. goldText(gold)
					.. (total > gold and (" (" .. goldText(total) .. " in all)") or "") .. ".")
			end
			if cfg().posters then
				bounty.toast({ name = name, class = class, gold = total, note = s.list[key].note, by = bounty.posters(select(2, bounty.forTarget(target)) or {}) }, "new")
			end
		end
		return
	end
	if kind == "-" then
		local target = fields[5]
		if isPlayerGUID(target) and s.list[keyOf(fromGUID, target)] then
			s.list[keyOf(fromGUID, target)] = nil
			bounty.changed()
		end
		return
	end
	if kind == "P" then
		if #fields < 9 then return end
		local target, t = fields[5], number(fields[6], now - bounty.HISTORY_DAYS * 86400, now + 300)
		local gold = number(fields[7], 0, bounty.MAX_GOLD)
		local hunter = cleanName(core().safeText(fields[8]))
		if not isPlayerGUID(target) or not t or not gold or not hunter then return end
		bounty.paidBy(who, target, t, gold, hunter)
		return
	end
	if kind == "C" then
		if #fields < 9 then return end
		local target, name = fields[5], cleanName(core().safeText(fields[6]))
		local gold = number(fields[7], 0, bounty.MAX_GOLD * bounty.BOARD_MAX)
		local t = number(fields[8], now - bounty.CLAIM_KEEP, now + 300)
		if not isPlayerGUID(target) or not name or not gold or not t or target == fromGUID then return end
		bounty.claimedBy(who, fromGUID, target, name, gold, t)
	end
end

-- A guildmate claimed the bounties on a player: ours are paid in their name, and everyone hears
function bounty.claimedBy(who, hunterGUID, target, name, gold, t)
	local s = store()
	local old = s.claims[target]
	local known = (old and old.t == t and old.hunter == who) or bounty.findClaim(target, t) ~= nil
	local fresh = time() - t <= bounty.FRESH
	local me = core().playerGUID()
	local mine, owe, class, posters = {}, 0, nil, {}
	for key, b in pairs(s.list) do
		if b.target == target and (b.at or 0) <= t + 5 and b.byGUID ~= hunterGUID then
			class = class or b.class
			posters[#posters + 1] = { by = b.by or "?", gold = b.gold }
			if b.byGUID == me or b.own then
				mine[#mine + 1] = b
				owe = owe + (tonumber(b.gold) or 0)
			end
			s.list[key] = nil
		end
	end
	if not (old and old.t and old.t > t) then s.claims[target] = { t = t, hunter = who, gold = gold, name = name } end
	bounty.record(target, name, t, who, gold, posters)
	-- what we promised them
	local ledger = bounty.ledger()
	for _, b in ipairs(mine) do
		local dupe = false
		for _, e in ipairs(ledger.owe) do if e.target == name and e.t == t and e.to == who then dupe = true end end
		if not dupe and (tonumber(b.gold) or 0) > 0 then
			table.insert(ledger.owe, 1, { to = who, gold = b.gold, target = name, t = t, poster = b.by, guid = target })
			while #ledger.owe > bounty.LEDGER_MAX do table.remove(ledger.owe) end
		end
	end
	bounty.changed()
	if known then return end
	if #mine > 0 then
		core().chat(who .. " claimed your bounty on " .. name .. "!" .. (owe > 0 and (" You owe them " .. goldText(owe)
			.. ": the Pay bounty button at a mailbox fills it in.") or ""))
		bounty.oweCard(who, name, owe)
	elseif fresh and cfg().chat ~= false then
		core().chat("BOUNTY CLAIMED: " .. who .. " took down " .. name .. " (" .. goldText(gold) .. ").")
	end
	if fresh and cfg().claims then
		bounty.toast({ name = name, gold = gold, hunter = who, class = class or (old and old.class) }, "guildclaim")
	end
end

-- A poster paid their part of a claim: the history shows it, and if the claim was ours, so does
-- what we're owed
function bounty.paidBy(who, target, t, gold, hunter)
	local h = bounty.findClaim(target, t)
	if not h then h = bounty.record(target, "?", t, hunter, nil, {}) end
	local p = h.posters[who] or { gold = gold }
	local was = p.paid
	p.paid, p.gold = true, gold > 0 and gold or p.gold
	h.posters[who] = p
	if h.mine or hunter == bounty.myName() then
		for _, e in ipairs(bounty.ledger().owed) do
			if not e.paid and e.from == who and math.abs((e.t or 0) - t) <= 2 then
				e.paid = true
				if not was then core().chat(who .. " paid your bounty on " .. (h.name or e.target or "?") .. ": " .. goldText(gold) .. ".") end
			end
		end
	end
	bounty.changed()
end

-- A card in the Kudos stack: "Bob claimed your bounty", with a guild chat button
function bounty.oweCard(who, name, owe)
	if not (ns.kos and ns.kos.card) then return end
	ns.kos.card("got", "|cffffd100" .. who .. " claimed your bounty on " .. name .. "|r",
		owe > 0 and ("You owe them " .. goldText(owe) .. ". Pay at a mailbox.") or "Paid in glory.", {
			{ "Tell the guild", function()
				bounty.sayInGuild("{star} " .. who .. " collected my bounty on " .. name .. (owe > 0 and (" (" .. goldText(owe) .. ")") or "") .. ". Well hunted!")
			end, "primary" },
		}, 25)
end

-- Guild chat: only from a click (WoW Forever blocks posts from anything else)
function bounty.sayInGuild(line)
	if not core().special.guildName() then core().chat("You are not in a guild.") return false end
	line = strsub(line, 1, 255)
	if not pcall(SendChatMessage, line, "GUILD") then core().chat("Could not post to guild chat.") return false end
	return true
end

-- The guild line for one of our bounties
function bounty.wantedLine(b)
	local line = "{skull} WANTED: " .. (b.name or "?") .. ", " .. (tonumber(b.gold) and b.gold > 0 and (goldText(b.gold) .. " bounty") or "a bounty for glory")
		.. (b.note and (' "' .. b.note .. '"') or "") .. " (Spicy Kill Streaks)"
	return line
end

-- ---------------------------------------------------------------------------------------------
-- Kills (from SpicyKillStreaks.lua's registerKill: open world, a player, not a duel or a test)
-- ---------------------------------------------------------------------------------------------
function bounty.onKill(victim, guid)
	if not bounty.on() or core().inPvP() or not isPlayerGUID(guid) then return nil end
	local total, list = bounty.forTarget(guid)
	if not total then return nil end
	local me = core().playerGUID()
	local s = store()
	local claimable, gold, posters = {}, 0, {}
	for _, b in ipairs(list) do
		if b.byGUID ~= me and not b.own then
			claimable[#claimable + 1] = b
			gold = gold + (tonumber(b.gold) or 0)
		end
	end
	if #claimable == 0 then
		core().chat("Your own bounty on " .. (list[1].name or "them") .. " stays up: it's for your guildmates to claim.")
		return nil
	end
	local name = cleanName(victim) or list[1].name or "?"
	local t = time()
	for _, b in ipairs(claimable) do s.list[keyOf(b.byGUID, guid)] = nil end
	s.claims[guid] = { t = t, hunter = bounty.myName(), gold = gold, name = name, mine = true, class = list[1].class }
	local hposters = {}
	for _, b in ipairs(claimable) do hposters[#hposters + 1] = { by = b.by or "?", gold = b.gold } end
	bounty.record(guid, name, t, bounty.myName(), gold, hposters, true)
	resent[guid] = nil
	-- who owes us
	local ledger = bounty.ledger()
	for _, b in ipairs(claimable) do
		if (tonumber(b.gold) or 0) > 0 then
			table.insert(ledger.owed, 1, { from = b.by or "?", gold = b.gold, target = name, t = t })
			posters[#posters + 1] = (b.by or "?") .. " " .. goldText(b.gold)
		end
	end
	while #ledger.owed > bounty.LEDGER_MAX do table.remove(ledger.owed) end
	local st = bounty.stats()
	st.claimed = (st.claimed or 0) + 1
	st.gold = (st.gold or 0) + gold
	if gold > (st.best or 0) then st.best, st.bestName = gold, name end
	bounty.send("C", { guid, name, gold, t })
	bounty.changed()
	local info = { name = name, class = list[1].class, gold = gold, by = bounty.posters(claimable), mine = true,
		note = claimable[1].note, hunter = bounty.myName() }
	core().chat("BOUNTY CLAIMED! You took down " .. name .. " for " .. goldText(gold)
		.. (#posters > 0 and (" (" .. table.concat(posters, ", ") .. "). They pay you by mail.") or ". Glory is yours."))
	-- (after the kill's own callout)
	C_Timer.After(0.9, function()
		bounty.toast(info, "claimed")
		core().showText("BOUNTY CLAIMED! " .. (gold > 0 and ("+" .. goldText(gold)) or ""), "kudos", 4)
	end)
	if core().special.feat then pcall(core().special.feat, "bounty", { victim = name, gold = gold, guid = guid }) end
	return info
end

-- ---------------------------------------------------------------------------------------------
-- Sounds
-- ---------------------------------------------------------------------------------------------
function bounty.play(what, forced)
	if not forced and (not cfg().sound or not core().db().profile.dosound or core().special.soundMuted()) then return false end
	local file = bounty.SOUNDS[what]
	if not file then return false end
	local ok, played = pcall(PlaySoundFile, file, core().db().profile.soundchannel or "Master")
	return ok and played
end

-- ---------------------------------------------------------------------------------------------
-- The poster: parchment pinned up with a dagger (Media/Bounty/poster.tga, tools/bounty/art.py),
-- the class icon as an old photograph in its frame, the name, the note, the reward in our own
-- coins, and the CLAIMED stamp; golden rays behind a claimed one. scale 1 = 200 x 256.
-- ---------------------------------------------------------------------------------------------
local POSTER_W, POSTER_H = 200, 256
local PAPER_RIGHT = 400 / 512 -- (the poster is the left 400 x 512 of its texture)
local COIN = ART .. "coin"
local STAMP_W, STAMP_H = 156, 78
bounty.POSTER_W, bounty.POSTER_H = POSTER_W, POSTER_H
local function classIcon(class)
	if not usable(class) then return "Interface\\Icons\\INV_Misc_QuestionMark" end
	return "Interface\\Icons\\ClassIcon_" .. class:sub(1, 1) .. class:sub(2):lower()
end
local function fontOf(key) return core().fonts and core().fonts[key] and core().fonts[key].path or STANDARD_TEXT_FONT end

function bounty.buildPoster(parent, name)
	local f = CreateFrame("Frame", name, parent or UIParent)
	f:SetSize(POSTER_W, POSTER_H)
	f.shadow = f:CreateTexture(nil, "BACKGROUND")
	f.shadow:SetTexture(ART .. "poster")
	f.shadow:SetTexCoord(0, PAPER_RIGHT, 0, 1)
	f.shadow:SetVertexColor(0, 0, 0, 0.55)
	f.shadow:SetPoint("TOPLEFT", 5, -6)
	f.shadow:SetSize(POSTER_W, POSTER_H)
	f.paper = f:CreateTexture(nil, "BORDER")
	f.paper:SetTexture(ART .. "poster")
	f.paper:SetTexCoord(0, PAPER_RIGHT, 0, 1)
	f.paper:SetAllPoints()
	f.portrait = f:CreateTexture(nil, "ARTWORK")
	f.portrait:SetSize(44, 44)
	f.portrait:SetPoint("CENTER", f, "TOPLEFT", 100, -124)
	f.portrait:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	if f.portrait.SetDesaturated then f.portrait:SetDesaturated(true) end
	f.portrait:SetVertexColor(0.92, 0.76, 0.54)
	-- (an old photograph: a vignette and scratches over it)
	f.photo = f:CreateTexture(nil, "ARTWORK", nil, 2)
	f.photo:SetTexture(ART .. "portrait")
	f.photo:SetAllPoints(f.portrait)
	f.name = f:CreateFontString(nil, "OVERLAY")
	f.name:SetFont(fontOf("anton"), 19, "")
	f.name:SetPoint("TOP", 0, -152)
	f.name:SetWidth(156)
	f.name:SetWordWrap(false)
	f.name:SetTextColor(INK[1], INK[2], INK[3])
	f.note = f:CreateFontString(nil, "OVERLAY")
	f.note:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 8, "")
	f.note:SetPoint("TOP", 0, -175)
	f.note:SetWidth(150)
	f.note:SetHeight(18)
	f.note:SetJustifyV("TOP")
	f.note:SetTextColor(0.36, 0.22, 0.11)
	f.reward = f:CreateFontString(nil, "OVERLAY")
	f.reward:SetFont(fontOf("anton"), 22, "")
	f.reward:SetPoint("TOP", 0, -205)
	f.reward:SetTextColor(INK[1], INK[2], INK[3])
	f.by = f:CreateFontString(nil, "OVERLAY")
	f.by:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 8, "")
	f.by:SetPoint("TOP", 0, -233)
	f.by:SetWidth(144)
	f.by:SetWordWrap(false)
	f.by:SetTextColor(0.36, 0.22, 0.11)
	f.stamp = f:CreateTexture(nil, "OVERLAY")
	f.stamp:SetTexture(ART .. "stamp")
	f.stamp:SetPoint("CENTER", 2, -2) -- (across the face, as a sheriff would)
	f.stamp:SetSize(STAMP_W, STAMP_H)
	if f.stamp.SetRotation then f.stamp:SetRotation(0.24) end
	f.stamp:Hide()
	return f
end

-- info = { name, class, gold, note, by, hunter }; claimed: the stamp on
function bounty.fillPoster(f, info, claimed)
	f.portrait:SetTexture(classIcon(info.class))
	f.name:SetText(strupper(info.name or "?"))
	f.note:SetText(info.note and ("\"" .. info.note .. "\"") or "For crimes against the guild")
	local gold = tonumber(info.gold) or 0
	f.reward:SetText(gold > 0 and (goldText(gold):gsub("g$", "") .. " |T" .. COIN .. ":17:17:1:-1|t") or "GLORY")
	if claimed then
		f.by:SetText("Claimed by " .. (info.hunter or "?"))
		f.stamp:SetSize(STAMP_W, STAMP_H)
		f.stamp:SetAlpha(1)
		f.stamp:Show()
	else
		f.by:SetText(info.by and ("Posted by " .. info.by) or "")
		f.stamp:Hide()
	end
end

-- For the Bounties page: a poster as a card item
function bounty.posterItem(info, claimed, scale)
	scale = scale or 0.8
	local holder = CreateFrame("Frame", nil, UIParent)
	local p = bounty.buildPoster(holder)
	p:SetScale(scale)
	p:SetPoint("TOP", holder, "TOP", 0, 0)
	bounty.fillPoster(p, info, claimed)
	holder.poster = p
	return { frame = holder, height = math.floor(POSTER_H * scale + 8), poster = p }
end

-- ---------------------------------------------------------------------------------------------
-- The poster popping up: "claimed" (our kill: it drops in, the stamp slams down, coins fly, ka-ching),
-- "guildclaim" (a guildmate's claim, smaller), "new" (a new bounty, smaller, the wanted sting)
-- ---------------------------------------------------------------------------------------------
local toastFrame, coins
local COINS = 28
local function place(f)
	local c = cfg()
	f:ClearAllPoints()
	if c.px and c.py then f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", c.px, c.py)
	else f:SetPoint("CENTER", UIParent, "CENTER", -360, 140) end
end
bounty.placeToast = function() if toastFrame then place(toastFrame) end end

local function buildToast()
	local f = CreateFrame("Frame", "SpicyKillStreaksBounty", UIParent)
	f:SetSize(POSTER_W, POSTER_H)
	f:SetFrameStrata("HIGH")
	-- golden rays behind a claimed poster, turning slowly (Media/Bounty/rays.tga, drawn additive)
	f.rays = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.rays:SetTexture(ART .. "rays")
	f.rays:SetBlendMode("ADD")
	f.rays:SetSize(520, 520)
	f.rays:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.rays:Hide()
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(false) -- (never in the way of a click, but while being moved)
	f:RegisterForDrag("LeftButton")
	f.poster = bounty.buildPoster(f)
	f.poster:SetPoint("TOPLEFT", 0, 0)
	f:SetScript("OnDragStart", function(self) if self.unlocked then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local l, t = self:GetLeft(), self:GetTop()
		if l and t then
			cfg().px, cfg().py = math.floor(l + 0.5), math.floor(t - (UIParent:GetHeight() or 0) + 0.5)
			place(self)
		end
	end)
	-- "Tell the guild" on our own claim
	if ns.ui and ns.ui.kit and ns.ui.kit.makeButton then
		f.tell = ns.ui.kit.makeButton(f, "Tell the guild", function()
			if f.info then
				bounty.sayInGuild("{star} BOUNTY CLAIMED: I took down " .. (f.info.name or "?") .. " for " .. goldText(f.info.gold)
					.. (f.info.by and (" (bounty from " .. f.info.by .. ")") or "") .. "!")
			end
			f.tell:Hide()
		end, "primary", 120, 24)
		f.tell:SetPoint("TOP", f, "BOTTOM", 0, -6)
		f.tell:Hide()
	end
	-- the coins: their own layer, so they can fly past the poster's edges
	coins = {}
	f.coinLayer = CreateFrame("Frame", nil, f)
	f.coinLayer:SetAllPoints()
	f.coinLayer:SetFrameLevel((f:GetFrameLevel() or 1) + 5)
	for i = 1, COINS do
		local c = f.coinLayer:CreateTexture(nil, "OVERLAY")
		c:SetTexture(COIN)
		c:Hide()
		coins[i] = { tex = c }
	end
	f:Hide()
	f:SetScript("OnUpdate", function(self, dt) bounty.step(self, dt) end)
	place(f)
	return f
end

local STAMP_AT, SLAM = 0.45, 0.14
function bounty.step(f, dt)
	f.age = (f.age or 0) + dt
	local age = f.age
	if f.unlocked then f:SetAlpha(1) return end
	-- in: drops down a little and fades in
	local s = f.size or 1
	local drop = age < 0.25 and (1 - age / 0.25) ^ 2 * 30 or 0
	local shake = 0
	if f.kind == "claimed" and age >= STAMP_AT + SLAM and age < STAMP_AT + SLAM + 0.3 then
		shake = (1 - (age - STAMP_AT - SLAM) / 0.3) * 5 * (math.random() - 0.5) * 2
	end
	f.poster:ClearAllPoints()
	f.poster:SetPoint("TOPLEFT", f, "TOPLEFT", shake, drop + shake * 0.5)
	local alpha
	if age < 0.2 then alpha = age / 0.2
	elseif age < (f.hold or 5) then alpha = 1
	else alpha = 1 - (age - (f.hold or 5)) / 0.6 end
	if alpha <= 0 then
		f:Hide()
		for _, c in ipairs(coins) do c.tex:Hide() end
		return
	end
	f:SetAlpha(alpha)
	-- the rays: in as the stamp lands, turning
	if f.kind == "claimed" or f.kind == "guildclaim" then
		local from = (f.kind == "claimed" and STAMP_AT or 0.25) + SLAM * 0.5
		local k = math.max(0, math.min(1, (age - from) / 0.35))
		local most = f.kind == "claimed" and 0.85 or 0.45
		f.rays:SetAlpha(most * k * (1 - 0.15 * math.sin(age * 3)))
		if f.rays.SetRotation then f.rays:SetRotation(age * 0.25) end
		f.rays:SetSize(520 * (0.85 + 0.15 * k), 520 * (0.85 + 0.15 * k))
		f.rays:SetShown(k > 0)
	else
		f.rays:Hide()
	end
	-- the stamp slams down
	if f.kind == "claimed" or f.kind == "guildclaim" then
		local st = f.poster.stamp
		local at = f.kind == "claimed" and STAMP_AT or 0.25
		if age < at then
			st:Hide()
		else
			local k = math.min(1, (age - at) / SLAM)
			local grow = 1 + 1.8 * (1 - k) ^ 2
			st:SetSize(STAMP_W * grow, STAMP_H * grow)
			st:SetAlpha(k)
			st:Show()
			if not f.slammed and k >= 1 then
				f.slammed = true
				if f.kind == "claimed" then
					bounty.play("claimed")
					bounty.burst(f)
				end
			end
		end
	end
	-- the coins
	for _, c in ipairs(coins) do
		if c.live then
			c.t = c.t + dt
			if c.t >= c.life then
				c.live = false
				c.tex:Hide()
			else
				c.vy = c.vy - 700 * dt
				c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt
				c.tex:ClearAllPoints()
				c.tex:SetPoint("CENTER", f, "CENTER", c.x, c.y)
				local size = c.size * (0.6 + 0.4 * math.abs(math.cos(c.t * c.flip))) -- (turning over)
				c.tex:SetSize(c.size, size)
				c.tex:SetAlpha(math.min(1, (c.life - c.t) / 0.3))
				if c.tex.SetRotation then c.tex:SetRotation(c.spin * c.t) end
				c.tex:Show()
			end
		end
	end
end

-- Coins burst out from the stamp
function bounty.burst(f)
	if core().special.quietScreen and core().special.quietScreen() then return end
	local fx = core().db().profile.fx
	if fx and fx.sparkles == false then return end
	for _, c in ipairs(coins or {}) do
		local angle = math.pi / 2 + (math.random() - 0.5) * 2.4
		local speed = 260 + math.random() * 320
		c.live, c.t = true, 0
		c.x, c.y = (math.random() - 0.5) * 60, -30
		c.vx, c.vy = math.cos(angle) * speed, math.sin(angle) * speed
		c.life = 1.1 + math.random() * 0.7
		c.size = 12 + math.random() * 10
		c.spin = (math.random() - 0.5) * 10
		c.flip = 6 + math.random() * 10
	end
end

function bounty.toast(info, kind)
	if core().special.quietScreen and core().special.quietScreen() then
		if kind == "claimed" then bounty.play("claimed") end
		return nil
	end
	toastFrame = toastFrame or rawget(_G, "SpicyKillStreaksBounty") or buildToast()
	local f = toastFrame
	if f.unlocked then return f end
	f.info, f.kind, f.age, f.slammed = info, kind, 0, false
	f.size = kind == "claimed" and 1 or 0.72
	f:SetScale(f.size)
	f.hold = kind == "claimed" and 5.5 or 4.5
	bounty.fillPoster(f.poster, info, kind ~= "new")
	f.poster.stamp:Hide()
	if f.tell then f.tell:SetShown(kind == "claimed" and info.mine and true or false) end
	for _, c in ipairs(coins or {}) do c.live = false c.tex:Hide() end
	f:SetAlpha(0)
	f:Show()
	if kind == "new" then bounty.play("wanted") end
	if kind == "guildclaim" then
		-- (the game's coin sound: quieter than our own claim)
		local p = core().db().profile
		local id = type(SOUNDKIT) == "table" and SOUNDKIT.LOOT_WINDOW_COIN_SOUND
		if cfg().sound and p.dosound and not core().special.soundMuted() and type(id) == "number" then
			pcall(PlaySound, id, p.soundchannel or "Master")
		end
	end
	return f
end

-- Move: a sample poster stays up and can be dragged until Done
function bounty.unlock(on)
	toastFrame = toastFrame or rawget(_G, "SpicyKillStreaksBounty") or buildToast()
	local f = toastFrame
	f.unlocked = on and true or nil
	f:EnableMouse(on and true or false)
	if on then
		f:SetScale(1)
		bounty.fillPoster(f.poster, bounty.SAMPLES[1], false)
		f.poster:ClearAllPoints()
		f.poster:SetPoint("TOPLEFT", 0, 0)
		f.poster.by:SetText("Drag me, then Done")
		if f.tell then f.tell:Hide() end
		f:SetAlpha(1)
		f:Show()
	else
		f:Hide()
	end
	return f
end
function bounty.resetPlace()
	cfg().px, cfg().py = nil, nil
	if toastFrame then place(toastFrame) end
end

-- Samples, for the page's Try buttons
bounty.SAMPLES = {
	{ name = "Grim", class = "ROGUE", gold = 150, note = "ganked me at the flight master. Twice.", by = "Spicy, Bob +1", hunter = "Spicy" },
	{ name = "Zul'mara", class = "PRIEST", gold = 0, note = "mind controlled me off the Gadgetzan pier", by = "Alice", hunter = "Bob" },
	{ name = "Thrallson", class = "SHAMAN", gold = 500, note = "camped our questers for an hour", by = "Grug, Alice +3", hunter = "Grug" },
}
function bounty.sample(kind)
	local info = bounty.SAMPLES[kind == "new" and 3 or (kind == "guildclaim" and 2 or 1)]
	local copy = {}
	for k, v in pairs(info) do copy[k] = v end
	copy.mine = kind == "claimed"
	if toastFrame then toastFrame.unlocked = nil end
	local f = bounty.toast(copy, kind)
	if kind == "claimed" then core().showText("BOUNTY CLAIMED! +" .. goldText(copy.gold), "kudos", 4) end
	-- (a sample plays its sound even with sounds off)
	if f and kind == "new" and not cfg().sound then bounty.play("wanted", true) end
	return f
end
function bounty.sampleSighting()
	local s = bounty.SAMPLES[1]
	core().showText("WANTED: " .. s.name .. " nearby! " .. goldText(s.gold) .. " bounty", "kudos", 2)
	bounty.play("wanted", true)
end

-- ---------------------------------------------------------------------------------------------
-- Sightings and tooltips
-- ---------------------------------------------------------------------------------------------
local lastSeen, lastAny = {}, 0
function bounty.sight(unit)
	if not bounty.on() or not cfg().sightings or core().inPvP() then return end
	local ok, guid, level = pcall(function()
		if not UnitExists(unit) or not UnitIsPlayer(unit) or not UnitCanAttack("player", unit) then return nil end
		return UnitGUID(unit), UnitLevel(unit)
	end)
	if not ok or not isPlayerGUID(guid) then return end
	local total, list = bounty.forTarget(guid)
	if not total then return end
	local now = GetTime()
	if (lastSeen[guid] and now - lastSeen[guid] < bounty.SIGHT_EVERY) or now - lastAny < bounty.SIGHT_GAP then return end
	lastSeen[guid], lastAny = now, now
	local lv = type(level) == "number" and not isSecret(level) and (level < 0 and "??" or tostring(level)) or nil
	local label = "WANTED: " .. (list[1].name or "?") .. (lv and (" (" .. lv .. ")") or "") .. " nearby! " .. goldText(total) .. " bounty"
	core().showText(label, "kudos", 2)
	core().chat(label .. " (from " .. bounty.posters(list, 3) .. ").")
	bounty.play("wanted")
	return label
end
bounty.forgetSightings = function() wipe(lastSeen) lastAny = 0 end

-- The tooltip's lines for a player: "WANTED: 150g bounty" and who posted it
function bounty.tooltipLines(unit)
	local ok, guid = pcall(function() if UnitIsPlayer(unit) then return UnitGUID(unit) end end)
	if not ok or not isPlayerGUID(guid) then return nil end
	local total, list = bounty.forTarget(guid)
	if not total then return nil end
	return "WANTED: " .. (total > 0 and (goldText(total) .. " bounty") or "a bounty for glory"),
		"Posted by " .. bounty.posters(list, 3) .. (list[1].note and (": \"" .. list[1].note .. "\"") or "")
end

-- For the radar's Nearby list: the total, or nil
function bounty.total(guid)
	local total = bounty.forTarget(guid)
	return total
end

-- ---------------------------------------------------------------------------------------------
-- Paying: at a mailbox, a button fills in the next bounty we owe (the player presses Send)
-- ---------------------------------------------------------------------------------------------
local payButton, pending
function bounty.unpaid()
	for _, e in ipairs(bounty.ledger().owe) do
		if not e.paid and (tonumber(e.gold) or 0) > 0 then return e end
	end
	return nil
end

function bounty.fillMail(e)
	if not e then return false end
	local ok = pcall(function()
		if type(MailFrameTab_OnClick) == "function" then MailFrameTab_OnClick(nil, 2) end
		SendMailNameEditBox:SetText(e.to)
		SendMailSubjectEditBox:SetText("Bounty: " .. (e.target or "?"))
		if type(MoneyInputFrame_SetCopper) == "function" and SendMailMoney then
			MoneyInputFrame_SetCopper(SendMailMoney, math.floor(tonumber(e.gold) or 0) * 10000)
		end
	end)
	if ok then
		pending = { entry = e, at = GetTime() }
		core().chat("Filled in: " .. goldText(e.gold) .. " to " .. e.to .. " for " .. (e.target or "?") .. ". Check it, then press Send.")
	else
		core().chat("Couldn't fill in the mail. Send " .. e.to .. " " .. goldText(e.gold) .. " by hand, then mark it paid on the Bounties page.")
	end
	return ok
end

function bounty.markPaid(e)
	if not e then return end
	e.paid = true
	-- our payment: the claim's history shows it, and the guild hears (the hunter's "owed" clears)
	if e.to and e.guid and e.t then
		local h = bounty.findClaim(e.guid, e.t)
		if h then
			local p = h.posters[e.poster or bounty.myName()] or { gold = e.gold }
			p.paid = true
			h.posters[e.poster or bounty.myName()] = p
		end
		bounty.send("P", { e.guid, e.t, e.gold or 0, e.to })
	end
	bounty.changed()
	bounty.refreshPay()
end

function bounty.refreshPay()
	if not payButton then return end
	local e = bounty.unpaid()
	local mail = rawget(_G, "MailFrame")
	if not e or not (mail and mail.IsShown and mail:IsShown()) then payButton:Hide() return end
	payButton.entry = e
	if payButton.text then payButton.text:SetText("Pay bounty: " .. e.to .. " " .. goldText(e.gold)) end
	payButton:SetWidth(math.max(150, ((payButton.text and payButton.text:GetStringWidth()) or 120) + 24))
	payButton:Show()
end

function bounty.mailShown()
	if not bounty.unpaid() then
		if payButton then payButton:Hide() end
		return
	end
	local mail = rawget(_G, "MailFrame")
	if not mail then return end
	if not payButton and ns.ui and ns.ui.kit and ns.ui.kit.makeButton then
		payButton = ns.ui.kit.makeButton(mail, "Pay bounty", function(self) bounty.fillMail(self.entry or bounty.unpaid()) end, "primary", 170, 26)
		payButton:SetPoint("TOPLEFT", mail, "TOPRIGHT", 8, -30)
		payButton:SetFrameStrata("HIGH")
	end
	bounty.refreshPay()
end

-- ---------------------------------------------------------------------------------------------
-- /sks bounty [gold] [note] on the targeted enemy, or /sks bounty <name> <gold> [note] for a
-- player on the KOS list; /sks bounty off <name>; /sks bounties: the page
-- ---------------------------------------------------------------------------------------------
function bounty.targetEnemy()
	local ok, guid, name, class = pcall(function()
		if not UnitExists("target") or not UnitIsPlayer("target") or not UnitCanAttack("player", "target") then return nil end
		local _, classFile = UnitClass("target")
		return UnitGUID("target"), GetUnitName("target", true), classFile
	end)
	if ok and isPlayerGUID(guid) and cleanName(name) then return guid, cleanName(name), usable(class) and class or nil end
	return nil
end

-- A KOS list entry by (first) name: guid, name
function bounty.kosByName(typed)
	if not (ns.kos and ns.kos.sorted) then return nil end
	typed = strlower(strtrim(typed or ""))
	if typed == "" then return nil end
	for _, item in ipairs(ns.kos.sorted()) do
		local n = strlower(item.entry.name or "")
		if isPlayerGUID(item.key) and (n == typed or strlower((strsplit(" ", n))) == typed) then return item.key, item.entry.name end
	end
	return nil
end

function bounty.slash(text)
	local rest = strtrim((strmatch(text or "", "^%s*%a+%s*(.*)$") or ""))
	if rest == "" then
		if ns.ui and ns.ui.open then ns.ui.open("bounty") end
		return
	end
	local off = strmatch(rest, "^[Oo][Ff][Ff]%s+(.+)$") or strmatch(rest, "^[Ww]ithdraw%s+(.+)$")
	if off then
		local guid = bounty.kosByName(off)
		for _, b in ipairs(bounty.mine()) do if strlower(b.name or "") == strlower(off) then guid = b.target end end
		core().chat(guid and bounty.withdraw(guid) and ("Your bounty on " .. off .. " is down.") or ("You have no bounty on " .. off .. "."))
		return
	end
	local guid, name, class, gold, note
	local first, after = strmatch(rest, "^(%S+)%s*(.*)$")
	if tonumber(first) then
		guid, name, class = bounty.targetEnemy()
		gold, note = tonumber(first), after
		if not guid then core().chat("Target an enemy player first, or: /sks bounty <name on your KOS list> <gold> [note]") return end
	else
		-- a name (one or two words) then the gold
		local n1, g1, n1rest = strmatch(rest, "^(%S+)%s+(%d+)%s*(.*)$")
		local n2, g2, n2rest = strmatch(rest, "^(%S+%s+%S+)%s+(%d+)%s*(.*)$")
		local tg, tn, tc = bounty.targetEnemy()
		for _, try in ipairs({ { n2, g2, n2rest }, { n1, g1, n1rest } }) do
			if try[1] and not guid then
				local typed = strlower(try[1])
				if tg and (typed == strlower(tn) or typed == strlower((strsplit(" ", tn)))) then
					guid, name, class = tg, tn, tc
				else
					guid, name = bounty.kosByName(try[1])
				end
				if guid then gold, note = tonumber(try[2]), try[3] end
			end
		end
		if not guid then
			core().chat("Usage: /sks bounty <gold> [note] with an enemy targeted, or /sks bounty <name on your KOS list> <gold> [note]")
			return
		end
	end
	local ok, res = bounty.post(guid, name, gold, note ~= "" and note or nil, nil, class)
	core().chat(ok and ("Bounty posted: " .. name .. ", " .. goldText(gold) .. ". Your guild can see it.") or ("No bounty: " .. tostring(res) .. "."))
end

-- Open the Bounties page with a player picked (the radar's menu)
function bounty.openFor(guid, name, class)
	bounty.picked = isPlayerGUID(guid) and { guid = guid, name = cleanName(name), class = class } or nil
	if ns.ui and ns.ui.open then ns.ui.open("bounty") end
end

-- ---------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------
local watch = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED",
	"MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS" }) do
	pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(_, event, a, b)
	if not (ns.core and ns.core.db()) then return end
	if event == "PLAYER_ENTERING_WORLD" then
		if not (a or b) then return end
		bounty.loginAt = GetTime()
		-- (once the guild is known) ask for the guild's bounties, and send ours
		C_Timer.After(18, function()
			if not bounty.on() then return end
			bounty.prune()
			bounty.send("L", {})
			bounty.sendMine()
		end)
	elseif event == "PLAYER_TARGET_CHANGED" then
		pcall(bounty.sight, "target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		pcall(bounty.sight, "mouseover")
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		if usable(a) then pcall(bounty.sight, a) end
	elseif event == "MAIL_SHOW" then
		pcall(bounty.mailShown)
	elseif event == "MAIL_CLOSED" then
		if payButton then payButton:Hide() end
		pending = nil
	elseif event == "MAIL_SEND_SUCCESS" then
		-- the mail we filled in went: that bounty is paid
		if pending and GetTime() - pending.at < 300 then
			local e = pending.entry
			pending = nil
			bounty.markPaid(e)
			core().chat("Bounty paid: " .. goldText(e.gold) .. " to " .. e.to .. ".")
		end
		pcall(bounty.refreshPay)
	end
end)
