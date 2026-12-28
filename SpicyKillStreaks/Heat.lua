-- Spicy Kill Streaks: Heat. A chilli gauge that fills with every kill and cools when you stop.
--
--   * Heat: 0 to 100. A kill adds KILL (more for a multikill, big game or payback; less for a
--     gank). After a kill it holds for GRACE seconds, then cools by COOL a minute. Dying douses it
--     to DOUSE of what it was.
--   * Peppers: the heat's tiers, Mild to Ghost Pepper, one kill apart; 100 is ON FIRE! (a Carolina
--     Reaper), which lasts until the heat cools below FIRE_OUT.
--   * The gauge: a small bar you can move, there while you have heat; flames lick up from it as it
--     climbs, and it burns when you're on fire.
--   * Others: nothing new is sent. Friends' kills and deaths already reach us (party, guild and
--     friends sharing: the K, Y and D messages), so their heat is worked out here the same way,
--     from what they share. It shows on their tooltip, in the Who's hot list, and as a line when
--     they catch fire. It works with friends on older versions too.
--
-- Times are wall-clock seconds (time()), so heat survives a /reload or a quick relog, and nothing
-- depends on a frame's OnUpdate running (hidden frames don't run theirs).
-- Talks to SpicyKillStreaks.lua through ns.core: fed by SPECIAL.feat (our kills, ganks and deaths)
-- and onFeedMessage (friends').
local ADDON, ns = ...

local heat = {}
ns.heat = heat

local function core() return ns.core end
local function S() return ns.core.special end
local function cfg() return ns.core.db().profile.heat end

heat.MAX = 100
heat.KILL = 20      -- a kill
heat.MULTI = 6      -- more per multikill level (double kill +6, triple +12...)
heat.BIG = 10       -- more for big game (a player 10+ levels above)
heat.PAYBACK = 6    -- more for a Retribution, a grudge settled or a friend avenged
heat.GANK = 8       -- a gank (a grey player) instead of a kill: cheap heat
heat.GRACE = 20     -- seconds the heat holds after a kill before it starts to cool
heat.COOL = 10      -- heat lost a minute after that (a pepper every two minutes)
heat.FIRE_OUT = 70  -- on fire until the heat cools below this
heat.DOUSE = 0.5    -- a death keeps this much of it
heat.LATELY = 600   -- "kills lately": the last ten minutes
heat.SHOW_FROM = 15 -- the least heat tooltips and Who's hot show
heat.SHU = 22000    -- Scoville units per point of heat (100 = 2.2 million: a Carolina Reaper)
heat.ALLIES_MAX = 80

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local CHILLI = MEDIA .. "Chilli"
local FLAME = MEDIA .. "Heat\\flame"
local GLOW = MEDIA .. "Heat\\glow"
local WHITE = "Interface\\Buttons\\WHITE8X8"
heat.ICON = "|T" .. CHILLI .. ":14|t"

-- The peppers. at: the least heat for it. A kill apart each; 100 is ON FIRE.
heat.TIERS = {
	{ key = "cold", at = 0, name = "Cold", color = { 0.55, 0.6, 0.66 } },
	{ key = "mild", at = 15, name = "Mild", pepper = "Bell pepper", color = { 0.55, 0.86, 0.3 } },
	{ key = "jalapeno", at = 35, name = "Jalapeño", pepper = "Jalapeño", color = { 0.98, 0.86, 0.25 } },
	{ key = "habanero", at = 55, name = "Habanero", pepper = "Habanero", color = { 1, 0.6, 0.15 } },
	{ key = "ghost", at = 75, name = "Ghost Pepper", pepper = "Ghost pepper", color = { 1, 0.36, 0.12 } },
	{ key = "fire", at = 100, name = "ON FIRE!", pepper = "Carolina Reaper", color = { 1, 0.17, 0.08 } },
}
heat.FIRE = heat.TIERS[#heat.TIERS]

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function usable(v) return not isSecret(v) and type(v) == "string" and v ~= "" end
local function isPlayerGUID(guid)
	return usable(guid) and #guid <= 40 and guid:match("^Player%-[%w%-]+$") ~= nil
end
local function hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
heat.hex = hex

function heat.now() return time() end

-- On? (Simple mode, the announcer alone, keeps it off unless it was switched on there)
function heat.on()
	local c = cfg()
	if not c.enabled then return false end
	if core().db().profile.mode == "classic" and rawget(c, "enabled") == nil then return false end
	return true
end

-- ---------------------------------------------------------------------------------------------
-- The maths, the same for us and for friends. A state: { v, at, fire, fireAt, fireKills, kills }
-- ---------------------------------------------------------------------------------------------
function heat.value(state, now)
	if type(state) ~= "table" or type(state.v) ~= "number" or type(state.at) ~= "number" then return 0 end
	local idle = (now or heat.now()) - state.at
	local v = state.v
	if idle > heat.GRACE then v = v - (idle - heat.GRACE) * heat.COOL / 60 end
	if v < 0 then return 0 end
	if v > heat.MAX then return heat.MAX end
	return v
end

-- When the heat (as it is now) cools below the fire line: a time()
function heat.fireEnds(state)
	local v = tonumber(state.v) or 0
	return (tonumber(state.at) or 0) + heat.GRACE + math.max(0, v - heat.FIRE_OUT) * 60 / heat.COOL
end

-- The fire went out by itself since we last looked? Returns how long it burned, or nil.
function heat.check(state, now)
	if type(state) ~= "table" or not state.fire then return nil end
	now = now or heat.now()
	if heat.value(state, now) >= heat.FIRE_OUT then return nil end
	local ended = math.min(heat.fireEnds(state), now)
	state.fire = false
	return math.max(0, ended - (state.fireAt or ended)), state.fireKills or 0
end

-- The pepper for an amount of heat (ON FIRE only while the fire burns)
function heat.tier(v, fire)
	if fire then return heat.FIRE, #heat.TIERS end
	for i = #heat.TIERS - 1, 1, -1 do
		if v >= heat.TIERS[i].at then return heat.TIERS[i], i end
	end
	return heat.TIERS[1], 1
end

-- Kills in the last LATELY seconds, and how many minutes back the first of them was
function heat.lately(state, now)
	now = now or heat.now()
	local n, first = 0, nil
	for _, at in ipairs(state and state.kills or {}) do
		if now - at <= heat.LATELY then
			n = n + 1
			if not first or at < first then first = at end
		end
	end
	return n, first and math.max(1, math.ceil((now - first) / 60)) or 0
end

-- Heat from a kill. Returns "fire" when it caught fire with this one.
function heat.add(state, amount, now)
	now = now or heat.now()
	local ended = heat.check(state, now)
	local v = math.min(heat.MAX, heat.value(state, now) + (amount or heat.KILL))
	state.v, state.at = v, now
	state.kills = state.kills or {}
	table.insert(state.kills, now)
	while #state.kills > 30 do table.remove(state.kills, 1) end
	if state.fire then
		state.fireKills = (state.fireKills or 0) + 1
	elseif v >= heat.MAX then
		state.fire, state.fireAt, state.fireKills = true, now, 1
		return "fire", ended
	end
	return nil, ended
end

-- A death: the heat drops to DOUSE of itself and cools at once (no grace). Returns how long a fire
-- it put out burned (or nil), and the kills in it.
function heat.douse(state, now)
	now = now or heat.now()
	local burned, kills = heat.check(state, now)
	local v = heat.value(state, now)
	if v <= 0 then return burned, kills end
	state.v, state.at = v * heat.DOUSE, now - heat.GRACE
	if state.fire then
		state.fire = false
		return math.max(0, now - (state.fireAt or now)), state.fireKills or 0
	end
	return burned, kills
end

-- "1.3M" / "440K" Scoville units
function heat.scoville(v)
	local shu = math.floor((v or 0) * heat.SHU + 0.5)
	if shu >= 1000000 then return string.format("%.1fM", shu / 1000000) end
	if shu >= 1000 then return string.format("%dK", math.floor(shu / 1000 + 0.5)) end
	return tostring(shu)
end

-- "5 kills in 3 min"
function heat.killsIn(n, mins)
	return n .. (n == 1 and " kill" or " kills") .. " in " .. math.max(1, mins or 1) .. " min"
end

local function clock(secs)
	secs = math.max(0, math.floor(secs + 0.5))
	return string.format("%d:%02d", math.floor(secs / 60), secs % 60)
end
heat.clock = clock

-- ---------------------------------------------------------------------------------------------
-- Our own heat: db.global.heat[GUID] (per character; db.char is shared by same first names)
-- ---------------------------------------------------------------------------------------------
function heat.mine()
	local guid = core().playerGUID()
	if not usable(guid) then return nil end
	local g = core().db().global
	g.heat = g.heat or {}
	local st = g.heat[guid]
	if type(st) ~= "table" then
		st = { v = 0, at = heat.now(), kills = {} }
		g.heat[guid] = st
	end
	return st
end

-- Records (Records.lua's table for this character): fires, the longest, the most kills in one
local function noteFire(burned, kills)
	local r = ns.records and ns.records.mine()
	if not r or not burned then return end
	local function best(key, value)
		if not r[key] or (r[key].v or 0) < value then r[key] = { v = value, at = time() } return true end
	end
	if best("heatLongest", math.floor(burned)) and burned >= 60 then core().chat("New record: longest time on fire (" .. clock(burned) .. ").") end
	best("heatFireKills", kills or 0)
end
local function countFire()
	local r = ns.records and ns.records.mine()
	if not r then return end
	r.heatFires = { v = ((r.heatFires and r.heatFires.v) or 0) + 1, at = time() }
end

-- What each of our moments is worth (SPECIAL.feat's data)
function heat.worth(name, data)
	if name == "gank" then return heat.GANK end
	if name ~= "kill" or data.topUp then return nil end -- (a match's hidden kills, topped up at the end: not heat)
	local n = heat.KILL + heat.MULTI * math.max(0, math.min(tonumber(data.multi) or 0, 6))
	if data.bigGame then n = n + heat.BIG end
	if data.retribution or data.grudge or data.avenged then n = n + heat.PAYBACK end
	return n
end

-- From SPECIAL.feat: kills, ganks and deaths (tests and duels never get here)
function heat.onFeat(name, data)
	if not heat.on() then return end
	local st = heat.mine()
	if not st then return end
	local now = heat.now()
	data = data or {}
	if name == "death" then
		local before = heat.value(st, now)
		local wasFire = st.fire
		local burned, kills = heat.douse(st, now)
		if burned then noteFire(burned, kills) end
		if wasFire and burned and core().db().profile.dochat then
			core().chat(heat.ICON .. " Your fire went out after " .. clock(burned) .. (kills and kills > 1 and (" and " .. kills .. " kills") or "") .. ".")
		end
		if before >= heat.TIERS[3].at then heat.pulse("douse") end
		heat.refresh()
		return
	end
	local amount = heat.worth(name, data)
	if not amount then return end
	local before = heat.tier(heat.value(st, now), st.fire)
	local caught, burned, kills = heat.add(st, amount, now)
	if burned then noteFire(burned, kills) end
	local after = heat.tier(heat.value(st, now), st.fire)
	heat.pulse(caught and "fire" or (after ~= before and "up" or "kill"), amount)
	if caught then heat.ignite() end
	heat.refresh()
end

-- We caught fire: the callout, chillies, the sound (just after the announcer's line)
function heat.ignite(preview)
	local p = core().db().profile
	local c = cfg()
	if not preview then countFire() end
	local st = heat.mine()
	local n, mins = heat.lately(st)
	if p.dochat and not preview then
		core().chat(heat.ICON .. " |cffff4422You're ON FIRE!|r " .. heat.killsIn(n, mins) .. ". Friends with the addon see it on your tooltip.")
	end
	if c.callout and (p.doscreen or preview) then
		local function show()
			core().showText("ON FIRE!", "rank", 6)
			core().celebrate("chilli", 4)
		end
		if preview and S().anyway then S().anyway(show) else show() end
	end
	if (c.sound or "ignite") ~= "none" then C_Timer.After(preview and 0 or 0.9, function() heat.playSound(c.sound or "ignite", false, preview) end) end
end

-- The ON FIRE sound: ours (quiet: a friend's), or a stinger set's top level
function heat.playSound(key, quiet, forced)
	key = key or "ignite"
	if key == "none" then return false end
	if key ~= "ignite" then return ns.stingers and ns.stingers.play(key, 5, forced) or false end
	local profile, sp = core().db().profile, S()
	if sp.noSound then return false end
	if not forced and not sp.forceSound and (not profile.dosound or (sp.soundMuted and sp.soundMuted())) then return false end
	local ok, played = pcall(PlaySoundFile, MEDIA .. "Heat\\" .. (quiet and "ignite-quiet" or "ignite") .. ".ogg", profile.soundchannel or "Master")
	return ok and played and true or false
end

-- ---------------------------------------------------------------------------------------------
-- Friends' heat, from the kills and deaths they share (GUID -> state with name and class)
-- ---------------------------------------------------------------------------------------------
heat.allies = {}
local recent = {} -- the same message through party and guild counts once

local function prune(now)
	local n = 0
	for guid, e in pairs(heat.allies) do
		if heat.value(e, now) <= 0 and now - (e.at or 0) > 3600 then heat.allies[guid] = nil else n = n + 1 end
	end
	if n < heat.ALLIES_MAX then return end
	-- still full: the coldest go
	local list = {}
	for guid, e in pairs(heat.allies) do list[#list + 1] = { guid = guid, v = heat.value(e, now) } end
	table.sort(list, function(a, b) return a.v < b.v end)
	for i = 1, #list - heat.ALLIES_MAX + 10 do heat.allies[list[i].guid] = nil end
end

-- From onFeedMessage (SpicyKillStreaks.lua), for every kill, gank bundle and death a friend shares.
-- fields: the message, checked here again (it comes from other players); source: what the
-- player wants shown for this sender (feed, text, sound); who: the sender's name, made safe.
function heat.ally(kind, sender, fields, source, who)
	if not heat.on() or type(fields) ~= "table" then return end
	if kind ~= "K" and kind ~= "Y" and kind ~= "D" then return end -- (not duels, not tests)
	local guid = fields[#fields]
	if not isPlayerGUID(guid) or guid == core().playerGUID() then return end
	local now = heat.now()
	for k, at in pairs(recent) do if now - at > 30 then recent[k] = nil end end
	local key = guid .. "|" .. kind .. "|" .. tostring(fields[3]) .. "|" .. tostring(fields[4])
	if recent[key] then return end
	recent[key] = now
	local amount
	if kind == "K" then
		local multi = tonumber(fields[5])
		if not multi then return end
		if fields[9] == "G" and #fields >= 10 then
			amount = heat.GANK
		else
			amount = heat.KILL + heat.MULTI * math.max(0, math.min(math.floor(multi), 6))
			if fields[9] == "B" and #fields >= 10 then amount = amount + heat.BIG end
		end
	elseif kind == "Y" then
		local n = tonumber(fields[3])
		if not n then return end
		amount = heat.GANK * math.max(0, math.min(math.floor(n), 5))
		if amount <= 0 then return end
	elseif fields[4] == "1" then
		return -- (a duel lost)
	end
	local e = heat.allies[guid]
	if not e then
		if kind == "D" then return end -- (nothing to douse)
		prune(now)
		e = { v = 0, at = now, kills = {} }
		heat.allies[guid] = e
	end
	e.name = usable(who) and who or e.name or "?"
	if kind ~= "Y" and S().classesIn then
		local okC, mine = pcall(S().classesIn, kind, fields)
		if okC and mine then e.class = mine end
	end
	e.class = e.class or (S().classOf and S().classOf(guid)) or nil
	e.seen = now
	if kind == "D" then
		heat.douse(e, now)
		return
	end
	local caught = heat.add(e, amount, now)
	if caught and cfg().allies then heat.allyFire(e, source) end
end

function heat.nameOf(e)
	local name = e.name or "?"
	return S().classColored and S().classColored(name, e.class) or name
end

-- A friend caught fire: a line in chat, on screen and a quieter sound, as they asked to see it
function heat.allyFire(e, source)
	source = source or {}
	local n, mins = heat.lately(e)
	local name = heat.nameOf(e)
	if source.feed then
		core().chat(heat.ICON .. " " .. name .. " is |cffff4422ON FIRE!|r " .. heat.killsIn(n, mins) .. ".")
	end
	if source.text then
		core().showText((e.name or "?") .. " is ON FIRE!", "other")
		core().celebrate("other")
	end
	if source.sound and (cfg().sound or "ignite") ~= "none" then heat.playSound(cfg().sound or "ignite", true) end
end

-- The tooltip's line for a player (us, or a friend whose heat we know), or nil
function heat.tooltipLine(unit)
	if not heat.on() or not cfg().tooltip then return nil end
	local ok, guid = pcall(function() if UnitIsPlayer(unit) then return UnitGUID(unit) end end)
	if not ok or not isPlayerGUID(guid) then return nil end
	local st = guid == core().playerGUID() and heat.mine() or heat.allies[guid]
	if not st then return nil end
	local now = heat.now()
	heat.check(st, now)
	local v = heat.value(st, now)
	if v < heat.SHOW_FROM and not st.fire then return nil end
	local t = heat.tier(v, st.fire)
	local n = heat.lately(st, now)
	local what = st.fire and "ON FIRE!" or (t.name .. " heat")
	local c = t.color
	return heat.ICON .. " " .. what .. (n > 0 and ("  -  " .. n .. (n == 1 and " kill" or " kills") .. " lately") or ""), c[1], c[2], c[3]
end

local function onTooltip(tooltip)
	if not (ns.core and ns.core.db()) then return end
	local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
	if not ok or not usable(unit) then return end
	local line, r, g, b = heat.tooltipLine(unit)
	if line then
		tooltip:AddLine(line, r, g, b)
		pcall(tooltip.Show, tooltip)
	end
end
heat.onTooltip = onTooltip
-- (newer clients: TooltipDataProcessor; older: OnTooltipSetUnit. Either may be missing.)
pcall(function()
	local unitType = type(Enum) == "table" and type(Enum.TooltipDataType) == "table" and Enum.TooltipDataType.Unit
	if type(TooltipDataProcessor) == "table" and type(TooltipDataProcessor.AddTooltipPostCall) == "function" and unitType then
		TooltipDataProcessor.AddTooltipPostCall(unitType, function(tooltip)
			if tooltip == GameTooltip then pcall(onTooltip, tooltip) end
		end)
	elseif GameTooltip and GameTooltip.HookScript then
		GameTooltip:HookScript("OnTooltipSetUnit", function(tooltip) pcall(onTooltip, tooltip) end)
	end
end)

-- Who's hot: us and friends with some heat, hottest first. { name, class, v, fire, tier, kills, me }
function heat.hotList()
	local now, out = heat.now(), {}
	local function add(st, name, class, me)
		heat.check(st, now)
		local v = heat.value(st, now)
		if v < heat.SHOW_FROM and not st.fire then return end
		local n = heat.lately(st, now)
		out[#out + 1] = { name = name, class = class, v = v, fire = st.fire and true or false, tier = heat.tier(v, st.fire), kills = n, me = me }
	end
	local mine = heat.mine()
	if mine then add(mine, "You", nil, true) end
	for _, e in pairs(heat.allies) do add(e, e.name or "?", e.class) end
	table.sort(out, function(a, b)
		if a.fire ~= b.fire then return a.fire end
		if a.v ~= b.v then return a.v > b.v end
		return tostring(a.name) < tostring(b.name)
	end)
	return out
end

-- One line per player: "Bob  ON FIRE!  -  7 kills lately"
function heat.hotLine(e)
	local name = e.me and "You" or (S().classColored and S().classColored(e.name, e.class) or e.name)
	return name .. "  " .. hex(e.tier.color) .. (e.fire and "ON FIRE!" or e.tier.name) .. "|r"
		.. (e.kills > 0 and ("  |cffa89c90-  " .. e.kills .. (e.kills == 1 and " kill" or " kills") .. " lately|r") or "")
end

-- /sks heat
function heat.slash()
	if not heat.on() then core().chat("The heat meter is off (Heat in /sks).") return end
	local st = heat.mine()
	local now = heat.now()
	heat.check(st, now)
	local v = heat.value(st, now)
	local t = heat.tier(v, st.fire)
	local n, mins = heat.lately(st, now)
	core().chat(heat.ICON .. " Your heat: " .. hex(t.color) .. t.name .. "|r (" .. heat.scoville(v) .. " Scoville)"
		.. (n > 0 and (", " .. heat.killsIn(n, mins)) or "") .. ".")
	local others = {}
	for _, e in ipairs(heat.hotList()) do if not e.me then others[#others + 1] = e end end
	if #others == 0 then core().chat("Nobody else is hot right now.") return end
	core().chat("Who's hot:")
	for i = 1, math.min(#others, 8) do core().chat("  " .. heat.hotLine(others[i])) end
end

-- ---------------------------------------------------------------------------------------------
-- The gauge: a small bar with the pepper's name, flames licking up from it as it fills
-- ---------------------------------------------------------------------------------------------
local W, H = 214, 50
local TRACK_X, TRACK_Y, TRACK_H = 48, -31, 9
local FLAMES, EMBERS = 7, 8
local MODERN = { panel = { 0.07, 0.06, 0.06 }, border = { 0.30, 0.21, 0.18 }, muted = { 0.63, 0.58, 0.55 } }
local TOOLTIP_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local FLAT_BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local function theme() return (ns.ui and ns.ui.theme and ns.ui.theme()) or "classic" end

local function lerp(a, b, x) return a + (b - a) * x end
local function mix(c1, c2, x) return { lerp(c1[1], c2[1], x), lerp(c1[2], c2[2], x), lerp(c1[3], c2[3], x) } end
-- The colour at an amount of heat: blended between the peppers either side
function heat.colorAt(v)
	local tiers = heat.TIERS
	for i = 2, #tiers do
		if v < tiers[i].at then
			local lo, hi = tiers[i - 1], tiers[i]
			return mix(lo.color, hi.color, (v - lo.at) / (hi.at - lo.at))
		end
	end
	return tiers[#tiers].color
end

local function setFont(fs, size, look, heading)
	if heading and look ~= "classic" then
		fs:SetFont(core().fonts.bangers.path, size + 3, "OUTLINE")
	else
		fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, heading and "OUTLINE" or "")
	end
	fs:SetShadowOffset(1, -1)
end

-- Builds a gauge in `parent` (UIParent for the real one, a card for the settings' preview).
-- Returns the frame; g:show(v, fire, kills, note) sets where it's heading, and it moves there.
function heat.buildGauge(parent, look, name)
	look = look or theme()
	local f = CreateFrame("Frame", name, parent or UIParent, "BackdropTemplate")
	f.look = look
	f:SetSize(W, H)
	if f.SetBackdrop then
		if look == "classic" then
			f:SetBackdrop(TOOLTIP_BACKDROP)
			f:SetBackdropColor(0, 0, 0, 0.8)
			f:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.9)
		else
			f:SetBackdrop(FLAT_BACKDROP)
			f:SetBackdropColor(MODERN.panel[1], MODERN.panel[2], MODERN.panel[3], 0.92)
			f:SetBackdropBorderColor(MODERN.border[1], MODERN.border[2], MODERN.border[3], 1)
			-- (Ember glass: lifted like the window's cards, warm from the chilli's end; another
			-- Modern style draws its own card)
			local kit = ns.ui and ns.ui.kit
			if kit and kit.worldCard and kit.worldCard(f) then
				-- (drawn)
			elseif kit and kit.depth then
				kit.depth(f)
				local wash = f:CreateTexture(nil, "BORDER")
				wash:SetPoint("TOPLEFT", 1, -1)
				wash:SetPoint("BOTTOMLEFT", 1, 1)
				wash:SetWidth(math.floor(W * 0.55))
				kit.fade(wash, "HORIZONTAL", { 1, 0.36, 0.14, 0.16 }, { 1, 0.36, 0.14, 0 })
			end
		end
	end
	-- the glow behind it, which wakes up as it gets hot (a child drawn under its parent)
	local aura = CreateFrame("Frame", nil, f)
	aura:SetPoint("CENTER")
	aura:SetSize(W + 120, H + 90)
	pcall(aura.SetFrameLevel, aura, math.max(0, (f:GetFrameLevel() or 1) - 1))
	f.aura = aura:CreateTexture(nil, "BACKGROUND")
	f.aura:SetAllPoints()
	f.aura:SetTexture(GLOW)
	f.aura:SetBlendMode("ADD")
	f.aura:SetAlpha(0)

	f.icon = f:CreateTexture(nil, "ARTWORK", nil, 2)
	f.icon:SetTexture(CHILLI)
	f.icon:SetSize(30, 30)
	f.icon:SetPoint("CENTER", f, "LEFT", 25, 0)
	-- the pepper's name, and its Scoville units
	f.label = f:CreateFontString(nil, "OVERLAY")
	setFont(f.label, 14, look, true)
	f.label:SetPoint("TOPLEFT", f, "TOPLEFT", TRACK_X, -8)
	f.label:SetJustifyH("LEFT")
	f.shu = f:CreateFontString(nil, "OVERLAY")
	setFont(f.shu, 10, look)
	f.shu:SetPoint("TOPRIGHT", f, "TOPRIGHT", -11, -11)
	f.shu:SetJustifyH("RIGHT")
	f.shu:SetTextColor(MODERN.muted[1], MODERN.muted[2], MODERN.muted[3])
	-- the bar: a track, the fill, a flash where heat was just added, the notches between peppers
	f.trackW = W - TRACK_X - 12
	f.track = f:CreateTexture(nil, "ARTWORK", nil, 0)
	f.track:SetColorTexture(0, 0, 0, look == "classic" and 0.6 or 0.45)
	f.track:SetPoint("TOPLEFT", f, "TOPLEFT", TRACK_X, TRACK_Y)
	f.track:SetSize(f.trackW, TRACK_H)
	f.fill = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.fill:SetTexture(WHITE)
	f.fill:SetPoint("TOPLEFT", f.track, "TOPLEFT", 0, 0)
	f.fill:SetHeight(TRACK_H)
	f.flash = f:CreateTexture(nil, "ARTWORK", nil, 3)
	f.flash:SetColorTexture(1, 1, 1, 1)
	f.flash:SetBlendMode("ADD")
	f.flash:SetHeight(TRACK_H)
	f.flash:SetAlpha(0)
	f.notches = {}
	for i = 2, #heat.TIERS - 1 do
		local n = f:CreateTexture(nil, "ARTWORK", nil, 4)
		n:SetColorTexture(0, 0, 0, 0.55)
		n:SetSize(1, TRACK_H)
		n:SetPoint("TOPLEFT", f.track, "TOPLEFT", math.floor(f.trackW * heat.TIERS[i].at / heat.MAX), 0)
		f.notches[#f.notches + 1] = n
	end
	f.tip = f:CreateTexture(nil, "OVERLAY", nil, 1)
	f.tip:SetTexture(GLOW)
	f.tip:SetBlendMode("ADD")
	f.tip:SetSize(22, 22)
	-- flames along the top of the bar (behind the name: it reads as burning), and embers
	f.flames = {}
	for i = 1, FLAMES do
		local fl = f:CreateTexture(nil, "ARTWORK", nil, -2)
		fl:SetTexture(FLAME)
		fl:SetBlendMode("ADD")
		fl.x = (i - 0.5) / FLAMES
		fl.seed = i * 1.7
		fl:SetAlpha(0)
		f.flames[i] = fl
	end
	f.embers = {}
	for i = 1, EMBERS do
		local e = f:CreateTexture(nil, "OVERLAY", nil, 2)
		e:SetTexture(GLOW)
		e:SetBlendMode("ADD")
		e:SetAlpha(0)
		e.life = -1
		f.embers[i] = e
	end
	f.shown, f.target, f.fire = 0, 0, false
	f.t, f.bump, f.flashT, f.douseT = 0, 0, 9, 9
	f:SetScript("OnUpdate", function(self, dt) heat.step(self, dt) end)
	return f
end

-- Where it's heading: heat, on fire or not, a note under the name (or nil)
function heat.setGauge(f, v, fire, note)
	local t = heat.tier(v, fire)
	f.target, f.fire, f.tierNow = v, fire and true or false, t
	f.label:SetText(fire and "ON FIRE!" or (strupper(t.name):gsub("\195\177", "\195\145"))) -- (strupper leaves the n of Jalapeño)
	local c = fire and heat.FIRE.color or t.color
	f.label:SetTextColor(c[1], c[2], c[3])
	f.shu:SetText(note or (heat.scoville(v) .. " SHU"))
end

-- A moment: "kill" (bigger), "up" (a new pepper), "fire", "douse"
function heat.kick(f, what, amount)
	if what == "douse" then
		f.douseT = 0
		return
	end
	f.bump = what == "fire" and 1.6 or (what == "up" and 1.2 or 1)
	f.flashT = 0
	f.flashFrom = f.shown
	f.flashTo = math.min(heat.MAX, f.shown + (amount or heat.KILL))
	if what == "fire" or what == "up" then f.labelFlash = 0 end
end

local function placeTex(tex, parentTrack, x, w)
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", parentTrack, "TOPLEFT", x, 0)
	tex:SetWidth(math.max(w, 0.001))
end

-- One frame of the gauge
function heat.step(f, dt)
	dt = math.min(dt or 0, 0.1)
	f.t = f.t + dt
	local t = f.t
	-- the fill eases to where it's heading (quick up, slower down)
	local rate = f.target > f.shown and 9 or 3
	f.shown = f.shown + (f.target - f.shown) * math.min(1, dt * rate)
	if math.abs(f.target - f.shown) < 0.05 then f.shown = f.target end
	local v = f.shown
	local pct = v / heat.MAX
	local w = f.trackW * pct
	local c = f.fire and heat.FIRE.color or heat.colorAt(v)
	local lo = mix(c, { 0.35, 0.05, 0.02 }, 0.55)
	f.fill:SetShown(w > 0.5)
	local okG = CreateColor and pcall(f.fill.SetGradient, f.fill, "HORIZONTAL", CreateColor(lo[1], lo[2], lo[3], 1), CreateColor(c[1], c[2], c[3], 1))
	if not okG then f.fill:SetVertexColor(c[1], c[2], c[3], 1) end
	f.fill:SetWidth(math.max(w, 0.001))
	-- the bright tip, flickering
	local flick = 0.75 + 0.25 * math.sin(t * 17) * math.sin(t * 7.3)
	f.tip:ClearAllPoints()
	f.tip:SetPoint("CENTER", f.track, "LEFT", w, 0)
	f.tip:SetVertexColor(c[1], math.min(1, c[2] + 0.25), c[3] + 0.1)
	f.tip:SetAlpha(w > 0.5 and (0.55 + 0.35 * flick) * math.min(1, pct * 3) or 0)
	-- the flash over the heat just added, fading
	f.flashT = f.flashT + dt
	if f.flashT < 0.6 and f.flashTo then
		local x0 = f.trackW * (f.flashFrom or 0) / heat.MAX
		local x1 = f.trackW * f.flashTo / heat.MAX
		placeTex(f.flash, f.track, x0, x1 - x0)
		f.flash:SetVertexColor(1, 1, 1)
		f.flash:SetAlpha(0.85 * (1 - f.flashT / 0.6))
	elseif f.douseT < 0.9 then
		-- doused: a blue wash over the whole bar
		f.douseT = f.douseT + dt
		placeTex(f.flash, f.track, 0, f.trackW)
		f.flash:SetVertexColor(0.3, 0.6, 1)
		f.flash:SetAlpha(0.7 * (1 - f.douseT / 0.9))
	else
		f.flash:SetAlpha(0)
	end
	-- the icon: a bounce on a kill, and it glows hotter
	f.bump = math.max(0, f.bump - dt * 3)
	local s = 30 * (1 + 0.28 * f.bump * math.abs(math.sin(f.bump * 6)))
	if f.fire then s = s * (1 + 0.06 * math.sin(t * 9)) end
	f.icon:SetSize(s, s)
	f.icon:SetVertexColor(1, lerp(1, 0.75, pct), lerp(1, 0.6, pct))
	-- the name flashes white on a new pepper; on fire it throbs red to gold
	if f.labelFlash then
		f.labelFlash = f.labelFlash + dt
		local tc = f.fire and heat.FIRE.color or (f.tierNow and f.tierNow.color) or c
		local x = math.min(1, f.labelFlash / 0.5)
		f.label:SetTextColor(lerp(1, tc[1], x), lerp(1, tc[2], x), lerp(1, tc[3], x))
		if x >= 1 then f.labelFlash = nil end
	elseif f.fire then
		local x = 0.5 + 0.5 * math.sin(t * 6)
		f.label:SetTextColor(1, lerp(0.17, 0.82, x), lerp(0.08, 0.2, x))
	end
	-- flames: none when mild, growing from Habanero, roaring on fire, each flickering on its own
	local fireUp = f.fire and 1 or 0
	local grow = math.max(0, (pct - 0.3) / 0.7)
	for _, fl in ipairs(f.flames) do
		local x = fl.x * f.trackW
		if x <= w + 2 and grow > 0 then
			local wob = math.sin(t * (8 + fl.seed) + fl.seed) * 0.5 + math.sin(t * (13.1 + fl.seed * 0.7)) * 0.5
			local h = (8 + 18 * grow + 12 * fireUp) * (0.85 + 0.2 * wob)
			fl:SetSize(h * 0.5, h)
			fl:ClearAllPoints()
			fl:SetPoint("BOTTOM", f.track, "TOPLEFT", x + wob * 1.2, -3)
			fl:SetAlpha(math.min(1, grow * 1.6) * (0.65 + 0.3 * wob) * (f.fire and 1 or 0.8))
			local fc = f.fire and { 1, 0.75 + 0.2 * wob, 0.5 } or { 1, 0.9, 0.75 }
			fl:SetVertexColor(fc[1], fc[2], fc[3])
		else
			fl:SetAlpha(0)
		end
	end
	-- embers rise off it from Ghost Pepper up, more on fire
	local emberRate = f.fire and 7 or (pct >= heat.TIERS[5].at / heat.MAX and 2 or 0)
	for i, e in ipairs(f.embers) do
		if e.life < 0 then
			if emberRate > 0 and math.random() < emberRate * dt / EMBERS * 4 then
				e.life, e.max = 0, 0.8 + math.random() * 0.7
				e.x, e.drift = math.random() * math.max(w, 10), (math.random() - 0.5) * 18
				e.size = 3 + math.random() * 3
			else
				e:SetAlpha(0)
			end
		end
		if e.life >= 0 then
			e.life = e.life + dt
			local x = e.life / e.max
			if x >= 1 then
				e.life = -1
				e:SetAlpha(0)
			else
				e:SetSize(e.size * (1 - x * 0.5), e.size * (1 - x * 0.5))
				e:ClearAllPoints()
				e:SetPoint("CENTER", f.track, "TOPLEFT", e.x + e.drift * x, 4 + 34 * x)
				e:SetVertexColor(1, lerp(0.85, 0.35, x), 0.15)
				e:SetAlpha((1 - x) * 0.9)
			end
		end
		e.i = i
	end
	-- the glow behind: from Ghost Pepper up, pulsing on fire
	local glow = f.fire and (0.55 + 0.25 * math.sin(t * 4)) or math.max(0, pct - 0.6) * 0.8
	f.aura:SetVertexColor(1, f.fire and 0.32 or 0.45, 0.1)
	f.aura:SetAlpha(glow)
	-- fading in and out (the real one; the previews stay up)
	if f.onStep then f.onStep(f, dt) end
end

-- ---------------------------------------------------------------------------------------------
-- The real gauge on screen (SpicyKillStreaksHeat)
-- ---------------------------------------------------------------------------------------------
local gauge
local HOLD_COLD = 1.5 -- seconds it stays once cold, before fading out

function heat.place(f)
	local pt = cfg().point
	f:ClearAllPoints()
	if type(pt) == "table" and pt[1] then
		f:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -118)
	end
end

function heat.gauge()
	if gauge then return gauge end
	local f = heat.buildGauge(UIParent, theme(), "SpicyKillStreaksHeat")
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:Hide()
	f:SetAlpha(0)
	f.alpha = 0
	-- hover for the details; clicks go through to the world (except while moving it)
	if f.SetMouseClickEnabled and f.SetMouseMotionEnabled then
		pcall(f.SetMouseClickEnabled, f, false)
		pcall(f.SetMouseMotionEnabled, f, true)
	else
		f:EnableMouse(true)
	end
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint(1)
		if point then cfg().point = { point, rel or point, x, y } end
	end)
	f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then heat.unlock(false) end end)
	f:SetScript("OnEnter", function(self) pcall(heat.showTooltip, self) end)
	f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.hint:SetPoint("TOP", f, "BOTTOM", 0, -4)
	f.hint:SetText("Drag to move - right-click when done")
	f.hint:Hide()
	f.onStep = heat.gaugeStep
	heat.place(f)
	gauge = f
	return f
end
heat.frame = function() return gauge end

-- Every frame of the real gauge: follow our heat (or the preview), fade in and out
function heat.gaugeStep(f, dt)
	local want
	if f.demo then
		want = heat.demoStep(f, dt)
	elseif f.moving then
		want = true
	else
		local st = heat.mine()
		local now = heat.now()
		local burned, kills = st and heat.check(st, now)
		if burned then noteFire(burned, kills) end
		local v = st and heat.value(st, now) or 0
		if st and (v ~= f.target or (st.fire and true or false) ~= f.fire) then heat.setGauge(f, v, st.fire) end
		f.coldFor = v <= 0 and ((f.coldFor or 0) + dt) or 0
		want = heat.on() and cfg().gauge and not (S().quietScreen and S().quietScreen()) and f.coldFor < HOLD_COLD
	end
	f.alpha = math.max(0, math.min(1, (f.alpha or 0) + (want and dt * 4 or -dt * 1.5)))
	f:SetAlpha(f.alpha)
	if f.alpha <= 0 and not want then f:Hide() end
end

-- Show it if there's heat to show (after a kill, a death, at login, a setting changed)
function heat.refresh()
	if not (ns.core and ns.core.db()) then return end
	local st = heat.mine()
	local on = heat.on() and cfg().gauge
	local f = gauge
	if not f then
		if not (on and st and heat.value(st) > 0) then return end
		f = heat.gauge()
	end
	f:SetScale(tonumber(cfg().scale) or 1)
	if f.demo or f.moving then return end
	if st then heat.setGauge(f, heat.value(st), st.fire) end
	if on and st and heat.value(st) > 0 and not (S().quietScreen and S().quietScreen()) then
		f.coldFor = 0
		f:Show()
	end
end

-- A moment on the real gauge (a kill, a new pepper, fire, a douse)
function heat.pulse(what, amount)
	local f = gauge or ((heat.on() and cfg().gauge) and heat.gauge()) or nil
	if f and not f.demo then heat.kick(f, what, amount) end
end

-- Hover: where we stand, how long until it cools, and who else is hot
function heat.showTooltip(f)
	if not GameTooltip then return end
	local st = heat.mine()
	if not st then return end
	local now = heat.now()
	local v = heat.value(st, now)
	local t = heat.tier(v, st.fire)
	local c = t.color
	GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
	GameTooltip:AddLine((st.fire and "ON FIRE!" or (t.name .. " heat")), c[1], c[2], c[3])
	local n, mins = heat.lately(st, now)
	if n > 0 then GameTooltip:AddLine(n .. (n == 1 and " kill" or " kills") .. " in the last " .. mins .. " min", 1, 1, 1) end
	local idle = now - (st.at or now)
	if v > 0 then
		if st.fire then
			GameTooltip:AddLine("On fire for " .. clock(now - (st.fireAt or now)) .. ". Burns out in " .. clock(heat.fireEnds(st) - now) .. " without a kill.", 1, 0.7, 0.4, true)
		elseif idle < heat.GRACE then
			GameTooltip:AddLine("Still sizzling: cools in " .. clock(heat.GRACE - idle) .. ".", 0.8, 0.8, 0.8, true)
		else
			local lower = t.at > 0 and (v - t.at) or v
			GameTooltip:AddLine("Cooling: " .. (t.at > 0 and ("drops a pepper in " .. clock(lower * 60 / heat.COOL)) or ("cold in " .. clock(v * 60 / heat.COOL))) .. ".", 0.6, 0.75, 1, true)
		end
	end
	GameTooltip:AddLine(heat.scoville(v) .. " Scoville", 0.66, 0.61, 0.56)
	local others = {}
	for _, e in ipairs(heat.hotList()) do if not e.me then others[#others + 1] = e end end
	if #others > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Who's hot", 1, 0.82, 0)
		for i = 1, math.min(5, #others) do GameTooltip:AddLine(heat.hotLine(others[i]), 1, 1, 1) end
	end
	GameTooltip:Show()
end

-- Moving it: up and burning, held there, until right-clicked or unlocked again
function heat.unlock(on)
	local f = heat.gauge()
	f:SetScale(tonumber(cfg().scale) or 1)
	if on then
		f.demo = nil
		f.moving = true
		heat.setGauge(f, 88, false)
		f.hint:Show()
		pcall(f.SetMouseClickEnabled, f, true)
		f:EnableMouse(true)
		f.alpha = 1
		f:SetAlpha(1)
		f:Show()
	else
		f.moving = false
		f.hint:Hide()
		if f.SetMouseClickEnabled then pcall(f.SetMouseClickEnabled, f, false) end
		heat.refresh()
	end
end
function heat.isUnlocked() return gauge and gauge.moving or false end

function heat.resetPlace()
	cfg().point = nil
	if gauge then heat.place(gauge) end
end

-- A sample run, played on a gauge (the settings' Show button and the page's preview): five kills,
-- ON FIRE, a death, then it cools off. cycle: start again when done (the page's preview).
heat.DEMO = {
	{ at = 0.5, kill = true }, { at = 1.6, kill = true }, { at = 2.7, kill = true }, { at = 3.8, kill = true },
	{ at = 4.9, kill = true, fire = true }, { at = 6.3, kill = true }, { at = 9.2, douse = true },
}
heat.DEMO_END = 12.5
function heat.demoStep(f, dt)
	local d = f.demo
	d.t = d.t + dt
	for i = d.next, #heat.DEMO do
		local e = heat.DEMO[i]
		if d.t < e.at then break end
		d.next = i + 1
		if e.kill then
			local before = heat.tier(d.v, d.fire)
			d.v = math.min(heat.MAX, d.v + heat.KILL)
			local caught = e.fire and not d.fire
			if caught then d.fire = true end
			d.kills = d.kills + 1
			heat.setGauge(f, d.v, d.fire, d.kills .. (d.kills == 1 and " kill" or " kills"))
			heat.kick(f, caught and "fire" or (heat.tier(d.v, d.fire) ~= before and "up" or "kill"), heat.KILL)
			if caught and d.loud then heat.ignite(true) end
		elseif e.douse then
			d.v, d.fire = d.v * heat.DOUSE, false
			heat.setGauge(f, d.v, false, "doused")
			heat.kick(f, "douse")
		end
	end
	-- after the death it cools off, quickly (a sample, not the real two minutes a pepper)
	if d.next > #heat.DEMO then
		d.v = math.max(0, d.v - dt * 22)
		heat.setGauge(f, d.v, false, d.v > 0 and "cooling" or "cold")
	end
	if d.t >= heat.DEMO_END then
		if d.cycle then
			f.demo = { t = 0, next = 1, v = 0, kills = 0, cycle = true }
			heat.setGauge(f, 0, false, "0 kills")
		else
			f.demo = nil
			return false
		end
	end
	return true
end

function heat.startDemo(f, cycle, loud)
	f.demo = { t = 0, next = 1, v = 0, kills = 0, cycle = cycle, loud = loud }
	f.shown = 0
	heat.setGauge(f, 0, false, "0 kills")
end

-- The settings' Show button: the sample run on the real gauge, with the ON FIRE moment
function heat.preview()
	local f = heat.gauge()
	f:SetScale(tonumber(cfg().scale) or 1)
	if f.moving then return end
	heat.startDemo(f, false, true)
	f.alpha = math.max(f.alpha or 0, 0.01)
	f:Show()
end

-- The page's preview: a gauge on the card that runs the sample over and over
function heat.buildDemo(holder, look)
	local g = heat.buildGauge(holder, look)
	g:SetPoint("CENTER", holder, "CENTER", 0, 0)
	g.onStep = function(self, dt)
		if not self.demo then heat.startDemo(self, true) end
		heat.demoStep(self, dt)
	end
	heat.startDemo(g, true)
	heat.pageDemo = g -- (tools/preview runs it a few seconds in)
	return g
end

-- A new theme: the gauge is built again in the new look
function heat.applyTheme()
	if not gauge then return end
	local was = gauge
	local moving, demo = was.moving, was.demo
	was:Hide()
	was:SetScript("OnUpdate", nil)
	was:SetScript("OnEnter", nil)
	gauge = nil
	local f = heat.gauge()
	f.demo = demo
	if moving then heat.unlock(true) else heat.refresh() end
end

-- At login (and /reload): any heat we still have shows again (and a fire that burned out while we
-- were away is counted)
local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_ENTERING_WORLD")
watch:SetScript("OnEvent", function()
	if not (ns.core and ns.core.db()) then return end
	local st = heat.mine()
	if st then
		local burned, kills = heat.check(st)
		if burned then noteFire(burned, kills) end
	end
	pcall(heat.refresh)
end)
