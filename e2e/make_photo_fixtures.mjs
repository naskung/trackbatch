import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import puppeteer from "puppeteer-core";

const here = path.dirname(fileURLToPath(import.meta.url));
const fixtures = path.resolve(here, "../test/fixtures");
const guide = path.resolve(process.env.TRACKBATCH_API_DIR || path.join(here, "../../api-trackbatch"), "internal/web/static/guide");
const chrome = process.env.CHROME_PATH || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

const header = ["Receipt Bill", "ร้านตัวอย่างรับส่งพัสดุ", "2026-01-01 09:00:00", ""];

function record(no, number, label) {
  return [`ผู้ส่ง: ร้านทดสอบ`, `ผู้รับ: ลูกค้าทดสอบ ${no}`, [`${no}. ${number}`, label], ["น้ำหนัก:", "1.00 Kg"], ["ยอดCOD:", "100.00"], ""];
}

const testBill = [
  ...header,
  ...record(1, "TH10011SYN0011", "FLASH"),
  ...record(2, "EF000000014TH", "EMS"),
  ...record(3, "TH10012SYN0012", "FLASH"),
  ["4. 8850000000001", "10.00"],
];

const guideBill = [
  ...header,
  ...record(1, "TH01234ABCDE5F", "FLASH"),
  ...record(2, "EF123456785TH", "EMS"),
  ...record(3, "5000000000123", "KERRY"),
];

const jtReceipt = [
  "J&T Express",
  "Drop-off receipt",
  "2026-01-01 10:15",
  "",
  "Waybill No.",
  "800000000017",
  "ผู้รับ: ลูกค้าทดสอบ 9",
  "Tel 0800000000",
  ["COD", "250.00"],
  "",
  "Waybill No.",
  "8000 0000 0024",
  "ผู้รับ: ลูกค้าทดสอบ 10",
  ["COD", "0.00"],
];

const shots = [
  { file: path.join(fixtures, "jt_receipt.jpg"), lines: jtReceipt, width: 900, height: 1200, angle: -2, shadow: 0.2, blur: 0.3, noise: 8, fill: 0.84, quality: 0.85 },
  { file: path.join(fixtures, "photo_bill.jpg"), lines: testBill, width: 1200, height: 1500, angle: 3, shadow: 0.25, blur: 0.4, noise: 10, fill: 0.86, quality: 0.85 },
  { file: path.join(guide, "photo-good.jpg"), lines: guideBill, width: 480, height: 640, angle: 0.5, shadow: 0.05, blur: 0, noise: 4, fill: 0.92, quality: 0.8 },
  { file: path.join(guide, "photo-tilted.jpg"), lines: guideBill, width: 480, height: 640, angle: 14, shadow: 0.1, blur: 0, noise: 4, fill: 0.62, quality: 0.8 },
  { file: path.join(guide, "photo-shadow.jpg"), lines: guideBill, width: 480, height: 640, angle: 1, shadow: 0.7, blur: 0, noise: 6, fill: 0.9, quality: 0.8 },
  { file: path.join(guide, "photo-blurry.jpg"), lines: guideBill, width: 480, height: 640, angle: 2, shadow: 0.1, blur: 3, noise: 4, fill: 0.9, quality: 0.8 },
];

function draw(shot) {
  const seed = (() => {
    let state = 0x9e3779b9;
    return () => {
      state = (state + 0x6d2b79f5) | 0;
      let t = Math.imul(state ^ (state >>> 15), 1 | state);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  })();
  const paper = document.createElement("canvas");
  paper.width = 760;
  paper.height = 60 + shot.lines.length * 46;
  const p = paper.getContext("2d");
  p.fillStyle = "#fbfaf6";
  p.fillRect(0, 0, paper.width, paper.height);
  p.fillStyle = "#151515";
  p.font = '30px "Thonburi", "Tahoma", sans-serif';
  p.textBaseline = "top";
  shot.lines.forEach((line, index) => {
    const y = 30 + index * 46;
    if (Array.isArray(line)) {
      p.textAlign = "left";
      p.fillText(line[0], 36, y);
      p.textAlign = "right";
      p.fillText(line[1], paper.width - 36, y);
    } else {
      p.textAlign = "left";
      p.fillText(line, 36, y);
    }
  });

  const canvas = document.createElement("canvas");
  canvas.width = shot.width;
  canvas.height = shot.height;
  const c = canvas.getContext("2d");
  c.fillStyle = "#4a3b2f";
  c.fillRect(0, 0, canvas.width, canvas.height);
  const scale = Math.min((canvas.width * shot.fill) / paper.width, (canvas.height * shot.fill) / paper.height);
  c.save();
  c.translate(canvas.width / 2, canvas.height / 2);
  c.rotate((shot.angle * Math.PI) / 180);
  c.filter = shot.blur ? `blur(${shot.blur}px)` : "none";
  c.shadowColor = "rgba(0,0,0,0.45)";
  c.shadowBlur = 18;
  c.drawImage(paper, (-paper.width * scale) / 2, (-paper.height * scale) / 2, paper.width * scale, paper.height * scale);
  c.restore();
  if (shot.shadow) {
    const gradient = c.createLinearGradient(0, 0, canvas.width, canvas.height * 0.6);
    gradient.addColorStop(0, `rgba(0,0,0,${shot.shadow})`);
    gradient.addColorStop(0.55, `rgba(0,0,0,${shot.shadow * 0.6})`);
    gradient.addColorStop(1, "rgba(0,0,0,0)");
    c.fillStyle = gradient;
    c.fillRect(0, 0, canvas.width, canvas.height);
  }
  const image = c.getImageData(0, 0, canvas.width, canvas.height);
  for (let i = 0; i < image.data.length; i += 4) {
    const n = (seed() - 0.5) * 2 * shot.noise;
    image.data[i] += n;
    image.data[i + 1] += n;
    image.data[i + 2] += n;
  }
  c.putImageData(image, 0, 0);
  return canvas.toDataURL("image/jpeg", shot.quality);
}

const only = process.argv.slice(2);
const chosen = only.length ? shots.filter((shot) => only.includes(path.basename(shot.file))) : shots;
if (!chosen.length) {
  console.error(`no shot named ${only.join(", ")}`);
  process.exit(2);
}

await mkdir(fixtures, { recursive: true });
await mkdir(guide, { recursive: true });
const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  const page = await browser.newPage();
  await page.setContent("<body></body>");
  for (const shot of chosen) {
    const url = await page.evaluate(draw, shot);
    await writeFile(shot.file, Buffer.from(url.split(",")[1], "base64"));
    console.log(`wrote ${path.relative(path.resolve(here, "../.."), shot.file)}`);
  }
} finally {
  await browser.close();
}
