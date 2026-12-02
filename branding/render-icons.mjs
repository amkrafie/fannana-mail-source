// Renders SVGs to PNGs with Playwright's Chromium, one browser for the lot.
// node branding/render-icons.mjs jobs.json, where jobs.json is
// [{ "svg": "<svg …>", "out": "path.png", "size": 1024, "background": "#hex"? }].
// Called by make_app_icons.py (HebasBrush has the same file for its
// make-icons.py); needs Playwright (NODE_PATH=$(npm root -g) when it is
// installed globally).
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const jobs = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const browser = await chromium.launch();
const page = await browser.newPage();
for (const job of jobs) {
  const svg = job.svg.replace(/width="[\d.]+" height="[\d.]+"/, `width="${job.size}" height="${job.size}"`);
  await page.setViewportSize({ width: job.size, height: job.size });
  await page.setContent(`<body style="margin:0;background:${job.background || 'transparent'}">${svg}</body>`);
  await page.screenshot({ path: job.out, omitBackground: !job.background, clip: { x: 0, y: 0, width: job.size, height: job.size } });
}
await browser.close();
