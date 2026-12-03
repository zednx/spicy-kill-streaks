# Spicy Kill Streaks: working notes for Claude

A WoW Forever addon (interface 16001): announcer sounds, combat text and effects for killing blows, kill streaks and multikills. A GPL v2 rewrite of dG KillShot.

## Layout

| Path | What |
|---|---|
| `SpicyKillStreaks/` | The addon. Only this folder ships. `SpicyKillStreaks.lua` is the addon's logic; `UI.lua` is the settings window, setup and minimap button (our own flat controls; Classic or Modern mode via `ui.setMode`, `CLASSIC_OFF`, a menu per mode and the `classic` page; the setup's steps per mode in `FLOWS`; the menu's grouped pages in `NAV_GROUPS` / `NAV_GROUPS_CLASSIC`; the effects, sharing and callouts choices in `BUNDLES`, shown with `segmented`, their switches under `card:more`), talking to the logic through `ns.core` (built at the bottom of `SpicyKillStreaks.lua`); `Kudos.lua` is the Kudos popup (reactions to friends' kills and deaths, the `R` addon message), hooked in through `SPECIAL.ownEvent` / `SPECIAL.allyEvent` and `ns.kudos.receive`; `Aid.lua` is Request help (the `A`, `W` and `X` addon messages, AVENGED), using the Kudos card stack (`ns.kudos.cards`); `Friends.lua` is sharing with friends (addon whispers to the friends list and Battle.net friends on our realm and faction, the `F?`/`F!` status question, per-friend prefs and the mute list); `Kos.lua` is the KOS list (rivals tallied by GUID, nemeses, payback via `kos.onKill` from `registerKill`, sightings, typed names confirmed on sight, the Do not kill list, the tooltip line, and optional guild sharing of both lists via the `G` addon message); `War.lua` is At War (guild wars declared by officers, rank index 0-1, checked in the roster; the `Z` addon message; Scoville reputation per character in `db.global.warRep` (by GUID); wars per guild in `db.global.wars`; sighting alerts and the tooltip line, hooked from `registerKill` / `registerDeath`); `Preview.lua` is the settings window's animated live preview (`ns.preview`: callouts, sparkles, edge flash, Kudos and help cards drawn with `kudos.drawCard`, its `DEMOS`; UI.lua's `DEMO_FOR` says which setting plays which on hover); `Records.lua` is personal records (`ns.records`, per character GUID in `db.global.records`); `Challenges.lua` is daily and weekly challenges (`ns.challenges`: the `POOL`, picked by the UTC date, progress per GUID in `db.global.challenges`, the `C` addon message); both are fed by `SPECIAL.feat(name, data)` from `SpicyKillStreaks.lua`, `Kudos.lua`, `Aid.lua` and `War.lua`. Per-character data goes by GUID in `db.global` (`mine`, `records`, `challenges`, `warRep`), not `db.char`: AceDB keys `db.char` by first name and realm, which characters sharing a first name also share; `PatchNotes.lua` is the in-game patch notes (`ns.patchNotes`, the `news` page, pinned to the bottom of the menu; also `/sks news`); `libs/` is Ace3 (unchanged). |
| `tests/ui_smoke.lua` | Headless smoke test: fake WoW API, the real addon and Ace3, drives every settings page, the setup and the minimap button. `lua5.1 tests/ui_smoke.lua SpicyKillStreaks` (CI runs it). |
| `SpicyKillStreaks/sounds/` | Voice packs (`male` = the folder itself, `female/`, `sexy/`, `baby/`, `flamboyant/`, `zealot/`, `trailer/`; extra clips a pack rotates through are listed in `SPECIAL.ROTATION`), the default Humiliation (`humiliation/`), `custom/` for players' own files (ships with only a README), and `quiet/`: 75% copies of all of them for friends' kills and deaths. **After adding or changing a sound, run `tools/make_quiet.sh`** (CI checks every sound has its quiet copy). |
| `scripts/` | `check-release.sh`, `curseforge-upload.sh` (CI); `sync-local.ps1` (copies the addon into the WoW AddOns folder set in `.env`, see `.env.example`) and `release.ps1 major\|minor\|patch [-DryRun]` (pulls, checks the version and notes, tags and pushes): the user's Windows PowerShell 5.1 shortcuts, so no `&&` or PowerShell 7-only syntax in them. |
| `tools/preview/` | Screenshots of the UI outside the game: `node tools/preview/shot.js <screen> [out.png] [--tall] [--crop=x,y,w,h]` (screens: `page:<id>`, `setup:<n>`, `whatsnew`, `recap`, `kudos`). `scene.lua` runs the real addon in the smoke test's fake WoW (which records anchors, sizes, colours, textures and text; in preview mode it also works out sizes from anchors and estimates text widths) and writes a JSON scene; `render.js` lays it out like WoW (anchors, scale, strata, levels, layers, clipping) in Chromium with our fonts and icons and screenshots it. WoW's own font and textures are stand-ins (Inter, drawn shapes). **Use it to check a UI change before saying it's done, and to send the user screenshots.** Needs lua5.1, Playwright and Pillow. |
| `tools/make_icons.js` | Draws the menu icons, `SpicyKillStreaks/Media/Icons/*.tga` (64x64 white line icons, tinted in game; one per page id). `node tools/make_icons.js` (Playwright + Pillow). |
| `tools/make_art.py` | Draws `docs/logo.png` and `docs/logo-400.png` (Pillow). Same tile and chilli as Spicy Side Quests. |
| `docs/curseforge.md` | CurseForge project settings, upload setup and the listing description. |

The game's `Interface/AddOns/SpicyKillStreaks` is installed and updated by WowUp from the releases (it used to be a junction to this folder, but WowUp can't update over a junction). To try an edit in game before releasing, the user runs `.\scripts\sync-local.ps1` (or copies `SpicyKillStreaks/` over the installed folder) and `/reload`s; new files need a game restart.

## WoW Forever facts (verified in game)

- **WoW Forever runs on the modern retail client.** Retail APIs, `SOUNDKIT` sound kits (`PlaySound(id)`), file IDs and textures are all there: use them freely, and don't hedge about whether a modern sound or API exists. Blizzard's retail UI source (`Gethe/wow-ui-source`, e.g. `Blizzard_SharedXML/Mainline/SoundKitConstants.lua`) is the reference.
- `COMBAT_LOG_EVENT_UNFILTERED` is blocked for addons.
- `PARTY_KILL(attackerGUID, targetGUID)` works outside instances with readable GUIDs and names the exact killing blow. It may be secret in some content: check `issecretvalue` before comparing.
- Enemy health is a secret value in combat, so "finish him" mostly can't work.
- Addon whispers (`SendAddonMessage(..., "WHISPER", name)`) work outside instances (the guild's `V!` answers arrive by whisper). Battlegrounds/arenas lock all addon messages (result 11).
- Characters have a family name: `UnitName("player")` can differ from the addon-message sender. Sync messages carry the sender's GUID for that reason.
- `.toc` files must be UTF-8 **without** a BOM.

## Rules that matter

- **200 locals:** `SpicyKillStreaks.lua` is at Lua 5.1's limit of 200 locals in the main chunk. Put new helpers in the `SPECIAL` table (or a `do` block) instead of new top-level locals.

- **Secret values:** never compare or do arithmetic on a value that may be secret; check `isSecret` first.
- **Untrusted input:** everything from `CHAT_MSG_ADDON` goes through `safeText` / range checks before it is shown.
- **Sharing:** `shareparty` / `shareguild` are on by default (since 0.2.0; the setup's "Better with friends" screen says so, and 0.1.x users see that screen once). `sharefriends` (whispers to friends) is **off** by default. Nothing is sent while they are off; don't add sends that bypass them. Whispered messages are only accepted from friends (`ns.friends.acceptsFeed`).
- **No personal details** (character names, account names) in code, comments or commits. One exception the user chose: the author credit **Spicy Bubbletea** (their public in-game name) in the About section and docs.
- The GitHub owner is **zednx** (repo: `zednx/spicy-kill-streaks`).
- Pin GitHub Actions to commit SHAs.
- **Build what the approved design shows.** When the user approved a mockup, list every element it has before coding (fonts such as Bangers for headings, icons, sample lines, badges, status dots, spacing) and build all of them, not a simpler version. Before saying it's done, compare the built page with the mockup element by element and name anything that differs. (The first in-game voice cards and search box shipped without the mockup's logo font, samples, icons and magnifier.)

## Versioning and releases

Bump `## Version` in the `.toc` **and** `VERSION` in `SpicyKillStreaks.lua` (CI checks they match the tag), add a `## vX.Y.Z` section to `CHANGELOG.md` and the same version (short `{ area, line }` entries, newest first) to `SpicyKillStreaks/PatchNotes.lua` (the in-game Patch notes page; CI and the smoke test check it; its `new` entries are also what the short "Updated to X. New:" chat note lists after an update, so put new features there and fixes under `fixed`), commit, then the user releases with `.\scripts\release.ps1 major|minor|patch` (it checks all of this, then tags and pushes; or by hand: `git tag vX.Y.Z; git push origin vX.Y.Z`). Claude sessions can't push tags.

- **patch**: fixes and small tweaks; **minor**: new features; **major**: breaking changes (saved data or sync message format).
