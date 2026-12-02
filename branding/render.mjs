// Renders an SVG to a PNG with the Playwright Chromium the build machine has.
// node branding/render.mjs in.svg out.png width height [background]
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [svgPath, outPath, w, h, bg] = process.argv.slice(2);
const svg = readFileSync(svgPath, 'utf8').replace(/width="[\d.]+" height="[\d.]+"/, `width="${w}" height="${h}"`);
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: +w, height: +h } });
await page.setContent(`<body style="margin:0;background:${bg || 'transparent'}">${svg}</body>`);
await page.screenshot({ path: outPath, omitBackground: !bg, clip: { x: 0, y: 0, width: +w, height: +h } });
await browser.close();
