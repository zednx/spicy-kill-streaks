-- Spicy Kill Streaks: Emote buttons. After we kill a player (or win a duel), a card in the Kudos
-- stack offers up to eight emotes of the player's choice (Spit, Laugh, Cry, Roar...): one click and
-- our character does it at the victim. One card at a time: a new kill takes over the open one.
-- Built-in emotes can't be sent by an addon in combat, so a click in combat waits for the fight
-- to end (core().queueEmote, as the automatic kill emote does).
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
			b = CreateFrame("Button", "SpicyKillStreaksEmoteTarget" .. i, UIParent, "SecureActionButtonTemplate")
			b:RegisterForClicks("AnyUp", "AnyDown") -- (the secure handler acts on one of them, by ActionButtonUseKeyDown)
			b:SetAttribute("type", "macro")
			b:SetScript("PostClick", function(self, _, down)
				-- only on the press the secure handler used (after /target ran)
				local onDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false
				if (down and true or false) ~= (onDown and true or false) then return end
				local onClick = self.target and self.target:GetScript("OnClick")
				if onClick then onClick(self.target, "LeftButton") end
			end)
			b:SetScript("OnEnter", function(self)
				local f = self.target and self.target:GetScript("OnEnter")
				if f then f(self.target) end
			end)
			b:SetScript("OnLeave", function(self)
				local f = self.target and self.target:GetScript("OnLeave")
				if f then f(self.target) end
			end)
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

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		disarm()
	elseif open and open:IsShown() then
		arm(open)
	end
end)

local function close()
	if open then
		local row = open
		open = nil
		disarm()
		if cards() and row:IsShown() then cards().removeRow(row) end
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
		local b = cardButton(row, names[token] or token, function() onPick(token) end, width)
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
			core().chat((names[token] or token) .. " after the fight (WoW doesn't let addons emote in combat).")
		end
	end)
	c.expireAfter(row, emotebar.SHOW_FOR, true)
	arm(row)
	return row
end
