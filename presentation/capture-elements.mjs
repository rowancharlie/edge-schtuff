import puppeteer from 'puppeteer';
import { fileURLToPath } from 'url';
import path from 'path';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const htmlPath = `file://${path.join(__dirname, 'edge-ai-executive.html')}`;
const outDir = path.join(__dirname, 'pptx-assets');

const browser = await puppeteer.launch({ headless: true });
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 800, deviceScaleFactor: 2 });
await page.goto(htmlPath, { waitUntil: 'networkidle0' });

// Remove all box-shadows globally so PNGs have no drop shadows
await page.evaluate(() => {
  document.querySelectorAll('*').forEach(el => {
    el.style.boxShadow = 'none';
  });
});

// Elements to capture: [selector, filename, description]
const captures = [
  // S6 - Dashboard iPhone
  ['#s6 .iphone-light', 's6-iphone-dashboard.png'],
  // S7 - Portfolio Drift iPhone
  ['#s7 .iphone-light', 's7-iphone-drift.png'],
  // S8 - Earnings iPhone
  ['#s8 .iphone-light', 's8-iphone-earnings.png'],
  // S9 - Risk iPhone
  ['#s9 .iphone-light', 's9-iphone-risk.png'],
  // S11 - Fraud Alert iPhone
  ['#s11 .iphone-light', 's11-iphone-fraud.png'],
  // S12 - VLM Scan iPhone
  ['#s12 .iphone-light', 's12-iphone-vlm.png'],
  // S14 - SVG illustrations (each dark-card)
  ['#s14 .dark-card:nth-child(3)', 's14-guardian.png'],
  ['#s14 .dark-card:nth-child(4)', 's14-banker.png'],
  ['#s14 .dark-card:nth-child(5)', 's14-emotion.png'],
  // S15 - Routing diagram
  ['#s15 > div > div:nth-child(3)', 's15-routing-diagram.png'],
  // S4 - Platform race grid
  ['#s4 > div > div:nth-child(3)', 's4-platform-grid.png'],
  // S10 - Training pipeline + adapter comparison
  ['#s10 > div > div:nth-child(3)', 's10-domain-moat.png'],
  // S16 - Roadmap
  ['#s16 > div > div:nth-child(3)', 's16-roadmap.png'],
];

// Make all slides visible
await page.evaluate(() => {
  document.querySelectorAll('.slide').forEach(s => {
    s.style.display = 'flex';
    s.style.position = 'relative';
    s.style.opacity = '1';
    s.style.visibility = 'visible';
    s.style.height = 'auto';
    s.style.minHeight = 'auto';
    s.style.overflow = 'visible';
  });
});

for (const [selector, filename] of captures) {
  try {
    const el = await page.$(selector);
    if (el) {
      await el.screenshot({
        path: path.join(outDir, filename),
        omitBackground: true,
      });
      console.log(`OK: ${filename}`);
    } else {
      console.log(`SKIP (not found): ${selector} -> ${filename}`);
    }
  } catch (e) {
    console.log(`ERR: ${filename} - ${e.message}`);
  }
}

// Also capture full slides as fallback reference
const slideIds = ['s1','s2','s3','s4','s5','s6','s7','s8','s9','s10','s11','s12','s13','s14','s15','s16','s17'];
for (const id of slideIds) {
  try {
    const el = await page.$(`#${id}`);
    if (el) {
      await el.screenshot({
        path: path.join(outDir, `full-${id}.png`),
        omitBackground: false,
      });
      console.log(`OK: full-${id}.png`);
    }
  } catch (e) {
    console.log(`ERR: full-${id}.png - ${e.message}`);
  }
}

await browser.close();
console.log('Done.');
