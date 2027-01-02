# Changelog

## v3.1.0

- **Where they died.** When a party member, guildmate or friend dies, their line in chat ends with the zone or dungeon they died in: *Grug (60) was killed by Orcbro in Ashenvale.* Inside a dungeon or raid it's the dungeon's own name. Pancakes and ganks get it too. On by default; to keep yours to yourself, switch off **Say where I die** on the Sharing page. Friends on older versions send no place, so their lines stay as before, and older versions read the new deaths as before.

## v3.0.0

The biggest update yet: a heat meter, team combos with your party, guild bounties and new styles for the Modern theme.

- **What's new, for 3.0.** After updating, What's new opens on a 3.0 page: the heat gauge running, and a card for each new feature (click one to open its page). `/sks new` and Home's What's new button open it again.
- **NEW tags in the menu.** Heat, Sharing (team combos) and Bounties are marked NEW in the menu until you open them, and the Theme and Team combos cards and the Callouts match my style switch say NEW too. In WoW's Options > AddOns list the tag goes at the next `/reload`. New installs don't get them, and they're gone from 3.2.
- **Six styles for the Modern theme.** Pick one under **Theme** on the Home page; everything open switches at once:
  - **Original** (the default): the Modern look you know, unchanged.
  - **Hot sauce label:** a small-batch hot sauce label after dark. Ink-black panels with cream edges and chilli-red hard shadows, a cream label across the top with "Est. Azeroth, small batch, extra hot" over the name, slab headings in Alfa Slab One, and the page you're on in a cream block.
  - **Synthwave arcade:** a neon night drive. A deep indigo night sky with stars in the header, a blue-to-pink-to-orange neon edge, cards with a neon line along the top, orange titles in Teko, and pink-to-orange buttons with outlined white labels that stay easy to read.
  - **War room HUD:** an amber war-room terminal. Monospaced Share Tech Mono throughout, amber corner brackets on every card, a red status light and a "> " prompt on the page you're on.
  - **Forged in Azeroth:** iron and carved stone. Cinzel Decorative in gold, iron edges with a thin gold trim, carved shadows, and a blood-red banner for the page you're on.
  - **Veil:** for immersion. A see-through window over the world, headings in WoW's own quest font (Morpheus) in gold, no boxes, gold hairlines and gold-leaf buttons, so the game stays in view.
  - **Callouts in the style too.** The big kill lines on screen take the style's look: Hot sauce in cream slab capitals with the smaller line on a cream label strip, Synthwave in neon Teko capitals that climb from pink to orange to gold with the streak, War room HUD in amber monospace between two rules with a "> " prompt, Forged in gold Cinzel between gold rules, and Veil in WoW's own Morpheus with a soft shade behind and no screen-edge flash. Sparkles take the style's colours. Prefer the font and fire colours you set? Turn off **Callouts match my style** on the Look page (Effects). The Original style and the Classic WoW theme keep the callouts as they were.
  - Kudos cards, the radar alert and Nearby list and the heat gauge follow the style too, with no glows spilling past their edges. Picking a style rebuilds the window on the spot, where it stood. Picking a style no longer changes your Kill sounds choice (an early build showed the style's name there, "arcade"; that's put back to a sound on every kill). Synthwave's stars twinkle and embers drift up off its neon edge. The Classic WoW theme stays as it was. New fonts: restart the game once after updating.
  - The setup (`/sks setup`) shows them all on its **Pick a look** step, with Classic WoW beside them: each on a card in its own colours, with a callout as it shows it.
- **Team combos.** Kills by anyone in your party (or raid) within a few seconds of each other chain into one **TEAM COMBO** at the top of the screen. It shows once two of you are in it and climbs with every kill: *Tag team!*, *Hat trick!*, *Four-alarm fire!*, *Wolf pack!*, *Scoville overload!*, *Total party carnage!*, then *CALL THE FIRE BRIGADE!*, getting hotter in colour. Under it: a chilli for each kill, who got how many (the latest scorer lit up), and a bar that drains until the chain breaks (it flickers in the last two seconds). Each kill plays a stinger a level higher (Inferno, or any set) with a burst of sparkles, and the edges flash from x4. When the chain breaks: **COMBO x6!**, how many kills in how long, and the **MVP** (whoever got the most), plus a line in chat.
  - Everyone in the party who runs the addon sees the same combo: it's worked out from the kills themselves (the game's killing blow for party members and their pets nearby, and their own shared kills when they're further away), so the same kill never counts twice. Party members on older versions still feed your combos when they share their kills.
  - Not in battlegrounds (40 players would make it one long combo). Ganks don't chain. *Send a test kill* from a party member chains too, so you can try it out of combat; a test combo isn't a record.
  - Settings under **Sharing > Team combos**: on or off, how many seconds between kills keep it going (4 to 20, 15 by default; in a group the party leader's setting counts for everyone, so every screen shows the same combo), the sound, the chat summary, and Show, Move and Reset for the card. `/sks combo` shows a sample.
  - **Records:** your biggest team combo. **Challenges:** a new weekly, *Land a TEAM COMBO x4 with your party*.
- **Heat meter.** A chilli gauge that fills with every kill and cools when you stop. Each kill is a pepper hotter: Mild, Jalapeño, Habanero, Ghost Pepper, and five quick kills puts you **ON FIRE!** (a Carolina Reaper: chillies splash across the screen and the new Ignite sound plays). After a kill the heat holds for 20 seconds, then cools a pepper every two minutes; multikills, big game and paybacks heat you up more, ganks less, and dying douses half of it. Flames lick up from the gauge as it climbs and it burns while you're on fire; hover it for how long until it cools and who else is hot. Move it, resize it or switch it off on the new **Heat** page (under Kill Streaks).
- **Your heat, seen by friends.** Friends with Spicy Kill Streaks see your heat on your tooltip ("Habanero heat - 3 kills lately"), and you see theirs, with a line in chat when one of them catches fire. Nothing new is sent: it's worked out from the kills and deaths you already share with your party, guild and friends, so it follows your Sharing settings and works with friends on older versions too. Not in battlegrounds, where the game blocks addon messages.
- **Who's hot**, on the Heat page and with `/sks heat`: you and your friends with heat right now, hottest first. Records there too: times on fire, longest on fire, most kills in one fire.
- **Guild bounties.** Put a price on an enemy player's head (from the new **Bounties** page, the radar's right-click menu, or `/sks bounty 50 ganked me twice` with them targeted). Guildmates running the addon see **WANTED: 150g bounty** on that player's tooltip, a gold WANTED tag and the reward on the radar's Nearby list, and an alert when they're near. Several guildmates' bounties on one player add up.
- **BOUNTY CLAIMED!** Whoever lands the killing blow (ganks count) gets a WANTED poster that drops onto the screen, a red CLAIMED stamp slamming down on it, a burst of gold coins and a cash-register ka-ching. The guild hears who claimed it, and the posters get a card saying what they owe. A **Tell the guild** button posts it to guild chat.
- **The gold is a promise.** Addons can't move gold, so a bounty is honour system: the Bounties page keeps what you owe and what you're owed. At a mailbox, **Pay bounty** fills in the hunter's name, a subject and the gold, and you press Send (it's marked paid when the mail goes).
- **The bounty board.** The Bounties page lists every open bounty (who's paying what, and for how long), every claimed one with who paid and who hasn't (Paid, Part paid, Unpaid), and a **Top hunters** leaderboard by gold claimed, with a button to post the top 3 to guild chat. Paying a bounty (at the mailbox, or marking it paid) tells the guild, so the hunter's "owed" clears by itself. Guildmates who were offline catch up at login.
- Bounties last 1 to 14 days (7 by default), up to 5 of your own at once, and need guild sharing on. Posting a bounty puts them on your KOS list. Everyone in the guild needs this version to see them.
- **Battleground awards.** BG shares and the match card name your awards: Top healer, Top damage, Most killing blows and more.

## v2.14.0

- **Lifeline streaks grow in dungeons.** Healing a teammate again no longer pushes their 10-second watch back, so a tank you heal all pull long counts every 20 seconds or so instead of once a pull.
- **After each fight, a quick summary.** When a fight ends (a dungeon pull, a skirmish) and you kept someone alive in it, a small quiet card says so, under a title that takes turns (WELL HEALED, NICE JOB, PATCHED UP, NOT ON MY WATCH...): teammates kept alive, heals and dispels in that fight, and your run without losing anyone.
- **EVERYONE MADE IT.** Finish a dungeon without a single death in your group and you get the big blue card: not one death, how often you kept teammates alive, your heals, dispels and saves, and how long the run took. Comes when the game marks the dungeon done (a Dungeon Finder run's reward, a scenario or a keystone).
- **Mouseover and party-frame heals count.** The teammate is found by the name the heal was cast on, not only by your target.
- **Chilli kudos.** The grinning face reaction is now a chilli. When a friend sends you one, chillies splash up across your screen with a red flare, a few more for each kudos on the same kill. It follows your sparkles switch. A friend on an older version won't see a chilli you send, and their grinning faces still show for you.
- **Kudos sounds:** a chilli plays the sender's `/charge`, 😭 their `/cry` and 👏 a `/clap`, in place of their cheer (like 😂 and `/laugh`).
- The lifeline card's first line is now "Kept teammates alive N times".

## v2.13.1

- **Fixed: war declarations still not reaching some guildmates.** Your own addon already checks you're an officer before you can declare, so guildmates now trust a war message unless their guild roster shows for sure that the sender isn't an officer (found by their character ID, so name forms and shared first names don't matter). Messages from someone the roster can't place are taken after a short wait for the roster. Guildmates need 2.13.1.
- **Fixed: friends in your guild missing from the Friends page.** Friends who are also guildmates weren't asked whether they run the addon (the guild reaches them anyway), so once the guild roster loaded at login (new in this version, for At War) they dropped off the page. They're asked again; kills and deaths still go to them once, through the guild.

## v2.13.0

- **Top healer.** At the end of a battleground, the final scoreboard's healing is compared with your team's: heal the most (and at least a fifth of the team's healing, on a team of 3 or more) and you get a **TOP HEALER!** callout. The match card shows your share and place ("38% of your team's (1st of 10)"). 
- **SAVED! and lifeline streaks.** WoW Forever hides your teammates' health in battlegrounds, but not who you're healing or whether they die. So: heal a teammate at least twice (they were in a fight, not just topped up) and if they're still alive 10 seconds later, your **lifeline streak** grows (callouts at 5, 10, 20 and 30: LIFELINE!, GUARDIAN ANGEL!, MIRACLE WORKER!, UNTOUCHABLE!). Put a big defensive on them (Blessing of Protection or Sacrifice, Lay on Hands, Pain Suppression, Guardian Spirit, Ironbark...) and they live 8 seconds: **SAVED!**, with who and with what under it A teammate you healed dying ends the streak. Dispels keep the watch going but aren't heals; heals on yourself and pets don't count. Works in the open world too, in a group. Spells go by name, so English clients only for now. The match card shows your saves and best lifeline.
- **Lifeline card.** LIFELINE!, GUARDIAN ANGEL! and the rest slide in at the right (or left: Healers > Lifeline card) side of the screen in blue, halfway between the middle and the edge (Move to put it anywhere, Reset to bring it back), with what the streak was under them: teammates kept alive, heals and dispels, saves, assists and how long without losing anyone.
- **Healer assists.** A teammate you've healed at least twice lands a killing blow: that's your **ASSIST!** too (with assists on). Exact in the open world; in battlegrounds the game hides which teammate it was, so it's a best guess there.
- **Healers page** in the menu (under PvP): the switches for all of this, a button to see each callout, the callouts' sound (any stinger set: Stars, Synth, Inferno, Blaster, Custom or None), and your healing records.
- **Records:** most healing in a match, top healer finishes, teammates saved and your best lifeline streak.
- The settings window is a little taller (at least 750) so the longer menu fits.
- **Fixed: war declarations not reaching the guild.** Guildmates check that a declaration comes from an officer in their guild roster, and that check could miss: the roster wasn't loaded until someone opened the Guild window, and officers were looked up by first name only (another character with that first name could hide them). Now the sender is matched by their character ID (GUID), then by whole name, and the roster is loaded when needed. Guildmates need this version too; they pick up wars already declared when they log in. With `/sks debug` on, the log says why a war message was ignored.
- **For testing (still there):** with `/sks debug` on, a healing probe writes to the debug log in every fight: whether your group's health, incoming heals and absorbs can be read, your casts, and the "saves" it would count (a teammate under 20% back over 50% within 6 seconds). `/sks healprobe` takes a snapshot.

## v2.12.0

- **Emote in combat.** WoW doesn't let addons emote in combat, but it does let a key or a click on a macro button do it, so there are two new ways to use your emote buttons mid-fight:
  - **Keys:** bind *Emote button 1-8* under Options > Keybindings > AddOns > Spicy Kill Streaks. The card shows each button's key. Out of combat a key targets your victim first; in combat it emotes at your current target (after a kill, usually their body).
  - **Pinned bar:** Extras > Emote buttons > *Pinned bar*. Your emote buttons stay on screen (drag the bar to move it, out of combat), and its buttons work in combat the same way. After a kill it says who, and out of combat it targets them first.
- A click on the kill card in combat still waits until the fight ends, and now says how to emote in combat instead.
- Inquisitor's multikills now say the callouts themselves (Double kill, Triple kill... Holy shit), getting more unhinged as they climb. Holy Shit's other lines still take turns after it.

## v2.11.1

- **KOS list:** sharing your KOS and Do not kill lists with the guild is now on by default (KOS list > Settings > Share with the guild; it still needs guild sharing on).

## v2.11.0

- **Emote buttons.** After you kill a player, a card by your Kudos offers up to eight emotes (Spit, Laugh, Cry and Roar to start): one click and your character targets them and does it. Pick them (up to eight) under Extras > Emote buttons. WoW doesn't let addons emote or change buttons in combat, so a click mid-fight emotes once the fight ends (at them by name). Off in battlegrounds and arenas unless you switch it on. The card sits in the Kudos stack, or in its own window you drag where you like (In its own window). What's new (`/sks new`) shows the card and lets you pick your emotes.
- **Enemy radar: Hostile and Peaceful.** The radar remembers how each enemy player behaves around you: when they turn on you (you drop into combat, or they switch to you mid-fight, while they target you and you weren't targeting them), when they gank you, and when they pass you by (on your screen a while, no fight; at most once every 10 minutes). Engage you twice, or gank you once, and they get a **Hostile** skull; pass you by five times without ever engaging or killing you and they get a **Peaceful** sprig, on the alert and the Nearby list (KOS and At War players get their crosshair and crossed swords there instead of the words). Hover a Nearby row for what it means and the tally. Know better? Mark them Hostile or Peaceful yourself with the skull and sprig beside each Nearby row (click the lit one again to go back to the guess), or right-click the row; your mark wins over the guess and shows even with the guesses switched off. It's a best guess from your own encounters (WoW Forever gives addons no combat log); switch it off under Enemy radar > Settings.

## v2.10.0

- **Enemy radar:** the Nearby list shows your score against each player you've fought, after their name: your kills and deaths against them (green when you're ahead, red when they are).

## v2.9.0

- **A new voice pack: Inquisitor.** A zealous inquisitor who enjoys the purge far too much: cold and pleased at first, cackling and unhinged by Godlike. It voices everything: the ranks, multikills, First Blood, Retribution, Pancake, ganks, deaths, Comeback, Big Game Hunter, Grudge, Nemesis, Avenged and duel wins.
- Its lines show under the callouts, as the other story packs' do.
- Wicked Sick, Holy Shit, Humiliation and the gank line take turns through a few lines each.
- The voice cards sit in two rows (setup and the Voice page), and the last letter of a pack's name is no longer clipped.
- **Documentary has four new gank lines**, five in all.
- Ganks: packs with a few gank lines (Movie Trailer, Documentary, Inquisitor) play the next one on every gank, not Headshot or Ownage after the first.

## v2.8.0

- **Enemy radar** (a new page under PvP): a small, quiet card when an enemy player flagged for PvP shows up near you in the open world: their class icon, name in class colour, level and guild, with a soft sound: **Simmer**, our own (a warm chord that swells up slowly and brightens, like heat coming up), **Sonar**, also ours (a soft, low submarine ping with its echo; also a higher one), or Map ping, Soft click, or sounds from elsewhere in the addon (the At War sizzle, the first sound of each assist stinger set (Stars, Synth, Inferno, Blaster), KOS's ready check and alarm drum, the raid warning). It fades after a few seconds and clicks go straight through it. The same player alerts again after 5 minutes at the earliest; several at once join one card ("+2 more"). Off in battlegrounds, arenas, instances, sanctuaries and (unless you turn it on) cities and inns. Players on your KOS list or from a guild you're at war with keep their own, louder alerts.
- **Nearby list** (off until you turn it on): the enemy players seen in the last minute, newest first, still-visible ones at the top, fading as they go, with KOS and WAR tags. Drag it anywhere. Right-click a player to add them to your KOS or Do not kill list (or take them off), or to copy their name.
- **What's new** pops up once after updating, with a live preview of the radar card and list, a pick of sound and the switches: turn it on there, or say no thanks (players updating start with it off; new installs have it on). `/sks new` opens it again.
- The alert sits on the left, just above where Kudos cards appear (drag it anywhere).
- It sees what the game shows addons: enemy nameplates (the page offers to turn them on if they're off, and to show them out of combat and as far away as they go, 60 yards, when they don't), your target, mouseover and your group's targets. Players in stealth or out of sight can't be seen (WoW Forever gives addons no combat log).

## v2.7.1

- **Fixed: NPC kills by your pet.** When your pet landed the killing blow on an NPC, the kill only counted once you clicked the corpse again (the game sends nothing for a pet's killing blow). Now it counts straight away, whether the NPC was your target or only your pet's.

## v2.7.0

- **Callouts cascade:** when several things happen at once (a multikill, a new record and a finished challenge), their callouts now come in one after another, a moment apart, instead of all landing on top of each other. The callout the announcer is saying comes first, together with its voice line, the "you killed" line and a voice pack's taunt, then the rest.
- **ASSIST!** When an enemy you were fighting dies and the killing blow isn't one the addon can see as yours (a teammate's, or your pet's, which the game never shows to addons), you get a smaller steel-blue ASSIST! with a sound. Assists in a row climb: each one within 30 seconds of the last shows ASSIST x2!, x3! and so on and plays the next sound up, until you die. One that lands while the last ASSIST! is still on screen punches in harder and a little bigger. They don't count toward streaks or stats. Off until you turn them on: after updating, a popup shows them off with a live preview, lets you pick a sound (nothing plays until you click one; None is picked to start with) and where they play (battlegrounds and arenas, world PvP or both), and turns them on with one click. Any time later: Callouts > All the spice > Assists.
- **Stinger sounds:** four new sets of five sounds that climb a level each time, made for Spicy Kill Streaks: **Stars** (bright and sparkly), **Synth** (short power chords), **Inferno** (a heavy explosion and growl) and **Blaster** (a laser shot with a big boom). Pick one for assists, or put your own five files in `sounds\custom\stingers\` (1.ogg to 5.ogg) and pick **Custom**.
- **Kudos: Stacking sound.** Kudos for the same kill can now play a stinger set, a level up with each one, instead of the loot toasts at 3 and 5 (still the default).
- **Battlegrounds: killing blows the addon couldn't see still count for challenges.** The game hides some killing blows from addons (your pet's are never shown). When the match ends, the final scoreboard is read, and any it missed count quietly toward kill challenges and today's kills (no callouts). Not after a /reload mid-match, when the addon's own count is short.
- **Modes renamed: Full and Simple** (they were Modern and Classic), so they aren't mixed up with the themes. Nothing changes but the names.
- **What's new shows the latest:** /sks new and the What's new button on Home open "New in 2.7" (the new look, then Assists), not 2.0's window, which is gone (every version is still on the Patch notes page). Opened again later, it shows your assists as they're set, with a Save button.
- **Fixed: Run the setup again** did nothing from WoW's Options > AddOns (the Classic WoW theme) when the Spicy window hadn't been opened that session. It now closes the Options and opens the setup.
- **Callouts: no more Custom button.** It did nothing when clicked. A mix of your own now lights neither choice and says "Your own mix, set below", like the other choices. "Classic" there is now called "The basics", and assists (which have their own switches) no longer turn All the spice into a mix.
- **Assists come faster:** about half a second after the enemy drops, as soon as the honorable kill confirms it (was a flat 1.5 seconds).
- **Classic WoW is now the default theme**, and the Spicy look is called **Modern**. Only new players start in Classic WoW: if you used the addon before, your look stays as it was. The update popup ("New in 2.7") opens on the new look, with both to try (a click switches at once), then Next goes to Assists.
- **Classic WoW theme: the popups match.** The setup, What's new, the Assists popup, the battleground match summary and the war recap now come in WoW's own dialog frame when the theme is Classic WoW: gold headings in WoW's font, cards with tooltip edges (gold when picked) and Blizzard buttons. A new theme shows straight away: anything open is redrawn in it where it was, and picking Classic WoW on the Home page moves you to WoW's Options > AddOns on the same page (picking Spicy there brings the Spicy window back).
- **Debug log** (/sks debug): in a battleground its header shows your killing blows from the scoreboard next to how many the addon counted, and an **Add marker** button puts a numbered marker line in the log.

## v2.6.1

- **Theme: Spicy or Classic WoW.** A new choice at the top of the Home page (and the Classic page), and a new "Pick a look" step in the setup.
- **Classic WoW** fits in with WoW's own UI: /sks and the minimap button open Options > AddOns > Spicy Kill Streaks instead of the Spicy window (in combat, where WoW won't open its Options, the window opens). Kudos and Request help cards look like WoW's tooltips: emoji in action-button slots that light up gold, a Blizzard timer bar, Blizzard buttons, and friends' names in their class colours.
- **Spicy** is the look you know, and stays the default. The Spicy window is always one click away (Full window).

## v2.6.0

- **Settings in WoW's Options:** Options > AddOns > Spicy Kill Streaks now has every page of the settings window (Voice, Callouts, Sharing, KOS list, Challenges, Records, Patch notes and the rest), each as its own entry, drawn in WoW's own classic style: Blizzard buttons, checkboxes, sliders and fonts. Same settings, search, live preview and Test a kill as the window, which is still one click away (Full window, /sks or the minimap button).

## v2.5.0

- **Limit lowbie kill spam** (Sharing, on by default): after 3 ganks in 2 minutes, the rest aren't shared one by one. They go out together every 5 minutes, as one line with the levels of the players you ganked and a word about the younglings. You get a line in chat when it kicks in. It stops after 5 minutes without a gank.

## v2.4.2

- **Battlegrounds:** a killing blow by someone in your group on an enemy you were both hitting no longer counts as yours too, when the game can tell whose it was. (Your own and your group's killing blows look the same at first glance, so both of you were getting it.) When the game won't say, it still counts: a kill is never missed.
- **Spirit of Redemption:** a priest's death that turns into the spirit counts as one death, not two.

## v2.4.1

- **Join the Discord:** the About page links to the new Discord server (releases, help, ideas, and #kill-feed to show off your kills) and to Ko-fi. Click a link and press Ctrl+C to copy it.

## v2.4.0

- **A new voice pack: Documentary.** A wildlife documentary narrator who calmly watches you hunt, then enjoys it far too much. It voices everything: the ranks, multikills, First Blood, Retribution, Pancake, ganks, deaths, Comeback, Big Game Hunter, Grudge, Nemesis, Avenged and duel wins.
- Its lines show under the callouts, as Movie Trailer's and Zealot's do.
- Wicked Sick, Holy Shit and Humiliation take turns through a few lines each, so long streaks don't repeat.

## v2.3.0

- **A bigger battleground summary:** the end-of-match card is wider and shows a lot more:
  - the result (Victory or Defeat), the score and how long the match took, in the header
  - killing blows, best kill streak (with **New record!** when you beat it), honor gained and deaths
  - from the scoreboard: honorable kills, damage, healing, and the battleground's own stats such as flag captures and returns
  - the match's moments: your biggest multikill, your favourite target and your nemesis (the player you killed most, and who killed you most, in their class colours), your longest life and the team sizes
- **Share to party:** the card also shares to your own party when you're in one inside the battleground. The shared line now includes the result, the time and the honor.
- Anything the game hides or doesn't give is simply left off the card.
- **Comeback:** your first kill after dying 3 times in a row. With Surprises on it's "Meat's back on the menu!" (one time in three for Zealot, which has a comeback line of its own); with Surprises off, COMEBACK! in your voice pack.
- **Retribution and Pancake in a voice of your choice:** under Voice, like the multikills ("Same as the voice pack" by default).
- **Fixed: battleground killing blows counted a teammate finishing your target.** The callouts, streaks and records now follow your own killing blows (in a test match: 5 counted, 5 on the scoreboard; it used to say 11).
- **The flag voices are quieter again** (60% of their original volume, down from 80%).

## v2.2.0

- **Class colours in the feed:** kills and deaths shared by your party, guild and friends show both players' names in their class colours, in chat and on screen. Both of you need 2.2.0 for the colours; older versions still show the lines as before.
- **Some peace for a session:** the minimap chilli's menu has **Just me**, **Party only** and **Guild only** for this session, and **Back to normal**. They limit what you share and what you see (kills, deaths, challenges, help requests) until you log out or /reload, without touching your settings.
- **Quieter dungeons and raids:** in a dungeon or raid, your party's, guild's and friends' kills and deaths show only as a chat line: no combat text, sounds or Kudos cards. Your own callouts and effects are unchanged. The new **Instances** card under Sharing switches it back on for dungeons and raids separately.
- **A friend's finished challenge** now also shows in chat when you have their chat feed on.
- **Bangers is the default callout font**, the same as the logo. If you picked a font before, you keep it; if you never did, your callouts switch from Impact to Bangers.
- **The setup's sharing step** also asks about dungeons and raids (hidden with Just me).
- **The settings window is a little taller by default**, so the menu fits with Patch notes at the bottom (it overlapped Sound board).
- **The setup's Kudos step** plays the same live preview as the Kudos page by itself: a friend's kill, kudos for yours and a death, in turn.
- **Snooze quiets everything but chat:** while snoozed there's no combat text, effects, Kudos or help cards, and no friends' kills on screen. Chat lines still come in, and previews and Test a kill still show.
- **Fixed: a friend's challenge showed twice** when they're in your party and your guild (it came by both).
- **The Kudos popup starts small, just above your chat window** (it sat higher up, against the left edge). If you've moved it, it stays where you put it; Reset position puts it back above the chat.

## v2.1.0

- **Surprises:** a new switch under Callouts (and on the Classic page). Certain moments have a chance to trigger a bonus effect; switch it off to keep to the usual sounds. It's on in Modern and with **All the spice**, and off in Classic mode and with the **Classic** callouts.
- **Retribution's surprise is rarer** (15% of the time instead of a third), and never happens in battlegrounds or arenas, where nearly every kill is a Retribution.

## v2.0.5

- **Fixed: a battleground kill counted as you died.** In battlegrounds the addon guesses your kills from a hidden killing blow plus your target disappearing. Your target also disappears when you die, so a teammate's kill at that moment was counted as yours, on the player who had just killed you. A guess now waits a moment and is dropped if you've died.

## v2.0.4

- **Quieter flag voices:** the flag taken, dropped, returned and scores lines play at 80% of their old volume.

## v2.0.3

- **Fixed: the match summary named the zone you queued from** (Share to battleground and Share to guild said "Thunder Bluff" instead of the battleground). It now takes the battleground's or arena's own name.
- **The KOS list is for world PvP only:** in battlegrounds and arenas, players who kill you aren't tallied, offered for your KOS list or made your nemesis, and there are no sighting alerts or payback callouts.

## v2.0.2

- **Tidier chat lines:** a gank's shaming line ("Bully!") shows once, not again on the "You have ganked" line.

## v2.0.1

- **Fixed: a loud Holy Shit! at the end of a battleground.** WoW Forever hides killing blows on the scoreboard during a match and shows them all on the final one. The addon took that jump as a burst of new kills, counting them again and chaining a multikill up to Holy Shit!. Scoreboard jumps after the match ends, or of more than two at once, are now ignored.

## v2.0.0

The biggest update yet: a new settings window, guild wars, daily and weekly challenges and personal records.

### A new settings window
Every setting now lives in one window, rebuilt from scratch. Pages are grouped under Kill streaks, Social, PvP and More, each with its own icon and colour. A search box at the top finds any setting, even by everyday words like "loud" or "quiet". Big groups of switches became simple choices: effects from Off to Max, who sees your kills, and how loud your friends' kills are. Voices are cards you click to hear, and each one says whether the pack has every line. Stats has its own page, and WoW's AddOns list opens this window.

### An animated live preview
The box at the top of each page plays what a setting does. Callouts punch in, sparkles burst, the edges flash, and Kudos and help cards slide in as they really look. Hover a setting to see it, even while it's off.

### Classic or Modern, and a shorter setup
The setup starts by asking how you want to play. **Modern** is everything the addon does. **Classic** is just the announcer, with all its settings on one page. Then it's quick steps: voice, effects and font, who sees your kills, and Kudos. Switch modes any time.

### Daily and weekly challenges
Three challenges a day and three a week, the same for your whole guild: kill streaks, multikills, Big Game Hunter, flag captures, kudos, avenging friends, war kills and more. Complete one for a **CHALLENGE COMPLETE!** callout and a jingle, and your friends see it too.

### Personal records
Your all-time bests for each character: best streak, most kills in a day, biggest multikill, your favourite target and your nemesis, and more. Beat one and you'll hear about it.

### At War
Guild wars. Your GM and officers declare war on another guild, with a kill goal or an end date if they like. Every kill on that guild counts for yours and earns you Scoville, climbing from Bell Pepper to Carolina Reaper. You're warned when one of them is nearby, their tooltips say you're at war, and war kills get their own sounds.

### Voices
- **Zealot is complete:** its own lines for every multikill, and more when you die.
- **Multikills in another voice:** pick a voice just for Double Kill to Holy Shit.
- **Female, Sexy and Baby** stay in their own voice for lines they don't have.
- **Trailer is now Movie Trailer.**

### Fixes
- Characters with the same first name each keep their own guild board row, stats and Scoville.
- A death counts once (with a pet out it could count twice).

## v1.15.0

- **At War:** a new tab for guild wars.
  - Your GM or an officer declares war on a guild (target one of its members, or type the name, or `/sks war <guild>`), with an optional kill goal and time limit. It ends at the goal or time limit, or when an officer ends it (`/sks peace <guild>`). Everyone running the addon gets the result in chat, and officers get a button to post it in guild chat with the top killers.
  - **Scoville:** each kill on a member of that guild earns you reputation: +10 a kill, +5 if they're on your KOS list, +10 if they're 10+ levels above you, +2 for the same player again within 10 minutes, nothing for grey-level players. Tiers: Bell Pepper, Jalapeño (100), Habanero (400), Ghost Pepper (1,000, about 100 kills) and Carolina Reaper (2,500, about 250 kills).
  - Each kill also counts towards your guild's total for that war, with a **scoreboard** of your guild's killers on the page.
  - **War sounds** (the game's own), on top of the usual kill sounds: a drum hit when war is declared, a sizzle on every war kill, a war horn for each new Scoville tier, a fanfare when the kill goal is reached, and another when a war ends. All on the Sound board; switch them off on the At War page. **War drum** is a new sighting sound too.
  - You're notified when a member of that guild is seen nearby, with its own sound, and their tooltip shows it.
  - Needs "Share with my guild" on. Guildmates need 1.15.0.
- **Home** has an At War switch and shortcut, and the At War tab has its own preview.

## v1.14.0

- **Home tab:** the settings window now opens on Home: your month at a glance (best streak, kills, kudos), the voice pack with a sample and Test a kill, **Snooze** (30 minutes, 1 hour, 2 hours, or sounds back on), the main features as switches (sounds, callouts on screen, party and guild sharing, Kudos, KOS list, Request help, gank shaming) and shortcuts to every page.
- **The preview follows the page:** the Kudos page previews Kudos (a friend's kill, kudos you get, a death, a help request), the KOS list page previews sightings, payback, nemeses and Do not kill, and the Friends page previews party and guild lines. **Show in game** shows the one you picked. Pages where a preview means nothing (Guild board, Extras, Sound board, About, Patch notes) don't show one and use the space.
- The menu on the left is a little more compact, so it fits with Home added.
- **After an update, chat says what's new:** a short note with the new features since the version you had (three at most, then "...and N more"), and where to read the rest (`/sks news`). An update with only fixes gets a single line.

## v1.13.5

- **Fixed: ganks on players with a family name weren't caught.** The level the addon saw ("Xc", from your target or a nameplate) never matched the name in the kill ("Xc Bnm"), so with no known level the kill played the normal callouts and counted towards your streak. Levels are now matched by first name. This also fixes Big Game Hunter and Got ganked for those players.
- **A gank is now a grey-level player** (worth no honor), the game's own rule, instead of "10+ levels below you": at level 41 that's level 32 and below.

## v1.13.4

- **Kudos:** 😂 now plays the sender's `/laugh` (their race and sex) instead of their `/cheer`, for a kill or a death. The other emoji are unchanged.

## v1.13.3

- **New defaults** for others' kills and deaths (Friends page): party and guild members' kills now show in chat, as combat text and with sounds, and their deaths too. Friends' show in chat and with sounds (no combat text), deaths included.
- **New Kudos popup defaults:** 90% size, 340-wide cards, growing upwards.
- Only settings you never changed follow the new defaults; anything you set yourself stays as it is.

## v1.13.2

- **NPC kills are just for you** (with **Count NPC kills** on): their callouts, sounds and effects play with a streak of their own, but they're no longer sent to your party, guild or friends, don't count in your stats or on the guild board, and leave your real kill streak alone. Dying resets the NPC streak too.

## v1.13.1

- **Fixed: killing the same player again wasn't counted.** Once you'd killed a player, every later kill on them was ignored until you changed zone (no callout, no streak, no KOS payback). In world PvP, where you meet the same players again and again, that missed a lot. Now a repeat only counts once if the game reports it twice within a few seconds.
- **Your kill line in chat shows your streak:** "Spicy killed Bob! (4 streak)", from the 2nd kill in a row (not if your own Kill text already has `$s`). Friends' kills in your feed say it the same way now ("(4 streak)" instead of "(streak 4)").

## v1.13.0

- **Share your KOS and Do not kill lists with the guild** (optional, off by default: **Share with the guild** on the KOS list page, with guild sharing on). Your players go to guildmates who share too, and theirs show on your tooltips: **Guild KOS (Bob)** or **Guild: Do not kill (Bob)**, when the player isn't on your own lists. Only players you've seen (matched by their unique ID) are shared, up to 40 each. Lists go out at login and when you add or remove someone; nothing is sent from battlegrounds. A guildmate's list only shows on tooltips: payback, sightings and reminders stay yours. Guildmates need 1.13.0.

## v1.12.0

- **Do not kill list** at the bottom of the KOS list page: players you'd rather leave alone (friends on the other faction...). Target one and you're reminded, once per session: "<name> is on your Do not kill list." Add your target (matched exactly) or a name, on the page or with `/sks dnk <name>`. Someone on it never becomes a nemesis or gets an "Add to KOS" offer, and adding them to one list takes them off the other.
- **Tooltips:** a player's tooltip says **KOS list**, **Nemesis (KOS list)** or **Do not kill**.

## v1.11.2

- **No more "No player named 'Name' is currently playing."** At login the addon asks your online friends whether they run it. WoW Forever doesn't say which realm a Battle.net friend is on, so it asks them all, and the game answered for those on another realm with that line. It's hidden now, and a friend the game can't reach isn't asked again that session (`/sks friends` lists them as left out).

## v1.11.1

- **Trailer:** the line it says now shows under the callout, smaller and in white (like Zealot), for the ranks, First Blood, Retribution and the multikills.
- **Trailer is louder**, about as loud as Zealot (it was well under the other packs).
- Packs with their own lines can show them under multikills too, also in the settings preview.

## v1.11.0

- **New voice pack: Trailer**, a movie-trailer narrator who slowly loses it. Foreboding one-liners for every rank and multikill (*Three bodies. One survivor.*, *This summer, fear has a name.*), breaking into laughter as your streak climbs, plus its own First Blood, Retribution, Pancake, Prepare, Gank and Ganked lines. Pick it under `/sks` > Sound or in the setup.
- **Fresh lines:** Trailer takes turns through two Humiliation lines, three Gank lines and two Ganked lines, so they don't repeat every time.
- **Setup:** the voice step shows the seven packs in a row of four and a row of three.

## v1.10.1

- **Settings:** buttons next to a dropdown or text box (Play, Add...) line up with the box instead of its label.
- **Zealot:** the taunt now shows under the callout in game, smaller and in white, like in the live preview (it was as big as the callout).

## v1.10.0

- **KOS list: add your target.** Target an enemy player and their name is already filled in on the KOS page: **Add** puts them on the list for sure (by their unique ID). `/sks kos <their name>` does the same.
- **KOS sighting sound:** pick Raid warning, Boss warning, Alarm clock, Ready check, PvP queue pop, Whisper, Alarm drum, Chime, "Eternal agony awaits you!" or None, with a Play button (KOS list page).
- **Tidier Announcer page:** the callout switches are split into Callouts, Ganks, Battlegrounds and Streaks, with shorter descriptions.
- **Your kill streak survives a `/reload`** (and a disconnect or quick relog, within 10 minutes). Before, reloading the UI started it again from 0.

## v1.9.0

- **`/sks who` says when it's done:** once everyone had time to answer, one line with how many other players run it ("Done: 3 other players run Spicy Kill Streaks."), or that nobody did. Friends' answers count too.
- **Guild board: one row per player.** A guildmate could be on it twice, once with their family name ("Cora Nado") and once without ("Cora"), as different messages name them differently. The board now keeps one row per player, shows the full name, and merges the doubles it already has (keeping the higher numbers). Muting someone covers them with or without the family name too.
- **Test a kill and Test death leave your streak alone:** a test kill added one to the kill streak you were on, and a test death reset it to 0. They never touched your saved stats, and still don't.
- **Show in game** (under the live preview) now shows the sample you picked (Kill, Rank, Multi, Payback, Godlike or Gank), with its text, colours and sound, in your voice pack's words. Before, only three of them matched.
- **Patch notes in game:** open **Patch notes** at the bottom of the settings window's menu (or `/sks news`) to see what changed in each version; click a version to open or close it. After an update, one chat line says where to find them.
- **Zealot voice pack:** holy-warrior taunts. The taunt is the big callout ("HIS JUSTICE IS SWIFT!") with the usual name above it ("RAMPAGE!"); chat and the log keep the usual names. Its own lines for First Blood, Headshot, every rank, Retribution, GRUDGE SETTLED!, NEMESIS SLAIN!, BIG GAME HUNTER!, comebacks, avenging a friend, duel wins, ganks, being ganked, falling to your death and Prepare. Godlike takes turns between three lines and Humiliation between three. Multikills and secrets use the Male voice.
- **BIG GAME HUNTER!** Kill a player 10+ levels above you (or a ??) for its own callout and announcer line, with "You took down a level 60 <name>!" in chat. As sure as the gank checks: their level was seen in the last few minutes and they're a player. Friends on 1.9.0 see it in their feed too. Switch it off under Announcer > Callouts; it's on the Sound board.
- **Kudos emoji:** ☠️ is gone (💀 is enough), and 😭 (posted in chat as "Noooo!") and 👏 ("Well played!") are new: ten emoji, two rows of five. A ☠️ from an older version still shows.
- **Muting is easier and covers everything:** a **Mute** button next to each player on the Guild board (and **Unmute**), and a muted player's Kudos and help requests are hidden too, not just their kills and deaths. The Friends page says how to mute.
- **Friends who are also guildmates** aren't whispered any more while you share with the guild (they get everything through the guild), and the "do you run it?" questions to friends go out one every 2 seconds instead of all at once at login (a burst of whispers could make the server hold back the addon's messages for a while).
- **KOS list:** your kill-on-sight list, on its own **KOS list** page.
  - After a player kills you for the second time, a card offers **Add to KOS**.
  - **Nemesis:** a player who kills you 3 times in a row (without you killing them back) becomes your nemesis by themselves: "<name> IS NOW YOUR NEMESIS!", and "Your nemesis <name> strikes again!" after that.
  - **Payback:** killing someone on the list plays **GRUDGE SETTLED!** (**NEMESIS SLAIN!** for a nemesis), each with its own announcer line (a surprise) and the big effects, with no time limit.
  - **Sightings:** when a listed player is your target, mouseover or on a nameplate: "KOS: <name> (60) nearby!" with the raid warning sound (once every 2 minutes per player).
  - Add anyone by name with `/sks kos <name>` or on the page. A typed name stays *unconfirmed* until you see a player with that name and confirm it's them; only then does payback play.
  - The page lists everyone on it with kills each way, and your other rivals with an **Add to KOS** button. Players are always matched exactly (by their unique ID), never by name alone.

## v1.8.3

- **Friends:** your kills now go to **every online friend who runs Spicy Kill Streaks** (no limit of 10), and only to them. With My friends on, the addon finds them by itself: it asks at login and when a friend comes online (each friend at most every 5 minutes). The Friends page lists just the friends with Spicy Kill Streaks. Battle.net friends count too, even though WoW Forever doesn't tell addons which realm they're on: answering proves they're reachable. `/sks friends` lists every friend the addon can see and why any is left out (offline, another game or realm, other faction).

## v1.8.2

- **The Kudos popup fades out in combat** and comes back after the fight. Its cards don't count down while hidden, so you can still react after the fight (friends now accept kudos up to 3 minutes after their kill). Kudos you get during a fight still flash in your combat text. Switch it off with **Hide in combat** on the Kudos page.

## v1.8.1

- The setup's sharing step has a third choice: **Share with my friends** (friends list and Battle.net friends on your realm), next to party and guild.
- `/sks who` asks your online friends too, and prints each friend's answer (their version, and whether they share with friends).

## v1.8.0

- **Share with friends:** a new **My friends** switch (Friends page, off by default) shares your kills and deaths with characters on your friends list and Battle.net friends playing on your realm (or a connected one) and faction, one hidden addon whisper each (at most 10). Their kills show with their own **Friends' kills** settings (chat, combat text, sounds, deaths), and Kudos and Request help work with friends too. Only whispers from actual friends are shown.
- **Friends online** list on the Friends page: who's online, **Who runs it?** to see who has Spicy Kill Streaks (and whether they share), and per friend **Share with them** and **Show their kills**.
- **Mute players:** `/sks mute <name>` hides anyone's shared kills and deaths (party, guild or friends); the Friends page lists them with Unmute buttons.
- **Kill screenshots:** ganks now take one too when "Every kill" is on (they didn't), and every kill screenshot waits a moment so your callout and sparkles are in the picture.
- Debug log: screenshots now write whether the call worked and whether the game reports the screenshot as taken or failed (for tracking down kill screenshots not being taken).

## v1.7.0

- **Flag sounds** in Warsong Gulch (and captures in Eye of the Storm): Unreal Tournament style announcer lines when a flag is taken, dropped or returned (blue = Alliance, red = Horde), and "Blue team scores!" / "Red team scores!" on a capture. Only when the battleground's own lines are readable to addons. Switch them off under Announcer > Callouts; all eight are on the Sound board.
- **Kudos has its own settings page** (between Friends and Guild board), with a note at the top that it needs party or guild sharing on.
- **Kudos card width:** a **Card width** slider on the Kudos page makes the cards wider (or narrower), so longer names and text fit.
- **A nicer battleground summary:** a proper header with the chilli, bigger numbers in tiles with a coloured strip, the note under them, and the share buttons in a footer (no more text running into a button).

## v1.6.1

- **Ganks in a group:** killing a player 10+ levels below you now counts as a gank when you're in a group too. Before, a lower-level party member earning honor from the kill made it count as a normal kill.

## v1.6.0

- **Avenging is a Retribution:** kill the player who killed a guildmate who asked you for help, and it plays as a Retribution, with "You avenged <name>!". They get told straight away: "<you> avenged you! <killer> is down", once, even if your kill also reaches them in the feed.
- **More surprises:** a few special moments are no longer named or playable on the Sound board or in the settings (their switches stay, with neutral names), so you find out what they are in game.
- **New secrets** for long kill streaks (and one more for a certain kind of player). The Sound board says there are bonuses, not what they are.
- **The guild board stays in sync:** at login your board goes to the guild, and guildmates merge it, keeping the highest best streak, kills and deaths seen for each player (they only ever rise within a month, so the highest is the latest). They answer with just the entries where they know more, so everyone ends up with the same board, including players you were never online with. Your own numbers always come from you. Needs guild sharing on; nothing is sent from battlegrounds. Guildmates need 1.6.0 to take part.

## v1.5.0

- **The Kudos popup is smaller and gets out of the way sooner:** smaller cards and emoji, at most 3 cards at once, a friend's kill stays 20 seconds (was 30) and kudos you get 6 (was 8). A **Popup size** slider under Friends > Kudos makes it smaller or bigger still.
- **The Kudos popup sits on the left side of the screen** by default now, with a see-through move handle at the spot where cards appear: mouse over it and it shows, drag it to move the popup, any time (no cards or unlocking needed). Its spot is saved; Reset position puts it back on the left.
- **Kudos are on by default** now: the popup with emoji shows for your party and guild members' kills and deaths unless you switch it off under Friends > Kudos. (If you switched it off yourself before, it stays off.)
- **Request help:** when a player kills you in the open world, a card offers **Need help!**. One click asks your party and guild (as far as you share with them): friends running the addon get a card with who killed you and where (the zone; your map position too if you switch that on), a raid warning sound, and **On my way** and **Waypoint** buttons. You see who's coming. Once a minute at most. Optionally also posted as a chat line. Settings under Friends > Request help; `/sks aid` previews it.
- **AVENGED!** Kill the player who killed a friend who asked you for help, and you get an "AVENGED <friend>!" callout. When a friend kills whoever killed you lately, you see that they avenged you.
- Nothing is sent from battlegrounds or arenas, so help requests work in the open world only.

## v1.4.0

- The Kudos popup is narrower: the nine emoji sit in two rows (5 + 4).
- **Flag captures:** when the battleground announces that you captured a flag (Warsong Gulch, Eye of the Storm), you get a "FLAG CAPTURED!" callout and sparkles (no sound: the game plays its own), and the match summary counts it. Only when the game's line is readable and names you. Switch it off under Announcer > Callouts.
- **Kudos popup can grow upwards:** Friends > Kudos > **Grow upwards** stacks new cards up from the popup's spot instead of down (handy near the bottom of the screen).
- **Battleground kills are stricter, and named:** the best guess now counts a hidden killing blow only when your target, an enemy player you saw alive a moment before, disappears with it (the game clears a target the moment it dies). The victim is named, so Retribution and the rest work there too. A kill on someone you weren't targeting is missed; a party member's killing blow on your own target can still count (the game doesn't say which of you it was).
- **Battleground summary:** at the end of a battleground or arena match, a small card shows your killing blows and your best kill streak in that match. **Share to battleground** and **Share to guild** post it as one chat line ("{skull} Warsong Gulch: 11 killing blows, best kill streak 5"); nothing is posted unless you click. When the match ends, the killing blows come from the scoreboard; if you leave before the end, they're the addon's own count. Turn the card off under Announcer > Callouts; `/sks summary` shows a sample.

## v1.3.0

- **Kudos are emoji now:** 😂 😃 👍 👎 🙏 ☠️ 💀 ❤️ 🎉, the same nine for a friend's kill or death, in one row of icons. They show as pictures in the popup and in the combat text (WoW's fonts can't draw emoji, so they ship as images, from Twemoji). A kudos posted in chat uses words instead ("LOL!", "GG!", "<3", a {skull} marker...). Kudos from 1.1 and 1.2 still show; friends need 1.3.0 to see emoji kudos.

## v1.2.0

- **Friends' sounds are a little quieter:** sounds for party and guild members' kills and deaths play at about 75% of the volume of your own, so yours stand out.
- **Battlegrounds and arenas are just for you:** nothing is shared from them any more (WoW Forever blocks addon messages there for the whole match anyway, and it was spammy), Kudos included, and kills and deaths there don't count on the guild board. Your own announcer works as before.
- Elsewhere, a message the game refuses because of a short lock is held and sent when it lifts (for up to a minute). The debug log says why a message was refused.
- A kill with an unknown victim ("an enemy") can no longer set off Retribution.
- **Battleground kills are back (best guess).** WoW Forever now hides who landed a killing blow in battlegrounds, and the killing blows on the scoreboard. The addon now counts the hidden killing-blow event as your kill when you're alive, in combat, and an honorable kill for you comes with it. It may now and then count a party member's killing blow. The victim is your dead target, or "an enemy". Switch it off under Announcer > Callouts ("Battleground kills"). The debug log numbers each one, so you can compare with your killing blows on the scoreboard.
- Debug log: in battlegrounds it also writes what the game still lets addons read when the killing blows are hidden (your scoreboard row, honor, the hidden killing-blow event). `/sks note <text>` adds a marker to the log. It also reads your killing-blow character statistics; `/sks stats` shows them.

## v1.1.0

- **Ganks have a sound:** killing a player 10+ levels below you plays "Pint sized!", at most once a minute. Ganks in between play Headshot and Ownage in turn. Flamboyant keeps its own gank line.
- **Kudos:** react to your friends' kills and deaths. When a party or guild member running the addon gets a kill, a small popup offers **Zug zug!**, **For the Horde!** (or Alliance, your own faction), **Hell yeah!** and **Thumbs up!**; when they die, **RIP** and **F**. One click sends it to them only: it pops up on their screen with a running count ("+3"), and flashes in their combat text too (smaller and calmer than a kill). Kudos stack: each one after the first for the same kill comes in a bit bigger and warmer, with a small sparkle burst that grows too.
- **Kudos sounds** (the game's own): each kudos plays the sender's own `/cheer` (their race and sex), the 3rd for the same kill adds the legendary loot toast and the 5th the Azerite loot toast. RIP and F play Shadow Word: Pain. Switch them off under Friends > Kudos; **Preview kudos I get** and **Preview RIP / F** play them. Off by default: switch it on under Friends > Kudos. Getting kudos is on by default.
- Kudos can also be posted as a normal line in party or guild chat ("Zug zug! (to Bob for Rampage)"), which everyone sees. Off by default, at most one post every 15 seconds.
- Kudos follow your sharing settings: they go back the way the kill came (party or guild), only for kills and deaths from the last 30 seconds, one per kill or death, and only kudos for something you just did are shown.
- `/sks kudos` (or Friends > Kudos > Unlock to move) shows sample rows so you can drag the popup where you want it. **Preview kudos I get** (or `/sks kudos got`) shows what it looks like when friends send you some.

## v1.0.1

- Ganking someone plays Headshot until it has its own sound (it was silent). Flamboyant keeps its own.

Everything new in 1.0.0:

- **New settings window** (`/sks`): sections on the left (Announcer, Sound, Screen, Friends, Guild board, Extras, Sound board, About), a **live preview** at the top that shows your font, size and voice pack's words, and buttons for Test a kill, Stats and the Debug log. The old options window is still there: `/sks classic`.
- **New setup**: Welcome, Voice (click to hear each pack), Flair and font, Callouts, Friends, Ready. It opens once for everyone on their first login with 1.0.0, including players who set up an older version.
- **Minimap button** (the chilli): left-click for settings, right-click for a menu (snooze, settings, test, debug log), Shift-click to snooze or wake up, drag to move. It shows zZ while snoozed. Hide it from its menu or About; `/sks minimap` brings it back.
- **New rank ladder, one rank per kill:** Headshot 1 (First Blood once a day), Ownage 2, Killing Spree 3, Rampage 4, Dominating 5, Unstoppable 6, Wicked Sick 7, then **Godlike** from 8, the top tier with the biggest effects, on every kill after. The kill counts are fixed; the sliders are gone.
- **Ganks:** killing a player 10+ levels below you gets a bit of shame ("Bob ganked a level 12 Alice. Bully!") instead of a callout, and doesn't count towards your streak. Dying to a player 10+ levels above you (or "??") says "You got ganked by Bob (60)". Both only happen when the addon is sure: the levels were seen in the last few minutes, the other side is a player, and for your kill no honor came. Anything unclear plays as normal. Friends see your ganks too (with 1.0.0+). Both can be turned off under General.
- **Comeback:** your first kill after dying 3+ times in a row gets the Butcher: "Looks like meat's back on the menu, boys!" (the game's own sound). Turn it off under General.
- One Retribution in three is the Candle King: "You no take candle!" (the game's own sound).
- The game's own sounds (the Peon, the Candle King, the Butcher) play louder, to match the others.
- Getting ganked plays the Peon's "Me not that kind of orc!" (the game's own sound; Flamboyant has its own line).
- **Sound board** (`/sks` > Sound board): every sound with a play button, what it is and when it plays, in your voice pack. It plays even with sounds off, muted or snoozed.
- **About:** who makes the addon and where to send feedback.
- A couple of secrets at 10 and 20 kills in a row.
- **New voice pack: Flamboyant**, the Heroes of Newerth announcer. Cherry Poppah, Rainbow Warrior, Unicorn Stampede, It's a three-way... The callout text changes to match, in rainbow letters, and Godlike takes turns between Super Star, Diva and Fabulous.
- **Triple Kill** has its own voice in the male pack now.
- **Guild board:** your best kill streak and kills this month are shared with guildmates who run the addon (and share with the guild). At login, after the guildmate count, the top 3 killers of the month are listed. **Guild board** in the settings shows the top 10, with buttons to post the top 3 in guild or party chat. The board starts again on the 1st of each month. Turn the login line off under Sync. The board also counts deaths, and **Post to guild chat** sends one line with the top killers ("1. Panda (12)") and the most deaths (one line, because WoW Forever only lets an addon post once per click).
- **More fonts for the combat text:** eleven bundled fonts (Bangers, Luckiest Guy, Anton, Bebas Neue, Russo One, Black Ops One, Permanent Marker, Teko, Grandstander, Orbitron, Press Start 2P), Expressway when Daylight UI is installed, WoW's Narrow, and every font your other addons share through SharedMedia (ElvUI, Details...). Picking one shows a preview. The Fancy font is gone (it falls back to Classic). Restart the game after updating so WoW sees the new font files.
- **Debug log window:** `/sks debug` (or the box under Tests > Troubleshooting) opens a small, movable, resizable window where the detection details are written, with timestamps and the client version at the top. The text can be selected: **Select all**, then Ctrl+C to copy it (addons can't write to the clipboard themselves). **Clear** empties it; closing the window turns debug off.
- `/sks debug` now also shows who the Death Recap names when you die, how each kill's victim was found, and the Retribution check. `/sks recap` prints your last Death Recap.

## v1.0.0

- **New settings window** (`/sks`): sections on the left (Announcer, Sound, Screen, Friends, Guild board, Extras, Sound board, About), a **live preview** at the top that shows your font, size and voice pack's words, and buttons for Test a kill, Stats and the Debug log. The old options window is still there: `/sks classic`.
- **New setup**: Welcome, Voice (click to hear each pack), Flair and font, Callouts, Friends, Ready. It opens once for everyone on their first login with 1.0.0, including players who set up an older version.
- **Minimap button** (the chilli): left-click for settings, right-click for a menu (snooze, settings, test, debug log), Shift-click to snooze or wake up, drag to move. It shows zZ while snoozed. Hide it from its menu or About; `/sks minimap` brings it back.
- **New rank ladder, one rank per kill:** Headshot 1 (First Blood once a day), Ownage 2, Killing Spree 3, Rampage 4, Dominating 5, Unstoppable 6, Wicked Sick 7, then **Godlike** from 8, the top tier with the biggest effects, on every kill after. The kill counts are fixed; the sliders are gone.
- **Ganks:** killing a player 10+ levels below you gets a bit of shame ("Bob ganked a level 12 Alice. Bully!") instead of a callout, and doesn't count towards your streak. Dying to a player 10+ levels above you (or "??") says "You got ganked by Bob (60)". Both only happen when the addon is sure: the levels were seen in the last few minutes, the other side is a player, and for your kill no honor came. Anything unclear plays as normal. Friends see your ganks too (with 1.0.0+). Both can be turned off under General.
- **Comeback:** your first kill after dying 3+ times in a row gets the Butcher: "Looks like meat's back on the menu, boys!" (the game's own sound). Turn it off under General.
- One Retribution in three is the Candle King: "You no take candle!" (the game's own sound).
- The game's own sounds (the Peon, the Candle King, the Butcher) play louder, to match the others.
- Getting ganked plays the Peon's "Me not that kind of orc!" (the game's own sound; Flamboyant has its own line).
- **Sound board** (`/sks` > Sound board): every sound with a play button, what it is and when it plays, in your voice pack. It plays even with sounds off, muted or snoozed.
- **About:** who makes the addon and where to send feedback.
- A couple of secrets at 10 and 20 kills in a row.
- **New voice pack: Flamboyant**, the Heroes of Newerth announcer. Cherry Poppah, Rainbow Warrior, Unicorn Stampede, It's a three-way... The callout text changes to match, in rainbow letters, and Godlike takes turns between Super Star, Diva and Fabulous.
- **Triple Kill** has its own voice in the male pack now.
- **Guild board:** your best kill streak and kills this month are shared with guildmates who run the addon (and share with the guild). At login, after the guildmate count, the top 3 killers of the month are listed. **Guild board** in the settings shows the top 10, with buttons to post the top 3 in guild or party chat. The board starts again on the 1st of each month. Turn the login line off under Sync. The board also counts deaths, and **Post to guild chat** sends one line with the top killers ("1. Panda (12)") and the most deaths (one line, because WoW Forever only lets an addon post once per click).
- **More fonts for the combat text:** eleven bundled fonts (Bangers, Luckiest Guy, Anton, Bebas Neue, Russo One, Black Ops One, Permanent Marker, Teko, Grandstander, Orbitron, Press Start 2P), Expressway when Daylight UI is installed, WoW's Narrow, and every font your other addons share through SharedMedia (ElvUI, Details...). Picking one shows a preview. The Fancy font is gone (it falls back to Classic). Restart the game after updating so WoW sees the new font files.
- **Debug log window:** `/sks debug` (or the box under Tests > Troubleshooting) opens a small, movable, resizable window where the detection details are written, with timestamps and the client version at the top. The text can be selected: **Select all**, then Ctrl+C to copy it (addons can't write to the clipboard themselves). **Clear** empties it; closing the window turns debug off.
- `/sks debug` now also shows who the Death Recap names when you die, how each kill's victim was found, and the Retribution check. `/sks recap` prints your last Death Recap.

## v0.6.0

- **First Blood** on your first kill of the day (per character). After that, a streak's first kill is Headshot as before.
- **Retribution** when you kill someone who killed you in the last hour. It plays instead of the other kill sounds.
- **Pancake** when you die with no killer (falling, drowning, lava): "You just PANCAKED from falling or drowning." instead of "killed by an unknown enemy", with its own sound instead of Humiliation. Friends' deaths like that show as "Bob just PANCAKED from falling or drowning." (also from friends on older versions).
- All three can be turned off under General. Their sounds are included now, and so is **Headshot**'s (other voice packs use these too).
- Removed the **"Finish him!"** option: WoW Forever hides enemy health from addons in combat, so it never worked.

## v0.5.0

- **Mute sounds** in battlegrounds and arenas, dungeons or raids: three new boxes under Sounds. Text and effects still show.
- **`/sks snooze`** mutes the sounds for 30 minutes (`/sks snooze 60` for an hour, `/sks snooze off` to undo). It lasts through a /reload and says when it's over.

## v0.4.0

- **Update notice:** when a guildmate or party member runs a newer version, a chat line says so (once per session). Only players on 0.4.0 or later get the notice, so 0.3.0 users need to update once by hand. Turn it off under Sync.

## v0.3.0

- **Battlegrounds:** kills are found again when the scoreboard lists you with your family name ("Name Family") or hides GUIDs. New `/sks score` (in a battleground or arena) shows how the addon finds your row on the scoreboard.
- **Headshot** on the first kill of a streak. The ranks now start at the second kill: Ownage 2, Killing Spree 3, Rampage 5, Dominating 7, Unstoppable 9, Godlike 11, Wicked Sick 13 (change them under Streak ranks). Turn Headshot off under General. The sound isn't included: put a `headshot.ogg` (or `.mp3`) in `sounds\` or your voice pack's folder.
- **Multikills:** kills within **30 seconds** (was 10) chain, and there's a new **Triple Kill** between Double and Multi: Double, Triple, Multi, Mega, Ultra, Monster, Ludicrous, Holy Shit. Add a `triplekill.ogg` to `sounds\` for its voice; until then it plays the Multi Kill sound. Friends still on 0.2.0 see your multikills one step lower (your Triple shows as their Multi).

## v0.2.0

- Party and guild sharing is now **on by default**: it's what makes the addon fun with friends. The setup has a new "Better with friends" screen that explains it, previews a friend's kill and has the boxes to switch it off. Players who set up 0.1.x see that screen once.
- Added /pulse to the emotes you can pick for kills and duels.

## v0.1.1

- Kill and duel emotes work again. Built-in emotes (/cheer, /bow ...) play by themselves, after combat if you are fighting.
- WoW Forever only lets a custom emote message go out from a key press, so a kill now gets it ready and `/sks emote` sends it (put it in a macro on a key). This stops the "Interface action failed because of an addon" error.
- `/sks test emote` sends your kill emote for real.
- Party and guild kill lines start with a chilli and a skull, show the killer in an accent colour, and give levels: "Bob (10) was killed by Hogger (11)". Your level shows below max level, the other's when it differs from yours. Both sides need 0.1.1 for levels; 0.1.0 users still see the kills.

## v0.1.0

First release: a rewrite of dG KillShot for WoW Forever.

- Kill detection that works without the combat log: the battleground and arena scoreboard, the game's killing-blow event everywhere else, and the Death Recap for your own deaths. Only your own killing blows count.
- Seven streak ranks and seven multikill levels with sounds, colours and on-screen callouts; every-kill or Unreal Tournament style.
- Four voice packs, a separate Humiliation voice, and a folder for your own sounds.
- Optional effects: animated combat text, sparkle bursts (stars, chillies, confetti) and a screen-edge flash. Movable.
- Opt-in party and guild sync, with separate chat, combat text, sound and death settings for party members and guild members, plus a login line saying how many guildmates use the addon.
- Duel wins, losses and fleeing.
- Stats: streaks, top prey, top predators, recent log.
- First-run setup, test buttons and effect previews.
