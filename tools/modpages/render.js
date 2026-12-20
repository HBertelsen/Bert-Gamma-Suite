// Renders the mod page images (banners, UI mockups, screenshot placeholders) from HTML
// with Playwright. Lightweight Loot Popups takes its text from the addon's own output
// (luajit tools/modpages/llp_sample.lua > tools/modpages/llp_sample.json).
// Usage: node tools/modpages/render.js [only-mod]
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'modpages');
const FONT_DIR = path.join(__dirname, '.fonts');

const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/--/g, '–');

function fontFaces() {
	const idx = fs.readFileSync(path.join(FONT_DIR, 'index.txt'), 'utf8').trim().split('\n');
	return idx.map((l) => {
		const [fam, style, weight, file] = l.split('|');
		const b64 = fs.readFileSync(path.join(FONT_DIR, file)).toString('base64');
		return `@font-face{font-family:'${fam}';font-style:${style};font-weight:${weight};font-display:block;src:url(data:font/woff2;base64,${b64}) format('woff2')}`;
	}).join('\n');
}

const BASE_CSS = `
*{box-sizing:border-box;margin:0;padding:0}
body{background:transparent;-webkit-font-smoothing:antialiased}
.narrow{font-family:'PT Sans Narrow',Arial Narrow,sans-serif}
.serif{font-family:'PT Serif',Georgia,serif}
.mocknote{position:absolute;right:14px;bottom:10px;font:400 13px 'PT Sans Narrow',sans-serif;color:rgba(255,255,255,.45)}
/* Anomaly-style window */
.win{position:relative;background:linear-gradient(180deg,#34332e,#24231f);border:1px solid #5d5a50;box-shadow:inset 0 0 0 3px #1c1b18,inset 0 0 0 4px #4a473e;color:#d2d0c8;font-family:'PT Sans Narrow',sans-serif}
.win h1{font:700 26px 'PT Sans Narrow',sans-serif;color:#e6c88c;letter-spacing:.5px}
.well{background:rgba(0,0,0,.42);border:1px solid #3d3b34}
.btn{display:inline-block;background:linear-gradient(180deg,#4a4840,#33322c);border:1px solid #67645a;color:#d8d6cc;font:400 16px 'PT Sans Narrow',sans-serif;padding:3px 14px;text-align:center}
.btn.on{color:#f0d28e}
`;

const W = 1280;

// ---------------------------------------------------------------------------
// banners: one object from the addon's world, carrying real generated text
// ---------------------------------------------------------------------------

function bannerShell(o) {
	return `<div id="shot" style="position:relative;width:${W}px;height:440px;overflow:hidden;background:${o.bg}">
${o.back || ''}
<div style="position:absolute;left:64px;top:${o.titleTop || 118}px;width:${o.titleW || 520}px;color:${o.ink}">
	<div class="narrow" style="font-weight:700;font-size:${o.titleSize || 92}px;line-height:.95;letter-spacing:-1px">${o.title}</div>
	<div class="serif" style="font-style:italic;font-size:23px;line-height:1.38;margin-top:20px;opacity:.92">${o.sub}</div>
	<div class="narrow" style="font-size:17px;margin-top:26px;opacity:.62">An addon for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A. by Bert</div>
</div>
${o.object}
</div>`;
}

// ---------------------------------------------------------------------------
// screenshot placeholders: save your screenshot over the file
// ---------------------------------------------------------------------------

function placeholder(file, what) {
	return `<div id="shot" style="width:${W}px;height:540px;background:#4f5551;display:flex;align-items:center;justify-content:center">
		<div style="width:1140px;height:440px;border:3px dashed #a9aea7;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:40px">
			<div class="narrow" style="font-weight:700;font-size:40px;color:#e9ebe4">Screenshot wanted</div>
			<div class="serif" style="font-size:22px;color:#e9ebe4;margin-top:14px;max-width:820px;line-height:1.45">${what}</div>
			<div class="narrow" style="font-size:18px;color:#c8ccc4;margin-top:22px">Save your screenshot over ${file}</div>
		</div></div>`;
}


// ---------------------------------------------------------------------------
// Lightweight Loot Popups: the popup and the PDA message, from the addon's real
// output (tools/modpages/llp_sample.lua > llp_sample.json). Font, item icons and
// the scene are stand-ins.
// ---------------------------------------------------------------------------

const LLP = JSON.parse(fs.readFileSync(path.join(__dirname, 'llp_sample.json'), 'utf8'));
const LLP_BEIGE = 'rgb(240,217,182)'; // the popup's default colour (Anomaly's location popup)

// Simple stand-in item icons (the game's own icons are not used on the page).
function llpIcon(sec, h) {
	const w = Math.round(h * 1.35);
	const box = (inner) => `<svg width="${w}" height="${h}" viewBox="0 0 54 40" style="display:block">${inner}</svg>`;
	if (!sec) return '';
	if (sec.startsWith('prt_i_')) return box('<rect x="12" y="8" width="30" height="24" rx="2" fill="#2f5d3a" stroke="#9fc79f" stroke-width="1.5"/><circle cx="20" cy="15" r="2.4" fill="#d9c27a"/><circle cx="34" cy="15" r="2.4" fill="#d9c27a"/><circle cx="27" cy="25" r="2.4" fill="#d9c27a"/><path d="M6 14h6M6 26h6M42 14h6M42 26h6" stroke="#c9c9c0" stroke-width="2"/>');
	if (sec === 'bandage') return box('<rect x="10" y="10" width="34" height="20" rx="9" fill="#e9e2d0"/><path d="M18 10v20M26 10v20M34 10v20" stroke="#c9bfa5" stroke-width="2"/>');
	if (sec.startsWith('medkit')) return box('<rect x="11" y="8" width="32" height="24" rx="3" fill="#e8e8e2"/><path d="M27 12v16M19 20h16" stroke="#b8322c" stroke-width="5"/>');
	if (sec.startsWith('ammo_')) return box('<g fill="#c99a45" stroke="#7d5a22" stroke-width="1"><path d="M12 30V16q3-7 6 0v14z"/><path d="M24 30V16q3-7 6 0v14z"/><path d="M36 30V16q3-7 6 0v14z"/></g>');
	if (sec.startsWith('af_')) return box('<path d="M27 5l11 9-4 16H20l-4-16z" fill="#5b8f9c" stroke="#bfe3ea" stroke-width="1.5"/><path d="M16 16l22 0M20 30l7-25 7 25" stroke="#bfe3ea" stroke-width="1" fill="none"/>');
	if (sec === 'vodka') return box('<path d="M23 4h8v8q5 3 5 9v15H18V21q0-6 5-9z" fill="#cfe0e6" stroke="#7d9aa3" stroke-width="1.5"/><rect x="19" y="21" width="16" height="9" fill="#b8322c"/>');
	if (sec === 'walkie') return box('<rect x="17" y="10" width="20" height="26" rx="3" fill="#3a3d3a" stroke="#8a8f88" stroke-width="1.5"/><rect x="20" y="2" width="4" height="10" fill="#3a3d3a"/><rect x="21" y="14" width="12" height="7" fill="#6f8a5e"/><circle cx="27" cy="28" r="4" fill="#20221f"/>');
	return box('<rect x="12" y="8" width="30" height="24" rx="3" fill="#6c6a62"/>');
}

// The popup's lines as the addon draws them: text centred on its own width, the icon
// hanging to the left, part lines a little fainter, a 1 px dark shadow.
function llpPopupLines(lines, size) {
	const lh = Math.round(size * 1.18);
	return lines.map((l) => `<div style="position:relative;height:${lh}px;display:flex;justify-content:center;align-items:center">
		<div style="position:relative;opacity:${l.part ? 0.75 : 1}">
			<div style="position:absolute;right:100%;top:50%;transform:translateY(-50%);margin-right:5px">${llpIcon(l.sec, Math.round(lh * 0.92))}</div>
			<div class="narrow" style="font-weight:700;font-size:${size}px;line-height:${lh}px;color:${l.rgb ? `rgb(${l.rgb})` : LLP_BEIGE};text-shadow:1px 1px 0 rgba(0,0,0,.8);white-space:nowrap">${esc(l.text)}</div>
		</div></div>`).join('');
}

// A stand-in scene: dusk over the Zone. tree / towers: x of the silhouettes (0..1),
// kept clear of the text in each picture.
function llpScene(w, h, inner, o = {}) {
	const tx = o.tree ?? 0.16, bx = o.towers ?? 0.7;
	return `<div style="position:relative;width:${w}px;height:${h}px;overflow:hidden;background:linear-gradient(180deg,#59605a 0%,#7c7a68 38%,#4a4a3c 56%,#2e2f27 100%)">
		<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" style="position:absolute;inset:0">
			<path d="M0 ${h * 0.56} L${w * 0.12} ${h * 0.52} L${w * 0.2} ${h * 0.55} L${w * 0.33} ${h * 0.5} L${w * 0.47} ${h * 0.54} L${w * 0.62} ${h * 0.49} L${w * 0.78} ${h * 0.55} L${w} ${h * 0.51} V${h} H0Z" fill="#33342b"/>
			<rect x="${w * bx}" y="${h * 0.3}" width="${w * 0.035}" height="${h * 0.22}" fill="#2a2b24"/>
			<rect x="${w * (bx + 0.04)}" y="${h * 0.38}" width="${w * 0.05}" height="${h * 0.14}" fill="#2a2b24"/>
			<path d="M${w * tx} ${h * 0.53} l${w * 0.02} ${-h * 0.2} l${w * 0.02} ${h * 0.2}z" fill="#2a2b24"/>
		</svg>${inner}</div>`;
}

// One PDA message in the game's layout (maingame_pda_msg.xml): picture, time, caption,
// and the text under them. The picture is a stand-in for the game's news icon.
function llpPdaMessage(time, caption, text, icon) {
	const pic = icon === 'item'
		? `<svg width="83" height="47" viewBox="0 0 83 47" style="display:block;background:#1d1e1a;border:1px solid #57564c"><path d="M26 18l15-7 15 7v16l-15 7-15-7z" fill="#6b5a3c" stroke="#d6b77a" stroke-width="1.5"/><path d="M26 18l15 7 15-7M41 25v16" stroke="#d6b77a" stroke-width="1.5" fill="none"/><path d="M60 8v12m-5-5 5 5 5-5" stroke="#9fd08a" stroke-width="2.4" fill="none"/></svg>`
		: `<svg width="83" height="47" viewBox="0 0 83 47" style="display:block;background:#1d1e1a;border:1px solid #57564c"><circle cx="41" cy="18" r="9" fill="#6f7469"/><path d="M24 44q2-16 17-16t17 16z" fill="#6f7469"/></svg>`;
	// %c[255,r,g,b]...%c[default] becomes a coloured span; the text pieces are escaped, the spans are not
	const tinted = String(text).split(/(%c\[255,\d+,\d+,\d+\][\s\S]*?%c\[default\])/).map((p) => {
		const m = p.match(/^%c\[255,(\d+),(\d+),(\d+)\]([\s\S]*)%c\[default\]$/);
		return m ? `<span style="color:rgb(${m[1]},${m[2]},${m[3]})">${esc(m[4])}</span>` : esc(p);
	}).join('');
	const lines = tinted.split('\\n').join('<br>');
	return `<div style="display:flex;gap:10px;align-items:flex-start;margin:0 0 14px">
		${pic}
		<div style="width:520px">
			<div class="narrow" style="font-size:18px;line-height:20px"><span style="color:#a8a89c;margin-right:12px">${esc(time)}</span><span style="color:#e3b25f">${esc(caption)}</span></div>
			<div class="narrow" style="font-size:18px;line-height:21px;color:#dcdacf;margin-top:3px">${lines}</div>
		</div></div>`;
}

function llpBanner() {
	const lines = LLP.popup.slice(2, 8);
	return bannerShell({
		bg: '#26241f',
		ink: '#efe9dd',
		title: 'Lightweight Loot Popups',
		titleSize: 76,
		titleW: 540,
		titleTop: 96,
		sub: 'See what you looted: a short popup with icons, or one message in the PDA chat.',
		object: `<div style="position:absolute;left:640px;top:56px;width:580px;box-shadow:-16px 20px 0 rgba(0,0,0,.28)">${llpScene(580, 328,
			`<div style="position:absolute;left:0;right:0;bottom:44px;padding-left:40px">${llpPopupLines(lines, 23)}</div>`, { tree: 0.08, towers: 0.86 })}</div>`,
	});
}

function llpPopupMock() {
	return `<div id="shot" style="position:relative;width:${W}px">${llpScene(W, 600,
		`<div style="position:absolute;left:0;right:0;bottom:150px">${llpPopupLines(LLP.popup, 25)}</div>
		<div class="narrow" style="position:absolute;left:24px;top:20px;font-size:17px;color:rgba(255,255,255,.7)">Popup mode: centred at 75 % of the screen height, new lines grow upwards</div>`)}
		<div class="mocknote">Mockup from the addon's real output. Font, item icons, prices and the scene are stand-ins.</div></div>`;
}

function llpPdaMock() {
	const m = LLP.pda;
	return `<div id="shot" style="position:relative;width:${W}px">${llpScene(W, 330,
		`<div style="position:absolute;left:40px;top:70px">
			${llpPdaMessage('14:31', 'Item received:', 'Medkit x2', 'item')}
			${llpPdaMessage('14:32', m.caption, m.text, 'item')}
		</div>
		<div class="narrow" style="position:absolute;left:24px;top:20px;font-size:17px;color:rgba(255,255,255,.7)">PDA chat mode: a quest reward from the game (top) and a looted body from the addon (bottom)</div>`, { tree: 0.62, towers: 0.82 })}
		<div class="mocknote">The bottom message is the addon's real output. Font, pictures, prices and the scene are stand-ins.</div></div>`;
}

const JOBS = {
	loot_popups: [
		['banner.png', llpBanner], ['mock_popup.png', llpPopupMock], ['mock_pda.png', llpPdaMock],
		['shot_popup.png', () => placeholder('img/shot_popup.png', 'The popup after looting a body, with a disassembly group and a few items.')],
		['shot_pda.png', () => placeholder('img/shot_pda.png', 'The PDA chat mode: the loot message in the feed after closing the loot window.')],
	],
};

(async () => {
	const only = process.argv[2];
	const faces = fontFaces();
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: W, height: 900 }, deviceScaleFactor: 1.5 });
	for (const [mod, jobs] of Object.entries(JOBS)) {
		if (only && only !== mod) continue;
		const dir = path.join(OUT, mod, 'img');
		fs.mkdirSync(dir, { recursive: true });
		for (const [file, fn] of jobs) {
			const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><style>${faces}${BASE_CSS}</style></head><body>${fn()}</body></html>`;
			await page.setContent(html, { waitUntil: 'load' });
			await page.evaluate(() => document.fonts.ready);
			const el = await page.$('#shot');
			await el.screenshot({ path: path.join(dir, file) });
			console.log(mod + '/img/' + file);
		}
	}
	await browser.close();
})();
