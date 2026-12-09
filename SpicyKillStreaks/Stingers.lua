-- Spicy Kill Streaks: stinger sets. Five sounds that climb a level each time (Media/Stingers/<set>/1-5.ogg,
-- made by tools/stingers/), played for assists (ASSIST!, SpicyKillStreaks.lua) and kudos (Kudos.lua).
-- Past the top level the top one repeats. "custom" plays the player's own files from
-- sounds/custom/stingers/ (1.ogg to 5.ogg, or .mp3), which never ship.
local ADDON, ns = ...
local stingers = {}
ns.stingers = stingers

local ROOT = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Stingers\\"
local CUSTOM = "Interface\\AddOns\\" .. ADDON .. "\\sounds\\custom\\stingers\\"
stingers.LEVELS = 5
stingers.SETS = {
	{ key = "stars", label = "Stars" },     -- bright, sparkly ringing chords
	{ key = "synth", label = "Synth" },     -- short, punchy power chords
	{ key = "inferno", label = "Inferno" }, -- heavy explosion and a low growl
	{ key = "blaster", label = "Blaster" }, -- a laser shot with a big impact and boom
	{ key = "custom", label = "Custom" },   -- your own, in sounds\custom\stingers\
}

function stingers.label(key)
	for _, set in ipairs(stingers.SETS) do
		if set.key == key then return set.label end
	end
	return nil
end

-- A dropdown's list and order: the sets, then any extra { key, label } (first) and None (last)
function stingers.choices(extra)
	local list, order = {}, {}
	for _, e in ipairs(extra or {}) do list[e[1]] = e[2]; order[#order + 1] = e[1] end
	for _, set in ipairs(stingers.SETS) do list[set.key] = set.label; order[#order + 1] = set.key end
	list.none = "None"; order[#order + 1] = "none"
	return list, order
end

function stingers.clamp(level)
	level = math.floor(tonumber(level) or 1)
	if level < 1 then return 1 end
	if level > stingers.LEVELS then return stingers.LEVELS end
	return level
end

-- Play one level of a set. forced: a preview (plays with sounds off, muted or snoozed).
-- Returns whether the game will play it.
function stingers.play(set, level, forced)
	if not stingers.label(set) then return false end
	local core = ns.core
	local profile, sp = core.db().profile, core.special
	if sp.noSound then return false end -- (an effect shown without its sound)
	if not forced and not sp.forceSound and (not profile.dosound or sp.soundMuted()) then return false end
	local channel = profile.soundchannel or "Master"
	level = stingers.clamp(level)
	local ok, played
	if set == "custom" then
		ok, played = pcall(PlaySoundFile, CUSTOM .. level .. ".ogg", channel)
		if not (ok and played) then ok, played = pcall(PlaySoundFile, CUSTOM .. level .. ".mp3", channel) end
	else
		ok, played = pcall(PlaySoundFile, ROOT .. set .. "\\" .. level .. ".ogg", channel)
	end
	return ok and played and true or false
end

-- The whole climb, a level every `gap` seconds (the settings' Play buttons). each(level), if given,
-- runs as each level plays (to show its callout).
stingers.LADDER_GAP = 1.1
function stingers.ladder(set, each)
	for level = 1, stingers.LEVELS do
		C_Timer.After((level - 1) * stingers.LADDER_GAP, function()
			stingers.play(set, level, true)
			if each then each(level) end
		end)
	end
end
