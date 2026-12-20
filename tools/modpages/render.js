// Renders the mod page images (banners, UI mockups, diagrams, screenshot placeholders)
// from HTML with Playwright. Text comes from sample_text.json, produced by the addons'
// own composers (luajit tools/modpages/sample_text.lua > tools/modpages/sample_text.json).
// Usage: node tools/modpages/render.js [only-mod]
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'modpages');
const S = JSON.parse(fs.readFileSync(path.join(__dirname, 'sample_text.json'), 'utf8'));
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

function zmBanner() {
	const day = S.zm.journal.find((j) => j.kind === 'day');
	const text = day.text.split('. ').slice(0, 6).join('. ') + '.';
	const grid = 'background-color:#eeede6;background-image:linear-gradient(#a9c0d6 1px,transparent 1px),linear-gradient(90deg,#a9c0d6 1px,transparent 1px);background-size:22px 22px;';
	return bannerShell({
		bg: '#3e5a4c',
		ink: '#ecede5',
		back: `<div style="position:absolute;left:0;top:0;width:100%;height:96px;background:#d9dbd2"></div>
			<div style="position:absolute;left:0;top:96px;width:100%;height:5px;background:#2d4338"></div>`,
		title: 'The Zone<br>Remembers',
		titleSize: 74,
		titleTop: 122,
		sub: 'A former life is never forgotten. Built for Invictus: every run, how far it got, and how it ended.',
		object: `<div style="position:absolute;left:640px;top:40px;width:640px;height:520px;transform:rotate(-4deg);${grid}box-shadow:-18px 22px 0 rgba(0,0,0,.22)">
			<div style="position:absolute;left:58px;top:0;bottom:0;width:2px;background:#c4554e"></div>
			<div style="position:absolute;left:80px;top:28px;right:40px;font:400 34px/44px 'Marck Script',cursive;color:#29408f">${esc(day.header)}</div>
			<div style="position:absolute;left:80px;top:84px;right:44px;font:400 23px/33px 'Marck Script',cursive;color:#2b3f8c">${esc(text)}</div>
		</div>`,
	});
}

function lwBanner() {
	const n = S.lw.stranger_note;
	const body = n.body.split('. ').slice(0, 5).join('. ') + '.';
	return bannerShell({
		bg: '#3b342c',
		ink: '#ece4d4',
		title: 'Last Words',
		sub: 'Some of the dead carry a note. It was written by them, about what really happened to them.',
		object: `<div style="position:absolute;left:660px;top:34px;width:560px;height:470px;transform:rotate(3deg);background:#c4a77f;clip-path:polygon(0 3%,8% 0,22% 2%,40% 0,61% 2%,77% 0,100% 2%,98% 30%,100% 62%,97% 100%,70% 98%,45% 100%,20% 97%,0 100%,2% 64%,0 33%);box-shadow:-16px 20px 0 rgba(0,0,0,.25)">
			<div style="position:absolute;right:40px;top:250px;width:150px;height:110px;border-radius:50%;background:radial-gradient(closest-side,rgba(110,42,30,.55),rgba(110,42,30,.25) 60%,transparent);transform:rotate(-20deg)"></div>
			<div style="position:absolute;left:44px;top:34px;right:40px;font:400 21px/28px 'Neucha',cursive;color:#4a4541">${esc(n.head)}</div>
			<div style="position:absolute;left:44px;top:96px;right:44px;font:400 25px/34px 'Neucha',cursive;color:#2f2d2a">${esc(body)}</div>
		</div>`,
	});
}

function silhouette(size, tone) {
	return `<div style="position:relative;width:${size}px;height:${Math.round(size * 1.15)}px;background:${tone.bg};overflow:hidden;flex:none">
		<div style="position:absolute;left:50%;top:22%;width:44%;height:40%;transform:translateX(-50%);border-radius:50% 50% 46% 46%;background:${tone.fg}"></div>
		<div style="position:absolute;left:50%;bottom:-18%;width:96%;height:46%;transform:translateX(-50%);border-radius:50% 50% 0 0;background:${tone.fg}"></div>
	</div>`;
}

function bacBanner() {
	const g = S.bac.greetings;
	const rows = [g[0], g[1], g[3]].map((m) => `
		<div style="display:flex;gap:14px;padding:12px 16px;border-bottom:1px solid rgba(31,39,28,.25)">
			${silhouette(58, { bg: '#8f9a80', fg: '#3c4636' })}
			<div style="min-width:0">
				<div class="narrow" style="font-weight:700;font-size:21px;color:#1f271c">${esc(m.name)} <span style="font-weight:400;opacity:.7">${esc(m.faction)}</span></div>
				<div class="serif" style="font-size:18px;line-height:1.35;color:#1f271c">${esc(m.text)}</div>
			</div>
		</div>`).join('');
	return bannerShell({
		bg: '#5f5f43',
		ink: '#f0eddb',
		title: 'Acquaintances',
		sub: 'People you talk to, trade with and fight beside remember you. When one of them dies, you hear about it.',
		object: `<div style="position:absolute;left:650px;top:46px;width:640px;height:440px;border-radius:26px;background:#2a2c25;box-shadow:-18px 22px 0 rgba(0,0,0,.25);padding:26px 0 0 26px">
			<div style="width:100%;height:100%;background:#b4bea3;border-radius:6px 0 0 0;overflow:hidden">
				<div class="narrow" style="font-size:16px;color:#1f271c;opacity:.7;padding:8px 16px;border-bottom:1px solid rgba(31,39,28,.35)">Messages</div>
				${rows}
			</div>
		</div>`,
	});
}

function bdrBanner() {
	const d = S.bdr.peace.text.split('. ');
	const lines = d.slice(0, 5).map((l, i) => `<div style="opacity:${(1 - i * 0.17).toFixed(2)};margin-bottom:10px">${esc(l.replace(/\.$/, ''))}.</div>`).join('');
	return bannerShell({
		bg: '#11161c',
		ink: '#dfe3e6',
		back: `<div style="position:absolute;left:520px;top:-60px;width:900px;height:560px;background:radial-gradient(closest-side,rgba(143,176,194,.20),transparent)"></div>
			<div style="position:absolute;left:-100px;bottom:-140px;width:900px;height:300px;background:radial-gradient(closest-side,rgba(200,210,216,.10),transparent)"></div>`,
		title: 'Dreams &amp; Nightmares',
		titleW: 560,
		titleTop: 64,
		sub: 'Sleep is more than a time skip. The last few days follow you into it.',
		object: `<div class="serif" style="position:absolute;left:700px;top:70px;width:520px;font-style:italic;font-size:22px;line-height:1.5;color:#c9d3d9;text-align:center">
			<div class="narrow" style="font-style:normal;font-weight:700;font-size:30px;color:#8fb0c2;margin-bottom:20px">${esc(S.bdr.peace.title)}</div>${lines}</div>`,
	});
}

// ---------------------------------------------------------------------------
// in-game UI mockups (layout from the addons' own XML, text from the composers)
// ---------------------------------------------------------------------------

const MOCK = '<div class="mocknote">Mockup made from real addon text. The in-game look differs.</div>';

function zmJournalMock() {
	const entries = S.zm.journal.filter((j) => j.kind !== 'last').slice(0, 5).map((j) => `
		<div style="margin-bottom:14px">
			<div style="font:700 17px 'PT Sans Narrow';color:${j.kind === 'day' ? '#e6c88c' : '#b9b3a2'}">${esc(j.header)}</div>
			<div class="serif" style="font-size:15.5px;line-height:1.5;color:${j.kind === 'found_note' ? '#cdbb92' : (j.kind === 'dream' ? '#a9bfcc' : '#dedbd2')};${j.kind !== 'day' ? 'font-style:italic;' : ''}">${esc(j.text)}</div>
		</div>`).join('');
	return `<div id="shot" style="width:${W}px;height:756px;background:#151613;padding:30px 240px;position:relative">
		<div class="win" style="width:800px;height:696px;padding:16px 22px">
			<h1>JOURNAL</h1>
			<div style="font:400 15px 'PT Sans Narrow';color:#97958c;margin:2px 0 10px">${esc(S.zm.name)}, Loners, Day ${S.zm.days}</div>
			<div style="display:flex;gap:6px;margin-bottom:12px"><span class="btn on">Journal</span><span class="btn">Today so far</span><span class="btn">Timeline</span><span class="btn">Nerd stats</span></div>
			<div class="well" style="height:540px;overflow:hidden;padding:14px 16px">${entries}</div>
			<div style="display:flex;gap:8px;margin-top:12px"><div class="well" style="flex:1;height:30px;font:400 15px 'PT Sans Narrow';color:#77756d;padding:5px 8px">Write something...</div><span class="btn">Write in journal</span><span class="btn">Close</span></div>
		</div>${MOCK}</div>`;
}

function zmPastRunsMock() {
	const rows = [
		{ t: '+ ' + S.zm.list_row.title, s: S.zm.list_row.sub, c: '#d7786e', on: true },
		{ t: '+ Ivan Krotov', s: 'Duty - Day 23 - Ironman  |  Shot by a Monolith sniper, Pripyat', c: '#d7786e' },
		{ t: '- Lyosha Vetrov', s: 'Freedom - Day 61  |  Left the Zone from Cordon', c: '#a5a5a5' },
		{ t: 'o Grisha Pyatak', s: 'Ecologists - Day 9  |  Alive in Yantar', c: '#96d28c' },
	].map((r) => `<div style="padding:6px 8px;${r.on ? 'background:rgba(230,200,140,.12);' : ''}border-bottom:1px solid #2f2e29">
		<div style="font:700 17px 'PT Sans Narrow';color:${r.c}">${esc(r.t)}</div>
		<div style="font:400 14px 'PT Sans Narrow';color:#969696;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(r.s)}</div></div>`).join('');
	const tl = S.zm.timeline.slice(-5).map((l) => `<div style="font:400 15px 'PT Sans Narrow';color:#b9b6ad">${esc(l)}</div>`).join('');
	return `<div id="shot" style="width:${W}px;height:680px;background:#151613;padding:30px 60px;position:relative">
		<div class="win" style="width:1160px;height:620px;padding:16px 22px">
			<h1>THE ZONE REMEMBERS</h1>
			<div style="font:400 15px 'PT Sans Narrow';color:#97958c;margin:2px 0 10px">Every character you played, alive or dead</div>
			<div style="display:flex;gap:6px;margin-bottom:10px"><span class="btn on">All</span><span class="btn">Fallen</span><span class="btn">Alive</span><span class="btn">Graveyard</span></div>
			<div style="display:flex;gap:16px">
				<div class="well" style="width:330px;height:470px">${rows}</div>
				<div style="flex:1;min-width:0">
					<div style="display:flex;gap:6px;margin-bottom:10px"><span class="btn on">Story</span><span class="btn">Journal</span><span class="btn">Timeline</span><span class="btn">Nerd stats</span><span class="btn">Gear</span></div>
					<div class="well" style="height:426px;padding:16px 18px;overflow:hidden">
						<div style="font:700 24px 'PT Sans Narrow';color:#e6c88c">${esc(S.zm.list_row.title)}</div>
						<div style="font:400 17px 'PT Sans Narrow';color:#d7786e;margin-bottom:12px">${esc(S.zm.headline)}</div>
						<div class="serif" style="font-size:16px;line-height:1.55;color:#dedbd2;margin-bottom:16px">${esc(S.zm.obituary)}</div>
						<div style="font:700 17px 'PT Sans Narrow';color:#e6c88c;margin-bottom:4px">Last pages of the timeline</div>${tl}
					</div>
				</div>
			</div>
		</div>
		<div class="mocknote">Mockup made from real addon text; the three other runs are sample rows. The in-game look differs.</div></div>`;
}

function lwNoteMock() {
	const n = S.lw.friend_note;
	return `<div id="shot" style="width:${W}px;background:radial-gradient(circle at 50% 40%,#2a2b26,#121310);position:relative;padding:40px 0 56px 360px">
		<div class="win" style="width:560px;padding:24px 28px 26px">
			<div style="font:400 17px 'PT Sans Narrow';color:#a0968a;min-height:44px">${esc(n.head)}</div>
			<div class="serif" style="font-size:18px;line-height:1.55;color:#e4ddcc;min-height:300px;margin-top:6px">${esc(n.body)}</div>
			<div style="font:400 20px 'PT Sans Narrow';color:#d7be8c;text-align:right;margin-top:8px">${esc(n.sign)}</div>
			<div style="text-align:center;margin-top:12px"><span class="btn" style="width:128px">Put it away</span></div>
		</div>${MOCK}</div>`;
}

function bacGreetingsMock() {
	const msgs = [
		{ name: 'Sidorovich', text: S.bac.sid_greeting },
		{ name: S.bac.greetings[1].name, text: S.bac.greetings[1].text },
		{ name: 'PDA network', text: S.bac.death_notice, dead: true },
	];
	const tips = msgs.map((m) => `<div style="display:flex;gap:12px;align-items:flex-start;width:620px;background:rgba(10,10,9,.72);border:1px solid rgba(255,255,255,.08);padding:10px 12px;margin-bottom:10px">
		${silhouette(64, m.dead ? { bg: '#3a3a36', fg: '#6c6a62' } : { bg: '#4d5244', fg: '#23261f' })}
		<div style="min-width:0"><div style="font:700 18px 'PT Sans Narrow';color:${m.dead ? '#c98a7c' : '#e6c88c'}">${esc(m.name)}</div>
		<div style="font:400 17px/1.35 'PT Sans Narrow';color:#e2e0d8">${esc(m.text)}</div></div></div>`).join('');
	return `<div id="shot" style="width:${W}px;height:440px;position:relative;background:linear-gradient(180deg,#5d645e 0%,#454c46 62%,#353a2f 62%,#23261f 100%);overflow:hidden">
		<div style="position:absolute;left:40px;top:40px">${tips}</div>${MOCK}</div>`;
}

function bacContactsMock() {
	const c = S.bac.contacts;
	const extra = [
		{ name: 'Grisha Bolotny', faction: 'the Loners', rel: 'Owes you their life', dead: false },
		{ name: 'Tolik Ryzhy', faction: 'Freedom', rel: 'Comrade', dead: false },
	];
	const all = [c[0], ...extra, ...c.slice(1)];
	const list = all.map((r, i) => `<div style="padding:5px 8px;${i === 0 ? 'background:rgba(230,200,140,.12);' : ''}border-bottom:1px solid #2f2e29">
		<div style="font:700 17px 'PT Sans Narrow';color:${r.dead ? '#a0786e' : '#d2d2c8'}">${r.dead ? '+ ' : ''}${esc(r.name)}</div>
		<div style="font:400 14px 'PT Sans Narrow';color:#969696">${esc(r.faction)} - ${esc(r.rel)}</div></div>`).join('');
	const sel = c[0];
	const dead = c.find((r) => r.dead);
	return `<div id="shot" style="width:${W}px;height:780px;background:#151613;padding:30px 240px;position:relative">
		<div class="win" style="width:800px;height:720px;padding:16px 22px">
			<h1>Contacts</h1>
			<div style="font:400 15px 'PT Sans Narrow';color:#97958c;margin:2px 0 10px">3 alive - 1 dead</div>
			<div style="display:flex;gap:6px;margin-bottom:10px"><span class="btn on">Everyone</span><span class="btn">Alive</span><span class="btn">Fallen</span></div>
			<div style="display:flex;gap:14px">
				<div class="well" style="width:300px;height:556px">${list}</div>
				<div style="flex:1;min-width:0">
					<div class="well" style="display:flex;gap:14px;padding:8px;height:134px">
						${silhouette(96, { bg: '#4d5244', fg: '#23261f' })}
						<div><div style="font:700 21px 'PT Sans Narrow';color:#ebe1c8">${esc(sel.name)}</div>
						<div style="font:400 16px 'PT Sans Narrow';color:#b4b4b4">${esc(sel.faction)}</div>
						<div style="font:400 16px 'PT Sans Narrow';color:#c8c8c8;margin-top:4px">${esc(sel.rel)}</div>
						<div style="font:400 16px 'PT Sans Narrow';color:#d2d2c8;margin-top:4px">Alive</div></div>
					</div>
					<div class="well" style="height:410px;margin-top:10px;padding:10px 12px">
						${sel.details.map((d) => `<div style="font:400 16px/1.6 'PT Sans Narrow';color:#d7d2c8">${esc(d)}</div>`).join('')}
						<div style="height:16px"></div>
						<div style="font:700 16px 'PT Sans Narrow';color:#97958c">Another contact, fallen:</div>
						<div style="font:700 17px 'PT Sans Narrow';color:#a0786e">+ ${esc(dead.name)}</div>
						<div style="font:400 16px/1.45 'PT Sans Narrow';color:#d7b478">${esc(dead.death_text)}</div>
					</div>
				</div>
			</div>
			<div style="text-align:right;margin-top:10px"><span class="btn" style="width:180px">Close</span></div>
		</div>
		<div class="mocknote">Mockup made from real addon text; two of the rows are samples. The in-game look differs.</div></div>`;
}

function bdrDreamMock() {
	const d = S.bdr.nightmare;
	return `<div id="shot" style="width:${W}px;height:720px;background:#000;position:relative">
		<div style="position:absolute;left:240px;top:120px;width:800px;text-align:center;font:700 30px 'PT Sans Narrow';color:#b9a587">${esc(d.title)}</div>
		<div class="serif" style="position:absolute;left:240px;top:190px;width:800px;height:420px;display:flex;align-items:center;justify-content:center;text-align:center;font-size:19px;line-height:1.6;color:#d7d2c8">${esc(d.text)}</div>
		<div style="position:absolute;left:0;right:0;bottom:46px;text-align:center;font:400 16px 'PT Sans Narrow';color:#6a6a6a">Click or press any key</div>${MOCK}</div>`;
}

// in-game item styles (bzm_views line items) drawn like ui_bzm_render does
function itemsHtml(items) {
	return items.map((it) => {
		const st = it.style;
		if (st === 'h2') return `<div style="font:700 18px 'PT Sans Narrow';color:#d7b978;margin:12px 0 4px">${esc(it.text)}</div>`;
		if (st === 'body') return `<div class="serif" style="font-size:15px;line-height:1.45;color:#dedbd2">${esc(it.text)}</div>`;
		if (st === 'muted') return `<div style="font:400 15px 'PT Sans Narrow';color:#8f8d86">${esc(it.text)}</div>`;
		if (st === 'entry_head') return `<div style="font:700 16px 'PT Sans Narrow';color:#d7b978;margin-top:4px">${esc(it.text)}</div>`;
		if (st === 'bullet') return `<div style="font:400 15px 'PT Sans Narrow';color:#dedbd2;padding-left:10px">- ${esc(it.text)}</div>`;
		if (st === 'kv') {
			const lost = /LOST/.test(it.value || '');
			return `<div style="display:flex;font:400 15px 'PT Sans Narrow';line-height:1.5"><div style="width:36%;color:#969590">${esc(it.key)}</div><div style="color:${lost ? '#e08a7a' : '#dcdcd6'}">${esc(it.value)}</div></div>`;
		}
		if (st === 'bars') {
			const bars = (it.values || []).map((v) => `<div style="width:14px;height:${Math.max(1, Math.round(v * 30))}px;background:#cdaf73;margin-right:2px"></div>`).join('');
			return `<div style="display:flex;align-items:flex-end;height:40px;font:400 15px 'PT Sans Narrow'"><div style="width:26%;color:#969590;align-self:center">${esc(it.key)}</div><div style="display:flex;align-items:flex-end;width:44%;height:34px">${bars}</div><div style="color:#dcdcd6;align-self:center">${esc(it.first)} -> ${esc(it.last)}</div></div>`;
		}
		return '';
	}).join('');
}

// the Run time section has its own image (mock_timer.png)
function withoutRunTime(items) {
	if (!items.length || items[0].style !== 'h2' || items[0].text !== 'Run time') return items;
	const next = items.findIndex((it, i) => i > 0 && it.style === 'h2');
	return next < 0 ? [] : items.slice(next);
}

// a HUD corner: dark Zone dusk, the clock top right; then the Run time of Past Runs
function zmTimerMock() {
	const hud = (lines) => `
		<div style="position:relative;width:560px;height:200px;border-radius:6px;overflow:hidden;background:linear-gradient(180deg,#3b4248 0%,#535a52 55%,#2c2f27 100%)">
			<div style="position:absolute;left:0;right:0;bottom:0;height:70px;background:linear-gradient(180deg,rgba(20,22,18,0) 0%,#1b1d17 100%)"></div>
			<div style="position:absolute;left:40px;bottom:44px;width:90px;height:60px;background:#23251f;clip-path:polygon(0 100%,10% 30%,22% 30%,22% 0,34% 0,34% 30%,100% 30%,100% 100%)"></div>
			<div style="position:absolute;left:250px;bottom:40px;width:170px;height:40px;background:#262822;clip-path:polygon(0 100%,8% 40%,60% 40%,64% 0,72% 0,76% 40%,100% 40%,100% 100%)"></div>
			<div style="position:absolute;right:14px;top:12px;text-align:right">
				<div style="font:400 26px 'PT Sans Narrow';color:rgba(205,205,200,.85);letter-spacing:.5px">${esc(S.zm.hud_clock)}</div>
				${lines.map((l) => `<div style="font:400 16px 'PT Sans Narrow';color:rgba(205,205,200,.72);line-height:1.2">${esc(l)}</div>`).join('')}
			</div>
		</div>`;
	return `<div id="shot" style="width:${W}px;background:#151613;padding:30px 60px 44px;position:relative">
		<div style="display:flex;gap:40px;align-items:flex-start">
			<div style="display:flex;flex-direction:column;gap:14px">
				<div style="font:700 17px 'PT Sans Narrow';color:#d7b978">On the HUD, by default</div>
				${hud([])}
				<div style="font:700 17px 'PT Sans Narrow';color:#d7b978;margin-top:6px">With three of the optional lines turned on</div>
				${hud(S.zm.hud_lines)}
			</div>
			<div class="win" style="width:540px;padding:16px 22px 20px">
				<h1>THE ZONE REMEMBERS</h1>
				<div style="display:flex;gap:6px;margin:10px 0 12px"><span class="btn">Story</span><span class="btn">Journal</span><span class="btn">Timeline</span><span class="btn">Nerd stats</span><span class="btn">Gear</span><span class="btn on">Progress</span></div>
				<div class="well" style="padding:6px 16px 14px">${itemsHtml(S.zm.run_time)}</div>
			</div>
		</div>${MOCK}</div>`;
}

function zmProgressMock() {
	const items = [...withoutRunTime(S.zm.progress_live), ...S.zm.ghost];
	return `<div id="shot" style="width:${W}px;background:#151613;padding:30px 240px 44px;position:relative">
		<div class="win" style="width:800px;padding:16px 22px 20px">
			<h1>JOURNAL</h1>
			<div style="font:400 15px 'PT Sans Narrow';color:#97958c;margin:2px 0 10px">${esc(S.zm.name)}, Loners, Day 4</div>
			<div style="display:flex;gap:6px;margin-bottom:12px"><span class="btn">Journal</span><span class="btn">Today so far</span><span class="btn">Timeline</span><span class="btn">Nerd stats</span><span class="btn on">Progress</span></div>
			<div class="well" style="padding:6px 16px 14px">${itemsHtml(items)}</div>
		</div>${MOCK}</div>`;
}

function zmLastMinuteMock() {
	return `<div id="shot" style="width:${W}px;background:#151613;padding:30px 240px 44px;position:relative">
		<div class="win" style="width:800px;padding:16px 22px 20px">
			<h1>THE ZONE REMEMBERS</h1>
			<div style="display:flex;gap:6px;margin:10px 0 12px"><span class="btn on">Story</span><span class="btn">Journal</span><span class="btn">Timeline</span><span class="btn">Nerd stats</span><span class="btn">Gear</span><span class="btn">Progress</span></div>
			<div class="well" style="padding:10px 16px 14px">
				<div style="font:700 24px 'PT Sans Narrow';color:#e6c88c">${esc(S.zm.list_row.title)}</div>
				<div style="font:400 17px 'PT Sans Narrow';color:#d7786e;margin-bottom:6px">${esc(S.zm.headline)}</div>
				${itemsHtml(S.zm.last_minute)}
			</div>
		</div>${MOCK}</div>`;
}

// ---------------------------------------------------------------------------
// how it works: a real sequence, so the steps are numbered
// ---------------------------------------------------------------------------

function diagram(o) {
	const n = o.steps.length;
	const gap = 34;
	const w = Math.floor((W - 120 - gap * (n - 1)) / n);
	const steps = o.steps.map((s, i) => `
		<div style="position:relative;width:${w}px;padding-top:26px">
			<div style="position:absolute;left:0;top:0;width:14px;height:14px;border-radius:50%;background:${o.accent}"></div>
			<div class="narrow" style="font-weight:700;font-size:44px;line-height:1;color:${o.accent}">${i + 1}</div>
			<div class="narrow" style="font-weight:700;font-size:25px;line-height:1.15;margin:8px 0 8px;color:${o.ink}">${s.t}</div>
			<div class="serif" style="font-size:16.5px;line-height:1.5;color:${o.ink};opacity:.85">${s.d}</div>
		</div>`).join('');
	return `<div id="shot" style="width:${W}px;padding:46px 60px 50px;background:${o.bg}">
		<div class="narrow" style="font-weight:700;font-size:34px;color:${o.ink};margin-bottom:30px">${o.title}</div>
		<div style="position:relative">
			<div style="position:absolute;left:7px;right:${w - 7}px;top:6px;height:2px;background:${o.accent};opacity:.55"></div>
			<div style="display:flex;gap:${gap}px;align-items:flex-start">${steps}</div>
		</div>
		${o.foot ? `<div class="serif" style="font-style:italic;font-size:16px;color:${o.ink};opacity:.75;margin-top:30px;max-width:1000px">${o.foot}</div>` : ''}
	</div>`;
}

const DIAGRAMS = {
	zone_memory: () => diagram({
		bg: '#d9dbd2', ink: '#1e2833', accent: '#3e5a4c', title: 'How the Zone remembers',
		steps: [
			{ t: 'You play', d: 'Kills, wounds, trades, jobs, artefacts and places are tracked quietly. The Invictus conditions and the three storylines are checked as you go.' },
			{ t: 'Each day is kept', d: 'At midnight a diary page and a snapshot of the day. Rank-ups, story steps and new places open chapters with the loadout you carried.' },
			{ t: 'The end', d: 'Death keeps the last two minutes, the backpack, the obituary and the last unfinished entry. Invictus lost or fallen is written down.' },
			{ t: 'Never forgotten', d: 'Past Runs keeps every life. The next character meets the ghost of the best one, and the places where the others fell.' },
		],
		foot: 'Read-only towards the game: the addon never changes a flag, a difficulty or the ironman state, so it cannot cost you Invictus.',
	}),
	last_words: () => diagram({
		bg: '#e3dccd', ink: '#2c2620', accent: '#7a2e22', title: 'How a note gets written',
		steps: [
			{ t: 'Squads remember', d: 'Where each squad has been, where it was heading and which of its members it has lost.' },
			{ t: 'A stalker dies', d: 'Sometimes (20 % by default, more for veterans, always for someone you knew) a note is put in the body.' },
			{ t: 'The note is composed', d: 'From the real facts: faction, rank, mates, the target, the place, the time and what actually killed them.' },
			{ t: 'You read it', d: 'It opens in its own window. A stash it mentions is real, and the note goes into The Zone Remembers journal.' },
		],
	}),
	acquaintances: () => diagram({
		bg: '#e2e2d2', ink: '#23261b', accent: '#5f5f43', title: 'How people come to know you',
		steps: [
			{ t: 'You meet', d: 'Talk to a stalker, trade with them, recruit them or get them back on their feet when wounded.' },
			{ t: 'They remember', d: 'Where and when you met, how often, what you did together. Their relationship to you grows from it.' },
			{ t: 'You meet again', d: 'On another day they greet you by name, in a way that fits your history and the moment.' },
			{ t: 'One of them dies', d: 'Anywhere in the Zone, even offline: a PDA message with cause and place, and a timeline entry in The Zone Remembers.' },
		],
	}),
	dreams: () => diagram({
		bg: '#1a2128', ink: '#dfe3e6', accent: '#8fb0c2', title: 'How a dream is woven',
		steps: [
			{ t: 'The last three days', d: 'What you killed, what nearly killed you, who died, where you were, emissions, finds, money, rain.' },
			{ t: 'You sleep', d: 'At least 3 hours. There is a chance (60 % by default) to remember a dream when you wake.' },
			{ t: 'A mood is chosen', d: 'Nightmare after a near-death, a lost companion, low psy or a bloody day; peace after quiet days; strange at random.' },
			{ t: 'You wake', d: 'A black screen with a few lines: an opening, one to three images from real events, and the moment of waking.' },
		],
		foot: 'Nightmares can cost a little psy health. With The Zone Remembers installed, dreams go into your journal, and you may dream of your own fallen characters.',
	}),
};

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
// GAMMA 60%: a 60% keyboard and the mouse, the moved keys marked
// ---------------------------------------------------------------------------

const KB_ROWS = [
	[['Esc', 1], ['1', 1], ['2', 1], ['3', 1], ['4', 1], ['5', 1], ['6', 1], ['7', 1], ['8', 1], ['9', 1], ['0', 1], ['-', 1], ['=', 1], ['Backspace', 2]],
	[['Tab', 1.5], ['Q', 1], ['W', 1], ['E', 1], ['R', 1], ['T', 1], ['Y', 1], ['U', 1], ['I', 1], ['O', 1], ['P', 1], ['[', 1], [']', 1], ['\\', 1.5]],
	[['Caps', 1.75], ['A', 1], ['S', 1], ['D', 1], ['F', 1], ['G', 1], ['H', 1], ['J', 1], ['K', 1], ['L', 1], [';', 1], ["'", 1], ['Enter', 2.25]],
	[['Shift', 2.25], ['Z', 1], ['X', 1], ['C', 1], ['V', 1], ['B', 1], ['N', 1], ['M', 1], [',', 1], ['.', 1], ['/', 1], ['Shift', 2.75]],
	[['Ctrl', 1.25], ['Win', 1.25], ['Alt', 1.25], ['', 6.25], ['Alt', 1.25], ['Fn', 1.25], ['Menu', 1.25], ['Ctrl', 1.25]],
];
const KB_MARK = {
	'Z': 'Melee', ',': 'Combat', '.': 'Move', '/': 'Go to', ';': 'Cover', "'": 'Loot',
	'\\': 'HUD', '[': 'Rot. L', ']': 'Rot. R', '=': 'Up', '-': 'Down',
};
const KB_GROUP = { 'Z': 'm', ',': 'c', '.': 'c', '/': 'c', ';': 'c', "'": 'c', '\\': 'h', '[': 'f', ']': 'f', '=': 'f', '-': 'f' };
const KB_COL = { m: '#e7c46a', c: '#8fd0c3', h: '#c9b4e8', f: '#f0a58a' };

function keyboardSvgHtml(unit) {
	const u = unit, gap = 6;
	let y = 0;
	const keys = [];
	for (const row of KB_ROWS) {
		let x = 0;
		for (const [label, w] of row) {
			const kw = w * u - gap;
			const mark = KB_MARK[label];
			const col = mark ? KB_COL[KB_GROUP[label]] : null;
			keys.push(`<div style="position:absolute;left:${x}px;top:${y}px;width:${kw}px;height:${u - gap}px;border-radius:7px;background:${col || '#2c3134'};box-shadow:inset 0 -5px 0 rgba(0,0,0,.28);color:${col ? '#1d2124' : '#aeb5b8'};padding:6px 8px">
				<div class="narrow" style="font-weight:700;font-size:${label.length > 3 ? 14 : 20}px;line-height:1">${esc(label)}</div>
				${mark ? `<div class="narrow" style="font-size:13px;line-height:1.05;margin-top:4px;white-space:nowrap;overflow:hidden">${esc(mark)}</div>` : ''}
			</div>`);
			x += w * u;
		}
		y += u;
	}
	return `<div style="position:relative;width:${15 * u}px;height:${5 * u}px">${keys.join('')}</div>`;
}

function mouseHtml() {
	return `<div style="position:relative;width:190px;height:300px">
		<div style="position:absolute;left:20px;top:0;width:150px;height:260px;border-radius:75px 75px 70px 70px;background:#2c3134;box-shadow:inset 0 -8px 0 rgba(0,0,0,.3)"></div>
		<div style="position:absolute;left:94px;top:0;width:2px;height:110px;background:#1d2124"></div>
		<div style="position:absolute;left:82px;top:36px;width:26px;height:50px;border-radius:13px;background:#e7c46a"></div>
		<div style="position:absolute;left:12px;top:120px;width:16px;height:38px;border-radius:6px;background:#5a6266"></div>
		<div style="position:absolute;left:12px;top:164px;width:16px;height:38px;border-radius:6px;background:#5a6266"></div>
	</div>`;
}

function g60Banner() {
	return bannerShell({
		bg: '#39403b',
		ink: '#eef0ea',
		title: 'GAMMA 60%',
		sub: 'G.A.M.M.A. on a keyboard without F-keys, numpad or arrows. The Quick Action Wheel on the middle mouse button.',
		object: `<div style="position:absolute;left:640px;top:70px;transform:rotate(-6deg);padding:18px;background:#202427;border-radius:18px;box-shadow:-16px 20px 0 rgba(0,0,0,.25)">${keyboardSvgHtml(52)}</div>`,
	});
}

function g60Layout() {
	const rows = [
		['Quick Action Wheel', 'B', 'Middle mouse', 'm'],
		['Quick melee', 'Middle mouse', 'Z', 'm'],
		['Companion orders', 'Numpad 1-5', ", . / ; '", 'c'],
		['HUD on/off', 'Numpad Enter', '\\', 'h'],
		['Furniture placement', 'Arrows', '[ ] = -', 'f'],
	].map(([a, f, t, g]) => `<div style="display:flex;gap:14px;align-items:center;padding:7px 0;border-bottom:1px solid rgba(255,255,255,.08)">
		<div style="width:14px;height:14px;border-radius:4px;background:${KB_COL[g]}"></div>
		<div class="narrow" style="width:200px;font-size:19px;color:#eef0ea">${esc(a)}</div>
		<div class="narrow" style="width:150px;font-size:18px;color:#8e979b;text-decoration:line-through">${esc(f)}</div>
		<div class="narrow" style="font-weight:700;font-size:20px;color:#eef0ea">${esc(t)}</div></div>`).join('');
	return `<div id="shot" style="width:${W}px;background:#1c2023;padding:44px 50px 40px;position:relative">
		<div class="narrow" style="font-weight:700;font-size:32px;color:#eef0ea;margin-bottom:24px">Where everything goes</div>
		<div style="display:flex;gap:46px;align-items:flex-start">
			<div style="padding:16px;background:#14171a;border-radius:16px">${keyboardSvgHtml(56)}</div>
			<div>${mouseHtml()}<div class="narrow" style="font-size:16px;color:#aeb5b8;width:200px;margin-top:6px">Middle button: Quick Action Wheel. The side buttons stay yours.</div></div>
		</div>
		<div style="margin-top:28px;max-width:760px">${rows}</div>
		<div class="serif" style="font-style:italic;font-size:15px;color:#8e979b;margin-top:18px">Every new key can be changed in MCM. Bindings you set yourself are never touched, and a key in use is never taken.</div>
	</div>`;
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
// Wide Minimap: the map where bwm_geom puts it (tools/modpages/bwm_sample.lua >
// bwm_sample.json). The map picture, the scene and the font are stand-ins.
// ---------------------------------------------------------------------------

const BWM = JSON.parse(fs.readFileSync(path.join(__dirname, 'bwm_sample.json'), 'utf8'));

// A stand-in level map: terrain, roads, a river, buildings and a few map spots.
function bwmMapSvg(w, h) {
	return `<svg width="${w}" height="${h}" viewBox="0 0 280 172" preserveAspectRatio="none" style="display:block">
		<rect width="280" height="172" fill="#4d5a44"/>
		<path d="M0 120 C60 100 90 140 150 118 S240 80 280 96 V172 H0Z" fill="#45523d"/>
		<path d="M-5 40 C50 55 80 20 140 34 S230 70 285 52" stroke="#5f7d86" stroke-width="7" fill="none"/>
		<path d="M20 172 L95 86 L180 70 L280 20" stroke="#b9ac8a" stroke-width="3" fill="none"/>
		<path d="M95 86 L120 172" stroke="#b9ac8a" stroke-width="2" fill="none"/>
		<g fill="#2f342b"><rect x="160" y="88" width="22" height="14"/><rect x="186" y="92" width="12" height="20"/><rect x="60" y="62" width="16" height="12"/><rect x="214" y="120" width="26" height="12"/></g>
		<circle cx="196" cy="128" r="4" fill="#f1c04f"/><circle cx="70" cy="70" r="4" fill="#7ed07a"/>
		<circle cx="236" cy="44" r="3.5" fill="#e05b4f"/><circle cx="248" cy="52" r="3.5" fill="#e05b4f"/>
	</svg>`;
}

function bwmMinimap(scale = 1) {
	const m = BWM.map;
	const c = BWM.compass;
	const player = `<svg width="18" height="18" viewBox="0 0 18 18" style="position:absolute;left:${m.w / 2 - 9}px;top:${m.h / 2 - 9}px"><path d="M9 1 L16 16 L9 12 L2 16Z" fill="#fff" stroke="#000" stroke-width="1"/></svg>`;
	return `<div style="position:absolute;left:${m.x * scale}px;top:${m.y * scale}px;width:${m.w}px;height:${m.h}px;transform:scale(${scale});transform-origin:0 0">
		<div style="position:absolute;inset:0;opacity:${(BWM.alpha / 255).toFixed(2)}">${bwmMapSvg(m.w, m.h)}</div>
		${player}
		<div style="position:absolute;left:${c.x - m.x - c.s / 2}px;top:${c.y - m.y - c.s / 2}px;width:${c.s}px;height:${c.s}px;border-radius:50%;border:1.5px solid rgba(255,255,255,.85);display:grid;place-items:center;font:700 10px 'PT Sans Narrow',sans-serif;color:#fff;background:rgba(0,0,0,.25)">N</div>
		<div class="narrow" style="position:absolute;left:${BWM.clock.x - m.x - 22}px;top:${BWM.clock.y - m.y - 8}px;width:44px;text-align:center;font-size:14px;color:#dfdfdf">14:32</div>
	</div>`;
}

function bwmMock() {
	const [W, Hs] = BWM.screen;
	return `<div id="shot" style="position:relative;width:${W}px">${llpScene(W, Hs,
		`${bwmMinimap()}
		<div class="narrow" style="position:absolute;left:24px;top:20px;font-size:17px;color:rgba(255,255,255,.72)">Default size and place on a 1280 x 720 screen: 22 % wide, 29 % high, bottom right, 80 % opacity</div>`, { tree: 0.18, towers: 0.46 })}
		<div class="mocknote" style="right:auto;left:14px">The size and place are the addon's real output. The map picture and the scene are stand-ins.</div></div>`;
}

function bwmBanner() {
	return bannerShell({
		bg: '#1f2420',
		ink: '#eef0ea',
		title: 'Wide Minimap',
		sub: 'A bigger, rectangular minimap along the bottom edge, shaped like the PDA.',
		object: `<div style="position:absolute;left:640px;top:56px;width:580px;height:328px;overflow:hidden;box-shadow:-16px 20px 0 rgba(0,0,0,.28)">${llpScene(580, 328,
			`<div style="position:absolute;left:-${(BWM.map.x - 270) * 0.9}px;top:-${(BWM.map.y - 130) * 0.9}px">${bwmMinimap(0.9)}</div>`, { tree: 0.12, towers: 0.3 })}</div>`,
	});
}

// ---------------------------------------------------------------------------
// Persistent Favorites: the same marks in two runs. Icons are stand-ins.
// ---------------------------------------------------------------------------

const BPF_ITEMS = [
	['medkit', 'fav'], ['bandage', 'fav'], ['ammo_545', 'fav'], ['vodka', 'junk'],
	['prt_i_resistors', ''], ['walkie', ''], ['bandage', 'fav'], ['prt_i_resistors', ''],
];

function bpfGrid(title, sub, items) {
	const cells = items.map(([sec, mark]) => {
		const tint = mark === 'fav' ? 'background:rgba(176,238,26,.22)' : mark === 'junk' ? 'background:rgba(204,0,0,.22)' : 'background:rgba(255,255,255,.04)';
		const badge = mark === 'fav' ? '<div style="position:absolute;left:4px;top:3px;color:#c8f05a;font-size:15px">&#9733;</div>'
			: mark === 'junk' ? '<div style="position:absolute;left:5px;top:3px;color:#ff7b6b;font:700 13px sans-serif">&#215;</div>' : '';
		return `<div style="position:relative;height:76px;display:grid;place-items:center;border:1px solid #4a473e;${tint}">${badge}${llpIcon(sec, 40)}</div>`;
	}).join('');
	return `<div class="win" style="width:430px;padding:16px 16px 18px">
		<h1 style="font-size:22px">${esc(title)}</h1>
		<div class="narrow" style="font-size:15px;color:#a9a597;margin:2px 0 12px">${esc(sub)}</div>
		<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px">${cells}</div></div>`;
}

function bpfMock() {
	return `<div id="shot" style="position:relative;width:${W}px;background:#22231f;padding:44px 56px 40px">
		<div style="display:flex;align-items:center;gap:40px">
			${bpfGrid('Inventory', 'Run 1, day 41', BPF_ITEMS)}
			<div class="narrow" style="text-align:center;color:#e9ebe4;font-size:18px;line-height:1.3;width:150px"><div style="font-size:44px;line-height:1">&#8594;</div>carried to a new run</div>
			${bpfGrid('Inventory', 'Run 2, day 1 (new game)', BPF_ITEMS.slice(0, 6))}
		</div>
		<div class="mocknote">Mockup. Item icons are stand-ins; the green tint and star are SortingPlus's favorite marks, red is junk.</div></div>`;
}

function bpfBanner() {
	return bannerShell({
		bg: '#2b2a24',
		ink: '#efe9dd',
		title: 'Persistent Favorites',
		titleSize: 80,
		titleW: 560,
		sub: 'Your inventory favorites and junk marks, kept for every run.',
		object: `<div style="position:absolute;left:700px;top:60px;transform:rotate(-3deg);box-shadow:-16px 20px 0 rgba(0,0,0,.28)">${bpfGrid('Inventory', 'New game, day 1', BPF_ITEMS.slice(0, 8))}</div>`,
	});
}

// ---------------------------------------------------------------------------
// Task List: the lines where btl_core puts them above Wide Minimap
// (tools/modpages/btl_sample.lua > btl_sample.json). The font is a stand-in.
// ---------------------------------------------------------------------------

const BTL = JSON.parse(fs.readFileSync(path.join(__dirname, 'btl_sample.json'), 'utf8'));

function btlLines(scale = 1) {
	const fs_ = Math.round(BTL.line_h * 0.82);
	return BTL.lines.map(l => `<div class="narrow" style="position:absolute;left:${BTL.x * scale}px;top:${l.y * scale}px;width:${BTL.w}px;height:${BTL.line_h}px;transform:scale(${scale});transform-origin:0 0;font-size:${fs_}px;line-height:${BTL.line_h}px;white-space:nowrap;overflow:hidden;color:rgba(235,235,235,${(l.alpha / 255).toFixed(2)});text-shadow:1px 1px 0 rgba(0,0,0,${(l.alpha * 0.6 / 255).toFixed(2)})">${esc(l.text)}</div>`).join('');
}

function btlMock() {
	const [W, Hs] = BTL.screen;
	return `<div id="shot" style="position:relative;width:${W}px">${llpScene(W, Hs,
		`${bwmMinimap()}${btlLines()}
		<div class="narrow" style="position:absolute;left:24px;top:20px;font-size:17px;color:rgba(255,255,255,.72)">Default on a 1280 x 720 screen: up to 4 tasks, the active one first, right above Wide Minimap</div>`, { tree: 0.18, towers: 0.46 })}
		<div class="mocknote" style="right:auto;left:14px">The place and the lines are the addon's real output. The map picture, the scene and the font are stand-ins.</div></div>`;
}

function btlBanner() {
	return bannerShell({
		bg: '#1f2420',
		ink: '#eef0ea',
		title: 'Task List',
		sub: 'Your PDA tasks, right above the minimap.',
		object: `<div style="position:absolute;left:640px;top:56px;width:580px;height:328px;overflow:hidden;box-shadow:-16px 20px 0 rgba(0,0,0,.28)">${llpScene(580, 328,
			`<div style="position:absolute;left:-${(BWM.map.x - 270) * 0.9}px;top:-${(BWM.map.y - 160) * 0.9}px">${bwmMinimap(0.9)}${btlLines(0.9)}</div>`, { tree: 0.12, towers: 0.3 })}</div>`,
	});
}

const JOBS = {
	zone_memory: [
		['banner.png', zmBanner], ['mock_timer.png', zmTimerMock], ['mock_progress.png', zmProgressMock], ['mock_last_minute.png', zmLastMinuteMock],
		['mock_journal.png', zmJournalMock], ['mock_past_runs.png', zmPastRunsMock],
		['how_it_works.png', DIAGRAMS.zone_memory],
		['shot_progress.png', () => placeholder('img/shot_progress.png', 'The Progress tab of a long Invictus run: the checklist, the three storylines and the growth bars.')],
		['shot_past_runs.png', () => placeholder('img/shot_past_runs.png', 'The Past Runs screen in the main menu, with a dead ironman run selected on the Story tab.')],
		['shot_nerd_stats.png', () => placeholder('img/shot_nerd_stats.png', 'The Nerd stats tab of a long run: factions, mutants and weapons.')],
	],
	last_words: [
		['banner.png', lwBanner], ['mock_note.png', lwNoteMock], ['how_it_works.png', DIAGRAMS.last_words],
		['shot_note_in_corpse.png', () => placeholder('img/shot_note_in_corpse.png', 'Looting a dead stalker, with the note visible in the corpse inventory.')],
		['shot_note_window.png', () => placeholder('img/shot_note_window.png', 'The note window in game, ideally a note from someone you knew.')],
	],
	acquaintances: [
		['banner.png', bacBanner], ['mock_greetings.png', bacGreetingsMock], ['mock_contacts.png', bacContactsMock],
		['how_it_works.png', DIAGRAMS.acquaintances],
		['shot_greeting.png', () => placeholder('img/shot_greeting.png', 'An acquaintance greeting you by name in a base, with the PDA message on screen.')],
		['shot_contacts_pda.png', () => placeholder('img/shot_contacts_pda.png', 'The Contacts tab in the PDA with a few people, one of them fallen.')],
	],
	gamma60: [
		['banner.png', g60Banner], ['layout.png', g60Layout],
		['shot_mcm.png', () => placeholder('img/shot_mcm.png', 'The GAMMA 60% page in MCM, and the PDA message after the first load.')],
	],
	pda_chat: [
		// banner.png and preview.png come from tools/modpages/pda_chat_images.py (the mod's own font atlas)
		['shot_feed.png', () => placeholder('img/shot_feed.png', 'The message feed in game, with a few messages from traders and stalkers on screen.')],
	],
	loot_popups: [
		['banner.png', llpBanner], ['mock_popup.png', llpPopupMock], ['mock_pda.png', llpPdaMock],
		['shot_popup.png', () => placeholder('img/shot_popup.png', 'The popup after looting a body, with a disassembly group and a few items.')],
		['shot_pda.png', () => placeholder('img/shot_pda.png', 'The PDA chat mode: the loot message in the feed after closing the loot window.')],
	],
	wide_minimap: [
		['banner.png', bwmBanner], ['mock_minimap.png', bwmMock],
		['shot_minimap.png', () => placeholder('img/shot_minimap.png', 'The wide minimap in game, bottom right, with its compass and clock.')],
	],
	task_list: [
		['banner.png', btlBanner], ['mock_task_list.png', btlMock],
	],
	persistent_favorites: [
		['banner.png', bpfBanner], ['mock_favorites.png', bpfMock],
		['shot_favorites.png', () => placeholder('img/shot_favorites.png', 'A new run with the favorite marks already in the inventory.')],
	],
	dreams: [
		['banner.png', bdrBanner], ['mock_dream.png', bdrDreamMock], ['how_it_works.png', DIAGRAMS.dreams],
		['shot_dream.png', () => placeholder('img/shot_dream.png', 'A dream on screen right after waking up in a shelter.')],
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
