-- Spicy Kill Streaks: the in-game patch notes (the Patch notes page, /sks news).
-- Newest first. Every release adds its notes here too: scripts/check-release.sh checks the
-- version is listed. Each line is { area, what changed }, short and in plain words.
local _, ns = ...

ns.patchNotes = {
	{
		version = "3.1.0", date = "2027-01-02",
		summary = "Friends' deaths in chat say where they died.",
		new = {
			{ "Sharing", "Friends' deaths in chat end with the zone or dungeon they died in. Keep yours to yourself with Say where I die (Sharing)" },
		},
	},
	{
		version = "3.0.0", date = "2026-12-28",
		summary = "The biggest update yet: a heat meter, team combos, guild bounties and new looks.",
		new = {
			{ "Look", "Six styles for the Modern theme (Theme, on Home): Original, Hot sauce label, Synthwave arcade, War room HUD, Forged in Azeroth and Veil" },
			{ "Setup", "Pick a look in /sks setup shows Classic WoW and every style, each in its own colours" },
			{ "Look", "The big callouts on screen match the style you pick. Prefer your own font and colours? Turn off Callouts match my style (Look, Effects)" },
			{ "Party", "TEAM COMBO: your party's kills a few seconds apart chain into one callout on everyone's screen, with the MVP at the end" },
			{ "Records", "Your biggest team combo, and a weekly challenge for a TEAM COMBO x4" },
			{ "Heat", "A chilli gauge that fills with every kill and cools when you stop: five quick kills and you're ON FIRE!" },
			{ "Heat", "Friends see your heat on your tooltip and you see theirs, with a line when one catches fire" },
			{ "Heat", "Who's hot (the Heat page, /sks heat) and records: times on fire, longest on fire" },
			{ "Bounties", "Put a price on an enemy's head: guildmates see WANTED on their tooltip and the radar" },
			{ "Bounties", "BOUNTY CLAIMED! for the killing blow: the poster stamped, a shower of coins and a ka-ching" },
			{ "Bounties", "What you owe and are owed, and a Pay bounty button at the mailbox that fills the mail in" },
			{ "Bounties", "The bounty board: open bounties, claimed ones with who's paid, and a Top hunters leaderboard" },
			{ "Battlegrounds", "BG shares and the match card name your awards: Top healer, Top damage, Most killing blows and more" },
			{ "Menu", "NEW beside the new pages (Heat, Sharing, Bounties) until you open them" },
			{ "What's new", "A 3.0 page: the heat gauge running and a card for each new feature" },
		},
	},
	{
		version = "2.14.0", date = "2026-12-20",
		summary = "Lifeline streaks that keep up with a dungeon.",
		new = {
			{ "Healers", "EVERYONE MADE IT: a whole dungeon without a death in your group" },
			{ "Healers", "A small summary after each fight: teammates kept alive, heals and dispels" },
			{ "Healers", "Heals on mouseover and party frames count, not only on your target" },
			{ "Kudos", "A chilli reaction in place of the grinning face: chillies splash across your friend's screen" },
			{ "Kudos", "A chilli plays the sender's /charge, crying their /cry and clapping a /clap" },
		},
		fixed = {
			{ "Healers", "Lifeline streaks grow in dungeons: healing someone nonstop no longer holds their count back until the pull ends" },
		},
	},
	{
		version = "2.13.1", date = "2026-12-18",
		summary = "War declarations reach the whole guild.",
		fixed = {
			{ "At War", "Guildmates take an officer's war declaration unless their roster shows for sure the sender isn't an officer" },
			{ "Friends", "Friends who are also in your guild show on the Friends page again" },
		},
	},
	{
		version = "2.13.0", date = "2026-12-17",
		summary = "Healers get their due: SAVED!, lifeline streaks and TOP HEALER.",
		new = {
			{ "Healers", "SAVED! when a big defensive (Blessing of Protection, Pain Suppression...) keeps a teammate alive, with who you saved" },
			{ "Healers", "Lifeline streaks: teammates you heal (twice or more) who stay alive, from LIFELINE! to UNTOUCHABLE!" },
			{ "Healers", "ASSIST! when a teammate you've been healing lands a killing blow" },
			{ "Healers", "Lifeline callouts slide in at the side of the screen in blue, with what your streak was (and can be moved)" },
			{ "Battlegrounds", "TOP HEALER! when you healed the most on your team, and your share of its healing on the match card" },
			{ "Records", "Most healing in a match, top healer finishes, teammates saved and your best lifeline streak" },
			{ "Healers", "A Healers page in the menu: the switches, the callouts' sound, and your healing records" },
		},
		fixed = {
			{ "At War", "A war declared by an officer reaches the whole guild again (officers are found by character, and the guild roster is loaded when needed)" },
		},
	},
	{
		version = "2.12.0", date = "2026-12-17",
		summary = "Emote in combat: keys for the emote buttons, and a pinned emote bar.",
		new = {
			{ "Emotes", "Bind keys to your emote buttons (Keybindings > AddOns > Spicy Kill Streaks): they work in combat too" },
			{ "Emotes", "Pin the emote bar: always on screen, and its buttons work in combat (Extras > Emote buttons)" },
		},
		changed = {
			{ "Voice", "Inquisitor's multikills say the callouts (Double kill... Holy shit), more frantic as they climb" },
		},
	},
	{
		version = "2.11.1", date = "2026-12-17",
		summary = "KOS lists shared with the guild by default.",
		changed = {
			{ "KOS list", "Sharing your lists with the guild is now on by default" },
		},
	},
	{
		version = "2.11.0", date = "2026-12-17",
		summary = "Emote buttons after a kill, and Hostile and Peaceful players on the radar.",
		new = {
			{ "Emotes", "After a kill, a card with up to eight emote buttons: spit, laugh, cry or roar at them in one click (pick them under Extras)" },
			{ "Enemy radar", "Players who keep engaging or ganking you get a Hostile skull, ones who leave you be a Peaceful sprig" },
			{ "Enemy radar", "Mark a player Hostile or Peaceful yourself: the skull and sprig beside their Nearby row" },
		},
	},
	{
		version = "2.10.0", date = "2026-12-16",
		summary = "Your score against the players on the Enemy radar's Nearby list.",
		new = {
			{ "Enemy radar", "The Nearby list shows your kills and deaths against each player you've fought" },
		},
	},
	{
		version = "2.9.0", date = "2026-12-16",
		summary = "A new voice pack: Inquisitor.",
		new = {
			{ "Voice", "An inquisitor voice pack who enjoys the purge far too much: pick Inquisitor under Voice" },
			{ "Voice", "Documentary has four new gank lines" },
		},
		fixed = {
			{ "Ganks", "Movie Trailer, Documentary and Inquisitor play their next gank line every gank, not a rank line" },
			{ "Voice", "The last letter of a voice pack's name on its card is no longer cut off" },
		},
	},
	{
		version = "2.8.0", date = "2026-12-13",
		summary = "Enemy radar: a quiet heads-up when an enemy player flagged for PvP shows up.",
		new = {
			{ "Enemy radar", "A small alert when an enemy player flagged for PvP shows up near you, in the open world" },
			{ "Enemy radar", "Nearby list: who you've seen in the last minute, fading as they go (off until you turn it on)" },
			{ "Enemy radar", "Its page checks your nameplates show out of combat and far away, and fixes them in one click" },
			{ "Enemy radar", "Right-click someone on the Nearby list: add to KOS or Do not kill, or copy their name" },
			{ "Enemy radar", "Sees nameplates, your target and mouseover, and your group's targets: no mouseover needed" },
			{ "Enemy radar", "Its own soft sound, Simmer (a warm chord that swells up slowly), or Sonar, or pick another" },
			{ "What's new", "Try the radar with a live preview after updating, and turn it on (or not)" },
		},
	},
	{
		version = "2.7.1", date = "2026-12-11",
		summary = "Your pet's NPC kills count straight away.",
		fixed = {
			{ "NPC kills", "Your pet's killing blows count at once, not only after you click the corpse again" },
			{ "NPC kills", "Also when the NPC was your pet's target and not yours" },
		},
	},
	{
		version = "2.7.0", date = "2026-12-09",
		summary = "ASSIST! with sounds that climb, and new stinger sounds for Kudos.",
		new = {
			{ "Assists", "ASSIST! when an enemy you fought dies to a teammate or your pet, in battlegrounds and arenas" },
			{ "Assists", "Each assist in a row plays the next sound up: Stars, Synth, Inferno or Blaster" },
			{ "Assists", "Off until you turn them on: a popup after the update shows them off, with a preview" },
			{ "Assists", "Battlegrounds and arenas, world PvP, or both" },
			{ "Setup", "The modes are now called Full and Simple (they were Modern and Classic)" },
			{ "Kudos", "Stacking sound: a stinger set that climbs with each kudos, instead of loot toasts" },
			{ "Callouts", "Several at once (multikill, new record, challenge) now come in one after another" },
			{ "Theme", "Classic WoW is the default for new players; the Spicy look is now called Modern (yours stays as it was)" },
			{ "Theme", "Classic WoW: the setup, What's new, Assists, match summary and war recap in WoW's dialog look" },
			{ "Theme", "A new theme shows straight away; the update popup opens on the new look, then Assists" },
		},
		fixed = {
			{ "Battlegrounds", "Killing blows the addon couldn't see (like your pet's) count for challenges at match end" },
			{ "Callouts", "The Custom button did nothing: gone. A mix of your own shows under the two choices" },
			{ "Home", "Run the setup again works from WoW's Options > AddOns" },
			{ "Home", "What's new (and /sks new) shows this version's news, not 2.0's" },
		},
	},
	{
		version = "2.6.1", date = "2026-12-07",
		summary = "A Classic WoW theme: fits in with WoW's own UI.",
		new = {
			{ "Theme", "Spicy or Classic WoW, on the Home page and in the setup" },
			{ "Theme", "Classic WoW: /sks and the minimap button open Options > AddOns" },
			{ "Theme", "Classic WoW: Kudos and help cards look like WoW's tooltips, names in class colours" },
		},
	},
	{
		version = "2.6.0", date = "2026-12-07",
		summary = "Every setting is now in WoW's own Options too.",
		new = {
			{ "Settings", "Options > AddOns > Spicy Kill Streaks: every page of the window, in WoW's own classic style" },
		},
	},
	{
		version = "2.5.0", date = "2026-12-06",
		summary = "Gank sprees no longer flood your friends' chat.",
		new = {
			{ "Sharing", "Limit lowbie kill spam: after 3 quick ganks, they're shared as one bundle every 5 minutes" },
		},
	},
	{
		version = "2.4.2", date = "2026-12-06",
		summary = "Battleground kills you share with a friend are counted once, and Spirit of Redemption is one death.",
		fixed = {
			{ "Battlegrounds", "A group member's killing blow on an enemy you were both on no longer counts as yours too (when the game can tell)" },
			{ "Deaths", "A priest's Spirit of Redemption counts as one death, not two" },
		},
	},
	{
		version = "2.4.1", date = "2026-12-05",
		summary = "Join the Discord.",
		new = {
			{ "About", "Links to the new Discord and to Ko-fi, ready to copy" },
		},
	},
	{
		version = "2.4.0", date = "2026-12-04",
		summary = "A new voice pack: Documentary, a wildlife narrator who enjoys the hunt far too much.",
		new = {
			{ "Voice", "A nature documentary voice pack: pick Documentary under Voice" },
		},
	},
	{
		version = "2.3.0", date = "2026-12-03",
		summary = "A bigger battleground summary.",
		new = {
			{ "Battlegrounds", "The match summary shows the result, score, time, honor, deaths and the scoreboard" },
			{ "Battlegrounds", "Your favourite target and your nemesis of the match, your biggest multikill and longest life" },
			{ "Battlegrounds", "Share the summary to your own party too" },
			{ "Voice", "Pick a voice for Retribution and Pancake, as for multikills" },
			{ "Callouts", "Zealot's Comeback: one time in three, \"Meat's back on the menu!\" (with Surprises on)" },
		},
		fixed = {
			{ "Battlegrounds", "A teammate finishing your target no longer counts as your killing blow" },
			{ "Battlegrounds", "The flag voices are quieter again" },
		},
	},
	{
		version = "2.2.0", date = "2026-12-03",
		new = {
			{ "Sharing", "Your party's and guild's kills show both players in their class colours" },
			{ "Minimap", "Some peace for one session: Just me, Party only or Guild only, from the chilli's menu" },
			{ "Setup", "The Kudos step shows what Kudos does with the same live preview as its page" },
			{ "Setup", "Pick whether allies' kills show on screen in dungeons and raids" },
			{ "Look", "Bangers is the default font for callouts (if you never picked one, you'll see it now)" },
			{ "Sharing", "Allies' kills are just a chat line in dungeons and raids: switch each on under Sharing > Instances" },
		},
		fixed = {
			{ "Voices", "The voice cards' Complete / Incomplete line no longer sits on top of the sample" },
			{ "Snooze", "Snoozing quiets everything but chat: text, effects, Kudos cards and friends' kills too" },
			{ "Challenges", "A friend's challenge shows once, not once for party and once for guild" },
			{ "Kudos", "The popup starts small, just above your chat window" },
		},
	},
	{
		version = "2.1.0", date = "2026-12-01",
		new = {
			{ "Callouts", "A Surprises switch: certain moments have a chance to trigger a bonus effect. Off in Classic" },
		},
		fixed = {
			{ "Retribution", "Its surprise is rarer, and never in battlegrounds or arenas" },
		},
	},
	{
		version = "2.0.5", date = "2026-12-01",
		fixed = {
			{ "Battlegrounds", "Dying no longer counts as killing your target (a teammate's kill at the same moment did)" },
		},
	},
	{
		version = "2.0.4", date = "2026-12-01",
		fixed = {
			{ "Battlegrounds", "The flag voices are a little quieter" },
		},
	},
	{
		version = "2.0.3", date = "2026-12-01",
		fixed = {
			{ "Battlegrounds", "The match summary names the battleground, not the zone you queued from" },
			{ "KOS list", "World PvP only: battlegrounds and arenas no longer make nemeses, offer Add to KOS or sound alerts" },
		},
	},
	{
		version = "2.0.2", date = "2026-11-30",
		fixed = {
			{ "Chat", "A gank's shaming line shows once, not twice" },
		},
	},
	{
		version = "2.0.1", date = "2026-11-30",
		fixed = {
			{ "Battlegrounds", "No more Holy Shit! at the end of a match: the final scoreboard's killing blows were counted again" },
		},
	},
	{
		version = "2.0.0", date = "2026-11-30",
		summary = "A new settings window, guild wars, daily and weekly challenges and personal records.",
		new = {
			{ "Settings", "A new settings window: grouped pages, search, voice cards and simple choices" },
			{ "Challenges", "Three daily and three weekly challenges, the same for your whole guild" },
			{ "Records", "Your all-time bests, with a NEW RECORD! when you beat one" },
			{ "At War", "Guild wars: officers declare war on a guild, kills climb you from Bell Pepper to Carolina Reaper" },
			{ "Preview", "An animated live preview: hover a setting to see it" },
			{ "Setup", "Classic or Modern, and a shorter setup" },
			{ "Voices", "Zealot is complete, and multikills can have a voice of their own" },
		},
		fixed = {
			{ "Alts", "Characters with the same first name each keep their own guild board row and stats" },
			{ "Deaths", "A death counts once (with a pet out it could count twice)" },
			{ "Voices", "Female, Sexy and Baby stay in their own voice; Trailer is now Movie Trailer" },
		},
	},
	{
		version = "1.15.0", date = "2026-11-29",
		summary = "At War: guild wars with Scoville reputation.",
		new = {
			{ "At War", "Officers declare war on a guild: kills earn you Scoville, from Bell Pepper to Carolina Reaper" },
			{ "At War", "Alerts when you meet a member of a guild you're at war with, and a tooltip line" },
			{ "At War", "Kill goals and time limits, your guild's total, a scoreboard and past wars" },
			{ "At War", "War sounds: a sizzle for each war kill, a horn for each new tier, and more" },
		},
	},
	{
		version = "1.14.0", date = "2026-11-29",
		summary = "A Home tab, and a preview for each feature.",
		new = {
			{ "Home", "A new Home tab: voice pack, snooze, the main features and shortcuts in one place" },
			{ "Preview", "The live preview shows the page's feature: Kudos, KOS list, friends' kills" },
			{ "Updates", "After an update, a short note in chat lists what's new" },
		},
	},
	{
		version = "1.13.5", date = "2026-11-26",
		fixed = {
			{ "Ganks", "Players with a family name are caught as ganks (and for Big Game Hunter)" },
			{ "Ganks", "A gank is a grey-level player (worth no honor), not \"10+ levels below\"" },
		},
	},
	{
		version = "1.13.4", date = "2026-11-25",
		new = {
			{ "Kudos", "The laughing face plays the sender's /laugh instead of their /cheer" },
		},
	},
	{
		version = "1.13.3", date = "2026-11-25",
		new = {
			{ "Friends", "Party and guild kills and deaths show as combat text with sounds by default" },
			{ "Kudos", "The popup is a bit bigger and wider by default, and grows upwards" },
		},
	},
	{
		version = "1.13.2", date = "2026-11-24",
		fixed = {
			{ "NPC kills", "Just for you: not shared, not in your stats, and they don't touch your real streak" },
		},
	},
	{
		version = "1.13.1", date = "2026-11-24",
		fixed = {
			{ "Kills", "Killing the same player again counts again (it was ignored until you changed zone)" },
		},
		new = {
			{ "Chat", "Your kill line shows your streak: \"killed Bob! (4 streak)\"" },
		},
	},
	{
		version = "1.13.0", date = "2026-11-24",
		summary = "Share your KOS and Do not kill lists with the guild.",
		new = {
			{ "KOS list", "Share with the guild (optional): guildmates' KOS and Do not kill players show on your tooltips" },
		},
	},
	{
		version = "1.12.0", date = "2026-11-24",
		summary = "A Do not kill list, and KOS on tooltips.",
		new = {
			{ "KOS list", "Do not kill: a friendly list that reminds you when you target them (once per session); /sks dnk <name>" },
			{ "Tooltips", "Players on your lists say KOS list, Nemesis or Do not kill" },
		},
	},
	{
		version = "1.11.2", date = "2026-11-24",
		fixed = {
			{ "Chat", "No more \"No player named ... is currently playing\" lines when the addon asks friends on other realms" },
		},
	},
	{
		version = "1.11.1", date = "2026-11-24",
		new = {
			{ "Trailer", "Its lines show under the callout, multikills included" },
		},
		fixed = {
			{ "Trailer", "Louder, about as loud as Zealot" },
		},
	},
	{
		version = "1.11.0", date = "2026-11-24",
		summary = "A new voice pack: Trailer, a movie-trailer narrator who slowly loses it.",
		new = {
			{ "Trailer", "A new voice pack: foreboding trailer lines that crack into laughter" },
			{ "Trailer", "Humiliation, Gank and Ganked take turns through a few lines each" },
		},
	},
	{
		version = "1.10.1", date = "2026-11-23",
		fixed = {
			{ "Zealot", "The taunt shows smaller, in white, under the callout (as in the preview)" },
			{ "Settings", "Play and Add buttons line up with the box next to them" },
		},
	},
	{
		version = "1.10.0", date = "2026-11-23",
		summary = "Add your target to the KOS list, pick a sighting sound, and keep your streak through a /reload.",
		new = {
			{ "KOS list", "Target an enemy player and Add (or /sks kos <name>) adds them, matched exactly" },
			{ "KOS list", "Pick the sighting sound: alarm drum, chime, a boss line and more" },
			{ "Announcer", "The callout switches are sorted into Callouts, Ganks, Battlegrounds and Streaks" },
		},
		fixed = {
			{ "Streaks", "Your kill streak survives a /reload or a quick relog" },
		},
	},
	{
		version = "1.9.0", date = "2026-11-23",
		summary = "A KOS list with nemeses, the Zealot voice pack, BIG GAME HUNTER and patch notes in game.",
		new = {
			{ "KOS list", "Your kill-on-sight list, on its own page. Kill someone on it for GRUDGE SETTLED!" },
			{ "KOS list", "A player who kills you 3 times in a row becomes your nemesis: NEMESIS SLAIN! when you get them back" },
			{ "KOS list", "After a player kills you twice, a card offers Add to KOS; or /sks kos <name>" },
			{ "KOS list", "A warning when a listed player is your target, mouseover or on a nameplate" },
			{ "Zealot", "A new voice pack of holy-warrior taunts, as callouts too" },
			{ "Callouts", "BIG GAME HUNTER! for killing a player 10+ levels above you" },
			{ "Kudos", "New emoji: crying and clapping (the second skull is gone)" },
			{ "Guild board", "Mute and Unmute buttons next to each player" },
			{ "Patch notes", "This page: what changed in each version" },
		},
		fixed = {
			{ "Friends", "/sks who ends with how many players run it, even when that's nobody" },
			{ "Guild board", "Players with a family name are on it once, not twice" },
			{ "Tests", "Test a kill and Test death no longer change the kill streak you're on" },
			{ "Preview", "Show in game shows the sample you picked, in your voice pack's words" },
			{ "Muting", "A muted player's Kudos and help requests are hidden too" },
			{ "Friends", "Friends who are also guildmates aren't whispered while you share with the guild" },
			{ "Friends", "Questions to friends at login go out one every 2 seconds instead of all at once" },
		},
	},
	{
		version = "1.8.3", date = "2026-11-23",
		summary = "Your kills reach every friend who runs the addon.",
		new = {
			{ "Friends", "Kills go to every online friend with Spicy Kill Streaks, with no limit of 10" },
			{ "Friends", "The addon finds them by itself at login and when they come online" },
			{ "Friends", "Battle.net friends count too; /sks friends says why anyone is left out" },
		},
	},
	{
		version = "1.8.2", date = "2026-11-23",
		new = {
			{ "Kudos", "The popup fades out in combat and comes back after, so you can still react" },
		},
	},
	{
		version = "1.8.1", date = "2026-11-23",
		new = {
			{ "Setup", "The sharing step offers Share with my friends too" },
			{ "Friends", "/sks who asks your online friends as well" },
		},
	},
	{
		version = "1.8.0", date = "2026-11-23",
		summary = "Share your kills with friends, not just party and guild.",
		new = {
			{ "Friends", "My friends: share kills and deaths with friends on your realm and faction (off by default)" },
			{ "Friends", "A list of friends online, who runs the addon, and per-friend switches" },
			{ "Muting", "/sks mute <name> hides anyone's shared kills and deaths" },
		},
		fixed = {
			{ "Screenshots", "Ganks take one too, and kill screenshots wait so the callout is in the picture" },
		},
	},
	{
		version = "1.7.0", date = "2026-11-22",
		new = {
			{ "Battlegrounds", "Flag sounds in Warsong Gulch: taken, dropped, returned and scores" },
			{ "Kudos", "Its own settings page, and a Card width slider" },
			{ "Battlegrounds", "A nicer end-of-match summary" },
		},
	},
	{
		version = "1.6.1", date = "2026-11-22",
		fixed = {
			{ "Ganks", "Killing a much lower player counts as a gank in a group too" },
		},
	},
	{
		version = "1.6.0", date = "2026-11-22",
		new = {
			{ "Request help", "Avenging a friend who asked for help plays as a Retribution, and they're told" },
			{ "Secrets", "New secrets for long kill streaks (find them in game)" },
			{ "Guild board", "The board stays in sync between guildmates" },
		},
	},
	{
		version = "1.5.0", date = "2026-11-22",
		new = {
			{ "Request help", "Killed in the open world? Need help! asks your party and guild to come" },
			{ "Request help", "AVENGED! when you kill the player who killed a friend" },
			{ "Kudos", "Smaller, on the left of the screen, quicker to go, and on by default" },
		},
	},
	{
		version = "1.4.0", date = "2026-11-22",
		new = {
			{ "Battlegrounds", "FLAG CAPTURED! when you capture a flag" },
			{ "Battlegrounds", "A summary card at the end of a match, to share if you like" },
			{ "Kudos", "The popup can grow upwards" },
		},
		fixed = {
			{ "Battlegrounds", "Kills there are counted more carefully, and the victim is named" },
		},
	},
	{
		version = "1.3.0", date = "2026-11-22",
		new = {
			{ "Kudos", "Kudos are emoji now" },
		},
	},
	{
		version = "1.2.0", date = "2026-11-22",
		new = {
			{ "Sound", "Friends' sounds play a little quieter than yours" },
			{ "Battlegrounds", "Kills there count again (best guess, as the game hides them)" },
		},
		fixed = {
			{ "Battlegrounds", "Nothing is shared from battlegrounds and arenas any more" },
			{ "Retribution", "An unknown victim can't set it off" },
		},
	},
	{
		version = "1.1.0", date = "2026-11-22",
		new = {
			{ "Ganks", "Killing a player 10+ levels below you has its own sound" },
			{ "Kudos", "React to friends' kills and deaths with one click" },
		},
	},
	{
		version = "1.0.1", date = "2026-11-22",
		fixed = {
			{ "Ganks", "A gank plays a sound (it was silent)" },
		},
	},
	{
		version = "1.0.0", date = "2026-11-22",
		summary = "A new settings window, setup and minimap button.",
		new = {
			{ "Settings", "A new settings window with a live preview" },
			{ "Setup", "A quick setup to pick a voice, text and sharing" },
			{ "Flamboyant", "A new voice pack with rainbow callouts" },
			{ "Guild board", "This month's top killers in your guild" },
			{ "Sound board", "Hear every sound" },
		},
	},
}
