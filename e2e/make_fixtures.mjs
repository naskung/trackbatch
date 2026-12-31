import { mkdir } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import puppeteer from "puppeteer-core";

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(here, "../test/fixtures");
const chrome = process.env.CHROME_PATH || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

const style = `
  <style>
    @page { size: 80mm 297mm; margin: 6mm; }
    body { font-family: "Thonburi", "Tahoma", "Noto Sans Thai", sans-serif; font-size: 10px; margin: 0; }
    .row { display: flex; justify-content: space-between; }
    .record { margin-bottom: 10px; }
    .break { page-break-after: always; }
  </style>`;

function record(no, number, label, extra = []) {
  return `<div class="record">
    <div>ผู้ส่ง: ร้านทดสอบ</div>
    <div>ผู้รับ: ลูกค้าทดสอบ ${no}</div>
    <div class="row"><span>${no}. ${number}</span><span>${label}</span></div>
    <div class="row"><span>น้ำหนัก:</span><span>1.00 Kg</span></div>
    <div class="row"><span>ยอดCOD:</span><span>100.00</span></div>
    ${extra.join("")}
  </div>`;
}

function boxRow(no, code, name) {
  return `<div class="record">
    <div>${no}. ${code}</div>
    <div class="row"><span>${name}</span><span>2</span></div>
    <div class="row"><span>ราคาขายต่อหน่วย:</span><span>10.00</span></div>
    <div class="row"><span>ยอดสุทธิ:</span><span>20.00</span></div>
  </div>`;
}

const header = `<div>Receipt Bill</div><div>ร้านตัวอย่างรับส่งพัสดุ</div><div>0000000000</div><div>2026-01-01 09:00:00</div><br>`;

const syntheticBill = `${style}<body>
  ${header}
  ${record(1, "TH10001SYN0001", "FLASH")}
  ${record(2, "TH10002SYN0002", "FLASH")}
  ${record(3, "EF000000001TH", "EMS")}
  ${record(4, "KEXSYN000000001", "KERRY")}
  ${boxRow(5, "1000000000000000001", "กล่องพัสดุ ไซต์ A")}
  <div class="break"></div>
  ${record(6, "TH10004SYN0004", "FLASH")}
  ${record(7, "EF 000000002 TH", "EMS")}
  ${boxRow(8, "1000000000000000002", "กล่องพัสดุ ไซต์ B")}
  <div class="row"><span>ยอดสุทธิ</span><span>520.00</span></div>
</body>`;

const guideSampleBill = `${style}<body>
  ${header}
  ${record(1, "TH01234ABCDE5F", "FLASH")}
  ${record(2, "EF123456789TH", "EMS")}
  ${record(3, "5000000000123", "KERRY")}
  ${record(4, "800000000456", "J&amp;T EXPRESS")}
  ${record(5, "TH0000000789A", "SHOPEE EXPRESS")}
  ${record(6, "7100000000654", "LAZADA EXPRESS")}
  <div class="break"></div>
  ${record(7, "7200000000321", "NINJA VAN")}
  ${record(8, "7300000000987", "BEST EXPRESS")}
  ${record(9, "7400000000111", "NIM EXPRESS")}
  ${record(10, "5200000000222", "DHL")}
  ${boxRow(11, "8850000000001", "กล่องพัสดุ 2B")}
  <div class="row"><span>ยอดสุทธิ</span><span>1,020.00</span></div>
</body>`;

const longBillLabels = [
  [(n) => `TH2${n}SYN${n}`, "FLASH"],
  [(n) => `EF2000${n}0TH`, "EMS"],
  [(n) => `KEXSYN2${n}`, "KERRY"],
];

const longBill = `${style}<body>
  ${header}
  ${Array.from({ length: 100 }, (_, index) => {
    const [number, label] = longBillLabels[index % longBillLabels.length];
    return record(index + 1, number(String(index + 1).padStart(4, "0")), label);
  }).join("")}
  <div class="row"><span>ยอดสุทธิ</span><span>10,000.00</span></div>
</body>`;

function imagePage(lines) {
  return `<canvas id="c" width="600" height="400"></canvas>
  <script>
    const c = document.getElementById("c");
    const g = c.getContext("2d");
    g.fillStyle = "#fff"; g.fillRect(0, 0, 600, 400);
    g.fillStyle = "#000"; g.font = "24px sans-serif";
    ${JSON.stringify(lines)}.forEach((t, i) => g.fillText(t, 20, 50 + i * 40));
    const img = new Image(); img.src = c.toDataURL("image/png"); img.style.width = "100%";
    c.replaceWith(img);
  </script>`;
}

const scannedBill = `${style}<body>${imagePage(["1. TH10009SYN0009 FLASH", "2. EF000000009TH EMS"])}</body>`;

const mixedBill = `${style}<body>
  ${header}
  ${record(1, "TH10005SYN0005", "FLASH")}
  <div class="break"></div>
  ${imagePage(["2. TH10006SYN0006 FLASH"])}
</body>`;

const wanted = process.argv.slice(2);
await mkdir(out, { recursive: true });
const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  for (const [name, html] of [
    ["synthetic_bill.pdf", syntheticBill],
    ["scanned_bill.pdf", scannedBill],
    ["mixed_bill.pdf", mixedBill],
    ["guide_sample_bill.pdf", guideSampleBill],
    ["long_bill.pdf", longBill],
  ]) {
    if (wanted.length > 0 && !wanted.includes(name)) {
      continue;
    }
    const page = await browser.newPage();
    await page.setContent(html, { waitUntil: "load" });
    await new Promise((resolve) => setTimeout(resolve, 200));
    await page.pdf({ path: path.join(out, name), preferCSSPageSize: true, printBackground: true });
    await page.close();
    console.log(`wrote ${name}`);
  }
} finally {
  await browser.close();
}
