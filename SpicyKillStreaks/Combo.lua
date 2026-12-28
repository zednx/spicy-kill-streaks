-- Spicy Kill Streaks: team combos. Kills by anyone in your party (or raid) within a few seconds of
-- each other chain into one TEAM COMBO xN: who got them, a chilli for each kill and a bar that
-- drains until the chain breaks, then a short summary with the MVP. Every member running the addon
-- works the chain out from the same kills, so it shows on all their screens with no message of
-- its own (and nothing new for older versions to trip on).
--
-- Kills come from:
--   ours         registerKill (SpicyKillStreaks.lua): player kills, not duels, ganks or NPCs
--   a member's   PARTY_KILL naming a group member (or their pet) as the attacker, outside
--                battlegrounds; and their own K message (when they run the addon and
--                share with the party), which also arrives when they're out of PARTY_KILL's range.
--                The same kill through both counts once (combo.SAME_KILL).
--   tests        a party member's T message (Sharing > Send a test kill): it chains like a kill,
--                but the combo is no record
-- Battlegrounds: none. 40 players and hidden killing blows would make every fight one long combo.
-- A chain needs two different people in it before it shows: one player's kills are a multikill.
-- How many seconds keep a chain going is the party leader's setting, so every screen agrees: the
-- leader's addon sends it to the group (the "P" message) when the group changes or they change it.
-- Without one (a leader on an older version, or not sharing with the party), our own setting.
-- Talks to SpicyKillStreaks.lua through ns.core.
local _, ns = ...
local combo = {}
ns.combo = combo

local function core() return ns.core end
local function S() return ns.core.special end
local function P() return ns.core.db().profile end
local function isSecret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
local function usable(v) return type(v) == "string" and not isSecret(v) and v ~= "" end
local function shown(v) return isSecret(v) and "<secret>" or tostring(v) end
local function log(...)
	local c = ns.core
	if not (c and c.isDebugOn and c.isDebugOn()) then return end
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = shown((select(i, ...))) end
	c.debugLog.add(table.concat(parts, " "))
end

combo.WINDOW = 15         -- seconds from one kill to the next that keep the chain going (profile.combo.window)
combo.WINDOW_MIN, combo.WINDOW_MAX = 4, 20
combo.SAME_KILL = 4       -- seconds: one kill through PARTY_KILL and their message counts once
combo.MAX_CHILLIES = 10
combo.MAX_NAMES = 5
combo.END_LIFE = 4        -- the summary's seconds on screen
combo.FADE = 0.8
combo.BAR_W, combo.BAR_H = 260, 6
combo.FONT_FALLBACK = "Fonts\\FRIZQT__.TTF"
combo.CHILLI = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Chilli"
combo.WHITE = "Interface\\Buttons\\WHITE8X8"
combo.GLOW = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Heat\\glow"

-- The callout climbs: hotter colours and a new line under it as the chain grows (8 and up: the last)
combo.TIERS = {
	[2] = { tag = "Tag team!", color = { 1, 0.82, 0.25 } },
	[3] = { tag = "Hat trick!", color = { 1, 0.64, 0.16 } },
	[4] = { tag = "Four-alarm fire!", color = { 1, 0.45, 0.12 } },
	[5] = { tag = "Wolf pack!", color = { 1, 0.27, 0.14 } },
	[6] = { tag = "Scoville overload!", color = { 1, 0.22, 0.45 } },
	[7] = { tag = "Total party carnage!", color = { 0.9, 0.35, 1 } },
	[8] = { tag = "CALL THE FIRE BRIGADE!", color = { 1, 0.96, 0.86 } },
}
function combo.tier(n)
	n = math.floor(tonumber(n) or 2)
	if n < 2 then n = 2 elseif n > 8 then n = 8 end
	return combo.TIERS[n]
end

local function hex(c) return string.format("ff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

-- ---------------------------------------------------------------------------------------------
-- Settings and where we are
-- ---------------------------------------------------------------------------------------------
function combo.cfg()
	local p = P()
	p.combo = p.combo or {}
	return p.combo
end
function combo.clampWindow(w)
	w = math.floor(tonumber(w) or combo.WINDOW)
	if w < combo.WINDOW_MIN then return combo.WINDOW_MIN elseif w > combo.WINDOW_MAX then return combo.WINDOW_MAX end
	return w
end
-- Our own setting (what we send when we lead)
function combo.ownWindow() return combo.clampWindow(combo.cfg().window) end

-- The seconds in force: the party leader's, once their addon has told us, else our own
combo.leader = nil -- { guid, window, name }: the last "P" from the group's leader
function combo.window()
	local lead = combo.leaderSetting()
	return lead and lead.window or combo.ownWindow()
end

-- The leader's setting while they're still our leader (nil when we lead, or haven't heard)
function combo.leaderSetting()
	local lead = combo.leader
	if not lead or not combo.grouped() then return nil end
	local unit = combo.memberUnit(lead.guid)
	if not unit then return nil end
	local ok, yes = pcall(UnitIsGroupLeader, unit)
	if not ok or not yes or isSecret(yes) then return nil end
	return lead
end

function combo.weLead()
	if not combo.grouped() then return false end
	local ok, yes = pcall(UnitIsGroupLeader, "player")
	return ok and yes and not isSecret(yes) and true or false
end

-- We lead: tell the group our setting ("P", version, seconds, our GUID). Party sharing must be on.
function combo.announce()
	if not combo.weLead() or combo.where() ~= "none" or combo.cfg().enabled == false then return false end
	local c, sp = core(), S()
	local sync = P().sync or {}
	if not sync.shareparty or (sp.scopeAllows and not sp.scopeAllows("party")) then return false end
	local channel = c.groupChannel and c.groupChannel()
	if not channel then return false end
	log("combo: we lead; telling the group our", combo.ownWindow(), "seconds")
	return c.sendAddonMessage(table.concat({ "P", c.VERSION, tostring(combo.ownWindow()), c.playerGUID() or "" }, "\t"), channel)
end
-- A moment after the group changes (joins come in bursts), or our setting does
function combo.announceSoon()
	if combo.announcePending then return end
	combo.announcePending = true
	C_Timer.After(2, function()
		combo.announcePending = false
		pcall(combo.announce)
	end)
end

-- The leader's "P": taken only from the group, from whoever leads it right now
function combo.receive(sender, channel, fields)
	if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "INSTANCE_CHAT" then return end
	if type(fields) ~= "table" or #fields < 4 then return end
	local w, guid = tonumber(fields[3]), fields[#fields]
	if not w or not usable(guid) or #guid > 60 then return end
	local unit = combo.memberUnit(guid)
	if not unit then return end
	local ok, yes = pcall(UnitIsGroupLeader, unit)
	if not ok or not yes or isSecret(yes) then
		log("combo: a window setting from", sender, "who doesn't lead the group - ignored")
		return
	end
	local okN, name = pcall(UnitName, unit)
	combo.leader = { guid = guid, window = combo.clampWindow(w), name = okN and usable(name) and (strmatch(name, "^[^%s%-]+") or name) or nil }
	log("combo: the leader's setting:", combo.leader.window, "seconds")
end
function combo.on()
	if combo.cfg().enabled == false then return false end
	-- (the minimap menu's "just me" or "guild only" for this session)
	local sp = S()
	if sp.scopeAllows and not sp.scopeAllows("party") then return false end
	return true
end

-- "none", or "pvp" in a battleground
function combo.where()
	local ok, inInstance, kind = pcall(IsInInstance)
	if not ok or not inInstance or isSecret(kind) then return "none" end
	if kind == "pvp" then return "pvp" end
	return "none"
end

function combo.grouped()
	local ok, yes = pcall(IsInGroup)
	return ok and yes and not isSecret(yes) and true or false
end

-- The group unit with this GUID (a pet's owner for a pet's), or nil. Walked, not looked up with
-- UnitTokenFromGUID, which can answer "target" or a nameplate before the member.
function combo.memberUnit(guid)
	if not usable(guid) then return nil end
	local okR, raid = pcall(IsInRaid)
	raid = okR and raid and not isSecret(raid)
	local okN, n = pcall(GetNumGroupMembers)
	n = (okN and type(n) == "number" and not isSecret(n)) and n or 0
	local prefix, count = raid and "raid" or "party", raid and math.min(n, 40) or math.min(math.max(n - 1, 0), 4)
	for i = 1, count do
		local unit = prefix .. i
		for _, u in ipairs({ unit, prefix .. "pet" .. i }) do
			local ok, g = pcall(UnitGUID, u)
			if ok and usable(g) and g == guid then return unit end
		end
	end
	return nil
end

local function firstName(name)
	if not usable(name) then return nil end
	return strmatch(name, "^[^%s%-]+") or name
end
local function victimKey(name)
	local first = firstName(name)
	return first and strlower(first) or nil
end

function combo.who(unit)
	local okN, name = pcall(UnitName, unit)
	local okG, guid = pcall(UnitGUID, unit)
	local okC, _, class = pcall(UnitClass, unit)
	return {
		key = okG and usable(guid) and guid or unit,
		name = (okN and firstName(name)) or "Teammate",
		class = okC and usable(class) and class or nil,
	}
end

-- ---------------------------------------------------------------------------------------------
-- Kills in
-- ---------------------------------------------------------------------------------------------
-- Our own player kill (registerKill, after the tests and ganks are out of the way)
function combo.ownKill(victim)
	if not combo.on() or combo.where() == "pvp" or not combo.grouped() then return end
	local me = combo.who("player")
	me.you = true
	combo.add(me, victimKey(victim), "own")
end

-- PARTY_KILL: a group member's (or their pet's) killing blow on a player
function combo.memberKill(attackerGUID, targetGUID, victimName)
	if not combo.on() or combo.where() ~= "none" then return end
	if not usable(attackerGUID) or not usable(targetGUID) or strsub(targetGUID, 1, 7) ~= "Player-" then return end
	local unit = combo.memberUnit(attackerGUID)
	if not unit then return end
	-- (a grey-level victim is a gank: shamed, not chained; their message says so too)
	local sp = S()
	if P().dogank and usable(victimName) and sp.gankCandidate and sp.gankCandidate(victimName) then
		log("combo: a member's gank of", victimName, "- not chained")
		return
	end
	combo.add(combo.who(unit), victimKey(victimName), "kill")
end

-- A party member's own message about their kill (K), or a test kill (T): SPECIAL.allyEvent
function combo.allyKill(info)
	if type(info) ~= "table" or (info.kind ~= "K" and info.kind ~= "T") then return end
	if not combo.on() or combo.where() ~= "none" then return end
	local guid = info.guid
	if not usable(guid) or strsub(guid, 1, 7) ~= "Player-" or guid == core().playerGUID() then return end
	local unit = combo.memberUnit(guid)
	if not unit then return end -- (a guildmate or friend outside our group)
	local who = combo.who(unit)
	who.key = guid
	who.name = firstName(info.who) or who.name
	who.class = usable(info.class) and info.class or who.class
	combo.add(who, victimKey(info.other), "msg", info.kind == "T")
end

-- The same kill through PARTY_KILL and their message counts once: the same killer, a few seconds
-- apart, through the other source, with the same victim (or one of them unnamed). Through the same
-- source, only the same victim again is a repeat.
combo.recent = {}
local function duplicate(killer, victim, source, now)
	local keep = {}
	local dupe = false
	for _, r in ipairs(combo.recent) do
		if now - r.at <= combo.SAME_KILL then
			keep[#keep + 1] = r
			if not dupe and r.killer == killer and not r.matched then
				local same = victim and r.victim and victim == r.victim
				if r.source ~= source and (same or not victim or not r.victim) then
					r.matched, dupe = true, true
				elseif r.source == source and same then
					dupe = true
				end
			end
		end
	end
	if #keep > 30 then table.remove(keep, 1) end
	combo.recent = keep
	if not dupe then keep[#keep + 1] = { killer = killer, victim = victim, source = source, at = now } end
	return dupe
end

function combo.isTeam(chain)
	return chain ~= nil and chain.people >= 2 and chain.kills >= 2
end

function combo.add(who, victim, source, test)
	local now = GetTime()
	local chain = combo.chain
	if chain and chain.demo then
		combo.chain, chain = nil, nil -- (a real kill ends the Show button's sample)
	end
	if chain and now - chain.last > combo.window() then
		combo.finish()
		chain = nil
	end
	if duplicate(who.key, victim, source, now) then
		log("combo: the same kill again (" .. source .. "):", who.name, victim or "?")
		return
	end
	if not chain then
		chain = { kills = 0, people = 0, started = now, last = now, members = {}, order = {} }
		combo.chain = chain
	end
	chain.kills = chain.kills + 1
	chain.last = now
	chain.test = chain.test or test or nil
	local m = chain.members[who.key]
	if not m then
		m = { name = who.name or "Teammate", class = who.class, you = who.you, n = 0, first = now }
		chain.members[who.key] = m
		chain.order[#chain.order + 1] = who.key
		chain.people = chain.people + 1
	end
	m.n = m.n + 1
	chain.latest = who.key
	log("combo:", who.name, "(" .. source .. ") - kill", chain.kills, "in the chain,", chain.people,
		chain.people == 1 and "person" or "people", victim and ("- victim " .. victim) or "")
	if combo.isTeam(chain) then combo.hit(chain) end
	C_Timer.After(combo.window() + 0.1, function() combo.check(chain) end)
end

-- The chain's time is up: finish it (a later kill already moved its end on)
function combo.check(chain)
	if combo.chain ~= chain or not chain then return end
	if chain.demo then
		if GetTime() >= (chain.demoEnd or 0) then combo.finish() end
		return
	end
	if GetTime() - chain.last >= combo.window() then combo.finish() end
end

-- Leaving the group, or going into a battleground: the chain is over
function combo.groupCheck()
	local chain = combo.chain
	if not chain or chain.demo then return end
	if combo.where() == "pvp" or (combo.where() == "none" and not combo.grouped()) then combo.finish() end
end

-- ---------------------------------------------------------------------------------------------
-- Out: each kill in a team chain, and its end
-- ---------------------------------------------------------------------------------------------
-- The stinger climbs a level a kill from x2 (profile.combo.sound: a set, or "none")
function combo.level(n) return math.max(1, math.min((n or 2) - 1, 5)) end

function combo.hit(chain, forced)
	local c = combo.cfg()
	local set = c.sound or "inferno"
	if set ~= "none" and ns.stingers then pcall(ns.stingers.play, set, combo.level(chain.kills), forced) end
	if not combo.screenOK(forced) then return end
	combo.draw(chain, false)
	core().celebrate("combo", chain.kills)
end

function combo.screenOK(forced)
	if forced then return true end
	if not P().doscreen then return false end
	local sp = S()
	return not (sp.quietScreen and sp.quietScreen())
end

-- Who was in it, best first: { { name, class, n, you }, ... }
function combo.ranking(chain)
	local list = {}
	for i, key in ipairs(chain.order) do
		local m = chain.members[key]
		list[#list + 1] = { name = m.name, class = m.class, n = m.n, you = m.you, i = i }
	end
	table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.i < b.i end)
	return list
end

-- The MVP: the one with the most kills in it, if they have more than anyone else (and 2+)
function combo.mvp(chain)
	local list = combo.ranking(chain)
	local top, second = list[1], list[2]
	if top and top.n >= 2 and (not second or top.n > second.n) then return top end
	return nil
end

local function coloured(m)
	local label = m.you and "You" or m.name
	return S().classColored and S().classColored(label, m.class) or label
end

-- "Bob x2   You x1   Ann x1" in the order they joined; the newest scorer bright, the rest dimmed
function combo.namesLine(chain, final)
	local parts = {}
	for i, key in ipairs(chain.order) do
		if i > combo.MAX_NAMES then
			parts[#parts + 1] = "|cffa89c90+" .. (#chain.order - combo.MAX_NAMES) .. " more|r"
			break
		end
		local m = chain.members[key]
		local count = " |cffffffffx" .. m.n .. "|r"
		if final or key == chain.latest then
			parts[#parts + 1] = coloured(m) .. count
		else
			parts[#parts + 1] = "|cffa89c90" .. (m.you and "You" or m.name) .. " x" .. m.n .. "|r"
		end
	end
	return table.concat(parts, "   ")
end

function combo.finish()
	local chain = combo.chain
	combo.chain = nil
	if not chain or not combo.isTeam(chain) then return end
	local secs = math.max(1, math.floor(chain.last - chain.started + 0.5))
	local mvp = combo.mvp(chain)
	local mine = 0
	for _, key in ipairs(chain.order) do
		local m = chain.members[key]
		if m.you then mine = m.n end
	end
	chain.secs, chain.mvp = secs, mvp
	log("combo: over at x" .. chain.kills, "in", secs, "s,", chain.people, "people", chain.test and "(a test)" or "")
	if combo.screenOK(chain.demo) then combo.draw(chain, true) end
	if chain.demo then return end
	local c = combo.cfg()
	if P().dochat and c.chat ~= false then
		local parts = {}
		for _, m in ipairs(combo.ranking(chain)) do parts[#parts + 1] = (m.you and "You" or m.name) .. " " .. m.n end
		core().chat("Team combo x" .. chain.kills .. " in " .. secs .. "s: " .. table.concat(parts, ", ") .. "."
			.. (mvp and (" MVP: " .. (mvp.you and "you" or mvp.name) .. "!") or "") .. (chain.test and " (test)" or ""))
	end
	if not chain.test then
		S().feat("teamCombo", { n = chain.kills, people = chain.people, mine = mine, secs = secs, mvp = mvp and mvp.you or nil })
	end
end

-- ---------------------------------------------------------------------------------------------
-- The card: TEAM COMBO xN at the top of the screen, a chilli a kill, who got them and the bar
-- ---------------------------------------------------------------------------------------------
local function setFont(fs, size, flags)
	fs:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, size, flags or "THICKOUTLINE")
	local fx = P().fx or {}
	local path = S().fontPath and S().fontPath(fx.font)
	if path then pcall(fs.SetFont, fs, path, size, flags or "THICKOUTLINE") end
end

local function easeOutBack(x)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

function combo.frame()
	if combo.card then return combo.card end
	local f = CreateFrame("Frame", "SpicyKillStreaksTeamCombo", UIParent)
	f:SetSize(460, 150)
	f:SetFrameStrata("HIGH")
	f:Hide()
	-- the title scales on its own for the punch
	f.holder = CreateFrame("Frame", nil, f)
	f.holder:SetSize(460, 50)
	f.holder:SetPoint("TOP", f, "TOP", 0, 0)
	f.title = f.holder:CreateFontString(nil, "OVERLAY")
	f.title:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, 38, "THICKOUTLINE")
	f.title:SetPoint("CENTER", f.holder, "CENTER", 0, 0)
	f.title:SetShadowOffset(2, -2)
	f.title:SetShadowColor(0, 0, 0, 0.9)
	f.tag = f:CreateFontString(nil, "OVERLAY")
	f.tag:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, 17, "OUTLINE")
	f.tag:SetPoint("TOP", f.holder, "BOTTOM", 0, -2)
	f.tag:SetShadowOffset(1, -1)
	f.tag:SetShadowColor(0, 0, 0, 0.9)
	f.chillies = {}
	for i = 1, combo.MAX_CHILLIES do
		local t = f:CreateTexture(nil, "ARTWORK")
		t:SetTexture(combo.CHILLI)
		t:SetSize(20, 20)
		t:Hide()
		f.chillies[i] = t
	end
	f.more = f:CreateFontString(nil, "OVERLAY")
	f.more:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, 13, "OUTLINE")
	f.names = f:CreateFontString(nil, "OVERLAY")
	f.names:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, 14, "OUTLINE")
	f.names:SetShadowOffset(1, -1)
	f.names:SetShadowColor(0, 0, 0, 0.9)
	f.barBg = f:CreateTexture(nil, "BACKGROUND")
	f.barBg:SetTexture(combo.WHITE)
	f.barBg:SetVertexColor(0, 0, 0, 0.55)
	f.bar = f:CreateTexture(nil, "ARTWORK")
	f.bar:SetTexture(combo.WHITE)
	f.mvp = f:CreateFontString(nil, "OVERLAY")
	f.mvp:SetFont(STANDARD_TEXT_FONT or combo.FONT_FALLBACK, 15, "OUTLINE")
	f.mvp:SetShadowOffset(1, -1)
	f.mvp:SetShadowColor(0, 0, 0, 0.9)
	f:SetScript("OnUpdate", function(self, dt) combo.step(self, dt) end)
	-- (moving it: combo.unlock shows it with this behind, to drag; right-click to finish)
	f.bg = f:CreateTexture(nil, "BACKGROUND", nil, -1)
	f.bg:SetAllPoints()
	f.bg:SetColorTexture(0.91, 0.33, 0.16, 0.22)
	f.bg:Hide()
	f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, -16)
	f.hint:SetText("Drag to move - right-click when done")
	f.hint:Hide()
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint(1)
		if point then combo.cfg().point = { point, rel or point, x, y } end
	end)
	f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then combo.unlock(false) end end)
	combo.card = f
	return f
end

-- Where it sits: where the player put it (profile.combo.point), or high up in the middle
function combo.place(f)
	local pt = combo.cfg().point
	f:ClearAllPoints()
	if type(pt) == "table" and pt[1] then
		f:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -110)
	end
end

-- Lay the card out for the chain as it is now. final: the summary (the chain is over).
function combo.draw(chain, final)
	local f = combo.frame()
	local scale = (P().fx and P().fx.scale) or 1
	f:SetScale(scale > 0 and scale or 1)
	local n = chain.kills
	local tier = combo.tier(n)
	local c = tier.color
	f.color = c
	setFont(f.title, final and 34 or (n >= 6 and 44 or 40))
	f.title:SetText((final and "COMBO " or "TEAM COMBO ") .. "|cffffffffx" .. n .. "|r" .. (final and "!" or ""))
	f.title:SetTextColor(c[1], c[2], c[3])
	setFont(f.tag, 17, "OUTLINE")
	if final then
		f.tag:SetText(n .. " kills in " .. (chain.secs or 0) .. "s" .. (chain.test and "  (test)" or ""))
		f.tag:SetTextColor(1, 0.91, 0.84)
	else
		f.tag:SetText(tier.tag)
		f.tag:SetTextColor(0.95, 0.76, 0.31)
	end
	-- a chilli a kill, in a centred row; the newest pops in
	local shownN = math.min(n, combo.MAX_CHILLIES)
	local size, gap = 20, 3
	local rowW = shownN * size + (shownN - 1) * gap
	for i, t in ipairs(f.chillies) do
		t:ClearAllPoints()
		if i <= shownN then
			t:SetPoint("TOPLEFT", f.tag, "BOTTOM", -rowW / 2 + (i - 1) * (size + gap), -6)
			t:SetSize(size, size)
			t:SetVertexColor(1, 1, 1, 1)
			t:Show()
		else
			t:Hide()
		end
	end
	setFont(f.more, 13, "OUTLINE")
	f.more:ClearAllPoints()
	f.more:SetPoint("LEFT", f.tag, "BOTTOM", rowW / 2 + 6, -16)
	f.more:SetText(n > combo.MAX_CHILLIES and ("|cffffffff+" .. (n - combo.MAX_CHILLIES) .. "|r") or "")
	setFont(f.names, 14, "OUTLINE")
	f.names:ClearAllPoints()
	f.names:SetPoint("TOP", f.tag, "BOTTOM", 0, -32)
	f.names:SetText(combo.namesLine(chain, final))
	-- the bar drains from the last kill until the chain breaks (gone in the summary)
	f.barBg:ClearAllPoints()
	f.barBg:SetPoint("TOP", f.names, "BOTTOM", 0, -6)
	f.barBg:SetSize(combo.BAR_W + 2, combo.BAR_H + 2)
	f.bar:ClearAllPoints()
	f.bar:SetPoint("LEFT", f.barBg, "LEFT", 1, 0)
	f.bar:SetSize(combo.BAR_W, combo.BAR_H)
	f.bar:SetVertexColor(c[1], c[2], c[3], 1)
	f.barBg:SetShown(not final)
	f.bar:SetShown(not final)
	-- Modern (a style other than the Original): the tier's colour glows behind the title, and the bar gets a shine
	local modern = ns.ui and ns.ui.theme and ns.ui.theme() == "spicy" and not (ns.ui.kit and ns.ui.kit.plain and ns.ui.kit.plain())
	if modern and not f.aura then
		f.aura = f:CreateTexture(nil, "BACKGROUND", nil, -2)
		f.aura:SetTexture(combo.GLOW)
		f.aura:SetBlendMode("ADD")
		f.shine = f:CreateTexture(nil, "ARTWORK", nil, 2)
		f.shine:SetTexture(combo.WHITE)
		f.shine:SetPoint("TOPLEFT", f.bar, "TOPLEFT")
		f.shine:SetPoint("TOPRIGHT", f.bar, "TOPRIGHT")
		f.shine:SetHeight(math.max(1, math.floor(combo.BAR_H / 2)))
		f.shine:SetVertexColor(1, 1, 1, 0.35)
	end
	if f.aura then
		f.aura:SetShown(modern and true or false)
		f.shine:SetShown(modern and not final and true or false)
		f.aura:ClearAllPoints()
		f.aura:SetPoint("CENTER", f.holder, "CENTER", 0, -4)
		f.aura:SetSize(final and 380 or 440, final and 120 or 140)
		f.aura:SetVertexColor(c[1], c[2], c[3], final and 0.35 or 0.45)
	end
	setFont(f.mvp, 15, "OUTLINE")
	f.mvp:ClearAllPoints()
	f.mvp:SetPoint("TOP", f.names, "BOTTOM", 0, -6)
	local mvp = final and chain.mvp
	f.mvp:SetText(mvp and ("|cffffd100MVP:|r " .. coloured(mvp) .. " |cffffffff(" .. mvp.n .. ")|r") or "")
	f.chain, f.final = chain, final
	if f.moving then combo.place(f); f:SetAlpha(1); f:Show(); return end
	f.pop = 0
	f.punch = final and 1.25 or (n >= 5 and 1.9 or 1.6)
	if final then f.ended = 0 else f.ended = nil end
	if not f:IsShown() then f.t = 0 end
	combo.place(f)
	combo.step(f, 0)
	f:Show()
end

-- A frame of the card's motion (OnUpdate; the smoke test calls it too)
function combo.step(f, dt)
	if f.moving then return end
	dt = dt or 0
	f.t = (f.t or 0) + dt
	f.pop = (f.pop or 0) + dt
	-- the title punches in on each kill
	local x = math.min(f.pop / 0.3, 1)
	local punch = f.punch or 1.6
	f.holder:SetScale(math.max(punch + (1 - punch) * easeOutBack(x), 0.05))
	-- the newest chilli pops
	local chain = f.chain
	local n = chain and math.min(chain.kills, combo.MAX_CHILLIES) or 0
	local newest = f.chillies[n]
	if newest and not f.final then
		local p = math.min(f.pop / 0.25, 1)
		local s = 20 * (1.8 - 0.8 * easeOutBack(p))
		newest:SetSize(math.max(s, 1), math.max(s, 1))
	end
	local alpha = math.min((f.t or 0) / 0.15, 1)
	if f.final then
		f.ended = (f.ended or 0) + dt
		local left = combo.END_LIFE - f.ended
		if left <= 0 then f:Hide(); return end
		if left < combo.FADE then alpha = left / combo.FADE end
	elseif chain then
		-- the bar: how long until the chain breaks; it flickers in the last two seconds
		local w = chain.demo and (chain.demoWindow or combo.window()) or combo.window()
		local left = w - (GetTime() - chain.last)
		local frac = math.max(0, math.min(left / w, 1))
		f.bar:SetWidth(math.max(1, combo.BAR_W * frac))
		local c = f.color or { 1, 0.5, 0.2 }
		if left < 2 then
			local flick = 0.55 + 0.45 * math.sin((f.t or 0) * 22)
			f.bar:SetVertexColor(c[1], c[2], c[3], flick)
		else
			f.bar:SetVertexColor(c[1], c[2], c[3], 1)
		end
		if left <= 0 then combo.check(chain) end
	end
	f:SetAlpha(math.max(alpha, 0))
end

-- ---------------------------------------------------------------------------------------------
-- Show, Move and Reset (Sharing > Team combos), and the settings window's preview
-- ---------------------------------------------------------------------------------------------
combo.SAMPLE = {
	{ name = "Bob", class = "ROGUE" }, { you = true }, { name = "Ann", class = "MAGE" }, { name = "Bob", class = "ROGUE" },
	{ name = "Grug", class = "WARRIOR" }, { name = "Bob", class = "ROGUE" },
}
combo.DEMO_GAP = 0.7

-- A sample chain on the real card, with its sound (nothing counted)
function combo.demo()
	if combo.chain and not combo.chain.demo then return false end -- (a real one is running: leave it be)
	combo.demoGen = (combo.demoGen or 0) + 1
	local gen = combo.demoGen
	local chain = { kills = 0, people = 0, started = GetTime(), last = GetTime(), members = {}, order = {}, demo = true }
	combo.chain = chain
	local okC, _, myClass = pcall(UnitClass, "player")
	for i, s in ipairs(combo.SAMPLE) do
		C_Timer.After((i - 1) * combo.DEMO_GAP, function()
			if combo.demoGen ~= gen or combo.chain ~= chain then return end
			local key = s.you and "you" or s.name
			local m = chain.members[key]
			if not m then
				m = { name = s.name or "You", class = s.you and (okC and myClass or nil) or s.class, you = s.you, n = 0 }
				chain.members[key] = m
				chain.order[#chain.order + 1] = key
				chain.people = chain.people + 1
			end
			m.n = m.n + 1
			chain.kills = chain.kills + 1
			chain.last, chain.latest = GetTime(), key
			chain.demoWindow = combo.window()
			if combo.isTeam(chain) then combo.hit(chain, true) end
			if i == #combo.SAMPLE then
				chain.demoEnd = GetTime() + 2.5
				C_Timer.After(2.6, function() if combo.demoGen == gen then combo.check(chain) end end)
			end
		end)
	end
end

function combo.unlock(on)
	local f = combo.frame()
	if on then
		f.moving = true
		local sample = { kills = 4, people = 3, members = {}, order = {}, last = GetTime(), started = GetTime(), latest = "Ann" }
		for _, s in ipairs({ { "Bob", "ROGUE", 2 }, { "You", nil, 1, true }, { "Ann", "MAGE", 1 } }) do
			sample.members[s[1]] = { name = s[1], class = s[2], n = s[3], you = s[4] }
			sample.order[#sample.order + 1] = s[1]
		end
		combo.draw(sample, false)
		f.bg:Show()
		f.hint:Show()
		f:EnableMouse(true)
	else
		f.moving = false
		f.bg:Hide()
		f.hint:Hide()
		f:EnableMouse(false)
		f:Hide()
	end
end

function combo.resetCard()
	combo.cfg().point = nil
	local f = combo.card
	if f and f:IsShown() then combo.place(f) end
end

-- The settings window's preview (Preview.lua's stage): x2, x3, x4 climbing, no sound
function combo.previewDemo()
	local pv = ns.preview
	if not pv then return end
	combo.previewGen = (combo.previewGen or 0) + 1
	local gen = combo.previewGen
	local steps = {
		{ 2, "|cfffff468Bob|r x1   |cffa89c90You x1|r" },
		{ 3, "|cffa89c90Bob x1   You x1|r   |cff3fc7ebAnn|r x1" },
		{ 4, "|cfffff468Bob|r x2   |cffa89c90You x1   Ann x1|r" },
	}
	for i, s in ipairs(steps) do
		C_Timer.After((i - 1) * 0.9, function()
			if combo.previewGen ~= gen or pv.playing() ~= "teamCombo" then return end
			local tier = combo.tier(s[1])
			pv.callout("TEAM COMBO x" .. s[1], { kind = "multi", color = tier.color, size = 34, sub = tier.tag .. "   " .. s[2] })
			if P().fx.sparkles then pv.sparkles(tier.color, (P().fx.sparklecount or 30) * (0.25 + 0.1 * s[1]), s[1] >= 3) end
			if s[1] >= 4 and P().fx.flash then pv.flash(tier.color) end
		end)
	end
end
if ns.preview and ns.preview.DEMOS then ns.preview.DEMOS.teamCombo = combo.previewDemo end

-- Leaving the group or going into a battleground ends a chain
do
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "GROUP_LEFT", "PLAYER_ENTERING_WORLD", "PARTY_LEADER_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
	ev:SetScript("OnEvent", function(_, event)
		if not (ns.core and ns.core.db and ns.core.db()) then return end
		pcall(combo.groupCheck)
		if event == "GROUP_LEFT" then combo.leader = nil end
		-- (we lead: newcomers, and a new leader's group, hear our setting)
		if combo.weLead() then combo.announceSoon() end
	end)
end
