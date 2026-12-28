-- Spicy Kill Streaks: Enemy radar. A small, quiet alert when an enemy player flagged for PvP shows
-- up, and an optional Nearby list of the ones seen in the last minute (a little like the old Spy).
--
-- WoW Forever gives addons no combat log, so the radar only knows the players the game shows us:
-- enemy nameplates (the main source, ~40-60 yards in sight; needs enemy nameplates on), our target,
-- mouseover, and our party's or raid's targets. Players in stealth or out of sight can't be seen.
-- Only in the open world: not in battlegrounds, arenas, instances, sanctuaries, and (unless
-- switched on) not in cities and inns. Players on the KOS list or from a guild we're at war with
-- get those louder alerts instead (Kos.lua, War.lua); the radar lists them with a tag.
-- Every value read from a unit is checked for secrets before it's used.
local ADDON, ns = ...

local radar = {}
ns.radar = radar

local function core() return ns.core end
local function cfg() return ns.core.db().profile.radar end

radar.EVERY = 300    -- seconds before the same player can alert again
radar.SHOW = 4.5     -- seconds an alert stays (then fades)
radar.FADE = 0.8
radar.KEEP = 60      -- seconds a player stays on the Nearby list after we last saw them
radar.ROWS = 8       -- rows on the Nearby list
radar.MAX_SEEN = 200 -- players remembered (the list wipes when full)

local seen, seenCount = {}, 0 -- GUID -> { name, class, level, guild, first, last, alerted }
local plates = {}             -- nameplate unit -> GUID (on screen now)

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local MODERN = {
	panel = { 0.07, 0.06, 0.06 }, border = { 0.25, 0.20, 0.18 }, text = { 0.96, 0.93, 0.90 },
	muted = { 0.63, 0.58, 0.55 }, accent = { 1, 0.36, 0.14 }, gold = { 1, 0.79, 0.32 },
}
local TOOLTIP_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local FLAT_BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }

local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function usable(v) return not isSecret(v) and type(v) == "string" and v ~= "" end
local function isPlayerGUID(guid)
	return usable(guid) and #guid <= 40 and guid:match("^Player%-[%w%-]+$") ~= nil
end
local function cleanText(s, max)
	if not usable(s) then return nil end
	s = strtrim((s:gsub("[|\r\n\t]", "")))
	if s == "" then return nil end
	return strsub(s, 1, max or 40)
end
local function classic() return not (ns.ui and ns.ui.theme and ns.ui.theme() == "spicy") end

-- On? (Simple mode, the announcer alone, keeps it off unless it was switched on there)
function radar.on()
	local c = cfg()
	if not c.enabled then return false end
	if core().db().profile.mode == "classic" and rawget(c, "enabled") == nil then return false end
	return true
end

-- Somewhere the radar works: the open world, not a sanctuary, and (unless asked) not resting
function radar.here()
	if core().inPvP() then return false end
	local okI, inInstance = pcall(IsInInstance)
	if not okI or isSecret(inInstance) or inInstance then return false end
	if type(GetZonePVPInfo) == "function" then
		local ok, kind = pcall(GetZonePVPInfo)
		if ok and kind == "sanctuary" then return false end
	end
	if not cfg().resting and type(IsResting) == "function" then
		local ok, resting = pcall(IsResting)
		if ok and resting == true then return false end
	end
	if cfg().mineflagged then
		local ok, me = pcall(UnitIsPVP, "player")
		if not ok or isSecret(me) or not me then return false end
	end
	return true
end

-- Enemy nameplates are what the radar mostly sees by: are they on?
function radar.platesOn()
	if type(GetCVarBool) ~= "function" then return true end
	local ok, on = pcall(GetCVarBool, "nameplateShowEnemies")
	return not ok or on and true or false
end
function radar.turnPlatesOn()
	if InCombatLockdown and InCombatLockdown() then return false end
	return pcall(SetCVar, "nameplateShowEnemies", "1") and true or false
end

-- Two more nameplate settings that decide how much it sees: "Always show nameplates" (else they only
-- show in combat, and the radar barely sees anyone while out questing), and how far away they show
radar.PLATE_FAR = 60 -- yards: as far as the game lets nameplates go (it caps lower values itself)
local function cvar(name)
	if type(GetCVar) ~= "function" then return nil end
	local ok, v = pcall(GetCVar, name)
	return ok and v or nil
end
function radar.platesAlways()
	local v = cvar("nameplateShowAll")
	return v == nil or v == "1"
end
function radar.plateDistance() return tonumber(cvar("nameplateMaxDistance")) end
-- What could be better: { always = true } (only in combat), { far = n } (closer than PLATE_FAR)
function radar.plateIssues()
	local out = {}
	if not radar.platesAlways() then out.always = true end
	local d = radar.plateDistance()
	if d and d < radar.PLATE_FAR then out.far = d end
	return next(out) and out or nil
end
-- Turn on "Always show" and push the distance out; false in combat (the game won't let us)
function radar.fixPlates()
	if InCombatLockdown and InCombatLockdown() then return false end
	if not radar.platesAlways() then pcall(SetCVar, "nameplateShowAll", "1") end
	local d = radar.plateDistance()
	if d and d < radar.PLATE_FAR then pcall(SetCVar, "nameplateMaxDistance", tostring(radar.PLATE_FAR)) end
	return true
end

-- What the bounties, the KOS list and At War say about a player: "WANTED", "KOS", "WAR" or nil
-- (their own alerts play)
local function tagOf(guid, name, guild)
	if ns.bounty and ns.bounty.total then
		local ok, total = pcall(ns.bounty.total, guid)
		if ok and total then return "WANTED" end
	end
	local kos = ns.kos
	if kos and kos.entry and kos.entry(guid) then return "KOS" end
	local war = ns.war
	if war and guild and war.against and war.against(guild) then return "WAR" end
	return nil
end
local function friendlyPick(guid, name)
	local kos = ns.kos
	return kos and kos.dnkFind and kos.dnkFind(guid, name) and true or false
end

-- ---------------------------------------------------------------------------------------------
-- Sounds: quiet ones, the game's own (by sound kit name, looked up when played)
-- ---------------------------------------------------------------------------------------------
radar.SOUNDS = {
	{ key = "simmer", label = "Simmer", file = MEDIA .. "Radar\\simmer.ogg" }, -- tools/radar/simmer.py
	{ key = "sonar", label = "Sonar", file = MEDIA .. "Radar\\sonar.ogg" }, -- tools/radar/sonar.py
	{ key = "sonarhigh", label = "Sonar, higher", file = MEDIA .. "Radar\\sonar-high.ogg" },
	{ key = "ping", label = "Map ping", kit = "MAP_PING" },
	{ key = "click", label = "Soft click", kit = "IG_MAINMENU_OPTION_CHECKBOX_ON" },
	-- (also heard elsewhere in the addon)
	{ key = "sizzle", label = "Sizzle", file = 566261 },
	{ key = "stars", label = "Stars", file = MEDIA .. "Stingers\\stars\\1.ogg" },
	{ key = "synth", label = "Synth", file = MEDIA .. "Stingers\\synth\\1.ogg" },
	{ key = "inferno", label = "Inferno", file = MEDIA .. "Stingers\\inferno\\1.ogg" },
	{ key = "blaster", label = "Blaster", file = MEDIA .. "Stingers\\blaster\\1.ogg" },
	{ key = "readycheck", label = "Ready check", kit = "READY_CHECK" },
	{ key = "drum", label = "Alarm drum", file = 1487136 },
	{ key = "raidwarning", label = "Raid warning", kit = "RAID_WARNING" },
}
function radar.play(key, forced)
	local special = core().special
	if not forced and (not core().db().profile.dosound or special.soundMuted()) then return end
	local snd = radar.SOUNDS[1]
	for _, s in ipairs(radar.SOUNDS) do if s.key == key then snd = s end end
	local channel = core().db().profile.soundchannel or "Master"
	if snd.file then
		pcall(PlaySoundFile, snd.file, channel)
		return
	end
	local id = type(SOUNDKIT) == "table" and SOUNDKIT[snd.kit]
	if type(id) == "number" then pcall(PlaySound, id, channel) end
end

-- ---------------------------------------------------------------------------------------------
-- Drawing helpers
-- ---------------------------------------------------------------------------------------------
local function classColor(class)
	local c = class and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[class]
	if type(c) ~= "table" then c = nil end
	if c and c.r then return c.r, c.g, c.b end
	if c and type(c.colorStr) == "string" then
		local hex = c.colorStr
		return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255
	end
	return 0.93, 0.90, 0.87
end
local function classIcon(class)
	if not class then return "Interface\\Icons\\INV_Misc_QuestionMark" end
	return "Interface\\Icons\\ClassIcon_" .. class:sub(1, 1) .. class:sub(2):lower()
end
local function paintBox(f, look)
	if not f.SetBackdrop then return end
	if look == "classic" then
		f:SetBackdrop(TOOLTIP_BACKDROP)
		f:SetBackdropColor(0, 0, 0, 0.82)
		f:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.9)
		if f.emberDepth then f.emberDepth.sheen:Hide() f.emberDepth.top:Hide() end
	else
		local kit = ns.ui and ns.ui.kit
		-- (another Modern style: its own card)
		if kit and kit.worldCard and not f.styled and kit.worldCard(f) then return end
		if f.styled then return end
		f:SetBackdrop(FLAT_BACKDROP)
		f:SetBackdropColor(MODERN.panel[1], MODERN.panel[2], MODERN.panel[3], 0.93)
		f:SetBackdropBorderColor(MODERN.border[1], MODERN.border[2], MODERN.border[3], 1)
		-- (Ember glass: lifted a little, as the settings window's cards)
		if kit and kit.depth then kit.depth(f) end
	end
end
local function setFont(fs, size, look, heading)
	if heading and look ~= "classic" then
		fs:SetFont(core().fonts.bangers.path, size + 2, "")
		fs:SetShadowOffset(1, -1)
	else
		fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "")
		fs:SetShadowOffset(1, -1)
	end
end
local function levelText(level)
	if type(level) ~= "number" then return nil end
	return level < 0 and "??" or tostring(level)
end
-- "60 · Guild name" (the second line of an alert)
local function detail(e)
	local parts = {}
	local lv = levelText(e.level)
	if lv then parts[#parts + 1] = "Level " .. lv end
	if e.guild then parts[#parts + 1] = "<" .. e.guild .. ">" end
	return table.concat(parts, "  ")
end

-- Where a frame sits: saved as ax, ay / lx, ly (from the screen's left and top), else its default.
-- The alert's default is just under the callouts (SpicyKillStreaksAnchor), where KOS sightings
-- show, so it moves with them; the list's is on the right.
-- Where they start: the alert just above where Kudos cards start (on the left, above the chat
-- window), the list on the right
local DEFAULTS = { l = { "RIGHT", UIParent, "RIGHT", -220, 80 } }
radar.DEFAULTS = DEFAULTS
local function place(f, key)
	local c = cfg()
	f:ClearAllPoints()
	if c[key .. "x"] and c[key .. "y"] then
		f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", c[key .. "x"], c[key .. "y"])
		return
	end
	if key == "a" then
		local chat = rawget(_G, "ChatFrame1")
		if chat and chat.GetTop and chat:GetTop() then
			f:SetPoint("BOTTOMLEFT", chat, "TOPLEFT", -4, 206)
		else
			f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 430)
		end
		return
	end
	local d = DEFAULTS[key]
	f:SetPoint(d[1], d[2], d[3], d[4], d[5])
end
local function makeMovable(f, key)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if self.unlocked then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local l, t = self:GetLeft(), self:GetTop()
		if l and t then
			cfg()[key .. "x"], cfg()[key .. "y"] = math.floor(l + 0.5), math.floor(t - (UIParent:GetHeight() or 0) + 0.5)
			place(self, key)
		end
	end)
end

-- ---------------------------------------------------------------------------------------------
-- The alert: a small card under the top of the screen, faded in and out, never in the way of a
-- click (it only takes the mouse while being moved).
-- ---------------------------------------------------------------------------------------------
local alert
local ALERT_W, ALERT_H = 236, 42
-- parent: a preview's stage (What's new), drawn there and left to it; else the real one
local function buildAlert(look, parent)
	local f = CreateFrame("Frame", not parent and "SpicyKillStreaksRadarAlert" or nil, parent or UIParent, "BackdropTemplate")
	f.look = look
	f:SetSize(ALERT_W, ALERT_H)
	if not parent then f:SetFrameStrata("HIGH") end
	f:EnableMouse(false)
	f.takesMouse = false
	paintBox(f, look)
	f.strip = f:CreateTexture(nil, "ARTWORK")
	f.strip:SetTexture(WHITE)
	f.strip:SetPoint("TOPLEFT", 1, -1)
	f.strip:SetPoint("BOTTOMLEFT", 1, 1)
	f.strip:SetWidth(3)
	if look == "classic" then f.strip:Hide() end
	local kit = ns.ui and ns.ui.kit
	if look ~= "classic" and kit and kit.glow then
		-- Ember glass: the player's class colour washes in from the strip and glows behind it
		f.wash = f:CreateTexture(nil, "BORDER")
		f.wash:SetPoint("TOPLEFT", 1, -1)
		f.wash:SetPoint("BOTTOMLEFT", 1, 1)
		f.wash:SetWidth(ALERT_W * 0.6)
		f.aura = kit.glow(f, { 1, 1, 1 }, 0.5, "BACKGROUND", 3)
		f.aura:SetPoint("CENTER", f, "LEFT", 2, 0)
		f.aura:SetSize(46, ALERT_H * 1.5)
	end
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetSize(26, 26)
	f.icon:SetPoint("LEFT", look == "classic" and 9 or 11, 0)
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.name = f:CreateFontString(nil, "OVERLAY")
	setFont(f.name, 13, look)
	f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, 0)
	f.name:SetPoint("RIGHT", -64, 0)
	f.name:SetJustifyH("LEFT")
	f.name:SetWordWrap(false)
	f.sub = f:CreateFontString(nil, "OVERLAY")
	setFont(f.sub, 10, look)
	f.sub:SetPoint("BOTTOMLEFT", f.icon, "BOTTOMRIGHT", 8, 0)
	f.sub:SetPoint("RIGHT", -10, 0)
	f.sub:SetJustifyH("LEFT")
	f.sub:SetWordWrap(false)
	f.tag = f:CreateFontString(nil, "OVERLAY")
	setFont(f.tag, 10, look)
	f.tag:SetPoint("TOPRIGHT", -10, -8)
	f.tag:SetJustifyH("RIGHT")
	f.badge = f:CreateTexture(nil, "ARTWORK") -- (Hostile or Peaceful)
	f.badge:SetSize(13, 13)
	f.badge:SetPoint("RIGHT", f.tag, "LEFT", -4, 0)
	f.badge:Hide()
	if look == "classic" then
		f.sub:SetTextColor(0.75, 0.75, 0.75)
		f.tag:SetTextColor(1, 0.82, 0)
	else
		f.sub:SetTextColor(MODERN.muted[1], MODERN.muted[2], MODERN.muted[3])
		f.tag:SetTextColor(MODERN.accent[1], MODERN.accent[2], MODERN.accent[3])
	end
	f:Hide()
	if parent then return f end
	makeMovable(f, "a")
	place(f, "a")
	f:SetScript("OnUpdate", function(self, dt)
		if self.unlocked then self:SetAlpha(1) return end
		self.age = (self.age or 0) + dt
		local a
		if self.age < 0.2 then a = self.age / 0.2
		elseif self.age < radar.SHOW then a = 1
		else a = 1 - (self.age - radar.SHOW) / radar.FADE end
		if a <= 0 then self:Hide() return end
		self:SetAlpha(a)
	end)
	return f
end
local function alertFrame()
	local look = classic() and "classic" or "spicy"
	if alert and alert.look ~= look then alert:Hide() alert = nil end
	if not alert then
		alert = rawget(_G, "SpicyKillStreaksRadarAlert")
		if alert and alert.look ~= look then alert = nil end
		alert = alert or buildAlert(look)
	end
	return alert
end
radar.alertFrame = alertFrame

local setBadge -- (with Hostile and Peaceful, below)
local function fillAlert(f, e)
	local r, g, b = classColor(e.class)
	f.icon:SetTexture(classIcon(e.class))
	f.name:SetText(e.name or "?")
	f.name:SetTextColor(r, g, b)
	f.strip:SetVertexColor(r, g, b, 1)
	local kit = ns.ui and ns.ui.kit
	if f.wash and kit then
		kit.fade(f.wash, "HORIZONTAL", { r, g, b, 0.18 }, { r, g, b, 0 })
		f.aura:SetVertexColor(r, g, b, 0.55)
	end
	f.sub:SetText(detail(e) ~= "" and detail(e) or "Enemy player")
	f.extra = 0
	f.tag:SetText("nearby")
	setBadge(f.badge, e)
end

-- Show the alert for a player. A second one while it's up joins it ("+1 more"), quietly.
function radar.showAlert(e, quiet)
	local f = alertFrame()
	if f:IsShown() and not f.unlocked and (f.age or 0) < radar.SHOW then
		f.extra = (f.extra or 0) + 1
		f.tag:SetText("+" .. f.extra .. " more")
		return f
	end
	fillAlert(f, e)
	f.age = 0
	f:SetAlpha(0)
	f:Show()
	if not quiet and cfg().sound then radar.play(cfg().kit or "simmer") end
	return f
end

-- ---------------------------------------------------------------------------------------------
-- The Nearby list: who we've seen in the last minute, newest first, fading as they age
-- ---------------------------------------------------------------------------------------------
local list, ticker
local LIST_W, ROW_H = 214, 18
local function buildList(look, parent)
	local f = CreateFrame("Frame", not parent and "SpicyKillStreaksRadarList" or nil, parent or UIParent, "BackdropTemplate")
	f.look = look
	f:SetSize(LIST_W, 30)
	if not parent then f:SetFrameStrata("MEDIUM") end
	f:EnableMouse(not parent)
	paintBox(f, look)
	f.title = f:CreateFontString(nil, "OVERLAY")
	setFont(f.title, 12, look, true)
	f.title:SetPoint("TOPLEFT", look == "classic" and 10 or 9, -8)
	f.title:SetText(look == "classic" and "Nearby" or "NEARBY")
	if look == "classic" then f.title:SetTextColor(1, 0.82, 0) else f.title:SetTextColor(MODERN.gold[1], MODERN.gold[2], MODERN.gold[3]) end
	f.count = f:CreateFontString(nil, "OVERLAY")
	setFont(f.count, 10, look)
	f.count:SetPoint("TOPRIGHT", -10, -9)
	f.count:SetTextColor(0.66, 0.61, 0.56)
	f.rows = {}
	for i = 1, radar.ROWS do
		local row = CreateFrame("Frame", nil, f)
		row:SetSize(LIST_W - 16, ROW_H)
		row:SetPoint("TOPLEFT", 8, -26 - (i - 1) * ROW_H)
		row.dot = row:CreateTexture(nil, "ARTWORK")
		row.dot:SetTexture(WHITE)
		row.dot:SetSize(3, ROW_H - 6)
		row.dot:SetPoint("LEFT", 0, 0)
		row.name = row:CreateFontString(nil, "OVERLAY")
		setFont(row.name, 11, look)
		row.name:SetJustifyH("LEFT")
		row.name:SetWordWrap(false)
		row.info = row:CreateFontString(nil, "OVERLAY")
		setFont(row.info, 10, look)
		row.info:SetPoint("RIGHT", 0, 0)
		row.info:SetJustifyH("RIGHT")
		row.badge = row:CreateTexture(nil, "ARTWORK")
		row.badge:SetSize(13, 13)
		row.badge:SetPoint("RIGHT", row.info, "LEFT", -5, 0)
		row.badge:Hide()
		row.name:ClearAllPoints()
		row.name:SetPoint("LEFT", 8, 0)
		row.name:SetPoint("RIGHT", row.badge, "LEFT", -5, 0)
		row:Hide()
		f.rows[i] = row
		if not parent then
			-- your own mark: a skull and a sprig just outside the list's right edge
			row.marks = {}
			for j, kind in ipairs({ "hostile", "peaceful" }) do
				local mb = CreateFrame("Button", nil, row)
				mb:SetSize(18, 18)
				mb:SetPoint("LEFT", row, "RIGHT", 14 + (j - 1) * 21, 0)
				mb:RegisterForClicks("LeftButtonUp")
				mb.bg = mb:CreateTexture(nil, "BACKGROUND")
				mb.bg:SetAllPoints()
				mb.bg:SetTexture(WHITE)
				mb.icon = mb:CreateTexture(nil, "ARTWORK")
				mb.icon:SetSize(12, 12)
				mb.icon:SetPoint("CENTER", 0, 0)
				mb.icon:SetTexture(MEDIA .. "Icons\\" .. radar.BADGES[kind].icon)
				mb.kind = kind
				mb:SetScript("OnClick", function(self)
					local e = row.entry
					if not e or e.tag then return end
					radar.setMark(e, radar.markOf(e) ~= kind and kind or nil)
					local onEnter = self:GetScript("OnEnter")
					if onEnter then onEnter(self) end
				end)
				mb:SetScript("OnEnter", function(self)
					local e = row.entry
					if not e or not GameTooltip then return end
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					local on = radar.markOf(e) == kind
					GameTooltip:SetText(on and ("You marked " .. (e.name or "them") .. " " .. radar.MOOD_TEXT[kind]) or ("Mark " .. radar.MOOD_TEXT[kind]))
					GameTooltip:AddLine(on and "Click: clear your mark (back to the guess)" or "Your mark wins over the addon's guess", 0.75, 0.75, 0.75)
					GameTooltip:Show()
				end)
				mb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
				row.marks[kind] = mb
			end
			-- right-click: KOS, Do not kill, copy name (a left drag still moves the list)
			row:EnableMouse(true)
			row:RegisterForDrag("LeftButton")
			row:SetScript("OnDragStart", function() if f.unlocked then f:StartMoving() end end)
			row:SetScript("OnDragStop", function() local stop = f:GetScript("OnDragStop") if stop then stop(f) end end)
			row:SetScript("OnMouseUp", function(self, button)
				if button == "RightButton" and self.entry then radar.openRowMenu(self, self.entry) end
			end)
			row:SetScript("OnEnter", function(self)
				if not self.entry or not GameTooltip then return end
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetText(self.entry.name or "?")
				local _, what = radar.badgeOf(self.entry)
				local word = what == "KOS" and "|cffff5544On your KOS list|r" or what == "WAR" and "|cffff5544From a guild you're at war with|r"
					or radar.MOOD_TEXT[what or ""]
				if what == "WANTED" and ns.bounty then
					local total = self.entry.bounty or ns.bounty.total(self.entry.guid)
					word = "|cffffd100WANTED: " .. ns.bounty.goldText(total or 0) .. " bounty|r"
				end
				if word then GameTooltip:AddLine(word) end
				if radar.markOf(self.entry) and not self.entry.tag then GameTooltip:AddLine("(your mark)", 0.75, 0.75, 0.75) end
				local line = radar.moodLine(self.entry)
				if line then GameTooltip:AddLine(line, 0.85, 0.82, 0.78) end
				GameTooltip:AddLine("Right-click: mark, KOS, bounty, Do not kill, copy name", 0.75, 0.75, 0.75)
				GameTooltip:Show()
			end)
			row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		end
	end
	f:Hide()
	if parent then return f end
	makeMovable(f, "l")
	f.unlocked = true -- (the list can always be dragged by its edge or title)
	place(f, "l")
	return f
end
local function listFrame()
	local look = classic() and "classic" or "spicy"
	if list and list.look ~= look then list:Hide() list = nil end
	if not list then
		list = rawget(_G, "SpicyKillStreaksRadarList")
		if list and list.look ~= look then list = nil end
		list = list or buildList(look)
	end
	return list
end
radar.listFrame = listFrame

local function ago(seconds)
	if seconds < 5 then return "now" end
	if seconds < 60 then return math.floor(seconds) .. "s" end
	return math.floor(seconds / 60) .. "m"
end

-- Players to list, newest first
function radar.recent(now)
	now = now or GetTime()
	local out = {}
	for guid, e in pairs(seen) do
		if e.onPlate or now - e.last <= radar.KEEP then out[#out + 1] = e end
	end
	table.sort(out, function(a, b)
		if a.onPlate ~= b.onPlate then return a.onPlate and true or false end
		return a.last > b.last
	end)
	return out
end

-- "3-1" after a name: our kills and deaths against them (green ahead, red behind), or ""
function radar.scoreText(e)
	local kills, deaths
	if e.score then kills, deaths = e.score[1], e.score[2] -- (samples)
	elseif ns.kos and ns.kos.score then kills, deaths = ns.kos.score(e.guid) end
	if not kills then return "" end
	local colour = kills > deaths and "ff66dd77" or (kills < deaths and "ffff6655" or "ffb8b0a8")
	return ("  |c%s%d-%d|r"):format(colour, kills, deaths)
end

-- "  150g" after a wanted player's name (a guild bounty, Bounty.lua), or ""
function radar.bountyText(e)
	local total = e.bounty
	if total == nil and not e.sample and ns.bounty and ns.bounty.total then total = ns.bounty.total(e.guid) end
	if not total then return "" end
	return "  |cffffd100" .. (total > 0 and ns.bounty.goldText(total) or "WANTED") .. "|r"
end

-- A bounty went up or came down: the Nearby list's tags follow
function radar.retag()
	for guid, e in pairs(seen) do
		if not e.sample then e.tag = tagOf(guid, e.name, e.guild) end
	end
	if list and list:IsShown() then radar.refreshList() end
end

-- ---------------------------------------------------------------------------------------------
-- How a player usually behaves around us (saved by GUID in db.global.radarMood, our own encounters
-- only): e engaged us (we dropped into combat, or they turned on us mid-fight, while they targeted
-- us and we weren't targeting them), g ganked us (killed us 10+ levels above), p passed us by
-- (on a nameplate a while, never in a fight with us). No combat log: a best guess, not proof.
-- ---------------------------------------------------------------------------------------------
radar.MOOD_MAX = 1000    -- players remembered (the oldest go first)
radar.PASS_MIN = 5       -- seconds on a nameplate before leaving counts as passing us by
radar.PASS_EVERY = 600   -- at most one pass per player every 10 minutes
radar.HOSTILE_AT = 2     -- engaged us this many times (a gank counts as two)
radar.PEACEFUL_AT = 5    -- passed us by this many times, and never engaged or killed us
local function moodStore()
	local g = core().db().global
	if type(g.radarMood) ~= "table" then g.radarMood = {} end
	return g.radarMood
end
local function moodOf(guid, make)
	if not isPlayerGUID(guid) then return nil end
	local store = moodStore()
	local m = store[guid]
	if not m and make then
		local count, oldest, oldestAt = 0, nil, nil
		for g, r in pairs(store) do
			count = count + 1
			if not oldestAt or (r.t or 0) < oldestAt then oldest, oldestAt = g, r.t or 0 end
		end
		if count >= radar.MOOD_MAX and oldest then store[oldest] = nil end
		m = { e = 0, g = 0, p = 0 }
		store[guid] = m
	end
	if m and make then m.t = time() end
	return m
end
radar.moodOf = moodOf

-- "hostile", "peaceful" or nil (and the tally it comes from)
function radar.mood(e)
	if not e then return nil end
	local m = e.mood or moodOf(e.guid) -- (samples carry their own)
	if not m then return nil end
	-- the player's own mark wins (shown even with the guesses switched off)
	if m.mark == "hostile" or m.mark == "peaceful" then return m.mark, m end
	if cfg().mood == false then return nil end
	local engaged, ganked, passed = tonumber(m.e) or 0, tonumber(m.g) or 0, tonumber(m.p) or 0
	if engaged + 2 * ganked >= radar.HOSTILE_AT then return "hostile", m end
	local killedMe = 0
	if not e.mood and ns.kos and ns.kos.score then local _, d = ns.kos.score(e.guid) killedMe = d or 0 end
	if passed >= radar.PEACEFUL_AT and engaged == 0 and ganked == 0 and killedMe == 0 then return "peaceful", m end
	return nil, m
end
-- The player's own mark: "hostile", "peaceful" or nil (back to the guess)
function radar.markOf(e)
	local m = e and (e.mood or moodOf(e.guid))
	return m and (m.mark == "hostile" or m.mark == "peaceful") and m.mark or nil
end
function radar.setMark(e, mark)
	if not e then return end
	if mark ~= "hostile" and mark ~= "peaceful" then mark = nil end
	local m = e.mood or moodOf(e.guid, mark ~= nil)
	if e.sample and not e.mood then e.mood = {} m = e.mood end
	if not m then return end
	m.mark = mark
	if radar.refreshList then radar.refreshList() end
end
-- A Nearby row's two mark buttons: lit in their colour when that's your mark, else dim
-- (none for KOS and At War players: they have theirs)
function radar.styleMarks(row, e)
	local mark = radar.markOf(e)
	for kind, mb in pairs(row.marks) do
		if e.tag then
			mb:Hide()
		else
			local c, on = radar.BADGES[kind].color, mark == kind
			if on then
				mb.icon:SetVertexColor(c[1], c[2], c[3], 1)
				mb.bg:SetVertexColor(c[1] * 0.3, c[2] * 0.3, c[3] * 0.3, 0.95)
			else
				mb.icon:SetVertexColor(0.62, 0.58, 0.55, 0.75)
				mb.bg:SetVertexColor(0.08, 0.07, 0.06, 0.85)
			end
			mb.on = on
			mb:Show()
		end
	end
end
radar.MOOD_TEXT = { hostile = "|cffff8a3dHostile|r", peaceful = "|cff7fd18bPeaceful|r" }
-- The small icon before a player's level: KOS and At War (theirs), else Hostile or Peaceful
radar.BADGES = {
	WANTED = { icon = "bounty", color = { 1, 0.82, 0 } },
	KOS = { icon = "kos", color = { 1, 0.33, 0.27 } },
	WAR = { icon = "war", color = { 1, 0.33, 0.27 } },
	hostile = { icon = "hostile", color = { 1, 0.54, 0.24 } },
	peaceful = { icon = "peaceful", color = { 0.5, 0.82, 0.55 } },
}
function radar.badgeOf(e)
	if e.tag then return radar.BADGES[e.tag], e.tag end
	local mood = radar.mood(e)
	return mood and radar.BADGES[mood], mood
end
function setBadge(tex, e)
	local b = e and radar.badgeOf(e)
	if b then
		tex:SetTexture(MEDIA .. "Icons\\" .. b.icon)
		tex:SetVertexColor(b.color[1], b.color[2], b.color[3], 1)
		tex:SetWidth(13)
		tex:Show()
	else
		tex:SetWidth(1)
		tex:Hide()
	end
	return b
end

-- One line for the tooltip: "Engaged you 2x, ganked you 1x, passed you by 5x"
function radar.moodLine(e)
	local _, m = radar.mood(e)
	if not m then return nil end
	local parts = {}
	if (m.e or 0) > 0 then parts[#parts + 1] = "engaged you " .. m.e .. "x" end
	if (m.g or 0) > 0 then parts[#parts + 1] = "ganked you " .. m.g .. "x" end
	if (m.p or 0) > 0 then parts[#parts + 1] = "passed you by " .. m.p .. "x" end
	if #parts == 0 then return nil end
	local line = table.concat(parts, ", ")
	return line:sub(1, 1):upper() .. line:sub(2)
end

-- In a fight: who's turned on us? (each player once per fight)
local engagedNow = {}
local function lookForEngage(unit)
	local ok, guid, onMe = pcall(function()
		if not UnitExists(unit) or not UnitIsPlayer(unit) or not UnitCanAttack("player", unit) then return nil end
		return UnitGUID(unit), UnitIsUnit(unit .. "target", "player")
	end)
	if not ok or isSecret(guid) or isSecret(onMe) or not isPlayerGUID(guid) then return end
	local mine = UnitGUID("target")
	if isSecret(mine) then mine = nil end
	local e = seen[guid]
	if e and (onMe or mine == guid) then e.fought = true end -- (fighting: not passing by)
	if onMe and mine ~= guid and not engagedNow[guid] then
		engagedNow[guid] = true
		local m = moodOf(guid, true)
		m.e = (m.e or 0) + 1
		if e then e.fought = true end
	end
end
function radar.checkEngaged()
	if not radar.on() or not radar.here() then return end
	for unit in pairs(plates) do lookForEngage(unit) end
	lookForEngage("target")
	lookForEngage("mouseover")
end
radar.lookForEngage = lookForEngage
function radar.combatStarted()
	wipe(engagedNow)
	radar.checkEngaged()
	C_Timer.After(0.5, radar.checkEngaged)
	C_Timer.After(1.5, radar.checkEngaged)
end

-- A player killed us (SpicyKillStreaks.lua): a gank counts against them
function radar.onDeath(guid, ganked)
	if not ganked or not radar.on() or not radar.here() then return end
	local m = moodOf(guid, true)
	if m then m.g = (m.g or 0) + 1 end
end

-- Fill a list's rows (the real list, or a preview's)
local function fillRows(f, rows, now)
	local shown = math.min(#rows, radar.ROWS)
	f.count:SetText(#rows > shown and (shown .. " of " .. #rows) or tostring(#rows))
	for i, row in ipairs(f.rows) do
		local e = rows[i]
		row.entry = e
		if e then
			local r, g, b = classColor(e.class)
			row.dot:SetVertexColor(r, g, b, 1)
			row.name:SetText((e.name or "?") .. radar.scoreText(e) .. radar.bountyText(e))
			row.name:SetTextColor(r, g, b)
			local age = now - e.last
			local info = (levelText(e.level) or "")
			setBadge(row.badge, e)
			if row.marks then radar.styleMarks(row, e) end
			row.info:SetText(info .. "  |cff9a8f86" .. ago(age) .. "|r")
			row.info:SetTextColor(0.85, 0.82, 0.78)
			row:SetAlpha(e.onPlate and 1 or math.max(0.4, 1 - age / radar.KEEP * 0.6))
			row:Show()
		else
			row:Hide()
		end
	end
	f:SetHeight(32 + shown * ROW_H)
end

function radar.refreshList()
	local c = cfg()
	local now = GetTime()
	-- (players still on a nameplate are seen now)
	for unit, guid in pairs(plates) do if seen[guid] then seen[guid].last = now end end
	local rows = ((list and list.demo) or (radar.on() and c.list and radar.here())) and radar.recent(now) or {}
	local f = (#rows > 0 or list) and listFrame() or nil
	if not f then return end
	if #rows == 0 and not f.demo then
		f:Hide()
		if ticker then ticker:Cancel() ticker = nil end
		return
	end
	fillRows(f, rows, now)
	f:Show()
	if not ticker then ticker = C_Timer.NewTicker(1, radar.refreshList) end
end

-- ---------------------------------------------------------------------------------------------
-- Seeing players
-- ---------------------------------------------------------------------------------------------
-- An enemy player the game shows us through this unit (nameplate, target, mouseover, a groupmate's
-- target): note them, and alert if they're new (or not seen for radar.EVERY seconds)
function radar.notice(unit)
	if not radar.on() or not radar.here() then return end
	local ok, guid, name, class, level, guild, flagged = pcall(function()
		if not UnitExists(unit) or not UnitIsPlayer(unit) or not UnitCanAttack("player", unit) then return nil end
		local _, classFile = UnitClass(unit)
		return UnitGUID(unit), GetUnitName(unit, true), classFile, UnitLevel(unit), (GetGuildInfo(unit)), UnitIsPVP(unit)
	end)
	if not ok or not isPlayerGUID(guid) then return end
	if isSecret(flagged) or not flagged then return end
	local now = GetTime()
	local e = seen[guid]
	if not e then
		seenCount = seenCount + 1
		if seenCount > radar.MAX_SEEN then wipe(seen) seenCount = 1 end
		e = { guid = guid, first = now }
		seen[guid] = e
	end
	e.last = now
	e.name = cleanText(name and (name:gsub("%-.*$", "")), 40) or e.name
	if usable(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then e.class = class end
	if type(level) == "number" and not isSecret(level) then e.level = level end
	e.guild = cleanText(guild, 40) or e.guild
	e.tag = tagOf(guid, e.name, e.guild)
	if type(unit) == "string" and unit:match("^nameplate%d+$") then
		plates[unit] = guid
		if not e.onPlate then e.since, e.fought = now, false end -- (a new visit)
		e.onPlate = true
	end
	if cfg().alert and not e.tag and not friendlyPick(guid, e.name) and (not e.alerted or now - e.alerted >= radar.EVERY) then
		e.alerted = now
		radar.showAlert(e)
	end
	if cfg().list then radar.refreshList() end
end

local function plateGone(unit)
	local guid = plates[unit]
	if not guid then return end
	plates[unit] = nil
	local e = seen[guid]
	if not e then return end
	e.last = GetTime()
	e.onPlate = false
	for _, g in pairs(plates) do if g == guid then e.onPlate = true end end
	-- gone again after a while without a fight: they passed us by
	if not e.onPlate and e.since and not e.sample and not e.fought and e.last - e.since >= radar.PASS_MIN
		and radar.on() and radar.here() then
		local m = moodOf(guid, true)
		if m and (not m.pt or time() - m.pt >= radar.PASS_EVERY) then
			m.p, m.pt = (m.p or 0) + 1, time()
		end
	end
	e.since = nil
end

-- Samples, for the settings page and the preview
radar.SAMPLES = {
	{ name = "Gorrak", class = "WARRIOR", level = 60, guild = "Bad Company", score = { 3, 1 }, mood = { e = 3, g = 1, p = 0 } },
	{ name = "Shadowfen", class = "ROGUE", level = 58, score = { 1, 4 } },
	{ name = "Zul'mara", class = "PRIEST", level = 60, guild = "Bad Company", mood = { e = 0, g = 0, p = 6 } },
	{ name = "Thrallson", class = "SHAMAN", level = 57, guild = "Iron Horde" },
}
function radar.sample()
	local e = radar.SAMPLES[math.random(#radar.SAMPLES)]
	local f = alertFrame()
	f:Hide()
	radar.showAlert(e, false)
	return f
end
function radar.sampleList()
	local now = GetTime()
	for i, s in ipairs(radar.SAMPLES) do
		local guid = "Player-0-SAMPLE" .. i
		seen[guid] = { guid = guid, name = s.name, class = s.class, level = s.level, guild = s.guild, score = s.score, mood = s.mood,
			first = now, last = now - (i - 1) * 14, onPlate = i == 1, sample = true }
	end
	seen["Player-0-SAMPLE2"].tag = "KOS"
	seen["Player-0-SAMPLE4"].tag, seen["Player-0-SAMPLE4"].bounty = "WANTED", 150
	local f = listFrame()
	f.demo = true
	radar.refreshList()
	return f
end
function radar.clearSamples()
	for guid, e in pairs(seen) do if e.sample then seen[guid] = nil end end
	if list then list.demo = nil end
	radar.refreshList()
end

-- Move: the alert stays up (with a sample) and both can be dragged until Done
function radar.unlock(on)
	local f = alertFrame()
	f.unlocked = on and true or nil
	f:EnableMouse(on and true or false)
	f.takesMouse = on and true or false
	if on then
		fillAlert(f, radar.SAMPLES[1])
		f.tag:SetText("drag me")
		f:SetAlpha(1)
		f:Show()
		radar.sampleList()
	else
		f:Hide()
		radar.clearSamples()
	end
end
function radar.resetPlaces()
	local c = cfg()
	c.ax, c.ay, c.lx, c.ly = nil, nil, nil, nil
	if alert then place(alert, "a") end
	if list then place(list, "l") end
end

-- A new theme: rebuilt in the new look next time they show (and now, if up)
-- ---------------------------------------------------------------------------------------------
-- Right-click on the Nearby list: add to (or take off) KOS or Do not kill, or copy the name
-- ---------------------------------------------------------------------------------------------
local menu, copyBox
local MENU_W, ITEM_H = 168, 20
local function closeMenu() if menu then menu:Hide() end end
radar.closeMenu = closeMenu

-- The choices for a player, from what the lists say now
function radar.menuItems(e)
	local kos, out = ns.kos, {}
	if not kos or not e then return out end
	local onKos = kos.entry and kos.entry(e.guid)
	local onDnk = kos.dnkFind and kos.dnkFind(e.guid, e.name)
	local function changed()
		e.tag = tagOf(e.guid, e.name, e.guild)
		radar.refreshList()
	end
	out[#out + 1] = onKos and { text = "Remove from KOS", run = function() kos.remove(e.guid) changed() end }
		or { text = "Add to KOS", run = function()
			kos.add(e.guid, e.name)
			changed()
			core().chat((e.name or "?") .. " is on your KOS list.")
		end }
	out[#out + 1] = onDnk and { text = "Remove from Do not kill", run = function()
			local _, key = kos.dnkFind(e.guid, e.name)
			if key then kos.dnkRemove(key) end
			changed()
		end }
		or { text = "Do not kill", run = function()
			kos.dnkAdd(e.guid, e.name)
			changed()
			core().chat((e.name or "?") .. " is on your Do not kill list.")
		end }
	-- a bounty (Bounty.lua): the page, with them picked
	if ns.bounty and ns.bounty.openFor then
		local mineUp = false
		for _, b in ipairs(ns.bounty.mine and ns.bounty.on() and ns.bounty.mine() or {}) do if b.target == e.guid then mineUp = true end end
		out[#out + 1] = { text = mineUp and "Raise my bounty" or "Put a bounty on them", run = function()
			ns.bounty.openFor(e.guid, e.name, e.class)
		end }
	end
	if e.sample then -- (the "Try it" samples: the lists stay as they are)
		for _, it in ipairs(out) do it.run = function() core().chat("That's a sample player: your lists stay as they are.") end end
	end
	-- your own mark (KOS and At War players have theirs already)
	if not e.tag then
		local mark = radar.markOf(e)
		if mark ~= "hostile" then out[#out + 1] = { text = "Mark Hostile", run = function() radar.setMark(e, "hostile") end } end
		if mark ~= "peaceful" then out[#out + 1] = { text = "Mark Peaceful", run = function() radar.setMark(e, "peaceful") end } end
		if mark then out[#out + 1] = { text = "Clear my mark", run = function() radar.setMark(e, nil) end } end
	end
	out[#out + 1] = { text = "Copy name", run = function() radar.copyName(e.name) end }
	return out
end

function radar.openRowMenu(owner, e)
	local look = classic() and "classic" or "spicy"
	if menu and menu.look ~= look then menu:Hide() menu = nil end
	if not menu then
		menu = CreateFrame("Frame", "SpicyKillStreaksRadarMenu", UIParent, "BackdropTemplate")
		menu.look = look
		menu:SetFrameStrata("DIALOG")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		paintBox(menu, look)
		menu.title = menu:CreateFontString(nil, "OVERLAY")
		setFont(menu.title, 12, look)
		menu.title:SetPoint("TOPLEFT", 10, -8)
		menu.title:SetPoint("RIGHT", -10, 0)
		menu.title:SetJustifyH("LEFT")
		menu.title:SetWordWrap(false)
		menu.items = {}
		for i = 1, 8 do
			local b = CreateFrame("Button", nil, menu)
			b:SetSize(MENU_W - 12, ITEM_H)
			b:SetPoint("TOPLEFT", 6, -26 - (i - 1) * ITEM_H)
			b.text = b:CreateFontString(nil, "OVERLAY")
			setFont(b.text, 11, look)
			b.text:SetPoint("LEFT", 6, 0)
			b.text:SetTextColor(0.92, 0.9, 0.86)
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.08)
			b:SetScript("OnClick", function(self)
				closeMenu()
				if self.run then self.run() end
			end)
			menu.items[i] = b
		end
		-- closes on a click anywhere else, or Escape
		if menu.RegisterEvent then pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN") end
		menu:SetScript("OnEvent", function(self)
			if self:IsShown() and not self:IsMouseOver() then self:Hide() end
		end)
		if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, "SpicyKillStreaksRadarMenu") end
		menu:Hide()
	end
	local r, g, b = classColor(e.class)
	menu.title:SetText(e.name or "?")
	menu.title:SetTextColor(r, g, b)
	local items = radar.menuItems(e)
	for i, btn in ipairs(menu.items) do
		local it = items[i]
		btn.run = it and it.run
		btn.text:SetText(it and it.text or "")
		btn:SetShown(it and true or false)
	end
	menu:SetSize(MENU_W, 34 + #items * ITEM_H)
	menu:ClearAllPoints()
	-- beside the list, on the side with more room: right of it on the left half of the screen
	local panel = owner:GetParent() or owner
	local mid = panel:GetCenter()
	local half = (UIParent:GetWidth() or 0) / 2
	if mid and half > 0 and mid < half then
		menu:SetPoint("TOPLEFT", owner, "TOPRIGHT", 12, 4)
		menu.side = "right"
	else
		menu:SetPoint("TOPRIGHT", owner, "TOPLEFT", -12, 4)
		menu.side = "left"
	end
	menu:Show()
	return menu
end

-- Addons can't reach the clipboard: a box with the name picked out, for Ctrl+C
function radar.copyName(name)
	name = cleanText(name, 40)
	if not name then return end
	local look = classic() and "classic" or "spicy"
	if copyBox and copyBox.look ~= look then copyBox:Hide() copyBox = nil end
	if not copyBox then
		copyBox = CreateFrame("Frame", "SpicyKillStreaksRadarCopy", UIParent, "BackdropTemplate")
		copyBox.look = look
		copyBox:SetSize(240, 72)
		copyBox:SetPoint("CENTER", 0, 120)
		copyBox:SetFrameStrata("DIALOG")
		copyBox:EnableMouse(true)
		paintBox(copyBox, look)
		copyBox.hint = copyBox:CreateFontString(nil, "OVERLAY")
		setFont(copyBox.hint, 10, look)
		copyBox.hint:SetPoint("TOP", 0, -10)
		copyBox.hint:SetTextColor(0.75, 0.72, 0.68)
		copyBox.hint:SetText("Ctrl+C to copy, Escape to close")
		local e = CreateFrame("EditBox", nil, copyBox, "InputBoxTemplate")
		e:SetSize(196, 24)
		e:SetPoint("TOP", copyBox.hint, "BOTTOM", 0, -8)
		e:SetAutoFocus(true)
		e:SetScript("OnEscapePressed", function() copyBox:Hide() end)
		e:SetScript("OnEnterPressed", function() copyBox:Hide() end)
		e:SetScript("OnTextChanged", function(self, user) if user then self:SetText(copyBox.name or "") self:HighlightText() end end)
		e:SetScript("OnKeyDown", function(_, key)
			if key == "C" and IsControlKeyDown and IsControlKeyDown() then C_Timer.After(0.1, function() copyBox:Hide() end) end
		end)
		copyBox.edit = e
		if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, "SpicyKillStreaksRadarCopy") end
	end
	copyBox.name = name
	copyBox:Show()
	copyBox.edit:SetText(name)
	copyBox.edit:SetFocus()
	copyBox.edit:HighlightText()
	return copyBox
end

function radar.applyTheme()
	closeMenu()
	if copyBox then copyBox:Hide() end
	local alertUp = alert and alert:IsShown() and alert.unlocked
	if list and list:IsShown() then
		local demo = list.demo
		list:Hide()
		list = nil
		listFrame().demo = demo
		radar.refreshList()
	end
	if alertUp then radar.unlock(true) end
end

function radar.forget()
	wipe(seen) wipe(plates)
	seenCount = 0
	radar.refreshList()
end
radar.seen = seen -- (for the smoke test)

-- ---------------------------------------------------------------------------------------------
-- A live preview on a stage (the What's new popup): the alert comes and goes with sample players,
-- each one joining the Nearby list beside it. Silent until a sound is picked (preview.play).
-- ---------------------------------------------------------------------------------------------
radar.PREVIEW_CYCLE = 3.4 -- seconds per sample player
function radar.buildPreview(stage, look)
	local pv = { look = look }
	local a = buildAlert(look, stage)
	a:SetPoint("LEFT", stage, "LEFT", 28, 0)
	local l = buildList(look, stage)
	l:SetPoint("RIGHT", stage, "RIGHT", -24, 0)
	pv.alert, pv.list, pv.showList = a, l, true
	local clock, n, played = 0, 0, {}
	local listed = {}
	local function nextPlayer()
		n = n + 1
		local e = radar.SAMPLES[(n - 1) % #radar.SAMPLES + 1]
		fillAlert(a, e)
		a.shownAt = clock
		a:SetAlpha(0)
		a:Show()
		-- the list: this one at the top, now
		for i = #listed, 1, -1 do if listed[i].name == e.name then table.remove(listed, i) end end
		table.insert(listed, 1, { name = e.name, class = e.class, level = e.level, score = e.score, mood = e.mood, last = clock, onPlate = true })
		for i = 2, #listed do listed[i].onPlate = false end
		while #listed > 4 do table.remove(listed) end
		if pv.sound and pv.sound ~= "none" and pv.heard then radar.play(pv.sound, true) end
	end
	stage:SetScript("OnUpdate", function(_, dt)
		clock = clock + dt
		if not a.shownAt or clock - a.shownAt >= radar.PREVIEW_CYCLE then nextPlayer() end
		local age = clock - a.shownAt
		local alpha = age < 0.2 and age / 0.2 or (age < radar.PREVIEW_CYCLE - 0.8 and 1 or math.max(0, (radar.PREVIEW_CYCLE - age) / 0.8))
		a:SetAlpha(alpha)
		-- every third: a second player joins it while it's up
		if n % 3 == 0 and age > 1.1 and (a.extra or 0) == 0 then a.extra = 1 a.tag:SetText("+1 more") end
		if pv.showList and #listed > 0 then
			fillRows(l, listed, clock)
			l:Show()
		else
			l:Hide()
		end
	end)
	-- Pick a sound: heard straight away, with the next player (and the ones after)
	function pv.play(key)
		pv.sound, pv.heard = key, true
		a.shownAt = nil
	end
	function pv.setList(on) pv.showList = on and true or false end
	local tick = stage:GetScript("OnUpdate")
	function pv.pause() stage:SetScript("OnUpdate", nil) end
	function pv.resume() if not stage:GetScript("OnUpdate") then stage:SetScript("OnUpdate", tick) end end
	pv.stop = pv.pause
	return pv
end

-- ---------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------
local watch = CreateFrame("Frame")
for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
	"UPDATE_MOUSEOVER_UNIT", "UNIT_TARGET", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING",
	"PLAYER_REGEN_DISABLED" }) do
	pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(_, event, unit)
	if not (ns.core and ns.core.db()) then return end
	if isSecret(unit) then return end
	if event == "NAME_PLATE_UNIT_ADDED" then
		if usable(unit) then pcall(radar.notice, unit) end
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		if usable(unit) then plateGone(unit) end
	elseif event == "PLAYER_TARGET_CHANGED" then
		pcall(radar.notice, "target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		pcall(radar.notice, "mouseover")
	elseif event == "UNIT_TARGET" then
		-- (a groupmate's new target: they can see further than we can)
		if usable(unit) and (unit:match("^party%d+$") or unit:match("^raid%d+$")) then pcall(radar.notice, unit .. "target") end
		-- an enemy player turning on us mid-fight
		if usable(unit) and unit:match("^nameplate%d+$") and plates[unit] and InCombatLockdown and InCombatLockdown()
			and radar.on() and radar.here() then
			lookForEngage(unit)
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		pcall(radar.combatStarted)
	else
		-- a new zone, or resting changed: nameplates start afresh, and the list follows where we are
		if event ~= "PLAYER_UPDATE_RESTING" then wipe(plates) end
		for _, e in pairs(seen) do e.onPlate = false end
		pcall(radar.refreshList)
	end
end)
