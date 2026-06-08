import puppeteer from 'puppeteer';
import { mkdir } from 'fs/promises';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';

const __dir = dirname(fileURLToPath(import.meta.url));
const HTML   = resolve(__dir, 'edge-ai-visual.html');
const OUT    = resolve(__dir, 'slides');

const W = 1920, H = 1080, DPR = 2;

const sleep = ms => new Promise(r => setTimeout(r, ms));

process.stdout.write(`Exporting slides from: ${HTML}\n`);
process.stdout.write(`Output dir: ${OUT}\n`);

let browser;
try {
  browser = await puppeteer.launch({
    headless: true,
    args: ['--no-sandbox', '--disable-setuid-sandbox'],
  });

  const page = await browser.newPage();
  await page.setViewport({ width: W, height: H, deviceScaleFactor: DPR });
  await page.goto(`file://${HTML}`, { waitUntil: 'networkidle0' });
  await sleep(500);

  const total = await page.evaluate(() =>
    document.querySelectorAll('.slide').length
  );
  process.stdout.write(`Found ${total} slides\n`);

  for (let i = 0; i < total; i++) {
    await page.evaluate((idx) => {
      const slides = document.querySelectorAll('.slide');
      const dots   = document.querySelectorAll('.nd');
      slides.forEach((s, j) => s.classList.toggle('active', j === idx));
      dots.forEach((d, j)   => d.classList.toggle('active', j === idx));
    }, i);

    await sleep(500);

    const num    = String(i + 1).padStart(2, '0');
    const folder = `${OUT}/slide-${num}`;
    await mkdir(folder, { recursive: true });

    await page.screenshot({ path: `${folder}/slide-${num}.png`, type: 'png' });
    process.stdout.write(`  ✓ slide-${num}.png\n`);
  }

  process.stdout.write(`\nDone — ${total} PNGs in presentation/slides/\n`);
} catch (err) {
  process.stderr.write(`ERROR: ${err.message}\n${err.stack}\n`);
  process.exit(1);
} finally {
  if (browser) await browser.close();
}
