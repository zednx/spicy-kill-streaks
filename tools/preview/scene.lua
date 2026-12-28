-- tools/preview/scene.lua: loads the addon in the smoke test's fake WoW (tests/ui_smoke.lua),
-- opens one screen, and writes everything drawn to a JSON scene for tools/preview/render.js.
--   lua5.1 tools/preview/scene.lua <screen> <out.json> [tall]
-- Screens: page:<id> (a settings page: home, sound, friends...), setup:<step 1-6>, whatsnew (the New in 2.8 popup: the Enemy radar), assists (2.7's look screen; assists:2 the Assists screen),
-- recap, match (the end-of-battleground card, with sample data), kudos (the Kudos cards on screen),
-- radar (the Enemy radar's alert and Nearby list; radar:2 with "+1 more"; radar:menu a row's right-click menu),
-- heat (the heat meter's gauge at four heats and a friend's tooltip; heat:classic in the Classic WoW look),
-- bounty (a claimed bounty's poster, stamped, coins flying; bounty:new a new bounty; bounty:guildclaim a guildmate's claim),
-- settings:<id> (a page in WoW's Settings > AddOns; the panel around it is a stand-in). "tall": a taller screen, so a long page shows whole.
-- clicks: object ids to click, in turn, after the screen opens ("12,340"): the preview's
-- interactivity (the same run replayed, then those clicks: ids come out the same every time)
local screen, out, tall, clicks = arg[1] or "page:home", arg[2] or "scene.json", arg[3] == "tall", arg[4] or ""

PREVIEW = {}
local W, H = 1366, tall and 2600 or 768

-- JSON ---------------------------------------------------------------------------------------
local function encode(v, ids)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" then return v and "true" or "false" end
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "0" end
		return string.format("%.4f", v):gsub("%.?0+$", "")
	end
	if t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c)
			if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
			return string.format("\\u%04x", c:byte())
		end) .. '"'
	end
	if t == "table" then
		if ids and ids[v] then return tostring(ids[v]) end -- (an object: its id)
		if #v > 0 or next(v) == nil then
			local parts = {}
			for i = 1, #v do parts[i] = encode(v[i], ids) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, val in pairs(v) do parts[#parts + 1] = encode(tostring(k)) .. ":" .. encode(val, ids) end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end

local KEYS = { "__name", "__w", "__h", "__wset", "__hset", "__scale", "__alpha", "__hid", "__layer", "__sub", "__level",
	"__strata", "__color", "__tex", "__vc", "__grad", "__blend", "__bdc", "__bdb", "__text", "__font", "__fontSize",
	"__flags", "__template", "__tc", "__so", "__jh", "__jv", "__ww", "__round", "__clip", "__vscroll", "__isRoot",
	"__disabled", "__gname", "__nomouse", "__ftemplate", "__checked", "__value", "__min", "__max" }

local function dump(path)
	local ids = {}
	for _, o in ipairs(OBJECTS) do ids[o] = o.__id end
	local list = {}
	for _, o in ipairs(OBJECTS) do
		local e = { id = o.__id, parent = o.__parent and ids[o.__parent] or nil, scrollParent = o.__scrollParent and ids[o.__scrollParent] }
		for _, k in ipairs(KEYS) do
			local v = rawget(o, k)
			if v ~= nil then e[k:sub(3)] = v end
		end
		if o.__backdrop then e.backdrop = { edgeSize = o.__backdrop.edgeSize or 0, bgFile = o.__backdrop.bgFile, edgeFile = o.__backdrop.edgeFile } end
		if o.__scripts and o.__scripts.OnClick then e.click = true end
		local points = {}
		for _, p in ipairs(o.__points or {}) do
			local rel = p.rel
			if type(rel) == "string" then rel = rawget(_G, rel) end
			points[#points + 1] = { point = p.point, rel = rel and ids[rel] or nil, relPoint = p.relPoint, x = p.x, y = p.y }
		end
		if #points > 0 then e.points = points end
		list[#list + 1] = e
	end
	local fh = assert(io.open(path, "w"))
	fh:write(encode({ width = W, height = H, screen = screen, objects = list }))
	fh:close()
end

-- Screens ------------------------------------------------------------------------------------
function PREVIEW.run(env)
	local ns, runTimers = env.ns, env.runTimers
	UIParent.__w, UIParent.__h = W, H
	local ui = ns.ui
	-- "@classic" after any screen: the Classic WoW theme (Kudos and help cards in WoW's tooltip look)
	local shown = screen
	-- "+new" anywhere: as for a player who updated from before 3.0, the menu's NEW tags showing
	if shown:find("+new", 1, true) then
		shown = shown:gsub("%+new", "")
		ns.core.db().global.newTags, ns.core.db().global.newSeen = "3.0.0", nil
	end
	if shown:find("@classic", 1, true) then
		shown = shown:gsub("@classic", "")
		ns.core.db().profile.theme = "classic"
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" },
			MAGE = { colorStr = "ff3fc7eb" }, MONK = { colorStr = "ff00ff98" } }
	end
	-- "@sauce", "@arcade", "@hud", "@forged", "@veil" or "@original": the Modern theme in that style
	local style = shown:match("@(%a+)$")
	if style and ui.styles and ui.styles[style] then
		shown = shown:gsub("@%a+$", "")
		ns.core.db().profile.theme = "spicy"
		ns.core.db().profile.uistyle = style ~= "original" and style or nil
	end
	-- "~arcade" (before the "@style"): open the page, then switch to that style, as the Home tiles do
	local switchTo = shown:match("~(%a+)$")
	if switchTo then shown = shown:gsub("~%a+$", "") end
	local kind, name = shown:match("^(%w+):?(.*)$")
	if kind == "page" then
		if name == "radar" then -- (as on a client with nameplates only in combat, and not far)
			local cv = { nameplateShowEnemies = "1", nameplateShowAll = "0", nameplateMaxDistance = "41" }
			GetCVar = function(k) return cv[k] end
			GetCVarBool = function(k) return cv[k] == "1" end
		end
		if name == "bounty" then -- (a guild with bounties up: three wanted players, one of ours, gold owed both ways)
			local B, now = ns.bounty, time()
			ns.core.db().profile.sync.shareguild = true
			local list = B.store().list
			local function up(by, byGUID, target, n, class, gold, note, days)
				list[byGUID .. ">" .. target] = { target = target, name = n, class = class, gold = gold, note = note, by = by,
					byGUID = byGUID, at = now - 3600, ends = now + days * 86400, own = byGUID == ns.core.playerGUID() or nil }
			end
			up("Bob", "Player-1-0B0B", "Player-1-0C01", "Thrallson", "SHAMAN", 400, "camped our questers for an hour", 6)
			up("Alice", "Player-1-0A0A", "Player-1-0C01", "Thrallson", "SHAMAN", 100, nil, 3)
			up("Tester", ns.core.playerGUID(), "Player-1-0C02", "Grim", "ROGUE", 150, "ganked me at the flight master. Twice.", 7)
			up("Grug", "Player-1-0606", "Player-1-0C03", "Zul'mara", "PRIEST", 0, "mind controlled me off the pier", 1)
			local l = B.ledger()
			l.owe[1] = { to = "Grug", gold = 50, target = "Gorrak", t = now - 86400 }
			l.owed[1] = { from = "Bob", gold = 250, target = "Shadowfen", t = now - 7200 }
			local st = B.stats()
			st.claimed, st.gold, st.best, st.bestName = 3, 425, 250, "Shadowfen"
			-- (claims: paid, part paid, unpaid, for glory)
			B.record("Player-1-0D01", "Shadowfen", now - 7200, "Tester", 250, { { by = "Bob", gold = 250 } }, true)
			B.record("Player-1-0D02", "Gorrak", now - 86400, "Grug", 150, { { by = "Tester", gold = 50 }, { by = "Alice", gold = 100, paid = true } })
			B.record("Player-1-0D03", "Vexx", now - 2 * 86400, "Alice", 300, { { by = "Bob", gold = 200, paid = true }, { by = "Grug", gold = 100, paid = true } })
			B.record("Player-1-0D04", "Mordak", now - 3 * 86400, "Tester", 175, { { by = "Alice", gold = 175, paid = true } }, true)
			B.record("Player-1-0D05", "Lilwiz", now - 4 * 86400, "Bob", 0, { { by = "Grug", gold = 0 } })
			ns.kos.store()["Player-1-0C04"] = { name = "Gorrak", killedMe = 4, iKilled = 1, added = now, nemesis = true }
			ns.kos.store()["Player-1-0C02"] = { name = "Grim", killedMe = 2, iKilled = 0, added = now }
		end
		ui.open(name ~= "" and name or "home")
		if switchTo then
			ui.setStyle(switchTo)
			runTimers()
		end
		local win = rawget(_G, "SpicyKillStreaksWindow")
		if tall and win then
			win:SetSize(940, H - 60)
			ui.show(name ~= "" and name or "home", true)
		end
	elseif kind == "setup" then
		ui.setMode("modern")
		ui.openSetup()
		ui.setupStep(tonumber(name) or 1)
	elseif kind == "whatsnew" then
		-- (the radar screen, its preview a few players in: one on the card, three in the list)
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" },
			PRIEST = { colorStr = "ffffffff" }, SHAMAN = { colorStr = "ff0070dd" } }
		ns.core.db().profile.radar.enabled = false -- (as for a player updating: not on yet)
		-- (whatsnew:v3 is 3.0's page, as /sks new opens it; whatsnew:v3chain as after an update from before 2.11)
		local f = ui.openWhatsNew(false, false, name == "v3chain")
		if name ~= "emotes" and name ~= "v3" and name ~= "v3chain" then f.showPage(name == "emotes" and "emotes" or "radar") end
		if name == "emotes" then f.showPage("emotes") end
		local tick = f.radarStage and f.radarStage:GetScript("OnUpdate")
		if tick then
			tick(f.radarStage, 0.1)
			for _ = 1, 2 do tick(f.radarStage, ns.radar.PREVIEW_CYCLE) end
			tick(f.radarStage, 0.8)
		end
	elseif kind == "assists" then
		-- (as it opens: the look first; assists:2 is the Assists screen, None picked, a still ASSIST!)
		local f = ui.openAssistsNews()
		if name == "2" then f.showPage(2) end
	elseif kind == "recap" then
		ui.warRecap({ name = "Bad Company", at = time() - 4 * 86400, ended = time(), ours = 100, why = "kill goal reached",
			target = 100, people = 14, me = "Cora Nado", myPlace = 3, myKills = 22, myPoints = 260, myScoville = 860,
			members = { { who = "Cora Nado", n = 31 }, { who = "Bulwark Darkhoof", n = 24 }, { who = "Forsaken Panda", n = 22 } },
			top = "Cora Nado 31, Bulwark Darkhoof 24, Forsaken Panda 22" })
	elseif kind == "match" then
		-- (as in a battleground with our own party: every share button; class colours as in game)
		IsInGroup = function() return true end
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" } }
		AbbreviateNumbers = function(n) return n >= 1000 and string.format("%.0fK", n / 1000) or tostring(n) end
		ui.matchSummary(ns.core.special.sampleMatch())
	elseif kind == "kudos" or kind == "emotes" then
		if kind == "emotes" then
			if name == "window" then ns.core.db().profile.emotebar.window = true end
			if name == "pinned" or name == "keys" then
				-- (keys bound to the first four: shown on the buttons)
				GetBindingKey = function(b)
					local i = tonumber(b:match("EmoteKey(%d):"))
					return i and i <= 4 and ("SHIFT-" .. i) or nil
				end
			end
			if name == "pinned" then
				ns.core.db().profile.emotebar.pinned = true
				ns.emotebar.refresh()
				local bh = rawget(_G, "SpicyKillStreaksEmoteBar")
				bh:ClearAllPoints()
				bh:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 80, -80)
			end
			if name == "8" then
				ns.core.db().profile.emotebar.emotes = { "SPIT", "LAUGH", "CRY", "ROAR", "BOW", "WAVE", "DANCE", "CHICKEN" }
			end
			ns.emotebar.offer({ victim = "Gorrak", preview = true })
		else
			ns.kudos.preview()
			ns.aid.offer({ killer = "Orcbro", level = 60, class = "WARRIOR", preview = true })
		end
		-- (as they are once slid in: shown, in place, the timers part way)
		for _, row in ipairs(ns.kudos.rows) do
			row:SetScript("OnUpdate", nil)
			row:SetAlpha(1)
			row.dx = 0
			if row.bar.__shown then row.bar:SetWidth((row.barMax or (row.w - 6)) * 0.6) end
		end
		local holder = rawget(_G, "SpicyKillStreaksKudos")
		holder:ClearAllPoints()
		holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 80, -80)
		ns.kudos.layout()
	elseif kind == "radar" then
		-- (the Enemy radar: an alert as it looks once faded in, and the Nearby list with samples)
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, WARRIOR = { colorStr = "ffc69b6d" },
			PRIEST = { colorStr = "ffffffff" }, SHAMAN = { colorStr = "ff0070dd" } }
		local R = ns.radar
		-- (the chat window where WoW puts it: the alert sits above it, where Kudos cards start)
		local chat = rawget(_G, "ChatFrame1") or CreateFrame("Frame", "ChatFrame1", UIParent)
		ChatFrame1 = chat
		chat:ClearAllPoints()
		chat:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 95)
		chat:SetSize(430, 120)
		chat.GetTop = function() return 215 end
		R.sampleList()
		local f = R.showAlert(R.SAMPLES[1], true)
		R.resetPlaces()
		f.age = 1
		f:SetAlpha(1)
		f:SetScript("OnUpdate", nil)
		if name == "2" then f.extra = 1 f.tag:SetText("+1 more") end
		if name == "marks" then -- (a mark of your own on the fourth player: its sprig lit)
			local row = R.listFrame().rows[4]
			if row and row.entry then R.setMark(row.entry, "peaceful") end
		end
		if name == "menu" then -- (right-click on a row of the list)
			local row = R.listFrame().rows[3]
			row:GetScript("OnMouseUp")(row, "RightButton")
		end
	elseif kind == "bounty" then
		-- (a bounty poster as it looks once in: bounty = our claim, stamped, with the coins flying;
		-- bounty:new a guildmate's new bounty; bounty:guildclaim a guildmate's claim)
		local B = ns.bounty
		local which = (name == "new" or name == "guildclaim") and name or "claimed"
		local f = B.sample(which)
		f:SetScript("OnUpdate", nil)
		for _ = 1, which == "claimed" and 20 or 9 do B.step(f, 0.05) end
		if which ~= "claimed" then f.poster.stamp:SetShown(which == "guildclaim") end
	elseif kind == "lifeline" then
		-- (the lifeline card once slid in: lifeline:left for the left side, lifeline:5 for LIFELINE!)
		-- (lifeline:pull: the small after-fight summary; lifeline:dungeon: EVERYONE MADE IT)
		if name == "left" then ns.core.db().profile.healside = "left" end
		if name == "dungeon" then
			ns.healer.dungeonDone("preview", true)
		elseif name == "pull" then
			ns.healer.streak, ns.healer.pull = 8, { heals = 14, dispels = 2, kept = 3, saves = 0 }
			ns.healer.pullSummary(true)
		else ns.healer.preview(tonumber(name) or 10) end
		local f = rawget(_G, "SpicyKillStreaksLifeline")
		f.t = 1
		ns.healer.cardStep(f, 0)
		f:SetScript("OnUpdate", nil)
	elseif kind == "combo" then
		-- (a team combo at x5, as it looks just after the kill; combo:end for the summary, combo:8 for the top)
		RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff468" }, MAGE = { colorStr = "ff3fc7eb" },
			WARRIOR = { colorStr = "ffc69b6d" }, PRIEST = { colorStr = "ffffffff" } }
		local CB = ns.combo
		local n = tonumber(name) or 5
		local chain = { kills = n, people = 4, members = {}, order = {}, started = GetTime() - 11, last = GetTime() - 2,
			latest = "Ann", secs = 11 }
		local who = { { "Bob", "ROGUE" }, { "You", "WARRIOR", true }, { "Ann", "MAGE" }, { "Grug", "PRIEST" } }
		for i, w in ipairs(who) do
			chain.members[w[1]] = { name = w[1], class = w[2], you = w[3], n = 1 }
			chain.order[i] = w[1]
		end
		chain.members.Bob.n = n - 3
		if name == "end" then chain.mvp = { name = "Bob", class = "ROGUE", n = n - 3 } end
		CB.draw(chain, name == "end")
		local f = rawget(_G, "SpicyKillStreaksTeamCombo")
		f.pop, f.t = 1, 1
		CB.step(f, 0)
		f:SetScript("OnUpdate", nil)
	elseif kind == "heat" then
		-- (the heat meter's gauge at four heats, bigger, as each looks a moment in; heat:classic in
		-- the Classic WoW look; and a friend's tooltip with their heat line)
		local HT = ns.heat
		local look = name == "classic" and "classic" or "spicy"
		RAID_CLASS_COLORS = { PALADIN = { colorStr = "fff48cba" } }
		local states = {
			{ v = 40, kills = 2 }, { v = 62, kills = 3 }, { v = 84, kills = 4 }, { v = 100, fire = true, kills = 6 },
		}
		for i, st in ipairs(states) do
			local g = HT.buildGauge(UIParent, look)
			g:SetScale(1.7)
			g:SetPoint("TOPLEFT", UIParent, "TOPLEFT", (90 + ((i - 1) % 2) * 300), -(70 + math.floor((i - 1) / 2) * 115))
			HT.setGauge(g, st.v, st.fire)
			g.shown = st.v
			math.randomseed(i * 7)
			for _ = 1, 30 do HT.step(g, 0.05) end
			g:SetScript("OnUpdate", nil)
			local cap = UIParent:CreateFontString(nil, "OVERLAY")
			cap:SetFont("Fonts\\FRIZQT__.TTF", 13, "")
			cap:SetTextColor(0.85, 0.8, 0.75)
			cap:SetPoint("TOP", g, "BOTTOM", 0, -6)
			cap:SetText(st.kills .. " kills in a few minutes")
		end
		-- a friend's tooltip, with the line the addon adds
		local bob = "Player-1-0002"
		HT.allies[bob] = { v = 100, at = HT.now(), fire = true, fireAt = HT.now() - 40, kills = { HT.now(), HT.now(), HT.now(), HT.now(), HT.now(), HT.now() }, name = "Bob", class = "PALADIN" }
		local savedP, savedG = UnitIsPlayer, UnitGUID
		UnitIsPlayer, UnitGUID = function() return true end, function() return bob end
		local line, r, g, b = HT.tooltipLine("mouseover")
		UnitIsPlayer, UnitGUID = savedP, savedG
		local tip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		tip:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		tip:SetBackdropColor(0, 0, 0, 0.85)
		tip:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
		tip:SetSize(330, 96)
		tip:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 153, -455)
		local rows = { { "Bob", 0.96, 0.55, 0.73, 15 }, { "Level 60 Human Paladin (Player)", 1, 1, 1, 12 }, { "<Spice Guild>", 0.25, 1, 0.25, 12 }, { line or "?", r or 1, g or 1, b or 1, 12 } }
		local prev
		for i, rw in ipairs(rows) do
			local fs = tip:CreateFontString(nil, "OVERLAY")
			fs:SetFont("Fonts\\FRIZQT__.TTF", rw[5], "")
			fs:SetTextColor(rw[2], rw[3], rw[4])
			fs:SetText(rw[1])
			if prev then fs:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -4) else fs:SetPoint("TOPLEFT", tip, "TOPLEFT", 10, -10) end
			prev = fs
		end
		local cap = UIParent:CreateFontString(nil, "OVERLAY")
		cap:SetFont("Fonts\\FRIZQT__.TTF", 13, "")
		cap:SetTextColor(0.85, 0.8, 0.75)
		cap:SetPoint("TOP", tip, "BOTTOM", 0, -6)
		cap:SetText("A friend's tooltip")
	elseif kind == "settings" then
		-- WoW's Settings > AddOns with our entries. The panel around them is a stand-in drawn here
		-- (its size and list as in the retail client); the page inside is the addon's own.
		local cats = {}
		Settings = {
			RegisterCanvasLayoutCategory = function(frame, n) cats[#cats + 1] = { frame = frame, name = n } return { GetID = function() return 1 end } end,
			RegisterCanvasLayoutSubcategory = function(_, frame, n)
				cats[#cats + 1] = { frame = frame, name = n, sub = true }
				local id = #cats
				return { GetID = function() return id end }
			end,
			RegisterAddOnCategory = function() end,
			OpenToCategory = function() end,
		}
		ui.registerSettings()
		local want = name ~= "" and name or "home"
		local panel = CreateFrame("Frame", nil, UIParent)
		panel:SetSize(1000, 720)
		panel:SetPoint("CENTER")
		local function box(parent, r, g, b, a, l, t, rr, bb)
			local tex = parent:CreateTexture(nil, "BACKGROUND")
			tex:SetColorTexture(r, g, b, a)
			tex:SetPoint("TOPLEFT", l, -t)
			tex:SetPoint("BOTTOMRIGHT", -rr, bb)
			return tex
		end
		box(panel, 0.30, 0.28, 0.24, 1, 0, 0, 0, 0)
		box(panel, 0.07, 0.07, 0.08, 1, 2, 2, 2, 2)
		box(panel, 0.11, 0.11, 0.12, 1, 2, 2, 2, 690)
		local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		title:SetPoint("TOP", 0, -8)
		title:SetText("Options")
		local function label(parent, txt, x, y, r, g, b, size)
			local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			fs:SetFont("Fonts\\FRIZQT__.TTF", size or 13)
			fs:SetPoint("TOPLEFT", x, -y)
			fs:SetTextColor(r or 1, g or 1, b or 1)
			fs:SetText(txt)
			return fs
		end
		label(panel, "Game", 30, 44, 0.6, 0.6, 0.6, 14)
		label(panel, "AddOns", 100, 44, 1, 0.82, 0, 14)
		box(panel, 0.04, 0.04, 0.05, 1, 12, 74, 768, 50)
		local y = 84
		for _, c in ipairs(cats) do
			local page = c.frame.page()
			local on = page == want
			if on then box(panel, 0.25, 0.22, 0.14, 1, 14, y - 3, 770, 720 - y - 18) end
			label(panel, (c.sub and "" or "- ") .. c.name, c.sub and 36 or 20, y, on and 1 or (c.sub and 0.85 or 1),
				on and 1 or (c.sub and 0.85 or 0.82), on and 1 or (c.sub and 0.85 or 0), c.sub and 12 or 13)
			y = y + (c.sub and 21 or 24)
		end
		local closeB = label(panel, "Close", 900, 692, 1, 0.82, 0, 13)
		local canvas
		for _, c in ipairs(cats) do if c.frame.page() == want then canvas = c.frame end end
		canvas = canvas or cats[1].frame
		canvas:SetParent(panel)
		canvas:SetPoint("TOPLEFT", panel, "TOPLEFT", 240, -74)
		canvas:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -12, 50)
		canvas:Show()
	else
		error("unknown screen: " .. tostring(screen))
	end
	for _ = 1, 3 do runTimers() end
	for id in clicks:gmatch("%d+") do
		local o = OBJECTS[tonumber(id)]
		if o and o.__scripts.OnClick then
			local ok, err = pcall(o.__scripts.OnClick, o, "LeftButton")
			if not ok then io.stderr:write("click " .. id .. ": " .. tostring(err) .. "\n") end
			for _ = 1, 3 do runTimers() end
		end
	end
	if ns.preview and ns.preview.step then for _ = 1, 20 do ns.preview.step(0.05) end end -- (animations a second in)
	-- (the Heat page's sample gauge: at its first ON FIRE)
	local hd = ns.heat and ns.heat.pageDemo
	if hd and hd.demo then math.randomseed(3) for _ = 1, 112 do ns.heat.step(hd, 0.05) end end
	dump(out)
end

-- Load the addon in the fake WoW, logged in; tests/ui_smoke.lua then calls PREVIEW.run
local here = debug.getinfo(1, "S").source:match("^@(.*)/tools/preview/scene%.lua$") or "."
arg = { here .. "/SpicyKillStreaks" }
dofile(here .. "/tests/ui_smoke.lua")
