/**
 * Exports individual UI components from each slide as PNGs.
 * Each slide gets its own folder. Components are identified by CSS class/role.
 */
import puppeteer from 'puppeteer';
import { mkdir } from 'fs/promises';
import { resolve, dirname } from 'path';
import { fileURLToPath } from 'url';

const __dir = dirname(fileURLToPath(import.meta.url));
const HTML  = resolve(__dir, 'edge-ai-visual.html');
const OUT   = resolve(__dir, 'slides');

const W = 1920, H = 1080, DPR = 2;
const PAD = 24;  // px padding around each component
const sleep = ms => new Promise(r => setTimeout(r, ms));

// ─── helpers ──────────────────────────────────────────────────────────────
async function clip(page, el, outPath, pad = PAD) {
  const box = await el.boundingBox();
  if (!box || box.width < 4 || box.height < 4) return false;
  const x = Math.max(0, box.x - pad);
  const y = Math.max(0, box.y - pad);
  await page.screenshot({
    path: outPath, type: 'png',
    omitBackground: true,
    clip: {
      x, y,
      width:  Math.min(W * DPR, box.width  + pad * 2),
      height: Math.min(H * DPR, box.height + pad * 2),
    }
  });
  return true;
}

// Return elements that are NOT descendants of any other matched element
// (avoids double-exporting nested cards)
async function topLevel(page, selector) {
  return page.$$eval(selector, els => {
    return els.filter(el => !els.some(other => other !== el && other.contains(el)));
  }).then(async () => {
    // Re-query as handles after the filter
    const handles = await page.$$(selector);
    const filtered = [];
    for (const h of handles) {
      const isNested = await page.evaluate((el, sel) => {
        const all = [...document.querySelectorAll(sel)];
        return all.some(other => other !== el && other.contains(el));
      }, h, selector);
      if (!isNested) filtered.push(h);
    }
    return filtered;
  });
}

// ─── component definitions per slide ──────────────────────────────────────
// Each entry: { selector, name }
// selector is scoped to '.slide.active'
// name becomes the filename; if multiple elements match, '-01', '-02'… is appended

const SLIDE_COMPONENTS = {
  s1: [
    { sel: '.slide.active h1',                                     name: 'hero-title' },
    { sel: '.slide.active p',                                      name: 'subtitle' },
    { sel: '.slide.active > div > div:last-child',                 name: 'company-logos' },
  ],
  s2: [
    { sel: '.slide.active .card',                                  name: 'market-chart' },
    { sel: '.slide.active .feature-row',                           name: 'signal-card', multi: true },
  ],
  s3: [
    { sel: '.slide.active .flow-col:first-child',                  name: 'how-it-works-left' },
    { sel: '.slide.active .flow-col:last-child',                   name: 'how-it-works-right' },
    { sel: '.slide.active > div > div',                            name: 'section', multi: true },
  ],
  s4: [
    { sel: '.slide.active .pcard',                                 name: 'player-card', multi: true },
  ],
  s5: [
    { sel: '.slide.active .feature-row',                           name: 'feature-card', multi: true },
    { sel: '.slide.active .card',                                  name: 'tech-card', multi: true },
  ],
  s6: [
    { sel: '.slide.active .iphone-shell',                          name: 'iphone-dashboard' },
    { sel: '.slide.active .feature-row',                           name: 'feature-card', multi: true },
    { sel: '.slide.active .card',                                  name: 'allocation-chart', multi: true },
  ],
  s7: [
    { sel: '.slide.active .iphone-shell',                          name: 'iphone-drift' },
    { sel: '.slide.active .cmp-panel',                             name: 'adapter-comparison' },
    { sel: '.slide.active .feature-row',                           name: 'feature-card', multi: true },
  ],
  s8: [
    { sel: '.slide.active .iphone-shell',                          name: 'iphone-earnings' },
    { sel: '.slide.active .feature-row',                           name: 'feature-card', multi: true },
    { sel: '.slide.active .card',                                  name: 'code-block', multi: true },
  ],
  s9: [
    { sel: '.slide.active .iphone-shell',                          name: 'iphone-risk' },
    { sel: '.slide.active .cmp-panel',                             name: 'adapter-comparison' },
    { sel: '.slide.active .feature-row',                           name: 'feature-card', multi: true },
  ],
  s10: [
    { sel: '.slide.active > div > div > div:first-child',          name: 'training-pipeline' },
    { sel: '.slide.active > div > div > div:last-child',           name: 'adapter-metrics' },
    { sel: '.slide.active .card-sm',                               name: 'pipeline-step', multi: true },
    { sel: '.slide.active .card',                                  name: 'metrics-card', multi: true },
  ],
  s11: [
    { sel: '.slide.active .feature-row',                           name: 'limitation-card', multi: true },
    { sel: '.slide.active .card',                                  name: 'card', multi: true },
  ],
  s12: [
    { sel: '.slide.active > div > div > div:first-child',          name: 'routing-diagram' },
    { sel: '.slide.active > div > div > div:last-child',           name: 'routing-callouts' },
    { sel: '.slide.active .card',                                  name: 'card', multi: true },
    { sel: '.slide.active .feature-row',                           name: 'callout-card', multi: true },
  ],
  s13: [
    { sel: '.slide.active .tl',                                    name: 'timeline' },
    { sel: '.slide.active .feature-row',                           name: 'open-question', multi: true },
  ],
  s14: [
    { sel: '.slide.active h2',                                     name: 'heading' },
    { sel: '.slide.active > div > div:nth-child(3) > div',         name: 'takeaway', multi: true },
    { sel: '.slide.active > div > div:last-child',                 name: 'footer-card' },
  ],
};

// ─── main ─────────────────────────────────────────────────────────────────
process.stdout.write(`Source: ${HTML}\nOutput: ${OUT}\n\n`);

const browser = await puppeteer.launch({
  headless: true,
  args: ['--no-sandbox', '--disable-setuid-sandbox'],
});

try {
  const page = await browser.newPage();
  await page.setViewport({ width: W, height: H, deviceScaleFactor: DPR });
  await page.goto(`file://${HTML}`, { waitUntil: 'networkidle0' });
  await sleep(500);

  // Strip page/slide/deck backgrounds so components render on transparent canvas
  await page.addStyleTag({ content: `
    html, body, .deck, .slide, .hero-bg, .slide > * { background: transparent !important; }
    .slide::before, .slide::after { display: none !important; }
  `});

  const slideIds = Object.keys(SLIDE_COMPONENTS);

  for (const id of slideIds) {
    // Activate this slide
    await page.evaluate((sid) => {
      const slides = document.querySelectorAll('.slide');
      const dots   = document.querySelectorAll('.nd');
      slides.forEach(s => s.classList.remove('active'));
      dots.forEach(d   => d.classList.remove('active'));
      const target = document.getElementById(sid);
      if (target) target.classList.add('active');
      const idx = [...slides].indexOf(target);
      if (dots[idx]) dots[idx].classList.add('active');
    }, id);
    await sleep(450);

    // Determine slide number for folder name
    const slideNum = await page.evaluate((sid) => {
      const slides = [...document.querySelectorAll('.slide')];
      const idx = slides.findIndex(s => s.id === sid);
      return idx + 1;
    }, id);

    const num    = String(slideNum).padStart(2, '0');
    const folder = `${OUT}/slide-${num}`;
    await mkdir(folder, { recursive: true });

    process.stdout.write(`slide-${num} (${id}):\n`);

    const defs = SLIDE_COMPONENTS[id];
    const seen = new Set(); // avoid duplicate filenames

    for (const def of defs) {
      const handles = await page.$$(def.sel);
      if (!handles.length) continue;

      if (!def.multi) {
        // Single — just take first match
        const fname = `${folder}/${def.name}.png`;
        const ok = await clip(page, handles[0], fname);
        if (ok) {
          seen.add(def.name);
          process.stdout.write(`  ✓ ${def.name}.png\n`);
        }
      } else {
        // Multiple — deduplicate by bounding-box position to avoid nested re-exports
        const boxes = await Promise.all(handles.map(h => h.boundingBox()));
        const unique = handles.filter((_, i) => {
          const b = boxes[i];
          if (!b) return false;
          // Skip if another box in the same def fully contains this one
          return !boxes.some((other, j) => j !== i && other &&
            other.x <= b.x && other.y <= b.y &&
            other.x + other.width  >= b.x + b.width &&
            other.y + other.height >= b.y + b.height
          );
        });

        let n = 1;
        for (const h of unique) {
          let fname;
          do { fname = `${folder}/${def.name}-${String(n++).padStart(2,'0')}.png`; }
          while (seen.has(fname));
          seen.add(fname);
          const ok = await clip(page, h, fname);
          if (ok) process.stdout.write(`  ✓ ${fname.split('/').pop()}\n`);
        }
      }
    }
  }

  process.stdout.write(`\nDone. Components saved to presentation/slides/\n`);
} finally {
  await browser.close();
}
