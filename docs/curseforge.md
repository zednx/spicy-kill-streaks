# CurseForge listing

Everything to fill in when creating the project at <https://authors.curseforge.com> (Create Project → World of Warcraft → Addon).

## Project settings

| Field | Value |
|---|---|
| Name | Spicy Kill Streaks |
| Summary (one line) | Announcer voices, combat text and sparkles for your killing blows, kill streaks and multikills. Built for WoW Forever. |
| Primary category | PvP |
| Other categories | Audio & Video, Combat, Battleground |
| License | GNU General Public License version 2 (GPLv2) |
| Source | GitHub: `https://github.com/zednx/spicy-kill-streaks` |
| Issues | `https://github.com/zednx/spicy-kill-streaks/issues` |
| Logo / avatar | `docs/logo.png` (1024×1024), or `docs/logo-400.png` if the uploader wants a smaller file |
| File to upload | `SpicyKillStreaks-vX.Y.Z.zip` from the GitHub Release |
| Game version for the file | WoW Forever |
| Release type | Release (or Beta for a soft launch) |

Screenshots: `docs/screenshots/` (1920x1080, the Classic WoW theme, plain: no captions). Made with the preview tool, e.g. `node tools/preview/shot.js settings:sound@classic out.png`, scaled to 1920x1080: Voice, Callouts, the BG summary (`match`), Sharing, the Kudos and help cards (`kudos`, cropped and centred), KOS list, At War, Challenges, and the setup's Pick a look (`setup:2`).

## Automatic uploads

Each `v*` tag uploads the addon zip to CurseForge, set to the newest **WoW Forever** game version, with the changelog section as release notes. To turn it on once the project exists:

1. On CurseForge, create an **API token** (your account settings → API tokens).
2. On GitHub, open the repo's **Settings → Secrets and variables → Actions**:
   - **Secrets** tab → New repository secret: name `CF_API_KEY`, value the token.
   - **Variables** tab → New repository variable: name `CF_PROJECT_ID`, value the project id (the number in the project's URL on authors.curseforge.com). A secret with that name works too.
3. If the upload picks the wrong game version, also add a variable `CF_GAME_VERSIONS` with the right version id(s), comma-separated. The workflow log lists them.

Without these, releases still publish on GitHub and just skip CurseForge. For the first release, uploading the zip by hand is fine too.

## Description

Paste everything below the line into the description editor (switch it to Markdown).

---

# 🌶️ Spicy Kill Streaks

**Announcer voices, combat text and sparkles for your killing blows in WoW Forever.** Land a killing blow and hear *Killing Spree!*, *Rampage!*, *Godlike!*. Chain kills for *Double Kill!* all the way up to *Holy Shit!*. Die, and get *Humiliation*.

Inspired by the classic **dG KillShot**, rebuilt for WoW Forever, which doesn't give addons the combat log the original needed.

## Classic or Modern

Pick how you want to play in the quick setup, and switch any time.

* **Simple** is just the announcer: kill streaks, multikills, voices and combat text, with everything on one page.
* **Full** is the whole thing: everything below.

## Features

### The announcer
* **Kill streaks**: a callout for every kill in a row, from *Headshot* up to *Godlike*, each with its own sound and colour. Keep going for a few secrets…
* **Multikills**: quick kills chain from *Double Kill* all the way to *Holy Shit!*
* **Special callouts**: *First Blood*, *Retribution*, *Big Game Hunter*, comebacks, and a little shame for ganking greys.
* **Voice packs**: Male, Female, Sexy, Baby, Flamboyant, Zealot, Movie Trailer, Documentary and Inquisitor. Give your multikills or your deaths a different voice, or add your own sound files.
* **Only your killing blows count**, not kills your group finishes.

### The look
* Animated callouts that punch in, in a dozen fonts, with sparkle bursts and a screen-edge flash. Pick how much, from plain red text to everything.
* Drag it anywhere and choose the size.
* **Six looks for the Modern theme**: Original, Hot sauce label, Synthwave arcade, War room HUD, Forged in Azeroth and Veil, a see-through window that keeps the game in view. The callouts on screen match the style you pick.
* **Heat meter**: a chilli gauge that fills with every kill and cools when you stop. Five quick kills and you're **ON FIRE!** Friends see your heat on your tooltip.

### With friends
* **Share your kills** with your party, guild and friends who run the addon, and see theirs.
* **Team combos**: kills by your party a few seconds apart chain into one **TEAM COMBO** on everyone's screen, with a chilli for each kill, who got them, and the MVP at the end.
* **Kudos**: react to a friend's kill or death with one click, and see their reactions to yours.
* **Request help**: killed out in the world? Your guild can come and avenge you.
* **Guild board**: this month's top kill streaks (and most deaths) in your guild.

### PvP
* **Bounties**: put a price on an enemy player's head. Guildmates see WANTED on their tooltip and the radar; the killing blow gets BOUNTY CLAIMED!, with the poster stamped and a shower of coins. Paid by mail, honour system.
* **KOS list**: players who keep killing you, nemeses, and payback when you get them back. Plus a Do not kill list for your friends.
* **At War**: guild officers declare war on another guild, and every kill on them counts.
* **Battleground summary**: your killing blows, best streak and awards (Top healer, Top damage, Most killing blows and more), ready to share with your team or guild.

### Bragging rights
* **Daily and weekly challenges**, the same for your whole guild.
* **Personal records**: your best streaks and your biggest moments.
* **Stats** and a **Sound board** that plays every sound.

### Easy to use
* A settings window with **search** and a **live preview**: hover a setting to watch it play.
* **Minimap button**: left-click for settings, right-click for a quick menu, Shift-click to snooze.
* **Mute** it in battlegrounds, dungeons or raids, or snooze it for 30 minutes.

## Commands

| Command | What it does |
| --- | --- |
| `/sks` or `/killstreaks` | Settings |
| `/sks setup` | Run the setup again |
| `/sks test kill` | Try a kill |
| `/sks unlock` | Move the text and sparkles (`/sks lock` when done) |
| `/sks snooze` | Mute the sounds for 30 minutes (`/sks snooze off` to undo) |
| `/sks who` | See who in your group and guild runs it |
| `/sks kos <name>` | Add a player to your KOS list |
| `/sks bounty <gold> [why]` | Put a bounty on the enemy you've targeted (`/sks bounties`: the page) |
| `/sks heat` | Your heat, and who's hot among your friends |
| `/sks combo` | A sample team combo on screen |
| `/sks new` | What's new in 3.0 |
| `/sks news` | What changed in each version |
| `/sks minimap` | Show or hide the minimap button |
| `/sks debug` | Open the debug log (handy for bug reports) |

## How it knows you got the kill

WoW Forever keeps the combat log from addons, so kills are read from the battleground and arena **scoreboard**, and everywhere else from the game's own **killing-blow event**. Your killer comes from the **Death Recap**.

## Privacy

Sharing with your party and guild is on by default, and the setup lets you change it. Shared kills travel as hidden addon messages; players without the addon see nothing. Pick **Just me** under Sharing in `/sks` and nothing leaves your game. Sharing with your friends list is off until you switch it on.

## Credits

Made by **Spicy Bubbletea** (Horde, WoW Forever PvP). Inspired by **dG KillShot** by Lance Inman, whose voice packs ship with this addon. Uses the **Ace3** libraries. The code is open source under the GNU GPL v2 and on GitHub (linked on this project).

**Sounds and fonts:** the announcer voices are not covered by the GPL. They belong to their owners (the Unreal Tournament announcers are © Epic Games) and are included as they were in dG KillShot; `sounds/CREDITS.txt` lists where each comes from, and rights holders can ask for removal on GitHub. The combat text fonts are from Google Fonts under the SIL Open Font License 1.1 and the Apache License 2.0, with their licences in `Media/Fonts`. Emoji are Twemoji (CC-BY 4.0).

## Support

Come say hi on the **[Discord](https://discord.gg/BUYXTCjXYy)**: new releases, help, ideas, and a feed to show off your kills.

Free, no ads, no tracking. If it's made your games more fun, you can buy me a chilli:

[![Support me on Ko-fi](https://storage.ko-fi.com/cdn/kofi6.png?v=6)](https://ko-fi.com/zednx)

## Feedback

Message **Spicy Bubbletea** in game (Horde, WoW Forever PvP) or open a GitHub issue. A `/sks debug` log helps with bugs. Happy hunting! 🌶️

***

> **Disclaimer:** This is a hobby project, 100% vibe coded with AI for my own use. I'm sharing it in case it's useful to someone else. It's provided as-is, with no guarantees. Feedback and bug reports are welcome!
