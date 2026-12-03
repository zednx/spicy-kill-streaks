# UI preview

See the addon's screens outside the game: the settings pages, the setup, What's new, the war
recap and the Kudos cards. It runs the real addon (in the smoke test's fake WoW), so what you
see is what the code builds. WoW's own textures are stand-ins, animations are a still frame,
and WoW's font is used only if you have the `.ttf` (see below).

## In your browser

```powershell
node tools\preview\serve.js
```

Then open <http://localhost:5174>. Pick a screen from the bar at the top (hover it: it fades
out of the way). Edit the Lua, save, refresh. **Tall** shows a whole long page.

Needs **Node** and **Lua 5.1**:

- Node: `winget install OpenJS.NodeJS.LTS`
- Lua 5.1: download `lua-5.1.5_Win64_bin.zip` from LuaBinaries (luabinaries.sourceforge.net),
  unzip it somewhere (e.g. `C:\Tools\lua51`), and add `LUA=C:\Tools\lua51\lua5.1.exe` to `.env`.

## Screenshots

```powershell
node tools\preview\shot.js page:friends            # saved in tools\preview\shots
node tools\preview\shot.js setup:4 out.png --tall
```

Screens: `page:<id>` (home, sound, announcer, screen, friends, aid, kudos, board, kos, war,
challenges, records, stats, extras, soundboard, about, news, classic), `setup:1` to `setup:6`,
`whatsnew`, `recap`, `kudos`. Screenshots also need Playwright: `npm install playwright` in the
repo, then `npx playwright install chromium`.

## WoW's font

The game keeps its fonts packed in its data (the `.slugo` files you see are pre-built glyphs for
its text engine, not fonts). Export `fonts/frizqt__.ttf` (and `skurri.ttf`, `arialn.ttf`) with
wow.export, and put them in `tools\preview\fonts\` (git ignores that folder) or in a `Fonts`
folder in your game directory (found from `WOW_ADDONS_DIR` in `.env`). Otherwise Inter stands in.
