// tools/preview/shot.js: a screenshot of a screen of the addon, drawn outside the game.
//   node tools/preview/shot.js <screen> [out.png] [--tall] [--crop=x,y,w,h]
// Screens: page:<id> (home, sound, announcer, screen, friends, aid, kudos, board, kos, war,
// challenges, records, stats, extras, soundboard, about, news, classic), setup:<1-6>, whatsnew,
// recap, kudos. Needs lua5.1, Node with Playwright, and Python with Pillow.
// It runs the real addon in the smoke test's fake WoW (tests/ui_smoke.lua), so what it draws is
// what the code builds; WoW's own font and textures are stand-ins, and animations are a still.
const path = require('path'), fs = require('fs'), { execFileSync } = require('child_process');
const args = process.argv.slice(2);
const screen = args.find(a => !a.startsWith('--')) || 'page:home';
const out = args.filter(a => !a.startsWith('--'))[1] || path.join(__dirname, 'shots', screen.replace(/[^\w-]/g, '_') + '.png');
const tall = args.includes('--tall');
const crop = args.find(a => a.startsWith('--crop='));
const repo = path.resolve(__dirname, '..', '..');
fs.mkdirSync(path.dirname(path.resolve(out)), { recursive: true });
fs.mkdirSync(path.join(__dirname, '.cache'), { recursive: true });
const scene = path.join(__dirname, '.cache', 'scene.json');
execFileSync('lua5.1', [path.join(__dirname, 'scene.lua'), screen, scene].concat(tall ? ['tall'] : []), { cwd: repo, stdio: ['ignore', 'ignore', 'inherit'] });
execFileSync('node', [path.join(__dirname, 'render.js'), scene, out].concat(crop ? [crop] : []), { stdio: 'inherit' });
