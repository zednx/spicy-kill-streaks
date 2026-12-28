// Draws the menu icons (SpicyKillStreaks/Media/Icons/*.tga): 24-unit line icons, white on
// transparent at 64x64, tinted in game. Needs Playwright (Chromium) and Python with Pillow:
//   node tools/make_icons.js
// Add an icon: a new key (the page's id) with its SVG paths below, then run it again.
const I={
home:'<path d="M3 11 12 3l9 8"/><path d="M5 10v10h5v-6h4v6h5V10"/>',
announcer:'<path d="M4 10v4"/><path d="M4 10l12-5v14L4 14"/><path d="M8 15l1.5 5h3l-1.5-4.2"/><path d="M19.5 9.5v5"/>',
sound:'<path d="M3 10v4h3l6 4V6l-6 4z"/><path d="M15.5 9a4 4 0 0 1 0 6"/><path d="M18.5 6.5a7.5 7.5 0 0 1 0 11"/>',
screen:'<rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/><path d="M12 6.8l1 2.1 2.2.4-1.6 1.5.4 2.2-2-1.1-2 1.1.4-2.2-1.6-1.5 2.2-.4z"/>',
friends:'<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><circle cx="17" cy="9" r="2.5"/><path d="M16.5 14a5 5 0 0 1 5 5"/>',
kudos:'<path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.2a4.3 4.3 0 0 1 7.5 2.6C19.5 15.4 12 20 12 20z"/>',
kos:'<circle cx="12" cy="12" r="7"/><path d="M12 2.5v5M12 16.5v5M2.5 12h5M16.5 12h5"/><circle cx="12" cy="12" r="1.2"/>',
war:'<path d="M3.5 3.5l10.5 10.5"/><path d="M11.2 16.8l5.6-5.6"/><path d="M14 14l4 4"/><circle cx="19.3" cy="19.3" r="1.3"/><path d="M20.5 3.5L10 14"/><path d="M12.8 16.8l-5.6-5.6"/><path d="M10 14l-4 4"/><circle cx="4.7" cy="19.3" r="1.3"/>',
board:'<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H5a3 3 0 0 0 3 4M16 6h3a3 3 0 0 1-3 4"/><path d="M12 13v4M8.5 20.5h7M10 17h4"/>',
extras:'<path d="M4 20 14.5 9.5"/><path d="M15 3.5l1.1 2.4 2.4 1.1-2.4 1.1L15 10.5l-1.1-2.4-2.4-1.1 2.4-1.1z"/><path d="M19.5 12l.6 1.4 1.4.6-1.4.6-.6 1.4-.6-1.4-1.4-.6 1.4-.6z"/>',
soundboard:'<path d="M9 18V6l11-2.5v12"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="17.5" cy="15.5" r="2.5"/>',
about:'<circle cx="12" cy="12" r="9"/><path d="M12 11v6"/><path d="M12 7.6v.2"/>',
news:'<path d="M6 3h9l4 4v14H6z"/><path d="M15 3v4h4M9 11h7M9 15h7"/>',
aid:'<path d="M12 3 2.5 20h19z"/><path d="M12 9.5v5"/><path d="M12 17.3v.2"/>',
records:'<circle cx="12" cy="15" r="5.5"/><path d="M8.5 10.5 6 3h4l2 5 2-5h4l-2.5 7.5"/><path d="M12 12.5l.9 1.8 2 .3-1.45 1.4.35 2-1.8-.95-1.8.95.35-2-1.45-1.4 2-.3z"/>',
challenges:'<path d="M5 21V4"/><path d="M5 4h11l-2.5 4L16 12H5"/><path d="M14 17l2 2 4-4"/>',
radar:'<circle cx="12" cy="12" r="9"/><path d="M12 7a5 5 0 1 0 5 5"/><path d="M12 12l5.5-5.5"/><circle cx="15.5" cy="14.5" r="1.2"/>',
hostile:'<path d="M12 3a8 8 0 0 0-8 8c0 2.6 1.2 4.4 3 5.5V20h10v-3.5c1.8-1.1 3-2.9 3-5.5a8 8 0 0 0-8-8z"/><circle cx="8.8" cy="11.5" r="1.8"/><circle cx="15.2" cy="11.5" r="1.8"/><path d="M12 14.5l-1 2h2z"/><path d="M10 20v-2M14 20v-2"/>',
peaceful:'<path d="M5 20C9 16 13 12 19 4"/><path d="M9.5 15.5c-3-.3-4.8-2.2-5-5 3 .2 4.8 2 5 5z"/><path d="M12.8 11.8c.3-3 2.2-4.8 5-5-.2 3-2 4.8-5 5z"/><path d="M14.5 9.5c-2.6-.8-3.6-2.9-3.2-5.6 2.6.8 3.6 2.9 3.2 5.6z"/>',
healers:'<path d="M9 3.5h6v5.5h5.5v6H15v5.5H9V15H3.5V9H9z"/>',
heat:'<path d="M12 21c-3.9 0-6.5-2.6-6.5-6.2 0-3.4 2.4-5.3 3.6-8.3.6 1.9 1.6 3 2.7 3.4-.1-2.7 1-5 3.2-6.9-.3 3.2 1.1 5.1 2.6 7.1 1.1 1.5 1.9 3 1.9 4.9 0 3.5-2.6 6-6.5 6z"/><path d="M12 20.5c-1.6 0-2.7-1-2.7-2.6 0-1.5 1.1-2.4 2.7-4.4 1.6 2 2.7 2.9 2.7 4.4 0 1.6-1.1 2.6-2.7 2.6z"/>',
bounty:'<path d="M14 20H4.5V3.5h12V12"/><path d="M7.5 7h6"/><circle cx="10.5" cy="11.5" r="2"/><path d="M7.5 16h3.5"/><circle cx="17.5" cy="17.5" r="4"/><path d="M17.5 15.6v3.8"/>',
search:'<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>'};
const { chromium } = require('playwright');
const path = require('path'), fs = require('fs'), os = require('os'), { execFileSync } = require('child_process');
const out = path.join(__dirname, '..', 'SpicyKillStreaks', 'Media', 'Icons');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'sks-icons-'));
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 64, height: 64 }, deviceScaleFactor: 1 });
  for (const [k, d] of Object.entries(I)) {
    await p.setContent(`<html><body style="margin:0;background:transparent"><svg width="64" height="64" viewBox="0 0 24 24" style="display:block;fill:none;stroke:#fff;stroke-width:2;stroke-linecap:round;stroke-linejoin:round">${d}</svg></body></html>`);
    await p.screenshot({ path: path.join(tmp, k + '.png'), omitBackground: true, clip: { x: 0, y: 0, width: 64, height: 64 } });
  }
  await b.close();
  // PNG -> TGA (white, keeping the alpha), which WoW reads
  execFileSync('python3', ['-c', `
import glob, os, sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
for f in glob.glob(os.path.join(src, '*.png')):
    a = Image.open(f).convert('RGBA').split()[3]
    im = Image.new('RGBA', a.size, (255, 255, 255, 0)); im.putalpha(a)
    im.save(os.path.join(dst, os.path.basename(f)[:-4] + '.tga'))
`, tmp, out], { stdio: 'inherit' });
  console.log('Icons written to', out);
})();
