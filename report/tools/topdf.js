const { chromium } = require('playwright');
(async () => {
  const [, , html, pdf] = process.argv;
  const b = await chromium.launch(); const p = await b.newPage();
  await p.goto('file://' + html, { waitUntil: 'networkidle' });
  await p.evaluate(() => document.fonts.ready);
  await p.pdf({ path: pdf, format: 'A4', printBackground: true, preferCSSPageSize: true });
  await b.close(); console.log('pdf done');
})();
