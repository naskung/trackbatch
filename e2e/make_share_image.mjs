import { readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import puppeteer from "puppeteer-core";

const here = path.dirname(fileURLToPath(import.meta.url));
const web = path.resolve(process.env.TRACKBATCH_API_DIR || path.join(here, "../../api-trackbatch"), "internal/web");
const chrome = process.env.CHROME_PATH || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const text = JSON.parse(await readFile(path.join(web, "locales/th.json"), "utf8"));

const home = await readFile(path.join(web, "templates/home.html"), "utf8");
const iconSource = home.match(/\{\{define "status-icon"\}\}(<svg[^>]*>)([\s\S]*?)<\/svg>\{\{end\}\}/);
const [delivered, transit, attention] = iconSource[2].split(/\{\{-[^}]*\}\}/).map((part) => part.trim()).filter(Boolean);
const icons = { delivered, transit, attention };
const icon = (tone) => `${iconSource[1]}${icons[tone]}</svg>`;

let css = await readFile(path.join(web, "static/site.css"), "utf8");
for (const [match, file] of css.matchAll(/url\(["']?(?:\/static\/)?(fonts\/[^"')]+)["']?\)/g)) {
  const font = await readFile(path.join(web, "static", file.split("?")[0]));
  css = css.replace(match, `url(data:font/ttf;base64,${font.toString("base64")})`);
}

const rows = [
  ["Flash", "TH01234ABCDE5F", "delivered"],
  ["EMS", "EF123456785TH", "delivered"],
  ["KEX", "5000000000123", "transit"],
  ["J&amp;T", "800000000456", "transit"],
  ["SPX", "TH0000000789A", "attention"],
];
const count = (tone, value) => `<span class="mock-stat stat-${tone}"><b>${value}</b>${text[`home.mock.${tone}`]}</span>`;

const html = `<!DOCTYPE html><html lang="th"><head><meta charset="utf-8"><style>${css}
html, body { margin: 0; width: 1200px; height: 630px; overflow: hidden; }
*, *::before, *::after { animation: none !important; transition: none !important; }
body { display: grid; grid-template-columns: 610px 1fr; gap: 40px; align-items: center; box-sizing: border-box; padding: 0 56px 0 64px; background: linear-gradient(135deg, #ffffff 0%, #eaf0ff 100%); }
.share-brand { display: flex; align-items: center; gap: 16px; font-size: 36px; font-weight: 700; color: #0f172a; }
.share-mark { display: grid; place-items: center; width: 68px; height: 68px; border-radius: 18px; background: #2952e3; color: #fff; }
.share-title { margin: 34px 0 0; font-size: 62px; line-height: 1.28; font-weight: 700; color: #0f172a; }
.share-line { display: block; white-space: nowrap; }
.share-kinds { display: flex; gap: 12px; margin: 34px 0 0; padding: 0; list-style: none; }
.share-kinds li { padding: 8px 20px; border-radius: 999px; background: #2952e3; color: #fff; font-size: 25px; font-weight: 600; white-space: nowrap; }
.hero-visual { zoom: 1.12; padding: 0; }
.mock-card, .mock-rows li { opacity: 1 !important; transform: none !important; }
</style></head><body>
<div>
  <div class="share-brand"><span class="share-mark"><svg viewBox="0 0 24 24" width="42" height="42"><path d="M3 7.5 12 3l9 4.5v9L12 21l-9-4.5z" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/><path d="m3 7.5 9 4.5 9-4.5M12 12v9" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/></svg></span>${text["site.name"]}</div>
  <p class="share-title">${text["home.hero.title"].split(" ").map((line) => `<span class="share-line">${line}</span>`).join("")}</p>
  <ul class="share-kinds">${["PDF", "Excel", "รูปถ่ายบิล"].map((kind) => `<li>${kind}</li>`).join("")}</ul>
</div>
<div class="hero-visual"><div class="mock-card">
  <div class="mock-head"><span class="mock-file-icon">PDF</span><span class="mock-file"><strong>${text["home.mock.file"]}</strong><span>${text["home.mock.meta"]}</span></span></div>
  <div class="mock-stats">${count("delivered", 17)}${count("transit", 8)}${count("attention", 2)}</div>
  <div class="mock-bar"><span class="bar-delivered"></span><span class="bar-transit"></span><span class="bar-attention"></span></div>
  <ul class="mock-rows">${rows.map(([carrier, number, tone]) => `<li><span class="mock-carrier">${carrier}</span><code>${number}</code><span class="mock-status status-${tone}">${icon(tone)}${text[`home.mock.${tone}`]}</span></li>`).join("")}</ul>
</div></div>
</body></html>`;

const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  const page = await browser.newPage();
  await page.setViewport({ width: 1200, height: 630, deviceScaleFactor: 1 });
  await page.setContent(html, { waitUntil: "load" });
  await page.evaluate(() => document.fonts.ready);
  const file = path.join(web, "static/share.png");
  await writeFile(file, await page.screenshot({ type: "png" }));
  console.log(file);
} finally {
  await browser.close();
}
