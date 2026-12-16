-- Spicy Kill Streaks: Emote buttons. After we kill a player (or win a duel), a card in the Kudos
-- stack offers up to eight emotes of the player's choice (Spit, Laugh, Cry, Roar...): one click and
-- our character does it at the victim. One card at a time: a new kill takes over the open one.
-- Built-in emotes can't be sent by an addon in combat, so a click on the card in combat waits for
-- the fight to end (core().queueEmote, as the automatic kill emote does).
-- A macro run by a key press or a click on a secure button can emote in combat, so there are two
-- ways that don't wait: keys (Bindings.xml: "Emote button 1-8", hidden secure buttons `keys`) and
-- the pinned bar (profile.emotebar.pinned: a card that stays on screen, secure buttons always on
-- it). Their macros ("/spit") are set out of combat; in combat they emote at the current target.
-- Out of combat each button also runs /target <victim> first, so the emote lands on them. Addons
-- can't target from code (TargetUnit is protected), so a secure macro button (`armed`) sits over
-- each card button. Secure buttons can't be changed in combat: they come off when a fight starts
-- (PLAYER_REGEN_DISABLED, the last moment we may) and go back on after it.
-- In the Kudos stack (the default), or in its own window (profile.emotebar.window): the same card,
-- in a holder of its own that the card drags (saved in profile.emotebar.point).
-- Uses the card stack from Kudos.lua and talks to SpicyKillStreaks.lua through ns.core.
local ADDON, ns = ...

local emotebar = {}
ns.emotebar = emotebar

local function core() return ns.core end
local function cfg() return ns.core.db().profile.emotebar end
local function cards() return ns.kudos and ns.kudos.cards end
local function kit() return ns.ui and ns.ui.kit end

emotebar.SLOTS = 8
emotebar.SHOW_FOR = 12 -- seconds the card stays
local open -- the card on screen, or nil

-- The emotes picked (tokens, "none" left out), at most SLOTS
function emotebar.picked()
	local out, names = {}, core().emotes
	for i = 1, emotebar.SLOTS do
		local token = cfg().emotes and cfg().emotes[i]
		if type(token) == "string" and token ~= "none" and names[token] then out[#out + 1] = token end
	end
	return out
end

local function cardButton(row, label, onClick, width)
	if row.classic then return cards().classicButton(row, label, onClick, width) end
	local k = kit()
	if not k then return nil end
	local b = k.makeButton(row, label, onClick, "secondary", width, 22)
	b.text:SetFont(b.text:GetFont(), 11, "")
	return b
end

-- Do it: now, or after the fight. Returns true when it went out now.
function emotebar.perform(token, target)
	if InCombatLockdown and InCombatLockdown() then
		core().queueEmote(token, target)
		return false
	end
	core().performEmote(token, target)
	return true
end

-- The secure /target buttons over the card's buttons
local secure = {}  -- reused, created out of combat only
local function inCombat() return InCombatLockdown and InCombatLockdown() end

-- A name safe to put in a macro line: no new lines, slashes or separators
function emotebar.macroName(name)
	if type(name) ~= "string" then return nil end
	name = name:gsub("[%c;/\\]", ""):gsub("^%s+", ""):gsub("%s+$", "")
	return name ~= "" and name or nil
end

-- An emote's slash command (/spit), from WoW's EMOTE<n>_TOKEN / EMOTE<n>_CMD1 (localised)
local SLASH
function emotebar.slashFor(token)
	if not SLASH then
		SLASH = {}
		for i = 1, 800 do
			local t, cmd = rawget(_G, "EMOTE" .. i .. "_TOKEN"), rawget(_G, "EMOTE" .. i .. "_CMD1")
			if type(t) == "string" and type(cmd) == "string" and SLASH[t] == nil then SLASH[t] = cmd end
		end
	end
	local cmd = SLASH[token]
	if type(cmd) ~= "string" or not cmd:match("^/[^%s;\\]+$") then cmd = "/" .. token:lower() end
	return cmd
end

-- The macro for an emote: /target <victim> first when there is one
function emotebar.macroFor(token, victim)
	local name = victim and emotebar.macroName(victim)
	return (name and ("/target " .. name .. "\n") or "") .. emotebar.slashFor(token)
end

-- True for the press (down or up) the secure handler acted on, by ActionButtonUseKeyDown
local function actedOn(down)
	local onDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
	return (down and true or false) == (onDown and true or false)
end

-- A secure macro button; after the macro ran, onPress(self). Hover goes to self.target (the look).
local function secureButton(name, parent, onPress)
	local b = CreateFrame("Button", name, parent or UIParent, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown") -- (the secure handler acts on one of them, by ActionButtonUseKeyDown)
	b:SetScript("PostClick", function(self, _, down)
		if actedOn(down) then onPress(self) end
	end)
	b:SetScript("OnEnter", function(self)
		local f = self.target and self.target:GetScript("OnEnter")
		if f then f(self.target) end
	end)
	b:SetScript("OnLeave", function(self)
		local f = self.target and self.target:GetScript("OnLeave")
		if f then f(self.target) end
	end)
	return b
end

-- the card button's own click (the emote, from code), after /target ran
local function clickTarget(self)
	local onClick = self.target and self.target:GetScript("OnClick")
	if onClick then onClick(self.target, "LeftButton") end
end

local function disarm()
	if inCombat() then return end
	for _, b in ipairs(secure) do
		b:Hide()
		b:ClearAllPoints()
		b:SetParent(UIParent)
		b.target = nil
	end
end

local function arm(row)
	if inCombat() or not row or row.preview or not row.target then return end
	local name = emotebar.macroName(row.target)
	if not name then return end
	for i, shown in ipairs(row.buttons) do
		local b = secure[i]
		if not b then
			b = secureButton("SpicyKillStreaksEmoteTarget" .. i, UIParent, clickTarget)
			b:SetAttribute("type", "macro")
			secure[i] = b
		end
		b.macro = "/target " .. name
		b:SetAttribute("macrotext", b.macro)
		b.target = shown
		b:SetParent(shown) -- (hidden with the card)
		b:ClearAllPoints()
		b:SetAllPoints(shown)
		b:SetFrameLevel((shown:GetFrameLevel() or 1) + 2)
		b:Show()
	end
end
emotebar.secure = secure

-- Keys: "Emote button 1-8" in WoW's Key Bindings (Bindings.xml) click these hidden buttons
emotebar.KEY_NAME = "SpicyKillStreaksEmoteKey"
BINDING_HEADER_SPICYKILLSTREAKS = "Spicy Kill Streaks"
local keys = {}
emotebar.keys = keys
local function keyBinding(i) return "CLICK " .. emotebar.KEY_NAME .. i .. ":LeftButton" end
for i = 1, emotebar.SLOTS do
	_G["BINDING_NAME_" .. keyBinding(i)] = "Emote button " .. i
	keys[i] = secureButton(emotebar.KEY_NAME .. i, UIParent, function() emotebar.pressed() end)
	keys[i]:Hide()
end

-- The key bound to button i, short ("S-1"), or nil
function emotebar.keyText(i)
	local key = GetBindingKey and GetBindingKey(keyBinding(i))
	if type(key) ~= "string" or key == "" then return nil end
	return (key:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-"):gsub("META%-", "M-"))
end

-- The pinned bar and its secure buttons (always on it)
local bar, barHolder, barKill
local barSecure = {}
emotebar.barSecure = barSecure

-- Point the keys' and bar's macros at a victim (or nil: the current target). Out of combat only.
local macroOwner, dirty
function emotebar.setMacros(victim, owner)
	if inCombat() then return false end
	macroOwner = victim and owner or nil
	local on = cfg().enabled
	local tokens = emotebar.picked()
	local function set(b, token)
		b.macro = (on and token) and emotebar.macroFor(token, victim) or ""
		b:SetAttribute("type", "macro")
		b:SetAttribute("macrotext", b.macro)
	end
	for i = 1, emotebar.SLOTS do set(keys[i], tokens[i]) end
	for i, b in ipairs(barSecure) do set(b, b.target and b:IsShown() and tokens[i] or nil) end
	return true
end
emotebar.macroOwner = function() return macroOwner end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		emotebar.refresh()
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- (the last moment we may change secure buttons): no /target to an old name in the fight
		disarm()
		emotebar.setMacros(nil)
	else
		if dirty then emotebar.refresh() end
		if open and open:IsShown() then
			arm(open)
			emotebar.setMacros(open.target, open)
		end
	end
end)

local function close()
	if open then
		local row = open
		open = nil
		disarm()
		if cards() and row:IsShown() then cards().removeRow(row) end
		if macroOwner == row then emotebar.setMacros(nil) end
	end
end
emotebar.close = close

-- The card's height for n buttons (two to a line)
function emotebar.height(n)
	local c = cards()
	return 38 + math.max(1, math.ceil(n / 2)) * 26 + (c and c.extra() or 0)
end

-- The title and buttons on a card (the stack's, or one drawn elsewhere); onPick(token)
function emotebar.fill(row, tokens, victim, preview, onPick)
	local c = cards()
	row.label:SetText("|cffffffffEmote at|r " .. (victim and ("|cffff7733" .. victim .. "|r") or "them")
		.. (preview and " |cff9a8f86(preview)|r" or ""))
	for _, b in ipairs(row.buttons or {}) do b:Hide() end
	row.buttons = {}
	local rows = math.max(1, math.ceil(#tokens / 2))
	local inner = (row.w or row:GetWidth() or 220) - 2 * c.PAD
	local width = math.floor((inner - 6) / 2)
	local names = core().emotes
	for i, token in ipairs(tokens) do
		local key = emotebar.keyText(i)
		local label = (names[token] or token) .. (key and ("  |cff9a8f86" .. key .. "|r") or "")
		local b = cardButton(row, label, function() onPick(token) end, width)
		if b then
			local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
			b:SetPoint("BOTTOMLEFT", c.PAD + col * (width + 6), c.buttonY(row) + (rows - 1 - line) * 26)
			b.token = token
			row.buttons[#row.buttons + 1] = b
		end
	end
end

-- A card drawn somewhere else (What's new): the same look, not in the stack, nothing emoted.
-- Returns a function to draw it again with other emotes.
function emotebar.drawPreview(parent, look)
	local k = ns.kudos
	if not (k and k.drawCard and cards()) then return nil end
	local current
	return function(tokens)
		if current then current:Hide() end
		if #tokens == 0 then current = nil return nil end
		current = k.drawCard(parent, emotebar.height(#tokens), "kill", 220, look)
		current:SetPoint("CENTER", parent, "CENTER", 0, 0)
		emotebar.fill(current, tokens, "Gorrak", false, function() end)
		return current
	end
end

-- Its own window: a holder the card sits in, moved by dragging the card
emotebar.DEFAULT_POINT = { "BOTTOM", "UIParent", "BOTTOM", 0, 300 }
local holder
function emotebar.placeWindow()
	if not holder then return end
	local p = cfg().point or emotebar.DEFAULT_POINT
	holder:ClearAllPoints()
	holder:SetPoint(p[1], UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
end
function emotebar.window()
	if holder then return holder end
	holder = CreateFrame("Frame", "SpicyKillStreaksEmoteWindow", UIParent)
	holder:SetSize(220, 1)
	holder:SetFrameStrata("MEDIUM")
	holder:SetClampedToScreen(true)
	holder:SetMovable(true)
	emotebar.placeWindow()
	return holder
end
function emotebar.resetWindow()
	cfg().point = nil
	emotebar.placeWindow()
end

-- A card for the kill: in the Kudos stack, or in its own window
local function newCard(height)
	local c = cards()
	if not cfg().window then return c.newRow(height, "kill") end
	local h = emotebar.window()
	local row = ns.kudos.drawCard(h, height, "kill", 220)
	row.ownWindow = true
	row:SetPoint("TOP", h, "TOP", 0, 0)
	row:EnableMouse(true)
	row:RegisterForDrag("LeftButton")
	row:SetScript("OnDragStart", function() h:StartMoving() end)
	row:SetScript("OnDragStop", function()
		h:StopMovingOrSizing()
		local point, _, rel, x, y = h:GetPoint()
		cfg().point = { point, "UIParent", rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
	end)
	row.close:SetScript("OnClick", function() disarm() cards().removeRow(row) end)
	if core().special.quietScreen() then -- (snoozed, as the Kudos stack: made but never shown)
		row:Hide()
		row.snoozed = true
		return row
	end
	row:Show()
	return row
end

-- The pinned bar: the card, always on screen, its own spot (profile.emotebar.barPoint)
emotebar.BAR_POINT = { "BOTTOM", "UIParent", "BOTTOM", 0, 220 }
function emotebar.placeBar()
	if not barHolder or inCombat() then return end
	local p = cfg().barPoint or emotebar.BAR_POINT
	barHolder:ClearAllPoints()
	barHolder:SetPoint(p[1], UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
end

-- Back to "Emotes" (no victim): after SHOW_FOR, or once used
function emotebar.barIdle()
	barKill = nil
	if not bar then return end
	bar.label:SetText("|cffffffffEmotes|r")
	if macroOwner == bar then emotebar.setMacros(nil) end
end

-- (Re)build the bar from the settings: out of combat only (else after the fight)
function emotebar.buildBar()
	if inCombat() then dirty = true return nil end
	local tokens = emotebar.picked()
	for _, b in ipairs(barSecure) do b:Hide() b.target = nil end
	if bar then bar:Hide() bar = nil end
	if not (cfg().enabled and cfg().pinned) or #tokens == 0 or not cards() then
		if barHolder then barHolder:Hide() end
		return nil
	end
	if not barHolder then
		barHolder = CreateFrame("Frame", "SpicyKillStreaksEmoteBar", UIParent)
		barHolder:SetSize(220, 1)
		barHolder:SetFrameStrata("MEDIUM")
		barHolder:SetClampedToScreen(true)
		barHolder:SetMovable(true)
	end
	emotebar.placeBar()
	local row = ns.kudos.drawCard(barHolder, emotebar.height(#tokens), "kill", 220)
	row.pinned = true
	row:SetPoint("TOP", barHolder, "TOP", 0, 0)
	if row.close then row.close:Hide() end -- (turned off in the settings: hiding it in combat isn't allowed)
	if row.bar then row.bar:Hide() end
	row:EnableMouse(true)
	row:RegisterForDrag("LeftButton")
	row:SetScript("OnDragStart", function() if not inCombat() then barHolder:StartMoving() end end)
	row:SetScript("OnDragStop", function()
		barHolder:StopMovingOrSizing()
		local point, _, rel, x, y = barHolder:GetPoint()
		if point then cfg().barPoint = { point, "UIParent", rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) } end
	end)
	emotebar.fill(row, tokens, nil, false, function() emotebar.barIdle() end)
	bar = row
	for i, shown in ipairs(row.buttons) do
		local b = barSecure[i]
		if not b then
			b = secureButton("SpicyKillStreaksEmoteBarButton" .. i, UIParent, clickTarget)
			barSecure[i] = b
		end
		b.target = shown
		b:SetParent(shown)
		b:ClearAllPoints()
		b:SetAllPoints(shown)
		b:SetFrameLevel((shown:GetFrameLevel() or 1) + 2)
		b:Show()
	end
	barHolder:Show()
	row:Show()
	emotebar.barIdle()
	emotebar.setMacros(nil)
	return row
end
function emotebar.bar() return bar end
function emotebar.resetBar()
	cfg().barPoint = nil
	emotebar.placeBar()
end

-- After a setting changed: the bar and the keys' macros (after the fight when in combat)
function emotebar.refresh()
	if not (ns.core and ns.core.db and ns.core.db()) then return end
	if inCombat() then dirty = true return end
	dirty = false
	emotebar.buildBar()
	emotebar.setMacros(open and open:IsShown() and open.target or nil, open)
end

-- A key was pressed (its macro emoted): the card has done its job
function emotebar.pressed()
	if open then close() end
	if barKill then emotebar.barIdle() end
end

-- A kill (SpicyKillStreaks.lua): info = { victim = name, duel = true/nil, preview = true/nil }
function emotebar.offer(info)
	local c = cards()
	if not c or not info then return nil end
	if not info.preview then
		if not cfg().enabled then return nil end
		if core().inPvP() and not cfg().inpvp then return nil end
	end
	local tokens = emotebar.picked()
	if #tokens == 0 then return nil end
	close()
	local victim = info.victim and strmatch(info.victim, "^([^%-]+)") or nil
	-- Pinned: the bar says who, and points at them for a while (when out of combat)
	if cfg().pinned and (bar or emotebar.buildBar()) then
		bar.label:SetText("|cffffffffEmote at|r |cffff7733" .. (victim or "them") .. "|r"
			.. (info.preview and " |cff9a8f86(preview)|r" or ""))
		local id = {}
		barKill = id
		if not info.preview then emotebar.setMacros(info.victim, bar) end
		C_Timer.After(emotebar.SHOW_FOR, function() if barKill == id then emotebar.barIdle() end end)
		return bar
	end
	local row = newCard(emotebar.height(#tokens))
	open = row
	row.emotebar, row.preview = true, info.preview
	row.target = info.victim -- (with the realm, for /target)
	local names = core().emotes
	emotebar.fill(row, tokens, victim, info.preview, function(token)
		if open == row then open = nil end
		disarm()
		c.removeRow(row)
		if info.preview then return end
		if not emotebar.perform(token, victim) then
			core().chat((names[token] or token) .. " after the fight (WoW doesn't let addons emote in combat)."
				.. (emotebar.tipShown and "" or " To emote in combat, bind keys (Options > Keybindings > AddOns: Emote button 1-8)"
				.. " or pin the emote bar (|cffffd100/sks|r > Extras)."))
			emotebar.tipShown = true
		end
	end)
	c.expireAfter(row, emotebar.SHOW_FOR, true)
	arm(row)
	if not info.preview then
		emotebar.setMacros(info.victim, row) -- (the keys: /target them while the card is up)
		row:SetScript("OnHide", function() if macroOwner == row then emotebar.setMacros(nil) end end)
	end
	return row
end
