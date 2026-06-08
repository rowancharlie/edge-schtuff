import puppeteer from 'puppeteer';
import path from 'path';
import { fileURLToPath } from 'url';
const __dirname = path.dirname(fileURLToPath(import.meta.url));

const b = await puppeteer.launch({headless:true});
const p = await b.newPage();
await p.setViewport({width:1280,height:800,deviceScaleFactor:2});
await p.goto(`file://${path.join(__dirname,'edge-ai-executive.html')}`,{waitUntil:'networkidle0'});
await p.evaluate(()=>{
  document.querySelectorAll('*').forEach(el=>el.style.boxShadow='none');
  document.querySelectorAll('.slide').forEach(s=>{
    s.style.display='flex';s.style.position='relative';s.style.opacity='1';
    s.style.visibility='visible';s.style.height='auto';s.style.minHeight='auto';
    s.style.overflow='visible';
  });
});

// Capture the routing flow diagram box in S15
const el = await p.$('#s15 div[style*="border-radius:16px"]');
if(el){
  await el.screenshot({path:path.join(__dirname,'pptx-assets/s15-routing-diagram.png'),omitBackground:true});
  console.log('OK: s15-routing-diagram.png');
} else {
  console.log('Not found, using full slide crop');
}
await b.close();
