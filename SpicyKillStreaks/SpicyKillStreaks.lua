-- Spicy Kill Streaks
--
-- Announcer sounds and text for killing blows, killing sprees and multikills on WoW Forever
-- (interface 16001). Based on dG KillShot by Lance Inman (GPL v2, see LICENSE.txt); the voice packs
-- in sounds\ come from that addon.
--
-- WoW Forever does not give addons the combat log, so kills are detected like this:
--   Battlegrounds and arenas  PLAYER_PVP_KILLS_CHANGED asks for the scoreboard, and a rise in our
--                             killing blows on it is a kill.
--   Elsewhere                 PARTY_KILL, which names who landed the killing blow. Where it does
--                             not arrive, our target dying while we fight it counts (NPC option).
--   Our own death             PLAYER_DEAD, with the killer taken from the Death Recap.
--   Duels                     the system chat lines "X has defeated Y in a duel" / "Y has fled".

local ADDON = "SpicyKillStreaks"
local TITLE = "Spicy Kill Streaks"
local VERSION = "3.1.0"

local SOUND_ROOT = "Interface\\AddOns\\" .. ADDON .. "\\sounds\\"
-- Voice pack -> folder under sounds\ ("" = sounds\ itself)
-- "custom" holds files the player adds (sounds\custom\humiliation.ogg, ...); anything missing
-- there falls back to sounds\
-- "humiliation" only has humiliation (the default humiliation voice).
local PACK_FOLDER = { male = "", female = "female\\", sexy = "sexy\\", baby = "baby\\", flamboyant = "flamboyant\\",
	zealot = "zealot\\", trailer = "trailer\\", nature = "nature\\", inquisitor = "inquisitor\\", humiliation = "humiliation\\", custom = "custom\\" }
-- Files a voice pack does not ship; these are played from sounds\ instead
local PACK_MISSING = {}

local RANK_NAMES = { "Ownage", "Killing Spree", "Rampage", "Dominating", "Unstoppable", "Godlike", "Wicked Sick" }
local RANK_SOUNDS = { "ownage.ogg", "killingspree.ogg", "rampage.ogg", "dominating.ogg", "unstoppable.ogg", "godlike.ogg", "whickedsick.ogg" }
local MULTI_TEXTS = { "DOUBLE KILL!", "TRIPLE KILL!", "MULTI KILL!", "MEGA KILL!", "ULTRA KILL!!!", "MONSTER KILL!!!", "LUDICROUS KILL!!!", "H O L Y  S H I T!!!" }
local MULTI_SOUNDS = { "doublekill.ogg", "triplekill.ogg", "multikill.ogg", "megakill.ogg", "ultrakill.ogg", "monsterkill.ogg", "ludicrouskill.ogg", "holyshit.ogg" }
local SOUND_PREPARE = "prepare.ogg"
local SOUND_HUMILIATION = "humiliation.ogg"
-- Callouts outside the rank and multikill tables (their sounds are in sounds\, male voice only). (One table: the file is at Lua's 200-local limit.)
--   headshot     the first kill of a streak
--   firstblood   the first kill of the day (on this character)
--   retribution  killing someone who killed us in the last RETRIBUTION_WINDOW seconds
--   pancake      dying with no killer: falling, drowning, lava...
local SPECIAL = {
	headshot = "headshot.ogg", firstblood = "firstblood.ogg", retribution = "retribution.ogg", pancake = "pancake.ogg",
	RETRIBUTION_WINDOW = 3600,
	UNKNOWN_KILLER = "an unknown enemy", -- also what older versions send for such a death
}
-- The addon's private table, shared with UI.lua (the settings window, setup and minimap button)
SPECIAL.ns = select(2, ...)



-- Sounds the voice packs don't ship (players add their own); played instead while missing
-- A number is one of the game's own sound files (its file ID): nothing to ship
--   558146  sound/creature/peon/peonpissed4.ogg, the Peon's "Me not that kind of orc!"
local SOUND_STANDIN = { ["triplekill.ogg"] = "multikill.ogg", ["ganked.ogg"] = 558146 }
local MULTIKILL_WINDOW = 30       -- seconds between kills that still chain into a multikill
local LOG_LIMIT = 20
local UNKNOWN_VICTIM = "an enemy" -- the scoreboard says that we killed, not whom

local EMOTES = {
	none = "None", APPLAUD = "Applaud", BOW = "Bow", BYE = "Bye", CACKLE = "Cackle", CHEER = "Cheer",
	CHICKEN = "Chicken", CHUCKLE = "Chuckle", CLAP = "Clap", CRY = "Cry", DANCE = "Dance", FLEX = "Flex",
	GLOAT = "Gloat", GOLFCLAP = "Golf Clap", GRIN = "Grin", GUFFAW = "Guffaw", INSULT = "Insult",
	KISS = "Kiss", LAUGH = "Laugh", MOCK = "Mock", MOURN = "Mourn", NO = "No", PITY = "Pity", POINT = "Point",
	PULSE = "Pulse", ROAR = "Roar", ROFL = "ROFL", RUDE = "Rude", SALUTE = "Salute", SHRUG = "Shrug", SIGH = "Sigh",
	SPIT = "Spit", TAUNT = "Taunt", THANK = "Thank", VICTORY = "Victory", VIOLIN = "Violin", WAVE = "Wave",
	YAWN = "Yawn",
}

local defaults = {
	global = {
		setupDone = false, -- the first-run setup has been finished or skipped (account-wide)
		sharingShown = false,
		setup1Done = false, -- the 1.0.0 setup has been shown: everyone sees it once, even players who set up an older version
		snoozeUntil = 0,  -- time() until which sounds are off (/sks snooze); survives /reload
		debugWindow = {}, -- position and size of the debug log window
		window = {},      -- position of the settings window
		minimap = { angle = 200, hide = false }, -- the chilli on the minimap
		whatsNewPopup = true, -- the What's new popup after an update (off: Patch notes page)
	},
	profile = {
		-- kills
		style = "dota",          -- "dota": a sound on every kill, "ut": on the first kill and every utrank kills
		utrank = 3,
		doheadshot = true,       -- "Headshot" on the first kill of a streak; ranks start at the second
		dofirstblood = true,     -- "First Blood" on the first kill of the day instead
		doretribution = true,    -- "Retribution" for killing someone who killed you in the last hour
		dopancake = true,        -- "Pancake" for a death with no killer (falling, drowning)
		docomeback = true,       -- a surprise for the first kill after 3+ deaths in a row
		dosurprises = true,      -- bonus sounds now and then (secret streaks, gank runs, the odd Retribution)
		dobiggame = true,        -- "BIG GAME HUNTER!" for killing a player 10+ levels above us (or ??)
		dogank = true,           -- shame instead of a callout for killing a grey-level player (SPECIAL.greyLevel)
		doganked = true,         -- "got ganked by" when a player 10+ levels above you kills you
		dopve = false,
		dolifeline = true,       -- SAVED! and the lifeline streak: teammates we healed who stayed alive (Healer.lua)
		dohealer = true,         -- "TOP HEALER!" when we healed the most on our team (from the final scoreboard)
		healset = "stars",       -- the healer callouts' stinger set (Stingers.lua), or "none"
		healside = "right",      -- the lifeline card's side of the screen: "right" or "left"
		healpoint = nil,         -- where the lifeline card was moved to: { point, relPoint, x, y }; nil: halfway out on its side
		dobgsummary = true,      -- at the end of a battleground or arena: our killing blows and best streak, to share or not
		doflagcap = true,        -- "FLAG CAPTURED!" when the battleground says we captured a flag
		doflagsounds = true,     -- announcer lines for flags taken, dropped, returned and captured
		dobgguess = true,        -- battlegrounds: count hidden killing blows that look like ours (see SPECIAL.hiddenKill)
		doassist = false,        -- battlegrounds and arenas: "ASSIST!" when an enemy we fought dies and the killing blow isn't ours
		                         -- (off until turned on: the Assists popup after the update, or the Callouts page)
		doassistworld = false,   -- the same in world PvP (outside instances)
		assistset = "stars",     -- its stinger set (Stingers.lua), a level up for each assist in a row; or "none"
		dozonechange = false,
		-- sound
		dosound = true,
		mutebg = false,      -- no sounds in battlegrounds and arenas
		mutedungeon = false, -- ... in dungeons
		muteraid = false,    -- ... in raids
		soundpack = "male",
		soundchannel = "Master",
		doprepare = false,
		dodeathsound = true, -- "humiliation" when we die
		multivoice = "pack",  -- the multikills' voice: "pack" = the chosen voice pack, or male / female / ... / trailer / nature / inquisitor
		retributionvoice = "pack", -- Retribution's voice, the same way
		pancakevoice = "pack",     -- Pancake's voice, the same way
		humiliationvoice = "humiliation", -- the bundled one, or "pack" = the chosen voice pack, or male / female / sexy / baby / flamboyant / zealot / trailer / nature / inquisitor / custom
		-- text
		dochat = true,
		doscreen = true,
		kstext = "$k killed $v!",
		dueltext = "$k has defeated $v!",
		-- emotes
		doemote = "none",
		dotxtemote = false,
		ksemote = "has killed $v! Streak of $s!",
		duelemotewin = "BOW",
		duelemoteloss = "BOW",
		duelhumiliation = true,
		-- the emote buttons card after a kill (Emotes.lua)
		emotebar = { enabled = true, emotes = { "SPIT", "LAUGH", "CRY", "ROAR" }, inpvp = false, window = false, pinned = false },
		-- screenshots
		shotkill = false,
		shotstreak = false,
		shotmultikill = false,
		shotduelwin = false,
		shotduelloss = false,
		shotdeath = false,
		-- on-screen effects
		fx = {
			fancytext = true,   -- animated text (off: plain red lines)
			font = "bangers", -- (Bangers: the logo's font)
			sparkles = true,
			sparklestyle = "mix",
			sparklecount = 30,
			flash = true,       -- screen-edge flash on multikills and big streaks
			scale = 1,
			x = 0,
			y = 180,
		},
		-- party and guild sync with other Spicy Kill Streaks users
		sync = {
			-- On by default (the setup's sharing screen says so and can switch it off): nothing is sent
			-- while both are off
			shareparty = true, -- party, raid, battleground and arena
			shareguild = true,
			-- in dungeons / raids, allies' kills and deaths on screen too (combat text, sounds, Kudos
			-- cards); off: just the chat line
			dungeonfeed = false,
			raidfeed = false,
			logincount = true,  -- at login, one chat line: how many guildmates use the addon
			updatenotice = true, -- say so in chat when a guildmate or party member runs a newer version
			loginboard = true,  -- at login, the guild's top 3 killers of the month
			-- What to do with kills and deaths shared by others
			--   feed: a line in the chat window   sound: their streak / multikill sound
			--   text: on-screen combat text       deaths: also show when they die
			party = { feed = true, sound = true, text = true, deaths = true },
			guild = { feed = true, sound = true, text = true, deaths = true },
			-- Friends (Friends.lua): the friends list and Battle.net friends on our realm and faction.
			-- Off by default: they see our kills and deaths even when we're not grouped.
			sharefriends = false,
			-- after 3 ganks in 2 minutes, share ganks as one bundle every 5 minutes (SPECIAL.shareGank)
			limitganks = true,
			-- our deaths name the zone or dungeon we died in (SPECIAL.deathPlace); off: they don't
			sharezone = true,
			friends = { feed = true, sound = true, text = false, deaths = true },
		},
		-- Request aid (Aid.lua)
		aid = {
			enabled = true,   -- when a player kills us (outside battlegrounds): a "Need help!" button
			receive = true,   -- show friends' help requests
			location = false, -- include our map position in a request (the zone is always in it)
			chat = false,     -- also post the request as a normal chat line
			sound = true,     -- the raid warning sound for a friend's request
		},
		-- KOS list and nemeses (Kos.lua)
		kos = {
			enabled = true,    -- tally rivals, payback for players on the list
			offer = true,      -- "Add to KOS?" after a player kills us for the second time
			nemesis = true,    -- 3 deaths in a row to one player: they become our nemesis
			sightings = true,  -- an alert when a listed player is our target, mouseover or on a nameplate
			sightsound = true, -- a sound with a sighting
			sightkit = "raidwarning", -- which one (Kos.lua SIGHT_SOUNDS)
			guildshare = true, -- (on since 2.11.1) share our lists with guildmates who share too; theirs show on tooltips
		},
		-- Enemy radar (Radar.lua): a quiet alert when a PvP-flagged enemy player shows up, and a Nearby list
		radar = {
			enabled = true,
			alert = true,       -- the small card
			sound = true,
			kit = "simmer",     -- (Radar.lua SOUNDS)
			list = false,       -- the Nearby list
			resting = false,    -- in cities and inns too
			mineflagged = false, -- only while we're flagged for PvP ourselves
			mood = true,        -- Hostile / Peaceful tags, from how they've behaved around us (db.global.radarMood)
			-- ax, ay / lx, ly: where the alert and the list sit once moved
		},
		-- Heat (Heat.lua): a chilli gauge that fills with kills and cools over time; ON FIRE when full.
		-- Friends' heat comes from the kills they already share (nothing new is sent).
		heat = {
			enabled = true,
			gauge = true,     -- the gauge on screen, while there's heat
			callout = true,   -- "ON FIRE!" and chillies when ours catches fire
			sound = "ignite", -- its sound: our Ignite, a stinger set (Stingers.lua) or "none"
			allies = true,    -- a line (and a quieter sound) when a friend catches fire
			tooltip = true,   -- heat on players' tooltips (ours, and friends')
			scale = 1,
			-- point: where the gauge sits once moved
		},
		-- Guild bounties (Bounty.lua): prices on enemy players' heads, WANTED on tooltips and the radar
		bounty = {
			enabled = true,
			sightings = true,  -- "WANTED: <name> nearby!" when one shows up
			sound = true,      -- the ka-ching, the wanted sting
			posters = true,    -- a poster when a guildmate puts up a new bounty
			claims = true,     -- a poster when a guildmate claims one
			chat = true,       -- lines in chat for the guild's bounties
			days = 7,          -- how long a new bounty stays up
			-- px, py: where the poster sits once moved
		},
		-- At War (War.lua): guild wars, Scoville reputation and sighting alerts
		war = {
			enabled = true,
			sightings = true,    -- "AT WAR: <name> of <Guild> nearby!"
			sightsound = true,
			sightkit = "drum",   -- (Kos.lua SIGHT_SOUNDS)
			resting = false,     -- alerts in cities and inns too
			sounds = true,       -- war declared, the sizzle on a war kill, a horn for a new tier, the end
		},
		-- Team combos (Combo.lua): kills by anyone in the party within a few seconds chain into one TEAM COMBO
		combo = {
			enabled = true,
			window = 15,        -- seconds from one kill to the next that keep the chain going (the party leader's counts: Combo.lua)
			sound = "inferno",  -- a stinger set (Stingers.lua), a level up a kill; or "none"
			chat = true,        -- a line in chat when a combo ends
			-- point: where the card was moved to; nil: high up in the middle
		},
		-- Daily and weekly challenges (Challenges.lua)
		challenges = {
			enabled = true,
			share = true,    -- tell party, guild and friends (as we share kills with them) when we finish one
		},
		-- Kudos (Kudos.lua): reactions to friends' kills and deaths
		kudos = {
			give = true,     -- a popup with reaction buttons when a party or guild member kills or dies
			receive = true,  -- show the kudos friends send us (nothing arrives unless someone sends)
			chat = false,    -- also post the reaction as a normal line in party or guild chat
			sound = true,    -- kudos we get: the sender's /cheer, loot toasts as they stack, Shadow Word: Pain for a death
			stinger = "toasts", -- as they stack: "toasts" (loot toasts at 3 and 5), a stinger set (a level per kudos) or "none"
			-- lx, ly: where the popup sits once dragged (from the left edge of the screen and its middle);
			-- not set: just above the chat window (Kudos.lua's place)
			scale = 0.85,    -- the popup's size
			width = 260,     -- the cards' width (wider fits longer names and text)
			growup = true,   -- new cards stack upwards from that point (false: downwards)
			combathide = true, -- the whole popup fades out in combat and back in after
			got = 0,         -- kudos received in total (flair)
		},
		-- stats
		maxstreak = 0,
		maxdeathstreak = 0,
		log = {},
		kills = {},  -- victim -> { count, last }
		deaths = {}, -- killer -> { count, last }
	},
}

-- ---------------------------------------------------------------------------------------------
-- State
-- ---------------------------------------------------------------------------------------------
local db
local frame = CreateFrame("Frame")
local events = {}

local playerGUID, playerName
local inBG, inArena = false, false

local streak = 0
local deathstreak = 0
local multikill = 0
local lastKillTime
local lastRank -- the streak rank last announced, so "KILLING SPREE!" shows once per rank

-- First-run setup (the window is built in the setup section further down)
local openSetup
local setupShownThisSession = false

local debugOn = false
-- The debug log window: lines are kept here and shown in a small window with selectable text
local DebugLog = { lines = {}, MAX = 1000 }
local testing = false -- a simulated kill or death: no emotes, no screenshots, no stats

-- ---------------------------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------------------------
local function isSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

local function usableString(value)
	return not isSecret(value) and type(value) == "string" and value ~= ""
end

local function usableNumber(value)
	return not isSecret(value) and type(value) == "number"
end


local function chat(text)
	print("|cffff5533" .. TITLE .. "|r: " .. tostring(text))
end

local function debugPrint(...)
	if not debugOn then return end
	local parts = {}
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		parts[i] = isSecret(value) and "<secret>" or tostring(value)
	end
	DebugLog.add(table.concat(parts, " "))
end

-- ---------------------------------------------------------------------------------------------
-- Debug log window (/sks debug): resizable, selectable text, Select all to copy with Ctrl+C.
-- Addons can't write to the clipboard, so copying is select-all plus Ctrl+C.
-- ---------------------------------------------------------------------------------------------
function DebugLog.text()
	return table.concat(DebugLog.lines, "\n")
end

function DebugLog.refresh()
	local w = DebugLog.window
	if not w or not w:IsShown() then return end
	w.edit:SetText(DebugLog.text())
	-- After the layout pass, jump to the newest line
	C_Timer.After(0, function()
		w.scroll:SetVerticalScroll(w.scroll:GetVerticalScrollRange())
	end)
end

function DebugLog.add(text)
	local lines = DebugLog.lines
	-- "|" would start an escape sequence in the edit box; show it literally
	lines[#lines + 1] = date("%H:%M:%S") .. "  " .. tostring(text):gsub("|", "||")
	if #lines > DebugLog.MAX then table.remove(lines, 1) end
	DebugLog.refresh()
end

function DebugLog.header()
	local version, build = "?", "?"
	if type(GetBuildInfo) == "function" then
		local ok, v, b = pcall(GetBuildInfo)
		if ok then version, build = tostring(v), tostring(b) end
	end
	DebugLog.add(TITLE .. " " .. VERSION .. " debug log, " .. date("%Y-%m-%d") .. ", client " .. version .. " (" .. build .. ")")
end

function DebugLog.build()
	local saved = db.global.debugWindow
	local w = CreateFrame("Frame", "SpicyKillStreaksDebugLog", UIParent, "BackdropTemplate")
	DebugLog.window = w
	w:SetSize(math.max(saved.width or 560, 460), saved.height or 300)
	if saved.point then
		w:SetPoint(saved.point, UIParent, saved.point, saved.x or 0, saved.y or 0)
	else
		w:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
	end
	w:SetFrameStrata("DIALOG")
	w:SetClampedToScreen(true)
	w:SetMovable(true)
	w:SetResizable(true)
	if w.SetResizeBounds then w:SetResizeBounds(460, 160) elseif w.SetMinResize then w:SetMinResize(460, 160) end
	-- The flat dark style of the settings window (UI.lua's kit), when it is there
	local kit = SPECIAL.ns.ui and SPECIAL.ns.ui.kit
	if kit then
		kit.paint(w, kit.COLORS.bg, 0.98)
	else
		w:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 },
		})
	end
	w:EnableMouse(true)
	w:RegisterForDrag("LeftButton")
	local function save()
		local point, _, _, x, y = w:GetPoint()
		saved.point, saved.x, saved.y = point, x, y
		saved.width, saved.height = w:GetSize()
	end
	w:SetScript("OnDragStart", w.StartMoving)
	w:SetScript("OnDragStop", function() w:StopMovingOrSizing() save() end)

	local title = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText(TITLE .. " debug log")

	-- Our killing blows on the scoreboard, live in a battleground. The game hides the number from
	-- addons there, but it can still be shown: so it's put on screen as it is, never read.
	local kbLabel = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	kbLabel:SetPoint("LEFT", title, "RIGHT", 16, 0)
	kbLabel:SetText("Scoreboard KB:")
	local kbValue = w:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	kbValue:SetPoint("LEFT", kbLabel, "RIGHT", 4, 0)
	local kbCounted = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	kbCounted:SetPoint("LEFT", kbValue, "RIGHT", 8, 0)
	w.kbValue, w.kbCounted = kbValue, kbCounted

	local close
	if kit then
		close = kit.makeClose(w, function() DebugLog.setEnabled(false) end)
		close:SetPoint("TOPRIGHT", -4, -2)
	else
		close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 0, 0)
		close:SetScript("OnClick", function() DebugLog.setEnabled(false) end)
	end

	local scroll = CreateFrame("ScrollFrame", "SpicyKillStreaksDebugLogScroll", w, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 10, -30)
	scroll:SetPoint("BOTTOMRIGHT", -30, 38)
	w.scroll = scroll

	local edit = CreateFrame("EditBox", nil, scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject(GameFontHighlightSmall)
	edit:SetWidth(scroll:GetWidth())
	edit:SetScript("OnEscapePressed", edit.ClearFocus)
	-- Read-only: typing puts the log back (selecting and Ctrl+C still work)
	edit:SetScript("OnTextChanged", function(self, userInput)
		if userInput then self:SetText(DebugLog.text()) end
	end)
	scroll:SetScrollChild(edit)
	scroll:SetScript("OnSizeChanged", function(self, width) edit:SetWidth(width) end)
	w.edit = edit

	local hint = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	local function button(text, width, onClick)
		if kit then return kit.makeButton(w, text, onClick, "secondary", width, 24) end
		local b = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
		b:SetSize(width, 22)
		b:SetText(text)
		b:SetScript("OnClick", onClick)
		return b
	end
	local selectAll = button("Select all", 90, function()
		edit:SetFocus()
		edit:HighlightText()
		hint:SetText("Press Ctrl+C to copy")
	end)
	selectAll:SetPoint("BOTTOMLEFT", 10, 10)
	local clear = button("Clear", 70, function()
		wipe(DebugLog.lines)
		DebugLog.header()
		hint:SetText("")
	end)
	clear:SetPoint("LEFT", selectAll, "RIGHT", 6, 0)
	local marker = button("Add marker", 100, function()
		DebugLog.markers = (DebugLog.markers or 0) + 1
		DebugLog.add("---------- MARKER " .. DebugLog.markers .. " ----------"
			.. ((inBG or inArena) and (" (addon counted " .. (SPECIAL.hiddenCount or 0) .. " hidden kills this match)") or ""))
	end)
	marker:SetPoint("LEFT", clear, "RIGHT", 6, 0)
	hint:SetPoint("LEFT", marker, "RIGHT", 10, 0)
	edit:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) hint:SetText("") end)

	local grip = CreateFrame("Button", nil, w)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -4, 4)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function() w:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function() w:StopMovingOrSizing() save() end)
	w:Hide()
end

-- The header's scoreboard readout: our killing blows as the game shows them (a hidden number is
-- handed to the text as it is), and how many kills the addon counted this match
function DebugLog.updateKB()
	local w = DebugLog.window
	if not w or not w:IsShown() then return end
	if not (inBG or inArena) then
		w.kbValue:SetText("-")
		w.kbCounted:SetText("(not in a battleground)")
		return
	end
	local ok, kb = pcall(SPECIAL.ourScoreKB)
	if not ok or kb == nil or not pcall(w.kbValue.SetText, w.kbValue, kb) then w.kbValue:SetText("?") end
	w.kbCounted:SetText("addon counted: " .. (SPECIAL.hiddenCount or 0))
end

-- Debug on = the window is open and detection writes to it
function DebugLog.setEnabled(on)
	debugOn = on and true or false
	if DebugLog.ticker then DebugLog.ticker:Cancel() DebugLog.ticker = nil end
	if debugOn then
		if not DebugLog.window then DebugLog.build() end
		if #DebugLog.lines == 0 then DebugLog.header() end
		DebugLog.window:Show()
		DebugLog.refresh()
		DebugLog.updateKB()
		-- In a battleground, ask for fresh scores every few seconds (each answer updates the readout)
		DebugLog.ticker = C_Timer.NewTicker(3, function()
			if (inBG or inArena) and type(RequestBattlefieldScoreData) == "function" then pcall(RequestBattlefieldScoreData) end
			DebugLog.updateKB()
		end)
		chat("Debug log on: detection details go to the debug window. /sks debug again (or close it) turns it off.")
	else
		if DebugLog.window then DebugLog.window:Hide() end
		chat("Debug log off.")
	end
end

-- "Name", "Name-Realm" and "Name Family" all become "name": the death recap, the scoreboard
-- and chat write players differently on WoW Forever
function SPECIAL.key(name)
	if not usableString(name) then return nil end
	local first = strmatch(name, "^[^%s%-]+")
	return first and strlower(first) or nil
end

-- Our deaths by players: remember who, for Retribution
function SPECIAL.rememberKiller(killer)
	local key = SPECIAL.key(killer)
	if not key then return end
	local list = db.char.recentKillers or {}
	db.char.recentKillers = list
	local now = time()
	for name, when in pairs(list) do
		if now - when > SPECIAL.RETRIBUTION_WINDOW then list[name] = nil end
	end
	list[key] = now
	debugPrint("retribution: remembered killer", killer, "as", key)
end

-- True (once) when victim killed us within the window
function SPECIAL.takeRetribution(victim)
	-- An unnamed victim ("an enemy": battleground best guess, scoreboard) is never a match
	if victim == UNKNOWN_VICTIM then return false end
	local key = SPECIAL.key(victim)
	local list = db.char.recentKillers
	if debugOn then
		local known = {}
		for name, when in pairs(list or {}) do known[#known + 1] = name .. " (" .. floor((time() - when) / 60) .. " min ago)" end
		debugPrint("retribution: victim", victim, "as", key, "- killers remembered:", #known > 0 and table.concat(known, ", ") or "none")
	end
	if not key or not list or not list[key] then return false end
	local fresh = time() - list[key] <= SPECIAL.RETRIBUTION_WINDOW
	list[key] = nil
	return fresh
end

-- Every entry of the latest Death Recap, field by field (debug output, or /sks recap)
SPECIAL.RECAP_FIELDS = { "event", "sourceName", "sourceGUID", "spellName", "environmentalType", "amount", "overkill" }
function SPECIAL.dumpRecap(toChat)
	local out = toChat and function(text) chat(text) end or function(text) debugPrint(text) end
	local function show(value)
		if isSecret(value) then return "<secret>" end
		if value == nil then return "-" end
		return (tostring(value):gsub("|", "||"))
	end
	if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then
		out("recap: this client has no Death Recap for addons")
		return
	end
	local ok, recap = pcall(C_DeathRecap.GetRecapEvents)
	if not ok then out("recap: error " .. show(recap)) return end
	if isSecret(recap) then out("recap: the whole recap is <secret>") return end
	if type(recap) ~= "table" or #recap == 0 then out("recap: empty (no recent death)") return end
	out("recap: " .. #recap .. " entries, newest first:")
	for i, entry in ipairs(recap) do
		if i > 6 then out("recap: ...") break end
		if type(entry) ~= "table" then
			out("recap " .. i .. ": " .. show(entry))
		else
			local parts = {}
			for _, field in ipairs(SPECIAL.RECAP_FIELDS) do parts[#parts + 1] = field .. "=" .. show(entry[field]) end
			out("recap " .. i .. ": " .. table.concat(parts, " "))
		end
	end
end

-- True when this is the first kill today on this character (and remembers today)
function SPECIAL.firstOfDay()
	local today = date("%Y-%m-%d")
	if db.char.lastKillDay == today then return false end
	db.char.lastKillDay = today
	return true
end

-- "$k killed $v!" with { k = ..., v = ..., s = ... }
local function fill(template, values)
	return (tostring(template):gsub("%$([kvs])", function(letter)
		local value = values[letter]
		return value ~= nil and tostring(value) or nil
	end))
end

local function later(fn)
	-- Chat sends, emotes and screenshots run outside the event handler
	C_Timer.After(0, fn)
end

-- Emotes. WoW Forever treats the two kinds differently:
--   * Built-in emotes (/cheer, /bow ...) can be sent by an addon, but not in combat: they wait
--     until combat ends.
--   * A custom emote message (free text) only goes out from a key press or click ("Interface
--     action failed because of an addon" otherwise): a kill gets it ready and /sks emote (typed,
--     or in a macro on a key) sends it.
local pendingEmotes = {} -- built-in emotes waiting for combat to end: { emote, target }
local readyText = nil    -- the custom emote message waiting for /sks emote
local textHinted = false

local function performEmote(emote, target)
	if target then target = strmatch(target, "^([^%-]+)") end -- the emote wants the plain name
	local ok, restricted
	if C_ChatInfo and C_ChatInfo.PerformEmote then
		ok, restricted = pcall(C_ChatInfo.PerformEmote, emote, target)
		ok = ok and not (not isSecret(restricted) and restricted)
	elseif DoEmote then
		ok = pcall(DoEmote, emote, target)
	end
	if not ok then debugPrint("the game did not allow the emote", emote) end
end

local function flushEmotes()
	if InCombatLockdown() then return end
	local queue = pendingEmotes
	pendingEmotes = {}
	for i, item in ipairs(queue) do
		C_Timer.After(i * 1.5, function() performEmote(item[1], item[2]) end)
	end
end

-- kind "emote": a built-in emote token (a = token, b = target name); kind "text": a = message
local function social(kind, a, b)
	if kind == "text" then
		readyText = a
		if not textHinted then
			textHinted = true
			chat("Custom emote ready: type /sks emote, or put it in a macro on a key, to send it. "
				.. "(WoW Forever only lets addons send typed messages from a key press.)")
		end
		return
	end
	if #pendingEmotes < 3 then pendingEmotes[#pendingEmotes + 1] = { a, b } end
	if not InCombatLockdown() then C_Timer.After(0.5, flushEmotes) end
end

-- Call only straight from a slash command or click, never from a timer or event
local function sendReadyEmote()
	local text = readyText
	readyText = nil
	if not text then
		chat("No custom emote waiting.")
		return
	end
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if send then send(text, "EMOTE") end
end

-- ---------------------------------------------------------------------------------------------
-- Sound
-- ---------------------------------------------------------------------------------------------
-- pack: play from this voice pack instead of the chosen one (nil = the chosen one)
-- (do-block: keeps soundMuted out of the file's 200-local limit)
local playSound
do
-- Why sounds are off right now ("snoozed", "battleground", "dungeon", "raid"), or nil
local function soundMuted()
	if (db.global.snoozeUntil or 0) > time() then return "snoozed" end
	local profile = db.profile
	if not (profile.mutebg or profile.mutedungeon or profile.muteraid) then return nil end
	local ok, inInstance, instanceType = pcall(IsInInstance)
	if not ok or isSecret(instanceType) or not inInstance then return nil end
	if profile.mutebg and (instanceType == "pvp" or instanceType == "arena") then return "battleground" end
	if profile.mutedungeon and instanceType == "party" then return "dungeon" end
	if profile.muteraid and instanceType == "raid" then return "raid" end
	return nil
end
SPECIAL.soundMuted = soundMuted

function playSound(file, pack)
	if not file or SPECIAL.noSound then return end -- (noSound: an effect shown without its sound)
	-- (The sound board plays even with sounds off, muted or snoozed)
	if not SPECIAL.forceSound and (not db.profile.dosound or soundMuted()) then return end
	-- A number is one of the game's own sound files, by file ID
	if type(file) == "number" then
		-- The game's own files are mixed quieter than ours: two copies at once are about twice as loud
		local channel = db.profile.soundchannel or "Master"
		local ok, played = pcall(PlaySoundFile, file, channel)
		-- (SPECIAL.soundOnce: just one copy, for quieter moments such as kudos; friends' sounds too)
		if ok and played and not SPECIAL.soundOnce and not SPECIAL.quiet then pcall(PlaySoundFile, file, channel) end
		return ok and played
	end
	-- (a multikill in the voice picked for them, if not the voice pack)
	pack = pack or (SPECIAL.MULTI_FILE[file] and SPECIAL.multiPack()) or SPECIAL.ownVoice(file) or db.profile.soundpack
	-- Packs with a few clips for one sound take them in turn
	local turns = SPECIAL.ROTATION[pack] and SPECIAL.ROTATION[pack][file]
	if turns then
		local key = pack .. file
		SPECIAL.turn[key] = (SPECIAL.turn[key] or 0) % #turns + 1
		file = turns[SPECIAL.turn[key]]
	end
	local folder = PACK_FOLDER[pack] or ""
	-- A line this pack doesn't have: one of its own sounds instead of the Male voice (less jarring)
	local own = SPECIAL.PACK_OWN and SPECIAL.PACK_OWN[pack] and SPECIAL.PACK_OWN[pack][file]
	if own then file = type(own) == "function" and own() or own end
	local missing = PACK_MISSING[pack]
	if missing and missing[file] then folder = "" end
	local channel = db.profile.soundchannel or "Master"
	-- Friends' kills and deaths (SPECIAL.quiet) play the copies at 75% volume in sounds\quiet\
	-- (tools/make_quiet.sh); a sound without one (custom files) plays as usual
	if SPECIAL.quiet and folder ~= PACK_FOLDER.custom then
		local quiet = SOUND_ROOT .. "quiet\\"
		local name = file:gsub("%.mp3$", ".ogg")
		if PlaySoundFile(quiet .. folder .. name, channel) or (folder ~= "" and PlaySoundFile(quiet .. name, channel)) then
			return true
		end
	end
	local willPlay = PlaySoundFile(SOUND_ROOT .. folder .. file, channel)
	-- A sound may be MP3 as well as Ogg (the default humiliation, custom ones)
	if not willPlay and folder ~= "" then
		willPlay = PlaySoundFile(SOUND_ROOT .. folder .. file:gsub("%.ogg$", ".mp3"), channel)
	end
	-- The pack lacks this file: play the one in sounds\
	if not willPlay and folder ~= "" then
		willPlay = PlaySoundFile(SOUND_ROOT .. file, channel)
	end
	if not willPlay and file:find("%.ogg$") then
		willPlay = PlaySoundFile(SOUND_ROOT .. file:gsub("%.ogg$", ".mp3"), channel)
	end
	-- Nobody has added this one yet: play its stand-in
	if not willPlay and SOUND_STANDIN[file] then
		return playSound(SOUND_STANDIN[file], pack)
	end
	return willPlay
end
end -- do

-- "Humiliation" in the voice picked for it (Sounds tab), which can differ from the main pack
local function playHumiliation()
	local voice = db.profile.humiliationvoice
	local pack = (voice and voice ~= "pack") and voice or db.profile.soundpack
	return playSound(SOUND_HUMILIATION, pack)
end

-- The streak ranks, fixed: one per kill from Killing Spree at 3 to Godlike at 8, which then
-- plays on every kill after. Values are indexes into RANK_NAMES / RANK_SOUNDS (sync messages
-- send them, so the indexes never change). Index 1, Ownage, is not a rank: it is the 2nd kill's sound.
SPECIAL.TIERS = { { rank = 2, kills = 3 }, { rank = 3, kills = 4 }, { rank = 4, kills = 5 },
	{ rank = 5, kills = 6 }, { rank = 7, kills = 7 }, { rank = 6, kills = 8 } }
SPECIAL.TOP_RANK = 6 -- Godlike: repeats on every kill once reached
-- Rank index -> how big it looks (colour, sparkles): Wicked Sick 6, Godlike 7 (the top)
SPECIAL.LEVEL = { [6] = 7, [7] = 6 }
-- Secret ranks: kills in a row -> their own sound and the big effects, no callout text
SPECIAL.SECRETS = { [10] = "holyshit.ogg", [15] = "secret15.ogg", [20] = "secret20.ogg", [25] = "secret25.ogg", [30] = "secret30.ogg",
	[40] = "secret40.ogg" }
-- Secrets only some voice packs have (the others play the normal rank there)
SPECIAL.SECRET_PACKS = { [15] = { male = true } }
-- The secret for this streak in our voice pack, or nil
function SPECIAL.secretFor(count)
	local file = SPECIAL.SECRETS[count]
	local packs = SPECIAL.SECRET_PACKS[count]
	if not file or not db.profile.dosurprises or (packs and not packs[db.profile.soundpack]) then return nil end
	return file
end
-- Ganking a run of players within this many seconds: the 3rd and the 5th play a secret line
-- instead of the gank sound (the run starts again after the 5th)
SPECIAL.GANK_RUN_WINDOW = 300
-- Payback for the KOS list (Kos.lua): a player on it, and a nemesis (surprises: not on the Sound board)
SPECIAL.grudgeSound, SPECIAL.nemesisSound = "grudge.ogg", "nemesis.ogg"
SPECIAL.GANK_RUN_SOUNDS = { [3] = "secretgank.ogg", [5] = "secret30.ogg" }
SPECIAL.GANK_RUN = 5
-- Now and then Retribution is a surprise instead (a game sound, by file ID); not in battlegrounds
-- and arenas, where nearly every kill is a Retribution
SPECIAL.CANDLE, SPECIAL.CANDLE_CHANCE = 5769482, 0.15
-- The first kill after dying this many times in a row: a surprise (a game sound, by file ID)
-- With surprises on, a comeback is "Meat's back on the menu!", or one time in three for packs with
-- a comeback line of their own:
SPECIAL.MEAT, SPECIAL.MEAT_DEATHS, SPECIAL.MEAT_CHANCE = 995083, 3, 1 / 3
SPECIAL.COMEBACK_PACKS = { zealot = true, nature = true, inquisitor = true }

-- Voice packs that say something else get matching callout text (in rainbow letters)
SPECIAL.PACK_TEXT = {
	flamboyant = {
		["FIRST BLOOD!"] = "CHERRY POPPAH!", ["HEADSHOT!"] = "DEAD!", ["KILLING SPREE!"] = "HOMICIDAL!",
		["RAMPAGE!"] = "RAINBOW WARRIOR!", ["DOMINATING!"] = "DOMINATION!", ["UNSTOPPABLE!"] = "UNICORN STAMPEDE!",
		["WICKED SICK!"] = "OH-EM-GEE!", ["GODLIKE!"] = "SUPER STAR!", ["RETRIBUTION!"] = "BITCH SLAPPED!",
		["DOUBLE KILL!"] = "MACHOOO!", ["TRIPLE KILL!"] = "IT'S A THREE-WAY!", ["MULTI KILL!"] = "BIG BEAR!",
		["MEGA KILL!"] = "HOME WRECKER!", ["ULTRA KILL!!!"] = "FABULOUS!", ["MONSTER KILL!!!"] = "DIVA!",
		["LUDICROUS KILL!!!"] = "YAAAAY!", ["H O L Y  S H I T!!!"] = "CAN'T TOUCH THIS!",
	},
}
-- Godlike on every kill gets tiring: these packs rotate through a few clips instead
SPECIAL.TOP_ROTATION = {
	flamboyant = { { file = "godlike.ogg", text = "SUPER STAR!" }, { file = "monsterkill.ogg", text = "DIVA!" },
		{ file = "ultrakill.ogg", text = "FABULOUS!" } },
	zealot = { { file = "godlike.ogg", text = "GODLIKE!" },
		{ file = "godlike2.ogg", text = "GODLIKE!", taunt = "DEATH WARRANT ENFORCED!" },
		{ file = "godlike3.ogg", text = "GODLIKE!", taunt = "ABSOLUTION FOR THE SOULS OF THE WRETCHED!" } },
}
-- Voice packs that say their own lines: the usual callout, with the line under it (smaller, in white).
-- Ranks, specials and multikills. The log and chat keep the standard text.
SPECIAL.PACK_TAUNTS = {
	trailer = {
		["HEADSHOT!"] = "IT BEGINS.", ["FIRST BLOOD!"] = "THE FIRST OF MANY.", ["OWNAGE!"] = "ANOTHER ONE FALLS.",
		["KILLING SPREE!"] = "THE BODY COUNT RISES!", ["RAMPAGE!"] = "THEY RAN. THEY HID. NOTHING SURVIVES THE RAMPAGE!",
		["DOMINATING!"] = "THEY KNEEL. ALL OF THEM!", ["UNSTOPPABLE!"] = "THEY THOUGHT IT COULD BE STOPPED. THEY WERE WRONG!",
		["GODLIKE!"] = "MORTALS BLEED. GODS DON'T!", ["WICKED SICK!"] = "SOMEBODY STOP THIS!",
		["RETRIBUTION!"] = "THIS TIME, IT'S PERSONAL.",
		["DOUBLE KILL!"] = "TWO FOR ONE.", ["TRIPLE KILL!"] = "THREE BODIES. ONE SURVIVOR.",
		["MULTI KILL!"] = "THE BODIES PILE UP.", ["MEGA KILL!"] = "THEY FALL LIKE RAIN!", ["ULTRA KILL!!!"] = "MORE! MORE!",
		["MONSTER KILL!!!"] = "THIS SUMMER, FEAR HAS A NAME.", ["LUDICROUS KILL!!!"] = "THIS IS RIDICULOUS!",
	},
	zealot = {
		["HEADSHOT!"] = "ONE SHOT, ONE KILL!", ["FIRST BLOOD!"] = "MEET YOUR MAKER!",
		["KILLING SPREE!"] = "I AM BUT AN INSTRUMENT OF DEATH!", ["RAMPAGE!"] = "HIS JUSTICE IS SWIFT!",
		["DOMINATING!"] = "MADE IN HIS IMAGE, DESTROYED IN HIS NAME!", ["UNSTOPPABLE!"] = "THY WILL BE DONE!",
		["WICKED SICK!"] = "ATONEMENT AND FIERY WRATH!",
		["GODLIKE!"] = "AND THE ANGEL OF DEATH SPREAD HIS WINGS UPON THE BLAST!",
		["RETRIBUTION!"] = "SMOTE DOWN IN THE NAME OF VENGEANCE!", ["GRUDGE SETTLED!"] = "YOUR DAY OF JUDGEMENT IS AT HAND!",
		["NEMESIS SLAIN!"] = "VENGEANCE SHALL BE MINE!", ["BIG GAME HUNTER!"] = "DEPART AND EMBRACE THE AFTERLIFE!",
		["COMEBACK!"] = "IT WAS HIS WILL!",
		["DOUBLE KILL!"] = "AND HE TAKETH AWAY!", ["TRIPLE KILL!"] = "NOW IS THE TIME TO STRIKE!",
		["MULTI KILL!"] = "MY DELIVERANCE SHALL BE SWIFT!", ["MEGA KILL!"] = "SO MANY LOST SOULS!",
		["ULTRA KILL!!!"] = "LO, THAT I WALK IN THE VALLEY OF SHADOWS!",
		["MONSTER KILL!!!"] = "ALL WILL SING PRAISES OF THE MOST HIGH!",
		["LUDICROUS KILL!!!"] = "MANUFACTURING GOD'S LIKENESS IS A SIN!",
	},
	-- (Wicked Sick and Holy Shit take turns through a few lines: no taunt, so it never mismatches)
	nature = {
		["HEADSHOT!"] = "THE FIRST KILL OF THE DAY. CLEAN. EFFICIENT.", ["FIRST BLOOD!"] = "AND SO, THE HUNT BEGINS.",
		["OWNAGE!"] = "AND A SECOND. IT NEVER SAW THE TEETH COMING.",
		["KILLING SPREE!"] = "OBSERVE AS THE HUNTER PLAYS WITH ITS FOOD.", ["RAMPAGE!"] = "AND NOW, THE SLAUGHTER BEGINS.",
		["DOMINATING!"] = "THE HERD NO LONGER RUNS. THEY SIMPLY WAIT TO BE EATEN.",
		["UNSTOPPABLE!"] = "NATURE HAS NO ANSWER TO THIS BUTCHERY. NONE AT ALL.",
		["GODLIKE!"] = "TRULY, THE APEX PREDATOR. IT NO LONGER KILLS FOR FOOD. IT KILLS FOR JOY.",
		["RETRIBUTION!"] = "THE HUNTED RETURNS. AND IT REMEMBERS.",
		["GRUDGE SETTLED!"] = "OLD SCORES, SETTLED THE OLD-FASHIONED WAY.",
		["NEMESIS SLAIN!"] = "AFTER MANY DEFEATS, THE PREY FINALLY BITES BACK.",
		["BIG GAME HUNTER!"] = "A TINY CREATURE, FELLING A GIANT. REMARKABLE.",
		["COMEBACK!"] = "LEFT FOR DEAD. YET HERE IT IS, HUNTING AGAIN.",
		["DOUBLE KILL!"] = "TWO, IN A SINGLE POUNCE.", ["TRIPLE KILL!"] = "THREE. THE PACK IS THINNING.",
		["MULTI KILL!"] = "REMARKABLE. IT HUNTS IN BULK.", ["MEGA KILL!"] = "A FEEDING FRENZY! EXTRAORDINARY!",
		["ULTRA KILL!!!"] = "THIS IS NO LONGER HUNTING. THIS IS A MASSACRE!",
		["MONSTER KILL!!!"] = "GOOD HEAVENS, IT'S TAKING THEM ALL!", ["LUDICROUS KILL!!!"] = "THE FOOD CHAIN HAS COLLAPSED!",
	},
	-- (Wicked Sick and Holy Shit take turns through a few lines: no taunt, so it never mismatches)
	inquisitor = {
		["HEADSHOT!"] = "ONE HERETIC DOWN. THE LIGHT KEEPS COUNT.",
		["FIRST BLOOD!"] = "FIRST BLOOD. THE INQUISITION IS NOW IN SESSION.",
		["OWNAGE!"] = "ANOTHER SINNER KNEELS. PERMANENTLY.", ["KILLING SPREE!"] = "PURGE THEM, CHAMPION! EVERY LAST ONE!",
		["RAMPAGE!"] = "THE CLEANSING HAS BEGUN! LET THEM BURN!", ["DOMINATING!"] = "THEY RUN FROM SALVATION! HOW ADORABLE!",
		["UNSTOPPABLE!"] = "NO HERETIC SHALL BE SPARED! NOT ONE!",
		["GODLIKE!"] = "THE LIGHT FLOWS THROUGH YOU! YOU ARE ITS BLADE!",
		["RETRIBUTION!"] = "VENGEANCE IS A SACRAMENT. RECEIVE IT.",
		["GRUDGE SETTLED!"] = "I NEVER FORGET A HERETIC'S FACE.", ["NEMESIS SLAIN!"] = "AT LAST, THE GREAT HERETIC KNEELS!",
		["BIG GAME HUNTER!"] = "THE BIGGER THE HERETIC, THE BRIGHTER THE FIRE!",
		["COMEBACK!"] = "FALLEN, THEN RISEN. THE LIGHT IS NOT DONE WITH YOU.",
		-- (no multikill taunts: she says the callouts themselves)
	},
}
-- Moments only some packs have a line for (playSound returns false elsewhere, so the usual sound plays)
SPECIAL.comebackSound, SPECIAL.duelWinSound, SPECIAL.avengedSound = "comeback.ogg", "duelwin.ogg", "avenged.ogg"
-- Packs with a few clips for one sound, taken in turn (playSound): pack -> sound -> its clips
SPECIAL.ROTATION = {
	zealot = { ["humiliation.ogg"] = { "humiliation.ogg", "humiliation2.ogg", "humiliation3.ogg", "humiliation4.ogg", "humiliation5.ogg" } },
	trailer = {
		["humiliation.ogg"] = { "humiliation.ogg", "humiliation2.ogg" },
		["gank.ogg"] = { "gank.ogg", "gank2.ogg", "gank3.ogg" },
		["ganked.ogg"] = { "ganked.ogg", "ganked2.ogg" },
	},
	nature = {
		["humiliation.ogg"] = { "humiliation.ogg", "humiliation2.ogg", "humiliation3.ogg", "humiliation4.ogg" },
		["whickedsick.ogg"] = { "whickedsick.ogg", "whickedsick2.ogg", "whickedsick3.ogg" },
		["holyshit.ogg"] = { "holyshit.ogg", "holyshit2.ogg" },
		["gank.ogg"] = { "gank.ogg", "gank2.ogg", "gank3.ogg", "gank4.ogg", "gank5.ogg" },
	},
	inquisitor = {
		["humiliation.ogg"] = { "humiliation.ogg", "humiliation2.ogg", "humiliation3.ogg", "humiliation4.ogg" },
		["whickedsick.ogg"] = { "whickedsick.ogg", "whickedsick2.ogg", "whickedsick3.ogg" },
		["holyshit.ogg"] = { "holyshit.ogg", "holyshit2.ogg", "holyshit3.ogg", "holyshit4.ogg" },
		["gank.ogg"] = { "gank.ogg", "gank2.ogg", "gank3.ogg" },
	},
}
SPECIAL.turn = {} -- pack .. sound -> the clip it played last
SPECIAL.RAINBOW = { "ff3b30", "ff9500", "ffcc00", "34c759", "32ade6", "af52de" }

-- "BIG BEAR!" with every letter in the next rainbow colour
function SPECIAL.rainbow(text)
	local out, i = {}, 0
	for ch in text:gmatch(".") do
		if ch == " " then
			out[#out + 1] = ch
		else
			i = i % #SPECIAL.RAINBOW + 1
			out[#out + 1] = "|cff" .. SPECIAL.RAINBOW[i] .. ch .. "|r"
		end
	end
	return table.concat(out)
end

-- The rank a streak has reached (1 = none yet)
local function rankForStreak(count)
	local reached = 1
	for _, tier in ipairs(SPECIAL.TIERS) do
		if count >= tier.kills then reached = tier.rank end
	end
	return reached
end

-- Female, Sexy and Baby don't have every line. What they play instead, from their own pack:
-- the normal kill sound for First Blood, the streak's sound for Retribution, Humiliation for
-- Pancake and being ganked, Ownage for a gank, a near multikill for the ones they lack.
-- Headshot: none at all (SPECIAL.hasHeadshot), so the first kill of a streak is a plain kill;
-- the mapping is only for the odd fallback that asks for it.
do
	local function streakSound() return RANK_SOUNDS[rankForStreak(math.max(streak, 1))] end
	local function own()
		return { ["headshot.ogg"] = "ownage.ogg", ["firstblood.ogg"] = "ownage.ogg", ["retribution.ogg"] = streakSound,
			["pancake.ogg"] = "humiliation.ogg", ["ganked.ogg"] = "humiliation.ogg", ["gank.ogg"] = "ownage.ogg" }
	end
	SPECIAL.PACK_OWN = { female = own(), sexy = own(), baby = own() }
	SPECIAL.PACK_OWN.sexy["firstblood.ogg"] = nil -- (Sexy has its own First Blood)
	for _, t in pairs(SPECIAL.PACK_OWN) do t["triplekill.ogg"] = "multikill.ogg" end
	SPECIAL.PACK_OWN.baby["monsterkill.ogg"] = "ultrakill.ogg"
	-- The multikills can have a voice of their own (multivoice; "pack" = the voice pack)
	SPECIAL.MULTI_FILE = {}
	for _, f in ipairs(MULTI_SOUNDS) do SPECIAL.MULTI_FILE[f] = true end
	-- Retribution and Pancake can have a voice of their own too (nil = the voice pack)
	SPECIAL.OWN_VOICE = { ["retribution.ogg"] = "retributionvoice", ["pancake.ogg"] = "pancakevoice" }
	function SPECIAL.ownVoice(file)
		local key = SPECIAL.OWN_VOICE[file]
		local v = key and db.profile[key]
		if not v or v == "pack" or not PACK_FOLDER[v] then return nil end
		return v
	end
	function SPECIAL.multiPack()
		local v = db.profile.multivoice
		if not v or v == "pack" or not PACK_FOLDER[v] then return db.profile.soundpack end
		return v
	end
	-- Headshot only with a voice that has it
	function SPECIAL.hasHeadshot(pack)
		local own = SPECIAL.PACK_OWN[pack or db.profile.soundpack]
		return not (own and own["headshot.ogg"])
	end
end

-- The rank whose sound plays for this kill, or nil for no sound (Unreal Tournament style
-- between its steps)
local function soundRank(count)
	local profile = db.profile
	if profile.style == "ut" then
		if count == 1 then return 1 end
		if count % profile.utrank ~= 0 then return nil end
		local step = math.min(count / profile.utrank, #SPECIAL.TIERS)
		return SPECIAL.TIERS[step].rank
	end
	return rankForStreak(count)
end

-- ---------------------------------------------------------------------------------------------
-- On-screen effects
--   Plain text   up to three red lines (the "animated text" option off)
--   Fancy text   punches in, floats up and fades; its colour follows the streak rank
--   Sparkles     a burst of stars, chillies or confetti
--   Flash        a coloured glow around the screen edges on multikills and big streaks
-- Everything hangs off one anchor that can be dragged. One OnUpdate runs only while
-- something is moving.
-- ---------------------------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local STAR = "Interface\\Cooldown\\star4"
local CHILLI = MEDIA .. "Chilli"
local VIGNETTE = "Interface\\FullScreenTextures\\LowHealth"

local FONTS = {
	impact = { name = "Impact (combat text)", path = "Fonts\\SKURRI.TTF" },
	classic = { name = "Classic", path = "Fonts\\FRIZQT__.TTF" },
	narrow = { name = "Narrow", path = "Fonts\\ARIALN.TTF" },
	-- Bundled (Media\Fonts, licences beside them)
	bangers = { name = "Bangers", path = MEDIA .. "Fonts\\Bangers.ttf" },
	luckiest = { name = "Luckiest Guy", path = MEDIA .. "Fonts\\LuckiestGuy.ttf" },
	anton = { name = "Anton", path = MEDIA .. "Fonts\\Anton.ttf" },
	bebas = { name = "Bebas Neue", path = MEDIA .. "Fonts\\BebasNeue.ttf" },
	russo = { name = "Russo One", path = MEDIA .. "Fonts\\RussoOne.ttf" },
	blackops = { name = "Black Ops One", path = MEDIA .. "Fonts\\BlackOpsOne.ttf" },
	marker = { name = "Permanent Marker", path = MEDIA .. "Fonts\\PermanentMarker.ttf" },
	teko = { name = "Teko", path = MEDIA .. "Fonts\\Teko.ttf" },
	grandstander = { name = "Grandstander", path = MEDIA .. "Fonts\\Grandstander.ttf" },
	orbitron = { name = "Orbitron", path = MEDIA .. "Fonts\\Orbitron.ttf" },
	pressstart = { name = "Press Start 2P", path = MEDIA .. "Fonts\\PressStart2P.ttf" },
	-- Not ours to ship: offered when Daylight UI is installed (it includes Expressway)
	expressway = { name = "Expressway (Daylight UI)", path = "Interface\\AddOns\\DaylightUI\\Media\\fonts\\ExpresswayFree.ttf",
		needs = "DaylightUI" },
}
local FONT_NAMES = {}
for key, font in pairs(FONTS) do FONT_NAMES[key] = font.name end

-- The font picker: the built-in fonts plus every font other addons share through
-- LibSharedMedia (SharedMedia, ElvUI, Details...), keyed "lsm:<name>". None is bundled.
function SPECIAL.fontChoices()
	local choices = {}
	for key, name in pairs(FONT_NAMES) do
		if SPECIAL.fontAvailable(key) then choices[key] = name end
	end
	local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
	if lsm then
		local ok, names = pcall(lsm.List, lsm, "font")
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do
				if type(name) == "string" then choices["lsm:" .. name] = name .. " (SharedMedia)" end
			end
		end
	end
	return choices
end

-- A font that comes from another addon is only there while that addon is installed
function SPECIAL.fontAvailable(key)
	local f = FONTS[key]
	if not f or not f.needs then return f ~= nil end
	local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded)
	local ok, result = pcall(loaded, f.needs)
	return ok and result and true or false
end

-- The file for a font key, or nil (unknown, or its addon is gone: the standard font stays)
function SPECIAL.fontPath(key)
	if FONTS[key] then return SPECIAL.fontAvailable(key) and FONTS[key].path or nil end
	local name = type(key) == "string" and strmatch(key, "^lsm:(.+)$")
	local lsm = name and LibStub and LibStub("LibSharedMedia-3.0", true)
	if not lsm then return nil end
	local ok, path = pcall(lsm.Fetch, lsm, "font", name, true)
	return ok and type(path) == "string" and path or nil
end

local RANK_COLORS = {
	{ 1, 0.85, 0.3 },  -- Ownage: gold
	{ 1, 0.6, 0.15 },  -- Killing Spree: orange
	{ 1, 0.35, 0.1 },  -- Rampage: red-orange
	{ 1, 0.12, 0.12 }, -- Dominating: red
	{ 1, 0.25, 0.65 }, -- Unstoppable: pink
	{ 0.75, 0.35, 1 }, -- level 6, Wicked Sick: purple
	{ 0.3, 0.9, 1 },   -- level 7, Godlike (the top): cyan
}
local MULTI_COLOR = { 1, 0.85, 0.2 }
local DEATH_COLOR = { 0.6, 0.65, 0.75 }
local OTHER_COLOR = { 0.55, 0.8, 1 }
local CONFETTI_COLORS = { { 1, 0.25, 0.25 }, { 1, 0.75, 0.2 }, { 0.3, 0.9, 0.4 }, { 0.3, 0.6, 1 }, { 0.85, 0.4, 1 } }

local function fxConfig() return db.profile.fx end
-- Snoozed: nothing on screen either (text, effects, popups); chat lines still come. Previews and
-- tests (SPECIAL.showAnyway) show anyway.
function SPECIAL.quietScreen()
	return not SPECIAL.showAnyway and (db.global.snoozeUntil or 0) > time()
end
-- Run fn with the screen allowed while snoozed (a preview or a test the player asked for)
function SPECIAL.anyway(fn)
	return function(...)
		local was = SPECIAL.showAnyway
		SPECIAL.showAnyway = true
		local results = { pcall(fn, ...) }
		SPECIAL.showAnyway = was
		if not results[1] then error(results[2], 0) end
		return unpack(results, 2)
	end
end

local function clamp01(x)
	if x < 0 then return 0 elseif x > 1 then return 1 end
	return x
end

-- Overshoots a little before settling: the "punch"
local function easeOutBack(x)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- Anchor ------------------------------------------------------------------------------------
local anchor = CreateFrame("Frame", "SpicyKillStreaksAnchor", UIParent)
anchor:SetSize(320, 44)
anchor:SetFrameStrata("HIGH")
anchor:SetClampedToScreen(true)
anchor:SetMovable(true)
anchor:RegisterForDrag("LeftButton")
anchor:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
local anchorBox = anchor:CreateTexture(nil, "BACKGROUND")
anchorBox:SetAllPoints()
anchorBox:SetColorTexture(1, 0.35, 0.15, 0.35)
anchorBox:Hide()
local anchorLabel = anchor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
anchorLabel:SetPoint("CENTER")
anchorLabel:SetText(TITLE .. ": drag me")
anchorLabel:Hide()
local anchorUnlocked = false

local function placeAnchor()
	local cfg = fxConfig()
	anchor:ClearAllPoints()
	anchor:SetPoint("CENTER", UIParent, "CENTER", cfg.x, cfg.y)
end

local function setAnchorUnlocked(unlocked)
	anchorUnlocked = unlocked and true or false
	anchor:EnableMouse(anchorUnlocked)
	anchorBox:SetShown(anchorUnlocked)
	anchorLabel:SetShown(anchorUnlocked)
end

anchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
anchor:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local x, y = self:GetCenter()
	local ux, uy = UIParent:GetCenter()
	local cfg = fxConfig()
	cfg.x, cfg.y = floor(x - ux + 0.5), floor(y - uy + 0.5)
	placeAnchor()
end)

-- Animation driver --------------------------------------------------------------------------
-- Each running effect has update(self, t, dt) -> true while it is still going, and finish(self).
local driver = CreateFrame("Frame")
driver:Hide()
local running = {}

local function startEffect(effect)
	effect.t = 0
	running[#running + 1] = effect
	driver:Show()
end

driver:SetScript("OnUpdate", function(self, elapsed)
	for i = #running, 1, -1 do
		local effect = running[i]
		effect.t = effect.t + elapsed
		local ok, alive = pcall(effect.update, effect, effect.t, elapsed)
		if not ok or not alive then
			pcall(effect.finish, effect)
			table.remove(running, i)
		end
	end
	if #running == 0 then self:Hide() end
end)

-- Fancy text --------------------------------------------------------------------------------
local TEXT_STYLES = {
	kill  = { size = 26, punch = 2.2, life = 2.4 },
	rank  = { size = 36, punch = 3.0, life = 3.0 },
	multi = { size = 42, punch = 3.2, life = 3.2, pulse = true },
	death = { size = 26, punch = 1, life = 2.6, sink = true },
	other = { size = 20, punch = 1.6, life = 2.4 },
	taunt = { size = 22, punch = 1.8, life = 3.0 }, -- a voice pack's own words (Zealot): white, under the callout
	kudos = { size = 18, punch = 1.3, life = 2.2 }, -- a kudos a friend sent us: visible, not spicy
	done = { size = 34, punch = 2.6, life = 3.0 },  -- CHALLENGE COMPLETE! (green)
	note = { size = 15, punch = 1.2, life = 2.8 },  -- a small line in blue: a friend finished a challenge
	assist = { size = 28, punch = 2.0, life = 2.4 }, -- ASSIST! (steel blue): an enemy we fought died, not our killing blow
}
SPECIAL.ASSIST_COLOR = { 0.55, 0.8, 1 }
SPECIAL.DONE_COLOR = { 0.35, 1, 0.48 }
SPECIAL.KUDOS_COLOR = { 1, 0.82, 0.3 }
SPECIAL.TAUNT_COLOR = { 1, 1, 1 } -- a pack's taunt, white under the coloured callout
-- Kudos stack: the nth kudos for the same kill is a bit bigger, punchier and warmer than the last
-- (gold towards spicy orange), pulsing from the 4th. Capped at the 8th.
-- An assist landing while the last ASSIST! is still on screen punches harder, and a little bigger,
-- each time (n: how many in that run)
function SPECIAL.assistStyle(n)
	n = math.min(math.max(math.floor(tonumber(n) or 1), 1), 6)
	local base = TEXT_STYLES.assist
	return { size = base.size * (1 + 0.08 * (n - 1)), punch = base.punch + 0.45 * (n - 1), life = base.life }
end

function SPECIAL.kudosStyle(n)
	n = math.min(math.max(math.floor(tonumber(n) or 1), 1), 8)
	local base = TEXT_STYLES.kudos
	local heat = math.min((n - 1) / 5, 1)
	local gold, hot = SPECIAL.KUDOS_COLOR, { 1, 0.42, 0.16 }
	local color = {}
	for i = 1, 3 do color[i] = gold[i] + (hot[i] - gold[i]) * heat end
	return { size = base.size * (1 + 0.12 * (n - 1)), punch = base.punch + 0.25 * (n - 1),
		life = base.life + 0.15 * (n - 1), pulse = n >= 4 }, color, n
end
local LINE_GAP = 6
local MAX_LINES = 5
local textPool, liveTexts = {}, {}

local function setFont(fontString, size)
	fontString:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "THICKOUTLINE")
	local path = SPECIAL.fontPath(fxConfig().font)
	-- A font the client lacks leaves the standard font in place
	if path then pcall(fontString.SetFont, fontString, path, size, "THICKOUTLINE") end
end

-- The callouts in the Modern style's own look (UI.lua ui.calloutLook: nil for Classic WoW, the
-- Original, or with "Match my style" off): its font, colours and shadow, and what goes behind the
-- line (a glow, rules above and below, a label strip, a soft shade). holder: the frame that scales,
-- fs its font string. Returns the colour the line ends up in (for its pulse), or nil.
function SPECIAL.dressCallout(holder, fs, text, kind, color, size)
	local look = SPECIAL.ns.ui and SPECIAL.ns.ui.calloutLook and SPECIAL.ns.ui.calloutLook()
	local d = holder.calloutDeco
	if d then for _, t in pairs(d) do t:Hide() end end
	if not look then
		fs:SetShadowOffset(2, -2)
		fs:SetShadowColor(0, 0, 0, 0.9)
		return nil
	end
	local headline = SPECIAL.HEADLINE[kind] and true or false
	local part = headline and look.head or look.line
	local s = size * (look.scale or 1)
	if look.font then pcall(fs.SetFont, fs, look.font, s, part.flags or look.flags or "OUTLINE") end
	if part.prefix then text = part.prefix .. text end
	if look.upper then text = SPECIAL.ns.ui.upper and SPECIAL.ns.ui.upper(text) or text end
	fs:SetText(text)
	local c = part.color or color
	if part.ramp and SPECIAL.LEVEL then
		-- (the headline climbs through the style's own colours with the streak)
		local r = part.ramp
		local i = math.min(#r, math.max(1, SPECIAL.rampAt or 1))
		c = r[i]
	end
	if kind == "death" and look.death then c = look.death end
	fs:SetTextColor(c[1], c[2], c[3])
	local sh = part.shadow or look.shadow or { 2, -2, 0, 0, 0, 0.9 }
	fs:SetShadowOffset(sh[1], sh[2])
	fs:SetShadowColor(sh[3], sh[4], sh[5], sh[6] or 1)
	local deco = part.deco
	if deco then
		if not d then
			d = {}
			d.glow = holder:CreateTexture(nil, "BACKGROUND")
			d.glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\Heat\\glow")
			d.top = holder:CreateTexture(nil, "ARTWORK")
			d.bottom = holder:CreateTexture(nil, "ARTWORK")
			d.strip = holder:CreateTexture(nil, "BORDER")
			holder.calloutDeco = d
		end
		local w = math.max(40, (fs:GetStringWidth() or 200))
		local col = part.decoColor or c
		if deco == "glow" or deco == "shade" then
			d.glow:SetBlendMode(deco == "glow" and "ADD" or "BLEND")
			d.glow:SetVertexColor(col[1], col[2], col[3], part.decoAlpha or 0.6)
			d.glow:ClearAllPoints()
			d.glow:SetPoint("CENTER", fs, "CENTER", 0, 0)
			d.glow:SetSize(w * 1.5 + 40, s * 2.6)
			d.glow:Show()
		elseif deco == "rules" then
			for i, t in ipairs({ d.top, d.bottom }) do
				t:SetColorTexture(col[1], col[2], col[3], part.decoAlpha or 0.9)
				t:ClearAllPoints()
				t:SetSize(w + 40, part.ruleH or 2)
				t:SetPoint(i == 1 and "BOTTOM" or "TOP", fs, i == 1 and "TOP" or "BOTTOM", 0, i == 1 and 6 or -6)
				t:Show()
			end
		elseif deco == "strip" then
			d.strip:SetColorTexture(col[1], col[2], col[3], 1)
			d.strip:ClearAllPoints()
			d.strip:SetSize(w + 22, s + 10)
			d.strip:SetPoint("CENTER", fs, "CENTER", 0, 0)
			d.strip:Show()
		end
	end
	return c
end
-- Sparkles in the style's colours, and no screen-edge flash in a style that keeps the world in view
function SPECIAL.sparkColor(color)
	local look = SPECIAL.ns.ui and SPECIAL.ns.ui.calloutLook and SPECIAL.ns.ui.calloutLook()
	if look and look.spark then return look.spark[math.random(#look.spark)] end
	return color
end
function SPECIAL.quietFlash()
	local look = SPECIAL.ns.ui and SPECIAL.ns.ui.calloutLook and SPECIAL.ns.ui.calloutLook()
	return look and look.quiet or false
end
-- (the big lines: they get the style's headline look; the rest its line look)
SPECIAL.HEADLINE = { rank = true, multi = true, done = true, assist = true, death = true }

local function acquireTextHolder()
	local holder = table.remove(textPool)
	if not holder then
		holder = CreateFrame("Frame", nil, anchor)
		holder:SetSize(1200, 80)
		holder.text = holder:CreateFontString(nil, "OVERLAY")
		holder.text:SetPoint("CENTER")
		holder.text:SetShadowOffset(2, -2)
		holder.text:SetShadowColor(0, 0, 0, 0.9)
	end
	holder:SetFrameLevel(anchor:GetFrameLevel() + 5)
	holder:Show()
	return holder
end

local function fancyText(text, kind, level)
	local style = TEXT_STYLES[kind] or TEXT_STYLES.kill
	if kind == "rank" or kind == "kill" or kind == "taunt" then level = SPECIAL.LEVEL[level] or level end
	local color = (kind == "multi" and MULTI_COLOR) or (kind == "death" and DEATH_COLOR)
		or ((kind == "other" or kind == "note") and OTHER_COLOR) or (kind == "taunt" and SPECIAL.TAUNT_COLOR)
		or (kind == "done" and SPECIAL.DONE_COLOR) or (kind == "assist" and SPECIAL.ASSIST_COLOR)
		or RANK_COLORS[level or 1] or RANK_COLORS[1]
	if kind == "kudos" then style, color = SPECIAL.kudosStyle(level) end
	if kind == "assist" then style = SPECIAL.assistStyle(level) end
	local size = style.size * fxConfig().scale
	local holder = acquireTextHolder()
	setFont(holder.text, size)
	holder.text:SetText(text)
	holder.text:SetTextColor(color[1], color[2], color[3])
	SPECIAL.rampAt = (kind == "multi" and 7) or (type(level) == "number" and level) or 1
	color = SPECIAL.dressCallout(holder, holder.text, text, kind, color, size) or color

	-- New lines appear at the anchor and push the ones already showing up
	for _, other in ipairs(liveTexts) do other.lift = other.lift + size + LINE_GAP end
	-- Too many at once: hurry the oldest out
	if #liveTexts >= MAX_LINES then
		local oldest = liveTexts[1]
		oldest.t = math.max(oldest.t or 0, oldest.style.life - 0.25)
	end

	local effect = { holder = holder, style = style, color = color, lift = 0, liftNow = 0 }
	liveTexts[#liveTexts + 1] = effect

	function effect:update(t, dt)
		local s = self.style
		if t >= s.life then return false end
		self.liftNow = self.liftNow + (self.lift - self.liftNow) * clamp01(dt * 12)
		local scale, alpha = 1, 1
		local punchTime = 0.35
		if t < punchTime then
			local x = t / punchTime
			scale = s.punch + (1 - s.punch) * easeOutBack(x)
			alpha = clamp01(x * 3)
		end
		local fadeTime = 0.7
		if t > s.life - fadeTime then alpha = clamp01((s.life - t) / fadeTime) end
		-- Scrolls slowly up (or down for deaths) the whole time
		local drift = (s.sink and -40 or 45) * (t / s.life)
		if s.pulse then
			local p = (0.5 + 0.5 * math.sin(t * 14)) * 0.6
			local c = self.color
			self.holder.text:SetTextColor(c[1] + (1 - c[1]) * p, c[2] + (1 - c[2]) * p, c[3] + (1 - c[3]) * p)
		end
		if scale < 0.05 then scale = 0.05 end
		self.holder:SetScale(scale)
		self.holder:SetAlpha(alpha)
		self.holder:ClearAllPoints()
		-- Offsets are in the holder's own (scaled) units
		self.holder:SetPoint("CENTER", anchor, "CENTER", 0, (self.liftNow + drift) / scale)
		return true
	end

	function effect:finish()
		self.holder:Hide()
		textPool[#textPool + 1] = self.holder
		for i, live in ipairs(liveTexts) do
			if live == self then
				table.remove(liveTexts, i)
				break
			end
		end
	end

	effect:update(0, 0)
	startEffect(effect)
end

-- Sparkles ----------------------------------------------------------------------------------
local sparkLayer = CreateFrame("Frame", nil, anchor)
sparkLayer:SetAllPoints()
sparkLayer:SetFrameLevel(anchor:GetFrameLevel() + 2) -- under the text
local sparkPool = {}

local function acquireSpark()
	return table.remove(sparkPool) or sparkLayer:CreateTexture(nil, "ARTWORK")
end

local function releaseSpark(texture)
	texture:Hide()
	sparkPool[#sparkPool + 1] = texture
end

local function pickShape(style)
	if style ~= "mix" then return style end
	local roll = math.random(5)
	if roll <= 3 then return "star" elseif roll == 4 then return "chilli" end
	return "confetti"
end

local function dressSpark(texture, shape, color)
	texture:SetTexCoord(0, 1, 0, 1)
	if shape == "chilli" then
		texture:SetTexture(CHILLI)
		texture:SetBlendMode("BLEND")
		texture:SetVertexColor(1, 1, 1, 1)
	elseif shape == "confetti" then
		texture:SetTexture(WHITE)
		texture:SetBlendMode("BLEND")
		local c = CONFETTI_COLORS[math.random(#CONFETTI_COLORS)]
		texture:SetVertexColor(c[1], c[2], c[3], 1)
	else
		texture:SetTexture(STAR)
		texture:SetBlendMode("ADD")
		-- Half the stars in the rank colour, half nearly white
		local w = math.random() < 0.5 and 0.7 or 0
		texture:SetVertexColor(color[1] + (1 - color[1]) * w, color[2] + (1 - color[2]) * w, color[3] + (1 - color[3]) * w, 1)
	end
end

-- splash: a fountain of big chillies thrown up from below the middle (a chilli kudos), whatever the
-- sparkle style
local function sparkleBurst(color, amount, withFlare, splash)
	color = SPECIAL.sparkColor and SPECIAL.sparkColor(color) or color
	local scale = fxConfig().scale
	local count = math.min(math.floor(amount + 0.5), 120)
	if count < 1 then return end
	local style = splash and "chilli" or fxConfig().sparklestyle

	local sparks = {}
	for i = 1, count do
		local shape = pickShape(style)
		local texture = acquireSpark()
		texture:Hide()
		dressSpark(texture, shape, color)
		local angle = math.random() * 2 * math.pi
		local speed = (90 + math.random() * 260) * scale
		local size
		if shape == "chilli" then size = 18 + math.random() * 8
		elseif shape == "confetti" then size = 7 + math.random() * 5
		else size = 14 + math.random() * 14 end
		sparks[i] = {
			texture = texture, shape = shape,
			x0 = (math.random() - 0.5) * 160 * scale,
			y0 = (math.random() - 0.5) * 20 * scale,
			vx = math.cos(angle) * speed,
			vy = math.sin(angle) * speed * 0.8 + 140 * scale,
			gravity = (shape == "confetti" and -200 or -520) * scale,
			life = 0.8 + math.random() * 0.8,
			size = size * scale,
			rot = math.random() * 6.28,
			spin = (math.random() - 0.5) * 12,
			delay = math.random() * 0.12,
		}
		if splash then
			-- up in a cone either side of straight up, then falling back down in an arc
			local s, up = sparks[i], math.pi / 2 + (math.random() - 0.5) * 1.9
			local throw = (300 + math.random() * 220) * scale
			s.x0, s.y0 = (math.random() - 0.5) * 40 * scale, -40 * scale
			s.vx, s.vy = math.cos(up) * throw, math.sin(up) * throw
			s.gravity = -600 * scale
			s.size = (26 + math.random() * 16) * scale
			s.life = 1.1 + math.random() * 0.6
			s.spin = (math.random() - 0.5) * 8
			s.delay = math.random() * 0.25
		end
	end

	-- One big star flaring out at the centre for the big moments
	local flare
	if withFlare then
		flare = acquireSpark()
		dressSpark(flare, "star", color)
		flare:ClearAllPoints()
		flare:SetPoint("CENTER", sparkLayer, "CENTER", 0, 0)
	end

	local effect = {}
	function effect:update(t)
		local alive = false
		for _, s in ipairs(sparks) do
			local lt = t - s.delay
			local texture = s.texture
			if lt < 0 then
				alive = true
			elseif lt < s.life then
				alive = true
				local x = s.x0 + s.vx * lt
				local y = s.y0 + s.vy * lt + 0.5 * s.gravity * lt * lt
				local width, height = s.size, s.size
				if s.shape == "confetti" then
					-- Flutters side to side and flips over as it falls
					x = x + math.sin(lt * 9 + s.rot) * 12 * scale
					height = math.max(1, s.size * 0.6 * math.abs(math.sin(lt * 10 + s.rot)))
				elseif s.shape == "star" then
					local twinkle = 0.75 + 0.25 * math.sin(lt * 25 + s.rot)
					width, height = width * twinkle, height * twinkle
				end
				texture:ClearAllPoints()
				texture:SetPoint("CENTER", sparkLayer, "CENTER", x, y)
				texture:SetSize(width, height)
				texture:SetAlpha(1 - (lt / s.life) ^ 2)
				if texture.SetRotation then texture:SetRotation(s.rot + s.spin * lt) end
				texture:Show()
			elseif texture:IsShown() then
				texture:Hide()
			end
		end
		if flare then
			local life = 0.45
			if t < life then
				alive = true
				local x = t / life
				local size = (40 + 260 * x) * scale
				flare:SetSize(size, size)
				flare:SetAlpha(1 - x)
				flare:Show()
			else
				flare:Hide()
			end
		end
		return alive
	end
	function effect:finish()
		for _, s in ipairs(sparks) do releaseSpark(s.texture) end
		if flare then releaseSpark(flare) end
	end
	startEffect(effect)
end

-- Screen flash ------------------------------------------------------------------------------
local flashFrame = CreateFrame("Frame", nil, UIParent)
flashFrame:SetAllPoints(UIParent)
flashFrame:SetFrameStrata("BACKGROUND")
flashFrame:Hide()
local flashTexture = flashFrame:CreateTexture(nil, "BACKGROUND")
flashTexture:SetAllPoints()
flashTexture:SetTexture(VIGNETTE)
flashTexture:SetBlendMode("ADD")
flashTexture:SetDesaturated(true)
local flashEffect

local function screenFlash(color)
	if SPECIAL.quietFlash and SPECIAL.quietFlash() then return end -- (a style that keeps the world in view)
	flashTexture:SetVertexColor(color[1], color[2], color[3])
	if flashEffect then
		flashEffect.t = 0 -- already flashing: start over
		return
	end
	flashEffect = {}
	function flashEffect:update(t)
		local life = 0.9
		if t >= life then return false end
		local rise = 0.08
		local alpha = t < rise and (t / rise) or (1 - (t - rise) / (life - rise))
		flashFrame:SetAlpha(alpha * 0.8)
		return true
	end
	function flashEffect:finish()
		flashFrame:Hide()
		flashEffect = nil
	end
	flashFrame:SetAlpha(0)
	flashFrame:Show()
	startEffect(flashEffect)
end

-- Sparkles and flash for a kill. kind: "kill" | "rank" | "multi" | "other" | "kudos" | "chilli" (a chilli
-- kudos) | "combo" (a team combo); level: rank or multikill number (kudos: how many for the same kill;
-- combo: its kills)
local function celebrate(kind, level)
	if SPECIAL.quietScreen() then return end
	local cfg = fxConfig()
	level = level or 1
	if kind == "rank" or kind == "kill" then level = SPECIAL.LEVEL[level] or level end
	local color = (kind == "multi" and MULTI_COLOR) or (kind == "other" and OTHER_COLOR) or RANK_COLORS[level] or RANK_COLORS[1]
	if kind == "kudos" then
		-- A small burst from the 2nd kudos for the same kill, a little bigger with each (no flash)
		local _, kudosColor, n = SPECIAL.kudosStyle(level)
		if cfg.sparkles and n >= 2 then sparkleBurst(kudosColor, cfg.sparklecount * math.min(0.08 * n, 0.6), false) end
		return
	end
	if kind == "combo" then
		-- A team combo (Combo.lua): a burst in the combo's colour, bigger as it climbs; the edges flash from x4
		local combo = SPECIAL.ns.combo
		local c = combo and combo.tier(level).color or MULTI_COLOR
		if cfg.sparkles then sparkleBurst(c, cfg.sparklecount * math.min(0.3 + 0.12 * level, 1.3), level >= 3) end
		if cfg.flash and level >= 4 then screenFlash(c) end
		return
	end
	if kind == "chilli" then
		-- A chilli kudos: chillies splash out with a red flare, a few more with each kudos (no flash)
		if cfg.sparkles then
			sparkleBurst({ 1, 0.3, 0.15 }, math.max(cfg.sparklecount * math.min(0.45 + 0.05 * level, 0.7), 8), true, true)
		end
		return
	end
	if cfg.sparkles then
		local factor
		if kind == "multi" then factor = 1 + 0.2 * level
		elseif kind == "rank" then factor = 0.8 + 0.1 * level
		elseif kind == "other" then factor = 0.25
		else factor = 0.45 end
		sparkleBurst(color, cfg.sparklecount * factor, kind == "multi" or kind == "rank")
	end
	if cfg.flash and (kind == "multi" or (kind == "rank" and level >= 3)) then
		screenFlash(color)
	end
end

-- Plain text --------------------------------------------------------------------------------
local banner = CreateFrame("Frame", "SpicyKillStreaksBanner", anchor)
banner:SetSize(900, 120)
banner:SetPoint("TOP", anchor, "CENTER", 0, 20)
banner:SetFrameStrata("HIGH")
banner:Hide()
local bannerText = banner:CreateFontString(nil, "OVERLAY")
bannerText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 26, "OUTLINE")
bannerText:SetPoint("TOP", banner, "TOP", 0, 0)
bannerText:SetTextColor(1, 0.2, 0.1)
bannerText:SetJustifyH("CENTER")

local BANNER_SECONDS = 3.5
local bannerLines = {}

local function refreshBanner()
	local now = GetTime()
	for i = #bannerLines, 1, -1 do
		if bannerLines[i].expires <= now then table.remove(bannerLines, i) end
	end
	if #bannerLines == 0 then
		banner:Hide()
		return
	end
	local texts = {}
	for i, line in ipairs(bannerLines) do texts[i] = line.text end
	bannerText:SetText(table.concat(texts, "\n"))
	banner:Show()
end

local function showBanner(text)
	bannerLines[#bannerLines + 1] = { text = text, expires = GetTime() + BANNER_SECONDS }
	while #bannerLines > 3 do table.remove(bannerLines, 1) end
	refreshBanner()
	C_Timer.After(BANNER_SECONDS + 0.1, refreshBanner)
end

-- Several things at once (a kill, a multikill, a record, a challenge) cascade in. Lines that come
-- in the same moment are collected and shown CASCADE seconds apart: the voiced callout first (it
-- goes with the announcer's line, which plays straight away), with its taunt and the "you killed X"
-- line, then the rest in order. opts: lead (the voiced callout), onShow (runs when the line shows).
SPECIAL.CASCADE = 0.3
SPECIAL.cascadeAt = 0 -- when the last line shows (or will)
function SPECIAL.cascadeFlush()
	local burst = SPECIAL.burst
	SPECIAL.burst = nil
	if not burst then return end
	-- First together: the voiced callout, its taunt and the "you killed X" line (in the order they came)
	local lead
	for i, line in ipairs(burst) do
		if line.lead then
			lead = line
			line.first = true
			local taunt = burst[i + 1]
			if taunt and taunt.kind == "taunt" then taunt.first = true end
			break
		end
	end
	for _, line in ipairs(burst) do if line.kind == "kill" then line.first = true end end
	local now = GetTime()
	-- With a voiced callout they show now; otherwise after the lines still cascading in
	local at = lead and now or math.max(now, SPECIAL.cascadeAt + SPECIAL.CASCADE)
	local function show(line)
		if at > now then C_Timer.After(at - now, line.show) else line.show() end
	end
	local any = false
	for _, line in ipairs(burst) do if line.first then show(line) any = true end end
	for _, line in ipairs(burst) do
		if not line.first then
			if any then at = at + SPECIAL.CASCADE end
			show(line)
			any = true
		end
	end
	SPECIAL.cascadeAt = at
end

-- Text on screen in the chosen style. kind: "kill" | "rank" | "multi" | "death" | "other"
local function showText(text, kind, level, opts)
	if SPECIAL.quietScreen() then return end
	local function show()
		if fxConfig().fancytext then
			fancyText(text, kind, level)
		else
			showBanner(text)
		end
		if opts and opts.onShow then opts.onShow() end
	end
	if SPECIAL.CASCADE <= 0 then return show() end
	if not SPECIAL.burst then
		SPECIAL.burst = {}
		C_Timer.After(0, SPECIAL.cascadeFlush)
	end
	local burst = SPECIAL.burst
	burst[#burst + 1] = { kind = kind, lead = opts and opts.lead, show = show }
end

-- A callout on screen: a pack's own words in rainbow letters (SPECIAL.PACK_TEXT), or the usual
-- callout with the pack's taunt under it, smaller and white (SPECIAL.PACK_TAUNTS). taunt: the words,
-- if not the usual ones
function SPECIAL.screenCallout(text, kind, level, taunt)
	local pack = kind == "multi" and SPECIAL.multiPack() or db.profile.soundpack
	local packText = (kind == "rank" or kind == "multi") and SPECIAL.PACK_TEXT[pack]
	-- (a rank or multikill callout goes with the announcer's line: it leads a cascade)
	local lead = (kind == "rank" or kind == "multi") and { lead = true } or nil
	if packText then return showText(SPECIAL.rainbow(packText[text] or text), kind, level, lead) end
	local taunts = (kind == "rank" or kind == "multi") and SPECIAL.PACK_TAUNTS[pack]
	taunt = taunts and (taunt or taunts[text])
	if taunt then
		-- the callout first, so the taunt (pushing it up) sits under it
		showText(text, kind, level, lead)
		showText(taunt, "taunt", level)
	else
		showText(text, kind, level, lead)
	end
end

-- One line of news: the log, the chat window and the screen
-- chatText: what chat says instead, if different (a kill line with the streak added)
local function announce(text, kind, level, taunt, chatText)
	-- A pack with its own words says them in the log and chat too (rainbow in chat)
	local packText = (kind == "rank" or kind == "multi")
		and SPECIAL.PACK_TEXT[kind == "multi" and SPECIAL.multiPack() or db.profile.soundpack]
	local logged = packText and packText[text] or text
	if not testing then
		table.insert(db.profile.log, 1, "[" .. date("%m/%d %H:%M:%S") .. "] " .. logged)
		while #db.profile.log > LOG_LIMIT do table.remove(db.profile.log) end
	end
	if db.profile.dochat then chat(packText and SPECIAL.rainbow(logged) or chatText or text) end
	if db.profile.doscreen then SPECIAL.screenCallout(text, kind, level, taunt) end
end

-- Effect previews: the effects and sounds only, no log, chat or stats
local function preview(what)
	if what == "kill" then
		showText((playerName or "You") .. " killed Test-Victim!", "kill", 1)
		playSound(RANK_SOUNDS[1])
		celebrate("kill", 1)
	elseif what == "rank" then
		showText(strupper(RANK_NAMES[3]) .. "!", "rank", 3)
		playSound(RANK_SOUNDS[3])
		celebrate("rank", 3)
	elseif what == "multi" then
		showText(MULTI_TEXTS[3], "multi", 3)
		playSound(MULTI_SOUNDS[3])
		celebrate("multi", 3)
	elseif what == "big" then
		showText((playerName or "You") .. " killed Test-Victim!", "kill", 7)
		showText(strupper(RANK_NAMES[6]) .. "!", "rank", 6)
		showText(MULTI_TEXTS[#MULTI_TEXTS], "multi", #MULTI_TEXTS)
		playSound(MULTI_SOUNDS[#MULTI_SOUNDS])
		celebrate("multi", #MULTI_TEXTS)
	elseif what == "death" then
		showText("You were killed by Test-Killer.", "death")
		playHumiliation()
	elseif what == "other" then
		showText("Friend-Name (10) killed Test-Victim (12)! (3 streak)", "other")
		celebrate("other")
	end
end
preview = SPECIAL.anyway(preview) -- (shows even while snoozed)

-- The settings window's "Show in game": the live preview's sample (UI.lua SAMPLES), for real
function SPECIAL.previewSample(sample)
	if sample.grey then
		showText(sample.small .. " " .. sample.text, "death")
	else
		local kind, level = sample.multi and "multi" or "rank", sample.multi and 2 or sample.level
		showText(sample.small, "kill", sample.level or 1)
		SPECIAL.screenCallout(sample.text, kind, level)
		celebrate(kind, level)
	end
	SPECIAL.playForced(sample.sound)
end
SPECIAL.previewSample = SPECIAL.anyway(SPECIAL.previewSample)

-- ---------------------------------------------------------------------------------------------
-- Kills and deaths
-- ---------------------------------------------------------------------------------------------
local function count(list, name)
	local entry = list[name]
	if not entry then
		entry = { count = 0 }
		list[name] = entry
	end
	entry.count = entry.count + 1
	entry.last = date("%m/%d/%y %H:%M:%S")
	return entry.count
end

local syncSendKill, syncSendDeath -- defined in the sync section below

-- Levels of the units we have seen, by plain lower-case name, so a kill or death can say
-- "Hogger (11)". Filled from the target, mouseover, focus and nameplates; the game may hide
-- them in some content, and then there is simply no level.
-- (One table: Lua 5.1 allows only 200 locals at the top of a file.)
local Levels = { byName = {}, players = {}, seenAt = {}, count = 0 }

-- The first name only: WoW Forever characters have a family name, which UnitName leaves out
-- ("Xc") but kills and addon messages include ("Xc Bnm"). Before 1.13.5 the two never matched.
function Levels.key(name)
	if not usableString(name) then return nil end
	return strlower(strmatch(name, "^([^%s%-]+)") or name)
end

function Levels.note(unit)
	local ok, name, level, isPlayer = pcall(function()
		if not UnitExists(unit) then return nil end
		return UnitName(unit), UnitLevel(unit), UnitIsPlayer(unit)
	end)
	if not ok or isSecret(level) or type(level) ~= "number" then return end
	local key = Levels.key(name)
	if not key then return end
	if not Levels.byName[key] then
		Levels.count = Levels.count + 1
		if Levels.count > 300 then
			wipe(Levels.byName)
			wipe(Levels.players)
			wipe(Levels.seenAt)
			Levels.count = 1
		end
	end
	Levels.byName[key] = level
	Levels.players[key] = (not isSecret(isPlayer) and isPlayer) and true or nil
	Levels.seenAt[key] = GetTime()
end

-- A unit's level by name: -1 for "??", nil when unknown
function Levels.of(name)
	local key = Levels.key(name)
	if not key or name == UNKNOWN_VICTIM then return nil end
	for _, unit in ipairs({ "target", "mouseover", "focus", "softenemy" }) do Levels.note(unit) end
	return Levels.byName[key]
end

-- For the gank checks: the level of a PLAYER seen in the last 5 minutes, or nil. Anything
-- less certain (an NPC, a stale or hidden level) returns nil, and the normal callouts play.
function Levels.recentPlayer(name)
	local level = Levels.of(name)
	local key = Levels.key(name)
	if not level or not key or not Levels.players[key] then return nil end
	if not Levels.seenAt[key] or GetTime() - Levels.seenAt[key] > 300 then return nil end
	return level
end

function Levels.player()
	local ok, level = pcall(UnitLevel, "player")
	if ok and not isSecret(level) and type(level) == "number" then return level end
	return nil
end

-- Ganks. Both only fire when every fact is known; anything unclear plays the normal callouts.
SPECIAL.GANK_LEVELS = 10   -- levels between killer and victim
SPECIAL.GANK_WAIT = 1.5    -- seconds to wait for an honorable kill that would rule a gank out
SPECIAL.gank = "gank.ogg"     -- (a surprise; Flamboyant has its own)
SPECIAL.GANK_COOLDOWN = 60    -- seconds: the gank line plays at most once a minute

-- A gank's sound (ours or a friend's): the gank line, or within a minute of it Headshot and
-- Ownage taking turns, so a run of ganks doesn't repeat the same line. A pack with a few gank
-- lines (SPECIAL.ROTATION) always plays the next one: they don't repeat, and a rank line would
-- sound wrong for a gank
function SPECIAL.playGank()
	local now = GetTime()
	local pack = SPECIAL.ownVoice(SPECIAL.gank) or db.profile.soundpack
	local lines = SPECIAL.ROTATION[pack] and SPECIAL.ROTATION[pack][SPECIAL.gank]
	if lines or not SPECIAL.lastGankLine or now - SPECIAL.lastGankLine >= SPECIAL.GANK_COOLDOWN then
		if playSound(SPECIAL.gank) then
			SPECIAL.lastGankLine = now
			return
		end
	end
	SPECIAL.gankTurn = not SPECIAL.gankTurn
	playSound(SPECIAL.gankTurn and SPECIAL.headshot or RANK_SOUNDS[1])
end
SPECIAL.ganked = "ganked.ogg" -- Flamboyant has one; the other packs play the Peon (SOUND_STANDIN)
SPECIAL.FLAIR = { "Bully!", "Pick on someone your own size!", "Big hero.", "Shameful.", "Their mum is on the way." }

-- The highest level that is grey to us (worth no honor or experience): the game's own rule
function SPECIAL.greyLevel(ours)
	if ours <= 5 then return 0 end
	if ours <= 39 then return ours - 5 - math.floor(ours / 10) end
	return ours - 1 - math.floor(ours / 5)
end

-- Our kill of victim is a gank: a player we saw in the last 5 minutes who is grey to us
function SPECIAL.gankCandidate(victim)
	if inBG or inArena then return false end -- levels are bracketed there, and kills always give honor
	local theirs, ours = Levels.recentPlayer(victim), Levels.player()
	local grey = ours and SPECIAL.greyLevel(ours)
	local gank = theirs ~= nil and grey ~= nil and theirs > 0 and theirs <= grey
	debugPrint("gank check:", victim, "level", theirs or "unknown (not seen as a player lately)", "- grey for us is",
		grey and ("<= " .. grey) or "?", gank and "- a gank" or "- not a gank")
	return gank
end

-- Big game: our kill of a player 10+ levels above us (or "??" = -1), as sure as the gank checks
-- (a player for sure, their level seen in the last 5 minutes). Their level, or nil.
SPECIAL.bigGameSound = "biggame.ogg"
function SPECIAL.bigGameLevel(victim)
	local theirs, ours = Levels.recentPlayer(victim), Levels.player()
	if not theirs or not ours then return nil end
	if theirs == -1 or theirs - ours >= SPECIAL.GANK_LEVELS then return theirs end
	return nil
end

-- The killer's level if they ganked us (a player 10+ levels above us, or "??" = -1), else nil
function SPECIAL.gankerLevel(killer, killerGUID)
	local key = Levels.key(killer)
	local theirs, ours = Levels.of(killer), Levels.player()
	if not key or not theirs or not ours then return nil end
	-- A player for sure: the Death Recap's GUID says so, or we saw them as a player recently
	local isPlayer = (usableString(killerGUID) and strsub(killerGUID, 1, 7) == "Player-")
		or (Levels.players[key] and Levels.seenAt[key] and GetTime() - Levels.seenAt[key] <= 300)
	if not isPlayer then return nil end
	if theirs == -1 or theirs - ours >= SPECIAL.GANK_LEVELS then return theirs end
	return nil
end

-- We landed a kill (or won a duel). victim: a name, or UNKNOWN_VICTIM.
local function registerKill(victim, isDuel, notGank)
	local profile = db.profile
	local now = GetTime()
	SPECIAL.lastOwnKillAt = now -- (no assist for an enemy we killed)
	victim = usableString(victim) and victim or UNKNOWN_VICTIM

	-- A gank (a grey-level player, worth no honor): wait a moment for an honorable
	-- kill. If one comes, it was not a gank after all and counts as a normal kill. In a group the
	-- level gap decides alone: a lower-level member can earn honor from a victim gray to us.
	if not isDuel and not notGank and not testing and profile.dogank and SPECIAL.gankCandidate(victim) then
		local grouped = type(IsInGroup) == "function" and IsInGroup()
		if grouped and not isSecret(grouped) then
			debugPrint("gank:", victim, "- in a group, so no honor check")
			SPECIAL.registerGank(victim, SPECIAL.lastVictimGUID)
			return
		end
		-- Every gank still waiting is ruled out by an honorable kill (two at once: neither is sure)
		local pending = { victim = victim, honor = false, guid = SPECIAL.lastVictimGUID }
		SPECIAL.pendingGanks = SPECIAL.pendingGanks or {}
		SPECIAL.pendingGanks[pending] = true
		debugPrint("gank: candidate", victim, "- waiting for an honorable kill")
		C_Timer.After(SPECIAL.GANK_WAIT, function()
			SPECIAL.pendingGanks[pending] = nil
			if pending.honor then
				debugPrint("gank: honor came, a normal kill after all")
				-- (the victim's GUID again, for the KOS list and bounties)
				SPECIAL.lastVictimGUID = pending.guid
				registerKill(pending.victim, false, true)
				SPECIAL.lastVictimGUID = nil
			else
				SPECIAL.registerGank(pending.victim, pending.guid)
			end
		end)
		return
	end

	local deathsBefore = deathstreak
	streak = streak + 1
	deathstreak = 0
	-- (battleground and arena kills stay off the guild board)
	if not testing and not isDuel and not (inBG or inArena) then SPECIAL.noteMyKill(streak) end
	if not testing and not isDuel and (inBG or inArena) then SPECIAL.matchNote(streak) end
	local newRecord = false
	if streak > profile.maxstreak and not testing then
		profile.maxstreak = streak
		newRecord = true
	end

	-- A duel win is never part of a multikill
	local multi = 0
	if not isDuel then
		if lastKillTime and now - lastKillTime < MULTIKILL_WINDOW then
			multikill = math.min(multikill + 1, #MULTI_TEXTS)
		else
			multikill = 0
		end
		lastKillTime = now
		multi = multikill
	end

	local values = { k = playerName or "You", v = victim, s = streak }
	local colorRank = rankForStreak(streak)
	-- In chat the kill line ends with the streak ("Spicy killed Bob! (4 streak)"), unless the
	-- player's own kill text already shows it ($s)
	local template = isDuel and profile.dueltext or profile.kstext
	local killText = fill(template, values)
	local withStreak = not isDuel and streak > 1 and not strfind(template or "", "$s", 1, true)
		and (killText .. " (" .. streak .. " streak)") or nil
	announce(killText, "kill", colorRank, nil, withStreak)

	-- Retribution and First Blood (not for duels or tests; both remember state)
	local retribution, firstBlood, comeback = false, false, false
	if not isDuel and not testing then
		local payback = SPECIAL.takeRetribution(victim)
		retribution = payback and profile.doretribution
		if payback then debugPrint("retribution:", retribution and "yes" or "a match, but Retribution is switched off", "- voice", profile.soundpack) end
		comeback = not retribution and profile.docomeback and deathsBefore >= SPECIAL.MEAT_DEATHS
		-- (A comeback leaves First Blood for the next kill)
		firstBlood = not comeback and SPECIAL.firstOfDay() and profile.dofirstblood
	end
	-- Someone on our KOS list (Kos.lua, matched by GUID): payback, a Retribution with no time limit
	local grudge = not isDuel and not testing and SPECIAL.ns.kos and SPECIAL.lastVictimGUID
		and SPECIAL.ns.kos.onKill(victim, SPECIAL.lastVictimGUID)
	if grudge then retribution = true end
	-- The killer of a friend who asked us for help (Aid.lua): avenging them is a Retribution too
	local avenged = not isDuel and not testing and not retribution and SPECIAL.ns.aid and SPECIAL.ns.aid.takeAvenge(victim)
	if avenged then
		if profile.doretribution then
			retribution = true
		else
			announce("AVENGED " .. strupper(avenged.who) .. "!", "rank", 4)
			celebrate("rank", 4)
		end
		pcall(SPECIAL.ns.aid.notifyAvenged, avenged, victim)
	end

	-- A player 10+ levels above us (not with a payback, which already outranks it)
	local bigGame = not isDuel and not testing and not retribution and profile.dobiggame and SPECIAL.bigGameLevel(victim)
	local rank = nil
	if retribution then
		-- Payback outranks everything: its sound plays alone, a multikill still shows its text
		announce(grudge and (grudge.nemesis and "NEMESIS SLAIN!" or "GRUDGE SETTLED!") or "RETRIBUTION!", "rank", grudge and 5 or 4,
			avenged and not grudge and "SWEET RAPTURE!" or nil)
		if avenged then announce("You avenged " .. avenged.who .. "!", "other") end
		if grudge then
			-- the KOS list's own lines (a surprise); Retribution if a pack can't play them
			if not playSound(grudge.nemesis and SPECIAL.nemesisSound or SPECIAL.grudgeSound) then playSound(SPECIAL.retribution) end
		elseif avenged and playSound(SPECIAL.avengedSound) then
			-- (a pack with its own line for avenging a friend)
		elseif not (db.profile.dosurprises and not (inBG or inArena) and math.random() < SPECIAL.CANDLE_CHANCE
			and playSound(SPECIAL.CANDLE)) then
			playSound(SPECIAL.retribution)
		end
		celebrate("rank", grudge and 5 or 4)
		if multi > 0 then announce(MULTI_TEXTS[multi], "multi", multi) end
	elseif bigGame then
		-- A player 10+ levels above us: big game. Its own line wins over a multikill's sound.
		announce("BIG GAME HUNTER!", "rank", 5)
		if not playSound(SPECIAL.bigGameSound) then playSound(RANK_SOUNDS[6]) end
		celebrate("rank", 5)
		if profile.dochat then chat("You took down a level " .. (bigGame == -1 and "??" or bigGame) .. " " .. victim .. "!") end
		if multi > 0 then announce(MULTI_TEXTS[multi], "multi", multi) end
	elseif SPECIAL.secretFor(streak) and not isDuel then
		-- A secret rank: its own sound and the big effects, but no callout text. It wins over a
		-- multikill's sound (the multikill still shows its text).
		playSound(SPECIAL.secretFor(streak))
		celebrate("rank", 6)
		if multi > 0 then announce(MULTI_TEXTS[multi], "multi", multi) end
	elseif multi > 0 then
		announce(MULTI_TEXTS[multi], "multi", multi)
		playSound(MULTI_SOUNDS[multi])
		celebrate("multi", multi)
	elseif comeback then
		-- With Surprises on: "Meat's back on the menu!" for packs without a comeback line of their own,
		-- and one time in three for packs with one
		local ownLine = SPECIAL.COMEBACK_PACKS[db.profile.soundpack]
		if db.profile.dosurprises and (not ownLine or math.random() < SPECIAL.MEAT_CHANCE) and playSound(SPECIAL.MEAT) then
			announce("MEAT'S BACK ON THE MENU!", "rank", 3)
		else
			announce("COMEBACK!", "rank", 3)
			if not (ownLine and playSound(SPECIAL.comebackSound)) then
				playSound(SPECIAL.headshot)
			end
		end
		celebrate("rank", 3)
	elseif firstBlood then
		-- The first kill of the day; afterwards a streak's first kill is a Headshot
		announce("FIRST BLOOD!", "rank", 3)
		playSound(SPECIAL.firstblood)
		celebrate("rank", 3)
	elseif streak == 1 and not isDuel and profile.doheadshot and SPECIAL.hasHeadshot() then
		-- The first kill of a streak: "Headshot". rank stays nil, so others hear it as a plain kill
		announce("HEADSHOT!", "rank", 1)
		playSound(SPECIAL.headshot)
		celebrate("rank", 1)
	else
		rank = soundRank(streak)
		local rotation = rank == SPECIAL.TOP_RANK and lastRank == SPECIAL.TOP_RANK
			and SPECIAL.TOP_ROTATION[profile.soundpack]
		if rotation then
			-- Godlike again: this pack has a few clips to take turns
			SPECIAL.rotationIndex = (SPECIAL.rotationIndex or 0) % #rotation + 1
			local pick = rotation[SPECIAL.rotationIndex]
			playSound(pick.file)
			announce(pick.text, "rank", rank, pick.taunt)
			celebrate("rank", rank)
		elseif isDuel and playSound(SPECIAL.duelWinSound) then
			-- (a pack with its own line for a duel win)
		elseif rank then
			playSound(RANK_SOUNDS[rank])
		end
		-- A new rank gets its name on screen ("KILLING SPREE!"); Godlike says so on every kill
		if rotation then
			-- (announced above)
		elseif rank and rank >= 2 and (rank ~= lastRank or rank == SPECIAL.TOP_RANK) then
			announce(strupper(RANK_NAMES[rank]) .. "!", "rank", rank)
			celebrate("rank", rank)
		else
			celebrate("kill", colorRank)
		end
		if rank then lastRank = rank end
	end

	if testing then return end

	SPECIAL.feat(isDuel and "duel" or "kill", { victim = victim, streak = streak, multi = multi, bigGame = bigGame or nil,
		grudge = grudge and (grudge.nemesis and "nemesis" or "grudge") or nil, avenged = avenged and true or nil,
		retribution = retribution or nil, pvp = (inBG or inArena) or nil, guid = SPECIAL.lastVictimGUID, myLevel = Levels.player() })

	-- A member of a guild we're at war with: reputation and the war's kill count (War.lua)
	if not isDuel and SPECIAL.ns.war then pcall(SPECIAL.ns.war.onKill, victim, SPECIAL.lastVictimGUID) end
	-- Our part of a team combo with the party (Combo.lua)
	if not isDuel and SPECIAL.ns.combo then pcall(SPECIAL.ns.combo.ownKill, victim) end
	-- A player with a bounty on them (Bounty.lua): BOUNTY CLAIMED, after the kill's own callout
	if not isDuel and SPECIAL.ns.bounty then pcall(SPECIAL.ns.bounty.onKill, victim, SPECIAL.lastVictimGUID) end

	-- Tell other Spicy Kill Streaks users in the group and guild
	syncSendKill(isDuel and "U" or "K", victim, streak, multi, rank, bigGame and "B" or false)

	if victim ~= UNKNOWN_VICTIM then
		local times = count(profile.kills, victim)
		if profile.dochat then chat("You have " .. (isDuel and "defeated " or "killed ") .. victim .. " " .. SPECIAL.times(times) .. ".") end
	end

	-- Emotes
	local emoteTarget = victim ~= UNKNOWN_VICTIM and victim or nil
	if isDuel then
		if profile.duelemotewin ~= "none" then
			social("emote", profile.duelemotewin, emoteTarget)
		end
	else
		if profile.dotxtemote then
			social("text", fill(profile.ksemote, values))
		end
		if profile.doemote ~= "none" then
			social("emote", profile.doemote, emoteTarget)
		end
	end
	-- The emote buttons card (Emotes.lua)
	if SPECIAL.ns.emotebar and emoteTarget then pcall(SPECIAL.ns.emotebar.offer, { victim = emoteTarget, duel = isDuel }) end

	-- Screenshots
	local shot = (isDuel and profile.shotduelwin)
		or (not isDuel and profile.shotkill)
		or (profile.shotstreak and newRecord)
		or (profile.shotmultikill and multi > 0)
	if shot then SPECIAL.screenshotSoon() end
end

local function resetStreakOnDeath()
	SPECIAL.npcState = nil -- (the NPC kills' own streak, SPECIAL.npcKill)
	streak = 0
	multikill = 0
	lastKillTime = nil
	lastRank = nil
end

-- We died (or lost a duel). killer: a name or nil.
local function registerDeath(killer, isDuel, killerGUID)
	local profile = db.profile
	resetStreakOnDeath()
	SPECIAL.assistLevel, SPECIAL.assistAt = 0, nil -- (assists climb again from the first)
	deathstreak = deathstreak + 1
	if not testing then
		SPECIAL.feat(isDuel and "duelLoss" or "death", { streak = deathstreak, killer = usableString(killer) and killer or nil })
	end
	-- No killer in the Death Recap: almost always falling, drowning or lava
	local pancake = not isDuel and not usableString(killer) and profile.dopancake
	killer = usableString(killer) and killer or SPECIAL.UNKNOWN_KILLER
	-- Ganked: a player 10+ levels above us (or "??") killed us, and we're sure of both
	local gankedBy = not isDuel and not pancake and profile.doganked and SPECIAL.gankerLevel(killer, killerGUID)
	if pancake then
		announce("You just PANCAKED from falling or drowning.", "death")
		if profile.dodeathsound then playSound(SPECIAL.pancake) end
	elseif gankedBy then
		announce("You got ganked by " .. killer .. " (" .. (gankedBy < 0 and "??" or gankedBy) .. ").", "death")
		-- Its own sound when one is added, Humiliation until then
		if profile.dodeathsound and not playSound(SPECIAL.ganked) then playHumiliation() end
	else
		announce("You were " .. (isDuel and "defeated" or "killed") .. " by " .. killer .. ".", "death")
		-- (A fled duel already plays it, from the duel setting)
		if not isDuel and profile.dodeathsound then playHumiliation() end
	end
	if not isDuel and not testing and killer ~= SPECIAL.UNKNOWN_KILLER then SPECIAL.rememberKiller(killer) end
	if not isDuel and not testing and not (inBG or inArena) then SPECIAL.noteMyDeath() end

	if testing then return end

	syncSendDeath(killer, isDuel, gankedBy and true or false, killerGUID)
	-- Killed by a player: the KOS tally, nemeses and "Add to KOS?" (Kos.lua)
	if not isDuel and killer ~= SPECIAL.UNKNOWN_KILLER and SPECIAL.ns.kos then
		pcall(SPECIAL.ns.kos.onDeath, killer, killerGUID, Levels.of(killer))
		if SPECIAL.ns.radar then pcall(SPECIAL.ns.radar.onDeath, killerGUID, gankedBy and true or false) end
	end
	-- Killed by a player: offer to ask friends for help (Aid.lua; not from battlegrounds or arenas)
	if not isDuel and killer ~= SPECIAL.UNKNOWN_KILLER and usableString(killerGUID) and strsub(killerGUID, 1, 7) == "Player-"
		and SPECIAL.ns.aid then
		pcall(SPECIAL.ns.aid.offer, { killer = killer, level = Levels.of(killer), class = SPECIAL.classOf(killerGUID) })
	end
	if deathstreak > profile.maxdeathstreak then profile.maxdeathstreak = deathstreak end
	local times = count(profile.deaths, killer)
	if profile.dochat then chat(killer .. " has " .. (isDuel and "defeated" or "killed") .. " you " .. SPECIAL.times(times) .. ".") end
	if isDuel then
		if profile.duelemoteloss ~= "none" then
			social("emote", profile.duelemoteloss, killer)
		end
		if profile.shotduelloss then SPECIAL.screenshotSoon() end
	elseif profile.shotdeath then
		SPECIAL.screenshotSoon()
	end
end

-- We ganked someone: shame instead of fame. Not part of the streak, no multikill, no rank.
function SPECIAL.registerGank(victim, guid)
	local profile = db.profile
	-- A gank still claims a bounty (Bounty.lua): the guild wanted them down
	if guid and not testing and SPECIAL.ns.bounty then pcall(SPECIAL.ns.bounty.onKill, victim, guid) end
	local level = Levels.of(victim)
	local flair = SPECIAL.FLAIR[math.random(#SPECIAL.FLAIR)]
	announce((playerName or "You") .. " ganked a level " .. tostring(level or "?") .. " " .. victim .. ". " .. flair, "death")
	-- A run of ganks in a few minutes: a secret line instead of the gank sound
	local now, recent = GetTime(), {}
	for _, at in ipairs(SPECIAL.gankRun or {}) do
		if now - at <= SPECIAL.GANK_RUN_WINDOW then recent[#recent + 1] = at end
	end
	recent[#recent + 1] = now
	SPECIAL.gankRun = recent
	local runSound = profile.dosurprises and SPECIAL.GANK_RUN_SOUNDS[#recent] or nil
	if #recent >= SPECIAL.GANK_RUN then SPECIAL.gankRun = {} end
	if runSound then
		if not playSound(runSound) then SPECIAL.playGank() end
	else
		SPECIAL.playGank()
	end
	SPECIAL.shareGank(victim, level)
	if not testing then SPECIAL.feat("gank", { victim = victim, pvp = (inBG or inArena) or nil }) end
	local times = count(profile.kills, victim)
	if profile.dochat then chat("You have ganked " .. victim .. " " .. SPECIAL.times(times) .. ".") end
	-- (a gank is a kill too: "Every kill" screenshots it)
	if profile.shotkill then SPECIAL.screenshotSoon() end
end

-- ---------------------------------------------------------------------------------------------
-- Party and guild sync
--
-- Kills are shared with other Spicy Kill Streaks users through addon messages (invisible to
-- players without the addon). One line per message, fields separated by tabs:
--   K  <version> <victim> <streak> <multikill> <rank>   a kill
--   U  ...same...                                       a duel win
--   T  ...same...                                       a test from the Tests tab
--   D  <version> <killer> <duel 0/1>                    a death (or duel loss)
--   Y  <version> <count> <levels, comma separated>      a bundle of ganks (the lowbie spam limit)
--   V? <version>                                        who is running the addon?
--   V! <version>                                        the answer (whispered back)
--   P  <version> <seconds> <GUID>                       the party leader's team combo setting (Combo.lua)
-- Sending is on by default and can be switched off separately for party and guild. What arrives is shown by the receiver's
-- own settings for party members and guild members. Received kills never touch our own stats.
-- ---------------------------------------------------------------------------------------------
local PREFIX = "SpicyKS"
local prefixRegistered = false
local recentReceived = {}   -- "sender|victim|streak" -> GetTime(): the same kill via party and guild
local senderBudget = {}     -- sender -> { start, count }: at most 12 messages per 10 seconds each

local function syncConfig() return db.profile.sync end

local function registerPrefix()
	if prefixRegistered then return true end
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		prefixRegistered = pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) and true or false
	end
	return prefixRegistered
end

-- SendAddonMessage's result codes (newer clients), for the debug log
SPECIAL.SEND_RESULTS = { [0] = "success", "invalid prefix", "invalid message", "addon throttle", "invalid chat type",
	"not in group", "target required", "invalid channel", "channel throttle", "general error", "not in guild",
	"addon message lockdown" }
SPECIAL.LOCKDOWN = 11

-- The game's "No player named 'X' is currently playing." for a name we whispered a hidden addon
-- message to in the last few seconds: not shown (whispers you type yourself still say it). Mostly
-- Battle.net friends on another realm: WoW Forever doesn't say which realm they're on, so the
-- friends check asks them anyway; they aren't asked again this session (Friends.lua).
SPECIAL.whispered = {}
function SPECIAL.noteWhisper(...)
	local now = GetTime()
	for i = 1, select("#", ...) do
		local name = select(i, ...)
		if type(name) == "string" and not isSecret(name) then SPECIAL.whispered[strlower(name)] = now end
	end
end
function SPECIAL.hideNotFound(_, _, message)
	if type(message) ~= "string" or isSecret(message) or type(ERR_CHAT_PLAYER_NOT_FOUND_S) ~= "string" then return false end
	if not SPECIAL.notFoundPattern then
		SPECIAL.notFoundPattern = "^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%s", "(.+)") .. "$"
	end
	local name = strmatch(message, SPECIAL.notFoundPattern)
	local at = name and SPECIAL.whispered[strlower(name)]
	if at and GetTime() - at <= 10 then
		debugPrint("sync: hid the game's 'no player named", name .. "' (our hidden whisper); not whispering them again this session")
		if SPECIAL.ns.friends and SPECIAL.ns.friends.unreachable then SPECIAL.ns.friends.unreachable(name) end
		return true
	end
	return false
end
if type(ChatFrame_AddMessageEventFilter) == "function" then
	pcall(ChatFrame_AddMessageEventFilter, "CHAT_MSG_SYSTEM", SPECIAL.hideNotFound)
end

local function sendAddonMessage(message, channel, target, isRetry)
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) or not registerPrefix() then return false end
	if channel == "WHISPER" then SPECIAL.noteWhisper(target, type(target) == "string" and (strsplit("-", target)) or nil) end
	-- Nothing is shared from battlegrounds and arenas: WoW Forever locks addon messages there for
	-- the whole match anyway, and it would be spammy. They stay just for you.
	if inBG or inArena then
		return false
	end
	local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, message, channel, target)
	local why = ok and type(result) == "number" and SPECIAL.SEND_RESULTS[result]
	debugPrint("sync: sent to", channel, target or "", ok and "ok" or "failed", result, why and ("(" .. why .. ")") or "")
	-- Some other instance locks addon messages for a while: hold it and try again
	if ok and result == SPECIAL.LOCKDOWN and not isRetry then SPECIAL.holdMessage(message, channel, target) end
	-- Older clients return true/false, newer ones a result code (0 = success)
	return ok and (result == nil or result == true or result == 0)
end

-- Messages refused by the lockdown wait here (at most 10, for at most a minute: news older than
-- that is no longer worth showing) and go out when it lifts: after combat, or on a retry every
-- 10 seconds.
SPECIAL.held = {}
SPECIAL.HOLD_FOR = 60
function SPECIAL.holdMessage(message, channel, target)
	local held = SPECIAL.held
	if #held >= 10 then table.remove(held, 1) end
	held[#held + 1] = { message = message, channel = channel, target = target, at = GetTime() }
	debugPrint("sync: addon messages are locked down here; holding it to send later (" .. #held .. " waiting)")
	SPECIAL.scheduleRetry()
end

function SPECIAL.scheduleRetry()
	if SPECIAL.retryScheduled then return end
	SPECIAL.retryScheduled = true
	C_Timer.After(10, function()
		SPECIAL.retryScheduled = false
		SPECIAL.sendHeld()
	end)
end

function SPECIAL.sendHeld()
	local held = SPECIAL.held
	if #held == 0 then return end
	local now, keep = GetTime(), {}
	for _, item in ipairs(held) do
		if now - item.at <= SPECIAL.HOLD_FOR then
			local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, item.message, item.channel, item.target)
			debugPrint("sync: retry to", item.channel, ok and "ok" or "failed", result)
			if ok and result == SPECIAL.LOCKDOWN then keep[#keep + 1] = item end
		else
			debugPrint("sync: dropped a held message, over a minute old")
		end
	end
	SPECIAL.held = keep
	if #keep > 0 then SPECIAL.scheduleRetry() end
end

-- The group channel we are in: battleground/arena/LFG, raid or party
local function groupChannel()
	if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid and IsInRaid() then return "RAID" end
	if IsInGroup and IsInGroup() then return "PARTY" end
	return nil
end

local function cleanField(text)
	return (tostring(text or ""):gsub("[\t\n|]", " "))
end

local function inGuild()
	return IsInGuild and IsInGuild() and true or false
end

-- Send one line to the group and the guild, as far as the player opted in
-- In a dungeon or raid where allies' kills are just a chat line (dungeonfeed / raidfeed off)?
function SPECIAL.instanceQuiet()
	local ok, inInstance, kind = pcall(IsInInstance)
	if not ok or not inInstance or isSecret(kind) then return false end
	if kind == "party" then return not syncConfig().dungeonfeed end
	if kind == "raid" then return not syncConfig().raidfeed end
	return false
end

-- A session-only limit from the minimap menu (nil = the usual settings): "self" shares and shows
-- nothing, "party" only the party, "guild" only the guild. Not saved: a /reload or logout ends it.
SPECIAL.sessionScope = nil
function SPECIAL.scopeAllows(where) -- where: "party", "guild" or "friends"
	local scope = SPECIAL.sessionScope
	return scope == nil or scope == where
end
-- A message from someone, by its channel: shown under the session limit?
function SPECIAL.scopeAllowsChannel(channel)
	if SPECIAL.sessionScope == nil then return true end
	if channel == "GUILD" then return SPECIAL.scopeAllows("guild") end
	if channel == "WHISPER" then return SPECIAL.scopeAllows("friends") end
	return SPECIAL.scopeAllows("party") -- PARTY, RAID, INSTANCE_CHAT
end

local function broadcast(message)
	local cfg = syncConfig()
	if not (cfg.shareparty or cfg.shareguild or cfg.sharefriends) then return end
	later(function()
		if cfg.shareparty and SPECIAL.scopeAllows("party") then
			local channel = groupChannel()
			if channel then sendAddonMessage(message, channel) end
		end
		if cfg.shareguild and inGuild() and SPECIAL.scopeAllows("guild") then
			sendAddonMessage(message, "GUILD")
		end
		-- and friends we share with, one whisper each (Friends.lua)
		if cfg.sharefriends and SPECIAL.ns.friends and SPECIAL.scopeAllows("friends") then SPECIAL.ns.friends.broadcast(message) end
	end)
end

-- Kudos (Kudos.lua) hooks: our own kills and deaths (only those we share: kudos can only come
-- back for those), and friends' kills and deaths
function SPECIAL.ownEvent(kind, what)
	local kudos = SPECIAL.ns.kudos
	if kudos then kudos.ownEvent(kind, what) end
end
-- Our own moments, for the records (Records.lua) and the challenges (Challenges.lua):
-- "kill", "gank", "duel", "death", "duelLoss", "flag", "kudosGot", "kudosGiven", "help", "warKill"
-- "1 time", "5 times" (numbers: quicker to read at a glance)
function SPECIAL.times(n)
	return tostring(n) .. (n == 1 and " time" or " times")
end

function SPECIAL.feat(name, data)
	if SPECIAL.match then
		local ok, err = pcall(SPECIAL.matchFeat, name, data or {})
		if not ok then debugPrint("feat: match", name, tostring(err)) end
	end
	for _, key in ipairs({ "records", "challenges" }) do
		local m = SPECIAL.ns[key]
		if m and m.on then
			local ok, err = pcall(m.on, name, data or {})
			if not ok then debugPrint("feat:", key, name, tostring(err)) end
		end
	end
	-- the heat meter (Heat.lua): kills heat it up, a death douses it
	if SPECIAL.ns.heat then
		local ok, err = pcall(SPECIAL.ns.heat.onFeat, name, data or {})
		if not ok then debugPrint("feat: heat", name, tostring(err)) end
	end
end
function SPECIAL.allyEvent(info)
	local kudos = SPECIAL.ns.kudos
	if kudos then kudos.allyEvent(info) end
	-- a party member's kill chains into a team combo (Combo.lua)
	if SPECIAL.ns.combo then pcall(SPECIAL.ns.combo.allyKill, info) end
end

-- Every kill and death message ends with the sender's GUID, so our own broadcast coming back is
-- recognised exactly. (Names are not enough on WoW Forever: characters have a family name, and
-- UnitName may return only the given name while the sender arrives with both.)
-- Since 0.1.1 the levels (ours, then the victim's or killer's; 0 = unknown, -1 = "??") come just
-- before the GUID, so 0.1.0 readers, which take fields 3-6 and the last one, still work.
-- Since 1.0.0 a gank flag ("G" or "-") comes after the levels, before the GUID: the sender was
-- sure it was a gank (they killed a player 10+ levels below, or one 10+ above killed them).
-- Since 1.9.0 "B" there means big game (they killed a player 10+ levels above them).
-- Since 2.2.0 the classes come just before the GUID, "OURS:THEIRS" (class tokens, "" if not
-- known), so the feed can colour both names; older readers take fixed fields and the last one.
function SPECIAL.classOf(guid)
	if not usableString(guid) then return nil end
	local ok, _, token = pcall(GetPlayerInfoByGUID, guid)
	if ok and usableString(token) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token] then return token end
	return nil
end
function SPECIAL.classField(otherGUID)
	local ok, _, mine = pcall(UnitClass, "player")
	if not (ok and usableString(mine)) then mine = nil end
	return (mine or "") .. ":" .. (SPECIAL.classOf(otherGUID) or "")
end
-- A name in its class colour (a class token from a message, checked against the game's list)
function SPECIAL.classColored(name, token)
	local c = usableString(token) and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[token]
	if type(c) ~= "table" then return name end
	local hex = c.colorStr or string.format("ff%02x%02x%02x", (c.r or 1) * 255, (c.g or 1) * 255, (c.b or 1) * 255)
	return "|c" .. hex .. name .. "|r"
end
-- The classes in a K or D message: ours (the sender's), theirs; nil when not there or not known
function SPECIAL.classesIn(kind, fields)
	local at = kind == "D" and 8 or 10
	if #fields < at + 1 then return nil, nil end
	local mine, other = strmatch(fields[at] or "", "^(%u*):(%u*)$")
	local valid = RAID_CLASS_COLORS or {}
	return (mine and valid[mine]) and mine or nil, (other and valid[other]) and other or nil
end

syncSendKill = function(kind, victim, streakCount, multi, rank, gank)
	SPECIAL.ownEvent("K", kind == "K" and (multi or 0) > 0 and ("m" .. multi) or (kind == "K" and (rank or 0) > 0 and ("r" .. rank)) or nil)
	broadcast(table.concat({ kind, VERSION, cleanField(victim), tostring(streakCount or 0),
		tostring(multi or 0), tostring(rank or 0), tostring(Levels.player() or 0), tostring(Levels.of(victim) or 0),
		(gank == "B" and "B") or (gank and "G") or "-", SPECIAL.classField(SPECIAL.lastVictimGUID), playerGUID or "" }, "\t"))
end

-- We finished a challenge (Challenges.lua): "C", the challenge's id (receivers look its text up)
function SPECIAL.sendChallenge(id)
	broadcast(table.concat({ "C", VERSION, cleanField(id), playerGUID or "" }, "\t"))
end

-- Where we died, for the D message: the dungeon or raid's own name inside one, else the zone.
-- "" when the player turned it off (Sharing: "Say where I die") or the game won't say.
function SPECIAL.deathPlace()
	if syncConfig().sharezone == false then return "" end
	local place
	local okIn, inside = pcall(IsInInstance)
	if okIn and inside == true then
		local ok, name = pcall(GetInstanceInfo)
		if ok and usableString(name) then place = name end
	end
	if not place and type(GetRealZoneText) == "function" then
		local ok, zone = pcall(GetRealZoneText)
		if ok and usableString(zone) then place = zone end
	end
	if not place then return "" end
	place = cleanField(place)
	-- (long names are cut at 48 bytes, never in the middle of a letter)
	if #place > 48 then place = (strsub(place, 1, 48):gsub("[\192-\255][\128-\191]*$", "")) end
	return place
end

-- D: killer, duel, our level, theirs, ganked, classes, then (from 3.1.0) where we died, and our
-- GUID last (older readers take fixed fields and the last one, so the place goes before it)
syncSendDeath = function(killer, isDuel, ganked, killerGUID)
	SPECIAL.ownEvent("D")
	broadcast(table.concat({ "D", VERSION, cleanField(killer), isDuel and "1" or "0",
		tostring(Levels.player() or 0), tostring(Levels.of(killer) or 0), ganked and "G" or "-",
		SPECIAL.classField(killerGUID), SPECIAL.deathPlace(), playerGUID or "" }, "\t"))
end

-- Lowbie spam limit (Sharing: "Limit lowbie kill spam"): after GANK_SPAM_COUNT ganks shared in
-- GANK_SPAM_WINDOW seconds, the next ones are held and shared as one "Y" message every
-- GANK_BUNDLE_EVERY seconds (just the victims' levels). A bundle period with no ganks ends the limit.
SPECIAL.GANK_SPAM_COUNT = 3
SPECIAL.GANK_SPAM_WINDOW = 120
SPECIAL.GANK_BUNDLE_EVERY = 300
SPECIAL.GANK_BUNDLE_MAX = 40 -- levels in one message (it stays under 255 characters)
SPECIAL.YOUNGLINGS = {
	"Not even the younglings were safe.",
	"Went full Skywalker on the younglings.",
	"The Jedi Temple had a rough day.",
	"There were too many of them. (There weren't.)",
	"The younglings never stood a chance.",
}
function SPECIAL.shareGank(victim, level)
	if testing then return end
	if not syncConfig().limitganks then
		SPECIAL.gankHold = nil
		syncSendKill("K", victim, streak, 0, 0, true)
		return
	end
	local hold = SPECIAL.gankHold
	if hold then
		hold.levels[#hold.levels + 1] = level or 0
		debugPrint("gank: held for the bundle,", #hold.levels, "so far")
		return
	end
	local now, recent = GetTime(), {}
	for _, at in ipairs(SPECIAL.gankShares or {}) do
		if now - at <= SPECIAL.GANK_SPAM_WINDOW then recent[#recent + 1] = at end
	end
	SPECIAL.gankShares = recent
	if #recent < SPECIAL.GANK_SPAM_COUNT then
		recent[#recent + 1] = now
		syncSendKill("K", victim, streak, 0, 0, true)
		return
	end
	-- Over the limit: hold this one and the rest for the bundle
	SPECIAL.gankShares = {}
	SPECIAL.gankHold = { levels = { level or 0 } }
	chat("Lowbie spree! Your ganks are now shared once every 5 minutes, as a bundle.")
	C_Timer.After(SPECIAL.GANK_BUNDLE_EVERY, SPECIAL.flushGanks)
end
-- Every 5 minutes while the limit is on: send what was held; nothing held ends the limit
function SPECIAL.flushGanks()
	local hold = SPECIAL.gankHold
	if not hold then return end
	if #hold.levels == 0 then
		SPECIAL.gankHold = nil
		debugPrint("gank: a quiet 5 minutes, the spam limit is off")
		return
	end
	SPECIAL.gankHold = { levels = {} }
	SPECIAL.sendGankBundle(hold.levels)
	C_Timer.After(SPECIAL.GANK_BUNDLE_EVERY, SPECIAL.flushGanks)
end
-- "Y" <version> <count> <levels, comma separated: 0 = unknown, -1 = "??"> <guid>
function SPECIAL.sendGankBundle(levels)
	local shown = {}
	for i = 1, math.min(#levels, SPECIAL.GANK_BUNDLE_MAX) do shown[i] = tostring(math.floor(levels[i])) end
	broadcast(table.concat({ "Y", VERSION, tostring(#levels), table.concat(shown, ","), playerGUID or "" }, "\t"))
	chat("Shared your gank bundle: " .. SPECIAL.gankBundleText(#levels, levels))
end
-- "5 lowbies (levels 12, 14, 9, ?, 11). Not even the younglings were safe."
function SPECIAL.gankBundleText(n, levels)
	local list = {}
	for i = 1, math.min(#levels, 10) do
		local l = levels[i]
		list[i] = (l == -1 and "??") or ((l or 0) > 0 and tostring(l)) or "?"
	end
	local more = n > #list and (", +" .. (n - #list) .. " more") or ""
	return n .. (n == 1 and " lowbie" or " lowbies") .. " (level" .. (#list == 1 and " " or "s ") .. table.concat(list, ", ")
		.. more .. "). " .. SPECIAL.YOUNGLINGS[math.random(#SPECIAL.YOUNGLINGS)]
end

-- "Given Family-Realm" -> "givenfamily-realm" and "givenfamily" (no spaces, lower case)
local function nameKeys(name)
	if not usableString(name) then return nil, nil end
	local full = strlower((name:gsub("%s", "")))
	local short = strlower(((strsplit("-", name)):gsub("%s", "")))
	return full, short
end

-- Is this addon message from our own character?
local function isOwnSender(sender, fields)
	-- Exact: the GUID at the end of kill and death messages
	local last = fields and fields[#fields]
	if usableString(last) and playerGUID and last == playerGUID then return true end
	-- Otherwise by name, in every form the client might use
	local senderFull, senderShort = nameKeys(sender)
	if not senderFull then return false end
	local candidates = { playerName, (UnitName("player")), GetUnitName("player", true) }
	if type(UnitFullName) == "function" then
		local ok, name, realm = pcall(UnitFullName, "player")
		if ok and usableString(name) then
			candidates[#candidates + 1] = name
			if usableString(realm) then candidates[#candidates + 1] = name .. "-" .. realm end
		end
	end
	for _, candidate in ipairs(candidates) do
		local full, short = nameKeys(candidate)
		if full and (full == senderFull or short == senderShort or full == senderShort) then return true end
	end
	return false
end

-- Answers to our own "who runs it?" question: { names = { [name] = version }, quiet = bool }.
-- quiet: collect them for one summary line (the login count) instead of a line per answer.
local census
SPECIAL.WHO_WAIT = 6 -- seconds /sks who waits for answers before saying how many came

local function versionCheck()
	if not registerPrefix() then
		chat("Addon messages are not available on this client.")
		return
	end
	local mine = { names = {}, quiet = false }
	census = mine
	-- Online friends too (Friends.lua): they answer by whisper, and say whether they share
	local friendsOnline = SPECIAL.ns.friends and not (inBG or inArena) and #SPECIAL.ns.friends.online() or 0
	chat("Asking your group, guild" .. (friendsOnline > 0 and " and online friends" or "") .. " who runs " .. TITLE .. "...")
	-- Asking is an explicit request, so it goes out whatever the sharing settings say
	local message = "V?\t" .. VERSION .. "\t" .. SPECIAL.statsFields()
	if groupChannel() then sendAddonMessage(message, groupChannel()) end
	if inGuild() then sendAddonMessage(message, "GUILD") end
	local asked = friendsOnline > 0 and SPECIAL.ns.friends.check(true) or 0
	if not (groupChannel() or inGuild()) and friendsOnline == 0 then
		chat("You are not in a group or guild and no friends are online, so nobody can answer.")
		census = nil
		return
	end
	-- Once everyone had time to answer (friends are asked 2 seconds apart): the total, even 0
	C_Timer.After(SPECIAL.WHO_WAIT + asked * 2, function()
		if census ~= mine then return end -- another check took over
		census = nil
		local n = 0
		for _ in pairs(mine.names) do n = n + 1 end
		if n == 0 then
			chat("Done: nobody else online runs " .. TITLE .. " (or nobody answered).")
		else
			chat("Done: " .. n .. (n == 1 and " other player runs " or " other players run ") .. TITLE .. ".")
		end
	end)
end
-- A friend's answer to /sks who (Friends.lua), counted with the rest
function SPECIAL.whoAnswer(who, version)
	if census and who and not census.names[who] then census.names[who] = version or "?" end
end

local function sendTestSync()
	local cfg = syncConfig()
	local toGroup = cfg.shareparty and groupChannel() ~= nil
	local toGuild = cfg.shareguild and inGuild()
	if not (cfg.shareparty or cfg.shareguild) then
		chat("Sharing is off. Switch on \"Share with my party\" or \"Share with my guild\" under Sync first.")
		return
	end
	if not (toGroup or toGuild) then
		chat("You are not in a group or guild you share with: there is nobody to send the test to.")
		return
	end
	local level = Levels.player() or 0
	SPECIAL.ownEvent("K")
	broadcast(table.concat({ "T", VERSION, "Test-Victim", "3", "0", "2", tostring(level), tostring(level + 2),
		playerGUID or "" }, "\t"))
	chat("Sent a test kill to your " .. ((toGroup and toGuild) and "group and guild" or (toGroup and "group" or "guild"))
		.. ". Other users of " .. TITLE .. " should see it.")
end

local function shortName(name)
	if type(Ambiguate) == "function" then
		local ok, short = pcall(Ambiguate, name, "none")
		if ok and usableString(short) then return short end
	end
	return name
end

-- Is this sender over its message allowance? (A broken or hostile client must not flood us.)
local function overBudget(sender)
	local now = GetTime()
	local budget = senderBudget[sender]
	if not budget or now - budget.start > 10 then
		senderBudget[sender] = { start = now, count = 1 }
		return false
	end
	budget.count = budget.count + 1
	return budget.count > 12
end

-- Is the sender in our party or raid? Then their messages use the party settings, whichever
-- channel delivered them first; everyone else uses the guild settings.
local function isGroupMember(sender, channel)
	if channel == "PARTY" or channel == "RAID" or channel == "INSTANCE_CHAT" then return true end
	local short = shortName(sender)
	for _, check in ipairs({ UnitInParty, UnitInRaid }) do
		if type(check) == "function" then
			local ok, result = pcall(check, short)
			if ok and result and not isSecret(result) then return true end
		end
	end
	return false
end

-- The same event arriving through party and guild is handled once
local recentCount = 0
local function seenRecently(key)
	local now = GetTime()
	if recentReceived[key] and now - recentReceived[key] < 5 then return true end
	-- Keep the table small: entries older than a few seconds are no longer needed
	recentCount = recentCount + 1
	if recentCount > 200 then
		for oldKey, stamp in pairs(recentReceived) do
			if now - stamp >= 5 then recentReceived[oldKey] = nil end
		end
		recentCount = 0
	end
	recentReceived[key] = now
	return false
end

-- Text from another player's message, made safe to show: no "|" escape codes (colours,
-- links, textures) and no line breaks, at most 60 characters
local function safeText(text)
	if not usableString(text) then return nil end
	text = text:gsub("[|\r\n\t]", "")
	text = strtrim(text)
	if text == "" then return nil end
	return strsub(text, 1, 60)
end

-- Feed lines: a chilli and a skull in front, the killer in an accent colour
Levels.FEED_ICONS = "|T" .. MEDIA .. "Chilli:14:14|t|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:14:14|t "
Levels.KILLER_COLOR = "|cffff7733"
Levels.PLACE_COLOR = "|cffffd100" -- where a friend died

function Levels.max()
	for _, getter in ipairs({ GetMaxLevelForPlayerExpansion, GetMaxPlayerLevel }) do
		if type(getter) == "function" then
			local ok, level = pcall(getter)
			if ok and not isSecret(level) and type(level) == "number" and level > 0 then return level end
		end
	end
	return nil
end

-- A level from a sync message: a whole number from -1 ("??") to 255, nil when missing or 0
function Levels.field(value)
	local level = tonumber(value)
	if not level then return nil end
	level = math.floor(level)
	if level == 0 or level < -1 or level > 255 then return nil end
	return level
end

-- The sender's level and the other unit's level, from where the message version keeps them
function Levels.fromMessage(kind, fields)
	local count = kind == "D" and 7 or 9
	if #fields < count then return nil, nil end
	return Levels.field(fields[count - 2]), Levels.field(fields[count - 1])
end

-- "Bob (10)": the sender's level shows below max level; the other's when it differs from the sender's
function Levels.label(name, level, otherLevel, isSender)
	if not level then return name end
	if isSender then
		local maxLevel = Levels.max()
		if level < 0 or (maxLevel and level >= maxLevel) then return name end
	elseif level == otherLevel then
		return name
	end
	return name .. " (" .. (level < 0 and "??" or tostring(level)) .. ")"
end

-- A kill, duel win, test or death from another user, shown by the settings for its source
local function onFeedMessage(kind, sender, channel, fields)
	-- Muted (Friends.lua): a friend whose kills we don't show, or anyone on the mute list
	if SPECIAL.ns.friends and SPECIAL.ns.friends.isMuted(sender) then return end
	local source
	if channel == "WHISPER" then
		source = syncConfig().friends
	else
		source = isGroupMember(sender, channel) and syncConfig().party or syncConfig().guild
	end
	-- In a dungeon or raid: just the chat line unless the player wants it all (the Instances
	-- card); our own effects are untouched
	local quietHere = SPECIAL.instanceQuiet()
	if quietHere then source = { feed = source.feed, deaths = source.deaths } end
	local who = safeText(shortName(sender))
	-- Their heat (Heat.lua), worked out from the kills and deaths they share
	if SPECIAL.ns.heat then
		local okHeat, errHeat = pcall(SPECIAL.ns.heat.ally, kind, sender, fields, source, who)
		if not okHeat then debugPrint("heat:", tostring(errHeat)) end
	end
	-- A gank bundle (SPECIAL.shareGank): just the levels
	if kind == "Y" then
		local n = tonumber(fields[3])
		if not who or not n or not db.profile.dogank or type(fields[4]) ~= "string" or #fields < 5 then return end
		n = math.min(math.max(0, math.floor(n)), 9999)
		local levels = {}
		for value in fields[4]:gmatch("[^,]+") do
			if #levels >= SPECIAL.GANK_BUNDLE_MAX then break end
			levels[#levels + 1] = Levels.field(value) or 0
		end
		if n == 0 or #levels == 0 or seenRecently(sender .. "|Y|" .. fields[4]) then return end
		local line = SPECIAL.classColored(who, SPECIAL.classOf(fields[#fields])) .. " ganked " .. SPECIAL.gankBundleText(n, levels)
		if source.feed then chat(Levels.FEED_ICONS .. line) end
		if source.text then showText(line, "death") end
		if source.sound then SPECIAL.playGank() end
		return
	end
	local name = safeText(fields[3])
	if not who or not name then return end
	local senderLevel, otherLevel = Levels.fromMessage(kind, fields)
	local senderClass, otherClass = SPECIAL.classesIn(kind, fields)
	local whoShown = Levels.label(SPECIAL.classColored(who, senderClass), senderLevel, otherLevel, true)
	local nameShown = Levels.label(SPECIAL.classColored(name, otherClass), otherLevel, senderLevel, false)
	local FEED_ICONS, KILLER_COLOR = Levels.FEED_ICONS, Levels.KILLER_COLOR

	if kind == "D" then
		if seenRecently(sender .. "|D|" .. name) then return end
		-- Where they died (3.1.0 and later send it, unless they turned it off): " in Ashenvale"
		local place = #fields >= 10 and safeText(fields[9]) or nil
		local where = place and (" in " .. Levels.PLACE_COLOR .. place .. "|r") or ""
		if not quietHere then SPECIAL.allyEvent({ kind = "D", sender = sender, channel = channel, who = who, other = name,
			duel = fields[4] == "1", pancake = name == SPECIAL.UNKNOWN_KILLER, ganked = fields[7] == "G" and #fields >= 8,
			guid = fields[#fields], class = senderClass }) end
		if not source.deaths then return end
		if name == SPECIAL.UNKNOWN_KILLER and fields[4] ~= "1" and db.profile.dopancake then
			local line = whoShown .. " just PANCAKED from falling or drowning"
			if source.feed then chat(FEED_ICONS .. line .. where .. ".") end
			line = line .. "."
			if source.text then showText(line, "death") end
			if source.sound then playSound(SPECIAL.pancake) end
			return
		end
		if fields[7] == "G" and fields[4] ~= "1" and db.profile.doganked and #fields >= 8 then
			local line = whoShown .. " got ganked by " .. nameShown
			if source.feed then chat(FEED_ICONS .. line .. where .. ".") end
			line = line .. "."
			if source.text then showText(line, "death") end
			if source.sound and not playSound(SPECIAL.ganked) then playHumiliation() end
			return
		end
		local verb = " was " .. (fields[4] == "1" and "defeated" or "killed") .. " by "
		if source.feed then chat(FEED_ICONS .. whoShown .. verb .. KILLER_COLOR .. nameShown .. "|r" .. where .. ".") end
		if source.text then showText(whoShown .. verb .. nameShown .. ".", "death") end
		if source.sound and fields[4] ~= "1" then playHumiliation() end
		return
	end

	local streakCount = tonumber(fields[4])
	local multi = tonumber(fields[5])
	local rank = tonumber(fields[6])
	-- Anything not shaped like a kill is dropped
	if not streakCount or not multi or not rank then return end
	streakCount = math.max(0, math.floor(streakCount))
	multi = math.min(math.max(0, math.floor(multi)), #MULTI_TEXTS)
	rank = math.min(math.max(0, math.floor(rank)), #RANK_SOUNDS)
	if seenRecently(sender .. "|" .. kind .. "|" .. name .. "|" .. streakCount) then return end

	if kind == "K" and fields[9] == "G" and #fields >= 10 and db.profile.dogank then
		local line = whoShown .. " ganked a level " .. (otherLevel and otherLevel > 0 and otherLevel or "?") .. " "
			.. SPECIAL.classColored(name, otherClass) .. ". " .. SPECIAL.FLAIR[math.random(#SPECIAL.FLAIR)]
		if source.feed then chat(FEED_ICONS .. line) end
		if source.text then showText(line, "death") end
		if source.sound then SPECIAL.playGank() end
		return
	end
	if not quietHere then
		SPECIAL.allyEvent({ kind = kind, sender = sender, channel = channel, who = who, other = name,
			streak = streakCount, multi = multi, rank = rank, guid = fields[#fields], class = senderClass })
	end
	-- A friend's big game (they killed a player 10+ levels above them)
	if kind == "K" and fields[9] == "B" and #fields >= 10 and db.profile.dobiggame then
		local line = whoShown .. " took down a level " .. (otherLevel == -1 and "??" or (otherLevel or "?")) .. " "
			.. SPECIAL.classColored(name, otherClass) .. ": BIG GAME HUNTER!"
		if source.feed then chat(FEED_ICONS .. line) end
		if source.text then
			showText(line, "other")
			celebrate("other")
		end
		if source.sound then playSound(SPECIAL.bigGameSound) end
		return
	end

	local rest
	if kind == "U" then
		rest = " defeated " .. nameShown .. " in a duel!"
	else
		rest = " killed " .. nameShown .. "!"
	end
	if streakCount > 1 then rest = rest .. " (" .. streakCount .. " streak)" end
	if kind == "T" then rest = rest .. " [test]" end
	local text = whoShown .. rest

	if source.feed then
		chat(FEED_ICONS .. KILLER_COLOR .. whoShown .. "|r" .. rest)
		if multi > 0 then chat(FEED_ICONS .. KILLER_COLOR .. who .. "|r: " .. MULTI_TEXTS[multi]) end
	end
	if source.text then
		showText(text, "other")
		if multi > 0 then showText(who .. ": " .. MULTI_TEXTS[multi], "other") end
		celebrate("other")
	end
	if source.sound then
		if multi > 0 then
			playSound(MULTI_SOUNDS[multi])
		elseif rank > 0 then
			playSound(RANK_SOUNDS[rank])
		elseif streakCount == 1 and kind ~= "U" and db.profile.doheadshot and SPECIAL.hasHeadshot() then
			playSound(SPECIAL.headshot)
		end
	end
end

-- "1.2.3" -> 1, 2, 3, or nil for anything else (the text comes from other players)
local function parseVersion(text)
	if not usableString(text) or #text > 20 then return nil end
	local a, b, c = strmatch(text, "^(%d+)%.(%d+)%.(%d+)$")
	if not a then return nil end
	return tonumber(a), tonumber(b), tonumber(c)
end

-- true when version text a is higher than version text b
local function isNewerThan(a, b)
	local a1, a2, a3 = parseVersion(a)
	local b1, b2, b3 = parseVersion(b)
	if not (a1 and b1) then return false end
	if a1 ~= b1 then return a1 > b1 end
	if a2 ~= b2 then return a2 > b2 end
	return a3 > b3
end

local function isNewer(text)
	return isNewerThan(text, VERSION)
end

-- Once per session for each newer version seen: tell the player an update is out
local newestSeen
local function noticeVersion(sender, version)
	if not syncConfig().updatenotice or not isNewer(version) then return end
	if newestSeen and not isNewerThan(version, newestSeen) then return end
	newestSeen = version
	local who = safeText(shortName(sender)) or "Someone"
	chat("A newer version is out: " .. who .. " runs " .. TITLE .. " " .. version .. " (you have " .. VERSION
		.. "). Update it with WowUp or CurseForge.")
end

-- ---------------------------------------------------------------------------------------------
-- Guild board: each player's best kill streak and kills this calendar month, shared with
-- guildmates who run the addon (in the "who runs it?" question and answer, and from their
-- kills in guild chat), kept per guild and month so offline players stay on it.
-- ---------------------------------------------------------------------------------------------
SPECIAL.BOARD_MAX = 200 -- players kept per guild

function SPECIAL.monthKey() return date("%Y-%m") end

-- Our own numbers for this month (they start again on the 1st), kept per character by GUID in
-- db.global.mine: AceDB's db.char goes by "first name - realm", which two of our characters with
-- the same first name (and different family names) share. name: our full name once known (with
-- the family name), guild: the guild we were in.
function SPECIAL.myMonth()
	local guid = playerGUID or (type(UnitGUID) == "function" and UnitGUID("player")) or nil
	if not usableString(guid) then
		local c = db.char
		if c.month ~= SPECIAL.monthKey() then
			c.month, c.monthBest, c.monthKills, c.monthDeaths = SPECIAL.monthKey(), 0, 0, 0
		end
		return c
	end
	db.global.mine = db.global.mine or {}
	local m = db.global.mine[guid]
	if not m then
		m = {}
		db.global.mine[guid] = m
		-- First time: take over this month's numbers from db.char, unless another character
		-- with the same first name already did
		local c = db.char
		if c.month == SPECIAL.monthKey() and not c.monthOwner then
			m.month, m.monthBest, m.monthKills, m.monthDeaths = c.month, c.monthBest, c.monthKills, c.monthDeaths
			c.monthOwner = guid
		end
	end
	if m.month ~= SPECIAL.monthKey() then
		m.month, m.monthBest, m.monthKills, m.monthDeaths = SPECIAL.monthKey(), 0, 0, 0
	end
	m.guild = SPECIAL.guildName() or m.guild
	return m
end

-- Our full name ("Given Family"), without the realm: from the guild roster (our GUID's row), or
-- from our own guild message coming back. nil until one of them tells us.
function SPECIAL.myFullName()
	local m = SPECIAL.myMonth()
	if m.name then return m.name end
	-- (the roster, at most every 30 seconds while it hasn't told us)
	local now = GetTime()
	if SPECIAL.nameLookedAt and now - SPECIAL.nameLookedAt < 30 then return nil end
	SPECIAL.nameLookedAt = now
	if type(GetNumGuildMembers) == "function" and type(GetGuildRosterInfo) == "function" and playerGUID then
		pcall(function()
			for i = 1, GetNumGuildMembers() or 0 do
				local row = { GetGuildRosterInfo(i) }
				if row[17] == playerGUID and usableString(row[1]) then
					m.name = strmatch(row[1], "^([^%-]+)") or row[1]
					return
				end
			end
		end)
	end
	return m.name
end
function SPECIAL.learnMyName(sender)
	if not usableString(sender) then return end
	local plain = strmatch(sender, "^([^%-]+)") or sender
	if strfind(plain, " ", 1, true) then SPECIAL.myMonth().name = plain end
end

function SPECIAL.noteMyDeath()
	local m = SPECIAL.myMonth()
	m.monthDeaths = (m.monthDeaths or 0) + 1
end

function SPECIAL.noteMyKill(streakCount)
	local m = SPECIAL.myMonth()
	m.monthKills = (m.monthKills or 0) + 1
	if streakCount > (m.monthBest or 0) then m.monthBest = streakCount end
end

function SPECIAL.guildName()
	if not inGuild() or type(GetGuildInfo) ~= "function" then return nil end
	local ok, name = pcall(GetGuildInfo, "player")
	return ok and usableString(name) and name or nil
end

-- The key a player is kept under on the board: the name as given ("Cora Nado", or just "Cora"),
-- and realm, if any. WoW Forever characters have a family name, which some messages carry and
-- some don't: SPECIAL.boardFind matches a first name alone to the one full name it can mean.
function SPECIAL.boardKey(name)
	if not usableString(name) then return nil end
	local plain = strmatch(name, "^([^%-]+)")
	if not plain then return nil end
	plain = strtrim(plain)
	if plain == "" then return nil end
	local realm = strmatch(name, "%-([^%s%-]+)$")
	return realm and (plain .. "-" .. realm) or plain
end

-- "Cora Nado-Realm" -> "Cora", "Realm"
function SPECIAL.boardFirst(key)
	local first = strmatch(key, "^([^%s%-]+)")
	return first, strmatch(key, "%-([^%s%-]+)$")
end

-- The board's key for a name: a first name alone goes with the only full name starting with it;
-- a full name takes over an entry under its first name alone (merged). create: make the entry.
function SPECIAL.boardFind(board, name, create)
	local key = SPECIAL.boardKey(name)
	if not key then return nil end
	local players = board.players
	local first, realm = SPECIAL.boardFirst(key)
	local bare = realm and (first .. "-" .. realm) or first
	local function others()
		local found, count = nil, 0
		for k in pairs(players) do
			local f, r = SPECIAL.boardFirst(k)
			if k ~= bare and f == first and r == realm then found, count = k, count + 1 end
		end
		return found, count
	end
	if key == bare then
		-- just a first name: the full name it must be, if there's exactly one
		local found, count = others()
		if count == 1 then return found end
	elseif players[bare] and not players[key] then
		-- a full name, and an entry under the first name alone: theirs, if no other full name shares it
		local _, count = others()
		if count == 0 then
			local old = players[bare]
			players[bare] = nil
			old.name = nil
			players[key] = old
		end
	end
	if create and not players[key] then
		local count = 0
		for _ in pairs(players) do count = count + 1 end
		if count >= SPECIAL.BOARD_MAX then return nil end
		players[key] = { best = 0, kills = 0, deaths = 0 }
	end
	return key
end

-- An entry's name to show: without the realm
function SPECIAL.boardShown(key, entry)
	return (strmatch(key, "^([^%-]+)")) or key
end
function SPECIAL.boardNameSeen(entry, name)
	local plain = strmatch(name, "^([^%-]+)") or name
	if not entry.name or (strfind(plain, " ", 1, true) and not strfind(entry.name, " ", 1, true)) then entry.name = plain end
end

-- This month's board for our guild (a new month starts an empty one)
function SPECIAL.board()
	local guild = SPECIAL.guildName()
	if not guild then return nil end
	db.global.boards = db.global.boards or {}
	local board = db.global.boards[guild]
	if not board or board.month ~= SPECIAL.monthKey() then
		board = { month = SPECIAL.monthKey(), players = {}, keyed = true, fullKeys = true }
		db.global.boards[guild] = board
	end
	if not board.keyed then
		-- Before 1.9.0 one player could be on it twice ("Cora" and "Cora Nado"): merge them
		local merged = {}
		for name, entry in pairs(board.players) do
			local key = SPECIAL.boardKey(name)
			if key then
				local first, realm = SPECIAL.boardFirst(key)
				key = realm and (first .. "-" .. realm) or first
				local into = merged[key]
				if not into then
					into = { best = 0, kills = 0, deaths = 0 }
					merged[key] = into
				end
				into.best = math.max(into.best, entry.best or 0)
				into.kills = math.max(into.kills, entry.kills or 0)
				into.deaths = math.max(into.deaths, entry.deaths or 0)
				into.at = math.max(into.at or 0, entry.at or 0)
				SPECIAL.boardNameSeen(into, name)
			end
		end
		board.players, board.keyed = merged, true
	end
	if board.keyed and not board.fullKeys then
		-- Before 2.0.0 the key was the first name: key each entry by the fullest name seen
		local players = {}
		for key, entry in pairs(board.players) do
			local full = entry.name and SPECIAL.boardKey(entry.name)
			local realm = strmatch(key, "%-([^%s%-]+)$")
			if full and realm and not strfind(full, "-", 1, true) then full = full .. "-" .. realm end
			entry.name = nil
			players[full or key] = entry
		end
		board.players, board.fullKeys = players, true
	end
	return board
end

-- A guildmate's numbers (from their messages: checked, capped, and only ever raised)
function SPECIAL.boardNote(name, best, kills, deaths)
	local board = SPECIAL.board()
	if not board or not name then return end
	best, kills, deaths = tonumber(best), tonumber(kills), tonumber(deaths)
	if not best or best < 0 or best > 999 then return end
	if kills and (kills < 0 or kills > 99999) then kills = nil end
	if deaths and (deaths < 0 or deaths > 99999) then deaths = nil end
	local key = SPECIAL.boardFind(board, name, true)
	if not key then return end
	local entry = board.players[key]
	entry.best = math.max(entry.best, math.floor(best))
	if kills then entry.kills = math.max(entry.kills, math.floor(kills)) end
	if deaths then entry.deaths = math.max(entry.deaths or 0, math.floor(deaths)) end
	entry.at = time()
end

-- "<month>\t<best>\t<kills>\t<guild>\t<deaths>": what we add to the who-runs-it question and answer
-- (deaths since 1.0.0, after the guild so older readers still find everything where they expect it)
function SPECIAL.statsFields()
	local m = SPECIAL.myMonth()
	return table.concat({ SPECIAL.monthKey(), tostring(m.monthBest or 0), tostring(m.monthKills or 0),
		cleanField(SPECIAL.guildName() or ""), tostring(m.monthDeaths or 0) }, "\t")
end

-- Take a guildmate's numbers from a V?/V! message, if they are for this month and our guild.
-- trustedGuild: it came through guild chat, so the sender is in our guild whatever it says.
function SPECIAL.readStats(who, fields, trustedGuild)
	if fields[3] ~= SPECIAL.monthKey() then return end
	local guild = SPECIAL.guildName()
	if not guild then return end
	if not trustedGuild and fields[6] ~= cleanField(guild) then return end
	SPECIAL.boardNote(who, fields[4], fields[5], fields[7])
end

-- ---------------------------------------------------------------------------------------------
-- Board sync: everyone's board, merged by keeping the highest value per player. Each player's own
-- numbers only ever rise within a month, so the highest seen is the most up to date one.
--   "B", version, month, guild, kind, "name:best:kills:deaths;..."
--   kind "L": sent at login with our whole board; guildmates answer with "R" (a reply) holding only
--   the entries where they know something higher than anything sent since that "L". Nobody
--   answers an "R", so it ends there. Our own entry never travels in a board (our own messages
--   carry it), and entries naming us are ignored: we know our numbers best.
-- ---------------------------------------------------------------------------------------------
SPECIAL.BOARD_CHUNK = 200   -- characters of entries per message
SPECIAL.BOARD_SEND_MAX = 60 -- entries per board sent (the best ones)
SPECIAL.boardSeen = {}      -- name -> { best, kills, deaths }: the highest sent since the last "L"

local function boardNumber(value, maxValue)
	local n = tonumber(value)
	if not n or n < 0 or n > maxValue then return nil end
	return math.floor(n)
end

-- Note what a board message said, for the "only send what's higher" check
function SPECIAL.boardSaw(name, best, kills, deaths)
	name = SPECIAL.boardKey(name)
	if not name then return end
	local seen = SPECIAL.boardSeen[name]
	if not seen then
		seen = { best = 0, kills = 0, deaths = 0 }
		SPECIAL.boardSeen[name] = seen
	end
	seen.best = math.max(seen.best, best or 0)
	seen.kills = math.max(seen.kills, kills or 0)
	seen.deaths = math.max(seen.deaths, deaths or 0)
end

-- Is a board name this character? By full name once we know it; before that, any name with
-- our first name (as before)
function SPECIAL.isMeOnBoard(name)
	local full = SPECIAL.myFullName()
	if not full then return SPECIAL.isMe(name) end
	local key = SPECIAL.boardKey(name)
	return key ~= nil and (key == full or strmatch(key, "^([^%-]+)") == full)
end

-- Our board's entries (not us), best first; onlyHigher: just those above what was seen
function SPECIAL.boardEntries(onlyHigher)
	local board = SPECIAL.board()
	if not board then return {} end
	local list = {}
	for key, entry in pairs(board.players) do
		if not SPECIAL.isMeOnBoard(key) then
			local seen = SPECIAL.boardSeen[key]
			local higher = not seen or entry.best > seen.best or (entry.kills or 0) > seen.kills
				or (entry.deaths or 0) > seen.deaths
			if not onlyHigher or higher then
				list[#list + 1] = { name = SPECIAL.boardShown(key, entry), best = entry.best, kills = entry.kills or 0, deaths = entry.deaths or 0 }
			end
		end
	end
	table.sort(list, function(a, b)
		if a.best ~= b.best then return a.best > b.best end
		return a.name < b.name
	end)
	while #list > SPECIAL.BOARD_SEND_MAX do table.remove(list) end
	return list
end

-- Send entries as "B" messages to the guild, a few hundred characters each, half a second apart
function SPECIAL.sendBoard(kind, list)
	local guild = SPECIAL.guildName()
	if not guild or #list == 0 or inBG or inArena or not syncConfig().shareguild then return end
	local head = table.concat({ "B", VERSION, SPECIAL.monthKey(), cleanField(guild), kind }, "\t") .. "\t"
	local chunks, current = {}, {}
	local length = 0
	for _, entry in ipairs(list) do
		local item = (entry.name:gsub("[:;\t|]", "")) .. ":" .. entry.best .. ":" .. entry.kills .. ":" .. entry.deaths
		if length + #item + 1 > SPECIAL.BOARD_CHUNK and #current > 0 then
			chunks[#chunks + 1] = table.concat(current, ";")
			current, length = {}, 0
		end
		current[#current + 1] = item
		length = length + #item + 1
		SPECIAL.boardSaw(entry.name, entry.best, entry.kills, entry.deaths)
	end
	if #current > 0 then chunks[#chunks + 1] = table.concat(current, ";") end
	debugPrint("board: sending", #list, "entries in", #chunks, "message(s), kind", kind)
	for i, chunk in ipairs(chunks) do
		C_Timer.After((i - 1) * 0.5, function() sendAddonMessage(head .. chunk, "GUILD") end)
	end
end

-- At login: our whole board to the guild (they merge it and answer with what we lack)
function SPECIAL.boardLoginSync()
	if not syncConfig().shareguild then return end
	C_Timer.After(10, function()
		if not inGuild() or inBG or inArena then return end
		SPECIAL.boardSeen = {}
		SPECIAL.sendBoard("L", SPECIAL.boardEntries(false))
	end)
end

-- A guildmate's board: merge it (highest wins), and answer an "L" with what we know higher
function SPECIAL.readBoard(sender, channel, fields)
	if channel ~= "GUILD" or not syncConfig().shareguild or #fields < 6 then return end
	local guild = SPECIAL.guildName()
	if not guild or fields[3] ~= SPECIAL.monthKey() or fields[4] ~= cleanField(guild) then return end
	local kind = fields[5]
	if kind == "L" and not SPECIAL.boardReplyPending then
		-- a new round: what counts as "seen" starts again with this board
		SPECIAL.boardSeen = {}
	end
	local count = 0
	for item in string.gmatch(fields[6], "[^;]+") do
		count = count + 1
		if count > SPECIAL.BOARD_SEND_MAX then break end
		local name, best, kills, deaths = strmatch(item, "^([^:]+):(%d+):(%d+):(%d+)$")
		name = safeText(name)
		best, kills, deaths = boardNumber(best, 999), boardNumber(kills, 99999), boardNumber(deaths, 99999)
		if name and best then
			SPECIAL.boardSaw(name, best, kills, deaths)
			if not SPECIAL.isMeOnBoard(name) then SPECIAL.boardNote(name, best, kills, deaths) end
		end
	end
	-- Answer a login board once, after a random moment (so others' answers can make ours smaller)
	if kind == "L" and not SPECIAL.boardReplyPending then
		SPECIAL.boardReplyPending = true
		C_Timer.After(1 + math.random() * 3.5, function()
			SPECIAL.boardReplyPending = false
			SPECIAL.sendBoard("R", SPECIAL.boardEntries(true))
		end)
	end
end

-- The top players by best streak (then kills), us included
function SPECIAL.top(count)
	local board = SPECIAL.board()
	if not board then return {} end
	SPECIAL.myFullName()
	local guild, month = SPECIAL.guildName(), SPECIAL.monthKey()
	for _, m in pairs(db.global.mine or {}) do
		-- (a character whose full name we don't know yet goes by its first name)
		local name = m.name or (m == SPECIAL.myMonth() and playerName) or nil
		if name and m.guild == guild and m.month == month and ((m.monthBest or 0) > 0 or (m.monthDeaths or 0) > 0) then
			-- (a first name alone stays as it is: it mustn't land on another character's row)
			local key = m.name and SPECIAL.boardFind(board, name, true) or SPECIAL.boardKey(name)
			if key then
				board.players[key] = { best = m.monthBest or 0, kills = m.monthKills or 0, deaths = m.monthDeaths or 0, at = time() }
			end
		end
	end
	local list = {}
	for key, entry in pairs(board.players) do
		if entry.best > 0 then
			list[#list + 1] = { name = SPECIAL.boardShown(key, entry), best = entry.best, kills = entry.kills, deaths = entry.deaths or 0 }
		end
	end
	table.sort(list, function(a, b)
		if a.best ~= b.best then return a.best > b.best end
		if a.kills ~= b.kills then return a.kills > b.kills end
		return a.name < b.name
	end)
	while #list > count do table.remove(list) end
	return list
end

-- The players who died most this month (us included), most first
function SPECIAL.topDeaths(count)
	local board = SPECIAL.board()
	if not board then return {} end
	SPECIAL.top(1) -- refreshes our own entry
	local list = {}
	for key, entry in pairs(board.players) do
		if (entry.deaths or 0) > 0 then list[#list + 1] = { name = SPECIAL.boardShown(key, entry), deaths = entry.deaths } end
	end
	table.sort(list, function(a, b)
		if a.deaths ~= b.deaths then return a.deaths > b.deaths end
		return a.name < b.name
	end)
	while #list > count do table.remove(list) end
	return list
end

-- "Bob (12) · Alice (9) · Carl (7)" with the best streaks in gold, or nil when nobody has a streak
function SPECIAL.topLine(count)
	local list = SPECIAL.top(count)
	if #list == 0 then return nil end
	local parts = {}
	for i, entry in ipairs(list) do parts[i] = entry.name .. " |cffffd100(" .. entry.best .. ")|r" end
	return table.concat(parts, "  ·  ")
end

-- The board as one chat line: the top killers and the most deaths. One line, because WoW Forever
-- only lets an addon post during the click itself, and several posts at once can arrive out of
-- order. ({skull} and {cross} become raid marker icons in chat; addons can't post other images.)
SPECIAL.CHAT_LIMIT = 255
function SPECIAL.boardLine()
	local top = SPECIAL.top(3)
	if #top == 0 then return nil end
	local parts = {}
	for i, entry in ipairs(top) do parts[i] = i .. ". " .. entry.name .. " (" .. entry.best .. ")" end
	local line = "{skull} Top kill streaks of " .. date("%B") .. ": " .. table.concat(parts, ", ")
	local deaths = SPECIAL.topDeaths(3)
	if #deaths > 0 then
		local d = {}
		for i, entry in ipairs(deaths) do d[i] = entry.name .. " (" .. entry.deaths .. ")" end
		local withDeaths = line .. " {cross} Most deaths: " .. table.concat(d, ", ")
		if #withDeaths <= SPECIAL.CHAT_LIMIT then line = withDeaths end
	end
	return strsub(line, 1, SPECIAL.CHAT_LIMIT)
end

-- Post the board to guild or party chat (only from a click: WoW Forever blocks it otherwise)
function SPECIAL.shareBoard(channel)
	local line = SPECIAL.boardLine()
	if not line then
		chat("Nobody in your guild has a kill streak this month yet.")
		return
	end
	if channel == "GUILD" and not inGuild() then chat("You are not in a guild.") return end
	if channel == "PARTY" then
		channel = groupChannel()
		if not channel then chat("You are not in a group.") return end
	end
	if not pcall(SendChatMessage, line, channel) then chat("Could not post to chat.") end
end

function events.CHAT_MSG_ADDON(prefix, message, channel, sender)
	if prefix ~= PREFIX then return end
	-- Addon message payloads can be secret values in restricted content
	if not usableString(message) or not usableString(sender) then return end
	if #message > 255 then return end
	local fields = { strsplit("\t", message) }
	local isOwn = isOwnSender(sender, fields)
	if isOwn and playerGUID and fields[#fields] == playerGUID then SPECIAL.learnMyName(sender) end
	debugPrint("sync: received from", sender, "via", channel, isOwn and "(our own echo, ignored)" or "", ":", (message:gsub("\t", " ")))
	if isOwn then return end -- our own broadcast coming back
	if overBudget(sender) then return end

	local kind = fields[1]
	-- The session limit (minimap menu): kills, deaths, challenges and help requests from outside it
	-- aren't shown (the guild board and the rest still arrive)
	if (kind == "K" or kind == "U" or kind == "T" or kind == "D" or kind == "C" or kind == "A" or kind == "Y")
		and not SPECIAL.scopeAllowsChannel(channel) then return end
	-- Every message carries the sender's version second
	if kind == "K" or kind == "U" or kind == "T" or kind == "D" or kind == "V?" or kind == "V!" or kind == "R" or kind == "A" or kind == "W" or kind == "B" or kind == "X" or kind == "F?" or kind == "F!" or kind == "G" or kind == "Z" or kind == "C" or kind == "Y" or kind == "P" or kind == "H" then
		noticeVersion(sender, fields[2])
	end
	-- At War: declarations, the war's kills and deaths (War.lua)
	if kind == "Z" then
		if SPECIAL.ns.war then SPECIAL.ns.war.receive(sender, channel, fields) end
		return
	end
	-- Guild bounties (Bounty.lua)
	if kind == "H" then
		if SPECIAL.ns.bounty then SPECIAL.ns.bounty.receive(sender, channel, fields) end
		return
	end
	-- A guildmate's KOS / Do not kill list (Kos.lua)
	if kind == "G" then
		if SPECIAL.ns.kos then SPECIAL.ns.kos.guildReceive(sender, channel, fields) end
		return
	end
	-- Friends asking (or answering) whether we run it (Friends.lua)
	if kind == "F?" or kind == "F!" then
		if SPECIAL.ns.friends then SPECIAL.ns.friends.receive(sender, channel, fields) end
		return
	end
	-- A guildmate's guild board (see SPECIAL.readBoard)
	if kind == "B" then
		SPECIAL.readBoard(sender, channel, fields)
		return
	end
	-- Help requests and "on my way" answers (Aid.lua)
	if kind == "A" or kind == "W" or kind == "X" then
		local aid = SPECIAL.ns.aid
		if aid then
			if kind == "A" then
				aid.receive(sender, channel, fields)
			elseif kind == "W" then
				aid.receiveOnMyWay(sender, channel, fields)
			else
				aid.receiveAvenged(sender, channel, fields)
			end
		end
		return
	end
	-- A friend finished a challenge (Challenges.lua): shown by the settings for where it came from
	if kind == "C" then
		local fromFriend = channel == "WHISPER" and SPECIAL.ns.friends and SPECIAL.ns.friends.acceptsFeed(sender)
		if (channel == "WHISPER" and not fromFriend) or not SPECIAL.ns.challenges then return end
		if SPECIAL.ns.friends and SPECIAL.ns.friends.isMuted(sender) then return end
		local source = channel == "WHISPER" and syncConfig().friends
			or (isGroupMember(sender, channel) and syncConfig().party or syncConfig().guild)
		if SPECIAL.instanceQuiet() then source = { feed = source.feed } end
		local who = safeText(shortName(sender))
		if who and type(fields[3]) == "string" then SPECIAL.ns.challenges.receive(who:gsub("%-.*$", ""), fields[3], source) end
		return
	end
	-- The party leader's team combo setting (Combo.lua)
	if kind == "P" then
		if SPECIAL.ns.combo then SPECIAL.ns.combo.receive(sender, channel, fields) end
		return
	end
	-- A kudos reaction (Kudos.lua checks it was meant for us and for something we just did)
	if kind == "R" then
		if SPECIAL.ns.kudos then SPECIAL.ns.kudos.receive(sender, channel, fields) end
		return
	end
	if kind == "K" or kind == "U" or kind == "T" or kind == "D" or kind == "Y" then
		-- Kills and deaths travel by party/raid/instance or guild only
		-- Whispered: only from a friend (Friends.lua), and shown with the friends' settings
		local fromFriend = channel == "WHISPER" and SPECIAL.ns.friends and SPECIAL.ns.friends.acceptsFeed(sender)
		if channel ~= "WHISPER" or fromFriend then
			-- Friends' sounds play a little quieter than our own
			SPECIAL.quiet = true
			local ok, err = pcall(onFeedMessage, kind, sender, channel, fields)
			SPECIAL.quiet = false
			if not ok then error(err, 0) end
		end
		-- A guildmate's kill streak, live: their best this month is at least this
		if kind == "K" and channel == "GUILD" and syncConfig().shareguild then
			SPECIAL.boardNote(safeText(shortName(sender)), fields[4], nil)
		elseif kind == "D" and fields[4] ~= "1" and channel == "GUILD" and syncConfig().shareguild then
			-- A guildmate died: one more death this month (their own count, when it comes, wins if higher)
			local who = safeText(shortName(sender))
			local board = who and SPECIAL.board()
			local key = board and who and SPECIAL.boardFind(board, who, false)
			local entry = key and board.players[key]
			SPECIAL.boardNote(who, entry and entry.best or 0, nil, ((entry and entry.deaths) or 0) + 1)
		end
	elseif kind == "V?" then
		-- Only answer when the player shares with someone: otherwise stay invisible
		local cfg = syncConfig()
		if cfg.shareparty or cfg.shareguild then
			later(function() sendAddonMessage("V!\t" .. VERSION .. "\t" .. SPECIAL.statsFields(), "WHISPER", sender) end)
		end
		local who = safeText(shortName(sender))
		if who and cfg.shareguild then SPECIAL.readStats(who, fields, channel == "GUILD") end
	elseif kind == "V!" then
		local who, version = safeText(shortName(sender)), safeText(fields[2])
		if not who then return end
		if syncConfig().shareguild then SPECIAL.readStats(who, fields, false) end
		if census then
			if census.names[who] then return end -- answered through party and guild
			census.names[who] = version or "?"
			if census.quiet then return end
		end
		chat(who .. " runs " .. TITLE .. " " .. (version or "?") .. ".")
	end
end

-- At login: ask the guild who runs the addon and print one line with the count. Only when the
-- player shares with the guild (asking makes the addon visible to them) and wants the line.
local CENSUS_DELAY = 10   -- seconds after login: guild info is not ready at once
local CENSUS_WAIT = 6     -- seconds to collect the answers
local MAX_NAMES_SHOWN = 6

local function loginCensus()
	local cfg = syncConfig()
	if not cfg.logincount or not cfg.shareguild then return end
	C_Timer.After(CENSUS_DELAY, function()
		if not inGuild() or not registerPrefix() then return end
		census = { names = {}, quiet = true }
		sendAddonMessage("V?\t" .. VERSION .. "\t" .. SPECIAL.statsFields(), "GUILD")
		C_Timer.After(CENSUS_WAIT, function()
			if not census or not census.quiet then return end -- a manual check took over
			local names = {}
			for name in pairs(census.names) do names[#names + 1] = name end
			census = nil
			table.sort(names)
			if #names == 0 then
				chat("No guildmates online are sharing " .. TITLE .. " kills right now.")
				return
			end
			local line = #names .. (#names == 1 and " guildmate is" or " guildmates are") .. " using " .. TITLE
			if #names <= MAX_NAMES_SHOWN then line = line .. ": " .. table.concat(names, ", ") end
			chat(line .. ".")
			local top = cfg.loginboard and SPECIAL.topLine(3)
			if top then chat("Top killers this month: " .. top) end
		end)
	end)
end

-- Who killed us according to the Death Recap, or nil. The entry with overkill >= 0 is the
-- killing blow; failing that the newest entry.
local function recapKiller()
	if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return nil end
	local ok, recap = pcall(C_DeathRecap.GetRecapEvents)
	if not ok or type(recap) ~= "table" or #recap == 0 then return nil end
	local best, bestTime
	for i, entry in ipairs(recap) do
		if type(entry) == "table" then
			if usableNumber(entry.overkill) and entry.overkill >= 0 then
				best = entry
				break
			end
			local stamp = usableNumber(entry.timestamp) and entry.timestamp or i
			if not bestTime or stamp >= bestTime then best, bestTime = entry, stamp end
		end
	end
	if best and usableString(best.sourceName) then
		return best.sourceName, usableString(best.sourceGUID) and best.sourceGUID or nil
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------
-- Detection: battleground and arena scoreboard
-- ---------------------------------------------------------------------------------------------
local kbBaseline            -- our killing blows at the last scoreboard read, nil = not read yet
local enemyDeaths = {}      -- enemy name -> deaths at the last scoreboard read
local scoreRecheckPending = false
local testScore             -- a made-up scoreboard reading while the kill test runs
SPECIAL.SCORE_JUMP_MAX = 2  -- more killing blows than this in one scoreboard read: a catch-up

local function requestScoreData()
	if type(RequestBattlefieldScoreData) == "function" then pcall(RequestBattlefieldScoreData) end
end

-- One scoreboard row: name, guid (nil with the old API), killing blows, deaths, faction/team
local function readScoreRow(i)
	if C_PvP and C_PvP.GetScoreInfo then
		local ok, info = pcall(C_PvP.GetScoreInfo, i)
		if ok and type(info) == "table" and info.killingBlows ~= nil then
			return info.name, info.guid, info.killingBlows, info.deaths, info.faction
		end
	end
	if type(GetBattlefieldScore) == "function" then
		local name, killingBlows, _, deaths, _, faction = GetBattlefieldScore(i)
		return name, nil, killingBlows, deaths, faction
	end
end

-- The ways our own name can be written on the scoreboard
local function ownNames()
	local names = {}
	local function add(name)
		if usableString(name) then
			names[name] = true
			names[(strsplit("-", name))] = true
		end
	end
	add(playerName)
	add((UnitName("player")))
	add(GetUnitName("player", true))
	return names
end

-- Our first names without realm ("Name" from "Name-Realm"): WoW Forever characters also have a
-- family name, and the scoreboard can list "Name Family" where UnitName gives only "Name".
local function ownFirstNames()
	local bases = {}
	for name in pairs(ownNames()) do
		local base = strsplit("-", name)
		base = strsplit(" ", base)
		if base ~= "" then bases[base] = true end
	end
	return bases
end

-- A scoreboard name that is one of our first names followed by a family name or realm
local function isOurFamilyName(name, bases)
	local first = strmatch(name, "^([^%s%-]+)[%s%-]")
	return first ~= nil and bases[first] == true
end

-- Is this name us (any way our name can be written, or our first name + family name)?
function SPECIAL.isMe(name)
	if not usableString(name) then return false end
	local mine = ownNames()
	return mine[name] or mine[(strsplit("-", name))] or isOurFamilyName(name, ownFirstNames()) or false
end

-- Returns our killing blows and a table of enemy name -> deaths, or nil when our row is not there.
-- report = true prints how our row was found (/sks score).
local function readScoreboard(report)
	local rowCount = type(GetNumBattlefieldScores) == "function" and GetNumBattlefieldScores() or 0
	if not usableNumber(rowCount) or rowCount < 1 then return nil end

	local mineNames, firstNames = ownNames(), ownFirstNames()
	local rows = {}
	local mine, mineByName, family, familyCount = nil, nil, nil, 0
	local guidsReadable = false
	for i = 1, rowCount do
		local name, guid, kb, deaths, faction = readScoreRow(i)
		if usableString(name) then
			local row = { name = name, kb = kb, deaths = deaths, faction = faction }
			rows[#rows + 1] = row
			if usableString(guid) then guidsReadable = true end
			if usableString(guid) and guid == playerGUID then
				mine = row
			elseif mineNames[name] or mineNames[(strsplit("-", name))] then
				mineByName = mineByName or row
			elseif isOurFamilyName(name, firstNames) then
				family, familyCount = row, familyCount + 1
			end
		end
	end
	-- By GUID, else by exact name, else by "first name + family name" if only one row fits
	local how = (mine and "GUID") or (mineByName and "name") or (familyCount == 1 and "first name + family name") or nil
	mine = mine or mineByName or (familyCount == 1 and family or nil)
	if report then
		local names = {}
		for name in pairs(mineNames) do names[#names + 1] = safeText(name) or "?" end
		chat("Scoreboard: " .. rowCount .. " rows, GUIDs " .. (guidsReadable and "readable" or "hidden")
			.. ". Your names: " .. table.concat(names, ", ") .. ".")
		if mine then
			chat("Your row: \"" .. (safeText(mine.name) or "?") .. "\", found by " .. how .. ". Killing blows: "
				.. (usableNumber(mine.kb) and mine.kb or "hidden") .. ".")
		elseif familyCount > 1 then
			chat("Your row: not found. " .. familyCount .. " rows start with your first name, so it can't tell which is you.")
		else
			chat("Your row: not found. First row is \"" .. (safeText(rows[1] and rows[1].name) or "?") .. "\".")
		end
	end
	if not mine then
		debugPrint("scoreboard:", rowCount, "rows, none is ours. We are", playerName, "/", playerGUID, "- first row:", rows[1] and rows[1].name)
		return nil
	end
	-- (during a battleground our killing blows are hidden: that's expected, so not logged)
	if not usableNumber(mine.kb) then return nil end

	local deathsByEnemy = {}
	if not isSecret(mine.faction) then
		for _, row in ipairs(rows) do
			if row ~= mine and not isSecret(row.faction) and row.faction ~= mine.faction and usableNumber(row.deaths) then
				deathsByEnemy[row.name] = row.deaths
			end
		end
	end
	return mine.kb, deathsByEnemy
end

-- Name of our current target if it is a dead enemy: the best guess for who we just killed
local function deadEnemyTargetName()
	local ok, name = pcall(function()
		if UnitExists("target") and UnitIsDeadOrGhost("target") and UnitCanAttack("player", "target") then
			return GetUnitName("target", true)
		end
	end)
	if ok and usableString(name) then return name end
	return nil
end

-- Battleground probe, debug log only: what this client still lets an addon read when the
-- killing blows on the scoreboard and PARTY_KILL's GUIDs are hidden. Reads, never compares
-- a hidden value.
local function shown(value)
	if isSecret(value) then return "<secret>" end
	return tostring(value)
end
SPECIAL.shown = shown

-- Every field of our scoreboard row, and its extra stats
function SPECIAL.probeScore()
	if not debugOn or not (C_PvP and C_PvP.GetScoreInfo) then return end
	local count = type(GetNumBattlefieldScores) == "function" and GetNumBattlefieldScores() or 0
	if not usableNumber(count) then return end
	local mineNames, firstNames = ownNames(), ownFirstNames()
	for i = 1, count do
		local ok, info = pcall(C_PvP.GetScoreInfo, i)
		local name = ok and type(info) == "table" and info.name
		if usableString(name) and (mineNames[name] or mineNames[(strsplit("-", name))] or isOurFamilyName(name, firstNames)) then
			local parts = {}
			for key, value in pairs(info) do
				if type(key) == "string" and type(value) ~= "table" then parts[#parts + 1] = key .. "=" .. shown(value) end
			end
			table.sort(parts)
			debugPrint("probe: our score row:", table.concat(parts, " "))
			if type(info.stats) == "table" then
				for _, stat in ipairs(info.stats) do
					if type(stat) == "table" then
						debugPrint("probe: stat", shown(stat.pvpStatID), shown(stat.name), "=", shown(stat.pvpStatValue))
					end
				end
			end
			return
		end
	end
end

-- Our honor and honorable kills, as far as they are readable
function SPECIAL.probeHonor()
	if not debugOn then return end
	local parts = {}
	for _, api in ipairs({ "GetPVPSessionStats", "GetPVPLifetimeStats" }) do
		local fn = _G[api]
		if type(fn) == "function" then
			local ok, a, b, c = pcall(fn)
			parts[#parts + 1] = api .. "=" .. (ok and (shown(a) .. "," .. shown(b) .. "," .. shown(c)) or "error")
		end
	end
	if type(UnitHonor) == "function" then
		local ok, honor = pcall(UnitHonor, "player")
		parts[#parts + 1] = "UnitHonor=" .. (ok and shown(honor) or "error")
	end
	debugPrint("probe: honor", table.concat(parts, " "))
end

-- Hidden PARTY_KILL GUIDs: can the game still tell us whose they are, without our comparing them?
function SPECIAL.probePartyKill(attackerGUID, targetGUID)
	if not debugOn then return end
	local function tokenOf(guid)
		if type(UnitTokenFromGUID) ~= "function" then return "no API" end
		local ok, token = pcall(UnitTokenFromGUID, guid)
		if not ok then return "error" end
		local isMe = "?"
		if token ~= nil and type(UnitIsUnit) == "function" then
			local ok2, same = pcall(UnitIsUnit, token, "player")
			isMe = ok2 and shown(same) or "error"
		end
		return shown(token) .. " (is us: " .. isMe .. ")"
	end
	debugPrint("probe: PARTY_KILL attacker token", tokenOf(attackerGUID), "- target token", tokenOf(targetGUID))
	if type(GetPlayerInfoByGUID) == "function" then
		local ok, _, _, _, _, _, name = pcall(GetPlayerInfoByGUID, targetGUID)
		debugPrint("probe: PARTY_KILL target name", ok and shown(name) or "error")
	end
end

-- Character statistics whose name mentions killing blows: { { id, name } }, found once
function SPECIAL.killingBlowStats()
	if SPECIAL.kbStats then return SPECIAL.kbStats end
	SPECIAL.kbStats = {}
	if type(GetStatisticsCategoryList) ~= "function" or type(GetCategoryNumAchievements) ~= "function" then
		debugPrint("probe: no statistics API")
		return SPECIAL.kbStats
	end
	local ok, categories = pcall(function() return { GetStatisticsCategoryList() } end)
	if not ok or type(categories) ~= "table" then return SPECIAL.kbStats end
	-- Subcategories too: GetStatisticsCategoryList lists them all on current clients
	for _, category in ipairs(categories) do
		local okCount, count = pcall(GetCategoryNumAchievements, category)
		if okCount and usableNumber(count) then
			for i = 1, math.min(count, 200) do
				local okInfo, id, name = pcall(GetAchievementInfo, category, i)
				if okInfo and usableNumber(id) and usableString(name) and strfind(strlower(name), "killing blow") then
					SPECIAL.kbStats[#SPECIAL.kbStats + 1] = { id = id, name = name }
				end
			end
		end
	end
	debugPrint("probe: found", #SPECIAL.kbStats, "killing-blow statistics in", #categories, "categories")
	return SPECIAL.kbStats
end

-- Their values right now (read after every honorable kill and killing-blow event)
function SPECIAL.probeStats(when)
	if not debugOn or type(GetStatistic) ~= "function" then return end
	local parts = {}
	for _, stat in ipairs(SPECIAL.killingBlowStats()) do
		local ok, value = pcall(GetStatistic, stat.id)
		parts[#parts + 1] = stat.name .. " (" .. stat.id .. ")=" .. (ok and shown(value) or "error")
	end
	if #parts > 0 then debugPrint("probe: stats", when, table.concat(parts, "; ")) end
end

-- Can a hidden GUID be looked up in a table (without comparing it)? Only to see whether the
-- client allows it; nothing is decided on it.
function SPECIAL.probeLookup(guid)
	if not debugOn or not playerGUID then return end
	local ok, result = pcall(function() return ({ [playerGUID] = "us" })[guid] end)
	debugPrint("probe: table lookup of the hidden attacker:", ok and shown(result) or "error")
end

-- Battlegrounds with hidden killing blows (WoW Forever hides PARTY_KILL's GUIDs and the
-- scoreboard's killing blows there). PARTY_KILL still fires, for our killing blows and our
-- party's. It counts as ours (a best guess, on by default and switchable: dobgguess) when we are
-- alive and in combat and our target, an enemy player we saw alive a moment ago, is the one who
-- died: the client clears a target the moment it dies, so that target disappearing within half a
-- second of the killing blow names the victim. Misses kills on enemies we weren't targeting. A
-- group member's killing blow also comes with a unit token: SPECIAL.attackerIsUs tells them apart
-- when the game lets it. When it doesn't, the kill is counted (a friend on the same target may
-- count it too: better than missing kills).
SPECIAL.TARGET_FRESH = 1.5  -- seconds: the target must have been seen alive this recently
SPECIAL.LOST_WINDOW = 0.5   -- seconds between the killing blow and our target disappearing
-- Our target, an enemy player, last seen alive: { name, at = GetTime() }
function SPECIAL.noteTargetAlive()
	local ok, name = pcall(function()
		if UnitExists("target") and UnitIsPlayer("target") and UnitCanAttack("player", "target")
			and not UnitIsDeadOrGhost("target") then
			return GetUnitName("target", true)
		end
	end)
	if ok and usableString(name) then
		-- (the target is remembered first: nothing after this may stop that)
		SPECIAL.targetAlive = { name = name, at = GetTime() }
		local okShared, shared = pcall(SPECIAL.groupOnTarget)
		SPECIAL.targetAlive.shared = okShared and shared or false
	end
end

-- Is someone in our party (our group of five in a battleground) targeting our target too?
function SPECIAL.groupOnTarget()
	-- (all inside pcall, and the secret check before any comparison: in a battleground the game
	-- hides these answers, and comparing a hidden value is an error)
	local ok, shared = pcall(function()
		for i = 1, 4 do
			local unit = "party" .. i
			local exists = UnitExists(unit)
			if not isSecret(exists) and exists then
				local same = UnitIsUnit(unit .. "target", "target")
				if not isSecret(same) and same == true then return true end
			end
		end
		return false
	end)
	return ok and shared == true
end

-- A hidden killing blow's attacker token: us (true), someone else (false), or can't tell (nil)
function SPECIAL.attackerIsUs(tok)
	if tok == nil then return false end
	if not isSecret(tok) and type(tok) == "string" then
		return tok == "player" or tok == "pet" or tok == "vehicle"
	end
	local function same(unit)
		local ok, v = pcall(UnitIsUnit, tok, unit)
		if not ok or isSecret(v) or type(v) ~= "boolean" then return nil end
		return v
	end
	local me, pet = same("player"), same("pet")
	if me or pet then return true end
	if me == false and pet ~= nil then return false end
	return nil
end

-- Debug: what we can see of our target right now, each value readable or <secret>
function SPECIAL.probeTarget(when)
	if not debugOn then return end
	local function get(fn, ...)
		if type(fn) ~= "function" then return "no API" end
		local ok, value = pcall(fn, ...)
		return ok and shown(value) or "error"
	end
	debugPrint("probe: target " .. when .. ": exists=" .. get(UnitExists, "target"), "name=" .. get(GetUnitName, "target", true),
		"player=" .. get(UnitIsPlayer, "target"), "enemy=" .. get(UnitCanAttack, "player", "target"),
		"dead=" .. get(UnitIsDeadOrGhost, "target"), "- last enemy seen alive:",
		SPECIAL.targetAlive and (SPECIAL.targetAlive.name .. string.format(" %.1fs ago", GetTime() - SPECIAL.targetAlive.at)) or "none")
end

-- Our enemy target just disappeared or died: { name, at }, if it was alive a moment before
function SPECIAL.noteTargetLost()
	local alive = SPECIAL.targetAlive
	if not alive or GetTime() - alive.at > SPECIAL.TARGET_FRESH then return end
	local ok, gone = pcall(function()
		-- cleared (what the client does when a target dies), or still targeted and dead; switching
		-- to someone else is the player's own doing, not a death
		if not UnitExists("target") then return true end
		return UnitIsDeadOrGhost("target") and GetUnitName("target", true) == alive.name
	end)
	if not ok or not gone then return end
	SPECIAL.targetLost = { name = alive.name, at = GetTime(), shared = alive.shared }
	SPECIAL.lastTargetClear = SPECIAL.targetLost
	SPECIAL.targetAlive = nil
	debugPrint("bg guess: our target", alive.name, "just disappeared")
	local lost = SPECIAL.targetLost
	SPECIAL.awaitAssist(lost)
	-- A killing blow may be waiting for this
	local pending = SPECIAL.hiddenPending
	if pending and GetTime() - pending <= SPECIAL.LOST_WINDOW then
		SPECIAL.hiddenPending = nil
		SPECIAL.hiddenKillCounts()
	end
end

-- ASSIST!: an enemy we were fighting died, and the killing blow wasn't one we could see as ours
-- (a teammate's, or our pet's: the game never tells addons about a pet's). Our target disappeared,
-- an honorable kill for us came around then (so it died, not stealthed or ran off), no killing
-- blow of ours claimed it, and we're alive and in combat. In battlegrounds and arenas (doassist)
-- and in world PvP (doassistworld, outside instances, where our own killing blows are known).
-- A smaller callout and a stinger (Stingers.lua) a level up for each assist in a row, like
-- multikills: within SPECIAL.ASSIST_WINDOW of the last, and until we die. It counts for nothing.
SPECIAL.ASSIST_WAIT = 1.5    -- seconds after the target disappears: the longest we wait for the honorable kill
SPECIAL.ASSIST_POLL = 0.1
SPECIAL.ASSIST_WINDOW = 30   -- seconds between assists that still climb a level (as multikills)
SPECIAL.assistLevel, SPECIAL.assistAt = 0, nil

-- Are assists on where we are now?
function SPECIAL.assistsHere()
	local profile = db.profile
	if inBG or inArena then return profile.doassist and true or false end
	if not profile.doassistworld then return false end
	local ok, inInstance = pcall(IsInInstance)
	return ok and not isSecret(inInstance) and not inInstance
end

-- As soon as it can be told: once our own killing blow could no longer claim it (LOST_WINDOW, as
-- the kill guess allows) and the honorable kill has come; at the latest ASSIST_WAIT, then no.
function SPECIAL.awaitAssist(lost)
	local function try()
		if lost.claimed then return end
		local hk = SPECIAL.lastHKAt
		if (hk and hk >= lost.at - 1) or GetTime() - lost.at >= SPECIAL.ASSIST_WAIT then
			SPECIAL.checkAssist(lost)
		else
			C_Timer.After(SPECIAL.ASSIST_POLL, try)
		end
	end
	C_Timer.After(SPECIAL.LOST_WINDOW, try)
end

function SPECIAL.checkAssist(lost)
	if not lost or lost.claimed or not SPECIAL.assistsHere() then return end
	-- (already an assist: a teammate we kept alive landed it, Healer.lua)
	local healed = SPECIAL.ns.healer and SPECIAL.ns.healer.assistAt
	if healed and healed >= lost.at - SPECIAL.ASSIST_WAIT then
		debugPrint("assist: no -", lost.name, "- already counted (a teammate we healed got it)")
		return
	end
	-- (world PvP: our own killing blows come through PARTY_KILL)
	local own = SPECIAL.lastOwnKillAt
	if own and own >= lost.at - SPECIAL.ASSIST_WAIT then
		debugPrint("assist: no -", lost.name, "- a killing blow of ours just now")
		return
	end
	local hk = SPECIAL.lastHKAt
	local ok, dead, fighting = pcall(function()
		return UnitIsDeadOrGhost("player") and true or false, UnitAffectingCombat("player") and true or false
	end)
	if not ok or dead then return end
	if not hk or hk < lost.at - 1 then
		debugPrint("assist: no -", lost.name, "disappeared with no honorable kill for us (stealth or out of range?)")
		return
	end
	if not fighting then
		debugPrint("assist: no -", lost.name, "died but we're out of combat")
		return
	end
	debugPrint("assist:", lost.name, "died (honorable kill", string.format("%+.1fs", hk - lost.at) .. "), not our killing blow")
	SPECIAL.assist(lost.name)
end

-- The callout for a level: ASSIST!, then ASSIST x2! and up
function SPECIAL.assistText(level)
	return level > 1 and ("ASSIST x" .. level .. "!") or "ASSIST!"
end

-- The settings' Play button: one assist, as it comes in game. Clicked again within ASSIST_WINDOW it
-- climbs a level (ASSIST x2! and the next sound up), and punches harder while the last still shows.
function SPECIAL.assistPreview()
	local now, p = GetTime(), SPECIAL.assistPlay or {}
	SPECIAL.assistPlay = p
	if p.at and now - p.at <= SPECIAL.ASSIST_WINDOW then p.level = p.level + 1 else p.level = 1 end
	if p.at and now - p.at < SPECIAL.assistStyle(p.stack).life then p.stack = p.stack + 1 else p.stack = 1 end
	p.at = now
	showText(SPECIAL.assistText(p.level), "assist", p.stack)
	celebrate("other")
	if SPECIAL.ns.stingers then SPECIAL.ns.stingers.play(db.profile.assistset, p.level, true) end
end

function SPECIAL.assist(name)
	local now = GetTime()
	if SPECIAL.assistAt and now - SPECIAL.assistAt <= SPECIAL.ASSIST_WINDOW then
		SPECIAL.assistLevel = SPECIAL.assistLevel + 1
	else
		SPECIAL.assistLevel = 1
	end
	SPECIAL.assistAt = now
	local level = SPECIAL.assistLevel
	-- still on screen from the last one: this one punches harder
	local shown = SPECIAL.assistShownAt
	if shown and now - shown < SPECIAL.assistStyle(SPECIAL.assistStack).life then
		SPECIAL.assistStack = (SPECIAL.assistStack or 1) + 1
	else
		SPECIAL.assistStack = 1
	end
	SPECIAL.assistShownAt = now
	if db.profile.doscreen then showText(SPECIAL.assistText(level), "assist", SPECIAL.assistStack) end
	if SPECIAL.ns.stingers then SPECIAL.ns.stingers.play(db.profile.assistset, level) end
	celebrate("other")
end

-- Our target also disappears when WE die (the client clears it), and a teammate's hidden killing
-- blow can land at that moment: so wait a moment, and if we're dead by then it wasn't our kill.
SPECIAL.CONFIRM_WAIT = 0.3 -- (the debug log times target clears and deaths, to check it's enough)
function SPECIAL.hiddenKillCounts()
	local lost = SPECIAL.targetLost
	SPECIAL.targetLost = nil
	if not lost then return end
	lost.claimed = true -- (a killing blow of ours: no assist for it)
	C_Timer.After(SPECIAL.CONFIRM_WAIT, function()
		local ok, dead = pcall(UnitIsDeadOrGhost, "player")
		if not ok or isSecret(dead) or dead then
			debugPrint("bg guess: skipped, we died as our target", lost.name, "disappeared (it was our death, not theirs)",
				string.format("- checked %d ms after the target cleared", math.floor((GetTime() - lost.at) * 1000 + 0.5)))
			return
		end
		if SPECIAL.lastAttackerIsUs == nil and lost.shared then
			-- Could be theirs: the game won't say. Counted anyway (missing a kill is worse).
			debugPrint("bg guess: someone in our group was also on", lost.name,
				"and the game won't say whose killing blow it was - counted anyway")
		end
		SPECIAL.hiddenCount = (SPECIAL.hiddenCount or 0) + 1
		if debugOn then DebugLog.updateKB() end
		debugPrint("bg guess: counted hidden kill #" .. SPECIAL.hiddenCount .. " this match, victim:", lost.name,
			"- attacker token:", SPECIAL.lastAttackerToken or "?")
		registerKill(lost.name, false)
	end)
end

function SPECIAL.hiddenKill()
	if not (inBG or inArena) or not db.profile.dobgguess then return end
	SPECIAL.probeTarget("at the kill")
	local ok, dead, fighting = pcall(function()
		return UnitIsDeadOrGhost("player") and true or false, UnitAffectingCombat("player") and true or false
	end)
	if not ok then return end
	if dead then debugPrint("bg guess: skipped, we are dead") return end
	if not fighting then debugPrint("bg guess: skipped, we are not in combat") return end
	local now = GetTime()
	-- Our target may already be gone (the target change can arrive first), or be dead right now
	SPECIAL.noteTargetLost()
	local lost = SPECIAL.targetLost
	if lost and now - lost.at <= SPECIAL.LOST_WINDOW then
		SPECIAL.hiddenKillCounts()
		return
	end
	SPECIAL.hiddenPending = now
	C_Timer.After(SPECIAL.LOST_WINDOW + 0.1, function()
		if SPECIAL.hiddenPending == now then
			SPECIAL.hiddenPending = nil
			local alive = SPECIAL.targetAlive
			debugPrint("bg guess: skipped, our enemy target didn't disappear with it (last enemy seen alive:",
				alive and alive.name or "none", ")")
		end
	end)
end

function events.CHAT_MSG_COMBAT_HONOR_GAIN(text)
	SPECIAL.matchHonor(text)
end

function events.PLAYER_PVP_KILLS_CHANGED(unit)
	-- Also fires for our raid unit ("raid9") and for other players; only "player" is counted
	if isSecret(unit) or (unit ~= nil and unit ~= "player") then return end
	SPECIAL.lastHKAt = GetTime() -- (an assist waits for this)
	-- An honorable kill: whatever we are waiting on was not a gank
	for pending in pairs(SPECIAL.pendingGanks or {}) do pending.honor = true end
	requestScoreData()
	-- The first answer can arrive before the server has added the killing blow: ask once more
	if not scoreRecheckPending then
		scoreRecheckPending = true
		C_Timer.After(1.5, function()
			scoreRecheckPending = false
			requestScoreData()
		end)
	end
end

function events.UPDATE_BATTLEFIELD_SCORE()
	if debugOn then DebugLog.updateKB() end
	local kb, deathsByEnemy
	if testScore then
		kb, deathsByEnemy = testScore.kb, testScore.deaths
	else
		kb, deathsByEnemy = readScoreboard()
	end
	if not kb then return end

	-- Enemies whose death count rose since the last read
	local fallen = {}
	for name, deaths in pairs(deathsByEnemy) do
		local before = enemyDeaths[name]
		if before and deaths > before then fallen[#fallen + 1] = name end
	end

	local previous = kbBaseline
	kbBaseline, enemyDeaths = kb, deathsByEnemy
	if previous ~= kb then debugPrint("scoreboard: our killing blows", previous, "->", kb) end

	-- First read (the baseline) or a lower count (new match): nothing to announce
	if previous == nil or kb <= previous then return end
	local gained = kb - previous
	-- The match is over, or many at once: the scoreboard catching up (WoW Forever hides killing
	-- blows during a match and shows them all on the final scoreboard), not new kills. Announcing
	-- them would chain a multikill all the way to Holy Shit.
	local okWinner, winner = pcall(GetBattlefieldWinner)
	local over = okWinner and winner ~= nil and not isSecret(winner)
	if over or gained > SPECIAL.SCORE_JUMP_MAX then
		debugPrint("scoreboard:", gained, "killing blows at once", over and "(the match is over)" or "", "- a catch-up, not announced")
		return
	end

	-- If exactly as many enemies died as we got killing blows, it was them. Otherwise fall back
	-- on our dead target, and failing that on a placeholder.
	local victims
	if #fallen == gained then
		victims = fallen
	else
		victims = { deadEnemyTargetName() }
	end
	debugPrint("scoreboard kill:", gained, "killing blow(s), victims:", #fallen == gained and "from enemy deaths" or "from our dead target",
		table.concat(victims, ", "))
	for i = 1, gained do
		registerKill(victims[i] or UNKNOWN_VICTIM, false)
	end
end

-- ---------------------------------------------------------------------------------------------
-- Detection: outside battlegrounds and arenas
-- ---------------------------------------------------------------------------------------------
local credited = {} -- GUID -> GetTime() it was announced (a repeat within seconds is the same death)
local watched = {}  -- GUID -> "alive" | "engaged": NPC targets seen alive
-- GUID -> GUID of whoever landed the killing blow, from PARTY_KILL. PARTY_KILL is exact, so it
-- overrules the target-death guess: a target it credits to a group member is not our kill.
local killedBy = {}
local killedByCount = 0
-- How long a target-death guess waits for PARTY_KILL before it counts (PARTY_KILL can come
-- just after the target turns dead)
local GUESS_DELAY = 0.6

-- A death the game reports twice counts once. Only for a few seconds: the same player dies again
-- and again in world PvP (before 1.13.2 a player we had killed once was never counted again
-- until a zone change).
SPECIAL.CREDIT_SAME = 5

-- An NPC kill (the "Count NPC kills" option): local only. Its callouts and sounds play with a
-- streak of its own, but nothing is sent to anyone, no statistics or guild board change, and the
-- real (player) streak is left as it was. Dying resets the NPC streak too.
function SPECIAL.npcKill(name)
	local real = { streak, deathstreak, multikill, lastKillTime, lastRank, SPECIAL.rotationIndex }
	local npc = SPECIAL.npcState or {}
	streak, deathstreak, multikill, lastKillTime, lastRank = npc[1] or 0, 0, npc[3] or 0, npc[4], npc[5]
	testing = true
	local ok, err = pcall(registerKill, name, false)
	testing = false
	SPECIAL.npcState = { streak, 0, multikill, lastKillTime, lastRank }
	streak, deathstreak, multikill, lastKillTime, lastRank, SPECIAL.rotationIndex = unpack(real, 1, 6)
	if not ok then debugPrint("kill: NPC kill failed:", err) end
end

local function creditKill(guid, name)
	local now = GetTime()
	if credited[guid] and now - credited[guid] < SPECIAL.CREDIT_SAME then
		debugPrint("kill: already counted", guid, "a moment ago")
		return
	end
	credited[guid] = now
	debugPrint("kill: credited", guid, "name", name or "none")
	if strsub(guid, 1, 7) ~= "Player-" then
		SPECIAL.npcKill(name or "an NPC")
		return
	end
	-- (the victim's GUID, for the KOS list's exact match)
	SPECIAL.lastVictimGUID = guid
	registerKill(name, false)
	SPECIAL.lastVictimGUID = nil
end

local function isPlayerGUID(guid)
	return strsub(guid, 1, 7) == "Player-"
end

local function nameFromGUID(guid)
	if isPlayerGUID(guid) and type(GetPlayerInfoByGUID) == "function" then
		local ok, _, _, _, _, _, name = pcall(GetPlayerInfoByGUID, guid)
		if ok and usableString(name) then return name end
	end
	if type(UnitNameFromGUID) == "function" then
		local ok, name = pcall(UnitNameFromGUID, guid)
		if ok and usableString(name) then return name end
	end
	local ok, name = pcall(function()
		if UnitGUID("target") == guid then return (UnitName("target")) end
	end)
	if ok and usableString(name) then return name end
	return nil
end

-- Is this GUID us, or our pet or guardian? (A pet's killing blow is ours.)
local function isOurs(guid)
	if guid == playerGUID then return true end
	local ok, petGUID = pcall(UnitGUID, "pet")
	return ok and usableString(petGUID) and guid == petGUID
end

function events.PARTY_KILL(attackerGUID, targetGUID)
	-- Hidden (secret) GUIDs cannot even be compared: check before anything else
	if not usableString(attackerGUID) or not usableString(targetGUID) then
		-- Ours or a teammate's? The game gives a (hidden) unit token for the attacker when it's us
		-- and none for a teammate's killing blow: in a full Warsong Gulch, the kills with a token
		-- were exactly our 5 on the final scoreboard, the 6 without were teammates' kills on our target.
		-- (Only "is there one" is checked: a hidden token can't be compared.)
		local okTok, tok = false, nil
		if type(UnitTokenFromGUID) == "function" then okTok, tok = pcall(UnitTokenFromGUID, attackerGUID) end
		SPECIAL.lastAttackerToken = not okTok and "error" or (tok == nil and "none") or "a unit"
		if okTok and tok == nil then
			debugPrint("hidden killing blow: a teammate's (no unit for the attacker)")
			if SPECIAL.ns.healer then pcall(SPECIAL.ns.healer.teammateKill, nil) end
			return
		end
		local us = nil -- (not "okTok and ... or nil": that would turn false into nil)
		if okTok then us = SPECIAL.attackerIsUs(tok) end
		SPECIAL.lastAttackerIsUs = us
		if debugOn and okTok then
			local okSame, sameV = pcall(UnitIsUnit, tok, "player")
			debugPrint("probe: attacker token", isSecret(tok) and "<secret>" or tostring(tok),
				"- is us:", not okSame and "error" or isSecret(sameV) and "<secret>" or tostring(sameV))
		end
		if us == false then
			debugPrint("hidden killing blow: a group member's (the game says the attacker isn't us)")
			if SPECIAL.ns.healer then pcall(SPECIAL.ns.healer.teammateKill, nil) end
			return
		end
		debugPrint("hidden killing blow:", us and "ours (the game says so)" or "ours?", SPECIAL.lastAttackerToken)
		SPECIAL.hiddenKill()
		return
	end
	debugPrint("PARTY_KILL attacker", attackerGUID, isOurs(attackerGUID) and "(us)" or "(someone else)", "target", targetGUID)
	-- Remember who got it, so the target-death guess leaves it alone
	if not killedBy[targetGUID] then
		killedByCount = killedByCount + 1
		if killedByCount > 500 then
			wipe(killedBy)
			killedByCount = 1
		end
	end
	killedBy[targetGUID] = attackerGUID
	if not isOurs(attackerGUID) then
		-- a teammate we've been healing landed it: our assist too (Healer.lua)
		if isPlayerGUID(targetGUID) and SPECIAL.ns.healer then pcall(SPECIAL.ns.healer.teammateKill, attackerGUID) end
		-- a group member's killing blow on a player chains into a team combo (Combo.lua)
		if isPlayerGUID(targetGUID) and SPECIAL.ns.combo and not inBG then
			pcall(SPECIAL.ns.combo.memberKill, attackerGUID, targetGUID, nameFromGUID(targetGUID))
		end
		return
	end
	if isPlayerGUID(targetGUID) then
		-- In a battleground or arena the scoreboard counts player kills
		if inBG or inArena then return end
	elseif not db.profile.dopve then
		return
	end
	creditKill(targetGUID, nameFromGUID(targetGUID))
end

-- A death we think is ours. Only a guess: give PARTY_KILL a moment to say who really got it.
-- Where PARTY_KILL does not come (hidden in some content, or our pet's killing blow), it counts.
function SPECIAL.guessKill(guid, name)
	C_Timer.After(GUESS_DELAY, function()
		local attacker = killedBy[guid]
		if attacker then
			debugPrint("death decided by PARTY_KILL:", isOurs(attacker) and "ours" or "someone else's")
			return -- PARTY_KILL already credited it if it was ours
		end
		debugPrint("no PARTY_KILL for", name, "- counting it as ours (guess)")
		creditKill(guid, name)
	end)
end

-- Our pet's kills (the NPC option). The game sends no PARTY_KILL for a pet's killing blow, and
-- the pet's prey is often not our target. The pet's target is remembered (SPECIAL.petPrey) while
-- it fights; when that NPC turns up dead (through any unit the game has for it: pettarget, a
-- nameplate, our target) and no one else tapped it, it's a guess like a target's death.
SPECIAL.petPrey = nil -- { guid, name, engaged }
function SPECIAL.notePetPrey()
	if not db.profile.dopve then return end
	local ok, guid, name, engaged = pcall(function()
		if not UnitExists("pettarget") or UnitIsPlayer("pettarget") or UnitIsDead("pettarget") then return end
		if not UnitCanAttack("player", "pettarget") then return end
		local id = UnitGUID("pettarget")
		if not usableString(id) then return end
		return id, UnitName("pettarget"), UnitAffectingCombat("pettarget") and true or false
	end)
	if not ok or not guid then return end
	local prey = SPECIAL.petPrey
	if prey and prey.guid ~= guid then SPECIAL.checkPetPrey() end -- the pet moved on: did the last one die?
	prey = SPECIAL.petPrey
	if prey and prey.guid == guid then
		prey.engaged = prey.engaged or engaged
		if usableString(name) then prey.name = name end
	else
		SPECIAL.petPrey = { guid = guid, name = usableString(name) and name or nil, engaged = engaged }
		debugPrint("pet: now fighting", name, engaged and "(in combat)" or "")
	end
end

-- Is the pet's last prey dead? unit: one the game just updated (else looked up by GUID)
function SPECIAL.checkPetPrey(unit)
	local prey = SPECIAL.petPrey
	if not prey or not db.profile.dopve then return end
	local ok, state = pcall(function()
		local u = unit
		if not u and type(UnitTokenFromGUID) == "function" then u = UnitTokenFromGUID(prey.guid) end
		if not usableString(u) or not UnitExists(u) then return "gone" end
		local id = UnitGUID(u)
		if not usableString(id) or id ~= prey.guid then return "other" end
		if not UnitIsDead(u) then
			if UnitAffectingCombat(u) then prey.engaged = true end -- (it was hit after the pet picked it)
			return "alive"
		end
		if type(UnitIsTapDenied) == "function" and UnitIsTapDenied(u) then return "denied" end
		return "dead"
	end)
	if not ok or state == "other" or state == "alive" then return end
	SPECIAL.petPrey = nil
	if state == "dead" and prey.engaged then
		debugPrint("pet's prey died:", prey.name)
		SPECIAL.guessKill(prey.guid, prey.name or "an NPC")
	elseif state == "dead" or state == "denied" then
		debugPrint("pet's prey died, not counted:", prey.name, state == "denied" and "(someone else's)" or "(never in combat)")
	else
		debugPrint("pet: lost sight of", prey.name)
	end
end

function events.UNIT_TARGET(unit)
	if unit == "pet" then SPECIAL.notePetPrey() end
end

-- NPC kills (the NPC option), as a fallback for when PARTY_KILL does not arrive: a target we saw
-- alive dies while we fight it and is not tapped by someone else.
local function checkTargetDeath()
	if not db.profile.dopve then return end
	local ok, guid, state, name, fighting = pcall(function()
		if not UnitExists("target") or UnitIsPlayer("target") then return end
		local id = UnitGUID("target")
		if not usableString(id) then return end
		local inCombat = UnitAffectingCombat("player") and true or false
		if UnitIsDead("target") then
			if type(UnitIsTapDenied) == "function" and UnitIsTapDenied("target") then return id, "denied" end
			return id, "dead", (UnitName("target")), inCombat
		end
		if not UnitCanAttack("player", "target") then return end
		if inCombat and UnitAffectingCombat("target") then return id, "engaged" end
		return id, "alive"
	end)
	if not ok or not guid then return end

	if state == "dead" then
		local was = watched[guid]
		watched[guid] = nil
		debugPrint("target died:", name, "seen before as", was, "we are in combat:", fighting)
		if was == "engaged" or (was == "alive" and fighting) then SPECIAL.guessKill(guid, name) end
	elseif state == "denied" then
		watched[guid] = nil
	elseif watched[guid] ~= "engaged" then
		watched[guid] = state
	end
end

function events.UNIT_HEALTH(unit)
	if isSecret(unit) then return end
	if SPECIAL.petPrey and unit ~= "player" and unit ~= "pet" then SPECIAL.checkPetPrey(unit) end
	if unit == "pettarget" then SPECIAL.notePetPrey() end
	if unit ~= "target" then return end
	if inBG or inArena or SPECIAL.assistsHere() then
		SPECIAL.noteTargetLost()
		SPECIAL.noteTargetAlive()
	end
	checkTargetDeath()
end

function events.UPDATE_MOUSEOVER_UNIT()
	Levels.note("mouseover")
end

function events.NAME_PLATE_UNIT_ADDED(unit)
	if usableString(unit) then Levels.note(unit) end
end

function events.PLAYER_TARGET_CHANGED()
	Levels.note("target")
	-- (the last enemy seen alive is kept: a target cleared when it dies mustn't wipe it;
	-- outside battlegrounds only for assists)
	if inBG or inArena or SPECIAL.assistsHere() then
		SPECIAL.noteTargetLost()
		SPECIAL.noteTargetAlive()
	end
	checkTargetDeath()
end

-- We can enter combat with a target we already had: note it as engaged then
-- Deaths the game sends no health update for (our pet's killing blow on our target: it was only
-- noticed on retargeting the corpse): look every DEATH_POLL seconds while we fight, and once more
-- just after (the last kill ends the fight).
SPECIAL.DEATH_POLL = 0.2
function SPECIAL.lookForDeaths()
	checkTargetDeath()
	SPECIAL.checkPetPrey()
	SPECIAL.notePetPrey()
end

function events.PLAYER_REGEN_DISABLED()
	checkTargetDeath()
	SPECIAL.notePetPrey()
	if SPECIAL.deathTicker then SPECIAL.deathTicker:Cancel() end
	SPECIAL.deathTicker = C_Timer.NewTicker(SPECIAL.DEATH_POLL, SPECIAL.lookForDeaths)
end

-- Built-in emotes from kills during the fight
function events.PLAYER_REGEN_ENABLED()
	if SPECIAL.deathTicker then SPECIAL.deathTicker:Cancel(); SPECIAL.deathTicker = nil end
	SPECIAL.lookForDeaths()
	C_Timer.After(SPECIAL.DEATH_POLL, SPECIAL.lookForDeaths)
	C_Timer.After(1, flushEmotes)
	C_Timer.After(0.5, SPECIAL.sendHeld)
end

-- ---------------------------------------------------------------------------------------------
-- Our own death
-- ---------------------------------------------------------------------------------------------
local deathPending = false

-- One death counts once. The game can send PLAYER_DEAD twice for one death (seen with a
-- warlock's pet out): a second one before we're alive again is ignored. (Alive again: PLAYER_ALIVE
-- after a resurrection, or PLAYER_UNGHOST; releasing to a ghost also sends PLAYER_ALIVE, but we
-- are still dead or a ghost then.)
-- A priest's Spirit of Redemption: the game says we died, then that we're alive (as the spirit),
-- then that we died again when the spirit fades. That's one death: while the spirit is up we
-- aren't alive again.
SPECIAL.SPIRIT_IDS = { 27827, 215769 }
function SPECIAL.inSpirit()
	if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return false end
	for _, id in ipairs(SPECIAL.SPIRIT_IDS) do
		local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
		if ok and aura ~= nil and not isSecret(aura) then return true end
	end
	return false
end
function SPECIAL.aliveAgain()
	if SPECIAL.inSpirit() then
		debugPrint("death: alive as Spirit of Redemption: still the same death")
		return
	end
	SPECIAL.deathCounted = nil
	SPECIAL.matchAlive()
end

function events.PLAYER_ALIVE()
	local ok, dead = pcall(UnitIsDeadOrGhost, "player")
	if ok and not isSecret(dead) and not dead then SPECIAL.aliveAgain() else SPECIAL.matchAlive() end
end
function events.PLAYER_UNGHOST() SPECIAL.aliveAgain() end

function events.PLAYER_DEAD()
	-- Timing for the battleground guess (SPECIAL.CONFIRM_WAIT): how long after our target cleared
	-- the game said we died
	local clear = SPECIAL.lastTargetClear
	if clear and (inBG or inArena) and GetTime() - clear.at <= 3 then
		debugPrint(string.format("timing: PLAYER_DEAD %d ms after our target %s cleared (the guess waits %d ms)",
			math.floor((GetTime() - clear.at) * 1000 + 0.5), clear.name, math.floor(SPECIAL.CONFIRM_WAIT * 1000 + 0.5)))
	end
	-- The recap may not be filled in the instant we die: retry briefly, then give up on the name
	if deathPending then return end
	-- (a safety: after two minutes a new PLAYER_DEAD counts anyway, should an alive event be missed)
	if SPECIAL.deathCounted and GetTime() - SPECIAL.deathCounted < 120 then
		debugPrint("death: PLAYER_DEAD again before we were alive: the same death, not counted twice")
		return
	end
	SPECIAL.deathCounted = GetTime()
	deathPending = true
	resetStreakOnDeath()
	local attempts = 0
	local function resolve()
		attempts = attempts + 1
		local ok, killer, killerGUID = pcall(recapKiller)
		if not ok then killer, killerGUID = nil, nil end
		if killer or attempts >= 4 then
			deathPending = false
			debugPrint("death: killer from the recap:", killer or "none", "after", attempts, "tries")
			if debugOn then SPECIAL.dumpRecap(false) end
			registerDeath(killer, false, killerGUID)
		else
			C_Timer.After(0.5, resolve)
		end
	end
	C_Timer.After(0.5, resolve)
end

-- ---------------------------------------------------------------------------------------------
-- Duels and the "prepare" sound, from chat lines
-- ---------------------------------------------------------------------------------------------
-- "%1$s has defeated %2$s in a duel" -> "^(.+) has defeated (.+) in a duel$" and which argument
-- each capture is
local function linePattern(formatString)
	if type(formatString) ~= "string" then return nil end
	local order = {}
	local pattern = formatString:gsub("[%(%)%.%+%-%*%?%[%]%^]", "%%%0")
	pattern = pattern:gsub("%%(%d?)%$?s", function(index)
		order[#order + 1] = tonumber(index) or (#order + 1)
		return "(.+)"
	end)
	return "^" .. pattern .. "$", order
end

-- Returns winner, loser when the line matches the format (argument 1 = winner, 2 = loser)
local function duelResult(message, formatString)
	local pattern, order = linePattern(formatString)
	if not pattern or #order ~= 2 then return nil end
	local first, second = message:match(pattern)
	if not first then return nil end
	local args = {}
	args[order[1]], args[order[2]] = first, second
	return args[1], args[2]
end

local function isMe(name)
	if not usableString(name) then return false end
	local names = ownNames()
	return (names[name] or names[(strsplit("-", name))]) and true or false
end

function events.CHAT_MSG_SYSTEM(message)
	if not usableString(message) then return end
	if db.profile.doprepare and type(DUEL_COUNTDOWN) == "string" and message == format(DUEL_COUNTDOWN, 3) then
		playSound(SOUND_PREPARE)
		return
	end
	local winner, loser = duelResult(message, DUEL_WINNER_KNOCKOUT)
	local fled = false
	if not winner then
		winner, loser = duelResult(message, DUEL_WINNER_RETREAT)
		fled = winner ~= nil
	end
	if not winner then return end
	if isMe(winner) then
		registerKill(loser, true)
	elseif isMe(loser) then
		if fled and db.profile.duelhumiliation then playHumiliation() end
		registerDeath(winner, true)
	end
end

-- Flag captures (Warsong Gulch, Eye of the Storm): the battleground's own line, e.g. "Name captured
-- the Alliance flag!". Only when it is readable and names us exactly; the game plays its own
-- capture fanfare, so this is a callout and sparkles, no sound.
-- Flag sounds: blue = Alliance, red = Horde, Unreal Tournament style. "taken", "dropped" and
-- "returned" are about that colour's flag; "scores" is the team that captured.
-- Warsong Gulch: "The Alliance Flag was picked up by X!", "... dropped by X!", "... returned to
-- its base by X!", "X captured the Horde flag!". Eye of the Storm: "The Horde have captured the flag!"
SPECIAL.FLAG_EVENTS = {
	{ "^the (%a+) flag was picked up", "taken" },
	{ "^the (%a+) flag was dropped", "dropped" },
	{ "^the (%a+) flag was returned", "returned" },
}
SPECIAL.FLAG_COLOR = { alliance = "blue", horde = "red" }
function SPECIAL.flagSound(message)
	if not db.profile.doflagsounds then return end
	local lower = strlower(message)
	for _, rule in ipairs(SPECIAL.FLAG_EVENTS) do
		local faction = strmatch(lower, rule[1])
		local color = faction and SPECIAL.FLAG_COLOR[faction]
		if color then
			playSound("flag_" .. color .. "_" .. rule[2] .. ".ogg")
			return
		end
	end
	-- Captures: the team that scores is the one that took the other side's flag
	local captured = strmatch(lower, " captured the (%a+) flag")
	if captured then
		local scorer = captured == "alliance" and "red" or (captured == "horde" and "blue")
		if scorer then playSound("flag_" .. scorer .. "_scores.ogg") end
		return
	end
	local team = strmatch(lower, "^the (%a+) have captured the flag")
	local color = team and SPECIAL.FLAG_COLOR[team]
	if color then playSound("flag_" .. color .. "_scores.ogg") end
end

function SPECIAL.bgSystem(message)
	debugPrint("bg system:", message)
	if not usableString(message) then return end
	SPECIAL.flagSound(message)
	if not db.profile.doflagcap then return end
	local who = strmatch(message, "^(.-) captured the .- [Ff]lag")
	if not usableString(who) then return end
	local mine = ownNames()
	if not (mine[who] or mine[(strsplit("-", who))] or isOurFamilyName(who, ownFirstNames())) then return end
	local match = SPECIAL.match
	if match then match.caps = (match.caps or 0) + 1 end
	debugPrint("flag capture: ours")
	announce("FLAG CAPTURED!", "rank", 5)
	SPECIAL.feat("flag")
	if db.profile.doscreen then celebrate("rank", 5) end
end

-- Screenshots (the kill/duel/record settings), with what happened written to the debug log.
-- Taken a moment after the kill (as other addons on WoW Forever do), so the callout and
-- sparkles are in the picture.
SPECIAL.SCREENSHOT_DELAY = 0.8
function SPECIAL.screenshotSoon()
	C_Timer.After(SPECIAL.SCREENSHOT_DELAY, SPECIAL.takeScreenshot)
end
function SPECIAL.takeScreenshot()
	if type(Screenshot) ~= "function" then debugPrint("screenshot: no Screenshot() on this client") return end
	local ok, err = pcall(Screenshot)
	debugPrint("screenshot: asked", ok and "ok" or ("error: " .. tostring(err)))
end
function events.SCREENSHOT_SUCCEEDED() debugPrint("screenshot: the game says it succeeded") end
function events.SCREENSHOT_FAILED() debugPrint("screenshot: the game says it FAILED") end

function events.CHAT_MSG_BG_SYSTEM_ALLIANCE(message) SPECIAL.bgSystem(message) end
function events.CHAT_MSG_BG_SYSTEM_HORDE(message) SPECIAL.bgSystem(message) end

function events.CHAT_MSG_BG_SYSTEM_NEUTRAL(message)
	debugPrint("bg system:", message)
	if not usableString(message) or not db.profile.doprepare then return end
	if message:find("30 seconds", 1, true) then playSound(SOUND_PREPARE) end
end

-- ---------------------------------------------------------------------------------------------
-- Zones
-- ---------------------------------------------------------------------------------------------
-- The battleground's or arena's name: the instance's own (GetRealZoneText can still say the
-- zone we queued from while we zone in)
function SPECIAL.matchName()
	local ok, name, kind = pcall(GetInstanceInfo)
	if ok and usableString(name) and (kind == "pvp" or kind == "arena") then return name end
	return nil
end

local function updatePvPInstanceState()
	local _, instanceType = IsInInstance()
	if isSecret(instanceType) then instanceType = nil end
	inArena = (instanceType == "arena")
	inBG = (instanceType == "pvp")
	-- A battleground or arena match: start its summary, or end it when we have left
	if (inBG or inArena) and not SPECIAL.match then
		local zone = type(GetRealZoneText) == "function" and GetRealZoneText() or nil
		SPECIAL.match = SPECIAL.newMatch(SPECIAL.matchName() or (usableString(zone) and zone) or (inArena and "Arena" or "Battleground"))
	elseif (inBG or inArena) and SPECIAL.match then
		-- (again on each zone update: on the way in, the game can still name the zone we queued from)
		SPECIAL.match.zone = SPECIAL.matchName() or SPECIAL.match.zone
	elseif not (inBG or inArena) and SPECIAL.match then
		SPECIAL.matchEnd()
		SPECIAL.match = nil
	end
end

-- Battleground and arena summary: our killing blows (as the addon counted them: in battlegrounds
-- that's the best guess, see SPECIAL.hiddenKill) and our best kill streak in the match. Shown
-- once, when the match ends or when we leave; the card (UI.lua) lets the player share it or not.
function SPECIAL.matchNote(streakCount)
	local match = SPECIAL.match
	if not match then return end
	match.kills = match.kills + 1
	if streakCount > match.best then match.best = streakCount end
end

-- The rest of the summary (2.3.0): what we can read ourselves as the match goes (honor from the
-- chat lines, our honorable kills from the session count, deaths, who we killed and who killed us,
-- our longest life), and the scoreboard at the end. Hidden (secret) scoreboard values are kept as
-- they are: the card may show them, but nothing adds them up or posts them.
function SPECIAL.newMatch(zone)
	local okR, r = pcall(function() return SPECIAL.ns.records and SPECIAL.ns.records.mine() end)
	local before = okR and type(r) == "table" and type(r.streak) == "table" and tonumber(r.streak.v) or 0
	return { zone = zone, kills = 0, best = 0, start = time(), honor = 0, deaths = 0, multi = 0, victims = {},
		killers = {}, lifeFrom = time(), longestLife = 0, hkFrom = SPECIAL.sessionHK(), recordBefore = before }
end

-- Our honorable kills this session (GetPVPSessionStats: readable in battlegrounds, seen in game)
function SPECIAL.sessionHK()
	if type(GetPVPSessionStats) ~= "function" then return nil end
	local ok, hk = pcall(GetPVPSessionStats)
	if ok and usableNumber(hk) then return hk end
	return nil
end

-- Kills and deaths in the match, from SPECIAL.feat
function SPECIAL.matchFeat(name, data)
	local match = SPECIAL.match
	if not match then return end
	if name == "kill" then
		if usableNumber(data.multi) and data.multi > match.multi then
			match.multi = data.multi
			match.multiText = MULTI_TEXTS[data.multi]
		end
		local victim = usableString(data.victim) and (strsplit("-", data.victim))
		if victim and victim ~= UNKNOWN_VICTIM then match.victims[victim] = (match.victims[victim] or 0) + 1 end
	elseif name == "death" then
		match.deaths = match.deaths + 1
		local killer = usableString(data.killer) and (strsplit("-", data.killer))
		if killer and killer ~= SPECIAL.UNKNOWN_KILLER then match.killers[killer] = (match.killers[killer] or 0) + 1 end
		SPECIAL.matchLifeEnds(match)
	end
end
function SPECIAL.matchLifeEnds(match)
	if match.lifeFrom then match.longestLife = math.max(match.longestLife, time() - match.lifeFrom) end
	match.lifeFrom = nil
end
-- Alive again (back from the graveyard): a new life starts
function SPECIAL.matchAlive()
	local match = SPECIAL.match
	if not match or match.lifeFrom then return end
	local ok, dead = pcall(UnitIsDeadOrGhost, "player")
	if ok and not isSecret(dead) and not dead then match.lifeFrom = time() end
end

-- "You have been awarded 12 Honor." (the chat line is readable; the scoreboard's honor is not)
function SPECIAL.matchHonor(text)
	local match = SPECIAL.match
	if not match or not usableString(text) then return end
	local n = tonumber(strmatch(text, "awarded (%d+) [Hh]onor"))
	if n then match.honor = match.honor + n end
end

-- The name the most often in a tally, and how often
function SPECIAL.topOf(list)
	local best, n = nil, 0
	for name, count in pairs(list or {}) do
		if count > n or (count == n and best and name < best) then best, n = name, count end
	end
	return best, n
end

-- The battleground's score from the widgets at the top of the screen ("3/3", "1500/1500"...):
-- the first number of each of the first two that have one. Which side is whose is checked against
-- the debug log (see probeMatch); until then the card shows them in the order the game gives them.
function SPECIAL.readWidgetScore(report)
	local W = C_UIWidgetManager
	if not (W and W.GetTopCenterWidgetSetID and W.GetAllWidgetsBySetID) then
		if report then debugPrint("probe: score widgets: no API") end
		return nil
	end
	local okSet, set = pcall(W.GetTopCenterWidgetSetID)
	local okAll, widgets = pcall(W.GetAllWidgetsBySetID, okSet and set or 0)
	if not okAll or type(widgets) ~= "table" then return nil end
	local getters = { "GetIconAndTextWidgetVisualizationInfo", "GetDoubleStatusBarWidgetVisualizationInfo",
		"GetDoubleStateIconRowVisualizationInfo", "GetTextWithStateWidgetVisualizationInfo" }
	local numbers = {}
	for _, w in ipairs(widgets) do
		local id = type(w) == "table" and w.widgetID
		for _, getter in ipairs(getters) do
			local fn = id and W[getter]
			local ok, info = false, nil
			if fn then ok, info = pcall(fn, id) end
			if ok and type(info) == "table" then
				local parts = {}
				for _, key in ipairs({ "text", "leftBarValue", "rightBarValue", "leftBarMax", "rightBarMax", "tooltip", "state" }) do
					if info[key] ~= nil then parts[#parts + 1] = key .. "=" .. SPECIAL.shown(info[key]) end
				end
				if report then debugPrint("probe: widget", id, "type", SPECIAL.shown(w.widgetType), getter:gsub("VisualizationInfo", ""), table.concat(parts, " ")) end
				if usableNumber(info.leftBarValue) and usableNumber(info.rightBarValue) and #numbers == 0 then
					numbers = { info.leftBarValue, info.rightBarValue }
				elseif usableString(info.text) and #numbers < 2 then
					local n = tonumber(strmatch(info.text:gsub("|c%x%x%x%x%x%x%x%x", ""), "(%d+)%s*/"))
					if n then numbers[#numbers + 1] = n end
				end
			end
		end
	end
	if #numbers >= 2 then return numbers[1], numbers[2] end
	return nil
end

-- Read the end of the match: our scoreboard row (kept as is, hidden or not), the teams, the result,
-- the score and the time
function SPECIAL.matchRead(match)
	match.over = time()
	SPECIAL.matchLifeEnds(match)
	local hk = SPECIAL.sessionHK()
	if hk and match.hkFrom and hk >= match.hkFrom then match.hk = hk - match.hkFrom end
	match.classes, match.teams = {}, {}
	local count = type(GetNumBattlefieldScores) == "function" and GetNumBattlefieldScores() or 0
	if usableNumber(count) and C_PvP and C_PvP.GetScoreInfo then
		for i = 1, count do
			local ok, info = pcall(C_PvP.GetScoreInfo, i)
			if ok and type(info) == "table" then
				local name = usableString(info.name) and info.name
				if name and usableString(info.classToken) then match.classes[(strsplit("-", name))] = info.classToken end
				if usableNumber(info.faction) then match.teams[info.faction] = (match.teams[info.faction] or 0) + 1 end
				if name and SPECIAL.isMe(name) then
					match.row = info
					if usableNumber(info.faction) then match.faction = info.faction end
				end
			end
		end
	end
	local okW, winner = pcall(GetBattlefieldWinner)
	if okW and usableNumber(winner) and match.faction then
		match.result = winner == match.faction and "win" or (winner == 0 or winner == 1) and "loss" or "draw"
	end
	if not match.score1 then match.score1, match.score2 = SPECIAL.readWidgetScore() end
	if C_PvP and C_PvP.GetActiveMatchDuration then
		local ok, secs = pcall(C_PvP.GetActiveMatchDuration)
		if ok and usableNumber(secs) and secs > 0 then match.gameTime = secs end
	end
	SPECIAL.probeMatch(match)
end

-- How long the match took: the game's own clock when it gives one, else ours (from when we came in)
function SPECIAL.matchDuration(match)
	if match.gameTime then return match.gameTime end
	if match.start then return math.max(0, (match.over or time()) - match.start) end
	return nil
end

-- The final scoreboard is readable: killing blows the addon couldn't see during the match (a
-- pet's are never shown to addons) still count for kill challenges and today's kills, quietly (no
-- callouts, no victim). Only for a match seen from the start: after a /reload or joining late,
-- the addon's own count is short and the gap isn't all missed kills.
SPECIAL.LATE_START = 60 -- seconds the addon's match may start after the game's
function SPECIAL.topUpKills(match)
	local kb = match.scoreKB
	if not usableNumber(kb) or not usableNumber(match.kills) then return end
	local missed = kb - match.kills
	if missed <= 0 then return end
	local ours = (match.over or time()) - (match.start or time())
	if match.gameTime and ours < match.gameTime - SPECIAL.LATE_START then
		debugPrint("top-up: skipped", missed, "missed killing blow(s): the addon joined this match late (a /reload?)")
		return
	end
	debugPrint("top-up:", missed, "killing blow(s) the addon couldn't see (scoreboard", kb, "- counted", match.kills .. ")")
	for _ = 1, missed do
		SPECIAL.feat("kill", { victim = UNKNOWN_VICTIM, streak = 0, multi = 0, pvp = true, topUp = true })
	end
end

-- The sample card (/sks summary, the settings' preview button)
function SPECIAL.sampleMatch()
	return { zone = "Warsong Gulch (sample)", kills = 7, best = 4, recordBefore = 3, honor = 312, deaths = 3, hk = 23,
		multi = 2, multiText = MULTI_TEXTS[2], result = "win", faction = 1, score1 = 3, score2 = 1, gameTime = 872,
		victims = { Shadowstep = 3, Brightmane = 1 }, killers = { Grumbletusk = 2 }, longestLife = 250,
		classes = { Shadowstep = "ROGUE", Grumbletusk = "WARRIOR" }, teams = { [0] = 10, [1] = 10 },
		heal = { mine = 38120, team = 100316, share = 0.38, rank = 1, of = 10 },
		saves = 2, lifeline = 12,
		awards = { { key = "heal", label = "Top healer", scope = "bg" }, { key = "stat", label = "Most flag captures", scope = "team" } },
		row = { damageDone = 412880, healingDone = 38120,
			stats = { { name = "Flag Captures", pvpStatValue = 2 }, { name = "Flag Returns", pvpStatValue = 1 } } } }
end

-- Debug: what the summary card got, in one line
function SPECIAL.probeMatch(match)
	if not debugOn then return end
	local victim, v = SPECIAL.topOf(match.victims)
	local killer, k = SPECIAL.topOf(match.killers)
	debugPrint("match summary:", "honor", match.honor, "hk", match.hk, "deaths", match.deaths, "result", match.result,
		"score", match.score1, match.score2, "time", SPECIAL.matchDuration(match), "(game", match.gameTime, ")",
		"top victim", victim, v, "top killer", killer, k, "longest life", match.longestLife, "teams", match.teams[0], match.teams[1])
end

-- Our killing blows on the scoreboard, as the game gives them: a number, a hidden (secret) value
-- (which may still be shown on screen, but not read), or nil when our row isn't there
function SPECIAL.ourScoreKB()
	if not (C_PvP and C_PvP.GetScoreInfo) then return nil end
	local count = type(GetNumBattlefieldScores) == "function" and GetNumBattlefieldScores() or 0
	if not usableNumber(count) then return nil end
	local mineNames, firstNames = ownNames(), ownFirstNames()
	for i = 1, count do
		local ok, info = pcall(C_PvP.GetScoreInfo, i)
		local name = ok and type(info) == "table" and info.name
		if usableString(name) and (mineNames[name] or mineNames[(strsplit("-", name))] or isOurFamilyName(name, firstNames)) then
			return info.killingBlows
		end
	end
	return nil
end

-- Battleground awards: what we did best on the final scoreboard, against everyone in the
-- battleground or else our own team. Only from readable numbers: one hidden value in the set, a
-- team under healer.MIN_TEAM, or nothing to our name, and that award isn't claimed. The lead must
-- be ours alone (a tie isn't an award), except Top healer, which is Healer.lua's TOP HEALER
-- (healer.isTop, ties and its share of the team's healing included) and also says "in the BG"
-- when nobody on the other team healed more. Then the scoreboard's objectives (flag captures,
-- bases assaulted...), each against the same stat on the other rows.
SPECIAL.AWARD_FIELDS = {
	{ key = "damage", field = "damageDone", label = "Top damage" },
	{ key = "kills", field = "killingBlows", label = "Most killing blows" },
	{ key = "hk", field = "honorableKills", label = "Most honorable kills" },
}
SPECIAL.AWARD_MAX = 4     -- awards on the chat line and the card

-- An objective's value on a scoreboard row, by the stat's ID (else its name): readable number or nil.
-- hidden = true when the row has that stat but its value can't be read.
function SPECIAL.rowStat(info, id, name)
	if type(info) ~= "table" or type(info.stats) ~= "table" then return nil end
	for _, stat in ipairs(info.stats) do
		if type(stat) == "table" then
			local same = (usableNumber(id) and usableNumber(stat.pvpStatID) and stat.pvpStatID == id)
				or (not usableNumber(id) and usableString(name) and usableString(stat.name) and stat.name == name)
			if same then
				if usableNumber(stat.pvpStatValue) then return stat.pvpStatValue end
				return nil, true
			end
		end
	end
	return nil
end

-- Our place for one value among some rows: rank (1 + those above us), tied (others level with us),
-- n (rows counted), or nil when any of them can't be read. get(info) returns the value (nil = none,
-- counted as 0), and a second true when it's there but hidden.
function SPECIAL.awardRank(rows, mineRow, mine, get, inSet)
	local rank, tied, n = 1, 0, 0
	for _, info in ipairs(rows) do
		if inSet(info) then
			local v, hidden = get(info)
			if hidden or (v ~= nil and not usableNumber(v)) then return nil end
			v = v or 0
			n = n + 1
			if info ~= mineRow then
				if v > mine then rank = rank + 1 elseif v == mine then tied = tied + 1 end
			end
		end
	end
	return rank, tied, n
end

-- The awards from the final scoreboard's rows: a list of { key, label, scope = "bg" | "team" }
function SPECIAL.matchAwards(match, rows)
	local awards = {}
	local mineRow
	for _, info in ipairs(rows or {}) do
		if type(info) == "table" and usableString(info.name) and SPECIAL.isMe(info.name) then mineRow = info end
	end
	if not mineRow or not usableNumber(mineRow.faction) then return awards end
	local faction = mineRow.faction
	local minTeam = SPECIAL.ns.healer and SPECIAL.ns.healer.MIN_TEAM or 3
	local count = {}
	for _, info in ipairs(rows) do
		if type(info) == "table" then
			-- (a row whose team can't be read could be anyone's: no awards then)
			if not usableNumber(info.faction) then return awards end
			count[info.faction] = (count[info.faction] or 0) + 1
		end
	end
	local others = 0
	for f, c in pairs(count) do if f ~= faction then others = others + c end end
	local teamOK = (count[faction] or 0) >= minTeam
	local bgOK = teamOK and others >= minTeam
	if not teamOK then return awards end
	local function onTeam(info) return type(info) == "table" and usableNumber(info.faction) and info.faction == faction end
	local function anyone(info) return type(info) == "table" end
	-- the best scope where our lead is ours alone (or, allowTie, shared)
	local function scopeOf(mine, get, allowTie)
		if not usableNumber(mine) or mine <= 0 then return nil end
		for _, try in ipairs({ { bgOK and anyone, "bg" }, { onTeam, "team" } }) do
			if try[1] then
				local rank, tied = SPECIAL.awardRank(rows, mineRow, mine, get, try[1])
				if rank == 1 and (allowTie or tied == 0) then return try[2] end
			end
		end
		return nil
	end
	local function add(key, label, scope)
		if scope and #awards < SPECIAL.AWARD_MAX then awards[#awards + 1] = { key = key, label = label, scope = scope } end
	end
	-- Top healer: Healer.lua's rule on our team; "in the BG" when nobody healed more
	local heal = match.heal
	if heal and SPECIAL.ns.healer and SPECIAL.ns.healer.isTop(heal) then
		local get = function(info) return info.healingDone end
		local rank = bgOK and SPECIAL.awardRank(rows, mineRow, heal.mine, get, anyone)
		add("heal", "Top healer", rank == 1 and "bg" or "team")
	end
	for _, a in ipairs(SPECIAL.AWARD_FIELDS) do
		if a.key == "kills" then
			-- objectives go between killing blows and honorable kills
			add(a.key, a.label, scopeOf(mineRow[a.field], function(info) return info[a.field] end))
			for _, stat in ipairs(type(mineRow.stats) == "table" and mineRow.stats or {}) do
				if type(stat) == "table" and usableString(stat.name) and usableNumber(stat.pvpStatValue) then
					local id, name = stat.pvpStatID, stat.name
					add("stat", "Most " .. name:lower(),
						scopeOf(stat.pvpStatValue, function(info) return SPECIAL.rowStat(info, id, name) end))
				end
			end
		else
			add(a.key, a.label, scopeOf(mineRow[a.field], function(info) return info[a.field] end))
		end
	end
	return awards
end

-- "Top healer in the BG, Most killing blows on the team" (the first n awards)
function SPECIAL.awardsText(awards, n)
	local parts = {}
	for i, a in ipairs(awards or {}) do
		if i > (n or #awards) then break end
		parts[#parts + 1] = a.label .. (a.scope == "bg" and " in the BG" or " on the team")
	end
	return table.concat(parts, ", ")
end

-- The line with the awards after it, behind a star raid marker, as many as fit in chat
function SPECIAL.withAwards(line, match)
	local awards = match.awards or {}
	for n = #awards, 1, -1 do
		local full = line .. ". {star} " .. SPECIAL.awardsText(awards, n)
		if #full <= (SPECIAL.CHAT_LIMIT or 255) then return full end
	end
	return line
end

-- The chat line, only when shared: "{skull} Warsong Gulch: 5 killing blows, best kill streak 3".
-- The scoreboard's killing blows when it gives them; a hidden one is tried as it is (the second
-- result says so, and the card falls back to the line without it if chat refuses it).
function SPECIAL.matchLine(match, withoutKB)
	local caps, honor = match.caps or 0, match.honor or 0
	-- "Warsong Gulch (victory, 14:32)": the result and time when known
	local about = {}
	if match.result == "win" or match.result == "loss" then about[#about + 1] = match.result == "win" and "victory" or "defeat" end
	local secs = SPECIAL.matchDuration(match)
	if secs and SPECIAL.ns.ui and SPECIAL.ns.ui.clockText then about[#about + 1] = SPECIAL.ns.ui.clockText(secs) end
	local head = "{skull} " .. match.zone .. (#about > 0 and (" (" .. table.concat(about, ", ") .. ")") or "") .. ": "
	local tail = "best kill streak " .. match.best
		.. (honor > 0 and (", +" .. honor .. " honor") or "")
		.. (caps > 0 and (", " .. caps .. " flag capture" .. (caps == 1 and "" or "s")) or "")
	local kb = match.scoreKB
	if withoutKB then return SPECIAL.withAwards(head .. tail, match) end
	if kb == nil then kb = match.kills end
	if usableNumber(kb) then
		return SPECIAL.withAwards(head .. kb .. " killing blow" .. (kb == 1 and "" or "s") .. ", " .. tail, match)
	end
	-- (a hidden number: its length can't be read, so the awards go only where the rest leaves room
	-- for any count of killing blows)
	local room = SPECIAL.withAwards(head .. "999 killing blows, " .. tail, match):sub(#head + #"999 killing blows, " + #tail + 1)
	local ok, line = pcall(function() return head .. kb .. " killing blows, " .. tail .. room end)
	if ok then return line, true end
	return SPECIAL.withAwards(head .. tail, match)
end

-- Show the card (once a match). fromScoreboard: the match just ended and the scoreboard is still
-- there: ask for it fresh and use its killing blows.
function SPECIAL.matchEnd(fromScoreboard)
	local match = SPECIAL.match
	if not match or match.shown then return end
	match.shown = true
	local function show()
		if fromScoreboard then match.scoreKB = SPECIAL.ourScoreKB() end
		local okRead, err = pcall(SPECIAL.matchRead, match)
		if not okRead then debugPrint("match read:", tostring(err)) end
		if SPECIAL.ns.healer then
			local okHeal, errHeal = pcall(SPECIAL.ns.healer.onMatch, match)
			if not okHeal then debugPrint("healer:", tostring(errHeal)) end
		end
		debugPrint("match over:", match.zone, "- addon counted", match.kills, "killing blows; scoreboard:",
			match.scoreKB, "- best streak", match.best)
		local okAw, awards = pcall(SPECIAL.matchAwards, match, SPECIAL.ns.healer and SPECIAL.ns.healer.scoreRows() or {})
		match.awards = okAw and awards or {}
		if not okAw then debugPrint("awards:", tostring(awards)) end
		debugPrint("awards:", SPECIAL.awardsText(match.awards) ~= "" and SPECIAL.awardsText(match.awards) or "none")
		SPECIAL.topUpKills(match)
		if not db.profile.dobgsummary then return end
		local ui = SPECIAL.ns.ui
		if ui and ui.matchSummary then pcall(ui.matchSummary, match) end
	end
	if fromScoreboard then
		requestScoreData()
		C_Timer.After(1.5, show)
	else
		show()
	end
end

function events.PVP_MATCH_COMPLETE()
	SPECIAL.matchEnd(true)
end

-- The streak survives a /reload (and a quick relog or disconnect): saved as the UI unloads, taken
-- back at load if it is at most CARRY_FOR seconds old
SPECIAL.CARRY_FOR = 600
function SPECIAL.saveStreak()
	db.char.carry = { streak = streak, deaths = deathstreak, rank = lastRank, at = time() }
end
function events.PLAYER_LOGOUT() SPECIAL.saveStreak() end
function SPECIAL.restoreStreak()
	local carry = db.char.carry
	db.char.carry = nil
	if type(carry) ~= "table" or type(carry.at) ~= "number" or time() - carry.at > SPECIAL.CARRY_FOR
		or time() < carry.at then return end
	streak = math.max(0, math.floor(tonumber(carry.streak) or 0))
	deathstreak = math.max(0, math.floor(tonumber(carry.deaths) or 0))
	lastRank = tonumber(carry.rank)
	if streak > 0 then debugPrint("streak carried over:", streak) end
end

function events.ZONE_CHANGED_NEW_AREA()
	if db.profile.dozonechange then
		streak = 0
		deathstreak = 0
		multikill = 0
		lastKillTime = nil
		lastRank = nil
	end
	updatePvPInstanceState()
end

function events.PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi)
	-- Login or /reload, not a zone change: count the guildmates using the addon
	if isInitialLogin or isReloadingUi then
		loginCensus()
		SPECIAL.boardLoginSync()
	end
	playerGUID = UnitGUID("player")
	playerName = UnitName("player")
	SPECIAL.hiddenCount, SPECIAL.hiddenPending, SPECIAL.targetLost, SPECIAL.targetAlive = 0, nil, nil, nil
	updatePvPInstanceState()
	-- New zone, new scoreboard: the killing blows already on it are the baseline
	kbBaseline = nil
	wipe(enemyDeaths)
	requestScoreData()
	C_Timer.After(2, requestScoreData)
	wipe(credited)
	wipe(watched)
	wipe(killedBy)
	killedByCount = 0
	-- First run of 1.0.0 (a new install, or an older version that was set up before): offer the
	-- whole setup once the loading screen is gone, since 1.0.0 has a new setup with new options.
	if not setupShownThisSession and not db.global.setup1Done then
		setupShownThisSession = true
		C_Timer.After(3, function()
			if not db.global.setup1Done then openSetup() end
		end)
	end
	-- After an update: a short note in chat with what's new (a new install doesn't need it)
	local ui = SPECIAL.ns.ui
	if db.global.notesSeen ~= VERSION then
		if db.global.setup1Done then
			-- A few lines in chat (the What's new popup, below, comes after an update from before 2.7.0)
			for _, line in ipairs(SPECIAL.whatsNew(db.global.notesSeen)) do chat(line) end
			-- Updated from before Assists: offer them (once; a new install doesn't get it)
			if db.global.assistsOffer == nil and SPECIAL.versionBefore(db.global.notesSeen or "1", SPECIAL.ASSISTS_SINCE) then
				db.global.assistsOffer = "pending"
			end
			-- Updated from before the Enemy radar (2.8.0): it starts off, and What's new offers it (once)
			if db.global.radarOffer == nil and SPECIAL.versionBefore(db.global.notesSeen or "1", SPECIAL.RADAR_SINCE) then
				db.global.radarOffer = "pending"
				for _, prof in pairs(type(SpicyKillStreaksDB) == "table" and type(SpicyKillStreaksDB.profiles) == "table"
					and SpicyKillStreaksDB.profiles or {}) do
					if type(prof) == "table" then
						if type(prof.radar) ~= "table" then prof.radar = {} end
						if prof.radar.enabled == nil then prof.radar.enabled = false end
					end
				end
				if rawget(db.profile.radar, "enabled") == nil then db.profile.radar.enabled = false end
			end
			-- Updated from before 3.0: What's new opens on 3.0's page (once), and the menu tags the new
			-- pages NEW until they're opened (UI.lua's ST.isNew)
			if db.global.v3Offer == nil and SPECIAL.versionBefore(db.global.notesSeen or "1", SPECIAL.V3_SINCE) then
				db.global.v3Offer = "pending"
				db.global.newTags = SPECIAL.V3_SINCE
			end
			-- Updated from before Emote buttons (2.11.0): What's new shows them (once)
			if db.global.emotesOffer == nil and SPECIAL.versionBefore(db.global.notesSeen or "1", "2.11.0") then
				db.global.emotesOffer = "pending"
			end
			-- Classic WoW became the default theme in 2.7.0: players from before keep the look they
			-- had (Modern, saved as "spicy") unless they had picked Classic WoW
			if SPECIAL.versionBefore(db.global.notesSeen or "1", "2.7.0") then
				for _, prof in pairs(type(SpicyKillStreaksDB) == "table" and type(SpicyKillStreaksDB.profiles) == "table"
					and SpicyKillStreaksDB.profiles or {}) do
					if type(prof) == "table" and prof.theme == nil then prof.theme = "spicy" end
				end
				if db.profile.theme == nil then db.profile.theme = "spicy" end
			end
		end
		db.global.notesSeen = VERSION
	end
	-- What's new, once: 3.0, Emote buttons (2.11), the Enemy radar (2.8), then from before 2.7 the look and Assists
	local g = db.global
	if (g.v3Offer == "pending" or g.emotesOffer == "pending" or g.radarOffer == "pending" or g.assistsOffer == "pending")
		and not SPECIAL.assistsOfferQueued and ui and ui.openWhatsNew then
		SPECIAL.assistsOfferQueued = true
		C_Timer.After(5, function()
			if InCombatLockdown() then SPECIAL.assistsOfferQueued = false return end -- (the next loading screen)
			local older, radar, emotes = g.assistsOffer == "pending", g.radarOffer == "pending", g.emotesOffer == "pending"
			local v3 = g.v3Offer == "pending"
			if not (older or radar or emotes or v3) then return end -- (already shown)
			if g.whatsNewPopup == false then -- (switched off on the Patch notes page: nothing opens, and nothing waits)
				if v3 then g.v3Offer = "shown" end
				if emotes then g.emotesOffer = "shown" end
				if radar then g.radarOffer = "shown" end
				if older then g.assistsOffer = "shown" end
				return
			end
			if v3 then
				pcall(ui.openWhatsNew, older, radar, emotes)
			elseif emotes then
				pcall(ui.openAssistsNews, "emotes", older, radar)
			elseif radar then
				pcall(ui.openAssistsNews, "radar", older, false)
			else
				pcall(ui.openAssistsNews, 1)
			end
			if v3 then g.v3Offer = "shown" end
			if emotes then g.emotesOffer = "shown" end
			if radar then g.radarOffer = "shown" end
			if older then g.assistsOffer = "shown" end
		end)
	end
end

-- Is version a (like "2.6.1") older than b?
SPECIAL.ASSISTS_SINCE = "2.7.0"
SPECIAL.RADAR_SINCE = "2.8.0"
SPECIAL.V3_SINCE = "3.0.0"
function SPECIAL.versionBefore(a, b)
	local function parts(v)
		local x, y, z = strmatch(tostring(v or ""), "^(%d+)%.?(%d*)%.?(%d*)")
		return tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
	end
	local a1, a2, a3 = parts(a)
	local b1, b2, b3 = parts(b)
	if a1 ~= b1 then return a1 < b1 end
	if a2 ~= b2 then return a2 < b2 end
	return a3 < b3
end

-- The update note: the new features in every version since the one we last saw (PatchNotes.lua),
-- a few lines at most, then where to read the rest. Fixes alone just get the one line.
SPECIAL.WHATS_NEW_MAX = 3
function SPECIAL.whatsNew(lastSeen)
	local news, more = {}, 0
	for i, notes in ipairs(SPECIAL.ns.patchNotes or {}) do
		if notes.version == lastSeen or i > 10 then break end
		for _, item in ipairs(notes.new or {}) do
			if #news < SPECIAL.WHATS_NEW_MAX then
				news[#news + 1] = "  |cffff8a4a" .. item[1] .. "|r: " .. item[2]
			else
				more = more + 1
			end
		end
	end
	local lines = {}
	if #news == 0 then
		lines[1] = "Updated to " .. VERSION .. " (fixes). Details: |cffffd100/sks news|r"
		return lines
	end
	lines[1] = "Updated to " .. VERSION .. ". New:"
	for _, line in ipairs(news) do lines[#lines + 1] = line end
	lines[#lines + 1] = (more > 0 and ("  ...and " .. more .. " more. ") or "  ") .. "All of it: |cffffd100/sks news|r"
	return lines
end

-- ---------------------------------------------------------------------------------------------
-- Tests: work anywhere, change no statistics, send nothing to other players
-- ---------------------------------------------------------------------------------------------
local function runTest(what)
	-- A test leaves the real streak alone: the kill or death runs, then the streak state comes back
	local saved = { streak, deathstreak, multikill, lastKillTime, lastRank, SPECIAL.rotationIndex }
	local function restore()
		streak, deathstreak, multikill, lastKillTime, lastRank, SPECIAL.rotationIndex = unpack(saved, 1, 6)
	end
	if what == "kill" then
		-- Feed the real scoreboard code a made-up scoreboard: a first reading (the baseline), then
		-- one more killing blow for us and one more death for "Test-Victim", delivered twice the
		-- way the game repeats its events. That must come out as exactly one kill.
		local savedBaseline, savedDeaths = kbBaseline, enemyDeaths
		kbBaseline, enemyDeaths = nil, {}
		testing = true
		local ok, err = pcall(function()
			testScore = { kb = 0, deaths = { ["Test-Victim"] = 0 } }
			events.UPDATE_BATTLEFIELD_SCORE()
			testScore = { kb = 1, deaths = { ["Test-Victim"] = 1 } }
			events.UPDATE_BATTLEFIELD_SCORE()
			events.UPDATE_BATTLEFIELD_SCORE()
		end)
		testScore = nil
		testing = false
		restore()
		kbBaseline, enemyDeaths = savedBaseline, savedDeaths
		if not ok then chat("Test kill failed: " .. tostring(err)) end
	elseif what == "death" then
		testing = true
		local ok, err = pcall(registerDeath, "Test-Killer", false)
		testing = false
		restore()
		if not ok then chat("Test death failed: " .. tostring(err)) end
	elseif what == "prepare" then
		playSound(SOUND_PREPARE)
	elseif what == "humiliation" then
		playHumiliation()
	elseif what == "emote" then
		-- Really sends: the kill emote and message, as set, with "Test-Victim"
		local profile = db.profile
		if not profile.dotxtemote and profile.doemote == "none" then
			chat("No kill emote is set: turn on \"Send a custom emote message\" or pick an emote on the General tab.")
			return
		end
		-- The built-in emote goes the automatic way a kill's does; the message is sent from this command
		if profile.doemote ~= "none" then social("emote", profile.doemote, nil) end
		if profile.dotxtemote then
			readyText = fill(profile.ksemote, { k = UnitName("player"), v = "Test-Victim", s = 1 })
			sendReadyEmote()
		end
	elseif what == "reset" then
		streak, deathstreak, multikill, lastKillTime, lastRank = 0, 0, 0, nil, nil
		chat("Current streaks reset.")
	else
		chat("Tests: /sks test kill, /sks test death, /sks test prepare, /sks test emote (really sends it). "
			.. "Effects: /sks preview kill|rank|multi|big|death|other. Sync: /sks synctest, /sks who. Move: /sks unlock")
	end
end
runTest = SPECIAL.anyway(runTest)

-- ---------------------------------------------------------------------------------------------
-- First-run setup: a small window that walks through the main choices. Opens once on the first
-- login (account-wide), and again with /sks setup or the button on the General tab.
-- ---------------------------------------------------------------------------------------------
local setupFrame

local FLARE_PRESETS = {
	{ key = "full", name = "Full flare", desc = "Animated text, sparkles and screen flash",
		fx = { fancytext = true, sparkles = true, flash = true }, screen = true },
	{ key = "text", name = "Text only", desc = "Animated text, no sparkles or flash",
		fx = { fancytext = true, sparkles = false, flash = false }, screen = true },
	{ key = "plain", name = "Plain", desc = "Simple red lines, like the original addon",
		fx = { fancytext = false, sparkles = false, flash = false }, screen = true },
	{ key = "off", name = "Sounds only", desc = "Nothing on screen",
		fx = { fancytext = false, sparkles = false, flash = false }, screen = false },
}

local function currentPreset()
	local fx, profile = fxConfig(), db.profile
	for _, preset in ipairs(FLARE_PRESETS) do
		local match = (profile.doscreen and true or false) == preset.screen
		for key, value in pairs(preset.fx) do
			if (fx[key] and true or false) ~= value then match = false end
		end
		if match then return preset.key end
	end
	return nil
end

local function makeButton(parent, text, width, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width, 24)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local function makeCheck(parent, label, get, set)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(26, 26)
	local text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("LEFT", cb, "RIGHT", 2, 1)
	text:SetText(label)
	cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	cb.refresh = function() cb:SetChecked(get() and true or false) end
	return cb
end

local function finishSetup(skipped)
	db.global.setupDone, db.global.sharingShown, db.global.setup1Done = true, true, true
	if setupFrame then setupFrame:Hide() end
	setAnchorUnlocked(false)
	if skipped then
		chat("Setup skipped. Type /sks setup to run it again, or /sks for all options.")
	else
		chat("All set! Type /sks for all options.")
	end
end

local function buildSetup()
	local f = CreateFrame("Frame", "SpicyKillStreaksSetup", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetSize(480, 340)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		f:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		f:SetBackdropBorderColor(1, 0.45, 0.22, 1)
	else
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
	end
	tinsert(UISpecialFrames, "SpicyKillStreaksSetup") -- Escape closes it

	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(CHILLI)
	icon:SetSize(36, 36)
	icon:SetPoint("TOPLEFT", 14, -12)
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
	local stepLabel = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	stepLabel:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() finishSetup(true) end)

	local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	body:SetPoint("TOPLEFT", 18, -62)
	body:SetWidth(444)
	body:SetJustifyH("LEFT")
	body:SetJustifyV("TOP")
	body:SetSpacing(2)

	local back = makeButton(f, "Back", 90)
	back:SetPoint("BOTTOMLEFT", 12, 12)
	local nextButton = makeButton(f, "Next", 90)
	nextButton:SetPoint("BOTTOMRIGHT", -12, 12)
	local skip = makeButton(f, "Skip setup", 100, function() finishSetup(true) end)
	skip:SetPoint("BOTTOM", 0, 12)

	-- Each step: title, text, and its own widgets in a page frame
	local steps = {}
	local function addStep(stepTitle, text, build)
		local page = CreateFrame("Frame", nil, f)
		page:SetPoint("TOPLEFT", 18, -170)
		page:SetPoint("BOTTOMRIGHT", -18, 44)
		page:Hide()
		local refreshers = {}
		if build then build(page, refreshers) end
		steps[#steps + 1] = { title = stepTitle, text = text, page = page, refreshers = refreshers }
	end

	addStep("Welcome to " .. TITLE .. "!",
		"Announcer voices, combat text and sparkles when you land killing blows: killing sprees, "
		.. "multikills and duel wins.\n\nThis quick setup takes about 30 seconds. You can change "
		.. "everything later with |cffffd100/sks|r.",
		function(page)
			makeButton(page, "Play a sample", 140, function() preview("rank") end):SetPoint("TOPLEFT", 0, 0)
		end)

	addStep("Pick a voice",
		"Choose the announcer. Click a voice to hear it.",
		function(page, refreshers)
			local packs = { { "male", "Male" }, { "female", "Female" }, { "sexy", "Sexy" }, { "baby", "Baby" },
				{ "flamboyant", "Flamboyant" }, { "zealot", "Zealot" }, { "trailer", "Movie Trailer" },
				{ "nature", "Documentary" }, { "inquisitor", "Inquisitor" } }
			local buttons = {}
			for i, pack in ipairs(packs) do
				local b = makeButton(page, pack[2], 100, function()
					db.profile.soundpack = pack[1]
					local was = db.profile.dosound
					db.profile.dosound = true -- the sample plays even with sounds off
					playSound(RANK_SOUNDS[2])
					db.profile.dosound = was
					for _, r in ipairs(refreshers) do r() end
				end)
				b:SetPoint("TOPLEFT", ((i - 1) % 4) * 108, -math.floor((i - 1) / 4) * 30)
				buttons[i] = { button = b, key = pack[1], label = pack[2] }
			end
			refreshers[#refreshers + 1] = function()
				for _, entry in ipairs(buttons) do
					entry.button:SetText(db.profile.soundpack == entry.key and ("> " .. entry.label .. " <") or entry.label)
				end
			end
			local sound = makeCheck(page, "Play sounds", function() return db.profile.dosound end,
				function(value) db.profile.dosound = value end)
			sound:SetPoint("TOPLEFT", 0, -66) -- below the two rows of voice buttons
			refreshers[#refreshers + 1] = sound.refresh
		end)

	addStep("How much flare?",
		"What should appear on screen when you get a kill? Each choice plays a preview.",
		function(page, refreshers)
			local rows = {}
			for i, preset in ipairs(FLARE_PRESETS) do
				local b = makeButton(page, preset.name, 120, function()
					for key, value in pairs(preset.fx) do fxConfig()[key] = value end
					db.profile.doscreen = preset.screen
					if preset.screen then preview("rank") else playSound(RANK_SOUNDS[3]) end
					for _, r in ipairs(refreshers) do r() end
				end)
				b:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
				local desc = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				desc:SetPoint("LEFT", b, "RIGHT", 10, 0)
				desc:SetText(preset.desc)
				rows[i] = { button = b, key = preset.key, name = preset.name }
			end
			local move = makeButton(page, "Move it", 90, function()
				setAnchorUnlocked(not anchorUnlocked)
				chat(anchorUnlocked and "Drag the orange box to where you want the text. It locks when setup closes."
					or "Position locked.")
			end)
			move:SetPoint("TOPRIGHT", 0, 0)
			refreshers[#refreshers + 1] = function()
				local active = currentPreset()
				for _, row in ipairs(rows) do
					row.button:SetText(row.key == active and ("> " .. row.name .. " <") or row.name)
				end
			end
		end)

	addStep("What counts as a kill",
		"Only your own killing blows count, not kills your group finishes. Players count everywhere; "
		.. "creatures only if you want them to.",
		function(page, refreshers)
			local options = {
				{ "Count NPC kills too (spammy, but great for trying it out)", function() return db.profile.dopve end,
					function(v) db.profile.dopve = v end },
			}
			for i, option in ipairs(options) do
				local cb = makeCheck(page, option[1], option[2], option[3])
				cb:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
				refreshers[#refreshers + 1] = cb.refresh
			end
		end)

	addStep("Better with friends",
		"This is where it gets |cffff7733spicy|r: when a guildmate or party member lands a killing "
		.. "spree, your screen lights up too, and when they get humiliated, everyone hears it.\n\n"
		.. "Sharing is |cff33ff33on by default|r. Your kills and deaths (who, streak, levels) go as hidden addon "
		.. "messages to party and guild members who run " .. TITLE .. ". Nobody else sees a thing.",
		function(page, refreshers)
			local party = makeCheck(page, "Share with my party (also raid, battleground and arena)",
				function() return syncConfig().shareparty end, function(v) syncConfig().shareparty = v end)
			party:SetPoint("TOPLEFT", 0, 0)
			local guild = makeCheck(page, "Share with my guild",
				function() return syncConfig().shareguild end, function(v) syncConfig().shareguild = v end)
			guild:SetPoint("TOPLEFT", 0, -28)
			refreshers[#refreshers + 1] = party.refresh
			refreshers[#refreshers + 1] = guild.refresh
			makeButton(page, "Preview a friend's kill", 170, function() preview("other") end):SetPoint("TOPLEFT", 0, -64)
			local hint = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			hint:SetPoint("LEFT", page, "TOPLEFT", 180, -76)
			hint:SetText("What you see from others: /sks > Sync")
		end)
	local sharingStep = #steps

	addStep("You're ready!",
		"|cffffd100/sks|r  all options\n|cffffd100/sks preview|r  show off the effects\n"
		.. "|cffffd100/sks test kill|r  simulate a kill\n|cffffd100/sks unlock|r  move the text\n"
		.. "|cffffd100/sks setup|r  this setup again\n|cffffd100/sks news|r  what's new in each version",
		function(page)
			makeButton(page, "Simulate a kill", 140, function() runTest("kill") end):SetPoint("TOPLEFT", 0, 0)
		end)

	local current = 1
	local function show(index)
		current = math.max(1, math.min(index, #steps))
		for i, step in ipairs(steps) do step.page:SetShown(i == current) end
		local step = steps[current]
		title:SetText(step.title)
		stepLabel:SetText("Step " .. current .. " of " .. #steps)
		body:SetText(step.text)
		for _, refresh in ipairs(step.refreshers) do refresh() end
		if current == sharingStep then db.global.sharingShown = true end
		back:SetEnabled(current > 1)
		skip:SetShown(current < #steps)
		nextButton:SetText(current == #steps and "Finish" or "Next")
	end
	back:SetScript("OnClick", function() show(current - 1) end)
	nextButton:SetScript("OnClick", function()
		if current == #steps then finishSetup(false) else show(current + 1) end
	end)
	f.showStep = show
	f.sharingStep = sharingStep
	return f
end

-- atSharing: open on the sharing screen (shown once to players who set up an older version)
openSetup = function(atSharing)
	if SPECIAL.ns.ui and SPECIAL.ns.ui.openSetup then
		local ok, err = pcall(SPECIAL.ns.ui.openSetup, atSharing)
		if ok then return end
		chat("The new setup failed to open (" .. tostring(err) .. "); showing the classic one.")
	end
	if not setupFrame then
		local ok, result = pcall(buildSetup)
		if not ok then
			chat("Could not open the setup window: " .. tostring(result))
			return
		end
		setupFrame = result
	end
	setupFrame.showStep(atSharing and setupFrame.sharingStep or 1)
	setupFrame:Show()
end

-- Snooze: "off", or minutes (30 when nil)
function SPECIAL.snooze(arg)
	if arg == "off" then
		db.global.snoozeUntil = 0
		chat("Snooze off: sounds are back on.")
		return
	end
	local minutes = tonumber(arg) or 30
	minutes = math.min(math.max(1, math.floor(minutes)), 24 * 60)
	db.global.snoozeUntil = time() + minutes * 60
	chat("Sounds snoozed for " .. minutes .. " minutes (until " .. date("%H:%M", db.global.snoozeUntil)
		.. "). /sks snooze off turns them back on.")
	local untilTime = db.global.snoozeUntil
	C_Timer.After(minutes * 60, function()
		if db.global.snoozeUntil == untilTime then chat("Snooze over: sounds are back on.") end
	end)
end

function SPECIAL.snoozedUntil()
	local t = db.global.snoozeUntil or 0
	return t > time() and t or nil
end

-- Play a sound whatever the sound settings say (the sound board, setup samples)
function SPECIAL.playForced(file)
	SPECIAL.forceSound = true
	local ok, played = pcall(function()
		if file == "humiliation" then return playHumiliation() end
		return playSound(file)
	end)
	SPECIAL.forceSound = false
	return ok and played
end

-- Every sound with when it plays: { section = "..." } or { label, when, file }
function SPECIAL.soundBoard()
	local function multiName(i)
		return (MULTI_TEXTS[i]:gsub("!", ""):gsub("H O L Y  S H I T", "Holy Shit")
			:gsub("(%a)(%w*)", function(a, b) return a .. strlower(b) end))
	end
	local board = {
		{ section = "Kill streak (kills in a row without dying)" },
		{ "Headshot", "Your first kill of a streak", SPECIAL.headshot },
		{ "First Blood", "Your first kill of the day (instead of Headshot)", SPECIAL.firstblood },
		{ "Ownage", "2 kills in a row", RANK_SOUNDS[1] },
		{ "Killing Spree", "3 kills in a row", RANK_SOUNDS[2] },
		{ "Rampage", "4 kills in a row", RANK_SOUNDS[3] },
		{ "Dominating", "5 kills in a row", RANK_SOUNDS[4] },
		{ "Unstoppable", "6 kills in a row", RANK_SOUNDS[5] },
		{ "Wicked Sick", "7 kills in a row", RANK_SOUNDS[7] },
		{ "Godlike", "8 kills in a row, and every kill after (Flamboyant takes turns with Diva and Fabulous)", RANK_SOUNDS[6] },
		{ "Bonus", "Keep the streak going: there are a few secrets further up. Find out in game." },
		{ section = "Multikills (each kill within 30 seconds of the last)" },
	}
	for i = 1, #MULTI_SOUNDS do
		board[#board + 1] = { multiName(i), (i + 1) .. " kills in a row, quickly", MULTI_SOUNDS[i] }
	end
	for _, entry in ipairs({
		{ section = "Special moments" },
		{ "Retribution", "You kill someone who killed you in the last hour", SPECIAL.retribution },
		{ "Big Game Hunter", "You kill a player 10+ levels above you (or ??)", SPECIAL.bigGameSound },
		{ "Got ganked", "A player 10+ levels above you (or ??) kills you", SPECIAL.ganked },
		{ "Pancake", "You or a friend die from falling, drowning or lava", SPECIAL.pancake },
		{ "Humiliation", "You die (the voice is picked under Sounds)", "humiliation" },
		{ "Prepare", "A battleground or duel is about to start (if switched on)", SOUND_PREPARE },
		{ section = "Capture the flag (blue = Alliance, red = Horde)" },
		{ "Blue flag taken", "The Alliance flag is picked up", "flag_blue_taken.ogg" },
		{ "Blue flag dropped", "The Alliance flag is dropped", "flag_blue_dropped.ogg" },
		{ "Blue flag returned", "The Alliance flag goes back to its base", "flag_blue_returned.ogg" },
		{ "Blue team scores", "The Alliance captures a flag", "flag_blue_scores.ogg" },
		{ "Red flag taken", "The Horde flag is picked up", "flag_red_taken.ogg" },
		{ "Red flag dropped", "The Horde flag is dropped", "flag_red_dropped.ogg" },
		{ "Red flag returned", "The Horde flag goes back to its base", "flag_red_returned.ogg" },
		{ "Red team scores", "The Horde captures a flag", "flag_red_scores.ogg" },
		{ section = "At War" },
		{ "War declared", "Your guild declares war on another guild", 2177534 },
		{ "War kill", "You kill a member of that guild (+Scoville)", 566261 },
		{ "New tier", "You reach a new Scoville tier (three horns, in turn)", 1030922 },
		{ "Kill goal reached", "Your guild reaches the war's kill goal", 567423 },
		{ "War over", "A war ends some other way", 2177533 },
	}) do board[#board + 1] = entry end
	return board
end

-- ---------------------------------------------------------------------------------------------
-- Options
-- ---------------------------------------------------------------------------------------------
local function toggle(key, name, order, desc)
	return {
		type = "toggle", name = name, desc = desc, order = order, width = "full",
		get = function() return db.profile[key] end,
		set = function(_, value) db.profile[key] = value end,
	}
end

local function input(key, name, order, desc)
	return {
		type = "input", name = name, desc = desc, order = order, width = "full",
		get = function() return db.profile[key] end,
		set = function(_, value) db.profile[key] = value end,
	}
end

local function fxToggle(key, name, order, desc)
	return {
		type = "toggle", name = name, desc = desc, order = order, width = "full",
		get = function() return db.profile.fx[key] end,
		set = function(_, value) db.profile.fx[key] = value end,
	}
end

-- path: keys under db.profile.sync, e.g. { "party", "feed" }
local function syncToggle(path, name, order, desc)
	local function parent()
		local t = db.profile.sync
		for i = 1, #path - 1 do t = t[path[i]] end
		return t
	end
	local key = path[#path]
	return {
		type = "toggle", name = name, desc = desc, order = order, width = "full",
		get = function() return parent()[key] end,
		set = function(_, value) parent()[key] = value end,
	}
end

local function emoteSelect(key, name, order)
	return {
		type = "select", name = name, order = order, values = EMOTES,
		get = function() return db.profile[key] end,
		set = function(_, value) db.profile[key] = value end,
	}
end

local function button(name, order, func, desc)
	return { type = "execute", name = name, desc = desc, order = order, func = func }
end

local function header(name, order)
	return { type = "header", name = name, order = order }
end

local function note(text, order)
	return { type = "description", name = text, order = order, fontSize = "medium" }
end

-- The most killed (or killed by) players, for the Stats page: { name, count, last }, most first
function SPECIAL.topRows(list, limit)
	local rows = {}
	for name, entry in pairs(list or {}) do
		rows[#rows + 1] = { name = name, count = entry.count or 0, last = entry.last or "" }
	end
	table.sort(rows, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.name < b.name
	end)
	for i = #rows, (limit or 5) + 1, -1 do rows[i] = nil end
	return rows
end

-- WoW's own Options > AddOns panel: just a button that opens our settings window, where every
-- setting lives
local function buildOptions()
	return {
		type = "group", name = TITLE .. " " .. VERSION,
		args = {
			about = { type = "description", order = 1, fontSize = "medium",
				name = "Every setting is in " .. TITLE .. "'s own window. Open it here, with /sks, or from the chilli by the minimap.\n" },
			open = { type = "execute", name = "Open settings", order = 2, width = "double",
				func = function()
					-- close WoW's options first, so ours is on top
					if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
					if InterfaceOptionsFrame and InterfaceOptionsFrame.IsShown and InterfaceOptionsFrame:IsShown() then
						pcall(HideUIPanel, InterfaceOptionsFrame)
					end
					SlashCmdList.SPICYKILLSTREAKS("")
				end },
		},
	}
end

local optionsCategory

-- The settings window (UI.lua). If it fails to open, it's built again from scratch once; if that
-- fails too, chat says why (a /sks debug log helps)
local function openOptions(page)
	local ui = SPECIAL.ns.ui
	if not (ui and ui.open) then
		chat("The settings window didn't load (UI.lua). Please report it, with any Lua error you saw at login.")
		return
	end
	local ok, err = pcall(ui.openPreferred or ui.open, page)
	if not ok and ui.reset then
		pcall(ui.reset)
		ok, err = pcall(ui.open, page)
	end
	if not ok then chat("The settings window failed to open: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------------------------
-- Start-up
-- ---------------------------------------------------------------------------------------------
local function initialize()
	db = LibStub("AceDB-3.0"):New("SpicyKillStreaksDB", defaults, true)
	-- (nothing before the slash commands below may stop them from being set up)
	local okStreak, streakErr = pcall(SPECIAL.restoreStreak)
	if not okStreak then chat("Could not restore your streak: " .. tostring(streakErr)) end

	-- WoW's Settings > AddOns: every page of the window (UI.lua), or on a client without that
	-- API a button to our window. Nothing depends on it working.
	local okPages, registered = false, false
	if SPECIAL.ns.ui and SPECIAL.ns.ui.registerSettings then okPages, registered = pcall(SPECIAL.ns.ui.registerSettings) end
	if not okPages then debugPrint("settings: WoW's AddOns panel failed:", tostring(registered)) end
	local ok, _, category = (okPages and registered) and true or pcall(function()
		LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable(ADDON, buildOptions)
		return LibStub("AceConfigDialog-3.0"):AddToBlizOptions(ADDON, TITLE)
	end)
	if ok and category then optionsCategory = category end

	pcall(placeAnchor)
	pcall(registerPrefix)
	if SPECIAL.ns.kudos and SPECIAL.ns.kudos.wrapPreviews then pcall(SPECIAL.ns.kudos.wrapPreviews) end
	if SPECIAL.ns.ui and SPECIAL.ns.ui.init then
		local ok, err = pcall(SPECIAL.ns.ui.init)
		if not ok then chat("Could not create the minimap button: " .. tostring(err)) end
	end

	-- (/spicy is taken by the Spicy Side Quests addon)
	SLASH_SPICYKILLSTREAKS1 = "/sks"
	SLASH_SPICYKILLSTREAKS2 = "/killstreaks"
	SlashCmdList.SPICYKILLSTREAKS = function(text)
		local command = type(text) == "string" and strlower(strtrim(text)) or ""
		if command == "" then
			openOptions()
		elseif command == "unlock" or command == "lock" then
			setAnchorUnlocked(command == "unlock")
			chat(command == "unlock" and "Drag the orange box, then /sks lock." or "Position locked.")
		elseif command == "setup" then
			openSetup()
		elseif command == "who" then
			versionCheck()
		elseif command == "emote" then
			sendReadyEmote()
		elseif command == "synctest" then
			sendTestSync()
		elseif strmatch(command, "^preview") then
			preview(strmatch(command, "^preview%s+(%a+)$") or "big")
		elseif strmatch(command, "^snooze") then
			SPECIAL.snooze(strmatch(command, "^snooze%s+(%S+)$"))
		elseif command == "whatsnew" or command == "new" then
			if SPECIAL.ns.ui and SPECIAL.ns.ui.openWhatsNew then SPECIAL.ns.ui.openWhatsNew() end
		elseif command == "classic" or command == "options" or command == "settings" or command == "config" then
			openOptions()
		elseif command == "minimap" then
			db.global.minimap.hide = not db.global.minimap.hide
			if SPECIAL.ns.ui and SPECIAL.ns.ui.updateMinimap then SPECIAL.ns.ui.updateMinimap() end
			chat("Minimap button " .. (db.global.minimap.hide and "hidden" or "shown") .. ".")
		elseif strmatch(command, "^mute%s") or strmatch(command, "^unmute%s") then
			-- Mute or unmute a player's shared kills and deaths (Friends.lua). The name as typed
			-- (the command line is lower-cased, so take it from the original text)
			local on = strmatch(command, "^mute") ~= nil
			local name = strtrim((strmatch(text, "^%s*%a+%s+(.+)$") or ""))
			if SPECIAL.ns.friends and name ~= "" and SPECIAL.ns.friends.mute(name, on) then
				chat((on and "Muted " or "Unmuted ") .. name .. ".")
			else
				chat("Usage: /sks mute <name>  or  /sks unmute <name>")
			end
		elseif command == "kos" or strmatch(command, "^kos%s") then
			-- /sks kos <name>: add a player by name (unconfirmed until seen); /sks kos: the KOS page
			local name = strtrim((strmatch(text, "^%s*%a+%s+(.+)$") or ""))
			if name == "" then
				openOptions("kos")
			elseif SPECIAL.ns.kos then
				local K = SPECIAL.ns.kos
				-- The enemy player we have targeted, named (first name or full, any case): add them by ID
				local guid, targetName = K.targetEnemy()
				local typed = strlower(name)
				if guid and (typed == strlower(targetName) or typed == strlower((strsplit(" ", targetName)))) then
					if K.entry(guid) then
						chat("Not added: " .. targetName .. " is already on your list.")
					else
						K.add(guid, targetName)
						chat(targetName .. " is on your KOS list.")
					end
				else
					local ok, why = K.addByName(name)
					chat(ok and (name .. " is on your KOS list (unconfirmed until you see them).") or ("Not added: " .. tostring(why) .. "."))
				end
			end
		elseif command == "bounty" or command == "bounties" or strmatch(command, "^bounty%s") then
			-- /sks bounty [gold] [note] (the targeted enemy), /sks bounty <name> <gold> [note], /sks bounties
			if SPECIAL.ns.bounty then SPECIAL.ns.bounty.slash(text) end
		elseif command == "war" or strmatch(command, "^war%s") or strmatch(command, "^peace%s") then
			-- /sks war <guild> (officers): declare war, with no kill target or end time; /sks peace <guild>
			local W = SPECIAL.ns.war
			local name = strtrim((strmatch(text, "^%s*%a+%s+(.+)$") or ""))
			if name == "" or not W then
				openOptions("war")
			else
				local peace = strmatch(command, "^peace") ~= nil
				local ok, why
				if peace then ok, why = W.makePeace(name) else ok, why = W.declare(name, 0, 0) end
				if not ok then chat("Not done: " .. tostring(why) .. ".") end
			end
		elseif command == "dnk" or strmatch(command, "^dnk%s") then
			-- /sks dnk <name>: the Do not kill list (by ID when it's the player we have targeted)
			local name = strtrim((strmatch(text, "^%s*%a+%s+(.+)$") or ""))
			local K = SPECIAL.ns.kos
			if name == "" then
				openOptions("kos")
			elseif K then
				local guid, targetName = K.targetPlayer()
				local typed = strlower(name)
				local same = guid and (typed == strlower(targetName) or typed == strlower((strsplit(" ", targetName))))
				local ok, why = K.dnkAdd(same and guid or nil, same and targetName or name)
				chat(ok and ((same and targetName or name) .. " is on your Do not kill list.") or ("Not added: " .. tostring(why) .. "."))
			end
		elseif command == "news" or command == "notes" then
			openOptions("news")
		elseif command == "heat" then
			-- Our heat and who's hot (Heat.lua)
			if SPECIAL.ns.heat then SPECIAL.ns.heat.slash() end
		elseif command == "friends" then
			-- Every friend the addon can see, and why any is left out (Friends.lua)
			if SPECIAL.ns.friends then
				SPECIAL.ns.friends.forget()
				for _, line in ipairs(SPECIAL.ns.friends.explain()) do chat(line) end
			end
		elseif command == "aid" then
			-- Previews: our "Need help!" card and a friend's request
			if SPECIAL.ns.aid then SPECIAL.ns.aid.previewOffer(); SPECIAL.ns.aid.previewRequest() end
		elseif command == "combo" then
			-- A sample team combo on screen, with its sound (Combo.lua); nothing is counted
			if SPECIAL.ns.combo and SPECIAL.ns.combo.demo() == false then chat("A team combo is going right now.") end
		elseif command == "healprobe" then
			-- What the game lets us read for healing right now (Healer.lua), in the debug log
			if not debugOn then chat("Turn on /sks debug first: the probe writes to the debug log.")
			elseif SPECIAL.ns.healer then SPECIAL.ns.healer.snapshot() end
		elseif command == "summary" then
			-- A sample end-of-match card (sharing from it posts the sample line)
			if SPECIAL.ns.ui and SPECIAL.ns.ui.matchSummary then
				SPECIAL.ns.ui.matchSummary(SPECIAL.sampleMatch())
			end
		elseif command == "kudos got" then
			if SPECIAL.ns.kudos then SPECIAL.ns.kudos.previewGot() end
		elseif command == "kudos" then
			-- Show sample rows and unlock the popup to drag it; again to lock it
			local kudos = SPECIAL.ns.kudos
			if kudos then
				local on = not kudos.isUnlocked()
				kudos.unlock(on)
				if on then
					kudos.preview()
					chat("Drag the Kudos popup where you want it, then type /sks kudos again to lock it.")
				else
					chat("Kudos popup locked.")
				end
			end
		elseif command == "stats" then
			-- The killing-blow statistics now (also written to the debug log while it is on)
			local list = SPECIAL.killingBlowStats()
			if #list == 0 then chat("No killing-blow statistics found on this client.") end
			for _, stat in ipairs(list) do
				local ok, value = pcall(GetStatistic, stat.id)
				chat(stat.name .. ": " .. (ok and SPECIAL.shown(value) or "not readable"))
			end
		elseif strmatch(command, "^note%s") then
			-- A marker in the debug log, e.g. "/sks note mine" right after your own killing blow
			if debugOn then debugPrint("NOTE:", strtrim(strsub(command, 5))) else chat("Turn the debug log on first: /sks debug") end
		elseif command == "recap" then
			SPECIAL.dumpRecap(true)
		elseif command == "score" then
			if not (inBG or inArena) then chat("Run /sks score inside a battleground or arena.") end
			requestScoreData()
			C_Timer.After(1, function() readScoreboard(true) end)
		elseif command == "debug" then
			DebugLog.setEnabled(not debugOn)
		elseif command == "test" then
			runTest("kill")
		else
			runTest(strmatch(command, "^test%s+(%a+)$") or "help")
		end
	end
end

-- What UI.lua (the settings window, setup and minimap button) may use
SPECIAL.ns.core = {
	TITLE = TITLE, VERSION = VERSION, ADDON = ADDON, MEDIA = MEDIA,
	db = function() return db end,
	defaults = defaults,
	special = SPECIAL,
	chat = chat,
	playSound = playSound,
	announce = announce, playHumiliation = playHumiliation,
	streak = function() return streak, deathstreak end,
	preview = preview,
	runTest = runTest,
	versionCheck = versionCheck,
	sendTestSync = sendTestSync,
	sendReadyEmote = sendReadyEmote,
	debugLog = DebugLog,
	isDebugOn = function() return debugOn end,
	unlock = setAnchorUnlocked,
	placeAnchor = placeAnchor,
	presets = FLARE_PRESETS,
	emotes = EMOTES,
	performEmote = performEmote,
	queueEmote = function(token, target) social("emote", token, target) end,
	fonts = FONTS,
	rankColors = RANK_COLORS,
	openStats = function() openOptions("stats") end,
	-- the Stats page
	stats = function()
		return { streak = streak, best = db.profile.maxstreak, deaths = deathstreak, worst = db.profile.maxdeathstreak,
			prey = SPECIAL.topRows(db.profile.kills, 5), predators = SPECIAL.topRows(db.profile.deaths, 5), log = db.profile.log }
	end,
	resetStats = function()
		local profile = db.profile
		streak, deathstreak, multikill, lastKillTime, lastRank = 0, 0, 0, nil, nil
		profile.maxstreak, profile.maxdeathstreak = 0, 0
		profile.log, profile.kills, profile.deaths = {}, {}, {}
	end,
	-- for Kudos.lua and the match summary
	sendAddonMessage = sendAddonMessage,
	groupChannel = groupChannel,
	inGuild = inGuild,
	safeText = safeText,
	shortName = shortName,
	isGroupMember = isGroupMember,
	showText = showText,
	celebrate = celebrate,
	playerGUID = function() return playerGUID end,
	inPvP = function() return inBG or inArena end,
	rankNames = RANK_NAMES,
	multiTexts = MULTI_TEXTS,
	registerKill = function(victim, isDuel) return registerKill(victim, isDuel) end, -- (for the smoke test)
	finishSetup = function(skipped)
		db.global.setupDone, db.global.sharingShown, db.global.setup1Done = true, true, true
		setAnchorUnlocked(false)
		chat(skipped and "Setup skipped. Type /sks setup to run it again, or /sks for all options."
			or "All set! Type /sks for all options.")
	end,
}

frame:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == ADDON and not db then
			initialize()
			-- An event this client does not know or allow must not stop the others
			for name in pairs(events) do
				if not pcall(frame.RegisterEvent, frame, name) then
					chat("Could not register event " .. name .. "; the feature that uses it is off.")
				end
			end
		end
		return
	end
	local handler = events[event]
	if handler and db then handler(...) end
end)
frame:RegisterEvent("ADDON_LOADED")
