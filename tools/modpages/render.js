// Renders the mod page images (banners, UI mockups, screenshot placeholders) from HTML
// with Playwright. The mockups take their text from the addons' own output
// (luajit tools/modpages/llp_sample.lua > tools/modpages/llp_sample.json and
// luajit tools/modpages/bip_sample.lua > tools/modpages/bip_sample.json).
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

// ---------------------------------------------------------------------------
// Invictus Practice: the clock on the HUD, the page in the PDA and the rows in the inventory's
// player panel, at the places and with the text the addon gave them
// (luajit tools/modpages/bip_sample.lua > bip_sample.json).
// Coordinates are the game's 1024x768 UI units, drawn at scale k.
// ---------------------------------------------------------------------------

const BIP = JSON.parse(fs.readFileSync(path.join(__dirname, 'bip_sample.json'), 'utf8'));
const BIP_GREY = '#a7a596';
const BIP_FIRE = '#e8833a';

function bipPanel(k) {
	const P = BIP.panel;
	const at = (b, extra = '') => `position:absolute;left:${b.x * k}px;top:${b.y * k}px;width:${b.w * k}px;height:${b.h * k}px;${extra}`;
	const txt = (b, s, size, color, align = 'left', weight = 400) =>
		`<div class="narrow" style="${at(b)}font-size:${size * k}px;line-height:${b.h * k}px;color:${color};text-align:${align};font-weight:${weight};white-space:nowrap;text-shadow:0 1px 0 rgba(0,0,0,.7)">${esc(s)}</div>`;
	// both columns in the game's ui_3 grey, as the addon's XML draws them
	const rows = BIP.rows.map((r) => txt(r.lbox, r.label, 11.5, BIP_GREY) + txt(r.vbox, r.value, 11.5, BIP_GREY, 'right')).join('');
	const cells = [];
	for (let y = 119; y + 38 <= 330; y += 41) for (let x = 14; x + 38 <= 360; x += 41)
		cells.push(`<div style="position:absolute;left:${x * k}px;top:${y * k}px;width:${38 * k}px;height:${38 * k}px;background:rgba(0,0,0,.28);border:1px solid #3a3933"></div>`);
	return `<div style="position:absolute;inset:0;background:linear-gradient(180deg,#2c2b26 0,#24231f ${110 * k}px,#1d1c19 100%);border-left:2px solid #4b483f"></div>
		<div style="position:absolute;left:${8 * k}px;right:${8 * k}px;top:${108 * k}px;height:2px;background:#4b483f"></div>
		${cells.join('')}
		${txt(P.player_name, 'Mitya Korol', 13, '#f1eee4', 'left', 700)}
		${txt(P.player_community, 'Loner', 11.5, BIP_GREY)}
		<svg style="${at({ x: 182, y: 24, w: 37, h: 47 })}" viewBox="0 0 37 47"><path d="M5 9l13.5 8 13.5-8v7l-13.5 8-13.5-8zM5 21l13.5 8 13.5-8v7l-13.5 8-13.5-8z" fill="#8f8a74"/></svg>
		<svg style="${at({ x: 269, y: 15, w: 99, h: 86 })}" viewBox="0 0 99 86"><rect x="1" y="1" width="97" height="84" fill="#1b1b18" stroke="#4b483f"/><circle cx="49" cy="34" r="16" fill="#55574f"/><path d="M18 86q4-30 31-30t31 30z" fill="#55574f"/></svg>
		${txt(P.player_money, '152400', 17, '#e6dcc2', 'right', 700)}
		${rows}`;
}

// The page in the PDA: the addon's title, lines, cells and texts at their places, in PDA units
// (1024 x 768 over a 16:9 screen, so a unit is wider than it is high). The PDA's own caption, tabs
// and clock around it are drawn after a screenshot of G.A.M.M.A.'s PDA.
const PDA = { x: 22, y: 38, w: 776, h: 472, bg: '#1f2223', gap: '#161a1b', line: '#4a4d4e' };
function bipPda(kx) {
	const P = BIP.page, ky = kx * 0.75;
	const at = (b, o = { x: 0, y: 0 }) => `left:${(b.x + o.x - PDA.x) * kx}px;top:${(b.y + o.y - PDA.y) * ky}px;width:${b.w * kx}px;height:${b.h * ky}px`;
	const txt = (b, s, size, color, o, align = 'center') =>
		`<div style="position:absolute;${at(b, o)};font:400 ${size * kx}px/${b.h * ky}px 'Chakra Petch',sans-serif;color:${color};text-align:${align};white-space:nowrap">${esc(s)}</div>`;
	const line = (l) => `<div style="position:absolute;${at(l)};${l.h > 1 ? 'width' : 'height'}:1px;background:${PDA.line}"></div>`;
	const tabs = ['Statistics', 'Relations', 'Contacts', 'Guide', 'Radio', 'Messages', 'Practice'].map((s, i, a) => {
		const b = { x: 208 + i * 69, y: 57, w: 64, h: 27 }, on = i === a.length - 1;
		return `<div style="position:absolute;${at(b)};transform:skewX(-28deg);border:1px solid ${on ? '#b9bbc4' : '#5d5f69'};background:${on ? 'rgba(255,255,255,.1)' : 'none'}"></div>` + txt(b, s, 10.4, on ? '#fff' : '#c8c8c8');
	}).join('');
	return `<div style="position:relative;width:${PDA.w * kx}px;height:${PDA.h * ky}px;background:${PDA.gap};overflow:hidden">
		${P.frames.map((f) => `<div style="position:absolute;${at(f)};background:${PDA.bg};border:1px solid #3f4242;border-radius:3px"></div>`).join('')}
		${txt({ x: 39, y: 57, w: 100, h: 27 }, 'Practice', 10.4, '#aaa', undefined, 'left')}${tabs}${txt({ x: 740, y: 57, w: 36, h: 27 }, '08:26', 11.8, '#dcdcdc', undefined, 'right')}
		${txt(P.tbox, P.title, 11.8, '#aaa')}${P.lines.map(line).join('')}
		${P.cells.map((c) => txt(c.lbox, c.label, 11.8, '#dcdcdc', c.box) + txt(c.vbox, c.value, 20.5, '#fff', c.box)).join('')}
		${txt(P.log.tbox, P.log.title, 11.8, '#dcdcdc')}${P.log.rows.flat().map((t, i) => txt(t.box, t.text, 10.8, i % 3 ? '#aaa' : '#fff', P.log.box)).join('')}</div>`;
}

function bipBanner() {
	const w = 430, row = 46, cells = BIP.page.cells;
	const line = (c, i) => `<div style="display:flex;justify-content:space-between;align-items:center;height:${row}px;padding:0 22px;${i ? `border-top:1px solid ${PDA.line};` : ''}font:400 20px 'Chakra Petch',sans-serif;color:#c8c8c8"><span>${esc(c.label)}</span><span style="font-size:24px;color:#fff">${esc(c.value)}</span></div>`;
	return bannerShell({
		bg: '#211f1b',
		ink: '#efe9dd',
		title: 'Invictus Practice',
		titleSize: 84,
		titleW: 560,
		titleTop: 110,
		sub: 'Practise Invictus on a normal save, with a run timer and your deaths and quickloads counted.',
		object: `<div style="position:absolute;left:720px;top:${(440 - row * cells.length) / 2}px;width:${w}px;background:${PDA.bg};border:1px solid #4b483f;border-left:4px solid ${BIP_FIRE};box-shadow:-16px 20px 0 rgba(0,0,0,.28);overflow:hidden">${cells.map(line).join('')}</div>`,
	});
}

// The clock in the top right corner of the HUD, and the page in the PDA.
function bipTimerMock() {
	const kx = 1.08, pw = PDA.w * kx, h = PDA.h * kx * 0.75, w = W - 64 - 24 - pw, k = 1.7, C = BIP.clock.box;
	const clock = `<div style="position:absolute;right:${(1024 - C.x - C.w) * k}px;top:${C.y * k}px;font:400 ${14 * k}px/${C.h * k}px 'Chakra Petch',sans-serif;color:rgba(205,205,200,.9)">${esc(BIP.clock.text)}</div>`;
	const head = (s) => `<div class="narrow" style="font-weight:700;font-size:21px;color:#e6c88c;margin-bottom:12px">${s}</div>`;
	return `<div id="shot" style="position:relative;width:${W}px;height:${2 * Math.round((h + 110) / 2)}px;background:#151512">
		<div style="position:absolute;left:32px;top:28px">${head('On the HUD')}${llpScene(w, h, clock, { tree: 0.12, towers: 0.42 })}</div>
		<div style="position:absolute;left:${32 + w + 24}px;top:28px">${head('In the PDA, under Practice')}${bipPda(kx)}</div>
		<div class="mocknote">Mockup from the addon's real output. Font, scene and the PDA around the page are stand-ins.</div></div>`;
}

function bipInventoryMock() {
	const k = 2.3, P = BIP.panel.player_dialog;
	const w = P.w * k, h = 560;
	return `<div id="shot" style="position:relative;width:${W}px;height:${h}px;overflow:hidden;background:#151512">
		<div style="position:absolute;left:0;top:0;width:${W - w}px;height:${h}px;background:radial-gradient(ellipse at 60% 40%,#2d2c27,#151512 70%)"></div>
		<div class="narrow" style="position:absolute;left:28px;top:24px;width:${W - w - 70}px;font-size:21px;line-height:1.4;color:rgba(255,255,255,.78)">The player panel of G.A.M.M.A.'s inventory. The two lines under your faction are the addon's: deaths and quickloads in this playthrough.</div>
		<div style="position:absolute;left:${W - w}px;top:0;width:${w}px;height:${h}px;overflow:hidden">${bipPanel(k)}</div>
		<div class="narrow" style="position:absolute;left:28px;bottom:22px;width:${W - w - 70}px;font-size:15px;line-height:1.4;color:rgba(255,255,255,.45)">Mockup: the lines' text and places are the addon's real output in G.A.M.M.A.'s layout (G.A.M.M.A. shows the rank as the icon only). Font, portrait, name and the grid are stand-ins.</div></div>`;
}

// ---------------------------------------------------------------------------
// Minimal Chat: the lower left corner of the screen, with the texts, colours and places the addon
// gave them (luajit tools/modpages/bmc_sample.lua > bmc_sample.json). Font and scene are
// stand-ins.
// ---------------------------------------------------------------------------

const BMC = JSON.parse(fs.readFileSync(path.join(__dirname, 'bmc_sample.json'), 'utf8'));

// k: pixels per pixel of a 1920x1080 screen; w x h of the corner in page pixels
function bmcCorner(w, h, k, o) {
	const kx = k * 1.875, ky = k * 1.40625, y = (u) => h - (768 - u) * ky, size = 18 * k;
	const text = (left, top, width, inner, extra = '') => `<div style="position:absolute;left:${left * kx}px;top:${y(top)}px;width:${width * kx}px;font:400 ${size}px/${BMC.line * ky}px 'Chakra Petch',sans-serif;${extra}">${inner}</div>`;
	const chat = BMC.messages.slice(o.skip || 0).map((m) => text(BMC.x, m.top, BMC.width,
		`<div style="color:rgb(${m.colors[0]})">${esc(m.sender)}<span style="font-size:${size * 0.83}px;margin-left:${BMC.gap * kx}px;color:rgb(${m.colors[1]})">${esc(m.clock)}</span></div><div style="color:rgb(${m.colors[2]})">${esc(m.text)}</div>`)).join('');
	const line = (p, px) => text(p.x, p.y, 200, esc(p.text), `font-size:${px * k}px;color:rgb(${p.color});white-space:nowrap`);
	const rect = (left, top, width, height, color) => `<div style="position:absolute;left:${left * kx}px;top:${y(top)}px;width:${width * kx}px;height:${height * ky}px;background:${color}"></div>`;
	const bar = (b) => rect(b.x, b.y, b.w, b.h, 'rgba(0,0,0,.45)') + rect(b.x, b.y, b.fill, b.h, `rgb(${b.color})`);
	// a stand-in for G.A.M.M.A.'s radiation icon, in the place it gets
	const I = BMC.icon, r = 0.42 * Math.min(I.w * kx, I.h * ky);
	const blade = (a) => `<path transform="rotate(${a})" d="M0 0 L${-0.42 * r} ${-0.73 * r} A${0.84 * r} ${0.84 * r} 0 0 1 ${0.42 * r} ${-0.73 * r}Z"/>`;
	const icon = `<svg style="position:absolute;overflow:visible;left:${(I.x + I.w / 2) * kx}px;top:${y(I.y + I.h / 2)}px" width="1" height="1"><circle r="${r}" fill="#55554f"/><g fill="#d6d6d0">${[60, 180, 300].map(blade).join('')}</g><circle r="${0.2 * r}" fill="#55554f"/></svg>`;
	// what the addon measured and put after or before a text follows the stand-in font's width here.
	// The tick has the shape of textures/ui/bmc_tick.dds (tools/make_bmc_assets.py)
	const after = (p, inner) => text(p.name.x, p.name.y, 270, `<span style="visibility:hidden">${esc(p.name.text)}</span>${inner}`, 'white-space:nowrap');
	const goal = (p) => text(p.x + p.w - 200, p.y, 200, esc(p.text), `font-size:${15 * k}px;color:rgb(${p.color});white-space:nowrap;text-align:right`);
	const tick = (p, gap) => `<svg viewBox="0 0 64 64" preserveAspectRatio="none" style="position:absolute;margin-left:${gap * kx}px;width:${p.w * kx}px;height:${p.h * ky}px"><path d="M6.5 34L24 50L57.5 14" fill="none" stroke="rgb(${p.color})" stroke-width="8"/></svg>`;
	const hud = bar(BMC.health) + bar(BMC.stamina)
		+ BMC.parts.map((p) => bar(p.bar) + (p.name.shown ? line(p.name, 16) : '')).join('')
		+ BMC.rows.map((p) => line(p.name, 18) + goal(p.goal) + bar(p.bar) + (p.tick ? after(p, tick(p.tick, p.tick.x - p.name.x - p.name.w))
			: after(p, `<span style="margin-left:${(p.delta.x - p.name.x - p.name.w) * kx}px;color:rgb(${p.delta.color})">${esc(p.delta.text)}</span>`) + rect(p.change.x, p.change.y, p.change.w, p.change.h, `rgb(${p.change.color})`))).join('')
		+ (o.icon === false ? '' : icon);
	// this corner of the screen looks at the ground: the scene is moved up until the horizon is near the top
	const up = 0.8 * h;
	return `<div style="position:relative;width:${w}px;height:${h}px;overflow:hidden"><div style="position:absolute;left:0;top:${-up}px">${llpScene(w, h + up, '', o)}</div>${chat}${hud}</div>`;
}

function bmcBanner() {
	return bannerShell({
		bg: '#23241f',
		ink: '#efe9dd',
		title: 'Minimal Chat',
		titleSize: 92,
		titleW: 480,
		titleTop: 118,
		sub: "Messages, health, tasks and reputation, quietly in the lower left corner.",
		object: `<div style="position:absolute;left:620px;top:52px;box-shadow:-16px 20px 0 rgba(0,0,0,.28)">${bmcCorner(600, 336, 1.0, { tree: 0.9, towers: 0.7, icon: false, skip: 1 })}</div>`,
	});
}

function bmcMock() {
	return `<div id="shot" style="position:relative;width:${W}px">${bmcCorner(W, 540, 1.35, { tree: 0.72, towers: 0.84 })}
		<div class="mocknote">Mockup from the addon's real output. Font and scene are stand-ins.</div></div>`;
}

const JOBS = {
	minimal_chat: [['banner.png', bmcBanner], ['mock_chat.png', bmcMock]],
	invictus_practice: [
		['banner.png', bipBanner], ['mock_timer.png', bipTimerMock], ['mock_inventory.png', bipInventoryMock],
	],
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
