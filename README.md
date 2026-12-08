# trackbatch

แอป Flutter Web ของเว็บ **เช็กยกบิล** เปิดที่ `/track/` ผู้ใช้ลากไฟล์บิล PDF หรือ Excel หลายไฟล์มาวาง ตรวจรายการที่อ่านได้ เช็กสถานะครั้งเดียว แล้วดูผลแยกตามบิล เปิดรายละเอียด เปิดเว็บขนส่ง และส่งออก .xlsx ได้

เซิร์ฟเวอร์ที่เสิร์ฟแอปนี้และให้ API คือ repo `api-trackbatch` (ดู `../api-trackbatch/README.md`)

เอกสารอื่น

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) โครงสร้างโค้ด BLoC และลำดับการทำงาน
- [docs/I18N.md](docs/I18N.md) ระบบหลายภาษาและวิธีเพิ่มภาษา
- [docs/SHARED_WIDGETS.md](docs/SHARED_WIDGETS.md) widget กลางและวิธีใช้ซ้ำ
- [docs/WORK_LOG.md](docs/WORK_LOG.md) บันทึกงาน ผลทดสอบจริง และงานค้าง
- [CLAUDE.md](CLAUDE.md) กติกาของ repo
- `.claude/skills/flutter-feature/SKILL.md` ขั้นตอนเพิ่มหรือแก้ฟีเจอร์

## ความสามารถ

- เลือกหลายไฟล์หรือลากวางไฟล์ `.pdf`, `.xlsx` และรูปถ่าย `.jpg`/`.jpeg`/`.png`/`.webp` (สูงสุด 25 MB ต่อไฟล์) อ่านในเบราว์เซอร์ ไม่อัปโหลดไฟล์
- PDF: อ่านข้อความด้วย pdf.js ที่ฝังในแอป จับคู่เลขพัสดุกับป้ายขนส่งในรายการเดียวกัน รับระยะห่างที่ไม่สม่ำเสมอ ข้ามแถวกล่องหรือค่าบริการ หน้าที่ไม่มีข้อความ (สแกน) จะถูกอ่านจากภาพแบบรูปถ่าย (สูงสุด 20 หน้าต่อไฟล์) หน้าที่ยังอ่านไม่ได้จะบอกชื่อไฟล์และหน้า แล้วเก็บรายการที่อ่านได้ไว้
- รูปถ่ายบิล: อ่านตัวอักษรในเบราว์เซอร์ด้วย tesseract.js ที่ฝังในแอป (ไม่ส่งรูปไปที่ไหน) หมุนรูปที่เอียงให้ตรงเอง แก้ตัวที่หน้าตาคล้ายกันในเลขไปรษณีย์ไทยด้วยเลขตรวจสอบ เลขที่ไม่แน่ใจจะแจ้งให้เทียบกับรูปก่อนเช็ก รายละเอียดและหน้าต่างแก้เลขแสดงภาพส่วนที่อ่านจากบิลและขีดเส้นใต้ตัวที่มักอ่านสลับกัน (O/0, S/5, B/8, I/1) บนมือถือมีปุ่ม "ถ่ายรูปบิล" เปิดกล้องหลัง ถ่ายบิลยาวหลายรูปได้ เลขที่ซ้ำกับรูปก่อนหน้าจะถูกข้าม ครั้งแรกที่อ่านรูปโหลดตัวอ่านประมาณ 6 MB
- ข้อจำกัดของการอ่านรูป: อ่านเฉพาะตัวอักษรละติน (ป้ายขนส่งภาษาไทยในรูปจะไม่ถูกอ่าน ใช้ป้ายอังกฤษ เช่น `FLASH`, `EMS` หรือเดาจากรูปแบบเลขแทน) เลข `TH...` ของ Flash/SPX ไม่มีเลขตรวจสอบ จึงแก้ O/0 หรือ S/5 เองไม่ได้ ต้องให้ผู้ใช้เทียบกับรูป รูปที่หมุน 90° โดยไม่มีข้อมูล EXIF ยังไม่หมุนให้ ไม่รองรับ `.heic` (ส่วนใหญ่กล้องในเบราว์เซอร์ส่ง JPEG อยู่แล้ว)
- Excel: เลือกชีต แถวหัวตาราง คอลัมน์เลขพัสดุ และคอลัมน์ขนส่ง (เดาให้จากหัวตาราง) ถ้าไม่มีคอลัมน์ขนส่ง เลือกขนส่งให้ทั้งไฟล์แล้วแก้รายแถวได้ เก็บเลขเป็นข้อความ เติมเลข 0 หน้าตามรูปแบบเซลล์ และเตือนเมื่อ Excel ทำตัวเลขเพี้ยน
- ทุกรายการรู้ว่ามาจากไฟล์ บิล ชีต หน้า หรือแถวไหน แก้และลบได้
- เลขเดียวกันในหลายบิลถามเซิร์ฟเวอร์ครั้งเดียว แต่ผลกลับไปทุกแถวทุกบิล
- ขนส่งที่รู้จัก: ไปรษณีย์ไทย, Flash Express, KEX Express (Kerry), J&T Express, Shopee Express (SPX), Lazada Express (LEX), Ninja Van, BEST Express, Nim Express เลขที่ไม่รู้ขนส่งใช้ "ให้ระบบหาขนส่ง" (`other`) ซึ่งเซิร์ฟเวอร์ให้ 17TRACK หาขนส่งเอง แล้วแอปแสดงชื่อและลิงก์ของขนส่งที่หาเจอ
- ผลแยกตามบิลพร้อมจำนวน (ทั้งหมด ส่งถึงแล้ว ระหว่างทาง ต้องตรวจ) หรือดูรวม ค้นหาและกรองตามบิล ขนส่ง และสถานะ
- ความคืบหน้าจริงระหว่างเช็ก เช็กซ้ำเฉพาะที่ไม่สำเร็จ ถ้าเซิร์ฟเวอร์ขอให้รอ (429) จะรอแล้วส่งชุดเดิมให้เอง
- ส่งออก .xlsx ได้เสมอ แม้เช็กไม่สำเร็จหรือยังไม่ได้ตั้งค่าบริการติดตาม
- สามภาษา ไทย (ค่าเริ่มต้น) อังกฤษ จีนตัวย่อ จำภาษาที่เลือกและใช้ร่วมกับหน้าเว็บไซต์
- ตารางบนจอกว้าง รายการกดได้บนมือถือ

## สิ่งที่ต้องมี

| เครื่องมือ | เวอร์ชันที่ใช้ทดสอบ | ใช้ทำอะไร |
| --- | --- | --- |
| Flutter (ผ่าน fvm) | 3.35.4 (Dart 3.9) ตาม `.fvmrc` | พัฒนาและ build ใช้ `fvm flutter` ทุกคำสั่ง |
| Go | 1.26 | รันเซิร์ฟเวอร์ `api-trackbatch` |
| Google Chrome | รุ่นปัจจุบัน | รันแอประหว่างพัฒนาและ E2E |
| Node.js | 22 | E2E และเครื่องมือ PDF (ไม่บังคับ) |
| Python 3 + openpyxl | 3.x | ตรวจไฟล์ Excel ใน E2E และสร้าง fixture (ไม่บังคับ) |

## ติดตั้งและรันบน Windows

ขั้นตอนติดตั้ง Go, Git และ Flutter อยู่ใน README ของ `api-trackbatch` หลังติดตั้งแล้ว ใช้ PowerShell

```powershell
cd trackbatch
fvm flutter pub get
fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
cd ..\api-trackbatch
Copy-Item .env.example .env
go run ./cmd/server
```

เปิด http://localhost:8080/track/

ทำไมต้อง build ด้วยตัวเลือกเหล่านี้

- `--base-href /track/` แอปอยู่ใต้ `/track/`
- `--no-web-resources-cdn` ใช้ CanvasKit จากเซิร์ฟเวอร์เราเอง ไม่โหลดจาก CDN
- `--csp` ให้ทำงานได้ภายใต้ Content-Security-Policy ที่เซิร์ฟเวอร์ตั้ง
- `--pwa-strategy=none` ไม่ใช้ service worker แอปจึงไม่ค้างเวอร์ชันเก่า

### ระหว่างพัฒนา

แอปเรียก API ที่ origin เดียวกับหน้าเว็บ (`/api/meta`, `/api/tracking/check`) ทางที่ตรงกับของจริงที่สุดคือ build แล้วเปิดผ่าน Go ตามข้างบน (รีสตาร์ต Go ไม่จำเป็น แค่ build ใหม่แล้วรีเฟรช)

ถ้าแก้แต่หน้าตาและการนำเข้าไฟล์ ใช้ `flutter run -d chrome` ได้ แต่จะไม่มี API แอปจะแสดงแถบ "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ยังนำเข้าและส่งออกไฟล์ได้" ส่วนการนำเข้าและส่งออกยังใช้ได้

ถ้าไอคอนกลายเป็นกล่องมีกากบาท หรืออ่าน PDF ไม่ได้ (คอนโซลแจ้ง 404 ของ `assets/fonts/MaterialIcons-Regular.otf`, `pdf_bridge.js`, `pdfjs/`, `ocr_bridge.js` หรือ `ocr/`) แปลว่า `build/web` ไม่ครบ มักเกิดเมื่อ build ด้วย Flutter สองเวอร์ชันสลับกันในโปรเจกต์เดียว (เช่น `flutter` ใน PATH กับ `fvm flutter`) ให้รัน `fvm flutter clean` แล้ว build ใหม่ด้วยเวอร์ชันเดียว

## ทดสอบ

```powershell
flutter analyze
flutter test
flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
```

- `flutter test` ใช้ fixture สังเคราะห์ใน `test/fixtures` ทั้งหมด ไม่มีข้อมูลลูกค้าจริง
- ข้อความ PDF ของ fixture เก็บเป็น `.json` คู่กับไฟล์ PDF เพราะ `flutter test` รัน pdf.js ไม่ได้ ถ้าแก้ PDF ให้สร้าง `.json` ใหม่ด้วย `node tool/pdf_text_dump.mjs <ไฟล์.pdf> <ไฟล์.pdf.json>`
- สร้าง fixture Excel ใหม่ด้วย `python tool/make_xlsx_fixtures.py` และ PDF ใหม่ด้วย `node e2e/make_fixtures.mjs` (ต้อง `npm install` ใน `e2e` ก่อน) แล้วสร้าง `.json` ของ PDF ใหม่ตามข้อก่อนหน้า
- `flutter test` รัน OCR ไม่ได้เช่นกัน ผล OCR ของ fixture จึงเก็บเป็น `.ocr.json` คู่กับไฟล์ (`photo_bill.jpg`, `scanned_bill.pdf`, `mixed_bill.pdf`) ผลนี้มาจากตัวอ่านจริงในเบราว์เซอร์ รวมตัวที่อ่านผิด (เช่น `SYNOO11`) ไว้ด้วยเพื่อทดสอบการแก้และการติดป้าย ถ้าแก้ไฟล์หรือ `web/ocr_bridge.js` ให้สร้างใหม่ด้วย `node tool/ocr_dump.mjs <ไฟล์> <ไฟล์>.ocr.json` (ต้อง `npm install` ใน `e2e` ก่อน)
- รูปบิลสังเคราะห์ `photo_bill.jpg` และรูปตัวอย่างในคู่มือ (`../api-trackbatch/internal/web/static/guide/photo-*.jpg`) สร้างด้วย `node e2e/make_photo_fixtures.mjs` (วาดบิลปลอมบน canvas แล้วเอียง ใส่เงา เบลอ และ noise แบบสุ่มคงที่) แล้วสร้าง `.ocr.json` ใหม่ตามข้อก่อนหน้า
- `guide_sample_bill.pdf` และ `guide_sample_orders.xlsx` คือไฟล์ตัวอย่างในหน้าคู่มือ (มีทุกขนส่ง) ถ้าแก้ ให้คัดลอกไปทับ `../api-trackbatch/internal/web/static/samples/sample-bill.pdf` และ `sample-orders.xlsx` ด้วย

### ทดสอบกับบิลจริงโดยไม่เก็บบิลใน repo

วางบิลไว้นอก repo (หรือใน `test/private/` ซึ่งอยู่ใน `.gitignore`) แล้ว

```powershell
node tool/pdf_text_dump.mjs "C:\path\บิล.pdf" "$env:TEMP\bill.json"
$env:TRACKBATCH_REAL_BILL_JSON="$env:TEMP\bill.json"; flutter test test/features/bill_import/real_bill_test.dart
```

`real_bill_test.dart` ตรวจว่าบิล "2315" ได้ 27 เลข (Flash 26, EMS 1) และข้ามแถวกล่อง 2 แถว ถ้าไม่ตั้งตัวแปรนี้ เทสต์จะถูกข้าม ห้ามคัดลอกผลหรือภาพหน้าจอของบิลจริงเข้า repo

### E2E ในเบราว์เซอร์จริง

ชุด E2E build เซิร์ฟเวอร์ Go จาก `../api-trackbatch` เปิด Chrome แบบ headless ผ่าน puppeteer-core แล้วรันกับ mock ของบริการติดตาม (ไม่ใช้คีย์จริง) ต้อง build web ก่อน

```powershell
cd e2e
npm install
node run.mjs
```

ตัวแปรที่ใช้ได้

| ตัวแปร | ความหมาย |
| --- | --- |
| `CHROME_PATH` | path ของ Chrome ถ้าไม่ได้อยู่ที่ตำแหน่งมาตรฐาน |
| `TRACKBATCH_API_DIR` | path ของ repo Go ถ้าไม่ได้อยู่ข้างกัน |
| `TRACKBATCH_REAL_BILL` | path ของบิล PDF จริง เพื่อรันสถานการณ์บิลจริงเพิ่ม |
| `E2E_ONLY` | รันเฉพาะสถานการณ์ที่ชื่อมีข้อความนี้ |

ผลลัพธ์ ภาพหน้าจอ และไฟล์ที่ดาวน์โหลดอยู่ใน `e2e/output` (อยู่ใน `.gitignore`)

สถานการณ์ที่ทดสอบ: 3 ภาษา × มือถือ/เดสก์ท็อป (นำเข้า ตรวจ ส่งออกโดยไม่มีบริการติดตาม), เช็กทั้งหมดพร้อมรายการล้มเหลวบางส่วน เช็กซ้ำ รายละเอียด และลิงก์ขนส่ง, เลขที่ไม่รู้ขนส่งให้ 17TRACK หาเอง (หาเจอและหาไม่เจอ), เกินโควตา, ถูก rate limit แล้วรอเอง, รูปถ่ายจากปุ่มกล้องบนมือถือ หน้าสแกน และไฟล์เสีย (ตรวจด้วยว่าไม่มี IndexedDB ไม่มีคำขอนอกเว็บเรา และตัวอ่านโหลดจาก `/track/ocr/`), ลิงก์ตรงและรีเฟรช `/track/`, ภาษาที่ใช้ร่วมกับหน้าเว็บ, เมนูเว็บไซต์เปิดในแถบเดิมและถามก่อนออกเมื่อมีบิล, แถบยินยอมคุกกี้ (ไม่ยอมรับ/ยอมรับ และหน้าไม่ล้นจอบนมือถือ) และบิลจริง (เมื่อตั้ง `TRACKBATCH_REAL_BILL`) ทุกสถานการณ์ตรวจด้วยว่าไม่มีคำขอโฆษณา ไม่มีเลขพัสดุใน URL และคำขอเช็กมีแค่ `carrier` กับ `trackingNumber`

## โครงสร้าง

```text
lib/
  main.dart               เริ่มแอป (path URL, semantics)
  app/                    ประกอบ dependency และ BlocProvider
  core/
    browser/              เลือกไฟล์ ลากวาง ดาวน์โหลด เปิดลิงก์ จำภาษา (web + stub สำหรับเทสต์)
    carriers/             ขนส่ง รูปแบบเลข ป้ายขนส่งในบิล ลิงก์ทางการ
    l10n/                 ภาษา การจัดรูปวันที่ ชื่อขนส่ง
    theme/                สี ระยะ breakpoint
    xlsx/                 อ่านและเขียน .xlsx
  features/
    bill_import/          อ่าน PDF/Excel เป็นรายการ แก้ ลบ จับคู่คอลัมน์
    tracking/             เรียก API ความคืบหน้า โควตา สถานะบริการ
    results/              รวมผลกับรายการ จัดกลุ่ม ค้นหา กรอง รายละเอียด ลิงก์ขนส่ง
    export/               สร้างไฟล์ .xlsx
    track_page/           หน้า /track/ ที่ประกอบทุกส่วน
  l10n/                   ไฟล์ ARB สามภาษา และโค้ดที่สร้างอัตโนมัติ (generated/)
  shared/widgets/         atoms และ composites ที่ใช้ซ้ำ
web/                      index.html, pdf_bridge.js + pdf.js ที่ฝังไว้ (pdfjs/), ocr_bridge.js + tesseract.js ที่ฝังไว้ (ocr/)
test/                     unit, bloc, widget tests และ fixtures สังเคราะห์
tool/                     สคริปต์สร้าง fixture ดึงข้อความ PDF และบันทึกผล OCR
e2e/                      E2E ด้วย puppeteer-core
```

## ไลบรารีที่ฝังไว้

| ไลบรารี | เวอร์ชัน | ที่อยู่ | สัญญาอนุญาต |
| --- | --- | --- | --- |
| pdf.js | 4.10.38 | `web/pdfjs/` | Apache-2.0 |
| tesseract.js (`tesseract.esm.min.js`, `worker.min.js`) | 7.0.0 | `web/ocr/` | Apache-2.0 (`web/ocr/LICENSE-tesseract.js.md`) |
| tesseract.js-core (`tesseract-core-lstm`, `tesseract-core-simd-lstm` `.js` + `.wasm`) | 7.0.0 | `web/ocr/` | Apache-2.0 (`web/ocr/LICENSE-tesseract.js-core`) |
| ข้อมูลภาษาอังกฤษ `eng.traineddata.gz` (tessdata 4.0.0_best_int) | 4.0.0 | `web/ocr/` | Apache-2.0 |

ไฟล์ใน `web/ocr/` ต้องอยู่โฟลเดอร์เดียวกัน เพราะ core ของ tesseract หาไฟล์ `.wasm` จากที่อยู่ของ `worker.min.js` อัปเดตเวอร์ชันโดยคัดลอกไฟล์ชุดเดิมจาก npm (`tesseract.js/dist/`, `tesseract.js-core/`) แล้วรัน E2E ใหม่

## ความเป็นส่วนตัว (ต้องรักษาไว้เมื่อแก้โค้ด)

- อ่านไฟล์และเก็บข้อมูลจากบิลในหน่วยความจำของหน้าเว็บเท่านั้น ไม่เขียนลง localStorage, IndexedDB หรือคุกกี้ ปิดหรือรีเฟรชหน้าแล้วข้อมูลหาย
- รูปถ่ายและหน้าสแกนอ่านด้วย OCR ในเบราว์เซอร์เท่านั้น (`web/ocr/` จากเซิร์ฟเวอร์เราเอง ไม่ใช้ CDN หรือ OCR บนคลาวด์) ตั้ง `cacheMethod: "none"` จึงไม่มีอะไรลง IndexedDB รูปและผลอ่านอยู่แค่ในหน่วยความจำ
- ส่งไปเซิร์ฟเวอร์แค่ `carrier` และ `trackingNumber`
- ไม่มีสคริปต์โฆษณาหรือ analytics ในแอป ไม่มีข้อมูลพัสดุใน URL ของเว็บเรา
- ห้ามเก็บบิลจริง ชื่อลูกค้า หรือยอด COD ใน repo, เทสต์ หรือ log
