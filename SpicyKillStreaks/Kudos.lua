-- Spicy Kill Streaks: Kudos. When a party or guild member running the addon gets a kill or dies,
-- a small popup offers a reaction: one of ten emoji (laughing, thumbs up, thumbs down, clapping, praying
-- hands, crying, skull, heart, party popper, chilli), the same for kills and deaths. A chilli gets a
-- bigger moment on the receiver's screen: chillies splash out (celebrate("chilli")).
-- The reaction travels as a hidden addon message on the channel the kill came
-- from, addressed to that player's GUID, so only they show it (on their own kudos popup).
-- Optionally it is also posted as a normal chat line, which everyone sees.
--
-- Talks to SpicyKillStreaks.lua through ns.core, and borrows the drawing kit from UI.lua.
--
-- Message: "R", version, target GUID, reaction id, "K"/"D", faction ("H"/"A"/"-"), race token ("Orc",
-- "Scourge" ... or "-"), sex ("2"/"3"/"-"), sender GUID
local ADDON, ns = ...

local kudos = {}
ns.kudos = kudos

local function core() return ns.core end
local function cfg() return ns.core.db().profile.kudos end
local function kit() return ns.ui and ns.ui.kit end
-- The Classic WoW theme (UI.lua's Theme): cards in WoW's own tooltip look instead of Spicy's
local function classicLook() return ns.core.db().profile.theme ~= "spicy" end -- (Classic WoW is the default)
kudos.classicLook = classicLook

local SHOW_FOR = 20        -- seconds a friend's kill or death stays offered
local GOT_FOR = 6          -- seconds a kudos we got stays on screen
local ACCEPT_FOR = 180      -- kudos are accepted this long after our own kill or death (a friend may react after a fight)
local CHAT_COOLDOWN = 15   -- seconds between reaction posts in chat
local MAX_ROWS = 3       -- cards on screen at once (the oldest goes)
local ROW_W = 220        -- the default card width: the ten emoji go in two rows (5 + 5)
local ROW_W_MIN, ROW_W_MAX = 180, 380
local CHIPS_PER_LINE = 5
local PAD = 12          -- inside the card
local TEXT_X = 34       -- the title, right of the icon
local CHIP_H = 24
local CHIP_W = 28
local EMOJI_SIZE = 17
local CHIP_GAP = 4
local ROW_GAP = 5       -- between cards
local SLIDE = 0.18      -- seconds to slide in
local FADE = 0.35       -- seconds to fade out

-- Card colours: the stripe, icon tint and timer bar per kind of card
local TONES = {
	kill = { 0.95, 0.42, 0.18 },
	death = { 0.58, 0.64, 0.78 },
	got = { 1, 0.80, 0.30 },
	sent = { 0.45, 0.85, 0.50 },
	aid = { 1, 0.25, 0.22 },
}
local ICONS = {
	kill = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Chilli",
	death = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
	got = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
	sent = "Interface\\RaidFrame\\ReadyCheck-Ready",
	aid = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7",
}

-- Reactions are emoji, the same nine for kills and deaths. WoW's fonts can't draw emoji, so each is
-- a Twemoji image in Media\Emoji\ (CC-BY 4.0, see LICENSE-GRAPHICS.txt there). chat: the words a
-- public chat post uses instead, since chat can't show images ({skull} is the raid marker).
local EMOJI_PATH = "Interface\\AddOns\\SpicyKillStreaks\\Media\\Emoji\\"
local REACTIONS = {
	laugh = { chat = "LOL!" },          -- face with tears of joy
	chilli = { chat = "Spicy!" },       -- hot pepper (from 2.14: in the grinning face's place)
	smile = { chat = "Nice!" },         -- grinning face (until 2.13: still shown when one arrives)
	thumbsup = { chat = "Thumbs up!" },
	thumbsdown = { chat = "Thumbs down!" },
	pray = { chat = "Respect!" },       -- folded hands
	crossbones = { chat = "RIP" },      -- skull and crossbones (1.3 - 1.9: still shown when one arrives)
	cry = { chat = "Noooo!" },          -- loudly crying face
	clap = { chat = "Well played!" },   -- clapping hands
	skull = { chat = "{skull}" },
	heart = { chat = "<3" },
	party = { chat = "GG!" },           -- party popper
}
-- (two rows of five: the chilli last, bottom right)
local ORDER = { "laugh", "thumbsup", "thumbsdown", "clap", "pray", "cry", "skull", "heart", "party", "chilli" }
-- Text reactions from 1.1.x and 1.2.x, still shown when an older version sends one
local LEGACY = { zug = "Zug zug!", hell = "Hell yeah!", thumbs = "Thumbs up!", rip = "RIP", f = "F" }
local FACTION_TEXT = { H = "For the Horde!", A = "For the Alliance!" }
kudos.REACTIONS, kudos.ORDER = REACTIONS, ORDER

-- An emoji as an inline texture; size 0 = the height of the text around it
local function emoji(id, size)
	return "|T" .. EMOJI_PATH .. id .. ":" .. (size or 0) .. "|t"
end
kudos.emoji = emoji

-- Sounds, all the game's own files (by file ID):
-- each kudos for a kill plays the sender's /cheer, for their race and sex (one of two at random)
local CHEERS = {
	Human = { [2] = { 540694, 540707 }, [3] = { 540628, 540610 } },
	Orc = { [2] = { 541435, 541404 }, [3] = { 541328, 541320 } },
	Dwarf = { [2] = { 540024, 540070 }, [3] = { 540014, 539977 } },
	NightElf = { [2] = { 541138, 541126 }, [3] = { 541043, 541055 } },
	Scourge = { [2] = { 542783, 542781 }, [3] = { 542697, 542691 } },
	Tauren = { [2] = { 543078, 543025 }, [3] = { 542976, 542985 } },
	Gnome = { [2] = { 540493, 540463 }, [3] = { 540434, 540445 } },
	Troll = { [2] = { 543331, 543330 }, [3] = { 543253, 543277 } },
	BloodElf = { [2] = { 539228, 539422 }, [3] = { 539322, 539232 } },
	Draenei = { [2] = { 539735, 539639 }, [3] = { 539598, 539601 } },
	Goblin = { [2] = { 541890, 542010 }, [3] = { 541792, 541848 } },
	Worgen = { [2] = { 542207, 542194 }, [3] = { 542062, 542081 } },
	Pandaren = { [2] = { 630064, 630066 }, [3] = { 636413, 636415 } },
}
-- 😂 plays the sender's /laugh instead (for a kill or a death)
local LAUGHS = {
	Human = { [2] = { 540739 }, [3] = { 540540 } },
	Orc = { [2] = { 541230 }, [3] = { 541153 } },
	Dwarf = { [2] = { 539883 }, [3] = { 539798 } },
	NightElf = { [2] = { 540945 }, [3] = { 540877 } },
	Scourge = { [2] = { 542595 }, [3] = { 542518 } },
	Tauren = { [2] = { 542898 }, [3] = { 542806 } },
	Gnome = { [2] = { 540267 }, [3] = { 540268 } },
	Troll = { [2] = { 543094 }, [3] = { 543091 } },
	BloodElf = { [2] = { 539287 }, [3] = { 539267 } },
	Draenei = { [2] = { 539604 }, [3] = { 539719 } },
	Goblin = { [2] = { 541902, 541940, 541894, 541985 }, [3] = { 541840 } },
	Worgen = { [2] = { 542246 }, [3] = { 542077 } },
	Pandaren = { [2] = { 641324, 641326, 641328 }, [3] = { 644720, 644722, 644724 } },
}
kudos.LAUGHS = LAUGHS
-- 🌶️ plays the sender's /charge, 😭 their /cry (for a kill or a death)
local CHARGES = {
	Human = { [2] = { 540696, 540717 }, [3] = { 540623, 540618 } },
	Orc = { [2] = { 541389, 541391, 541400 }, [3] = { 541367, 541342, 541354 } },
	Dwarf = { [2] = { 540085, 540088 }, [3] = { 540007, 539986 } },
	NightElf = { [2] = { 541081, 541092 }, [3] = { 541023, 541026, 541025 } },
	Scourge = { [2] = { 542762, 542738 }, [3] = { 542712, 542725 } },
	Tauren = { [2] = { 543040, 543071, 543057 }, [3] = { 543008, 543002 } },
	Gnome = { [2] = { 540491, 540509, 540515 }, [3] = { 540425, 540452 } },
	Troll = { [2] = { 543284, 543293 }, [3] = { 543254, 543266 } },
	BloodElf = { [2] = { 539209, 539359, 539210, 539363, 539373 }, [3] = { 539328, 539415, 539270, 539261 } },
	Draenei = { [2] = { 539671, 539736, 539575, 539642 }, [3] = { 539551, 539475, 539511 } },
	Goblin = { [2] = { 541947, 541896, 541930, 541934, 541938 }, [3] = { 541779, 541793, 541851, 541850, 541753 } },
	Worgen = { [2] = { 542249, 542162, 542180, 542257, 542167 }, [3] = { 542094, 542072, 542127, 542086 } },
	Pandaren = { [2] = { 630054, 630056, 630058, 630060, 630062 }, [3] = { 636403, 636405, 636407, 636409, 636411 } },
}
local CRIES = {
	Human = { [2] = { 540736 }, [3] = { 540533 } },
	Orc = { [2] = { 541240 }, [3] = { 541149 } },
	Dwarf = { [2] = { 539875 }, [3] = { 539792 } },
	NightElf = { [2] = { 540957 }, [3] = { 540873 } },
	Scourge = { [2] = { 542601 }, [3] = { 542519 } },
	Tauren = { [2] = { 542887 }, [3] = { 542815 } },
	Gnome = { [2] = { 540264 }, [3] = { 540273 } },
	Troll = { [2] = { 543090 }, [3] = { 543084 } },
	BloodElf = { [2] = { 539355 }, [3] = { 539295 } },
	Draenei = { [2] = { 539609 }, [3] = { 539674 } },
	Goblin = { [2] = { 541915, 541954, 542003 }, [3] = { 541817, 541796 } },
	Worgen = { [2] = { 542258 }, [3] = { 542078 } },
	Pandaren = { [2] = { 630074, 630076, 630078 }, [3] = { 636423, 636425, 636427 } },
}
-- 👏 plays /clap's clapping (the same for every race)
local CLAPS = { 539147, 539151, 539152, 539148, 539146, 539142, 539156 }
-- The reactions that play their own emote's sound in place of the cheer, by reaction id
local EMOTE_VOICES = { laugh = LAUGHS, chilli = CHARGES, cry = CRIES }
kudos.CHARGES, kudos.CRIES, kudos.CLAPS, kudos.EMOTE_VOICES = CHARGES, CRIES, CLAPS, EMOTE_VOICES
-- the 3rd and 5th kudos for the same kill add a loot toast; kudos for a death play Shadow Word: Pain
local STACK_SOUNDS = { [3] = 1489461, [5] = 2174248 } -- legendary item toast, Azerite loot toast
local DEATH_SOUND = 568353                             -- shadowwordpain_chest
kudos.CHEERS, kudos.STACK_SOUNDS, kudos.DEATH_SOUND = CHEERS, STACK_SOUNDS, DEATH_SOUND

-- Our own race (the game's English token, "Orc", "Scourge" ...) and sex (2 male, 3 female)
local function myRaceAndSex()
	local race, sex
	if type(UnitRace) == "function" then
		local ok, _, token = pcall(UnitRace, "player")
		if ok and type(token) == "string" and CHEERS[token] then race = token end
	end
	if type(UnitSex) == "function" then
		local ok, value = pcall(UnitSex, "player")
		if ok and (value == 2 or value == 3) then sex = value end
	end
	return race, sex
end

-- A cheer for this race and sex, or nil (an unknown race, or one sent by a broken client).
-- laugh: true for their /laugh, or a reaction id from EMOTE_VOICES for that emote's line
local function cheerFor(race, sex, laugh)
	local set = (laugh == true and LAUGHS) or (laugh and EMOTE_VOICES[laugh]) or CHEERS
	local voices = set[race]
	local list = voices and voices[sex]
	return list and list[math.random(#list)]
end
kudos.cheerFor = cheerFor

local MULTI_NAMES = { "Double Kill", "Triple Kill", "Multi Kill", "Mega Kill", "Ultra Kill", "Monster Kill",
	"Ludicrous Kill", "Holy Shit" }

-- Our own faction as "H", "A" or nil (neutral or unknown)
local function myFaction()
	if type(UnitFactionGroup) ~= "function" then return nil end
	local ok, faction = pcall(UnitFactionGroup, "player")
	if not ok then return nil end
	if faction == "Horde" then return "H" elseif faction == "Alliance" then return "A" end
	return nil
end

-- How a reaction shows on screen: its emoji, or an older version's words (faction: the sender's
-- "H"/"A", for its "For the ..."). nil for anything unknown.
local function reactionText(id, faction)
	if REACTIONS[id] then return emoji(id) end
	if id == "faction" then return FACTION_TEXT[faction] end
	return LEGACY[id]
end
kudos.reactionText = reactionText

-- A GUID from another player's message: only a plain "Player-..." string is used
local function cleanGUID(guid)
	if type(guid) ~= "string" or #guid > 40 then return nil end
	if not guid:match("^Player%-[%w%-]+$") then return nil end
	return guid
end

-- What the friend did, in a few words: "Killing Spree", "Double Kill", "killed by Bob"
local function deedText(info)
	if info.kind == "D" then
		if info.pancake then return "pancaked" end
		if info.duel then return "lost a duel to " .. info.other end
		if info.ganked then return "got ganked by " .. info.other end
		return "killed by " .. info.other
	end
	if info.kind == "U" then return "won a duel" end
	if (info.multi or 0) > 0 then return MULTI_NAMES[info.multi] or "a multikill" end
	local names = core().rankNames
	if (info.rank or 0) > 0 and names[info.rank] then return names[info.rank] end
	if (info.streak or 0) > 1 then return info.streak .. " in a row" end
	return "a kill"
end
kudos.deedText = deedText

-- ---------------------------------------------------------------------------------------------
-- The popup: a movable stack of small cards. A friend's card has reaction chips and a timer bar;
-- a kudos we got is one line with a "+n" badge. Cards slide in and fade out.
-- ---------------------------------------------------------------------------------------------
local holder, rows, mover = nil, {}, nil
kudos.rows = rows -- (for the smoke test)

-- The stack grows down from its anchor line (the default), or up from it (cfg().growup): then the
-- newest card sits at the anchor and pushes the older ones up
local function growsUp() return cfg().growup and true or false end

-- The card width the player chose (the Kudos settings page)
local function rowW()
	return math.min(math.max(tonumber(cfg().width) or ROW_W, ROW_W_MIN), ROW_W_MAX)
end

local function place()
	if not holder then return end
	holder:ClearAllPoints()
	-- From the left edge of the screen (lx: to the stack's middle) and its vertical middle (ly), in
	-- screen units; the offsets are in the holder's own (scaled) units
	local scale = tonumber(cfg().scale) or 0.85
	holder:SetScale(scale)
	local lx, ly = tonumber(cfg().lx), tonumber(cfg().ly)
	if lx and ly then
		holder:SetPoint(growsUp() and "BOTTOM" or "TOP", UIParent, "LEFT", lx / scale, ly / scale)
	elseif ChatFrame1 and ChatFrame1.GetTop and ChatFrame1:GetTop() then
		-- not moved yet: small, on the left, just above the chat window (its tabs sit right above it)
		holder:SetPoint(growsUp() and "BOTTOMLEFT" or "TOPLEFT", ChatFrame1, "TOPLEFT", -4 / scale, (growsUp() and 36 or 36 + 160) / scale)
	else
		holder:SetPoint(growsUp() and "BOTTOMLEFT" or "TOPLEFT", UIParent, "BOTTOMLEFT", 32 / scale, (growsUp() and 260 or 420) / scale)
	end
	if kudos.grip then
		-- the move handle sits at the anchor line, on the side away from the cards
		kudos.grip:ClearAllPoints()
		if growsUp() then
			kudos.grip:SetPoint("TOP", holder, "BOTTOM", 0, -2)
		else
			kudos.grip:SetPoint("BOTTOM", holder, "TOP", 0, 2)
		end
	end
	if mover then
		mover:ClearAllPoints()
		-- the drag bar sits on the far side of the anchor line from the cards
		if growsUp() then
			mover:SetPoint("TOP", holder, "BOTTOM", 0, -4)
		else
			mover:SetPoint("BOTTOM", holder, "TOP", 0, 4)
		end
	end
end
kudos.place = place

local function layout()
	local y, up = 0, growsUp()
	for i = up and #rows or 1, up and 1 or #rows, up and -1 or 1 do
		local row = rows[i]
		row:ClearAllPoints()
		if up then
			row:SetPoint("BOTTOM", holder, "BOTTOM", row.dx or 0, y)
		else
			row:SetPoint("TOP", holder, "TOP", row.dx or 0, -y)
		end
		y = y + row.height + ROW_GAP
	end
	holder:SetHeight(math.max(y, 1))
end
kudos.layout = layout

local function removeRow(row)
	for i, r in ipairs(rows) do
		if r == row then
			table.remove(rows, i)
			break
		end
	end
	row:Hide()
	row:SetScript("OnUpdate", nil)
	layout()
end

local function ensureHolder()
	if holder then return holder end
	holder = CreateFrame("Frame", "SpicyKillStreaksKudos", UIParent)
	holder:SetSize(rowW(), 1)
	holder:SetFrameStrata("MEDIUM")
	holder:SetClampedToScreen(true)
	holder:SetMovable(true)
	place()
	kudos.makeGrip()
	return holder
end

local function fontString(parent, size, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "")
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 0.8)
	fs:SetTextColor(r or 1, g or 1, b or 1)
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false) -- one line: a long name is cut off rather than run into the chips
	return fs
end

-- Restyle a card for a kind ("kill", "death", "got", "sent"): stripe, icon and timer colours
local function setTone(row, tone)
	local c = TONES[tone] or TONES.kill
	if row.classic then
		-- (WoW's status bar: gold, red for help)
		if tone == "aid" then row.bar:SetVertexColor(0.85, 0.12, 0.06) else row.bar:SetVertexColor(1, 0.75, 0) end
		row.tone = tone
		return
	end
	local k = kit()
	if k and k.fade then
		-- (Ember glass: the stripe and timer in the tone's colour, burning brighter at one end, the
		-- card washed in it from the left and lit by a glow behind the stripe)
		k.fade(row.stripe, "VERTICAL", { c[1] * 0.55, c[2] * 0.55, c[3] * 0.55, 1 }, { c[1], c[2], c[3], 1 })
		k.fade(row.bar, "HORIZONTAL", { c[1], c[2], c[3], 0.95 }, { 1, 0.85, 0.7, 0.95 })
		if row.wash then k.fade(row.wash, "HORIZONTAL", { c[1], c[2], c[3], 0.16 }, { c[1], c[2], c[3], 0 }) end
		if row.aura then row.aura:SetVertexColor(c[1], c[2], c[3], 0.55) end
		if not row.styled then row:SetBackdropBorderColor(c[1] * 0.35 + 0.08, c[2] * 0.35 + 0.07, c[3] * 0.35 + 0.07, 1) end
	else
		row.stripe:SetColorTexture(c[1], c[2], c[3], 1)
		row.bar:SetColorTexture(c[1], c[2], c[3], 0.75)
	end
	row.icon:SetTexture(ICONS[tone] or ICONS.kill)
	row.tone = tone
end

-- A card's look: background, stripe, icon, label, "+n" badge, timer bar and close cross.
-- (Also drawn in the settings' live preview, through kudos.drawCard.)
local function buildCard(parent, w, height, tone, classic)
	if classic then return kudos.buildClassicCard(parent, w, height, tone) end
	local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	row.w = w
	row:SetSize(row.w, height)
	row:EnableMouse(true)
	row.height = height
	row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	row:SetBackdropColor(0.06, 0.05, 0.045, 0.90)
	row:SetBackdropBorderColor(0.24, 0.20, 0.17, 1)
	local k = kit()
	if k and k.worldCard and k.worldCard(row) then
		-- (another Modern style: its own card, the stripe in the tone's colour)
		row.aura = k.glow(row, { 1, 1, 1 }, 0.55, "BACKGROUND", 3)
		row.aura:SetPoint("CENTER", row, "LEFT", 2, 0)
		row.aura:SetSize(46, math.max(40, height * 1.4))
	elseif k and k.depth then
		-- Ember glass: lifted, washed in the tone from the left, a glow behind the stripe
		row:SetBackdropColor(0.045, 0.038, 0.038, 0.93)
		k.depth(row)
		row.wash = row:CreateTexture(nil, "BORDER")
		row.wash:SetPoint("TOPLEFT", 1, -1)
		row.wash:SetPoint("BOTTOMLEFT", 1, 1)
		row.wash:SetWidth(math.floor(w * 0.6))
		row.aura = k.glow(row, { 1, 1, 1 }, 0.55, "BACKGROUND", 3)
		row.aura:SetPoint("CENTER", row, "LEFT", 2, 0)
		row.aura:SetSize(46, math.max(40, height * 1.4))
	else
		-- a soft lighter band at the top, for a little depth
		local sheen = row:CreateTexture(nil, "BACKGROUND", nil, 1)
		sheen:SetPoint("TOPLEFT", 1, -1)
		sheen:SetPoint("TOPRIGHT", -1, -1)
		sheen:SetHeight(16)
		sheen:SetColorTexture(1, 1, 1, 0.03)
	end
	row.stripe = row:CreateTexture(nil, "ARTWORK")
	row.stripe:SetPoint("TOPLEFT", 1, -1)
	row.stripe:SetPoint("BOTTOMLEFT", 1, 1)
	row.stripe:SetWidth(3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.icon:SetPoint("TOPLEFT", PAD, -8)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetPoint("BOTTOMLEFT", 4, 1)
	row.bar:SetHeight(2)
	row.bar:Hide()
	row.label = fontString(row, 12)
	row.label:SetPoint("TOPLEFT", TEXT_X, -9)
	row.label:SetPoint("RIGHT", -26, 0) -- (further in when the "+n" badge shows)
	-- "+n" badge on the right (kudos we got)
	row.badge = CreateFrame("Frame", nil, row, "BackdropTemplate")
	row.badge:SetSize(30, 18)
	row.badge:SetPoint("TOPRIGHT", -26, -7)
	row.badge:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
	row.badge:SetBackdropColor(1, 0.80, 0.30, 0.95)
	if k and k.fade then
		-- (a gold coin of a badge: bright at the top, deeper below, and glowing)
		local shine = row.badge:CreateTexture(nil, "BACKGROUND", nil, 1)
		shine:SetAllPoints()
		k.fade(shine, "VERTICAL", { 0.95, 0.55, 0.12, 1 }, { 1, 0.90, 0.48, 1 })
		local halo = k.glow(row.badge, { 1, 0.75, 0.25 }, 0.5)
		halo:SetPoint("TOPLEFT", -12, 10)
		halo:SetPoint("BOTTOMRIGHT", 12, -10)
	end
	row.badge.text = fontString(row.badge, 11, 0.12, 0.08, 0.04)
	row.badge.text:SetPoint("CENTER", 0, 0)
	row.badge.text:SetJustifyH("CENTER")
	row.badge:Hide()
	-- a small close cross
	local close = CreateFrame("Button", nil, row)
	close:SetSize(18, 18)
	close:SetPoint("TOPRIGHT", -5, -6)
	close.text = fontString(close, 12, 0.55, 0.5, 0.46)
	close.text:SetPoint("CENTER", 0, 0)
	close.text:SetText("x")
	close:SetScript("OnEnter", function() close.text:SetTextColor(1, 1, 1) end)
	close:SetScript("OnLeave", function() close.text:SetTextColor(0.55, 0.5, 0.46) end)
	row.close = close
	setTone(row, tone)
	return row
end

local function newRow(height, tone)
	ensureHolder()
	local row = buildCard(holder, rowW(), height, tone, classicLook())
	-- Snoozed: the card is made (callers fill it in) but never shown or stacked
	if core().special.quietScreen() then
		row:Hide()
		row.snoozed = true
		return row
	end
	row.close:SetScript("OnClick", function() removeRow(row) end)
	-- Keep at most MAX_ROWS: the oldest goes
	if #rows >= MAX_ROWS then removeRow(rows[1]) end
	rows[#rows + 1] = row
	row.age, row.dx = 0, 24
	row:SetAlpha(0)
	row:Show()
	layout()
	return row
end

-- The "+n" badge: shown from 2
local function setBadge(row, count)
	if row.classic then
		-- (a green "x3" after the text, as WoW counts things)
		row.badge:Hide()
		row.label:SetText((row.gotText or "") .. ((count and count > 1) and ("  |cff1eff00x" .. count .. "|r") or ""))
		return
	end
	if count and count > 1 then
		row.badge.text:SetText("+" .. count)
		row.badge:SetWidth(math.max(26, (row.badge.text:GetStringWidth() or 14) + 12))
		row.badge:Show()
		row.label:SetPoint("RIGHT", -26 - row.badge:GetWidth() - 4, 0)
	else
		row.badge:Hide()
		row.label:SetPoint("RIGHT", -26, 0)
	end
end

-- Slide in, then after `seconds` fade out and go; with a timer bar along the bottom when bar is set
local function expireAfter(row, seconds, bar)
	if row.snoozed then return end
	row.left, row.total = seconds, seconds
	row.bar:SetShown(bar and true or false)
	row:SetScript("OnUpdate", function(self, elapsed)
		elapsed = elapsed or 0
		self.age = (self.age or 0) + elapsed
		self.left = self.left - elapsed
		-- slide in from the right while fading in
		local t = math.min(self.age / SLIDE, 1)
		local dx = 24 * (1 - t) * (1 - t)
		if math.abs(dx - (self.dx or 0)) > 0.1 or (dx == 0 and self.dx ~= 0) then
			self.dx = dx
			layout()
		end
		local alpha = t
		if self.left < FADE then alpha = math.max(self.left / FADE, 0) end
		self:SetAlpha(alpha)
		if self.bar:IsShown() then
			self.bar:SetWidth(math.max(1, (self.barMax or ((self.w or ROW_W) - 6)) * math.max(self.left, 0) / self.total))
		end
		if self.left <= 0 then removeRow(self) end
	end)
end

-- A reaction chip: a small dark square with the emoji, a warm border and a little pop on hover
local function makeChip(row, id, onClick)
	if row.classic then return kudos.makeClassicChip(row, id, onClick) end
	local b = CreateFrame("Button", nil, row, "BackdropTemplate")
	b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	b:SetBackdropColor(0.15, 0.12, 0.10, 1)
	b:SetBackdropBorderColor(0.32, 0.26, 0.22, 1)
	local k = kit()
	if k and k.depth then k.depth(b) end
	b:SetSize(CHIP_W, CHIP_H)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexture(EMOJI_PATH .. id)
	b.icon:SetSize(EMOJI_SIZE, EMOJI_SIZE)
	b.icon:SetPoint("CENTER", 0, 0)
	b:SetScript("OnEnter", function()
		local c = TONES[row.tone] or TONES.kill
		b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
		b:SetBackdropColor(0.22, 0.17, 0.13, 1)
		b.icon:SetSize(EMOJI_SIZE + 4, EMOJI_SIZE + 4)
	end)
	b:SetScript("OnLeave", function()
		b:SetBackdropBorderColor(0.32, 0.26, 0.22, 1)
		b:SetBackdropColor(0.15, 0.12, 0.10, 1)
		b.icon:SetSize(EMOJI_SIZE, EMOJI_SIZE)
	end)
	b:SetScript("OnClick", onClick)
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Giving kudos
-- ---------------------------------------------------------------------------------------------
local lastChatPost = -CHAT_COOLDOWN

-- The chat channel a friend's message came through, for a public post: party/raid/battleground
-- as it is now, or the guild
local function chatChannelFor(info)
	if info.channel == "WHISPER" then return nil end -- a friend's kill: no public post
	if info.channel == "GUILD" then return core().inGuild() and "GUILD" or nil end
	return core().groupChannel()
end

local function send(row, info, id)
	if row.sent then return end
	row.sent = true
	local faction = myFaction()
	local words = REACTIONS[id] and REACTIONS[id].chat or "?"
	if not info.preview then core().special.feat("kudosGiven", { kind = info.kind }) end
	if not info.preview then
		local sync = core().db().profile.sync
		local channel
		if info.channel == "GUILD" then
			if sync.shareguild and core().inGuild() then channel = "GUILD" end
		elseif sync.shareparty then
			channel = core().groupChannel()
		end
		local race, sex = myRaceAndSex()
		local message = table.concat({ "R", core().VERSION, info.guid, id, info.kind == "D" and "D" or "K",
			faction or "-", race or "-", sex and tostring(sex) or "-", core().playerGUID() or "" }, "\t")
		if info.channel == "WHISPER" then
			-- a friend's kill: straight back to them (Friends.lua)
			if ns.friends then ns.friends.reply(info.sender, message) end
		elseif channel then
			core().sendAddonMessage(message, channel)
		end
		-- A public line too, when switched on. This runs in the click itself: WoW Forever only lets
		-- an addon post to chat from a click or key press.
		if cfg().chat and GetTime() - lastChatPost >= CHAT_COOLDOWN then
			local chatChannel = chatChannelFor(info)
			if chatChannel then
				lastChatPost = GetTime()
				pcall(SendChatMessage, words .. " (to " .. info.who .. " for " .. deedText(info) .. ")", chatChannel)
			end
		end
	end
	for _, b in ipairs(row.buttons or {}) do b:Hide() end
	if row.sub then row.sub:Hide() end
	setTone(row, "sent")
	row.label:SetText("|cff9a8f86Sent|r " .. emoji(id) .. " |cff9a8f86to|r " .. info.who
		.. (info.preview and " |cff9a8f86(preview)|r" or ""))
	row.height = 32
	row:SetHeight(32)
	layout()
	expireAfter(row, 2.5, false)
end
kudos.send = send

-- The ten emoji chips on an offer card: they flow left to right and wrap onto another line if
-- the card is full. Sets the card's height.
function kudos.addChips(row, onPick)
	if row.classic then return kudos.addClassicChips(row, onPick) end
	row.buttons = {}
	local x, line = PAD, 0
	for i, id in ipairs(ORDER) do
		local b = makeChip(row, id, function() onPick(id) end)
		if i > 1 and ((i - 1) % CHIPS_PER_LINE == 0 or x + CHIP_W > row.w - PAD) then
			x, line = PAD, line + 1
		end
		b:SetPoint("TOPLEFT", x, -31 - line * (CHIP_H + CHIP_GAP))
		x = x + CHIP_W + CHIP_GAP
		row.buttons[#row.buttons + 1] = b
	end
	row.height = 31 + (line + 1) * (CHIP_H + CHIP_GAP) + 5
	row:SetHeight(row.height)
end

-- A card drawn somewhere else (the settings' live preview): the same look, not in the stack
function kudos.drawCard(parent, height, tone, w, style)
	local classic
	if style then classic = style == "classic" else classic = classicLook() end
	local row = buildCard(parent, w or ROW_W, height, tone, classic)
	row.height = height
	row.setBadge = setBadge
	return row
end
kudos.TONES = TONES

local function offer(info)
	local row = newRow(62, info.kind == "D" and "death" or "kill")
	row.info = info
	kudos.setOfferText(row, info.who, deedText(info), info.kind == "D", info.class)
	kudos.addChips(row, function(id) send(row, info, id) end)
	layout()
	expireAfter(row, SHOW_FOR, true)
	return row
end
kudos.offer = offer

-- A friend killed or died (from SpicyKillStreaks.lua's feed, already checked and de-duplicated)
function kudos.allyEvent(info)
	-- A friend's kill of whoever killed us lately: "AVENGED" (Aid.lua), whatever the Kudos setting
	if ns.aid then pcall(ns.aid.allyKill, info) end
	if not cfg().give then return end
	info.guid = cleanGUID(info.guid)
	if not info.guid or not info.who then return end -- older versions without a GUID: nowhere to send it
	-- Reactions go back the way the kill came, so only offer them where we share
	local sync = core().db().profile.sync
	if info.channel == "GUILD" then
		if not sync.shareguild then return end
	elseif info.channel == "WHISPER" then
		if not sync.sharefriends then return end
	elseif not sync.shareparty then
		return
	end
	info.who = info.who:gsub("%-.*$", "") -- no realm: "Bob", not "Bob-Realm"
	if info.kind == "T" then info.who = info.who .. " (test)" end
	offer(info)
end

-- ---------------------------------------------------------------------------------------------
-- Getting kudos
-- ---------------------------------------------------------------------------------------------
-- Our latest shared kill and death: { at = GetTime(), from = { [sender] = true }, count, what }
local own = {}
kudos.own = own

function kudos.ownEvent(kind, what)
	own[kind] = { at = GetTime(), from = {}, count = 0, what = what }
end

local function ownDeedText(kind, what)
	if kind == "D" then return "death" end
	if type(what) == "string" then
		local m = tonumber(what:match("^m(%d+)$"))
		if m and MULTI_NAMES[m] then return MULTI_NAMES[m] end
		local r = tonumber(what:match("^r(%d+)$"))
		if r and core().rankNames[r] then return core().rankNames[r] end
	end
	return "kill"
end

function kudos.receive(sender, channel, fields)
	if not cfg().receive then return end
	if ns.friends and ns.friends.isMuted(sender) then return end -- muted: nothing from them (Friends.lua)
	if #fields < 7 then return end
	local me = core().playerGUID()
	if not me or fields[3] ~= me then return end -- for someone else
	local id, kind, faction = fields[4], fields[5], fields[6]
	if kind ~= "K" and kind ~= "D" then return end
	if faction ~= "H" and faction ~= "A" then faction = nil end
	local words = reactionText(id, faction)
	if not words then return end
	-- Only for something we just did, and once per player for it
	local event = own[kind]
	if not event or GetTime() - event.at > ACCEPT_FOR then return end
	local key = core().safeText(sender)
	if not key or event.from[key] then return end
	event.from[key] = true
	event.count = event.count + 1
	cfg().got = (tonumber(cfg().got) or 0) + 1
	local who = (core().safeText(core().shortName(sender)) or "Someone"):gsub("%-.*$", "")
	-- The sender's race and sex pick their cheer (only names in CHEERS are used)
	local race, sex = fields[7], tonumber(fields[8])
	if #fields < 9 or not CHEERS[race] then race, sex = nil, nil end
	kudos.showGot(who, words, ownDeedText(kind, event.what), event.count,
		{ kind = kind, race = race, sex = sex, laugh = id == "laugh", chilli = id == "chilli", emote = id,
			class = core().special.classOf(fields[#fields]) })
end

-- The sounds for a kudos we got: their cheer (kill) or Shadow Word: Pain (death), plus a loot toast
-- on the 3rd and 5th kudos for the same kill (or a stinger set's level for each: cfg().stinger). forced: a preview, which plays even when muted.
local function playKudosSound(sound, count, forced)
	if not sound or not cfg().sound then return end
	local special = core().special
	local play = forced and special.playForced or core().playSound
	-- Played once, at the game's own volume: kudos are a quiet moment, unlike the announcer
	special.soundOnce = true
	pcall(function()
		-- 😂 🌶️ 😭: their /laugh, /charge or /cry, and 👏 a clap, for a kill or a death
		local emote = sound.emote or (sound.laugh and "laugh")
		local laugh = (emote == "clap" and CLAPS[math.random(#CLAPS)])
			or (EMOTE_VOICES[emote] and cheerFor(sound.race, sound.sex, emote))
		if sound.kind == "D" then
			play(laugh or DEATH_SOUND)
			return
		end
		local cheer = laugh or cheerFor(sound.race, sound.sex)
		if cheer then play(cheer) end
		-- as they stack: loot toasts at 3 and 5, or a stinger set a level up with each (Stingers.lua)
		local stinger = cfg().stinger or "toasts"
		if stinger == "toasts" then
			if STACK_SOUNDS[count] then play(STACK_SOUNDS[count]) end
		elseif ns.stingers then
			ns.stingers.play(stinger, count or 1, forced)
		end
	end)
	special.soundOnce = false
end
kudos.playKudosSound = playKudosSound

-- One kudos we got: "Bob <emoji> your Rampage +3". sound: { kind, race, sex, laugh, chilli, emote (the
-- reaction id) } or nil
function kudos.showGot(who, words, deed, count, sound, forced)
	playKudosSound(sound, count, forced)
	-- (a real one: previews have no sound info, or are forced)
	if sound and not forced then core().special.feat("kudosGot", { count = count, deed = deed }) end
	local row = newRow(32, "got")
	kudos.setGotText(row, who, words, deed, sound and sound.class)
	setBadge(row, count)
	expireAfter(row, GOT_FOR, false)
	-- and a line in the combat text: calm for the first, a bit bigger and warmer with each one
	-- after it for the same kill, with a small sparkle burst from the second
	if core().db().profile.doscreen then
		core().showText(who .. ": " .. words .. (count > 1 and ("  +" .. count) or ""), "kudos", count)
		-- a chilli: chillies splash out, even for the first kudos
		core().celebrate(sound and sound.chilli and "chilli" or "kudos", count)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Moving it, and a preview
-- ---------------------------------------------------------------------------------------------
function kudos.unlock(on)
	ensureHolder()
	if not mover then
		mover = CreateFrame("Frame", nil, holder, "BackdropTemplate")
		mover:SetSize(rowW(), 24)
		mover:SetFrameLevel((holder:GetFrameLevel() or 1) + 20)
		local k = kit()
		if k then k.paint(mover, k.COLORS.accent, 0.35, k.COLORS.accent) end
		local label = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("CENTER")
		label:SetText("Kudos popup: drag here")
		mover:EnableMouse(true)
		mover:RegisterForDrag("LeftButton")
		mover:SetScript("OnDragStart", kudos.startDrag)
		mover:SetScript("OnDragStop", kudos.stopDrag)
		place()
	end
	mover:SetShown(on and true or false)
end

-- Dragging, from the drag bar or any card: the whole stack moves, and its spot is saved
function kudos.startDrag()
	if holder then
		holder.isMoving = true
		holder:StartMoving()
	end
end

function kudos.stopDrag()
	if not holder then return end
	holder:StopMovingOrSizing()
	holder.isMoving = false
	local x = holder:GetCenter()
	local edge = growsUp() and holder:GetBottom() or holder:GetTop()
	local left, uy = UIParent:GetLeft() or 0, select(2, UIParent:GetCenter())
	local scale = holder:GetScale() or 1
	if x and edge and uy then
		cfg().lx, cfg().ly = math.floor(x * scale - left + 0.5), math.floor(edge * scale - uy + 0.5)
	end
	place()
end

-- The move handle: a slim bar at the spot where cards appear, on the side away from the cards (so it
-- never covers one). Mostly see-through and only while the mouse is over it; there whether or not
-- cards are showing.
function kudos.makeGrip()
	if kudos.grip or not holder then return end
	local grip = CreateFrame("Frame", "SpicyKillStreaksKudosHandle", holder, "BackdropTemplate")
	grip:SetSize(rowW(), 14)
	grip:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
	grip:SetBackdropColor(0.95, 0.55, 0.3, 0.35)
	local dots = grip:CreateFontString(nil, "OVERLAY")
	dots:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "")
	dots:SetTextColor(1, 0.9, 0.8)
	dots:SetPoint("CENTER", 0, 0)
	dots:SetText("drag to move kudos")
	grip:SetAlpha(0)
	grip:EnableMouse(true)
	grip:RegisterForDrag("LeftButton")
	grip:SetScript("OnEnter", function(self) self:SetAlpha(0.8) end)
	grip:SetScript("OnLeave", function(self) if not holder.isMoving then self:SetAlpha(0) end end)
	grip:SetScript("OnDragStart", function() kudos.startDrag() end)
	grip:SetScript("OnDragStop", function(self)
		kudos.stopDrag()
		if not self:IsMouseOver() then self:SetAlpha(0) end
	end)
	kudos.grip = grip
	place()
end

-- At login (UI.lua): make the popup and its handle, so the handle is there before any card
function kudos.init()
	ensureHolder()
end

-- The card width (new cards use it; the handle and the drag bar follow at once)
function kudos.setWidth(value)
	cfg().width = math.min(math.max(math.floor(tonumber(value) or ROW_W), ROW_W_MIN), ROW_W_MAX)
	if holder then holder:SetWidth(rowW()) end
	if kudos.grip then kudos.grip:SetWidth(rowW()) end
	if mover then mover:SetWidth(rowW()) end
	place()
end

-- The popup's size (a scale, 0.6 to 1.2)
function kudos.setScale(value)
	cfg().scale = math.min(math.max(tonumber(value) or 0.9, 0.6), 1.2)
	place()
end

-- Switch the growing direction: the anchor line stays where it is
function kudos.setGrowUp(up)
	cfg().growup = up and true or false
	place()
	if holder then layout() end
end

function kudos.isUnlocked() return mover and mover:IsShown() or false end

function kudos.resetPosition()
	cfg().lx, cfg().ly = nil, nil -- (back above the chat window)
	place()
end

-- Sample rows: a friend's kill, a friend's death and a kudos we got. Clicks send nothing.
function kudos.preview()
	offer({ kind = "K", who = "Bob", other = "Alice", rank = 2, multi = 0, streak = 3, preview = true })
	offer({ kind = "D", who = "Panda", other = "Orcbro", preview = true })
	kudos.showGot("Bob", emoji("party"), "Rampage", 2)
end

-- What getting kudos looks like: five friends reacting to a Rampage, each one stacking up
function kudos.previewGot()
	local sample = {
		{ "Bob", emoji("thumbsup"), "Orc", 2 },
		{ "Panda", emoji("laugh"), "Pandaren", 3, true },
		{ "Alice", emoji("heart"), "Human", 3 },
		{ "Grug", emoji("party"), "Tauren", 2 },
		{ "Mira", emoji("chilli"), "Gnome", 3, false, true, "chilli" },
	}
	for i, entry in ipairs(sample) do
		C_Timer.After((i - 1) * 1.4, core().special.anyway(function()
			kudos.showGot(entry[1], entry[2], "Rampage", i, { kind = "K", race = entry[3], sex = entry[4], laugh = entry[5], chilli = entry[6], emote = entry[7] }, true)
		end))
	end
end

-- A friend paying respects when we die
function kudos.previewDeath()
	kudos.showGot("Panda", emoji("pray"), "death", 1, { kind = "D" }, true)
end

-- (previews show even while snoozed: wrapped once the core is there)
local wrapped = false
function kudos.wrapPreviews()
	if wrapped or not (ns.core and ns.core.special and ns.core.special.anyway) then return end
	wrapped = true
	local anyway = ns.core.special.anyway
	kudos.preview, kudos.previewDeath = anyway(kudos.preview), anyway(kudos.previewDeath)
	if ns.aid then ns.aid.previewOffer, ns.aid.previewRequest = anyway(ns.aid.previewOffer), anyway(ns.aid.previewRequest) end
end

-- Hidden in combat (cfg().combathide): the whole popup fades out when combat starts, and back
-- in after it. Cards don't count down while hidden (hidden frames don't run their timers), so
-- they pick up where they left off.
local FADE_TIME = 0.3
local fader = CreateFrame("Frame")
local fadeTo, fading
fader:SetScript("OnUpdate", function(self, elapsed)
	if not holder or not fadeTo then self:Hide() return end
	local a = holder:GetAlpha() or 1
	local step = (elapsed or 0) / FADE_TIME
	a = fadeTo > a and math.min(a + step, fadeTo) or math.max(a - step, fadeTo)
	holder:SetAlpha(a)
	if a == fadeTo then
		if fadeTo == 0 then holder:Hide() end
		fadeTo = nil
		self:Hide()
	end
end)
fader:Hide()

local function fadeHolder(target)
	if not holder then return end
	if target > 0 then holder:Show() end
	fadeTo = target
	fader:Show()
end
kudos.fadeHolder = fadeHolder

local combat = CreateFrame("Frame")
combat:RegisterEvent("PLAYER_REGEN_DISABLED")
combat:RegisterEvent("PLAYER_REGEN_ENABLED")
combat:SetScript("OnEvent", function(_, event)
	if not (ns.core and ns.core.db()) then return end
	if event == "PLAYER_REGEN_DISABLED" then
		if cfg().combathide then fadeHolder(0) end
	else
		fadeHolder(1)
	end
end)

function kudos.clear()
	while #rows > 0 do removeRow(rows[1]) end
end

-- The card stack for Aid.lua (help requests share the popup)
kudos.cards = {
	newRow = newRow, setTone = setTone, expireAfter = expireAfter, layout = layout, removeRow = removeRow,
	fontString = fontString, PAD = PAD, TEXT_X = TEXT_X,
	-- (the Classic WoW look: text from the left edge, buttons above the timer bar)
	textX = function(row) return row.classic and PAD or TEXT_X end,
	buttonY = function(row) return row.classic and 24 or 10 end,
	extra = function() return classicLook() and 14 or 0 end,
	classicButton = function(row, label, onClick, width) return kudos.classicButton(row, label, onClick, width) end,
}

-- ---------------------------------------------------------------------------------------------
-- The Classic WoW look (theme "classic"): a GameTooltip-style card, emoji in action-button slots
-- that light gold on hover, a Blizzard status bar for the timer, Blizzard buttons
-- ---------------------------------------------------------------------------------------------
local TOOLTIP_BACKDROP = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local SLOT_BACKDROP = {
	bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 },
}
local SLOT, SLOT_TOP = 30, 46 -- an emoji slot; the first line of slots, under the title and "React?"
local BAR_ROOM = 20         -- under the slots: the timer bar
-- Spicy's text colours, in WoW's (for card text set elsewhere: sent, avenged, on the way)
local CLASSIC_TEXT = {
	["|cffff8a4a"] = "|cffffd100", ["|cffff7733"] = "|cffffd100", ["|cffff5544"] = "|cffff2020",
	["|cff9a8f86"] = "|cff9d9d9d", ["|cff8a8079"] = "|cff9d9d9d", ["|cff9aa3b8"] = "|cffffd100", ["|cffffd04d"] = "|cffffd100",
}

local function nameIn(name, class)
	local s = core().special
	if class and s and s.classColored then return s.classColored(name, class) end
	return "|cffffffff" .. name .. "|r"
end
kudos.nameIn = nameIn

function kudos.buildClassicCard(parent, w, height, tone)
	local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	row.classic = true
	row.w = w
	row:SetSize(w, height)
	row:EnableMouse(true)
	row.height = height
	row:SetBackdrop(TOOLTIP_BACKDROP)
	row:SetBackdropColor(0.03, 0.03, 0.07, 0.92)
	row:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
	-- (kept for setTone and the callers; not shown in this look)
	row.stripe = row:CreateTexture(nil, "ARTWORK")
	row.stripe:Hide()
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:Hide()
	-- the timer: a Blizzard status bar in a dark track with a grey edge
	row.barMax = w - PAD * 2
	local edge = row:CreateTexture(nil, "BORDER")
	edge:SetPoint("BOTTOMLEFT", PAD - 1, 8)
	edge:SetSize(row.barMax + 2, 10)
	edge:SetColorTexture(0.4, 0.4, 0.4, 1)
	local track = row:CreateTexture(nil, "BORDER", nil, 1)
	track:SetPoint("BOTTOMLEFT", PAD, 9)
	track:SetSize(row.barMax, 8)
	track:SetColorTexture(0, 0, 0, 1)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	row.bar:SetPoint("BOTTOMLEFT", PAD, 9)
	row.bar:SetHeight(8)
	row.bar:SetWidth(row.barMax)
	-- (the track shows and hides with the bar)
	for _, m in ipairs({ "Show", "Hide", "SetShown" }) do
		local own = row.bar[m]
		row.bar[m] = function(self, ...)
			own(self, ...)
			edge[m](edge, ...)
			track[m](track, ...)
		end
	end
	row.bar:Hide()
	row.label = fontString(row, 13)
	row.label:SetPoint("TOPLEFT", PAD, -11)
	row.label:SetPoint("RIGHT", -24, 0)
	local setText = row.label.SetText
	row.label.SetText = function(self, value)
		if type(value) == "string" then value = value:gsub("|cff%x%x%x%x%x%x", CLASSIC_TEXT) end
		setText(self, value)
	end
	row.badge = CreateFrame("Frame", nil, row)
	row.badge:Hide()
	local close = CreateFrame("Button", nil, row)
	close:SetSize(18, 18)
	close:SetPoint("TOPRIGHT", -5, -6)
	close.text = fontString(close, 12, 0.55, 0.55, 0.55)
	close.text:SetPoint("CENTER", 0, 0)
	close.text:SetText("x")
	close:SetScript("OnEnter", function() close.text:SetTextColor(1, 1, 1) end)
	close:SetScript("OnLeave", function() close.text:SetTextColor(0.55, 0.55, 0.55) end)
	row.close = close
	setTone(row, tone)
	return row
end

-- An emoji in an action-button slot: grey edge, gold edge and the button glow on hover
function kudos.makeClassicChip(row, id, onClick)
	local b = CreateFrame("Button", nil, row, "BackdropTemplate")
	b:SetBackdrop(SLOT_BACKDROP)
	b:SetBackdropColor(0.05, 0.05, 0.05, 1)
	b:SetBackdropBorderColor(0.55, 0.55, 0.55, 1)
	b:SetSize(SLOT, SLOT)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexture(EMOJI_PATH .. id)
	b.icon:SetSize(EMOJI_SIZE + 1, EMOJI_SIZE + 1)
	b.icon:SetPoint("CENTER", 0, 0)
	local glow = b:CreateTexture(nil, "HIGHLIGHT")
	glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	glow:SetBlendMode("ADD")
	glow:SetPoint("TOPLEFT", 2, -2)
	glow:SetPoint("BOTTOMRIGHT", -2, 2)
	b:SetScript("OnEnter", function()
		b:SetBackdropBorderColor(1, 0.82, 0, 1)
		b.icon:SetSize(EMOJI_SIZE + 4, EMOJI_SIZE + 4)
	end)
	b:SetScript("OnLeave", function()
		b:SetBackdropBorderColor(0.55, 0.55, 0.55, 1)
		b.icon:SetSize(EMOJI_SIZE + 1, EMOJI_SIZE + 1)
	end)
	b:SetScript("OnClick", onClick)
	return b
end

-- The ten slots, five to a line, spread across the card; then room for the timer bar
function kudos.addClassicChips(row, onPick)
	row.buttons = {}
	local perLine = math.max(1, math.min(CHIPS_PER_LINE, math.floor((row.w - PAD * 2 + 4) / (SLOT + 4))))
	local gap = perLine > 1 and math.min(24, math.floor((row.w - PAD * 2 - perLine * SLOT) / (perLine - 1))) or 0
	local line = 0
	for i, id in ipairs(ORDER) do
		local b = makeChip(row, id, function() onPick(id) end)
		local col = (i - 1) % perLine
		line = math.floor((i - 1) / perLine)
		b:SetPoint("TOPLEFT", PAD + col * (SLOT + gap), -SLOT_TOP - line * (SLOT + 6))
		row.buttons[#row.buttons + 1] = b
	end
	row.height = SLOT_TOP + (line + 1) * SLOT + line * 6 + BAR_ROOM
	row:SetHeight(row.height)
end

-- A Blizzard button on a card (Request help)
function kudos.classicButton(row, label, onClick, width)
	local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	b:SetSize(width or 100, 22)
	-- (its own label in WoW's button font, as the settings' Blizzard buttons have)
	local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	fs:SetPoint("CENTER", 0, 0)
	fs:SetText(label)
	if b.SetFontString then pcall(b.SetFontString, b, fs) end
	b.text = fs
	b:SetScript("OnClick", onClick)
	return b
end

-- A friend's kill or death on an offer card: "Bob  Rampage!" (Spicy), or "Bob - Rampage!" in
-- their class colour over a grey "React? (20 sec)" (Classic WoW)
function kudos.setOfferText(row, who, deed, death, class)
	if row.classic then
		row.label:SetText(nameIn(who, class) .. " |cffffd100- " .. deed .. (death and "" or "!") .. "|r")
		row.sub = row.sub or fontString(row, 11, 0.62, 0.62, 0.62)
		row.sub:SetPoint("TOPLEFT", PAD, -28)
		row.sub:SetText("React? (" .. SHOW_FOR .. " sec)")
		return
	end
	if death then
		row.label:SetText("|cffffffff" .. who .. "|r  |cff9aa3b8" .. deed .. "|r")
	else
		row.label:SetText("|cffffffff" .. who .. "|r  |cffff8a4a" .. deed .. "!|r")
	end
end

-- A kudos we got: "Bob <emoji>  your Rampage"
function kudos.setGotText(row, who, words, deed, class)
	if row.classic then
		row.gotText = nameIn(who, class) .. "  " .. words .. "  |cffffd100your " .. deed .. "|r"
		row.label:SetText(row.gotText)
		return
	end
	row.label:SetText("|cffffd04d" .. who .. "|r  " .. words .. "  |cff8a8079your " .. deed .. "|r")
end
