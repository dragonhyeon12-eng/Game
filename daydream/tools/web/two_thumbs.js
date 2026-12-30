// needs playwright and a built game: node two_thumbs.js http://127.0.0.1:8096/index.html (with scripts/main.gd printing "LOOK yaw pitch" now and then)
// two thumbs at once: the left one walks, the right one looks round a little. How far does the view turn?
const { chromium, devices } = require('playwright');
(async () => {
	const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const c = await b.newContext({ viewport: { width: 640, height: 440 }, hasTouch: true, isMobile: true, deviceScaleFactor: 1, userAgent: devices['iPad Pro 11 landscape'].userAgent });
	const p = await c.newPage(); let look = null; const seen = [], errs = [];
	p.on('console', (m) => { const t = m.text(); if (t.startsWith('LOOK')) { look = t.split(' ').slice(1).map(Number); seen.push(look); } else if (m.type() === 'error') errs.push(t.slice(0, 200)); });
	await p.goto(process.argv[2]); await p.tap('#play'); await p.waitForFunction(() => document.body.classList.contains('playing'), null, { timeout: 60000 }); await p.waitForTimeout(2500);
	const cdp = await c.newCDPSession(p), touch = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
	const L = { x: 120, y: 330, id: 1 }, R = { x: 480, y: 200, id: 2 }; const from = look; seen.length = 0;
	await touch('touchStart', [L]); await p.waitForTimeout(150); await touch('touchStart', [L, R]); await p.waitForTimeout(150);
	for (let i = 1; i <= 24; i++) {                         // sometimes one moves, sometimes the other, sometimes both: as thumbs do
		if (i % 3 !== 0) L.y -= 1; if (i % 2 === 0) R.x -= 2; await touch('touchMove', [L, R]); await p.waitForTimeout(70); }
	await p.waitForTimeout(400); await touch('touchEnd', []); await p.waitForTimeout(500);
	let jump = 0; for (let i = 1; i < seen.length; i++) jump = Math.max(jump, Math.abs(seen[i][0] - seen[i - 1][0]), Math.abs(seen[i][1] - seen[i - 1][1]));
	console.log('looked from', from, 'to', look, '| furthest in one step', jump.toFixed(1), 'degrees | the right thumb moved 24 dots', errs.length ? errs : ''); await b.close();
})().catch((e) => { console.error('FAILED', e.message); process.exit(1); });
