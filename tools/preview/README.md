# UI preview

See the addon's screens outside the game: the settings pages, the setup, What's new, the war
recap and the Kudos cards. It runs the real addon (in the smoke test's fake WoW), so what you
see is what the code builds. WoW's own textures are stand-ins, and animations are a still frame.

## In your browser

```powershell
node tools\preview\serve.js
```

Then open <http://localhost:5174>. Pick a screen from the bar at the top, and **click buttons in
the window to use them**: the menu, Next and Back in the setup, switches, choices. Each click goes
into the address and the addon runs again with it, so what happens is what the code does; your
browser's Back button undoes a click. Edit the Lua, save, refresh. **Tall** shows a whole long page.
Restart the server only when the preview's own `.js` files change.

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
`whatsnew` (the radar screen; `whatsnew:v3` for 3.0's page, `whatsnew:emotes`), `recap`, `kudos`, `combo` (a team combo; `combo:end` for its summary, `combo:8` for the top). Add `+new` to see the NEW tags as a player updating from before 3.0 does (`page:home+new@arcade`), `@classic` for the Classic WoW theme, or `@original`, `@sauce`, `@arcade`, `@hud`, `@forged` or `@veil` for a Modern style (`page:home@arcade`), and `~<style>` before it to switch styles after opening, as a click on a Home tile does (`page:sound~arcade@sauce`). Screenshots also need Playwright: `npm install playwright` in the
repo, then `npx playwright install chromium`.

## WoW's font

The game keeps its fonts packed in its data (the `.slugo` files you see are pre-built glyphs for
its text engine, not fonts). Export `fonts/frizqt__.ttf` (and `skurri.ttf`, `arialn.ttf`) with
wow.export, and put them in `tools\preview\fonts\` (git ignores that folder) or in a `Fonts`
folder in your game directory (found from `WOW_ADDONS_DIR` in `.env`). If Friz Quadrata is
installed on your PC, the browser uses that first. Keep the file local: Friz
Quadrata is a commercial font, so it must not be committed.

Without it, **Marcellus** stands in (`fonts-free/`, SIL Open Font License, free to share): the
closest free look-alike, with nearly the same width, so text wraps about the same. Its numbers sit
on the line where Friz's dip ("60" against "6o").
