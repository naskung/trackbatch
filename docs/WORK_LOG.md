# บันทึกงาน trackbatch

บันทึกงานย่อย ไฟล์ที่แตะ เหตุผล คำสั่ง ผลจริง ปัญหา และวิธีแก้ งานฝั่ง Go อยู่ใน `../api-trackbatch/docs/WORK_LOG.md`

ทุกงานทำวันที่ 7 ธันวาคม 2569 (2026-12-07) บน macOS (Apple Silicon), Flutter 3.29.0 / Dart 3.7, Node 22, Chrome รุ่นปัจจุบัน ผลทดสอบระหว่างทางของงานช่วงแรกไม่ได้จดแยกรายงาน ผลที่รันจริงครั้งล่าสุดอยู่ในหัวข้อ "ผลการทดสอบล่าสุด"

## 1. ตั้งโปรเจกต์

- ไฟล์: `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`, `web/index.html`, `web/flutter_bootstrap.js`, `assets/fonts/`
- ทำ: flutter_bloc + bloc_concurrency, equatable, http, archive + xml (xlsx), package:web, intl, ฟอนต์ IBM Plex Sans Thai, gen-l10n แบบไม่ใช้ synthetic package
- ปัญหาและการแก้
  - `flutter pub get` ล้มเพราะยังไม่มีโฟลเดอร์ ARB → สร้างไฟล์ ARB ก่อน
  - ไฟล์ `app_zh_Hans.arb` ว่างทำให้เตือนข้อความไม่ได้แปล → ลบทิ้ง ให้ `zh-Hans` ใช้ `app_zh.arb`
  - lint `require_trailing_commas` ขัดกับ formatter ของ Dart 3.7 → เอาออก

## 2. core

- ไฟล์: `lib/core/carriers/*`, `lib/core/xlsx/*`, `lib/core/browser/*`, `lib/core/l10n/*`, `lib/core/theme/app_theme.dart`
- ทำ
  - รูปแบบเลข Flash และ S10 ของไปรษณีย์ไทย, ทำเลขเป็นรูปมาตรฐาน (ตัวเต็มความกว้าง ตัวพิมพ์เล็ก), ป้ายขนส่งในบิลไทย/อังกฤษ/จีน, ลิงก์ทางการที่ตรวจโดเมน
  - อ่าน/เขียน .xlsx เอง: รูปแบบเติมศูนย์, ตัวเลขเกิน 15 หลัก, วันที่, ชื่อชีตไม่ซ้ำ
  - บริการเบราว์เซอร์ผ่าน interface (web + stub) เพื่อทดสอบได้
  - ภาษาจำในคุกกี้ `tb_lang` และ localStorage `trackbatch.lang` วันที่ไทยแสดง พ.ศ.
- ปัญหา: Dart 3.7 ยังไม่มี null-aware elements → ใช้ `.nonNulls`

## 3. widget กลาง

- ไฟล์: `lib/shared/widgets/atoms/*`, `lib/shared/widgets/composites/*`, `docs/SHARED_WIDGETS.md`
- ทำ: `AppButton`, `AppTextField`, `StatusBadge`, `LoadingIndicator`, `ConfirmDialog`, `ErrorBox`, `EmptyState`, `LanguageMenu`

## 4. นำเข้าบิล

- ไฟล์: `web/pdf_bridge.js`, `web/pdfjs/` (pdf.js 4.10.38 + cmaps), `lib/features/bill_import/**`
- ทำ
  - PDF: pdf.js ฝังในแอปและโหลดเมื่อใช้ครั้งแรก ไม่ใช้ eval รวมชิ้นข้อความเป็นบรรทัด แยกรายการตามลำดับ จับคู่เลขกับป้ายขนส่ง ต่อเลขที่ถูกเว้นวรรค นับแถวที่ไม่ใช่พัสดุ แจ้งหน้าที่ไม่มีข้อความหรือเสีย
  - Excel: เลือกชีต แถวหัวตาราง คอลัมน์ (เดาจากหัวตาราง) ขนส่งรายไฟล์เมื่อไม่มีคอลัมน์ขนส่ง ธงเตือนศูนย์นำหน้าและตัวเลขเพี้ยน
  - BLoC: หลายไฟล์ตามลำดับ แก้ ลบ ล้าง ผูกรายการกับไฟล์ หน้า ชีต แถว
- ปัญหาและการแก้
  - แถว "รวม" ใน Excel ไม่ถูกนับเป็นแถวที่ข้าม → ข้ามเฉพาะเซลล์ว่าง เซลล์ที่ไม่มีตัวเลขนับเป็นแถวที่ข้าม
  - เทสต์ตัวเต็มความกว้างพิมพ์ตัวเลขผิดจำนวน → แก้ค่าที่คาดหวัง

## 5. ตรวจกับบิลจริง "2315"

- ไม่ได้เก็บไฟล์หรือข้อความจากบิลจริงใน repo ใช้ผ่านตัวแปร `TRACKBATCH_REAL_BILL_JSON` (unit test) และ `TRACKBATCH_REAL_BILL` (E2E) ที่ชี้ไปนอก repo ไฟล์ข้อความชั่วคราวลบทิ้งหลังรัน
- ผล: 27 เลข (Flash 26, EMS 1) ข้ามแถวกล่อง 2 แถว ไม่มีเลขซ้ำ ไม่มีธงเตือน ตรงกับสเปก
- fixture `test/fixtures/synthetic_bill.pdf` เลียนโครงบิลจริงด้วยข้อมูลสมมติ (มีเลขที่ถูกเว้นวรรค ป้าย KERRY และแถวกล่อง)

## 6. เช็กสถานะ ผลลัพธ์ และลิงก์

- ไฟล์: `lib/features/tracking/**`, `lib/features/results/**`
- ทำ: ดึง `/api/meta`, ส่งคีย์ไม่ซ้ำเป็นชุด ความคืบหน้าจริง เก็บผลเดิมเมื่อรอบใหม่ล้มเหลว หยุดเมื่อเกินโควตา เช็กซ้ำเฉพาะที่ล้มเหลว, กระจายผลกลับทุกแถวทุกบิล, จัดกลุ่มพร้อมจำนวน, ค้นหาและกรอง, รายละเอียดพร้อมไทม์ไลน์, ลิงก์ตรงเฉพาะรูปแบบที่ยืนยันแล้ว ไม่อย่างนั้นคัดลอกเลข + หน้าค้นหาทางการ

## 7. ส่งออก .xlsx

- ไฟล์: `lib/features/export/**`
- ทำ: บิล PDF หนึ่งชีตต่อบิล, ไฟล์ Excel คงคอลัมน์และลำดับเดิมแล้วต่อท้ายคอลัมน์ผล, หัวคอลัมน์จากไฟล์ภาษา, ส่งออกได้แม้ไม่ได้เช็กหรือไม่มี API, เทสต์เปิดไฟล์ที่ส่งออกกลับมาอ่าน

## 8. หน้า /track/

- ไฟล์: `lib/features/track_page/**`, `lib/app/**`, `lib/main.dart`
- ทำ: ประกอบทุกส่วน ตารางบนจอกว้าง รายการบนมือถือ รายละเอียดเป็น dialog/bottom sheet path URL strategy เปิด semantics ให้ screen reader และ E2E
- ปัญหาที่เจอจากการดูภาพหน้าจอ และการแก้
  - ปุ่มเช็กแสดง 0 เมื่อยังไม่ตั้งค่าบริการ → นับรายการที่เช็กได้ทั้งหมดแต่ปิดปุ่ม
  - แสดงโควตาทั้งที่ยังไม่ตั้งค่า → ซ่อน
  - แถบสรุปซ้ำกัน → เหลือแถบเดียว แสดงภาพรวมเมื่อมีมากกว่าหนึ่งบิลหรือดูแบบรวม
  - โซนลากวางใช้ `Flexible` ใน `Column` ที่ไม่จำกัดความสูง → จัดโครงใหม่

## 9. เทสต์ unit, bloc, widget

- ไฟล์: `test/**`, `tool/make_xlsx_fixtures.py`, `tool/pdf_text_dump.mjs`, `e2e/make_fixtures.mjs`
- ปัญหาในเทสต์ widget และการแก้: finder ของ `FilledButton` ไม่ตรงกับ `FilledButton.icon` (ใช้ ancestor `ButtonStyleButton`), รายการใน sliver ที่ยังไม่ render (helper `reveal`/`tapVisible`), hover ต้องรอ 200 ms, tooltip เมนูภาษาเป็นภาษาไทยก่อนเปลี่ยน, ข้อความ KERRY แสดงสองที่

## 10. E2E ในเบราว์เซอร์จริง

- ไฟล์: `e2e/run.mjs`, `e2e/mock_providers.mjs`, `e2e/package.json`
- ทำ: build Go แล้วรันหลายชุดค่า mock ไปรษณีย์ไทยและ 17TRACK ด้วย Node ใช้ puppeteer-core กับ Chrome ในเครื่อง ตรวจไฟล์ที่ดาวน์โหลดด้วย openpyxl ทุกสถานการณ์ตรวจความเป็นส่วนตัว (ไม่มีคำขอโฆษณา ไม่มีเลขใน URL body มีแค่ carrier + trackingNumber)
- ปัญหาและการแก้
  - macOS ไม่มีคำสั่ง `timeout` → เลิกใช้
  - ตัวหา element เลือกกล่องเต็มจอที่มีข้อความตรงกัน → เลือก element ที่เล็กที่สุด
  - แถวบนมือถืออยู่นอกจอ → เลื่อนหาก่อนคลิก
  - ค่าที่คาดหวังของจำนวนเลข Flash ที่ส่งไป mock เขียนผิด (3 → 4)
  - การพิมพ์ในช่องค้นหาครั้งที่ 3 ไม่เข้า เพราะคลิกแล้วโฟกัสไม่ไปที่ช่อง (ครั้งหนึ่งคลิกโดนปุ่ม dropdown) → `typeInto` คลิกที่ `input` จริง ตรวจว่าโฟกัสแล้ว ถ้าไม่ใช่เรียก `focus()` ลบด้วย select-all แล้วตรวจว่าค่าในช่องตรงก่อนไปต่อ ลองได้ 5 ครั้ง

## 11. ไฟล์ตัวอย่างของหน้าคู่มือ

- คัดลอก `test/fixtures/synthetic_bill.pdf` และ `orders_with_carrier.xlsx` ไปเป็นไฟล์ตัวอย่างใน `api-trackbatch` (ข้อมูลสมมติทั้งหมด)

## 12. เก็บกวาด

- ลบคีย์ ARB ที่ไม่ได้ใช้ 7 คีย์ (`languageThai`, `languageEnglish`, `languageChinese`, `columnLatestEvent`, `removeEntryTooltip`, `emptyTitle`, `emptyBody`) แล้วสร้างโค้ดใหม่ด้วย `flutter gen-l10n`
- ลบ widget `_Field` ที่แค่คืน child ใน `excel_mapping_panel.dart`
- เทสต์เมนูภาษาเคยแตะ `Text` ที่อยู่ใต้ `IgnorePointer` ของ `CheckedPopupMenuItem` ทำให้ flutter_test เตือน hit-test → แตะที่ `PopupMenuItem` แทน คำเตือนหายไป
- ตรวจคอมเมนต์ใน Dart, Go, HTML, CSS, JS และ Python ที่เขียนเอง: ไม่พบ (ยกเว้นไฟล์ที่สร้างอัตโนมัติใน `lib/l10n/generated/` และ pdf.js ที่นำมาฝัง)

## 13. รอเมื่อถูก rate limit

- ไฟล์: `lib/features/tracking/bloc/tracking_check_bloc.dart`, `test/features/tracking/tracking_check_bloc_test.dart`, `e2e/run.mjs`
- เหตุผล: แอปส่งชุดละ 10 เลข ค่าเริ่มต้นของ Go ให้ส่งติดกันได้ 10 คำขอแล้ว 30 ต่อนาที บิลที่มีเกินประมาณ 100 เลขและเลขอยู่ในแคช (ตอบเร็ว) จะโดน 429 ที่คำขอที่ 11 แล้วรายการที่เหลือทั้งหมดถูกทำเครื่องหมายว่าล้มเหลว
- ทำ: เมื่อได้ 429 พร้อม `Retry-After` ไม่เกิน 60 วินาที รอแล้วส่งชุดเดิมซ้ำ สูงสุด 3 ครั้ง ถ้าไม่มี `Retry-After` หรือนานกว่านั้น หยุดและแสดงแถบเหมือนเดิม ฟังก์ชันรอฉีดเข้ามาได้ เทสต์จึงไม่ต้องรอจริง
- เทสต์ใหม่: `waits for Retry-After and resends the same batch when rate limited`, `does not wait when the server asks for a long pause` และ E2E `rate-limited checks wait for Retry-After and finish every batch` (เซิร์ฟเวอร์ตั้ง 20 คำขอ/นาที burst 1 ชุดละ 2 เลข: เห็น 429 จริง แล้ว 3 ชุดสำเร็จครบ ไม่มีแถบ rate limit)
- ปัญหา: รัน E2E ครั้งแรกแล้วไม่ผ่าน (`200,429`) เพราะยังไม่ได้ build web ใหม่ หลัง build ใหม่ผ่าน

## 14. ตรวจข้อมูลบิลจริงใน repo

- วิธี: ดึงเลขพัสดุจากบิลจริงลงไฟล์ชั่วคราวนอก repo แล้วค้นในทั้งสอง repo (ไม่รวม `node_modules`, `.dart_tool`, `.git`) เสร็จแล้วลบไฟล์ชั่วคราว
- พบ: เลขพัสดุจริง 2 เลขใน `test/core/carriers/carrier_test.dart` (ใช้เป็นตัวอย่างรูปแบบเลข)
- แก้: เปลี่ยนเป็นเลขสมมติ `TH10009SYN0009` และ `RR000000009TH` ค้นซ้ำแล้วไม่พบ repo ยังไม่มี commit จึงไม่มีในประวัติ git
- สถานการณ์ E2E บิลจริงไม่บันทึกภาพหน้าจอหรือไฟล์ดาวน์โหลด ลบภาพ debug เก่าใน `e2e/output` แล้ว

## 15. เอกสารและ skill

- ไฟล์: `README.md`, `CLAUDE.md`, `docs/ARCHITECTURE.md`, `docs/I18N.md`, `docs/SHARED_WIDGETS.md`, `docs/WORK_LOG.md`, `.claude/skills/flutter-feature/SKILL.md`
- ตรวจกับโค้ดแล้วแก้จุดที่ร่างผิด: ข้อความแถบเมื่อไม่มี API, ชื่อคีย์ของ dialog ล้างทั้งหมด, ลายเซ็นของ `buildResultRows`/`uniqueKeys`, ตารางการใช้ widget กลาง

## 16. รองรับทุกขนส่ง

- ที่มา: ผู้ใช้ต้องการให้เช็กได้ทุกขนส่ง ไม่ใช่แค่ไปรษณีย์ไทยกับ Flash
- ไฟล์: `lib/core/carriers/{carrier,carrier_catalog,carrier_label,tracking_number}.dart`, `lib/core/l10n/carrier_names.dart`, `lib/features/bill_import/{domain,data,bloc,widgets}`, `lib/features/results/{domain,bloc,widgets}`, `lib/features/tracking/domain/{tracking_result,shipment_status}.dart`, `lib/features/export/data/`, `lib/features/track_page/track_page.dart`, ARB ทั้งสามไฟล์, เทสต์ที่เกี่ยวข้อง, `e2e/mock_providers.mjs`, `e2e/run.mjs`, `README.md`, `docs/ARCHITECTURE.md`
- ทำ
  - `Carrier` เพิ่ม `kex`, `jt`, `spx`, `lex`, `ninjaVan`, `best`, `nim`, `other` ให้ตรงกับ `internal/carrier/carrier.go` ขนส่งใหม่มีแค่หน้าค้นหาทางการ ไม่มีลิงก์ตรง เพราะยังไม่ได้ยืนยันรูปแบบลิงก์ `other` ไม่มีลิงก์เลย
  - ป้ายในบิลและคอลัมน์ Excel จับคู่ได้ทุกขนส่ง ป้ายนอกรายการ (DHL, SCG ฯลฯ) และเลขที่ไม่รู้ขนส่งเป็น `other` ("ให้ระบบหาขนส่ง") จึงไม่มีรายการที่ติด "ไม่รู้ขนส่ง/ขนส่งไม่รองรับ" อีก (ลบ `EntryIssue.unknownCarrier` และ `unsupportedCarrier`)
  - เลิกเดาว่าเลข `TH...` ที่ไม่มีป้ายเป็น Flash เพราะ SPX ก็ใช้เลขขึ้นต้น `TH` เลขแบบนี้เป็น `other` แล้วให้ 17TRACK หาขนส่ง ส่วน S10 ที่ลงท้าย `TH` ยังเดาเป็นไปรษณีย์ไทย
  - รายการ PDF ที่มีป้ายแต่ไม่มีเลขรูปแบบ S10/`TH...` ใช้ `isLabelledCandidate` (8–30 ตัว ตัวเลข ≥ 4 ตัว ไม่ใช่เบอร์โทร)
  - `TrackingResult.detectedCarrier` อ่านจาก API `ResultRow.carrier` ใช้ขนส่งที่หาเจอในตาราง รายละเอียด ลิงก์ ตัวกรอง และไฟล์ส่งออก ข้อผิดพลาด `carrier_not_detected` มีข้อความทั้งสามภาษา
  - ตัวกรองขนส่งแสดงเฉพาะขนส่งที่อยู่ในผล ช่องเลือกขนส่งในหน้าต่างแก้ไขและ Excel แสดงทุกขนส่ง
  - ARB: เพิ่ม `carrierKex`, `carrierJt`, `carrierSpx`, `carrierLex`, `carrierNinjaVan`, `carrierBest`, `carrierNim`, `carrierOther`, `carrierOtherWithLabel`, `errorCarrierNotDetected` ลบ `carrierUnknown`, `carrierUnsupported`, `issueUnknownCarrier`, `issueUnsupportedCarrier` แก้ข้อความ `carrierLinksUnavailable`
  - E2E: mock 17TRACK หาขนส่งเองเมื่อไม่ได้ส่ง `carrier` (เลข `TH...` → Flash, อื่น ๆ → J&T, เลขที่มี `0011` → `-18019903`) เพิ่มสถานการณ์ "rows without a carrier are detected by the tracking service" และตรวจว่าเลข KEX ส่งไปพร้อมรหัส 101405
- ปัญหาและการแก้
  - ตรวจก่อนว่าบิลจริง "2315" มีป้าย FLASH ทุกรายการ (นับจาก dump ชั่วคราวนอก repo ได้ FLASH 26, EMS 1) จึงเลิกเดา Flash จากรูปแบบเลขได้โดยผลบิลจริงไม่เปลี่ยน
  - ตัวเลขในเทสต์เปลี่ยนตามจริง: KERRY ในบิลสังเคราะห์และ Excel เช็กได้แล้ว จำนวนที่เช็กใน widget test และ E2E จาก 8 เป็น 10 และจาก 5 เป็น 6 เทสต์โควตาจึงเหลือรายการล้มเหลว 3 แทน 2
  - เทสต์ส่งออกเดิมคาดว่าแถว KERRY "Needs review" เปลี่ยนเป็น "Delivered" ตามพฤติกรรมใหม่

## 17. เปลี่ยน import ใน lib เป็น package

- ที่มา: ผู้ใช้ต้องการให้ import แบบ `package:trackbatch/...` แทน `'../../...'`
- ไฟล์: `analysis_options.yaml` และ 70 ไฟล์ใน `lib/` (ไม่รวม `lib/l10n/generated/`)
- ทำ
  - เพิ่ม lint `always_use_package_imports` แล้วรัน `dart fix --apply` (306 จุดใน 69 ไฟล์) ซึ่งแปลง import และเรียงใหม่ตาม `directives_ordering`
  - lint ไม่ตรวจ `export` จึงแปลง export เองด้วยสคริปต์ชั่วคราวนอก repo รวม conditional export ใน `browser_services_factory.dart` และ `pdf_text_extractor.dart` และลบบรรทัดว่างที่ค้างระหว่าง import กลุ่ม `package:`
  - เทสต์ยัง import `test/helpers/...` แบบ relative เพราะโฟลเดอร์ `test/` ไม่มี package URI
- ผล: `flutter analyze` No issues found, `flutter test` +70 ~1 All tests passed, `flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` ✓ Built build/web ไม่ได้รัน E2E เพราะไม่ได้เปลี่ยนพฤติกรรม

## 18. เมนูเว็บไซต์เปิดในแถบเดิม

- ที่มา: ผู้ใช้ไม่อยากให้เมนูในหน้า `/track/` เปิดแถบใหม่
- ไฟล์: `lib/core/browser/{browser_services,browser_services_web,browser_services_stub}.dart`, `lib/features/track_page/track_page.dart`, ARB ทั้งสามไฟล์, `test/helpers/fakes.dart`, `test/widgets/track_page_test.dart`, `e2e/run.mjs`, `docs/ARCHITECTURE.md`
- ทำ
  - `LinkOpener` เพิ่ม `navigate` (`window.location.assign`) เมนูหน้าแรก วิธีใช้ และความเป็นส่วนตัวใช้ `navigate` แทน `openInNewTab`
  - ถ้ามีไฟล์ที่นำเข้าแล้วหรือกำลังอ่านไฟล์ แสดง `ConfirmDialog` ก่อนออก ข้อความใหม่ `leavePageConfirmTitle`, `leavePageConfirmBody`, `leavePageButton` ทั้งสามภาษา (176 คีย์ต่อไฟล์)
  - ลิงก์เว็บขนส่งยังเปิดแถบใหม่เหมือนเดิม
  - widget test ใหม่ (mobile และ desktop): ยังไม่มีไฟล์ → ไปหน้าเดิมทันที, มีไฟล์ → ถาม, ยกเลิกแล้วอยู่ต่อ, ยืนยันแล้วไป `/privacy` และไม่มีการเปิดแถบใหม่
  - E2E ใหม่ "site menu opens pages in the same tab and asks before leaving loaded bills" ตรวจ URL และจำนวนแถบใน Chrome จริง
- ปัญหาและการแก้
  - E2E รอบแรกผ่าน 2/14 เพราะ `build/web` ไม่ครบ (ไม่มี `pdf_bridge.js` และไฟล์ pdf.js จึงได้ 404) น่าจะมีอย่างอื่นเขียนโฟลเดอร์ build พร้อมกันระหว่างที่ผู้ใช้อัปเดต Flutter build ใหม่แล้วไฟล์ครบ
- ผล: `flutter analyze` No issues found, `flutter test` +72 ~1 All tests passed, `flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` ✓ Built build/web, `TRACKBATCH_REAL_BILL=<path นอก repo> node run.mjs` 15/15 scenarios passed แล้วลบ `e2e/output/configured.db` ที่มีเลขจากบิลจริง

## 19. ไอคอนเป็นกากบาท: build/web ไม่ครบเพราะใช้ Flutter สองเวอร์ชัน

- อาการ: เปิด http://localhost:8080/track/ แล้วไอคอนทุกตัวเป็นกล่องมีกากบาท `assets/fonts/MaterialIcons-Regular.otf` ได้ 404
- สาเหตุ: `build/web` ไม่มี `assets/fonts`, `FontManifest.json`, `pdf_bridge.js` และไฟล์ pdf.js เพราะโปรเจกต์ถูก build สลับกันระหว่าง `flutter` 3.29.0 ใน PATH กับ fvm `stable` 3.35.4 (`.dart_tool/package_config.json` ชี้ไป `~/fvm/versions/stable`) cache ใน `.dart_tool/flutter_build` ปนกัน Flutter จึงข้ามการคัดลอกไฟล์บางส่วน
- แก้: `~/fvm/versions/stable/bin/flutter clean` แล้ว build ใหม่ด้วย 3.35.4 เวอร์ชันเดียว เพิ่มวิธีแก้ใน README หัวข้อ "ระหว่างพัฒนา"
- ผล
  - build: `✓ Built build/web` มี `assets/fonts/MaterialIcons-Regular.otf`, `pdf_bridge.js`, `pdfjs/pdf.min.mjs` ครบ เซิร์ฟเวอร์ตอบฟอนต์ 200 (10556 ไบต์)
  - ภาพหน้าจอ 1280 px และ 390 px ใน Chrome headless ไอคอนแสดงถูกต้อง (เก็บไว้นอก repo)
  - E2E: `TRACKBATCH_REAL_BILL=<path นอก repo> node run.mjs` 15/15 scenarios passed แล้วลบ `e2e/output/configured.db` รอบแรกหลัง build ล้ม 0/15 ด้วย `net::ERR_CONNECTION_REFUSED` (เซิร์ฟเวอร์ทดสอบเริ่มไม่ทัน) รันซ้ำอีกสองรอบผ่าน 14/14 และ 15/15
  - ทดสอบในสำเนานอก repo ด้วย 3.35.4: `flutter test` +72 ~1 All tests passed, `flutter analyze` มี info 9 จุด (`DropdownButtonFormField.value` deprecated ให้ใช้ `initialValue`) และ `l10n.yaml` เตือนว่า `synthetic-package` ไม่มีผลแล้ว
- ค้าง: ยังไม่ได้ปักเวอร์ชันด้วย `.fvmrc` ยังไม่ได้แก้ 9 จุดที่ deprecated และ `l10n.yaml` `pubspec.lock` เปลี่ยนตาม `pub get` ของ 3.35.4 CLAUDE.md ยังเขียนว่า Flutter 3.29.0

## 20. ไฟล์ตัวอย่างทุกขนส่ง และภาษาตามการยินยอมคุกกี้

- ที่มา: คู่มือใหม่ที่บอกทุกขนส่ง และแถบยินยอมคุกกี้ในหน้าเว็บ (รายละเอียดฝั่ง Go อยู่ใน WORK_LOG ข้อ 14 ของ `api-trackbatch`)
- ไฟล์: `lib/core/browser/browser_services_web.dart`, `e2e/make_fixtures.mjs`, `tool/make_xlsx_fixtures.py`, `test/fixtures/guide_sample_{bill.pdf,bill.pdf.json,orders.xlsx}`, `test/features/bill_import/{bill_pdf_parser_test,excel_import_test}.dart`, `e2e/run.mjs`, `README.md`, `docs/ARCHITECTURE.md`
- ทำ
  - `LanguagePreference` ของเว็บอ่านคุกกี้ `tb_consent`: ยินยอมแล้วเก็บ localStorage + คุกกี้ 1 ปี ไม่อย่างนั้นลบ localStorage และใช้ session cookie
  - fixture ใหม่ (ข้อมูลสมมติ) มี Flash, ไปรษณีย์ไทย, KEX, J&T, SPX, LEX, Ninja Van, BEST, Nim, ขนส่งอื่น และแถวกล่อง สร้างในโฟลเดอร์ชั่วคราวแล้วคัดลอกเฉพาะไฟล์ใหม่ เพื่อไม่ให้ fixture เดิมเปลี่ยน เทสต์ใหม่ตรวจขนส่งทุกแถวและไม่มีธงเตือน
  - E2E ใหม่ "cookie consent: decline keeps the language for the session only, accept remembers it" (มือถือและเดสก์ท็อป ตรวจคุกกี้ localStorage หน้าไม่ล้นแนวนอน และแถบติดขอบล่างของจอเมื่อเลื่อนหน้า หลังแก้ CSS ค้างแคชใน WORK_LOG ข้อ 15 ของ `api-trackbatch`)
- ปัญหาและการแก้
  - `node e2e/make_fixtures.mjs` สร้าง PDF เดิมใหม่ทั้งหมด → `git checkout` คืน `synthetic_bill.pdf`, `scanned_bill.pdf`, `mixed_bill.pdf` ซึ่งไม่ได้แก้มาก่อน
  - `python3 -I` มองไม่เห็น openpyxl ที่ติดตั้งแบบ user → รันสคริปต์ของโปรเจกต์โดยไม่ใช้ `-I`
- ผล (Flutter 3.35.4 จาก fvm): `flutter test` +74 ~1 All tests passed, `flutter analyze` มีเฉพาะ info 9 จุดเรื่อง `DropdownButtonFormField.value` (ดูข้อ 19), `flutter build web ...` ✓ Built build/web, `TRACKBATCH_REAL_BILL=<path นอก repo> node run.mjs` 16/16 scenarios passed แล้วลบ `e2e/output/configured.db`

## 21. ใช้ Flutter 3.35.4 ผ่าน fvm

- ที่มา: ผู้ใช้เลือก 3.35.4 ตามที่แนะนำ ผู้ใช้ย้าย `.fvmrc` จาก `e2e/` มาไว้ที่ `trackbatch/` และรัน `fvm use 3.35.4` เองแล้ว (`.fvmrc`, `.vscode/settings.json` ชี้ `.fvm/versions/3.35.4`, `.gitignore` เพิ่ม `.fvm/`)
- ทำ: เปลี่ยน `value:` เป็น `initialValue:` ของ `DropdownButtonFormField` 9 จุด (`edit_entry_dialog.dart`, `excel_mapping_panel.dart`, `results_toolbar.dart`) ตรวจซอร์ส 3.35.4 แล้วว่า `didUpdateWidget` เรียก `setValue` เมื่อ `initialValue` เปลี่ยน พฤติกรรมเลยเหมือนเดิม, ลบ `synthetic-package` จาก `l10n.yaml` (gen-l10n เตือนว่าไม่มีผลแล้ว), เพิ่ม `flutter: ">=3.35.0"` ใน `pubspec.yaml` โดยคง `sdk: ^3.7.0-0` ไว้ไม่ให้สไตล์ `dart format` เปลี่ยนทั้ง repo, แก้ CLAUDE.md และ README ให้ใช้ `fvm flutter`
- ผล: `fvm flutter --version` → 3.35.4 / Dart 3.9.2, `fvm flutter analyze` → No issues found! (เดิม 9 infos), `fvm flutter gen-l10n` ไม่เปลี่ยนไฟล์ generated

## 22. สัญญาณออนไลน์จากแอป

- ที่มา: ตัวนับคนออนไลน์และยอดผู้เข้าชม (ฝั่ง Go ดู WORK_LOG ของ `api-trackbatch` ข้อ 17) ผู้ใช้เลือกให้นับคนที่เปิดแอปด้วย
- ทำ: `PresenceReporter` (`lib/features/presence/data/presence_reporter.dart`) ใช้ `http.Client` เดียวกับ `HttpTrackingRepository`, `AppDependencies.presence` (ไม่บังคับ เทสต์ไม่ต้องส่ง), `main.dart` เริ่มส่งสัญญาณ, E2E เพิ่มการตรวจใน `assertPrivacy` ว่าสัญญาณเป็น POST ไม่มี body และ scenario "visitor counter" (เซิร์ฟเวอร์ใหม่ฐานข้อมูลว่าง: footer ต้องเปลี่ยนเป็น 1 คนหลัง JS ส่งสัญญาณ, แอปส่งสัญญาณ, เข้าทั้งหน้าเว็บและแอปจาก IP เดียวยังนับ 1 คน, มือถือไม่ล้น)
- เทสต์ใหม่: `test/features/presence/presence_reporter_test.dart` 3 ข้อ (ส่งทันทีและทุกนาทีจนหยุด, ไม่ส่งเมื่อแท็บซ่อนผ่าน `handleAppLifecycleStateChanged`, เครือข่ายล่มไม่ throw)
- ผล: `fvm flutter analyze` → No issues found!, `fvm flutter test` → +77 ~1 All tests passed!, `fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` → ✓ Built build/web (มี `pdfjs/`, `pdf_bridge.js`, `assets/fonts/`), `node run.mjs` → 16/16 scenarios passed (ไม่รวมบิลจริง เพราะไม่ได้ตั้ง `TRACKBATCH_REAL_BILL`)

## 23. อ่านรูปถ่ายบิลและหน้าสแกนในเบราว์เซอร์ (OCR)

- ที่มา: ผู้ใช้ถามว่าจะรองรับรูปถ่ายบิลไหม และอยากมีตัวอย่างวิธีถ่าย เลือกแบบที่แนะนำ: OCR ในเบราว์เซอร์ (รูปไม่ออกจากเครื่อง) พร้อมเคล็ดลับและรูปตัวอย่างในคู่มือ
- ตัดสินใจ
  - ใช้ tesseract.js 7.0.0 + tesseract.js-core 7.0.0 (Apache-2.0) ฝังใน `web/ocr/` ไม่ใช้ CDN ไม่ใช้ OCR บนคลาวด์ `cacheMethod: "none"` จึงไม่เขียน IndexedDB
  - ภาษา `eng` อย่างเดียว: ลอง `eng+tha` กับรูปทดสอบแล้วเลข S10 เพี้ยนมากกว่า (อ่าน `EF` ปนตัวไทย) ป้ายขนส่งภาษาไทยในรูปจึงไม่ถูกอ่าน
  - หมุนรูปเอียงเองด้วย projection profile (−15°..15°) และใช้ Sauvola threshold เพื่อทนเงา ต้นแบบในเบราว์เซอร์อ่านเลขถูก 8/10 ทุกแบบที่ลอง (ตรง เอียง เงา เบลอเล็กน้อย) ที่ผิดคือ O/0 และ S/5 ในเลข `TH...` ซึ่งติดธงให้ผู้ใช้ตรวจ
  - เลข S10 แก้ตัวคล้ายได้ด้วยเลขตรวจสอบ UPU เลขอื่นไม่เดาแก้ แต่ติด `EntryFlag.photoUncertain` และแสดงภาพส่วนที่อ่านพร้อมขีดเส้นใต้ตัวที่ควรตรวจ
  - หน้าสแกนใน PDF วาดด้วย pdf.js แล้วอ่านแบบเดียวกัน สูงสุด 20 หน้าต่อไฟล์ เพื่อไม่ให้เบราว์เซอร์ค้างนาน
  - ถ่ายบิลยาวหลายรูปได้ เลขที่ซ้ำกับรูปก่อนหน้าถูกข้ามและแจ้งจำนวน
- ทำ
  - `web/ocr_bridge.js` (ถอดรูปตาม EXIF, หาความเอียง, หมุน, ปรับขนาด, OCR, ภาพแสดงผล JPEG 1,600 px), `web/ocr/` (ไฟล์ของ tesseract + สัญญาอนุญาต), `web/pdf_bridge.js` เพิ่ม `renderPage`
  - `lib/features/bill_import/data/ocr/` (`ocr_page.dart`, `ocr_engine*.dart`, `ocr_reading.dart`), `domain/page_image.dart`, `TextRegion`/`ParsedParcel.region`/`EntryFlag.photoUncertain`, `ParcelEntry.region`/`EntryIssue.photoUncertain`, `SourceKind.image`, `BillSource.pageImages`/`duplicatesSkipped`/`imageOfPage`, notice ใหม่ 5 แบบ, `BillFileReader` (`imageTypes`, `maxOcrPages`, `_readImage`, `_readScannedPages`), `BillImportBloc._withoutEarlierPhotos`
  - UI: ปุ่ม "ถ่ายรูปบิล" บนมือถือ (`FilePicker.pickFiles(camera: true)` → `capture="environment"`), ไอคอนและบรรทัด "อ่านจากภาพ n หน้า"/"ข้ามเลขที่ซ้ำ" ใน `SourceCard`, `PhotoSnippet` (shared composite) + `EntryPhoto` ในรายละเอียดและหน้าต่างแก้เลข, ข้อความเตือน `issuePhotoUncertain`, ส่งออกรูปเหมือนบิล PDF
  - ข้อความใหม่ 12 คีย์ แก้ 6 คีย์ ทั้งสามภาษา (`dropZoneTitle`, `privacyNote` ฯลฯ บอกว่ารับรูปและอ่านในเครื่อง)
  - fixture สังเคราะห์: `e2e/make_photo_fixtures.mjs` สร้าง `test/fixtures/photo_bill.jpg` (บิลปลอม เอียง 3° มีเงา เบลอ noise) และรูปตัวอย่างในคู่มือของ Go, `tool/ocr_dump.mjs` บันทึกผล OCR จริงเป็น `photo_bill.jpg.ocr.json`, `scanned_bill.pdf.ocr.json`, `mixed_bill.pdf.ocr.json`
- เทสต์ใหม่: `ocr_reading_test.dart` 6 ข้อ (เลขตรวจสอบ, แก้ตัวคล้ายเฉพาะ S10, `fixLine`, ความไม่แน่ใจ, กรอบและธง, fixture รูปจริง), `photo_import_test.dart` 8 ข้อ (ชนิดไฟล์, อ่านรูป, notice ของรูป, หน้าสแกน, อ่านเฉพาะหน้าที่ไม่มีข้อความ, ไม่มีตัวอ่าน, จำกัดหน้า, ข้ามเลขซ้ำและแก้เลขแล้วกรอบยังอยู่), widget test "a bill photo is read on the device and shown in the details" และไม่มีปุ่มกล้องบนเดสก์ท็อป
- E2E: แทนสถานการณ์ไฟล์สแกนเดิมด้วย "photos and scanned pages are read in the browser; unreadable files are reported" อัปโหลดรูปผ่านปุ่มกล้องบนมือถือ PDF สแกน PDF ผสม ไฟล์ Excel เสีย และรูปเสีย ตรวจข้อความ ภาพในรายละเอียด ไม่มี IndexedDB ไม่มีคำขอออกนอกเว็บเรา (ยกเว้นฟอนต์) POST ไปแค่ `/api/` และโหลด `eng.traineddata.gz` จาก `/track/ocr/` ไม่มี CSP error
- ปัญหาที่เจอและแก้
  - `tool/ocr_dump.mjs` ค้าง (protocol timeout) เมื่อใช้ request interception ของ puppeteer กับ `mixed_bill.pdf` เปลี่ยนเป็นเสิร์ฟ `web/` ด้วย `node:http` บน 127.0.0.1
  - `EFO00000009TH` ในไฟล์สแกนไม่ถูกแก้เพราะเลขตรวจสอบไม่ผ่าน เปลี่ยน `coerceS10` ให้คืนรูปแบบ S10 เสมอแล้วติดธงไม่แน่ใจ
  - `PhotoSnippet` ใช้ `LayoutBuilder` แล้วพังใน `AlertDialog` (IntrinsicWidth) เขียนใหม่ด้วย `ConstrainedBox` + `AspectRatio` + `FittedBox`
  - E2E รอข้อความเลขในรายการที่ยังไม่ถูกสร้าง semantics (list แบบ lazy) เปลี่ยนเป็นรอจำนวนในปุ่มเช็กทั้งหมด
- ภาพหน้าจอที่ตรวจ (ข้อมูลสังเคราะห์ อยู่ใน `e2e/output/` ไม่เข้า repo): รายละเอียดรูปบนมือถือ (กรอบรอบเลข), รายการไม่แน่ใจ (ขีดเส้นใต้ S, O, O พร้อมคำอธิบาย), ปุ่มกล้องใน drop zone
- ข้อจำกัด: อ่านเฉพาะตัวละติน, เลข `TH...` แก้ O/0 S/5 เองไม่ได้, รูปที่หมุน 90° โดยไม่มี EXIF ยังไม่หมุนให้, ไม่รับ `.heic`, ครั้งแรกโหลดตัวอ่านประมาณ 6 MB (`build/web/ocr` 8.6 MB รวม core สองแบบ ผู้ใช้โหลดแค่แบบเดียว)
- ผล: ดู "ผลการทดสอบล่าสุด" ข้างล่าง

## 24. ลิงก์เว็บขนส่งพร้อมเลขพัสดุครบทุกเจ้า

- ที่มา: เปิดใช้ฟรีก่อนโดยให้ขนส่งเอกชนกดไปเว็บขนส่ง ผู้ใช้ไม่อยากให้ต้องคัดลอกเลขไปวางเอง (ฝั่ง Go และวิธียืนยันดู WORK_LOG ของ `api-trackbatch` ข้อ 21 และ `../api-trackbatch/docs/PROVIDERS.md`)
- ทำ: `CarrierCatalog` เพิ่ม `directUrlTemplate` ของ KEX (`?track=`), J&T (`?waybillNo=`), SPX (`track?<เลข>`), LEX (`?references=`), Ninja Van (`?id=`), BEST (`?bills=`), Nim (`?h_i=`) ปุ่มในรายละเอียดจึงเป็น "เปิดเว็บขนส่ง" พร้อมเลขทุกขนส่งที่รู้จัก ข้อความ `noDirectLinkHint` เหลือใช้เฉพาะเมื่อเลขไม่ตรงรูปแบบของขนส่งที่เลือก (เช่นเลือก Flash แต่เลขไม่ขึ้นต้น TH)
- เทสต์: `carrier_test.dart` ตรวจลิงก์ที่คาดของทุกขนส่ง widget test ของ KEX เปิด `https://th.kex-express.com/th/track/?track=KEXSYN000000001`
- ผล: `fvm flutter analyze` → No issues found!, `fvm flutter test` → +92 ~1 All tests passed!, `fvm flutter build web ...` → ✓ Built build/web, `node e2e/run.mjs` → 16/16 scenarios passed (ไม่รวมบิลจริง)

## 25. ขนส่งเอกชน: เปิดเว็บขนส่งฟรี หรือเช็กในเว็บตามโควตา (ผู้ใช้เลือกเอง)

- ที่มา: ผู้ใช้อยากให้เว็บใช้ฟรีโดยไม่ขาดทุนและยังไม่ทำระบบสมาชิก แต่บางคนอยากเช็กขนส่งเอกชนในเว็บเลย เลือกแบบ "ผู้ใช้เลือกเอง" และขอให้ "กดเลือกหรือเช็คทั้งหมดก็ได้" ฝั่ง Go (งบรายเดือนแบ่งเป็นรายวัน เพดานรายคน คืนโควตาเลขที่ 17TRACK ไม่คิดเงิน) ดู WORK_LOG ของ `api-trackbatch` ข้อ 22
- ทำ
  - `ServiceInfo` อ่าน `carriers[].metered` เป็น `meteredCarriers` เพิ่ม `canCheckFree`, `canCheckMetered`, `optionFor` → `CheckOption` `QuotaInfo` อ่าน `quota.metered` เป็น `MeteredQuota` (`meteredAvailable`)
  - `ResultRow.pending` (ยังไม่เช็กหรือไม่สำเร็จ) และ `uniqueKeys(..., onlyPending: true)`
  - `TrackPage`: "เช็กสถานะทั้งหมด" และ "เช็กซ้ำเฉพาะที่ไม่สำเร็จ" ส่งเฉพาะขนส่งฟรี ปุ่ม "เช็กในเว็บ N เลข" ส่งเลขที่ pending ของขนส่งที่คิดเงินไม่เกิน `available` ปุ่มรายแถวส่งเลขเดียว (`batchSize: 1`)
  - `CheckActionsBar`: ส่วน `_MeteredSection` (จำนวนเลขขนส่งเอกชน คำอธิบาย ปุ่ม และ "วันนี้เช็กในเว็บได้อีก N เลข" หรือ "ครบโควตาแล้ว") ซ่อนปุ่มเช็กทั้งหมดเมื่อไม่มีขนส่งฟรีให้เช็ก
  - `ParcelDetailView`: ปุ่ม "เช็กในเว็บ" พร้อมบอกโควตาที่เหลือ ข้อความ "ยังไม่ได้เช็ก" ตามทางที่เช็กได้ (เช็กทั้งหมด / เช็กในเว็บ / ครบโควตา / ยังเช็กในเว็บนี้ไม่ได้ ให้เปิดเว็บขนส่ง) `ResultTableRow` เพิ่มไอคอน "เช็กในเว็บ" ข้างไอคอนเปิดเว็บขนส่ง (ช่องท้ายกว้าง 80 px ปุ่มละ 40 px)
  - ข้อความใหม่ 9 คีย์ทั้งสามภาษา แก้ `trackingPartiallyConfigured` (เดิม "ยังไม่ได้ตั้งค่าบริการติดตามสำหรับ …" ฟังเหมือนเว็บเสีย ตอนนี้บอกให้กดเปิดเว็บขนส่งที่เปิดพร้อมเลข) และ `blockingQuotaExceeded` (บอกทางเปิดเว็บขนส่ง)
- เทสต์
  - unit: อ่าน `metered` และ `quota.metered` จาก `/api/meta`, `optionFor` ทุกกรณี, quota ที่ไม่มี `metered`, `onlyPending`
  - widget (มือถือและเดสก์ท็อป): เช็กทั้งหมดส่งแค่ไปรษณีย์ไทย 2 เลข, รายแถว KEX จากรายละเอียด, ปุ่มรวมส่ง 2 เลขตามโควตา, โควตาหมดแล้วไม่มีปุ่ม/ไอคอนเช็กในเว็บ และเปิดเว็บขนส่งพร้อมเลขได้ `FakeTrackingRepository` จำลอง `meteredAvailable` และตอบ `quota_exceeded` เมื่อเกิน
  - E2E: mock 17TRACK จำการลงทะเบียน (เลขที่ยังไม่ลงทะเบียนตอบ `-18019902` จน `/register`) และนับ `calls.seventeen` เฉพาะครั้งที่ตอบข้อมูล แก้สถานการณ์เดิมให้ใช้ปุ่มใหม่ เพิ่มสถานการณ์ "private carriers" บนเซิร์ฟเวอร์ `METERED_CLIENT_DAILY_LOOKUP_LIMIT=3` ใช้ `guide_sample_bill.pdf` (ไม่ซ้ำกับเลขที่ mock เคยลงทะเบียน): เช็กรายแถว 1 + ปุ่มรวม 2 แล้วโควตาหมด ไม่มีปุ่มเช็กในเว็บ เปิด BEST พร้อมเลข และ `/api/meta` ตอบ `clientUsedToday: 3, available: 0` สถานการณ์โควตาเดิมเปลี่ยนเป็น `CLIENT_DAILY_LOOKUP_LIMIT=1`
- ไฟล์: `lib/features/tracking/domain/service_info.dart`, `lib/features/tracking/widgets/check_actions_bar.dart`, `lib/features/results/domain/{result_row.dart,result_selectors.dart}`, `lib/features/results/widgets/{parcel_detail_view.dart,result_row_views.dart}`, `lib/features/track_page/track_page.dart`, `lib/l10n/app_{th,en,zh}.arb`, `test/helpers/fakes.dart`, `test/widgets/track_page_test.dart`, `test/features/{results/result_selectors_test.dart,tracking/http_tracking_repository_test.dart}`, `e2e/{run.mjs,mock_providers.mjs}`, `README.md`, `CLAUDE.md`, `docs/ARCHITECTURE.md`
- ปัญหาและวิธีแก้
  - widget test: นับเลขไปรษณีย์ไทยใน `synthetic_bill.pdf` ผิด (มี "EF 000000002 TH" ที่มีช่องว่าง) จึงเป็น 2 ไม่ใช่ 1 และบนเดสก์ท็อปแถวตารางยังไม่ถูกสร้างจนกว่าจะเลื่อนถึง ต้อง `reveal` ก่อนนับไอคอน
  - ไอคอนสองปุ่มในช่อง 80 px: `IconButton` ขอ 48 px ต่อปุ่มบนความหนาแน่นมาตรฐาน จึงห่อแต่ละปุ่มด้วย `SizedBox(width: 40)` เหมือนปุ่มเดียวเดิม
  - E2E: ครั้งแรก mock ตอบทุกเลขเหมือนลงทะเบียนแล้ว ทุกเลขจึง `Uncharged` และโควตาไม่ลด แก้ให้ mock จำการลงทะเบียน แล้วเลข `800000000456` มี "0004" ที่ mock ปฏิเสธครั้งแรก จึงยัง pending (ขนส่งเอกชนเหลือ 7 ไม่ใช่ 6) ซึ่งตรงกับพฤติกรรมจริง: เลขที่ลงทะเบียนแล้วถูกนับแม้ผลยังไม่มา
- ผล: ดู "ผลการทดสอบล่าสุด"

## 26. แสดงเครดิตสมาชิกในแอป และ E2E ของสมาชิก หลังบ้าน แชท

- ที่มา: เจ้าของเว็บเพิ่มระบบสมาชิกแบบเติมเครดิตที่ฝั่ง Go (ดู WORK_LOG ข้อ 23 ของ `api-trackbatch`) แอปต้องบอกผู้ใช้ว่ากำลังใช้เครดิตหรือโควตาฟรี และพาไปเข้าสู่ระบบหรือเติมเครดิตโดยไม่ทำให้รายการบิลหาย
- ทำ
  - `service_info.dart`: `AccountInfo {signedIn, credits}`, `MeteredSource {free, credits}`, `MeteredQuota.source`, `QuotaInfo.account`, `usingCredits`, `freeMeteredOff` อ่านจาก `account` และ `quota.metered.source` ทั้งใน `/api/meta` และผลเช็ก คำขอยังส่งแค่ `carrier` กับ `trackingNumber`
  - `ServiceInfoCubit.refresh()` (โหลดเงียบ) และ `TrackingQuotaRefreshed` ใน `TrackingCheckBloc` `TrackPage` ใช้ `AppLifecycleListener(onResume: refresh)` เมื่อกลับมาที่แท็บ แล้วส่งโควตาใหม่ให้ bloc
  - `CheckActionsBar._MeteredSection`: ข้อความ "ใช้เครดิตสมาชิกอยู่ เหลือ N เครดิต" / "การเช็กขนส่งเอกชนในเว็บนี้ใช้เครดิตสมาชิก" และปุ่ม "เข้าสู่ระบบเพื่อใช้เครดิต" หรือ "เติมเครดิต" (เปิด `/account` หรือ `/account#topup` ในแท็บใหม่) `ParcelDetailView`: "ใช้ 1 เครดิต เหลือ N เครดิต" และข้อความเมื่อไม่มีโควตาฟรี
  - ARB 6 คีย์ใหม่ทั้งสามภาษา (`meteredCreditsLeft`, `meteredCreditsOnly`, `meteredSignInButton`, `meteredTopUpButton`, `meteredAccountNewTab`, `checkInSiteCreditHint`)
  - เทสต์: `reads the member account and where metered checks come from`, `servers without members send no account`, `members spend credits and top up in a new tab` (มือถือและเดสก์ท็อป: ใช้เครดิต เปิดหน้าเติมเงินในแท็บใหม่ แล้วกลับมาที่แท็บเห็นยอดใหม่), `without free in-site checks, visitors are asked to sign in for credits` `FakeTrackingRepository` เพิ่ม `spendCredits`
  - E2E: `mock_providers.mjs` เพิ่ม mock Google (`/google/auth` redirect กลับพร้อม code, `/google/token` ตรวจ PKCE S256, redirect_uri และ client_id แล้วคืน id_token พร้อม nonce) และ mock Stripe (`/stripe/v1/checkout/sessions` ตรวจ secret key, `/stripe/pay/<id>` ส่ง webhook `checkout.session.completed` ที่ลงลายเซ็นแบบ Stripe แล้ว redirect ไป success_url) `run.mjs`: `startServer` รับ env เป็นฟังก์ชันของ base URL และคืน `dbPath`, `openTrack` รับ browser context, build `cmd/admin` ด้วย
  - สถานการณ์ใหม่ "members: ..." (งบฟรีของขนส่งเอกชน = 0): สร้าง owner ด้วย `cmd/admin` (รหัสผ่านทดสอบผ่าน stdin) → เข้าหลังบ้าน ตั้งเติมอัตโนมัติ แพ็กเกจ 10:20 โควตา 100 → ผู้ใช้เข้าสู่ระบบด้วย Google ที่ `/account` ได้รหัส `XXXX-XXXX` → จ่าย PromptPay (session `promptpay` 2,000 สตางค์ webhook ได้ 200) เครดิต 10 → `/track/` แสดง "เหลือ 10 เครดิต" กดเช็กในเว็บ 4 เลข 17TRACK ได้ 4 เลข meta เหลือ 6 (`source: credits`) ผู้ใช้ไม่ล็อกอินได้ `available: 0` → แอดมินเติมเอง 5 → 11 → footer มี 090-9966818 และ 09.00–17.00, ป้ายโฆษณาว่าง → แชทจากหน้าแรก แอดมินเห็นพร้อมรหัสสมาชิกแล้วตอบ ผู้ใช้เห็นคำตอบ ตรวจว่าแอปไม่โหลดแชทหรือรูปสปอนเซอร์ ไม่มีเลขพัสดุ รหัสผ่าน หรือข้อความแชทใน log ของเซิร์ฟเวอร์
- ปัญหาและการแก้
  - รันเต็มชุดแล้วเครดิตไม่ลด (เหลือ 10) แต่รันเดี่ยวผ่าน เพราะสถานการณ์ก่อนหน้าลงทะเบียนเลขเดียวกันกับ mock 17TRACK แล้ว เซิร์ฟเวอร์จึงนับเป็น `Uncharged` และคืนเครดิตถูกต้องตามจริง (17TRACK ไม่คิดเงินเลขที่ลงทะเบียนแล้ว) แก้เทสต์ให้ล้างรายการลงทะเบียนของ mock ก่อนเช็ก (`mock.registered.clear()`) จึงทดสอบการหักเครดิตจริงทุกครั้ง
  - หัวบทสนทนาในหลังบ้านแสดงรหัสแบบ `XXXX-XXXX` (เหมือนที่ลูกค้าเห็น) เทสต์เดิมเทียบแบบไม่มีขีด แก้เทสต์ และให้ตารางเครดิตในหลังบ้านแสดงแบบมีขีดเหมือนกัน
  - เมนูหน้าเว็บบนมือถือ 390px มี 4 รายการแล้ว "หน้าแรก" ตัดเป็นสองบรรทัด แก้ CSS ให้ไม่ตัดบรรทัดและลดระยะบนมือถือ ตรวจจากภาพ `account-mobile.png`

## 27. ลำดับ ชื่อผู้รับ ค้นหาด้วยชื่อ และพิมพ์เลขพัสดุเองโดยไม่ต้องรู้ขนส่ง

- ที่มา: ผู้ใช้ส่งภาพตารางผลบนเดสก์ท็อปแล้วขอ "เพิ่มลำดับ เพิ่มชื่อ ไปด้วย และเพิ่มช่องค้นหาด้วย" และ "อยากใส่แค่เลขพัสดุแค่อันเดียวได้ด้วย เพราะบางทีเขาอาจจะไม่รู้ขนส่งอะไร" ช่องค้นหาเลขมีอยู่แล้ว จึงขยายให้ค้นชื่อได้ และเพิ่มช่องพิมพ์เลขแยกจากช่องค้นหา (ช่องค้นหากรองรายการที่มีอยู่ ช่องพิมพ์เลขเพิ่มรายการใหม่แล้วเช็ก)
- ทำ
  - ชื่อผู้รับ: `ParsedParcel.recipient` และ `ParcelEntry.recipient` ใหม่ `data/recipient_name.dart` (`recipientOnLine`, `cleanRecipient`, `joinThaiPdfSpacing`) อ่านบรรทัด `ผู้รับ`/`ชื่อผู้รับ`/`ผู้รับสินค้า`, `Recipient:`/`Receiver:`/`Consignee:`, `收件人`/`收货人` ตัดเบอร์โทรและส่วนหลังคำว่า โทร/เบอร์/ที่อยู่ จำกัด 60 ตัว `BillPdfParser._assignRecipients` เลือกว่าบรรทัดผู้รับอยู่ก่อนหรือหลังบรรทัดลำดับจากรายการแรกของไฟล์ (บิลที่ใช้อยู่วางผู้ส่ง → ผู้รับ → `1. เลข ขนส่ง`)
  - Excel: `ExcelMapping.nameColumn` เดาจากหัวตาราง (`ExcelColumnGuesser.nameHeaderRank`: คำของผู้รับมาก่อน `ชื่อลูกค้า`/`Name`/`姓名` และไม่เลือกหัวของเบอร์ ที่อยู่ ผู้ส่ง ร้าน สินค้า รหัส) และเลือกเองได้ใน `ExcelMappingPanel` (ตัวเลือก "ไม่มีคอลัมน์ชื่อ")
  - ผล: คอลัมน์ "ลำดับ" (กว้าง 52 px) และ "ชื่อผู้รับ" ในตาราง เดสก์ท็อป ลำดับ `1.` หน้าเลขและชื่อใต้เลขบนมือถือ ชื่อในรายละเอียด ลำดับนับจากแถวทั้งหมดก่อนกรอง ค้นหาแล้วลำดับไม่เปลี่ยน `ResultsFilter` ค้นชื่อแบบไม่สนตัวพิมพ์และช่องว่าง คำค้นที่มีแต่อักษรอังกฤษ ตัวเลข ช่องว่าง ขีด เทียบกับเลขพัสดุด้วย ช่องค้นหากว้างขึ้นเป็น 300 px และคำแนะนำเป็น "ค้นหาเลขพัสดุหรือชื่อผู้รับ"
  - พิมพ์เลขเอง: `TypedNumberBar` ใต้ช่องวางไฟล์ `parseTypedNumbers` (`data/typed_numbers.dart`) แยกเลข ตรวจรูปแบบ ตัดซ้ำ `TrackingNumbersTyped` เพิ่มรายการเข้า `BillSource` ชนิดใหม่ `SourceKind.manual` (ขนส่งจาก `inferCarrier` หรือ `other`) `TrackPage._lookUpTyped` เช็กทันทีเฉพาะขนส่งฟรี เลขเดียวเปิดรายละเอียด หลายเลขขึ้น snackbar `SourceTexts` รวมชื่อ ไอคอน และชนิดของแหล่งข้อมูลไว้ที่เดียว (แทน switch ที่กระจายอยู่ใน 5 ไฟล์)
  - ส่งออก: ชีตของ PDF รูป และเลขที่พิมพ์เองมีคอลัมน์ "ชื่อผู้รับ" ต่อจากเลขพัสดุ เลขที่พิมพ์เองอยู่ชีต "เลขที่พิมพ์เอง"
  - ARB ใหม่ทั้งสามภาษา: `columnNo`, `columnRecipient`, `excelNameColumnLabel`, `excelNoNameColumn`, `sourceManualTitle`, `sourceManualLabel`, `detailRecipient`, `typedNumberTitle`, `typedNumberHelp`, `typedNumberHint`, `typedNumberButton`, `typedNumberEmpty`, `typedNumberInvalid`, `typedNumbersAdded` และแก้ `searchHint`
  - คู่มือฝั่ง Go (`guide.step1`, `guide.step2`, `guide.step5`, `guide.pdf.body`) อธิบายช่องพิมพ์เลข คอลัมน์ชื่อ และการค้นหาด้วยชื่อ (WORK_LOG ข้อ 25 ของ `api-trackbatch`) หน้า privacy เขียนไว้แล้วว่าชื่ออยู่ในหน่วยความจำ จึงไม่ต้องแก้
- ความเป็นส่วนตัว: ชื่อผู้รับอยู่ใน `ParcelEntry` ในหน่วยความจำเท่านั้น คำขอเช็กยังส่งแค่ `carrier` กับ `trackingNumber` เลขที่พิมพ์ไม่ไปอยู่ใน URL E2E ตรวจว่าไม่มีคำขอไหนมีคำว่า "ลูกค้า" และ log ของเซิร์ฟเวอร์ไม่มีเลขพัสดุ
- ไฟล์: `lib/features/bill_import/domain/{parsed_parcel,parcel_entry,bill_source}.dart`, `lib/features/bill_import/data/{recipient_name,typed_numbers,bill_file_reader}.dart`, `lib/features/bill_import/data/pdf/bill_pdf_parser.dart`, `lib/features/bill_import/data/excel/{excel_column_guesser,excel_entry_builder}.dart`, `lib/features/bill_import/bloc/{bill_import_event,bill_import_bloc}.dart`, `lib/features/bill_import/widgets/{source_texts,typed_number_bar,excel_mapping_panel,source_card}.dart`, `lib/features/results/domain/results_filter.dart`, `lib/features/results/widgets/{result_row_views,parcel_detail_view,results_toolbar}.dart`, `lib/features/export/data/{export_labels,export_workbook_builder}.dart`, `lib/features/export/widgets/export_labels_factory.dart`, `lib/features/track_page/track_page.dart`, `lib/l10n/app_{th,en,zh}.arb`, เทสต์ใน `test/features/{bill_import,results,export}/` และ `test/widgets/track_page_test.dart`, `e2e/run.mjs`, `README.md`, `docs/ARCHITECTURE.md`
- เทสต์
  - unit: `recipient_name_test` (ป้ายสามภาษา ช่องว่างของ pdf.js ตัดเบอร์ ตัดความยาว), `typed_numbers_test` (คั่นหลายแบบ เลขที่มีช่องว่าง ตัดซ้ำ เลขผิด), `bill_pdf_parser_test` (ชื่อของทุกรายการใน `synthetic_bill.pdf` รายการผู้รับอยู่หลังลำดับ และไฟล์ที่ไม่มีชื่อ), `excel_import_test` (`nameColumn`, `nameHeaderRank`, ชื่อในรายการ), `bill_import_bloc_test` (เพิ่มเลขที่พิมพ์ ไม่ซ้ำ ลบแล้วแหล่งหาย), `result_selectors_test` (ค้นชื่อ), `export_test` (คอลัมน์ชื่อ และชีตเลขที่พิมพ์เอง)
  - `real_bill_test`: เพิ่ม "real bill gives every parcel a recipient name" (เทียบแค่จำนวน ไม่มีชื่อจริงในโค้ด) ข้ามเมื่อไม่ตั้ง `TRACKBATCH_REAL_BILL_JSON`
  - widget (มือถือและเดสก์ท็อป): "rows show their order and recipient, and search finds names" และ "a typed number is looked up without a bill or a carrier"
  - E2E สถานการณ์ใหม่ (มือถือ เซิร์ฟเวอร์ที่ตั้งค่าบริการ): พิมพ์ `abc` ได้ข้อความเตือน → `EF000000003TH` ถูกเช็กเองและเปิดรายละเอียด → `KEXSYN000000009` รอเช็กในเว็บ → เพิ่ม `synthetic_bill.pdf` ค้น "ลูกค้าทดสอบ 2" → ส่งออกได้ชีต "เลขที่พิมพ์เอง" และชื่อ "ลูกค้าทดสอบ 1" ในชีตของบิล ภาพ `typed-detail-mobile.png`, `names-search-mobile.png`
- ปัญหาและการแก้
  - เพิ่ม `SourceKind.manual` แล้ว switch ใน 5 ไฟล์ไม่ครบ ย้ายไปที่ `SourceTexts` และให้ `BillFileReader` ตอบ `unsupportedType` สำหรับ manual
  - ลำดับบนมือถือเคยลองใส่เป็น rich text ร่วมกับเลข ทำให้ `find.text(เลข)` ในเทสต์เดิมหาไม่เจอ แยกเป็น `Text` ของตัวเอง
  - widget test ขนส่งเอกชนบนมือถือหา `meteredSectionTitle` ไม่เจอเพราะช่องพิมพ์เลขทำให้หน้ายาวขึ้น เพิ่ม `reveal` ก่อน
  - E2E พิมพ์ลงช่องเลขไม่ได้: aria-label ของช่องคือหัวข้อ + คำอธิบาย + hint รวมกัน และ hint หายไปเมื่อมีข้อความเตือน จึงหาช่องด้วยหัวข้อ `typedNumberTitle`
  - E2E รันเต็มชุดแล้วนับการเรียก mock ไปรษณีย์ไทยได้ 0 เพราะสถานการณ์ก่อนหน้าเช็ก `EF000000003TH` ไปแล้วและเซิร์ฟเวอร์ตอบจาก cache เปลี่ยนไปตรวจคำขอ `/api/tracking/check` ของหน้าเว็บแทน
  - E2E สถานการณ์รูปถ่ายกดปุ่ม "เพิ่มไฟล์" ไม่ได้ (FileChooser timeout) เพราะ Flutter ทิ้ง semantics ของปุ่มที่เลื่อนพ้นจอด้านบนไปแล้ว `click` ใน `run.mjs` จึงเลื่อนทั้งขึ้นและลง (กลับทิศเมื่อข้อความใน `flt-semantics-host` ไม่เปลี่ยน)
- ข้อจำกัด
  - ลำดับคือตำแหน่งในรายการที่อ่านได้ แถวที่ข้าม (เช่นกล่อง) ไม่ถูกนับ จึงอาจไม่ตรงกับเลขลำดับในบิล (`synthetic_bill.pdf` รายการ 5 เป็นกล่อง รายการ 6 ของบิลจึงเป็นลำดับ 5)
  - ยังไม่ได้ตรวจการอ่านชื่อกับบิลจริง ให้รัน `real_bill_test.dart` ด้วย `TRACKBATCH_REAL_BILL_JSON` ชื่อที่คำแรกลงท้ายด้วยสระบน/ล่างหรือวรรณยุกต์อาจติดกับคำถัดไป
  - รูปถ่ายและหน้าสแกนไม่มีชื่อผู้รับ (OCR อ่านภาษาอังกฤษอย่างเดียว) ตารางแสดง "—"
- ผล: ดู "ผลการทดสอบล่าสุด"

## 28. หน้าเช็กพัสดุใช้ส่วนหัว ท้ายหน้า แชท แถบคุกกี้ และพื้นที่โฆษณาเหมือนทุกหน้า

- ที่มา: ผู้ใช้ขอ "พื้นที่โฆษณาที่ไม่ได้ปิดก็ควรตามไปทุกหน้า", "ทำไมทำ appbar ไม่เหมือนกันกับหน้าแรก แต่ปุ่มเปลี่ยนภาษาขอแบบหน้าเช็ค แชทกับเราก็ควรไปทุกหน้า footer ก็ด้วย", "คุกกี้ด้วยถ้ายังไม่มีการกดยอมรับหรือปฏิเสธก็ควรตามไป" และ "หน้าเช็คพัสดุ ... เอาให้เหมือน"
- การตัดสินใจ
  - วาดส่วนหัว ท้ายหน้า แชท แถบคุกกี้ และกล่องผู้สนับสนุนด้วย Flutter ให้เหมือน HTML ของ Go ไม่ฝังแอปใน layout ของ Go เพราะจะมีแถบเลื่อนสองชั้น และบนมือถือเลื่อนไปถึงท้ายหน้าไม่ได้
  - ไม่โหลดโฆษณา Google ใน `/track/` ตามกติกาเดิม "หน้า /track/ ไม่โหลดสคริปต์โฆษณา" แสดงเฉพาะกล่องผู้สนับสนุนที่รูปมาจากเว็บเราเอง
  - ปุ่มภาษาทุกหน้าใช้แบบของแอป (ไอคอนแปลภาษา ชื่อภาษา ▾ และเครื่องหมายถูก) หน้าเว็บของ Go เปลี่ยนตาม (WORK_LOG ข้อ 26 ของ `../api-trackbatch`)
- ทำ
  - `lib/features/site/` ใหม่: `domain/site_info.dart` (บล็อก `site` ของ `/api/meta`), `domain/chat_message.dart`, `data/chat_repository.dart` (`HttpChatRepository` ใช้ `/chat/messages`), `bloc/chat_cubit.dart`, `widgets/{site_layout,site_header,site_footer,consent_bar,chat_dock,sponsor_box}.dart`
  - `TrackPage`: ส่วนหัวแทน `TrackAppBar` (ลบ `track_page/widgets/track_app_bar.dart`) เนื้อหากว้าง 1120 เท่าหน้าเว็บ ท้ายหน้าอยู่ท้าย scroll (`SliverFillRemaining`) กล่องผู้สนับสนุนอยู่ด้านขวาเมื่อจอ ≥ 1544 ไม่อย่างนั้นอยู่ใต้เนื้อหา ปุ่มแชทมุมขวาล่าง แถบคุกกี้ด้านล่างเมื่อยังไม่เลือก
  - `SitePreferences` ใหม่ใน `core/browser`: อ่าน/เขียน `tb_consent` และเพิ่ม `sponsor` ใน `tb_ads_closed` เลือกคุกกี้แล้วบันทึกภาษาใหม่ให้คุกกี้ภาษาเป็นแบบ 1 ปีหรือ session ตามคำตอบ เหมือน `POST /consent`
  - `PresenceReporter.stats` เก็บ `{online, visitors}` จากคำตอบ แล้วแสดงท้ายหน้า
  - `ServiceInfo.site` อ่านบล็อก `site`, `AppFormats.time`, ARB ใหม่ทั้งสามภาษา (`nav*`, `footer*`, `supportDays*`, `consent*`, `chat*`, `adLabel`, `adClose`, `sponsor*`) ลบ `menuTooltip`
  - `LanguageMenu`: เมนูสีขาว มีเส้นขอบ มุม 10 เปิดใต้ปุ่มเหมือนหน้าเว็บ ปุ่มหลักสูง 48 เท่าปุ่มของหน้าเว็บ (`VisualDensity.standard`)
- ไฟล์: `lib/features/site/**`, `lib/features/track_page/track_page.dart`, `lib/features/presence/data/presence_reporter.dart`, `lib/features/tracking/domain/service_info.dart`, `lib/core/browser/browser_services{,_web,_stub}.dart`, `lib/core/l10n/app_formats.dart`, `lib/shared/widgets/composites/language_menu.dart`, `lib/app/{app,app_dependencies}.dart`, `lib/l10n/app_{th,en,zh}.arb`, `test/helpers/{fakes,app_harness}.dart`, `test/features/site/*`, `test/features/presence/presence_reporter_test.dart`, `test/widgets/{track_page_test,site_chrome_test}.dart`, `e2e/run.mjs`, `CLAUDE.md`, `README.md`, `docs/{ARCHITECTURE,SHARED_WIDGETS}.md`, `.claude/skills/flutter-feature/SKILL.md`
- เทสต์
  - unit: `site_info_test` (อ่านบล็อก `site` ทิ้งลิงก์ `javascript:` รูปจากโดเมนอื่น และ `tel` ที่ไม่ใช่ `tel:`), `chat_repository_test` (URL `?after=` body มีแค่ `body` แปลงรหัส `rate_limited`/`too_long`/`closed`/อื่น ๆ), `chat_cubit_test` (ไม่ถามเซิร์ฟเวอร์เมื่อยังไม่มีบทสนทนา จุดข้อความใหม่ ส่งแล้วเริ่มดึง ข้อผิดพลาด แท็บซ่อน), `presence_reporter_test` (เก็บตัวเลข คำตอบผิดรูปไม่ทับค่าเดิม)
  - widget `site_chrome_test` (21 เทสต์): ลิงก์ส่วนหัวและปุ่มบัญชี ปุ่มภาษา ท้ายหน้า (เบอร์ ตัวนับ ลิงก์คุกกี้) แถบคุกกี้ยอมรับ/ปฏิเสธบนมือถือและเดสก์ท็อป แชทส่งและรับบนมือถือและเดสก์ท็อป จุดข้อความใหม่ พื้นที่ว่างของผู้สนับสนุน รูปผู้สนับสนุนบนมือถือ เดสก์ท็อป และจอกว้าง ปุ่มที่ใช้ผ่านโปรแกรมอ่านหน้าจอ ชื่อปุ่มไม่ซ้ำ และข้อความแชทอยู่ใน semantics
  - E2E สถานการณ์ใหม่ "the app has the site header, footer, chat, cookie bar and sponsor box, and choices follow the visitor": แอดมินอัปโหลดรูปผู้สนับสนุน → `/track/` มีส่วนหัว ท้ายหน้า แถบคุกกี้ และรูป → ยอมรับคุกกี้ในแอปแล้วหน้าแรกไม่มีแถบ → ส่งแชทจากแอป แอดมินเห็นและตอบ แอปเห็นคำตอบ หน้าแรกเห็นบทสนทนาเดียวกัน → ปิดกล่องในแอปแล้วหน้าแรกไม่มีกล่อง → ผู้ใช้อีกคนปฏิเสธคุกกี้และปิดกล่องในหน้าแรกแล้ว `/track/` บนมือถือไม่มีทั้งสองอย่างและไม่โหลดรูป
  - E2E ทุกสถานการณ์ของแอปตรวจ `assertAppRequests`: path ของเว็บเราได้แค่ `/track/`, `/api/meta`, `/api/tracking/check`, `/api/presence`, `/chat/messages`, `/media/sponsor/{id}` โดเมนอื่นได้แค่ `fonts.gstatic.com` (ฟอนต์สำรองของ Flutter)
  - E2E `openTrack` ตั้ง `tb_consent=declined` เป็นค่าเริ่มต้น (สถานการณ์อื่นไม่ต้องเจอแถบ) ส่ง `consent: null` เมื่อต้องการแถบ สถานการณ์ cookie consent กดเมนูภาษาแบบใหม่ (`[data-lang-menu] summary` แล้ว `[data-lang-option="en"]`)
- ปัญหาและการแก้
  - เทสต์เปิดหน้าเว็บใช้ `menuTooltip` ของเมนูเดิม ตอนนี้ลิงก์อยู่ในส่วนหัวเสมอ บนมือถือลิงก์อยู่แถวที่สองที่เลื่อนแนวนอนได้ จึง `ensureVisible` ก่อนกด
  - ส่วนหัวล้น 36–38 px ในเทสต์ (ฟอนต์ทดสอบกว้างกว่าจริง) ชื่อเว็บบนมือถือย่อด้วย `…` ได้ ลิงก์บนเดสก์ท็อปอยู่ใน `Expanded` ที่เลื่อนได้ หน้าจริงไม่ล้นที่ 390 และ 1280
  - เทสต์ใหม่เจอบั๊ก: `ChatMessage.fromJson`, `PresenceStats.fromJson` และ `SiteInfo` ใช้ `as num?`/`as String?` ถ้าเซิร์ฟเวอร์ส่งชนิดผิดจะเป็น `TypeError` ซึ่ง `on Exception` ไม่จับ เปลี่ยนเป็นตรวจชนิดก่อนใช้
  - E2E กดลิงก์ "คู่มือ" ไม่ได้ เพราะ Flutter web วาด node ที่เป็นลิงก์เป็น `<a>` ที่ไม่มี role ตัวช่วยใน `run.mjs` จึงหา `flt-semantics-host a` ด้วย
  - E2E กดปุ่มแชทแล้วหน้าต่างไม่เปิด: `Semantics(excludeSemantics: true)` ที่ห่อ `InkWell` ทิ้ง action แตะของ `InkWell` ไปด้วย ผู้ใช้โปรแกรมอ่านหน้าจอจึงกดปุ่มแชท โลโก้ ปุ่มปิด และรูปผู้สนับสนุนไม่ได้ ใส่ `onTap` ที่ `Semantics` และเพิ่มเทสต์ที่กดผ่าน `tester.semantics.tap` (ลองเอาแก้ออกแล้วเทสต์ล้มจริง)
  - E2E พิมพ์ในช่องแชทไม่ได้: ช่องหลายบรรทัดเป็น `<textarea>` และเมื่อช่องได้โฟกัส ป้าย "ข้อความถึงทีมงาน" (`FloatingLabelBehavior.never`) หายไปจากชื่อของช่อง เหลือแค่ hint ใช้ `Semantics(label: chatInputLabel)` ห่อช่องแทน และตัวช่วย `typeInto` รองรับ `textarea`
  - ข้อความในแชทไม่อยู่ในข้อความที่โปรแกรมอ่านหน้าจอเห็น เพราะ `SelectableText` บนเว็บเป็นช่องข้อความแบบอ่านอย่างเดียว เปลี่ยนเป็น `Text` ใน `SelectionArea` (ยังลากเลือกคัดลอกได้) และเทสต์หาข้อความผ่าน semantics
  - ปุ่มปิดและปุ่มแชทบนมือถือมีชื่อซ้ำสองครั้ง (โปรแกรมอ่านหน้าจออ่าน "ปิดแชท" สองรอบ) เพราะ `Tooltip` เพิ่มข้อความของตัวเองซ้ำกับ `Semantics` ใส่ `excludeFromSemantics: true` ที่ `Tooltip` และเทสต์ว่าชื่อมีครั้งเดียว
  - ปุ่มในแอปสูง 36 px แต่หน้าเว็บ 48 px เพราะ Flutter web ใช้ density แบบกะทัดรัด ตั้ง `VisualDensity.standard` และสูงขั้นต่ำ 48
- ข้อจำกัด
  - `/track/` ไม่มีโฆษณา Google ถ้าต้องการต้องแก้กติกาความเป็นส่วนตัว CSP ของแอป และหน้า privacy ก่อน
  - ปิดโฆษณาแล้วหายทุกหน้าจนปิดเบราว์เซอร์ (คุกกี้ session) เปิดเบราว์เซอร์ใหม่จะเห็นอีก
  - หน้าตาใน Flutter ใกล้เคียง CSS แต่ไม่ตรงทุกพิกเซล (การวาดฟอนต์และเงา) ตรวจด้วยภาพหน้าจอที่ 390, 1440 และ 1600 px
- ผล: ดู "ผลการทดสอบล่าสุด"

## 29. โฆษณา Google ใน `/track/` (ด้านขวา เหนือปุ่มแชท)

- ที่มา: ผู้ใช้ขอ "เพิ่ม google ads ด้วย ด้านขวานะ" หลังข้อ 28 ที่ `/track/` ยังไม่มีโฆษณา Google ตามกติกาเดิม คำขอนี้เปลี่ยนกติกา "หน้า /track/ ไม่โหลดสคริปต์โฆษณา"
- การตัดสินใจ
  - วางที่เดียวกับหน้าอื่น: มุมขวาล่างเหนือปุ่ม "แชทกับเรา" (`.corner-dock`) 300x250 เมื่อจอ ≥ 768 px และ 320x50 บนมือถือ มีป้าย "โฆษณา" ปุ่มปิด ซ่อนตอนเปิดแชท ปิดแล้วหายทุกหน้าจนปิดเบราว์เซอร์ (`tb_ads_closed` มี `ad`)
  - ไม่โหลด GPT ในเอกสารของแอป แอปเปิด iframe `/ads/frame?size=WxH` ที่ Go สร้างแทน CSP ของแอปจึงเหมือนเดิม (เพิ่มแค่ `frame-src 'self'`) และแอปส่งให้กรอบแค่ขนาด
  - ใช้กรอบ origin เดียวกัน ไม่ใช้ sandbox: ลองแล้ว GPT ใน iframe ที่ sandbox ไม่มี `allow-same-origin` เขียนคุกกี้ไม่ได้ (SecurityError) และไม่แสดงโฆษณา ข้อเสียคือสคริปต์ในกรอบเข้าถึงหน้าแม่ได้ในทางเทคนิค จึงไม่ใช่การแยกเด็ดขาด
- ทำ
  - `core/browser`: interface `AdFrames` (`states` ฟัง `message` ของหน้าต่าง รับเฉพาะ origin เดียวกันและ `source: "trackbatch-ad"`; `frame()` สร้าง `<iframe>` ด้วย `HtmlElementView.fromTagName`) และ `SitePreferences.closeGoogleAd()` เพิ่ม `ad` ใน `tb_ads_closed`
  - `SiteInfo.googleAd` (`GoogleAdInfo`, `AdBoxSize`) รับเฉพาะ `frame` = `/ads/frame` และขนาด `WxH` ทั้งสองขนาด
  - `widgets/google_ad_box.dart` ใหม่ หน้าตาแบบ `.ad-box` ของหน้าเว็บ ถ้าพื้นที่แคบกว่ากล่องจะไม่แสดงและไม่สร้างกรอบ `ChatDock` รับ `ad` วางเหนือปุ่มแชท และเอาออกตอนเปิดแชท
  - `TrackPage`: แสดงเมื่อมี `site.googleAd` ผู้ใช้ยอมรับคุกกี้ ยังไม่ปิด และกรอบยังไม่รายงานว่าว่าง
  - `consentBodyAds` ทั้งสามภาษาเอา "(ยกเว้นหน้าเช็กพัสดุ)" ออก
  - semantics: `SiteCloseButton` เป็น node ของตัวเอง (`container: true`) `SponsorBox` และ `GoogleAdBox` ใช้ `explicitChildNodes: true` แทนป้ายของกล่อง
- ไฟล์: `lib/core/browser/browser_services{,_web,_stub}.dart`, `lib/features/site/domain/site_info.dart`, `lib/features/site/widgets/{google_ad_box,chat_dock,site_layout,sponsor_box}.dart`, `lib/features/track_page/track_page.dart`, `lib/l10n/app_{th,en,zh}.arb`, `test/helpers/fakes.dart` (`FakeAdFrames`), `test/features/site/site_info_test.dart`, `test/widgets/site_chrome_test.dart`, `e2e/{run,mock_providers}.mjs`, `CLAUDE.md`, `README.md`, `docs/ARCHITECTURE.md`, `.claude/skills/flutter-feature/SKILL.md`
- เทสต์
  - unit `site_info_test`: อ่าน `googleAd` และเลือกขนาดที่ 767/768 ทิ้งกรอบที่ชี้ไปโดเมนอื่น มี query ขนาดผิด หรือขาดขนาด
  - widget `site_chrome_test` (+6 เป็น 27): ไม่มีโฆษณาก่อนยอมรับคุกกี้ ยอมรับแล้วกรอบขนาดถูกต้องบนมือถือและเดสก์ท็อปอยู่เหนือปุ่มแชทชิดขวา ซ่อนตอนเปิดแชท ปิดแล้วหายและนับ `closeGoogleAd`, ปฏิเสธคุกกี้แล้วไม่สร้างกรอบ, กรอบรายงานว่าว่างแล้วกล่องหาย (ไม่มีแชทก็แสดงได้), โปรแกรมอ่านหน้าจอกดปุ่มปิดได้, จอ 340 px ไม่สร้างกรอบ
  - E2E ใหม่ "Google ads on /track/ load in their own frame after consent, sit above the chat, close everywhere and never see bill data" ใช้ mock GPT (`/gpt.js` ใน `mock_providers.mjs`): นำเข้าบิลสังเคราะห์ ก่อนยอมรับคุกกี้ไม่มีกรอบและไม่ขอ GPT → ยอมรับในแอปแล้วโฆษณา 300x250 ขึ้นในกรอบ ชิดขวาเหนือปุ่มแชท ขอแบบไม่ปรับตามบุคคล และ `googletag` ไม่อยู่ในหน้าแอป → เปิดแชทแล้วกรอบหาย ปิดแชทแล้วกลับมา → กดปิดแล้วกรอบหาย คุกกี้ session มี `ad` และหน้าแรกไม่มีช่องโฆษณา → ผู้ใช้อีกคนยอมรับที่หน้าแรกแล้ว `/track/` บนมือถือได้ 320x50 → ad unit ที่ไม่มีโฆษณาทำให้กล่องหายเอง ทุกขั้นตรวจว่าไม่มีเลขพัสดุใน URL ของทุก frame และใน URL หรือ referer ของคำขอ GPT
  - E2E: `openTrack` บันทึกว่าคำขอมาจากหน้าแอปหรือกรอบ (`main`) `assertAppRequests` ตรวจเฉพาะหน้าแอป `assertAdFrameRequests` ใหม่ตรวจกรอบ (path ของเราได้แค่ `/ads/frame?size=WxH`, `/static/adframe.js`, `/static/adframe.css` โดเมนอื่นได้แค่ของสคริปต์โฆษณา) `assertPrivacy` ห้ามคำขอโฆษณาจากหน้าแอป `openTrack` รับ `cookies` เพิ่ม
- ปัญหาและการแก้
  - เทสต์โปรแกรมอ่านหน้าจอเจอบั๊ก: Flutter รวมกล่องโฆษณาทั้งกล่องเป็นปุ่มเดียวชื่อ "โฆษณา โฆษณา ปิดโฆษณา โฆษณา" ปุ่มปิดจึงไม่มี node ของตัวเอง แก้ด้วย `container: true` ที่ `SiteCloseButton` และ `explicitChildNodes` ที่กล่อง (กล่องผู้สนับสนุนก็แก้ด้วย เทสต์เดิมเพิ่มการตรวจลิงก์ผู้สนับสนุน)
  - เทสต์เดสก์ท็อปวัดขอบขวาของข้อความในปุ่มแชทแทนตัวปุ่ม (ห่าง 34 px) แก้เทสต์ให้วัดปุ่ม
  - E2E กรณีโฆษณาว่างล้ม: กรอบหายแล้วจริง (ตรวจด้วยสคริปต์แยกว่า `postMessage` ถึงแอป) แต่ปุ่ม "ปิดโฆษณา" ของกล่องผู้สนับสนุนยังอยู่ ตั้ง `tb_ads_closed=sponsor` ให้ผู้ใช้คนนั้นก่อน
- ข้อจำกัด
  - กรอบอยู่ origin เดียวกับแอป สคริปต์ Google ในกรอบอ่านหน้าแม่ได้ถ้าตั้งใจ แอปเองไม่ส่งข้อมูลบิลเข้าไป ถ้าต้องการแยกเด็ดขาดต้องเสิร์ฟกรอบจากโดเมนย่อยอื่น (ต้องตั้ง DNS และ HTTPS เพิ่ม)
  - ปิดแชทแล้วกรอบโหลดใหม่ (ขอโฆษณาใหม่) เพราะกล่องถูกเอาออกตอนเปิดแชท
  - บนมือถือกล่อง 320x50 ลอยทับเนื้อหาส่วนล่างเหมือนหน้าเว็บอื่น ปิดได้ด้วยปุ่ม ×
  - ยังไม่ได้ทดสอบกับ Google Ad Manager จริง (E2E ใช้ mock GPT)
- ผล: ดู "ผลการทดสอบล่าสุด"

## 30. ปุ่ม "เข้าสู่ระบบ" บนหัวเว็บ

- ที่มา: ผู้ใช้ถาม "ไหนไม่เห็นมีปุ่ม เข้าสู่ระบบ อะไรเลย" และ "ไหนปุ่มเข้าสู่ระบบ" เซิร์ฟเวอร์ในเครื่อง (`localhost:8080`) ยังไม่ได้ตั้งค่า Google จึงซ่อนลิงก์ไว้ตามที่ออกแบบ แต่ถึงเปิดระบบสมาชิกแล้ว ลิงก์ก็เป็นตัวอักษรสีเทาเหมือนเมนูอื่นและอยู่ท้ายแถบเมนู มองข้ามได้ง่าย
- ทำ
  - `SiteHeader`: เอา "เข้าสู่ระบบ"/"บัญชีของฉัน" ออกจากลิงก์เมนู ทำเป็น `_AccountButton` (`OutlinedButton.icon` รูปคน ขอบเทา ชี้แล้วเป็นสีน้ำเงิน) วางข้างปุ่มภาษา จอ ≤ 720 px ที่มีปุ่มนี้เป็นสองแถว: แถวบนโลโก้กับปุ่มบัญชี แถวล่างลิงก์ (เลื่อนแนวนอน) กับปุ่มภาษา ไม่มีปุ่มบัญชีก็เหมือนเดิม
  - `SiteLayout.compactHeaderWithAccountWidth = 720` ปุ่ม "เริ่มเช็กพัสดุ" ใช้ `headerCtaWidth` เดิม (จอ ≥ 860 px) ฝั่ง Go แก้ให้ซ่อนที่จอ < 860 px ด้วย (เดิมหน้าเว็บที่ 641–719 px หัวเว็บตกเป็นสองบรรทัด)
  - ฝั่ง Go (`layout.html`, `site.css`) ทำปุ่มเดียวกัน ดู WORK_LOG ข้อ 28 ของ `../api-trackbatch`
- ไฟล์: `lib/features/site/widgets/{site_header,site_layout}.dart`, `test/widgets/site_chrome_test.dart`, `e2e/run.mjs`, `README.md`, `docs/ARCHITECTURE.md`
- เทสต์
  - widget: ปุ่มเป็น `OutlinedButton` มีไอคอนรูปคน กดแล้วไป `/account` บนมือถือและเดสก์ท็อป, 3 ภาษา × เข้าสู่ระบบแล้ว/ยัง × จอ 320, 360, 390, 640, 700, 720 px: ไม่ล้น ปุ่มอยู่แถวเดียวกับโลโก้และอยู่ในจอ ปุ่มภาษาอยู่แถวล่างกับลิงก์, จอ 721 และ 859 px: แถวเดียว ปุ่มอยู่หลังปุ่มภาษา, ปุ่ม "เริ่มเช็กพัสดุ" ไม่มีที่ 859 มีที่ 860, ไม่มีระบบสมาชิกก็ไม่มีปุ่ม (`site_chrome_test` 27 → 67)
  - E2E สถานการณ์สมาชิก: หน้าแรกบนมือถือมีปุ่ม "เข้าสู่ระบบ" ในแถวบนและอยู่ในจอ กดแล้วไป `/account` และหลังเข้าสู่ระบบ `/track/` แสดง "บัญชีของฉัน"
  - วัดในเบราว์เซอร์จริงกับเซิร์ฟเวอร์ตัวอย่าง (mock Google/Stripe ใน scratchpad นอก repo): หน้าเว็บ 3 ภาษาที่ 320–1280 px ไม่ล้นจอ ปุ่มอยู่แถวบนที่ ≤ 720 px และแถวเดียวที่ ≥ 721 px ภาพหน้าจอหน้าเว็บกับ `/track/` หน้าตาตรงกัน
- ปัญหาและการแก้
  - `find.byType(OutlinedButton)` หาไม่เจอเพราะ `OutlinedButton.icon` เป็นคลาสย่อย ใช้ `find.bySubtype<OutlinedButton>()`
  - เทสต์ที่ 860 px มีปุ่มบัญชีแล้วล้น 57 px เพราะฟอนต์ทดสอบกว้างเท่าขนาดฟอนต์ทุกตัว ด้วยฟอนต์จริงส่วนที่ไม่ยืดหดรวมประมาณ 530 px จาก 820 px และลิงก์เลื่อนได้ จึงย้ายการทดสอบจุด 859/860 px ไปทดสอบตอนไม่มีปุ่มบัญชี แล้วตรวจกับฟอนต์จริงด้วยภาพหน้าจอแทน
  - จอ 360 px ภาษาไทย ลิงก์ "ความเป็นส่วนตัว" ถูกตัดท้ายเพราะแถวล่างแบ่งให้ปุ่มภาษา ลิงก์ยังเลื่อนแนวนอนได้
- ผล: ดู "ผลการทดสอบล่าสุด"

## 31. ขึ้นเว็บจริง (2026-12-18)

- build ที่ส่งขึ้นเซิร์ฟเวอร์จริงทำด้วย `../api-trackbatch/deploy/deploy.sh` ซึ่งใช้ `.fvm/flutter_sdk` (Flutter 3.35.4 ตาม `.fvmrc`) รอบแรกที่เรียก `flutter` ใน PATH (3.29.0) ล้มเพราะ pubspec ต้องการ >= 3.35.0 รายละเอียดฝั่งเซิร์ฟเวอร์อยู่ใน WORK_LOG ข้อ 29 ของ `../api-trackbatch`
- E2E กับ build เดียวกัน: `cd e2e && node run.mjs` ได้ `21/21 scenarios passed` (ข้าม real bill เพราะไม่ได้ตั้ง `TRACKBATCH_REAL_BILL`)
- เปิด `https://track-batch.com/track/` จริงด้วย Chrome headless บนจอมือถือ: แอปโหลด หัวเว็บ ช่องนำเข้าบิล ช่องค้นหาเลข และกล่องผู้สนับสนุนแสดงครบ

## 32. รูปใบรับฝากที่มีเลข J&T 12 หลักไม่ถูกอ่าน (2026-12-18)

- อาการที่เจ้าของเว็บแจ้ง: ถ่ายรูปบิล J&T แล้วขึ้น "ไม่พบเลขพัสดุ" แต่พิมพ์เลขเองค้นได้ปกติ
- สาเหตุ: รูปถ่ายและหน้าสแกนใช้กฎเดียวกับ PDF ซึ่งรับเลขที่ไม่ใช่ S10 หรือ `TH...` เฉพาะในรายการที่ขึ้นต้นด้วยลำดับ (`1.`) และมีป้ายขนส่ง ใบรับฝากพิมพ์เลข 12 หลักลอย ๆ ใต้คำว่า Waybill จึงไม่ถูกรับเลย OCR อ่านภาษาไทยไม่ได้ จึงพึ่งคำไทยไม่ได้
- แก้ (เฉพาะหน้าที่อ่านจากภาพ PDF ที่มีข้อความเหมือนเดิม):
  - `lib/features/bill_import/data/pdf/bill_pdf_parser.dart`: `parse(..., scannedPages:)`, `findScannedTokens`, `isScannedNumber`, `_ScanContext` รับเลขตัวเลขล้วน 12 หลัก (ก้อนเดียวหรือแยกเป็นกลุ่ม ไม่รับถ้าเป็นส่วนหนึ่งของเลขที่ยาวกว่า) และเลขรูปแบบอื่นเฉพาะหลังคำ Tracking/Waybill/AWB/Parcel หรือในบรรทัดที่มีป้ายขนส่ง ขนส่งมาจากป้ายในบรรทัด → ในรายการ → ป้ายเดียวของทั้งหน้า → `other`
  - `lib/features/bill_import/data/ocr/ocr_reading.dart`: `coerceDigits` แปลงตัวคล้ายตัวเลข 1–2 ตัวในก้อน 12 ตัว และ `annotate` ติดธงไม่แน่ใจให้เลขที่ถูกแปลง
  - `lib/features/bill_import/data/bill_file_reader.dart`: ส่ง `scannedPages` ทั้งรูปถ่ายและ PDF สแกน
  - fixture สังเคราะห์ `test/fixtures/jt_receipt.jpg` (+ `.ocr.json` จาก `node tool/ocr_dump.mjs`) เลข `800000000017` และ `8000 0000 0024` ไม่มีเลขหรือข้อมูลจริง `e2e/make_photo_fixtures.mjs` รับชื่อไฟล์เพื่อสร้างเฉพาะไฟล์นั้น (`node e2e/make_photo_fixtures.mjs jt_receipt.jpg`) รูปอื่นจึงไม่เปลี่ยน
  - เทสต์: `bill_pdf_parser_test.dart` (เลข 12 หลัก, เบอร์โทร, วันที่, เลข 16 หลักแบบกลุ่ม, Order ID ก่อนคำ Tracking, หน้าที่มีสองขนส่ง), `ocr_reading_test.dart` (`coerceDigits`, ธงไม่แน่ใจ, ผล OCR จริงของ `jt_receipt.jpg`: กฎเดิมได้ 0 รายการ กฎใหม่ได้ 2 รายการ J&T), `photo_import_test.dart`, `FixtureOcrEngine` รู้จัก `jt_receipt.jpg`, E2E ฉากรูปถ่ายเพิ่มการอัปโหลด `jt_receipt.jpg` แล้วรอ 9 รายการ
  - เอกสาร: `docs/ARCHITECTURE.md` (PDF ข้อ 3, OCR ข้อ 3), `README.md` (fixture)
- ผลคำสั่ง:
  - `fvm flutter analyze` → No issues found!
  - `fvm flutter test` → `+216 ~2: All tests passed!`
  - `fvm dart format --output=none --set-exit-if-changed lib test` → 130 files (0 changed)
  - `fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` → ✓ Built build/web
  - `cd e2e && node run.mjs` → `21/21 scenarios passed` (ฉาก photos and scanned pages อ่าน `jt_receipt.jpg` ด้วย tesseract จริงใน Chrome)
  - ฝั่ง Go (ไม่ได้แก้): `gofmt -l .` ว่าง, `go vet ./...` ผ่าน, `go test -count=1 ./...` ผ่านทุกแพ็กเกจ
- ยังไม่ได้ทดสอบกับรูปจริงของเจ้าของเว็บ (ห้ามเก็บไว้ใน repo) ถ้ายังไม่พบ ให้ทดสอบผ่าน `TRACKBATCH_REAL_BILL` กับไฟล์นอก repo หรือดูว่า OCR อ่านเลขเพี้ยนเกิน 2 ตัวหรือไม่
- ยังไม่ได้ deploy รอเจ้าของเว็บสั่ง

## 33. E2E ตรวจหน้า "เซิร์ฟเวอร์" ในหลังบ้าน (2026-12-19)

- ฝั่ง Go เพิ่มหน้า `/trackbatch-admin/server` (ดู `../api-trackbatch` WORK_LOG ข้อ 31)
- `e2e/run.mjs` scenario สมาชิก: หลัง owner เข้าสู่ระบบ ตรวจว่าหน้าภาพรวมมีการ์ด `[data-server-tile]` และเปิดหน้าเซิร์ฟเวอร์ที่ 1280 px และ 390 px: มีระดับรวม, มิเตอร์ `disk,memory,cpu`, ส่วนพื้นที่ 4 ส่วน, สถานะไฟล์สำรอง `unset` (E2E ไม่ได้ตั้ง `BACKUP_DIR`), ตัวเลขดิสก์เป็นเปอร์เซ็นต์ และไม่ล้นจอ
- แอป Flutter ไม่เปลี่ยน
- ผล: `node --check run.mjs` ผ่าน, `node run.mjs` 21/21 scenarios passed (ข้าม real bill)

## 34. เลือกขนส่งเอง โลโก้ขนส่ง และรายละเอียดพัสดุแบบใหม่ (2026-12-19)

เจ้าของเว็บขอ: ให้ผู้ใช้เลือกขนส่งได้เมื่อพิมพ์เลขเอง และเมื่อเลข (จากการพิมพ์ รูป หรือ PDF) หาขนส่งไม่เจอ, ใส่โลโก้ขนส่งทั้งในตัวเลือกและในรายการ, ทำ popup รายละเอียดและส่วน "เปิดเว็บขนส่ง" ให้สวยขึ้น และทำลำดับเหตุการณ์เป็นวงกลมเชื่อมเส้น

- โลโก้: ใช้ป้ายตัวอักษรสีตามแบรนด์แทนไฟล์โลโก้ทางการ (เครื่องหมายการค้า ไม่มีแหล่งที่อนุญาตชัดเจน) `lib/core/carriers/carrier_badge.dart` (`CarrierBadges`), `lib/shared/widgets/atoms/carrier_logo.dart`
- ตัวเลือก: `lib/shared/widgets/composites/carrier_picker.dart`, `carrier_dropdown.dart`, `lib/features/results/widgets/carrier_choice.dart` (`CarrierChoiceCard`, `CarrierChoiceDialog`)
- ข้อมูลและ BLoC: `ResultRow.needsCarrierChoice`/`carrierNotFound`, `ParcelEntry.withCarrier`, `ParcelCarrierChosen`, `TrackingNumbersTyped(carrier:)`, `parseTypedNumbers(text, carrier:)`
- UI: `typed_number_bar.dart` (dropdown ขนส่ง), `edit_entry_dialog.dart` (dropdown มีโลโก้), `result_row_views.dart` (โลโก้ในตารางและการ์ดมือถือ, ลิงก์ "เลือกขนส่ง"), `parcel_detail_view.dart` (เขียนใหม่: หัวมีโลโก้, ชิป, การ์ดสถานะ, การ์ดเลือกขนส่ง, ลำดับเหตุการณ์จุดเชื่อมเส้น), `carrier_links.dart` (การ์ดเว็บขนส่ง), `track_page.dart` (`_chooseCarrier`, `_pickCarrierFor`, `_checkFreeNow`), `app_theme.dart` (`dialogTheme` พื้นขาว ไม่มีสีม่วงอ่อนของ Material 3)
- ข้อความใหม่ 3 ภาษา: `chooseCarrierButton`, `carrierChoiceTitle`, `carrierChoiceUnknown`, `carrierChoiceNotFound`, `carrierChoiceNone`, `typedNumberInvalidForCarrier`, `carrierLinksTitle`, `carrierLinksDirectHint`, `detailEventCount` และแก้ `typedNumberHelp`
- กติกาขนส่งที่คิดเงินคงเดิม: เลือกขนส่งแล้วเช็กทันทีเฉพาะขนส่งฟรี ขนส่งที่คิดเงินรอ "เช็กในเว็บ" (มีทั้งใน widget test และ E2E)
- เทสต์: `test/features/results/carrier_choice_test.dart` ใหม่ (เงื่อนไขเลือกขนส่ง, ขนส่งที่รับรูปแบบเลข, `withCarrier`, โปรแกรมอ่านหน้าจอกดเลือกขนส่งได้), `typed_numbers_test`, `bill_import_bloc_test`, `track_page_test` ("an unknown or not-found carrier can be chosen from the detail, the list and the typed box" มือถือและเดสก์ท็อป)
- E2E: scenario พิมพ์เลขเอง เลือก KEX ให้เลขที่ไม่รู้ขนส่ง ตรวจว่าการ์ดปิด ลิงก์ตรงของ KEX ขึ้น และยังไม่มีการเช็กแบบคิดเงิน ภาพ `carrier-choice-mobile.png`, `carrier-picked-mobile.png`; รอ 500 ms ก่อนถ่าย `detail-desktop.png` ให้ dialog เปิดเสร็จ

ปัญหาที่เจอและแก้:

- E2E รอบแรก 20/21: `could not type into "เช็กเลขพัสดุ ไม่ต้องรู้ว่าขนส่งไหน"` หลังเพิ่ม dropdown ช่องพิมพ์มีชื่อแค่ hint (`เช่น EF123456789TH`) แก้ด้วย `Semantics(label: typedNumberTitle)` รอบช่องพิมพ์ (ดูโครง semantics ในเทสต์ชั่วคราวแล้วลบทิ้ง)
- ปุ่มใน `CarrierPicker` ใช้ `excludeSemantics` โดยไม่มี `onTap` ทำให้โปรแกรมอ่านหน้าจอกดไม่ได้ และ E2E กดแล้วไม่เลือกหรือไปโดนปุ่มอื่น (BEST) แก้โดยใส่ `onTap` ใน `Semantics` เทสต์ "screen readers can pick a carrier" ล้มเมื่อเอาการแก้ออก และผ่านเมื่อใส่คืน
- ภาพ `detail-desktop.png` เคยถ่ายระหว่าง dialog กำลังค่อย ๆ ขึ้น ดูโปร่ง ไม่ใช่สีพื้นผิด (`AppColors.surface` = `0xFFFFFFFF`)

ผล:

```text
$ fvm dart format --output=none --set-exit-if-changed lib test
Formatted 136 files (0 changed)
$ fvm flutter analyze
No issues found!
$ fvm flutter test
+224 ~2: All tests passed!
$ fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
✓ Built build/web
$ node --check e2e/run.mjs
(ผ่าน)
$ cd e2e && node run.mjs
21/21 scenarios passed (SKIP real bill)
$ E2E_ONLY="check all uses only free carriers" node run.mjs   (หลังเพิ่มการรอก่อนถ่ายภาพ)
PASS check all uses only free carriers; private carriers are checked here on request, then the failed one again
```

ดูภาพแล้วที่ 390 px และ 1280 px: `typed-detail-mobile.png`, `carrier-choice-mobile.png`, `carrier-picked-mobile.png`, `detail-desktop.png`, `checked-desktop.png`, `names-search-mobile.png`

ค้าง: ยังไม่ขึ้นเว็บจริง (รอเจ้าของสั่ง "อัปขึ้นเว็บจริง"), ถ้าได้ไฟล์โลโก้ทางการที่ใช้ได้ เปลี่ยนเฉพาะ `CarrierLogo`, ยังไม่ได้ดูภาพภาษาอังกฤษและจีนของการ์ดเลือกขนส่ง (ข้อความมีครบสามไฟล์ ARB)

## 35. เมนูบัญชีสมาชิกบนหัว `/track/` (2026-12-19)

เจ้าของเว็บขอให้มี dropdown บัญชีบนหัวเว็บทั้งหน้าเว็บและแอป (ฝั่ง Go อยู่ใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 32)

- `SiteInfo.member` (`MemberSummary`: เครดิต เกณฑ์เหลือน้อย เครดิตที่ใกล้หมดอายุ วันหมดอายุ รอตรวจ เปิดแจ้งโอนหรือไม่ และ `warnings`) อ่านจาก `site.member` ของ `/api/meta` เฉพาะเมื่อ `signedIn`
- `lib/features/site/widgets/account_menu.dart` (ใหม่): `AccountMenu` ปุ่ม "บัญชีของฉัน" กับป้ายเครดิต เมนูมีเครดิตคงเหลือ "เช็กขนส่งเอกชนได้อีก N เลข" คำเตือนข้อแรก จำนวนแจ้งโอนที่รอตรวจ บัญชีของฉัน เติมเครดิต แจ้งโอนเงิน (เมื่อเปิดรับโอน) และออกจากระบบ `SiteHeader` ใช้แทนปุ่มบัญชีเมื่อมีข้อมูลสมาชิก และจำกัดความกว้างบนจอสองแถว (`SiteLayout.brandMinWidth`)
- `TrackPage`: `_mayLeave` (ถามก่อนออกเมื่อมีบิล ใช้ร่วมกับลิงก์ส่วนหัว), `_onAccountAction`, เครดิตบนปุ่มใช้ค่าล่าสุดจาก `TrackingCheckBloc` จึงลดทันทีหลังเช็กในเว็บ
- `LinkOpener.post` (เว็บ: สร้างฟอร์ม POST แล้ว submit) ใช้กับ "ออกจากระบบ" ไป `/account/logout` เป็นการเปลี่ยนหน้า ไม่ใช่ fetch E2E ตรวจ `assertAppRequests` ก่อนกดออกจากระบบ
- `AppFormats.date` (วันที่แบบไม่มีเวลา ไทยใช้ พ.ศ.)
- ข้อความใหม่ 11 คีย์ใน 3 ไฟล์ ARB (`accountMenu*`, `accountWarn*`)
- เทสต์: `test/widgets/account_menu_test.dart` (ปุ่มไม่ล้นและอยู่แถวบนที่ 320/390/720/1280 px ทั้ง 3 ภาษา, เนื้อหาเมนูและลิงก์, เครดิตหมดและไม่เปิดรับโอน, คำเตือนหมดอายุพร้อมวันที่ พ.ศ., ออกจากระบบตอนมีบิลต้องยืนยันก่อน, ลำดับคำเตือนและ `withCredits`)
- E2E (scenario สมาชิก): เมนูบนหัวเว็บมือถือ (อยู่แถวบน ไม่ล้น คำเตือนเหลือน้อย ลิงก์ครบ Escape ปิดได้), หน้าบัญชีมือถือไม่ล้นเมื่อมีประวัติ, แจ้งโอน → หลังบ้านเห็นการ์ดและแถว → กดยืนยัน → หน้าบัญชีขึ้น "เติมแล้ว" 21 เครดิต กราฟ 30 วันมีแท่งวันนี้ 4 และชี้แล้วอ่านค่าได้, เมนูในแอปแสดง 21 เครดิตและออกจากระบบได้ ภาพใหม่ `account-menu-mobile.png`, `account-transfer-mobile.png`, `account-usage-desktop.png`, `account-desktop.png`, `backoffice-transfers.png`, `track-account-menu-mobile.png`

ปัญหาที่เจอและแก้:

- `flutter gen-l10n` ตัวที่ติดเครื่อง (ไม่ใช่ fvm) เขียนไปที่ `.dart_tool/flutter_gen` ไฟล์ใน `lib/l10n/generated` ไม่เปลี่ยน ใช้ `fvm flutter gen-l10n` แทน และลบ `.dart_tool/flutter_gen/gen_l10n` ที่เกิดขึ้น
- ปุ่มเมนูล้น 15 px ที่ 320/390 px ภาษาอังกฤษในเทสต์ ให้ชื่อปุ่มหดได้ (ellipsis) และจำกัดความกว้างปุ่มบนจอสองแถว
- E2E ค้างเพราะแท็บหน้าบัญชีอยู่หลังแท็บ `/track/` ใน context เดียวกัน ใส่ `bringToFront()` และ `goto` ที่ต่างกันแค่ `#transfer` รอ navigation ไม่จบ จึงตัดออก
- ภาพแรกของเมนูในแอปถ่ายระหว่างเมนูค่อย ๆ ขึ้น และปุ่มมีกรอบเทาเหลี่ยมตอนกด ใส่ `borderRadius` ให้ `PopupMenuButton` และรอ 500 ms ก่อนถ่าย

ผล:

```text
$ fvm dart format lib test
(จัดรูปแบบแล้ว)
$ fvm flutter analyze
No issues found!
$ fvm flutter test
+242 ~2: All tests passed!
$ fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
✓ Built build/web
$ cd e2e && node run.mjs
21/21 scenarios passed (SKIP real bill)
```

ค้าง: ยังไม่ขึ้นเว็บจริง (รอเจ้าของสั่ง "อัปขึ้นเว็บจริง"), ยังไม่ได้ดูภาพเมนูภาษาอังกฤษและจีนในเบราว์เซอร์จริง (widget test ตรวจทั้งสามภาษาแล้ว)

## 36. ขึ้นเว็บจริง (2026-12-19)

ข้อ 32–35 ของไฟล์นี้ขึ้น `https://track-batch.com/track/` แล้วพร้อมฝั่ง Go (รายละเอียดและผลอยู่ใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 33)

```text
$ deploy/deploy.sh root@119.59.113.125   (ใน ../api-trackbatch)
✓ Built build/web
active
local health 200
$ curl https://track-batch.com/track/
200
```

ค้าง: ยังไม่ได้ลองเมนูบัญชีใน `/track/` บนเว็บจริงด้วยบัญชีสมาชิกจริง

## 37. E2E ของหลังบ้านโฉมใหม่ (2026-12-19)

- ที่มา: หลังบ้านเปลี่ยนเป็นกราฟแท่ง/โดนัทและแชทมุมขวาล่าง (ข้อ 34 ของ `../api-trackbatch/docs/WORK_LOG.md`) สถานการณ์ members ต้องตรวจของใหม่
- ทำ (`e2e/run.mjs`, สถานการณ์ members)
  - หน้าภาพรวม 1280 px: มีกราฟ `visitors,split,checks,pool,revenue,sources` ครบตามลำดับ กราฟผู้เข้าชม 30 วัน แท่งยอดเติมเงินวันนี้ 1 แท่ง โดนัทที่มาของเครดิตมี "แจ้งโอน" 10 เครดิต ไม่มี `style=` ไม่ล้นจอ ชี้แท่งยอดเงินแล้วตัวอ่านค่าขึ้นยอดเป็นบาท
  - แชทมุมขวาล่าง: รอตัวเลขบนปุ่มเป็น 1 เปิดแผง เห็นรหัสสมาชิก เปิดบทสนทนา พิมพ์แล้วกด Enter ส่ง ข้อความขึ้นในแผงและตัวเลขบนปุ่มหายไป แล้วตรวจว่าข้อความถึงฝั่งลูกค้า
  - หน้าภาพรวม 390 px (`?days=7`): 7 วัน ไม่ล้นจอ พื้นหลังของ `.shell` ไม่มีแถบสีเข้ม
  - หน้าแชทเต็ม: หัวบทสนทนามีรหัสสมาชิก ไม่มีปุ่มแชทลอย
  - หน้าหลังบ้านที่อยู่เบื้องหลังต้อง `bringToFront()` ก่อนตรวจ เพราะ `admin.js` ถามข้อมูลเฉพาะตอนแท็บมองเห็น
- ภาพใหม่: `backoffice-dashboard.png`, `backoffice-dashboard-mobile.png`, `backoffice-chat-dock.png` (`backoffice-thread.png` ถ่ายจากหน้าแชทสองช่อง)
- ปัญหาที่เจอ: รอบแรกตรวจแท่งของกราฟเลขที่เช็ก แต่ตอนนั้นสถานการณ์ยังไม่ได้เช็กเลข จึงเปลี่ยนไปใช้กราฟยอดเงิน และยอดเงินแสดงเป็น "N บาท" ไม่ใช่สัญลักษณ์เงินบาท
- ผล
  - `E2E_ONLY="members:" node run.mjs`: 1/1 scenarios passed
  - `node run.mjs`: 21/21 scenarios passed (SKIP real bill)
- ไม่มีการเปลี่ยนโค้ด Flutter จึงไม่ได้ build ใหม่ ยังไม่ได้ deploy

## 38. E2E ของหน้าบัญชีสมาชิกโฉมใหม่ (2026-12-19)

- ที่มา: หน้า `/account` เปลี่ยนหน้าตา (ข้อ 35 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ทำ (`e2e/run.mjs`, สถานการณ์ members): หลังเข้าสู่ระบบ กดปุ่มคัดลอกรหัสสมาชิกแล้วอ่าน clipboard ต้องได้รหัสเดียวกัน (ให้สิทธิ์ clipboard กับ context ของผู้เยี่ยมชม), หลังแจ้งโอนการ์ด "แจ้งโอนรอตรวจ" เป็น 1, หลังอนุมัติเป็น 0 การ์ด "ใช้ไปใน 30 วัน" เป็น 4 เครดิต ประวัติมี 3 ก้อนสถานะ `active` และที่ 1280 px คอลัมน์ขวาอยู่ข้างคอลัมน์หลัก ตัวเลือกเดิม (`data-balance`, `data-checkable`, `data-transfer-row`, `.usage-bar`, `data-usage-readout`) ยังใช้ได้
- ผล
  - `E2E_ONLY="members:" node run.mjs`: 1/1 scenarios passed
  - `node run.mjs`: 21/21 scenarios passed (SKIP real bill)
- ดูภาพแล้ว: `account-desktop.png`, `account-usage-desktop.png`
- ไม่มีการเปลี่ยนโค้ด Flutter ยังไม่ได้ deploy

## 39. ขึ้นเว็บจริง (2026-12-19 18:19)

- ขึ้นพร้อมข้อ 36 ของ `../api-trackbatch/docs/WORK_LOG.md` (หลังบ้านโฉมใหม่และหน้าบัญชีสมาชิกใหม่) แอป Flutter ไม่เปลี่ยน แต่ `deploy.sh` build ใหม่ทุกครั้ง: `✓ Built build/web`
- ก่อนขึ้น: `fvm flutter analyze` No issues found, `fvm flutter test` All tests passed (241 ผ่าน ข้าม 2), E2E 21/21 passed
- หลังขึ้น: `https://track-batch.com/track/` และ `/api/meta` ได้ 200

## 40. ช่องโฆษณาหลายตำแหน่งในแอป และเลิกใช้กรอบโฆษณา Google (2026-12-19 22:50)

- คู่กับข้อ 38 ของ `../api-trackbatch/docs/WORK_LOG.md` (เจ้าของเว็บขอพื้นที่โฆษณาไม่จำกัด ลากวางในหลังบ้าน หมุนสไลด์อัตโนมัติ)
- `site_info.dart`: `SiteInfo.zones` (`Map<AdZone, ZoneInfo>`) แทน `sponsor`/`googleAd` ลบ `GoogleAdInfo`, `AdBoxSize` รับเฉพาะชื่อช่องที่รู้จัก `close` ที่เป็น a–z และป้ายที่มีรูป `/media/sponsor/` ช่องว่างถูกทิ้งยกเว้น `right`
- `ad_zone_box.dart` (แทน `sponsor_box.dart` และ `google_ad_box.dart`): `AdZoneBox` หมุนทุก 7 วินาทีด้วย `Timer.periodic` หยุดเมื่อชี้เมาส์หรือโฟกัส ไม่หมุนเมื่อ `MediaQuery.disableAnimationsOf` จุดเป็นปุ่มพร้อม tooltip/semantics `adShowSlide` (เพิ่มใน ARB ทั้ง 3 ภาษา)
- `track_page.dart`: วาง `top` บนสุด `middle` ใต้ช่องพิมพ์เลข `left`/`right` ลอยด้านข้างเมื่อจอ ≥ 1544 ไม่อย่างนั้นอยู่ก่อน `bottom` เหนือ footer `corner` เหนือปุ่มแชท ปิดช่องผ่าน `SitePreferences.closeAd(key)` เมื่อมีมุมขวาล่าง แถบขวาไม่สูงขั้นต่ำและรูปสูงไม่เกินความสูงจอ − 580 จอสูง < 800 ย้ายแถบขวาลงท้ายเนื้อหา (ตรงกับ `.has-corner` ของ CSS)
- ลบ `AdFrames` (`HtmlElementView` iframe, `postMessage`) ออกจาก `lib/core/browser` และ fakes
- เทสต์: `site_info_test` (อ่าน `zones` และกรองช่อง/ป้ายที่ไม่ปลอดภัย), `site_chrome_test` (ทุกช่องอยู่ถูกที่บนมือถือ เดสก์ท็อป จอกว้าง มุมอยู่เหนือปุ่มแชทและหายตอนเปิดแชท แถบขวาไม่ทับมุม หมุน 7 วินาที กดจุด semantics ของจุด ไม่หมุนเมื่อลดการเคลื่อนไหว จอเตี้ยย้ายแถบขวา ปิดทีละช่อง) ลบเทสต์กรอบ Google
- E2E: mock `adsbygoogle.js` แทน mock GPT ลบ `assertAdFrameRequests` `assertPrivacy` ตรวจ `adsbygoogle` ด้วย selector ของพื้นที่ว่างเป็น `.ad-zone-right .sponsor-empty` สถานการณ์ใหม่ "ad zones" (ลากวางจริงด้วยเมาส์ หมุนสไลด์ AdSense รอความยินยอม แอปไม่มี Google ปิดช่องตามไปทุกหน้า) แทนสถานการณ์กรอบ Google เดิม
- ผล: `fvm flutter analyze` No issues found!, `fvm flutter test` +241 ~2 All tests passed!, `fvm dart format --output=none --set-exit-if-changed lib test` 137 files (0 changed), `fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` ✓ Built build/web, `node run.mjs` 21/21 scenarios passed (ข้ามบิลจริง)
- ปัญหา: `flutter` ใน PATH เป็น 3.29 (pubspec ต้อง ≥ 3.35) ใช้ `.fvm/flutter_sdk/bin/flutter`, เทสต์ช่องกลางบนมือถือหา `TextField` ไม่เจอหลังเลื่อน (อยู่นอกจอ) ใช้ `find.byType(TypedNumberBar, skipOffstage: false)`, เทสต์นับกล่องหลังเลื่อนลงได้ 4 เพราะช่องบนถูก sliver ทิ้งไปแล้ว จึงตรวจช่องที่ยังเห็นแทน
- ยังไม่ขึ้นเว็บจริง

## 41. ขึ้นเว็บจริง: ช่องโฆษณาในแอป (2026-12-19 22:58)

- ขึ้นพร้อมข้อ 39 ของ `../api-trackbatch/docs/WORK_LOG.md` `deploy.sh` build ใหม่ด้วย `.fvm/flutter_sdk`: `✓ Built build/web`
- หลังขึ้น: `https://track-batch.com/track/` ได้ 200 CSP มี `frame-src 'none'` `/api/meta` ส่ง `site.zones` ตามรูปแบบใหม่

## 42. ขึ้นเว็บจริง: ขนส่งเอกชนเช็กผ่าน 17TRACK ได้ (2026-12-20 01:24)

- ขึ้นพร้อมข้อ 40 ของ `../api-trackbatch/docs/WORK_LOG.md` (เปลี่ยนเฉพาะ env ไม่ได้ build แอปใหม่)
- หลังขึ้น: `/api/meta` ส่งขนส่งเอกชนเป็น `trackingAvailable: true`, `metered: true` และ `quota.metered.available` = 17 แอปจึงเปิดปุ่ม "เช็กในเว็บ" ให้ขนส่งเหล่านี้ ส่วน "เช็กสถานะทั้งหมด" ยังส่งเฉพาะไปรษณีย์ไทย

## 43. ข้อความแบบใช้เครดิตอย่างเดียว (2026-12-20 02:31)

- คู่กับข้อ 41 ของ `../api-trackbatch/docs/WORK_LOG.md` เมื่อเว็บไม่แจกโควตาฟรีของขนส่งเอกชน (`quota.metered.monthlyLimit == 0`)
- `ServiceInfo.noFreeMetered` เลือก `meteredSectionBodyCredits` แทน `meteredSectionBody` (เดิมบอกว่าเช็กได้วันละจำนวนจำกัด) `MemberSummary.creditsOnly` อ่านจาก `site.member.creditsOnly` แล้วเมนูบัญชีใช้ `accountWarnEmptyCredits` แทน `accountWarnEmpty` (เดิมบอกว่าเหลือโควตาฟรีรายวัน)
- ARB 3 ภาษา + `fvm flutter gen-l10n`
- เทสต์: `account_menu_test.dart` (เทสต์ใหม่ตอนเครดิตหมดแบบไม่มีโควตาฟรี และ `creditsOnly` ใน `fromJson`/`withCredits`), `track_page_test.dart` (ข้อความส่วนขนส่งเอกชนทั้งแบบมีและไม่มีโควตาฟรี), `e2e/run.mjs` เลื่อนปุ่มคัดลอกรหัสสมาชิกมากลางจอก่อนกด
- ผล: `flutter analyze` No issues found, `flutter test` +242 ~2, `dart format` 137 files 0 changed, build `✓ Built build/web`, E2E 21/21

## 44. ขึ้นเว็บจริง: ข้อความแบบใช้เครดิตอย่างเดียว (2026-12-20 02:33)

- ขึ้นพร้อมข้อ 42 ของ `../api-trackbatch/docs/WORK_LOG.md` `deploy.sh` build ใหม่ด้วย `.fvm/flutter_sdk`: `✓ Built build/web`
- หลังขึ้น: `https://track-batch.com/track/` ได้ 200 `/api/meta` ส่ง `quota.metered.monthlyLimit` = 0 แอปจึงแสดง `meteredSectionBodyCredits` และ `meteredCreditsOnly` ให้คนที่ไม่มีเครดิต

## 45. ทุกขนส่งใช้เครดิต (2026-12-20 09:50)

- คู่กับข้อ 43 ของ `../api-trackbatch/docs/WORK_LOG.md` (`CHARGE_ALL_CARRIERS=true`): เซิร์ฟเวอร์ส่งทุกขนส่งรวมไปรษณีย์ไทยเป็น `metered: true` และบล็อก `site` มี `paidOnly: true`
- การทำงานของแอปไม่ต้องเปลี่ยน: ไม่มีขนส่งที่เช็กฟรี ปุ่ม "เช็กสถานะทั้งหมด" จึงไม่ขึ้นเมื่อมีรายการ ทุกเลขไปอยู่ในกล่องเช็กในเว็บ และส่งเฉพาะเมื่อกด "เช็กในเว็บ" ไม่เกินเครดิตที่มี
- ข้อความ: `SiteInfo.paidOnly`, `MemberSummary.paidOnly` (รับจาก `SiteInfo.fromJson` และคงไว้ใน `withCredits`) แล้ว `CheckActionsBar`/`_MeteredSection` ใช้ `meteredSectionTitlePaid` ("ยังไม่ได้เช็ก N เลข" แทน "ขนส่งเอกชน N เลข"), `meteredSectionBodyPaid`, `meteredCreditsOnlyPaid` และซ่อน `quotaInfo` (โควตาฟรีรายคนไม่ถูกใช้แล้ว) `ParcelDetailView` ใช้ `meteredCreditsOnlyPaid` `SiteFooter` ใช้ `footerFreePaid` เมนูบัญชีใช้ `accountMenuCheckablePaid` และ `accountWarnEmptyPaid`
- ARB 3 ภาษา (6 คีย์) + `fvm flutter gen-l10n`
- เทสต์: `track_page_test.dart` (ทุกขนส่งใช้เครดิต: ไม่มีปุ่มเช็กทั้งหมด ไม่ส่งอะไรเอง ข้อความ `*Paid` ส่วนท้าย และรายละเอียดไปรษณีย์ไทย), `account_menu_test.dart` (สองเทสต์ใหม่ + `paidOnly` ใน `fromJson`/`withCredits`), `site_info_test.dart` (`paidOnly` ถึงแขกและสมาชิก), E2E ข้อใหม่ "every carrier costs credits" (เซิร์ฟเวอร์จริงกับ mock: meta บอกทุกเจ้า metered, หน้า `/account` และ `/guide` ใช้ข้อความ `_paid`, ไปรษณีย์ไทยไม่ถูกเรียกจนกด "เช็กในเว็บ 6 เลข", เครดิตจาก 10 เหลือ 4 รวมเลขที่ 17TRACK เคยลงทะเบียนแล้ว) รอบแรกของ E2E ข้อนี้ล้มที่การเติมเครดิตในหลังบ้าน เพราะโควตาเครดิตที่ขายได้เป็น 0 จึงตั้งโควตาก่อน ภาพ `e2e/output/paid-mobile.png` ตรวจแล้ว: กล่อง "ยังไม่ได้เช็ก 6 เลข" กับปุ่ม "เช็กในเว็บ 6 เลข" ไม่มีปุ่มเช็กทั้งหมด
- ผล: `flutter analyze` No issues found, `flutter test` +246 ~2, `dart format` 137 files 0 changed, build `✓ Built build/web`, E2E 22/22 (ข้อใหม่ "every carrier costs credits" ผ่าน)

## 46. เช็กเลขเดิมซ้ำฟรี 30 วัน (2026-12-20 14:40)

- คู่กับข้อ 44 ของ `../api-trackbatch/docs/WORK_LOG.md`: สมาชิกจ่าย 1 เครดิตต่อเลขครั้งแรก แล้วเช็กเลขเดิมซ้ำฟรี 30 วัน เซิร์ฟเวอร์ส่ง `site.freeRecheckDays`
- แอปไม่รู้ว่าเลขไหนจ่ายแล้ว (เซิร์ฟเวอร์จำเป็น HMAC) จึงให้สมาชิกที่เข้าสู่ระบบกด "เช็กในเว็บ" ได้ทุกเลขแม้เครดิตหมด: `SiteInfo.freeRecheckDays` (นับเฉพาะ `paidOnly`), `_recheckDaysFor` ใน `track_page.dart`, ปุ่มรวมส่งทุกเลขที่ยังไม่เช็กด้วย `TrackingCheckRequested(stopOnQuota: false)` ให้ BLoC ส่งชุดถัดไปต่อแม้เจอ `quota_exceeded` แล้วแสดง `blockingQuotaExceeded` ตอนจบ `_checkOptionOf` ให้ปุ่มรายแถวขึ้นแม้เครดิตเป็น 0
- ข้อความ ARB 3 ภาษา: `meteredSectionBodyPaid` รับ `{days}`, ใหม่ `meteredRecheckOnly` (เครดิตหมดแต่เลขเดิมยังเช็กซ้ำได้) และ `checkInSiteRecheckHint` (รายละเอียดพัสดุ) + `fvm flutter gen-l10n`
- เทสต์: `track_page_test.dart` ใหม่ "a member with no credits left can still re-check numbers already paid for" (เครดิต 0 ปุ่มยังขึ้น ส่งครบทุกเลขหลายชุดแม้ชุดแรกมี `quota_exceeded` แล้วขึ้นข้อความเครดิตหมด), ข้อเดิมของโหมดทุกขนส่งใช้เครดิตใช้ข้อความ `{days}`, `site_info_test.dart` ("free re-check days count only in paid-only mode"), E2E ข้อ "every carrier costs credits" เพิ่มรอบเช็กซ้ำในแท็บใหม่ (เซิร์ฟเวอร์ตั้ง `CACHE_TTL=0s` ให้ไม่ได้ผลจากแคช) ไปรษณีย์ไทยถูกถามอีกรอบและเครดิตยังเท่าเดิม และตรวจหน้า `/privacy`
- ผล: `flutter analyze` No issues found, `flutter test` +248 ~2, `dart format` 137 files 0 changed, build `✓ Built build/web`, E2E 22/22
- ยังไม่ได้ขึ้นเว็บจริง รอคำสั่ง deploy

## 47. E2E แพ็กกำหนดเอง (2026-12-20 16:40)

- คู่กับข้อ 45 ของ `../api-trackbatch/docs/WORK_LOG.md` (ลูกค้าพิมพ์จำนวนเครดิตเองที่ `/account` ราคาตามขั้นแพ็ก ขั้นต่ำ 50) แอปไม่ต้องเปลี่ยน เพราะปุ่มเติมเครดิตเปิดหน้า `/account` อยู่แล้ว
- `e2e/run.mjs` ข้อใหม่ "custom pack: a member types an amount, sees the tier price, chooses it and reports the transfer": หลังบ้านตั้งแพ็ก 100:199, 500:890, 1000:1590 โควตา 2,000 บัญชีรับโอน สมาชิกพิมพ์ 700 เห็นราคา 1,246 บาททันที 999 เห็น 1,590 บาท เลือกแล้วกล่องยอดโอนและฟอร์มแจ้งโอนเป็น 700 หน้าไม่ล้นจอมือถือ แจ้งโอนแล้วหลังบ้านเห็น 700 เครดิต 1,246 บาท ภาพ `e2e/output/account-custom-mobile.png`
- ผล: E2E 23/23 (ไม่ได้แก้โค้ด Dart จึงไม่ได้รัน `flutter test` ใหม่ ผลล่าสุดยังเป็น +248 ~2 จากข้อ 46 และใช้ `build/web` จากข้อ 46)

## 48. ขึ้นเว็บจริงพร้อมข้อ 46–47 (2026-12-20 16:42)

- คู่กับข้อ 46 ของ `../api-trackbatch/docs/WORK_LOG.md` ก่อนขึ้น `flutter analyze` ไม่มีปัญหา `flutter test` +248 ~2 `deploy/deploy.sh` build `build/web` ใหม่และส่งขึ้น `/opt/trackbatch/web/`
- ตรวจ: `https://track-batch.com/track/` ได้ 200, `/api/meta` ส่ง `freeRecheckDays: 30` ให้แอปเปิดปุ่มเช็กซ้ำฟรีสำหรับสมาชิก

## 49. โลโก้จริงของขนส่งในแอป (2026-12-20 16:55)

- คู่กับข้อ 47 ของ `../api-trackbatch/docs/WORK_LOG.md` เจ้าของเว็บขอใช้โลโก้จริงแทนป้ายตัวอักษร
- `assets/carriers/<code>.png` 9 ไฟล์ (192×192 พื้นขาว รวม 96 KB) ประกาศใน `pubspec.yaml` ที่มาและวิธีปรับอยู่ใน `docs/ARCHITECTURE.md` หัวข้อ "โลโก้ขนส่ง"
- `CarrierBadges.logoAsset(carrier)` (null สำหรับ `other`) `CarrierLogo` แสดง `Image.asset` บนพื้นขาว ตัดมุมโค้ง เส้นขอบบางวาดทับ ขนาดเท่าเดิมทุกจุดที่ใช้ (20–48 px) โหลดไม่ได้กลับไปใช้ป้ายตัวอักษรเดิม (`_TextMark`) `other` ยังเป็น ? สีเทา ไฟล์มาจาก `/track/assets/...` ของเราเอง ไม่โหลดจากเว็บอื่น (`assertAppRequests` ยังผ่าน)
- เทสต์ใหม่ `test/widgets/carrier_logo_test.dart`: ทุกขนส่งมีไฟล์ใน bundle และเป็น PNG, `other` ไม่มี, ขนส่งแสดงรูปตามขนาดที่ขอและไม่มีตัวอักษรเดิม, `other` แสดง ?
- แก้เอกสาร: ARCHITECTURE (หัวข้อโลโก้ขนส่งเขียนใหม่ พร้อมตารางที่มา), SHARED_WIDGETS (`CarrierLogo`), `CLAUDE.md`
- ผล: `flutter analyze` No issues found!, `dart format --output=none --set-exit-if-changed lib test` 138 files (0 changed), `flutter test` +251 ~2 All tests passed!, build `✓ Built build/web` (มี `assets/assets/carriers/` ครบ 9 ไฟล์), `node run.mjs` 23/23 ภาพ `e2e/output/carrier-choice-mobile.png` และ `checked-desktop.png` ตรวจแล้ว โลโก้ขึ้นในตัวเลือกขนส่งและตาราง
- ขึ้นเว็บจริงแล้ว ดูข้อถัดไป

## 50. ขึ้นเว็บจริง: โลโก้ขนส่งในแอป (2026-12-20 17:00)

- คู่กับข้อ 48 ของ `../api-trackbatch/docs/WORK_LOG.md` `deploy/deploy.sh` build `build/web` ใหม่และส่งขึ้น `/opt/trackbatch/web/` ไฟล์ `/track/assets/assets/carriers/*.png` ทั้ง 9 ไฟล์ได้ 200 `image/png` และ `/track/` ได้ 200

## 51. ลิงก์ "ข้อตกลงและการคืนเงิน" ใน footer ของแอป (2026-12-20 17:50)

- คู่กับข้อ 49 ของ `../api-trackbatch/docs/WORK_LOG.md` (หน้า `/terms` ที่ Stripe ต้องใช้) footer ของแอปต้องตรงกับเว็บ จึงเพิ่ม `SitePage.terms` (`/terms`) และ `navTerms` ใน ARB 3 ภาษา ต่อจากลิงก์ความเป็นส่วนตัว
- `test/widgets/site_chrome_test.dart`: กดลิงก์ใน footer แล้วไป `/terms`
- ปัญหาที่เจอ: "a bill photo is read on the device and shown in the details" ล้ม เพราะ footer มือถือสูงขึ้นหนึ่งบรรทัด ตำแหน่งเลื่อนเปลี่ยน ป้าย "รูปภาพ" ของแถวจึงไม่ถูกสร้าง (อยู่นอกช่วงที่ list สร้างไว้) ลองถอยการแก้ footer ออกแล้วเทสต์ผ่าน จึงแก้เทสต์ให้เลื่อนไปหาป้ายก่อนตรวจ ไม่ใช่บั๊กของแอป
- E2E รอบแรก 22/23: "rows without a carrier are detected by the tracking service" หมดเวลารอข้อความ รันข้อนั้นเดี่ยว 2 ครั้งผ่านทั้งคู่ (ช้าเพราะโหลดเครื่องตอนรันทั้งชุด)
- ผล: `flutter analyze` No issues found!, `dart format` 138 files (0 changed), `flutter test` +251 ~2 All tests passed!, build `✓ Built build/web`, E2E รอบแรก 22/23 (ข้อ "rows without a carrier" หมดเวลารอ รันเดี่ยว 2 ครั้งผ่าน) รอบสอง `node run.mjs` 23/23
- ยังไม่ได้ขึ้นเว็บจริง

## 52. ขึ้นเว็บจริง: ลิงก์ "ข้อตกลงและการคืนเงิน" ในแอป (2026-12-20 21:27)

- คู่กับข้อ 50 ของ `../api-trackbatch/docs/WORK_LOG.md` (Stripe PromptPay QR และหน้า `/terms`) `deploy/deploy.sh` build `build/web` ใหม่ (`✓ Built build/web`) และส่งขึ้น `/opt/trackbatch/web/` `/track/` ได้ 200 ลิงก์ footer ของแอปไปหน้า `/terms` ที่ได้ 200

## 53. E2E: mock Stripe ตามรุ่น endive (2026-12-20 21:50)

- คู่กับข้อ 52 ของ `../api-trackbatch/docs/WORK_LOG.md` (Stripe รุ่น `2026-12-16.endive` เลิกรับ `payment_method_types` เว็บจริงจึงเปิดหน้าชำระเงินไม่ได้) `e2e/mock_providers.mjs` ตอบ 400 เหมือน Stripe จริงเมื่อเจอ `payment_method_types[0]` อ่าน `allowed_payment_method_types[0]` และเก็บ header `Stripe-Version` `run.mjs` ตรวจว่า session เป็น `promptpay` และรุ่น `2026-12-16.endive`
- ผล: `node --check` ผ่านทั้งสองไฟล์, `E2E_ONLY="members: Google sign-in" node run.mjs` 1/1 ผ่าน

## 54. ปุ่ม "เช็กในเว็บ" → "เช็กเลย" สีฟ้าเต็มและบอกจำนวนเครดิต (2026-12-20)

- เจ้าของเว็บส่งภาพการ์ด "ยังไม่ได้เช็ก 27 เลข" กับปุ่มในรายละเอียด บอกว่าคำว่า "เช็กในเว็บ" ทำให้คนงง ขอให้ปุ่มเด่นและบอกว่าเสียกี่เครดิต เลือกคำว่า "เช็กเลย" จาก 3 แบบที่เสนอ
- ARB 3 ภาษา: `checkMeteredButton` "เช็กเลย {count} เลข", ใหม่ `checkMeteredCreditsButton(count, credits)` "เช็กเลย {count} เลข · ไม่เกิน {credits} เครดิต" (plural ตาม credits เพื่อให้อังกฤษเป็น "1 credit"), `checkMeteredFreeButton(count)` "· ไม่หักเครดิต", `checkInSiteButton` "เช็กเลย", ใหม่ `checkInSiteCreditButton` "เช็กเลย · 1 เครดิต", `checkInSiteHint`/`checkInSiteCreditHint`/`checkInSiteRecheckHint` สั้นลงและไม่มีคำว่า "เช็กในเว็บ", `meteredAvailableToday`/`meteredUsedUp` พูดถึง "โควตาฟรี" แทน, `meteredSectionBodyPaid`/`detailNotCheckedMetered` อ้างชื่อปุ่มใหม่ en "Check now", zh "立即查询"
- `check_actions_bar.dart` (`_MeteredSection`): ปุ่มรวมเป็น `AppButtonVariant.primary` (เดิม secondary) ข้อความ: ใช้เครดิต → `checkMeteredCreditsButton(toCheck, min(toCheck, available))` เครดิตหมดแต่เช็กซ้ำฟรีได้ → `checkMeteredFreeButton` โควตาฟรี → `checkMeteredButton` บอกได้แค่ "ไม่เกิน" เพราะแอปไม่รู้ว่าเลขไหนเช็กซ้ำฟรี `parcel_detail_view.dart`: `checkInSiteCreditButton` เมื่อ `usingCredits` และยังมีเครดิต
- เทสต์: "members spend credits..." ตรวจว่าปุ่มในรายละเอียดเป็น "เช็กเลย · 1 เครดิต" และปุ่มรวม "เช็กเลย 3 เลข · ไม่เกิน 3 เครดิต" เป็น `AppButtonVariant.primary`, "a member with no credits left..." กดปุ่ม `checkMeteredFreeButton` E2E กดปุ่มตามข้อความใหม่ (สมาชิกเครดิต 10: `checkMeteredCreditsButton`, เช็กรอบสองใช้ `min(count, 10 - count)` หรือปุ่มไม่หักเครดิตถ้าเหลือ 0) ภาพ `e2e/output/paid-mobile.png` แสดงปุ่มสีฟ้า "เช็กเลย 6 เลข · ไม่เกิน 6 เครดิต"
- แก้เอกสาร: `CLAUDE.md`, README, ARCHITECTURE (ชื่อปุ่มและกติกาข้อความ)
- ผล: `flutter gen-l10n` ผ่าน, `flutter analyze` No issues found!, `dart format lib test` 138 files (0 changed), `flutter test` +251 ~2 All tests passed! (รอบแรก 3 เทสต์ล้มเพราะยังหาข้อความเดิม แก้เทสต์แล้วผ่าน), build `✓ Built build/web`, E2E `node run.mjs` 23/23
- ยังไม่ได้ขึ้นเว็บจริง

## 55. "เครดิตไม่พอ" แทน "เกินโควตาวันนี้" เมื่อเครดิตหมด (2026-12-20)

- เจ้าของเว็บเจอ "เช็กไม่สำเร็จ / เกินโควตาวันนี้" ทั้งที่สาเหตุคือเครดิต 0 (การซื้อก่อนแก้ Stripe ล้มเหลวทั้งหมด) เซิร์ฟเวอร์จึงเพิ่มรหัส `credits_required` (ข้อ 54 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- `TrackingErrorCode.creditsRequired`, `result_texts.dart` → `errorCreditsRequired`, `BlockingIssue.creditsRequired` → `blockingCreditsRequired` ใน `check_actions_bar.dart` `TrackingCheckBloc._refusalOf` เลือกแถบเตือนจากผลแต่ละชุด (มี `credits_required` ก่อน ไม่งั้น `quota_exceeded`) แทนตัวแปร `quotaRanOut` เดิม ยังหยุดหรือส่งต่อตาม `stopOnQuota` เหมือนเดิม
- ARB 3 ภาษา: `errorCreditsRequired` "เครดิตไม่พอ เติมเครดิตแล้วเช็กอีกครั้ง" / "Not enough credits. Top up, then check again." / "点数不足，请充值后重新查询" และ `blockingCreditsRequired` (บอกว่ารายการที่เช็กแล้วยังอยู่ เติมเครดิตที่หน้าสมาชิกแล้วกด “เช็กเลย” อีกครั้ง หรือกด “เปิดเว็บขนส่ง”)
- เทสต์: bloc "running out of credits says so instead of the daily quota" (ชุดที่มีทั้งสองรหัสได้ `creditsRequired` และหยุด) และ "keeps sending past refused numbers when re-checks may be free" (`stopOnQuota: false` ส่งครบ 3 ชุด) widget "a member with no credits left can still re-check numbers already paid for" ใช้ `credits_required` แล้วตรวจแถบ `blockingCreditsRequired`, ไม่มี `blockingQuotaExceeded`, รายละเอียดมี `errorCreditsRequired` (รอบแรกล้มเพราะข้อความขึ้นทั้งในแถวและรายละเอียด ใช้ `findsWidgets`) E2E ดูข้อ 54 ฝั่ง Go
- แก้เอกสาร: `CLAUDE.md`, ARCHITECTURE (เช็กซ้ำฟรี)
- ผล: `flutter gen-l10n` ผ่าน, `flutter analyze` No issues found!, `dart format lib test` 138 files (0 changed), `flutter test` +253 ~2 All tests passed!, build `✓ Built build/web`, E2E: `node run.mjs` 23/23 scenarios passed (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ขึ้นเว็บจริง

## 56. ขึ้นเว็บจริง: ปุ่ม "เช็กเลย" และ "เครดิตไม่พอ" (2026-12-20 22:25)

- เจ้าของเว็บพิมพ์ "deploy" หลังเทสต์ครบ (Go 18 แพ็กเกจ, Flutter +253 ~2, E2E 23/23)
- สำรองก่อน: `systemctl start trackbatch-backup.service` → `success`, ไฟล์ใหม่ `trackbatch-20261220-2225.db.gz` (เวลาเซิร์ฟเวอร์ 22:25)
- `deploy/deploy.sh root@119.59.113.125` → build Flutter (`✓ Built build/web`) + Go, rsync, restart → `active`, `local health 200`
- ตรวจหลังขึ้น: `/`, `/guide`, `/privacy`, `/terms`, `/account`, `/track/`, `/api/meta` ตอบ 200 ทุกหน้า, `/track/main.dart.js` มี `credits_required` (3 ที่), หน้าแรกภาษาไทยมี “เช็กเลย” และไม่มี "เช็กในเว็บ", `/account` แบบไม่ได้เข้าสู่ระบบไม่มี `data-buy-dialog` (ถูกต้อง หน้าต่างมีเฉพาะสมาชิก), journal หลัง restart มี `members enabled payments=true` และไม่มี ERROR
- ยังต้องทำ: ให้เจ้าของเว็บลองซื้อจริงหนึ่งครั้ง แล้วดู journal กับ Event deliveries ของ Stripe (ต้องตอบ 200) และเครดิตเข้าบัญชี รายละเอียดฝั่งเซิร์ฟเวอร์อยู่ในข้อ 55 ของ `../api-trackbatch/docs/WORK_LOG.md`

## 57. E2E: โควตาเครดิตไม่บล็อกการขายแล้ว (2026-12-21)

- ฝั่งเซิร์ฟเวอร์เลิกบล็อกการขายเมื่อเกินโควตา และการ์ด "เครดิตที่ยังขายได้" ในหลังบ้านแสดงยอดจริงที่ติดลบได้ (ข้อ 56 ของ `../api-trackbatch/docs/WORK_LOG.md`) แอป Flutter ไม่ต้องแก้
- `e2e/run.mjs`: ข้อ members หลังอนุมัติแจ้งโอน ตั้งโควตาเป็น 1 แล้วตรวจการ์ด `[data-for-sale]` ว่าติดลบ ตัวเลขตรงกับ `data-for-sale` มี `needs-action` คำเตือน `admin.dash.pool_over` ถูกจำนวน และไม่ล้นจอ ภาพ `e2e/output/backoffice-pool-over.png` ภาพรวมต้องมี `[data-chart=pool] [data-chart-alert]` ข้อความเดียวกัน ข้อ custom pack: ช่วงที่คาดเปลี่ยนจาก 50–2,000 (โควตา) เป็น 50–1,000,000
- ผล: `node --check e2e/run.mjs` ผ่าน, `E2E_ONLY="members: Google sign-in" node run.mjs` 1/1, `E2E_ONLY="custom pack"` 1/1, `E2E_ONLY="every carrier costs credits"` 1/1, แล้ว `node run.mjs` ครบ 23/23 scenarios passed (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ขึ้นเว็บจริง

## 58. E2E: ประวัติการซื้อและใบเสร็จในหลังบ้าน (2026-12-21)

- ฝั่งเซิร์ฟเวอร์เพิ่มหน้า "ประวัติการซื้อ" `/sales` และใบเสร็จ `/sales/{id}` ที่พิมพ์ได้ (ข้อ 57 ของ `../api-trackbatch/docs/WORK_LOG.md`) แอป Flutter ไม่ต้องแก้
- `e2e/run.mjs`: ข้อ members หลังตรวจโควตาติดลบ เปิด `/sales` ต้องมี 3 แถว `[data-sale]` และสรุป "3 รายการ · รวม 50 บาท" กดเปิดใบเสร็จล่าสุด ต้องเป็น RC-000003 ชื่อแท็บขึ้นต้นด้วยเลขเดียวกัน ปุ่มพิมพ์แสดง มีรหัสสมาชิกและยอดเงินรูปแบบ `0.00` จำลอง media print แล้วตรวจว่าเมนูข้าง ปุ่ม และแชทเป็น `display:none` ส่วนใบเสร็จยังแสดง บันทึก `e2e/output/backoffice-sales.png`, `e2e/output/backoffice-receipt.png`, `e2e/output/receipt.pdf`
- ผล: `E2E_ONLY="members: Google sign-in" node run.mjs` 1/1 แล้ว `node run.mjs` ครบ 23/23 scenarios passed (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ขึ้นเว็บจริง

## 59. E2E: เลขที่ 17TRACK ปฏิเสธได้เครดิตคืน (2026-12-21)

- ฝั่งเซิร์ฟเวอร์คืนเครดิตให้ทุกเลขที่ไม่ได้ผลกลับมา (ข้อ 58 ของ `../api-trackbatch/docs/WORK_LOG.md`) แอป Flutter ไม่ต้องแก้
- ปัญหาเดิมของเทสต์: ระบบจำลอง 17TRACK (`e2e/mock_providers.mjs`) ปฏิเสธเลขที่มี `0004` แค่ครั้งแรกของทั้งรอบ ถ้ารันครบทุกข้อ ข้อโควตาฟรีใช้ครั้งนั้นไปแล้ว ถ้ารันข้อเดียวด้วย `E2E_ONLY` ข้อเครดิตจะเจอการปฏิเสธเอง ผลจึงขึ้นกับลำดับ และตัวเลขที่คาดไว้นับเลขที่ถูกปฏิเสธว่าเสียเครดิต
- `e2e/mock_providers.mjs`: ส่ง `rejectedOnce` ออกมาให้เทสต์ล้างได้ `e2e/run.mjs` ข้อ members: ล้าง `rejectedOnce` ก่อนเช็ก 4 เลขด้วยเครดิต ตรวจว่า TH10004SYN0004 ถูกปฏิเสธในรอบนี้ และเครดิตเหลือ 7 (ไม่ใช่ 6) ตัวเลขถัดไปเลื่อนตาม: หลังเติมเอง 12, ปุ่มบัญชีและคำเตือนเครดิตน้อย 12, หลังอนุมัติแจ้งโอน 22, ใช้วันนี้ 3, เมนูบัญชีในแอป 22 ข้อ every carrier: ล้าง `rejectedOnce` ก่อนเช็ก แล้วคาดเครดิต `10 − count + 1` หลังเช็กซ้ำคาด `10 − count` (เลขที่จ่ายแล้วฟรี เลขที่ได้คืนเสีย 1 เครดิตเมื่อได้ผล)
- ระหว่างทำ: ลองตรวจข้อความ "ผู้ให้บริการไม่รับเลขนี้" ใน semantics ของหน้า แต่แถวนั้นอยู่นอกจอจึงหาไม่เจอ เปลี่ยนเป็นตรวจ `mock.rejectedOnce` แทน (การแสดงเลขที่ไม่สำเร็จมีข้อโควตาฟรีตรวจอยู่แล้ว) ข้อ members ล้มที่กราฟการใช้ ("ใช้ 3 เครดิต") และเมนูบัญชีในแอป ("21 เครดิต") เพราะตัวเลขเลื่อน แก้ตัวเลขที่คาดแล้ว
- ผล: `node --check` ผ่านทั้งสองไฟล์, `E2E_ONLY="every carrier costs credits"` 1/1, `E2E_ONLY="members: Google sign-in"` 1/1, `E2E_ONLY="check all uses only free carriers"` 1/1, แล้ว `node run.mjs` ครบ 23/23 scenarios passed (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ขึ้นเว็บจริง

## 60. ขึ้นเว็บจริงพร้อมเซิร์ฟเวอร์ (2026-12-21 09:36)

- `../api-trackbatch/deploy/deploy.sh` build แอปนี้ใหม่ (`✓ Built build/web`) และส่งขึ้นพร้อมเซิร์ฟเวอร์ (ข้อ 59 ของ `../api-trackbatch/docs/WORK_LOG.md`) โค้ด Flutter ไม่เปลี่ยนตั้งแต่ข้อ 56 รอบนี้เปลี่ยนเฉพาะ E2E (ข้อ 57–59)
- ตรวจหลังขึ้น: `/track/` และ `/track/main.dart.js` ตอบ 200
- ยังไม่ได้ commit

## 61. สมาชิกที่เครดิตหมด: ปุ่ม "เช็กซ้ำเลขเดิมฟรี" ขึ้นเฉพาะเมื่อมีเลขให้เช็กซ้ำจริง (2026-12-21)

- เจ้าของเว็บส่งภาพปุ่ม "เช็กเลย 27 เลข · ไม่หักเครดิต" แล้วถามว่าทำไมไม่หัก ทั้งที่ยังไม่เคยเช็ก สาเหตุ: ปุ่มนี้ขึ้นเมื่อสมาชิกมีเครดิต 0 และเว็บเปิดเช็กซ้ำฟรี (`recheckFree`) แอปไม่รู้ว่าเลขไหนเคยจ่าย (เซิร์ฟเวอร์จำเป็น HMAC และแอปไม่ส่งเลขก่อนผู้ใช้กด) จึงใส่จำนวนทุกเลข กดแล้วเลขใหม่ได้ `credits_required` ไม่ได้เช็กฟรีจริง ข้อความจึงทำให้เข้าใจผิด ขั้นแรกเปลี่ยนชื่อปุ่ม แล้วเจ้าของเว็บแย้งว่า "แต่ยังไม่เคยเช็คนะ" จึงซ่อนปุ่มเมื่อไม่มีเลขให้เช็กซ้ำ
- ARB 3 ภาษา: `checkMeteredFreeButton` ไม่มี placeholder แล้ว th "เช็กซ้ำเลขเดิมฟรี", en "Re-check past numbers free", zh "免费重查已查过的单号" `check_actions_bar.dart` ใช้ getter ใหม่
- `AccountInfo.freeRechecks` อ่าน `account.freeRechecks` จากเซิร์ฟเวอร์ (ข้อ 60 ของ `../api-trackbatch/docs/WORK_LOG.md`) `_recheckDaysFor` คืนจำนวนวันเฉพาะเมื่อเข้าสู่ระบบและ `freeRechecks > 0` ไม่อย่างนั้นแอปทำเหมือนไม่มีเช็กซ้ำฟรี: ส่งไม่เกินเครดิตและหยุดเมื่อเครดิตหมด เครดิต 0 จึงไม่มีปุ่มเช็ก มีแค่ `meteredCreditsOnlyPaid` และปุ่ม "เติมเครดิต" ในรายละเอียดพัสดุก็ไม่มีปุ่ม "เช็กเลย"
- เทสต์: widget test ใหม่ "a member with no credits who never checked a number is offered a top-up, not a free check" (ไม่มีปุ่มเช็กฟรี ไม่มี `meteredRecheckOnly` มีปุ่มเติมเครดิต ไม่ส่งคำขอ) "a member with no credits left can still re-check..." ตั้ง `freeRechecks: 3` แล้วกดปุ่มตามชื่อใหม่ `http_tracking_repository_test` อ่าน `freeRechecks` E2E ข้อ every carrier: ก่อนเติมเครดิต สมาชิกใหม่อัปโหลดบิลแล้วต้องไม่เห็นปุ่มเช็กฟรี เห็นปุ่มเติมเครดิต และ `/api/meta` ได้ `freeRechecks: 0` (ภาพ `e2e/output/no-credits-new-member-mobile.png`) หลังเช็กครั้งแรก `freeRechecks` = จำนวนเลข − 1 (เลขที่ถูกปฏิเสธได้เครดิตคืนจึงไม่นับ) หลังเช็กซ้ำ = จำนวนเลข ก่อนขั้น "broke" สมาชิกเครดิต 0 ที่มีเลขจ่ายแล้วเห็นปุ่ม "เช็กซ้ำเลขเดิมฟรี" กดแล้วเช็กครบทุกเลข เครดิตยังเป็น 0 (ภาพ `e2e/output/no-credits-mobile.png`) ดูภาพทั้งสองแล้ว ปุ่มอยู่บรรทัดเดียวบนจอ 390 px (ดูด้วยตาเฉพาะภาษาไทยบนมือถือ ยังไม่ได้ดูภาษาอังกฤษ จีน และจอ desktop)
- แก้เอกสาร: `CLAUDE.md` (กฎส่งทุกเลขเมื่อ `freeRechecks > 0`), `docs/ARCHITECTURE.md` (ชื่อปุ่ม เงื่อนไข `_recheckDaysFor`)
- ผล: `fvm flutter gen-l10n` ผ่าน, `dart format` ไม่มีไฟล์ค้าง, `fvm flutter analyze` No issues found, `fvm flutter test` +254 ~2 All tests passed, `fvm flutter build web ...` ✓ Built build/web, `E2E_ONLY="every carrier costs credits"` 1/1, แล้ว `node run.mjs` ครบ 23/23 scenarios passed (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ขึ้นเว็บจริง

## 62. ขึ้นเว็บจริงพร้อมเซิร์ฟเวอร์ (2026-12-21 11:14)

- `../api-trackbatch/deploy/deploy.sh` build แอปนี้ใหม่ (`✓ Built build/web`) พร้อมข้อ 61 แล้วส่งขึ้นพร้อมเซิร์ฟเวอร์ (ข้อ 61 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ตรวจหลังขึ้น: `/track/` ตอบ 200 และ `/track/main.dart.js` มี `freeRechecks`
- ยังไม่ได้ commit

## 63. E2E: หลังบ้านดูยอดเครดิตของสมาชิก คืนเครดิต และบันทึกเครดิต (2026-12-24)

- เซิร์ฟเวอร์เพิ่มหน้า "สมาชิก" และ "บันทึกเครดิต" พร้อมฟอร์ม "คืนเครดิตให้ลูกค้า" ดูข้อ 62 ของ `../api-trackbatch/docs/WORK_LOG.md` แอป Flutter ไม่ได้แก้
- `e2e/run.mjs` ข้อ every carrier เพิ่มขั้นหลัง "broke":
  - owner เปิด `/trackbatch-admin/members` แถวของสมาชิกต้องเป็น ได้รับ 10 ใช้ไป 10 คงเหลือ 0 และหน้าไม่ล้นจอ
  - กดเข้าหน้าสมาชิก บันทึกต้องมีการเช็กอย่างน้อย 3 ครั้ง ไม่มีรายการค้าง มีสาเหตุ "ผู้ให้บริการไม่รับเลข" ของเลขที่ mock ปฏิเสธ และ "เช็กซ้ำฟรี {count}"
  - คืน 2 เครดิต (เหตุผล system_error บันทึก "e2e system error") แล้วต้องขึ้น flash คงเหลือ 2 รายการล่าสุดมีที่มา "ทีมงานคืนให้" บันทึก และชื่อ owner และ `/api/meta` ของสมาชิกได้ `credits: 2`
  - หน้าสมาชิกบนจอมือถือไม่ล้นจอ
  - `/log?show=refunds` มีแต่การเช็กที่มีการคืน
- ภาพใหม่ใน `e2e/output/`: `backoffice-members.png`, `backoffice-member.png`, `backoffice-member-mobile.png`, `backoffice-log.png` ดูด้วยตาแล้ว (ภาษาไทย) รอบแรกช่องเหตุผลบนจอกว้างตัดข้อความ และตารางบันทึกบนมือถือบีบคอลัมน์ แก้ CSS ฝั่งเซิร์ฟเวอร์แล้วตารางเลื่อนข้างได้ ข้อความไม่ตัด
- ผล:
  - `E2E_ONLY="every carrier costs credits" node run.mjs` ผ่าน 1/1 สองรอบ (ก่อนและหลังแก้ CSS)
  - `node run.mjs` ผ่าน 23/23 (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL) ใช้ `build/web` เดิมจากข้อ 62 เพราะไม่ได้แก้ `lib/`
- ยังไม่ได้ขึ้นเว็บจริงและยังไม่ได้ commit

## 64. ขึ้นเว็บจริงพร้อมเซิร์ฟเวอร์ (2026-12-24 13:59)

- `../api-trackbatch/deploy/deploy.sh` build แอปนี้ใหม่ (`✓ Built build/web`) แล้วส่งขึ้นพร้อมเซิร์ฟเวอร์ (ข้อ 63 ของ `../api-trackbatch/docs/WORK_LOG.md`) `lib/` ไม่ได้แก้ตั้งแต่ข้อ 62
- ตรวจหลังขึ้น: `/track/` ตอบ 200
- ยังไม่ได้ commit

## 65. ตรวจ: เพิ่มบิลหลายไฟล์พร้อมกัน และอ่านบิลจริง 2 ใบ (2026-12-24)

- เจ้าของเว็บถามว่าควรให้เพิ่มหลายไฟล์ได้ในครั้งเดียวไหม และส่งบิลจริง 2 ใบมาให้ดูในเครื่องเท่านั้น ไม่ได้เก็บบิล ข้อความที่ดึงออกมา เลขพัสดุ หรือชื่อลูกค้าไว้ใน repo หรือเอกสารนี้
- อ่านบิล: `node tool/pdf_text_dump.mjs` เขียนไฟล์ไว้นอก repo แล้วรัน `BillPdfParser` ด้วยเทสต์ชั่วคราวใน `test/private/` (git ignore) ได้ใบแรก 22 เลข (Flash 20, ไปรษณีย์ไทย 2) ใบที่สอง 25 เลข (Flash 24, ไปรษณีย์ไทย 1) ข้ามแถวที่ไม่ใช่พัสดุใบละ 2 แถว ไม่มีเลขที่ติดธง และไม่มีเลขซ้ำข้ามบิล
  - เลข Flash 1 เลขยาว 15 ตัว (เลขอื่น 14 ตัว) ตามที่พิมพ์ในบิล ยังตรงกับ pattern ของ Flash (`^TH[0-9A-Z]{8,16}$`)
- หลายไฟล์ในครั้งเดียวรองรับอยู่แล้ว: `_WebFilePicker` ตั้ง `multiple` เมื่อไม่ใช่กล้อง ลากหลายไฟล์มาวางได้ มีปุ่ม "เพิ่มไฟล์" หลังเพิ่มไฟล์แรก และ E2E เลือก 2 ไฟล์พร้อมกันอยู่แล้ว
- ลองบนเว็บจริงด้วย Chrome headless (สคริปต์ชั่วคราวนอก repo ไม่กดเช็ก) เลือก 2 บิลในครั้งเดียว:
  - `chooser multiple: true`
  - หน้าแสดงไฟล์ละการ์ด "22 รายการ" และ "25 รายการ" และสรุป "ทั้งหมด 47 … ยังไม่เช็ก 47"
  - คำขอที่ไม่ใช่ GET มีแค่ `/api/presence` (ไม่มี body) ข้อมูลบิลไม่ออกจากเบราว์เซอร์
- ลบไฟล์ชั่วคราว (ข้อความที่ดึงจากบิลและเทสต์ใน `test/private/`) แล้ว
- ไม่ได้แก้โค้ด

## 66. E2E: หน้า "บันทึกระบบ" ในหลังบ้าน (2026-12-24)

- คู่กับข้อ 65 ของ `../api-trackbatch/docs/WORK_LOG.md` ไม่ได้แก้ `lib/`
- `e2e/run.mjs` ข้อ every carrier เพิ่มขั้นหลังหน้า "บันทึกเครดิต":
  - เปิด `/trackbatch-admin/system` แล้วรีโหลดได้ถึง 15 ครั้ง (บันทึกเขียนลงฐานข้อมูลทุก 5 วินาที) จนเห็นข้อความ "ระบบเริ่มทำงาน", ข้อความ "e2e-paid-owner คืน 2 เครดิตให้สมาชิก", แถว `info:tracking`, แท่งกราฟ และยอดคำขอกับเลขที่ส่งไปเช็กมากกว่า 0
  - ตรวจว่าไม่มีเลขพัสดุทดสอบในหน้า
  - `?show=problems&range=1h` มีแต่แถว warn/error หรือข้อความ "ไม่มีเหตุการณ์ในช่วงนี้"
  - จอมือถือไม่ล้นแนวนอน และข้อความเหตุการณ์ 3 แถวแรกอยู่ในจอ
  - ภาพ `backoffice-system.png`, `backoffice-system-mobile.png`
- ดูภาพแล้ว รอบแรกพบช่องวันเวลาตัดนาที ป้ายใต้กราฟไม่บอกวัน และคอลัมน์เหตุการณ์บนมือถือล้นออกนอกจอ แก้ในฝั่ง Go แล้วดูภาพใหม่ (ไทย)
- ผล:
  - `E2E_ONLY="every carrier" node run.mjs` ผ่าน 1/1 (3 รอบ รวมรอบหลังแก้ทั้งหมด)
  - `node run.mjs` ผ่าน 23/23 (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ยังไม่ได้ commit
- ขึ้นเว็บจริง 2026-12-24 16:18 ด้วย `deploy/deploy.sh` ของ api-trackbatch: build เว็บแอปใหม่ (`✓ Built build/web`, `lib/` ไม่เปลี่ยน) และ `/track/` ตอบ 200 ผลตรวจอยู่ในข้อ 66 ของ `../api-trackbatch/docs/WORK_LOG.md`

## 67. เลขที่ยังไม่มีข้อมูลขึ้นตัวหมุน "กำลังรอข้อมูล" แล้วอัปเดตเอง (2026-12-26)

- คู่กับข้อ 67 และ 68 ของ `../api-trackbatch/docs/WORK_LOG.md` เจ้าของเว็บเลือกให้แสดงตัวหมุนในช่องสถานะ และรอนานสุดราว 10 นาที
- `lib/features/tracking/bloc/`:
  - เลขที่เซิร์ฟเวอร์ตอบ `provider_pending` เป็น `TrackingPhase.waiting` ตัวตั้งเวลาถามซ้ำเฉพาะเลขเหล่านี้ทุก 30 วินาที ไม่เกิน 20 รอบ ครบแล้วขึ้น "ยังไม่มีข้อมูล" และกดเช็กใหม่ได้
  - `TrackingKeysKept`: เลขที่ถูกลบออกจากบิลจะไม่ถูกถามซ้ำ
  - อ่าน `state.records` ใหม่หลังรอเครือข่ายทุกครั้ง ผลของการเช็กที่ซ้อนกันจึงไม่ทับกัน
- `lib/features/results/`, `check_actions_bar.dart`: `RowPhase.waiting`, แถบบอกจำนวนเลขที่กำลังรอ, คำแนะนำให้ตรวจชื่อขนส่งเมื่อครบเวลาแล้วไม่มีข้อมูล
- ข้อความใหม่ใน `lib/l10n/app_{th,en,zh}.arb`: `statusWaiting`, `statusNoDataYet`, `waitingDetail`, `waitingDetailLong`, `waitingNotice`, `carrierChoiceNoData` และแก้ `errorProviderPending`
- `e2e/mock_providers.mjs` จำลองเลขที่ยังไม่มีข้อมูล `e2e/run.mjs` เพิ่มข้อ "numbers without data yet keep loading and update by themselves" (ภาพ `waiting-desktop.png`, `waiting-mobile.png` ดูแล้ว ตัวหมุนอยู่ในช่องสถานะทั้งสองจอ)
- ผล:
  - `fvm flutter analyze`: No issues found
  - `fvm flutter test`: ผ่าน 264 ข้าม 2
  - `fvm flutter build web --release ...`: ✓ Built build/web
  - `node run.mjs`: ผ่าน 24/24 (ข้อ real bill ข้ามเพราะไม่ได้ตั้ง TRACKBATCH_REAL_BILL)
- ปัญหาระหว่างทำ (เกิดจากตัวทดสอบ ไม่ใช่แอป):
  - สลับ viewport ที่เปลี่ยน `isMobile` ทำให้หน้าโหลดใหม่และบิลหาย ข้อใหม่จึงใช้ viewport เดสก์ท็อปที่ย่อเหลือ 390 px
  - ถ้ารันคาบเที่ยงคืน ยอด `usedToday` เริ่มนับใหม่และข้อนี้อาจไม่ผ่าน ให้รันใหม่
- ขึ้นเว็บจริง 2026-12-26 00:14 ด้วย `deploy/deploy.sh` ของ api-trackbatch (`✓ Built build/web`) ผลตรวจอยู่ในข้อ 69 ของ `../api-trackbatch/docs/WORK_LOG.md`
- ยังไม่ได้ commit

## 68. เลขเวอร์ชันตัวเล็กท้ายหน้า /track/ (2026-12-26)

- คู่กับข้อ 70 ของ `../api-trackbatch/docs/WORK_LOG.md`
- `lib/core/app_version.dart` (`APP_VERSION` จาก `--dart-define` ค่าเริ่มต้น `dev`), `site_footer.dart` (12 px), `footerVersion` ใน ARB ทั้งสามไฟล์, `test/widgets/site_chrome_test.dart`
- `e2e/run.mjs`: build เซิร์ฟเวอร์ด้วยเวอร์ชันทดสอบและตรวจ footer ทั้งหน้าเว็บและแอป ตั้ง `APP_VERSION` ตอนรันเพื่อเทียบเลขของแอปให้ตรง ไม่ตั้งจะตรวจแค่คำว่า "เวอร์ชัน"
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 264 ข้าม 2, `fvm flutter build web ... --dart-define=APP_VERSION=2026.12.26-0930` ✓ Built build/web, E2E ผ่าน 24/24 (แบ่งรันพร้อมกัน 4 ส่วนด้วยสำเนาชั่วคราวของ `run.mjs` ใช้เวลาราว 2 นาที ลบสำเนาแล้ว ข้อ real bill ข้าม)
- ดูภาพ footer ของหน้าเว็บและแอปที่ 1280 และ 390 px แล้ว
- ขึ้นเว็บจริง 2026-12-26 00:31 เวอร์ชัน `2026.12.26-0031`

## 69. ข้อความเมื่อยังไม่ได้ข้อมูล และตัวทดสอบหาขนส่งอัตโนมัติ (2026-12-26)

- คู่กับข้อ 72 ของ `../api-trackbatch/docs/WORK_LOG.md`: ผลว่างจาก 17TRACK ไม่ได้แปลว่าขนส่งไม่มีข้อมูล
- `lib/l10n/app_{th,en,zh}.arb`: `waitingDetailLong`, `errorProviderPending`, `carrierChoiceNoData` บอกว่าระบบยังไม่ได้ข้อมูล ไม่หักเครดิต และให้กด "เปิดเว็บขนส่ง"
- `e2e/mock_providers.mjs`: `/getquota`; `e2e/run.mjs`: ตรวจช่องโควตา 17TRACK ในหน้าภาพรวม
- ปัญหา: ข้อ "rows without a carrier..." ไม่ผ่านบางครั้ง (1 ใน 24 ข้อ แล้ว 1 ใน 4 และ 2 ใน 8 เมื่อรันซ้ำพร้อมกัน) แอปถูกต้อง แต่แถวอยู่นอกจอและตัวทดสอบไม่เลื่อนหา แก้เป็น `findText` แล้วรันซ้ำผ่าน 8/8
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 264 ข้าม 2, `fvm flutter build web ...` ✓ Built build/web, E2E ผ่าน 24/24 (แบ่ง 5 ส่วนพร้อมกัน 129 วินาที ข้อ real bill ข้าม)
- ขึ้นเว็บจริงแล้ว 2026-12-26 01:06 เวอร์ชัน `2026.12.26-0105` (commit `2e1112c`)

## 70. E2E ตรวจการ์ดกำไรขาดทุนในหลังบ้าน (2026-12-26)

- คู่กับข้อ 73 ของ `../api-trackbatch/docs/WORK_LOG.md` แก้แค่ `e2e/run.mjs` โค้ดแอปไม่เปลี่ยน
- ข้อ "members": ก่อนใส่ต้นทุน การ์ดต้องมีลิงก์ไป `/settings#costs` หลังใส่ต้นทุน 0.80 และค่าใช้จ่ายอื่น 5 บาท การ์ดต้องขึ้น "กำไร 45 บาท" (QR 20 + แจ้งโอน 20 + ทีมงานเติมให้ 10 − 5)
- รันครบ 24 ข้อแบบแบ่ง 5 ส่วน (97 วินาที): ผ่าน 23 ข้อ "members" ไม่ผ่านเพราะโค้ดถ่ายภาพชั่วคราวในสำเนาไฟล์เทสต์สลับขนาดจอ หน้าโหลดใหม่ ค่าที่กรอกจึงหาย
- รันข้อ "members" ด้วย `run.mjs` จริง: ไม่ผ่านอีกครั้งเพราะใส่ยอดคาดหวังผิด (15 แทน 45) แก้แล้วผ่าน
- หลังแก้ระยะห่างใน `admin.css` รันข้อที่ใช้หลังบ้านซ้ำ 4 ข้อ (members, every carrier costs credits, custom pack, ad zones) ผ่านทั้งหมด ข้อ real bill ข้าม
- ขึ้นเว็บจริงแล้ว 2026-12-26 01:06 เวอร์ชัน `2026.12.26-0105` (commit `08439ed`)

## 71. ปุ่มบัญชีแบบใหม่ และวันที่ในตารางอยู่บรรทัดเดียว (2026-12-26)

- เจ้าของเว็บขอให้ปุ่ม "บัญชีของฉัน" ดูมีราคาขึ้น ให้วันที่ในตารางไม่ตกบรรทัด และเพิ่มปุ่มซื้อโควตาในหลังบ้าน (ข้อ 74 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- `account_menu.dart`: ปุ่มกรมท่า เครดิตเป็นเหรียญและเลขสีทอง คำเตือนเป็นจุดส้มบนรูปคน เมนูที่กดเปิดเหมือนเดิม
- `result_row_views.dart`, `app_formats.dart`: คอลัมน์เวลาเดิมกว้างราว 119 px แต่ข้อความไทยยาวราว 130 px จึงขยายเป็น 144 px โดยแบ่งที่จากคอลัมน์อื่น จอแคบใช้ `shortDateTime`
- ปัญหา: ปุ่มแบบแรกล้น 8 px ที่จอ 320 px (เทสต์จับได้ 3 ข้อ) แก้โดยย่อระยะและตัดเส้นคั่นบนมือถือ
- เทสต์: `result_table_times_test.dart` (ใหม่ ใช้ฟอนต์จริง 3 ภาษา), `language_test.dart`, `account_menu_test.dart`; `e2e/run.mjs` ตรวจปุ่มซื้อโควตา
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 277 ข้าม 2, `fvm flutter build web ...` ✓ Built build/web, E2E แบ่ง 5 ส่วนผ่าน 23 จาก 24 ข้อ ข้อ "members" ไม่ผ่านเพราะโค้ดถ่ายภาพชั่วคราวเรียก `sleep` ที่ไม่มี รันด้วย `run.mjs` จริงแล้วผ่าน หลังเพิ่มปุ่มซื้อรันข้อที่ใช้หลังบ้าน 4 ข้อซ้ำผ่านทั้งหมด ข้อ real bill ข้าม
- ขึ้นเว็บจริงแล้ว 2026-12-26 01:35 เวอร์ชัน `2026.12.26-0134` (commit `22fee1c`)

## 72. ปุ่มบัญชีเข้าธีมขาว-ฟ้า (2026-12-26)

- เจ้าของเว็บบอกว่าปุ่มกรมท่า-ทองของข้อ 71 ดูเป็นคนละธีมกับเว็บ สาเหตุ: เลือกแบบจากภาพเฉพาะแถบเมนู ไม่ได้ดูทั้งหน้า และสีทองไม่มีที่อื่นใช้
- `account_menu.dart`: พื้นขาว วงกลมรูปคนสีแบรนด์ ป้ายเครดิตพื้นฟ้าอ่อนรูปเหรียญ มือถือไม่มีลูกศร
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 277 ข้าม 2, `fvm flutter build web ...` ✓ Built build/web, E2E ผ่าน 24/24 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) ดูภาพเต็มหน้าที่ 1280 px และหัวเว็บที่ 320, 360, 390 px แล้ว
- ขึ้นเว็บจริงแล้ว 2026-12-26 เวอร์ชัน `2026.12.26-0148` (commit `5747ab6`)

## 73. เมนู "ขนส่งใกล้ฉัน" ในแอป และ E2E ของหน้าแผนที่ (2026-12-26)

- `site_header.dart`, `site_footer.dart`, `site_layout.dart` (`SitePage.nearby`), `track_page.dart`, `app_*.arb` (`navNearby`): ลิงก์ไปหน้า `/nearby` ของเว็บ เปิดแท็บเดิมและถามก่อนออกเมื่อมีบิลค้าง แอปยังไม่มี iframe
- `SiteLayout.headerHasCta`, `twoRowHeaderWidth`, `tightHeaderWidth` แทน `headerCtaWidth` และ `compactHeaderWithAccountWidth` ให้ตรงกับ `site.css` (ข้อ 76 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- `test/widgets/site_header_width_test.dart`: โหลดฟอนต์จริงแล้วตรวจว่าเมนูทุกลิงก์เห็นครบที่ทุกขนาดจอ สามภาษา ต้องแยกไฟล์เพราะฟอนต์ทดสอบของ Flutter กว้างกว่าจริง
- `e2e/run.mjs`: สถานการณ์ "couriers near me" ดักคำขอไป Google แล้วตอบแทน (ไม่ยิงออกจริง) ตรวจว่าแผนที่รอผู้ใช้กด ขนส่งเดิมไม่โหลดซ้ำ เก็บไม่เกิน 6 แผนที่ พิกัดปัดแล้วและไปที่ Google เท่านั้น ปฏิเสธตำแหน่งแล้วพิมพ์พื้นที่แทนได้ และไม่มีคีย์เป็นลิงก์
- ปัญหา: E2E รอบแรกไม่ผ่านเพราะอ่านตำแหน่งหน้าก่อนหาตำแหน่งเสร็จ แก้ให้รอปุ่มตำแหน่งกลับมากดได้
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 316 ข้าม 2, `fvm flutter build web ...` ✓ Built build/web, E2E ผ่าน 25/25 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม)
- ขึ้นเว็บจริงแล้ว 2026-12-26 เวอร์ชัน `2026.12.26-0221` (commit `8f79af3`)

## 74. E2E ของแผนที่ตรวจการแปลงตำแหน่งเป็นชื่อพื้นที่ (2026-12-26)

- `e2e/run.mjs` "couriers near me": ตรวจว่า Google ได้แค่ `key`, `language`, `q` ไม่มีพิกัด ตำแหน่งบางกะปิ หาดใหญ่ แม่สอดได้ชื่อพื้นที่ถูก นอกประเทศไทยมีข้อความบอก และรายชื่อพื้นที่โหลดครั้งเดียว ข้อความผิดพลาดบอกหัวแผนที่ที่เห็นจริง
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 316 ข้าม 2, E2E ผ่าน 25/25 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) แอปไม่มีการแก้
- ขึ้นเว็บจริงแล้ว 2026-12-26 เวอร์ชัน `2026.12.26-0239` (commit `af591bb`) เปิด `/track/` บนเว็บจริงไม่มีข้อผิดพลาด

## 75. E2E ของการปักหมุดในหน้า "ขนส่งใกล้ฉัน" (2026-12-26)

- `e2e/run.mjs`: ข้อใหม่ "a pin the visitor places picks the area when the device is wrong" ตรวจทั้งจอมือถือและคอม: แถบเตือนตำแหน่งคร่าว ๆ, ปลายหมุดอยู่กลางแผนที่, กดและปุ่มลูกศรย้ายหมุด, ยืนยัน/ยกเลิก, เริ่มจากพื้นที่ที่พิมพ์, หมุดนอกประเทศไทยค้นไม่ได้, เครดิต OpenStreetMap เห็นได้, Referer มีแค่ที่อยู่เว็บ, พิกัดไม่ไปถึง Google หรือเซิร์ฟเวอร์, ภาพแผนที่โหลดไม่ได้แล้วมีข้อความและลองใหม่ได้ (คำขอไป OpenStreetMap ถูกจำลองทั้งหมด) ย้าย `openNearby` ออกมาใช้ร่วมกันสองข้อ และชื่อพื้นที่ในกรุงเทพฯ เป็นชื่อแขวง
- ข้อ "visitor counter" ล้มเมื่อรันแบบแบ่งส่วน เพราะข้อก่อนหน้าทิ้งภาษาอังกฤษไว้ในเบราว์เซอร์ แก้ให้ข้อนี้ตั้งภาษาไทยเอง
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 316 ข้าม 2, E2E ผ่าน 26/26 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) แอปไม่มีการแก้
- ขึ้นเว็บจริงแล้ว 2026-12-27 เวอร์ชัน `2026.12.27-0004` (commit `49e194e`) ก่อนขึ้นรัน `fvm flutter analyze` และ `fvm flutter test` ซ้ำ ผ่าน 316 ข้าม 2 เปิด `/track/` บนเว็บจริงไม่มีข้อผิดพลาด

## 76. E2E ของจำนวนคนสมัครในหน้าแรก (2026-12-28)

- `e2e/run.mjs` ข้อ "members": หลังสมาชิกคนแรกเข้าสู่ระบบ หน้าแรกต้องขึ้น "มีคนสมัครใช้บริการแล้ว 1 คน" และไม่ล้นจอ ทั้ง 390 และ 1280 px (ฝั่ง Go ดูข้อ 79 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ผล: E2E ผ่าน 26/26 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) แอปไม่มีการแก้ จึงไม่ได้รัน `fvm flutter analyze` และ `fvm flutter test`

## 77. E2E ของการตั้งค่าจำนวนคนสมัครในหลังบ้าน (2026-12-28)

- `e2e/run.mjs` ข้อ "members": เจ้าของเปลี่ยนเปิดปิด ขั้นต่ำ และการปรับยอด 5 แบบในหน้าตั้งค่า แล้วหน้าแรกต้องแสดงหรือซ่อนตาม หน้าตั้งค่าไม่ล้นจอที่ 390 และ 1280 px (ฝั่ง Go ดูข้อ 80 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ผล: E2E ผ่าน 26/26 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) แอปไม่มีการแก้ จึงไม่ได้รัน `fvm flutter analyze` และ `fvm flutter test`

## 78. รูปแชร์ลิงก์และ E2E ของชุดเตรียมโปรโมต (2026-12-28)

- `e2e/make_share_image.mjs` ใหม่: สร้าง `../api-trackbatch/internal/web/static/share.png` (1200×630) จากข้อความไทย ฟอนต์ และสไตล์ของหน้าแรก ใช้เลขสมมติเท่านั้น
- `e2e/run.mjs` ข้อ "custom pack": คนที่ยังไม่เข้าสู่ระบบเห็นราคาเริ่มต้น 100 บาทในหน้าแรกและหน้าเติมเครดิตทั้งสองจอโดยไม่ล้น, หน้าแรก คู่มือ บัญชี และ `/track/` มีแท็กแชร์และรูปโหลดได้, `robots.txt` กับ `sitemap.xml` ถูกต้อง, ไม่มีข้อผิดพลาดในหน้า (ฝั่ง Go ดูข้อ 81 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ผล: E2E ผ่าน 26/26 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) โค้ด Flutter ไม่มีการแก้ จึงไม่ได้รัน `fvm flutter analyze` และ `fvm flutter test`
- ขึ้นเว็บจริงแล้ว 2026-12-28 เวอร์ชัน `2026.12.28-1044` (commit `c3f7961`) ก่อนขึ้นรัน `fvm flutter analyze` (No issues found) และ `fvm flutter test` ผ่าน 316 ข้าม 2 เปิด `/track/` บนเว็บจริงไม่มีข้อผิดพลาด

## 79. E2E ของการลบบัญชีจากหลังบ้าน (2026-12-28)

- `e2e/run.mjs` ข้อ "custom pack": หน้าบัญชีของลูกค้าไม่มีปุ่มลบ, เจ้าของพิมพ์รหัสผิดแล้วไม่ลบ, พิมพ์ถูกแล้วลบและลูกค้าออกจากระบบ, หน้าสมาชิกไม่ล้นจอที่ 390 และ 1280 px (ฝั่ง Go ดูข้อ 82 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ผล: E2E ผ่าน 26/26 (5 ส่วนพร้อมกัน ข้อ real bill ข้าม) โค้ด Flutter ไม่มีการแก้ จึงไม่ได้รัน `fvm flutter analyze` และ `fvm flutter test`

## 80. ไอคอนในป้ายสถานะ (2026-12-29)

- ที่มา: เจ้าของเว็บอยากให้สถานะมีไอคอนแบบในรูปตัวอย่าง (ถูกในวงกลม, รถส่งของ, เครื่องหมายตกใจในวงกลม) เดิมทุกสถานะเป็นจุดสีเหมือนกัน แยกได้ด้วยสีและข้อความเท่านั้น
- `StatusBadge.iconFor(tone)` ใหม่: ส่งถึงแล้ว = ถูกในวงกลมทึบ, กำลังส่ง = รถ, ต้องตรวจ = ! ในวงกลม, ไม่สำเร็จ = กากบาทในวงกลม, ยังไม่เช็ก = นาฬิกา ส่วนกำลังเช็กยังเป็นวงหมุน
- ใช้ใน: ป้ายในตารางและรายการมือถือ, กล่องนับจำนวน (`SummaryStrip`), ตัวเลือกในตัวกรองสถานะ (`groupTone` ใหม่ใน `result_texts.dart`) หน้ารายละเอียดเปลี่ยนไอคอนของไม่สำเร็จจาก ! เป็นกากบาท เพื่อไม่ให้ซ้ำกับต้องตรวจ
- `e2e/make_share_image.mjs`: อ่านไอคอนจาก `templates/home.html` ของฝั่ง Go แล้วสร้าง `share.png` ใหม่ (ข้อ 83 ของ `../api-trackbatch/docs/WORK_LOG.md`)
- ไฟล์: `lib/shared/widgets/atoms/status_badge.dart`, `lib/features/results/widgets/{summary_strip,results_toolbar,result_texts,parcel_detail_view}.dart`, `test/widgets/status_badge_test.dart` (ใหม่ 4 ข้อ), `e2e/make_share_image.mjs`, `docs/SHARED_WIDGETS.md`
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 320 ข้าม 2, build ผ่าน, E2E ผ่าน 26/26 (6 ส่วนพร้อมกัน ข้อ real bill ข้าม) ดูภาพหน้าจอภาษาไทยที่ 390 และ 1280 px กับภาษาอังกฤษที่ 900 px แล้ว ไม่ล้น
- ขึ้นเว็บจริงแล้ว 2026-12-29 เวอร์ชัน `2026.12.29-2034` (commit `5b6e4f8`) ก่อนขึ้นรัน `fvm flutter analyze` (No issues found) และ `fvm flutter test` ผ่าน 320 ข้าม 2 เปิด `/track/` บนเว็บจริงแล้วใส่บิลสมมติที่ 390 และ 1280 px (ไม่ได้กดเช็กสถานะ) ไม่มีข้อผิดพลาด

## 81. ลิงก์ "บทความ" บนหัวเว็บและท้ายหน้า (2026-12-29)

- ที่มา: เว็บมีหน้า `/articles` แล้ว (ข้อ 84 ของ `../api-trackbatch/docs/WORK_LOG.md`) หัวและท้ายหน้าของแอปต้องเหมือนหน้าเว็บ
- `SitePage.articles` และข้อความ `navArticles` สามภาษา ลิงก์อยู่ระหว่างคู่มือกับความเป็นส่วนตัว
- เมนู 5 ลิงก์ไม่พอดีแถวเดียวในบางความกว้าง จึงแก้ `SiteLayout.headerHasCta` (970, อังกฤษ 1020, สมาชิก 1110, สมาชิกอังกฤษไม่แสดง) และ `twoRowHeaderWidth` (739, มีปุ่มบัญชี 859, สมาชิก 1019) สมาชิกใช้ช่องไฟแคบทุกความกว้าง ตรงกับ `site.css`
- `e2e/run.mjs`: ข้อ "site menu" กดลิงก์บทความจากหน้าเว็บและเปิดทั้ง 3 เรื่องที่ 390 และ 1280 px (ไม่ล้นจอ สารบัญชี้ไปหัวข้อที่มีจริง) ข้อ "custom pack" นับ sitemap ใหม่จาก 7 เป็น 11 หน้า
- ไฟล์: `lib/features/site/widgets/{site_layout,site_header,site_footer}.dart`, `lib/features/track_page/track_page.dart`, `lib/l10n/app_{th,en,zh}.arb` และไฟล์ที่สร้าง, `test/widgets/{site_header_width,site_chrome}_test.dart`, `e2e/run.mjs`
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 319 ข้าม 2, build ผ่าน, E2E รอบแรกผ่าน 25/26 ตกที่จำนวนหน้าใน sitemap แก้เทสต์แล้วรันส่วนนั้นใหม่ผ่าน 2/2 รวมผ่าน 26/26 (6 ส่วนพร้อมกัน ข้อ real bill ข้าม)
- ขึ้นเว็บจริงแล้ว 2026-12-29 เวอร์ชัน `2026.12.29-2230` (commit `42bfcee`) ก่อนขึ้นรัน `fvm flutter analyze` (No issues found) และ `fvm flutter test` ผ่าน 319 ข้าม 2 หลังขึ้น `main.dart.js` บนเว็บตรงกับไฟล์ที่ build และเปิด `/track/` ที่ 390 และ 1280 px ไม่ล้นจอ ไม่มีข้อผิดพลาด

## 82. แถบคุกกี้บอกเรื่องนับคนใหม่กับคนเดิม (2026-12-31)

- ที่มา: หลังบ้านมีกราฟคนใหม่และคนเดิม (ข้อ 85 ของ `../api-trackbatch/docs/WORK_LOG.md`) ซึ่งใช้คุกกี้ `tb_seen` ที่เซิร์ฟเวอร์ตั้งเมื่อยอมรับคุกกี้
- `consentBody` และ `consentBodyAds` สามภาษาตรงกับหน้าเว็บ
- `TrackPage.onConsentSaved` ส่งสัญญาณผู้เข้าชมทันทีหลังเลือกในแถบคุกกี้ ไม่ต้องรอรอบ 1 นาที สัญญาณยังไม่มี body
- `e2e/run.mjs`: ข้อ "visitor counter" ตรวจว่าไม่มี `tb_seen` ก่อนยอมรับ, ยอมรับในแอปแล้วได้วันที่วันนี้, กราฟในหลังบ้านแยกคนใหม่ คนเดิม ไม่ทราบถูกทั้งมือถือและคอม, ไม่ยอมรับแล้วคุกกี้ถูกลบ ข้อ "members" ตรวจลำดับกราฟใหม่
- ไฟล์: `lib/app/app.dart`, `lib/features/track_page/track_page.dart`, `lib/l10n/app_{th,en,zh}.arb` และไฟล์ที่สร้าง, `test/widgets/site_chrome_test.dart`, `e2e/run.mjs`
- ผล: `fvm flutter analyze` No issues found, `fvm flutter test` ผ่าน 320 ข้าม 2, `fvm flutter build web ...` ✓ Built build/web, E2E ผ่านครบ 26/26 ข้อ (แบ่ง 6 ส่วนพร้อมกัน รอบแรกข้อ "visitor counter" ล้มและข้อ "typed numbers" ยังไม่ได้รัน แก้เทสต์แล้วรันสองข้อนี้ใหม่ผ่าน ข้อ real bill ข้าม)
- ยังไม่ได้ commit และยังไม่ได้ขึ้นเว็บจริง

## 83. E2E ของภาพเคลื่อนไหวหน้าแรก (2026-12-31)

- `e2e/run.mjs`: สถานการณ์ "home page: the bill story waits until it is seen, ends on the full card and keeps still for reduced motion" ตรวจ 3 ภาษา ทั้งมือถือและคอม ว่าภาพรอจนเลื่อนมาเห็น จบใน 5 วินาทีด้วยการ์ดครบทุกแถว ปิดภาพเคลื่อนไหวแล้วเห็นการ์ดเต็มทันที หน้าไม่ล้น โลโก้ขนส่งโหลดครบ 9 ไฟล์ (รายละเอียดหน้าแรกอยู่ใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 86)
- ตัวแอปไม่เปลี่ยน ผล: E2E 27/27 ผ่าน (ข้าม "real bill")

## 84. ชื่อและรูปจาก Google บนปุ่มบัญชี (2026-12-31)

- `MemberSummary.name`, `picture`, `firstName` (รับรูปเฉพาะ `/account/picture?…`) `AccountMenu` แสดงรูปและชื่อ ชื่อเต็มอยู่บนสุดของเมนู ไม่มีรูปหรือโหลดไม่ได้ใช้รูปคนเดิม `SiteLayout.memberNameInFull`, `memberNameWidth` ให้ความกว้างตรงกับ `site.css`
- `SiteLayout.brandMinWidth` ขึ้นกับจอและภาษา: เดิมชื่อสมาชิกยาวทำให้ชื่อเว็บถูกตัดบนมือถือ แต่หน้าเว็บของ Go ไม่ตัด
- E2E: `/account/picture` อยู่ใน `appPaths` สถานการณ์สมาชิกตรวจ scope, ชื่อกับรูปบนหน้าเว็บและในแอป, คนอื่นเปิดรูปไม่ได้, ออกจากระบบแล้วหาย, ชื่อไม่อยู่ในบันทึกเซิร์ฟเวอร์ mock มีชื่อสมมุติ `Somchai Tester` และรูปสังเคราะห์
- ผล: `fvm flutter analyze` ไม่มีปัญหา, `fvm flutter test` 353 ผ่าน ข้าม 2, `dart format` 0 ไฟล์เปลี่ยน, build web ผ่าน, E2E 27/27 ผ่าน (ข้าม "real bill") รอบแรกล้มหนึ่งข้อเพราะตัวทดสอบเปิดรูปหลังออกจากระบบ (404 ตามที่ควร) ก่อนนับ error ใน console จึงย้ายลำดับ
- ขึ้นเว็บจริงแล้ว 2026-12-31 เวอร์ชัน `2026.12.31-1316` พร้อมเซิร์ฟเวอร์ (ข้อ 87 ใน `../api-trackbatch/docs/WORK_LOG.md`)

## 85. แผ่นไฟล์ PDF / XLSX / JPG ในหน้าเช็กพัสดุ ให้เหมือนภาพขั้นตอนหน้าแรก (2026-12-31)

- เหตุผล: เจ้าของเว็บเห็นว่าภาพขั้นตอนหน้าแรกมีแผ่นไฟล์สี แต่หน้าใช้งานจริงเป็นไอคอนไฟล์สีฟ้าอันเดียว ขอให้เหมือนกัน
- ใหม่: `shared/widgets/atoms/file_type_card.dart` (`FileTypeCard`), `shared/widgets/composites/file_type_stack.dart` (`FileTypeStack`), `bill_import/widgets/source_badge.dart` (`SourceBadge`) สีอยู่ใน `AppColors.file*` และ `dropZone*` ตรงกับ `.file-*` และ `.step-shot` ใน `site.css`
- `FileDropZone`: แผ่นซ้อนแทนไอคอน พื้นฟ้าอ่อนตอนยังไม่มีบิล แผ่นกางออกเมื่อลากไฟล์มา (ไม่ขยับเมื่อปิดภาพเคลื่อนไหว) `SourceCard` และ `SourceGroupHeader` มีป้ายตามชนิดไฟล์จริง (รูปขึ้น JPG, PNG หรือ WEBP เลขที่พิมพ์เองขึ้น 123) ลบ `sourceIcon`
- ปุ่มขอบ (`outlinedButtonTheme`) มีพื้นขาว เพราะเดิมโปร่งใสและจมในพื้นฟ้า
- ผล: `fvm flutter analyze` ไม่มีปัญหา, `fvm flutter test` 357 ผ่าน ข้าม 2, `dart format` 0 ไฟล์เปลี่ยน, build web ผ่าน, E2E 27/27 ผ่าน (ข้าม "real bill"), ดูภาพ 3 ภาษาที่ 1280, 390, 320 px ไม่ล้น ไม่มี error ใน console
- ขึ้นเว็บจริงแล้ว 2026-12-31 เวอร์ชัน `2026.12.31-1412` (รายละเอียดใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 89)

## 86. แบ่งรายการหน้าละ 25 และปุ่มขึ้นบนสุด (2026-12-31)

- เหตุผล: บิล 100 ชื่อยาวลงไปเป็นรายการเดียว เจ้าของเว็บขอหน้าละ 25 และปุ่มกลับขึ้นบนสุดที่ขึ้นเองเมื่อเลื่อนลงไกล
- ใหม่: `results/domain/result_page.dart` (`ResultPage`), `shared/widgets/composites/page_bar.dart` (`PageBar`), `back_to_top_button.dart` (`BackToTopButton`) ข้อความ `pageRange`, `pagePrevious`, `pageNext`, `pageNumber`, `backToTop` ครบ 3 ภาษา
- แก้: `results_filter.dart` และ cubit จำหน้าของแต่ละบิล, `result_selectors.dart` (`pageOfEntry`), `chat_dock.dart` (`leading`), `track_page.dart` (ตารางแยกเป็นกลุ่มต่อบิลแทน `_ResultItem`, ท้ายตารางมีพื้นขาวมุมมน)
- พิมพ์เลขเองจนเกิน 25 เลข ตารางไปหน้าที่มีเลขใหม่ให้
- เทสต์ใหม่: `result_page_test`, `page_bar_test`, `long_bill_test` และ E2E "a bill with 100 names is split into pages of 25" ใช้บิลสังเคราะห์ `long_bill.pdf` (`make_fixtures.mjs` รับชื่อไฟล์ต่อท้ายได้) helper `scrollDownTo` ใน `run.mjs` เลื่อนลงทางเดียว เพราะ `findText` กลับทิศเมื่อความยาวข้อความบนจอเท่าเดิม
- ปัญหาที่เจอ: E2E กดปุ่มหน้า 4 ตอนหน้ากำลังเลื่อน 250 ms จึงไปโดนแถว และพิมพ์ช่องค้นหาก่อนเลื่อนถึงบนสุด แก้ที่ตัวทดสอบให้รอ 600 ms
- ผล: `fvm flutter analyze` ไม่มีปัญหา, `fvm flutter test` 377 ผ่าน ข้าม 2, `dart format` 0 ไฟล์เปลี่ยน, build web ผ่าน, E2E 28/28 ผ่าน (ข้าม "real bill"), ดูภาพบิล 100 ชื่อ 3 ภาษาที่ 1280, 390, 320 px ไม่ล้น ไม่มี error ใน console
- ขึ้นเว็บจริงแล้ว 2026-12-31 เวอร์ชัน `2026.12.31-1412` (รายละเอียดใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 89)

## 87. ส่วน "รายการพัสดุ" กระชับขึ้นทั้งมือถือและคอม (2026-12-31)

- เหตุผล: เจ้าของเว็บเห็นว่าส่วนค้นหา ตัวกรอง และสรุปกินที่หลายชั้น ขอให้กระชับและใช้ง่ายทั้งสองจอ
- ตัวเลขสรุปกลายเป็นปุ่มกรองสถานะ (`status_tabs.dart` แทน `summary_strip.dart` และช่อง "สถานะ" เดิม) ช่องบิล ปุ่มสลับมุมมอง และช่องขนส่งซ่อนเมื่อไม่มีให้เลือก หัวบิลเหลือแถวเดียวบนคอมพร้อมปุ่มเลือกหน้า บนมือถือหัวตารางมีแค่ `‹ 1 / 4 ›` ช่องค้นหามีปุ่มล้าง ตัวเลือกขนส่งมีโลโก้
- ข้อความใหม่ `searchClear`, `filterAllBills`, `filterAllCarriers` ครบ 3 ภาษา ลบ `filterBillLabel`, `filterCarrierLabel`, `filterStatusLabel`, `filterAll` แก้ขั้นที่ 5 ของหน้าคู่มือ (repo Go) ให้ตรง
- ปัญหาที่เจอ: กำหนดความสูงช่องเลือกด้วย `InputDecoration.constraints` ทำให้กรอบเหลือ 24 px เปลี่ยนเป็นตั้ง `contentPadding`, แถบสถานะอังกฤษที่ 390 px โดนตัดขอบ จึงวัดข้อความก่อนแล้วลดช่องไฟ
- เทสต์ใหม่ `results_toolbar_test`, E2E ตรวจว่าเห็นครบทุกสถานะในจอทั้ง 3 ภาษา และกดแถบ "ส่งถึงแล้ว" กรองบิล 100 ชื่อได้
- ผล: `fvm flutter analyze` ไม่มีปัญหา, `fvm flutter test` 386 ผ่าน ข้าม 2, `dart format` 0 ไฟล์เปลี่ยน, build web ผ่าน, E2E 28/28 ผ่าน (ข้าม "real bill" รอบแรก 6 ด่านนำเข้าไม่ผ่านเพราะตัวทดสอบใส่จำนวนแถวผิด 10 แทน 11 แก้แล้วรันเฉพาะ 6 ด่านนั้นซ้ำ), ดูภาพ 3 ภาษาที่ 1280, 960, 700, 390, 320 px ทั้งบิลเดียวและหลายบิล ไม่ล้น ไม่มี error ใน console
- ขึ้นเว็บจริงแล้ว 2026-12-31 เวอร์ชัน `2026.12.31-1412` (รายละเอียดใน `../api-trackbatch/docs/WORK_LOG.md` ข้อ 89)

## 88. หน้าเช็กพัสดุเคลื่อนไหวนุ่มแบบหน้าแรก บิลเดิมไม่ถูกใส่ซ้ำ และเริ่มที่ลิสต์รวม (2026-12-31)

- เหตุผล: เจ้าของเว็บขอให้ตอนใส่ไฟล์ ค้นหา และแสดงรายการนุ่มแบบภาพหน้าแรก เห็นว่า PDF เดียวกันเข้าไปสองครั้งได้ และขอให้ค่าเริ่มต้นเป็นลิสต์รวม
- ภาพเคลื่อนไหว: ใหม่ `core/theme/app_motion.dart`, `shared/widgets/atoms/{reveal,change_motion,smooth_size}.dart`, `shared/motion/{list_motion,list_motion_item,scroll_glide}.dart` แก้ `track_page.dart`, `file_type_stack.dart`, `file_drop_zone.dart`, `source_card.dart`, `import_notices_panel.dart`, `status_tabs.dart`, `check_actions_bar.dart`, `result_row_views.dart`, `parcel_detail_view.dart` รายละเอียดใน `ARCHITECTURE.md` หัวข้อ "ภาพเคลื่อนไหวของหน้า `/track/`"
- Flutter web ไม่อ่าน `prefers-reduced-motion` จึงเพิ่ม `MotionPreference` (`core/browser`) และ `_MotionScope` (`app.dart`) คนที่ลดการเคลื่อนไหวเห็นผลสุดท้ายทันที
- บิลซ้ำ: `file_fingerprint.dart`, `bill_import_bloc.dart`, `bill_source.dart`, `import_notice.dart`, `notice_texts.dart` ไฟล์เดียวกันทุกไบต์ หรือ PDF/Excel ที่เลขเรียงเหมือนกันทั้งหมด ถูกข้ามพร้อมบอกว่าตรงกับไฟล์ไหน (`billAlreadyAdded`, `billSameAsAdded` 3 ภาษา)
- ลิสต์รวม: `ResultsView` เริ่มที่ `combined` ปุ่ม "ลิสต์รวม" อยู่ก่อน บิลเดียวยังแสดงหัวบิล (`forBills`) แก้ข้อความหน้าแรกและคู่มือใน repo Go ให้ตรง (ข้อ 90)
- ปัญหาที่เจอ: `AnimatedSize` ที่เวลาเป็น 0 ทำให้ layout ผิดพลาดเมื่อลดการเคลื่อนไหว (`SmoothSize` คืน child ตรง ๆ แทน), เห็นช่องเทาเหนือแถวแรกตอนกรอง (พื้นขาวเป็น `DecoratedSliver`), ชื่อบนแถบสถานะหายวูบตอนเปลี่ยนสี (ให้สีไล่พร้อมกัน), ตัวเลขกะพริบ (`bump` ไม่จาง), ใส่บิลซ้ำรอบสองแล้วหน้าไม่เลื่อนไปหาข้อความ (ล้าง notice ชนิดนี้ทุกครั้งที่เพิ่มไฟล์)
- เทสต์ใหม่: `test/shared/list_motion_test.dart`, `change_motion_test.dart`, `test/widgets/smooth_results_test.dart` เพิ่มใน `bill_import_bloc_test`, `photo_import_test`, `result_page_test`, `results_toolbar_test`, `track_page_test` และ E2E "a dropped bill glides into view, the same bill is not added twice and several bills start as one list" (คอม มือถือ และมือถือที่ลดการเคลื่อนไหว) `click` ใน `run.mjs` รอจนเป้าหมายหยุดขยับก่อนกด (`settledBox`)
- ผล: `fvm flutter analyze` ไม่มีปัญหา, `fvm flutter test` 408 ผ่าน ข้าม 2, `dart format` 0 ไฟล์เปลี่ยน, build web ผ่าน, E2E 28 ด่านเดิมผ่านครบ ด่านใหม่ไม่ผ่าน 2 รอบแรกเพราะตัวทดสอบอ่านแถวผิดจุดและเร็วเกินไป แก้แล้วผ่าน 3/3 (ข้าม "real bill")
- วัดความลื่นใน Chrome ที่ 1280 และ 390 px ด้วยบิลสังเคราะห์ 100 ชื่อ: ค่ากลาง 17 ms ต่อภาพ (60 ภาพต่อวินาที) เท่าเดิมเมื่อจำกัด CPU ช้าลง 4 เท่า มีบางภาพเกิน 34 ms ไม่มี error ใน console ดูหน้าจอหลายบิลและบิลซ้ำ 3 ภาษาที่ 1280, 390, 320 px ไม่ล้น
- ค้าง: ยังไม่ commit และยังไม่ขึ้นเว็บจริง ยังไม่ได้ลองบนมือถือเครื่องจริง

## ผลการทดสอบล่าสุด (2026-12-20)

```text
$ fvm flutter analyze
No issues found!

$ fvm flutter test
+251 ~2: All tests passed!          (~2 = สองเทสต์ใน real_bill_test ถูกข้ามเมื่อไม่ตั้ง TRACKBATCH_REAL_BILL_JSON)

$ fvm dart format --output=none --set-exit-if-changed lib test
Formatted 138 files (0 changed)

$ fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
✓ Built build/web

$ node e2e/run.mjs
PASS th mobile: import, review and export without a tracking service
PASS th desktop: import, review and export without a tracking service
PASS en mobile: import, review and export without a tracking service
PASS en desktop: import, review and export without a tracking service
PASS zh-Hans mobile: import, review and export without a tracking service
PASS zh-Hans desktop: import, review and export without a tracking service
PASS check all uses only free carriers; private carriers are checked here on request, then the failed one again
PASS rows without a carrier are detected by the tracking service
PASS quota exceeded keeps checked items and explains the limit
PASS private carriers: one row and a bulk check here within the daily quota, then carrier links
PASS rate-limited checks wait for Retry-After and finish every batch
PASS photos and scanned pages are read in the browser; unreadable files are reported
PASS direct /track/ links and refresh load the app
PASS language choice is shared between site pages and the app
PASS site menu opens pages in the same tab and asks before leaving loaded bills
PASS cookie consent: decline keeps the language for the session only, accept remembers it
PASS visitor counter: site pages and the app send empty heartbeats and the footer shows the counts
PASS members: Google sign-in, PromptPay top-up, credits in /track/, back office grant and chat
PASS every carrier costs credits: Thailand Post waits for check here, a number costs a credit once and re-checks are free
PASS custom pack: a member types an amount, sees the tier price, chooses it and reports the transfer
PASS the app has the site header, footer, chat, cookie bar and sponsor box, and choices follow the visitor
PASS ad zones: staff drag banners and Google units onto the board; banners rotate on site pages and in the app; Google waits for consent and never reaches /track/
PASS typed numbers are looked up without a bill; recipient names show, search and export, and never leave the browser
SKIP real bill (set TRACKBATCH_REAL_BILL to the PDF path)
23/23 scenarios passed
```

Flutter 3.35.4 (Dart 3.9.2) ผ่าน fvm รอบนี้ไม่ได้รันบิลจริงหรือรูปบิลจริง (ไม่ได้ตั้ง `TRACKBATCH_REAL_BILL`, `TRACKBATCH_REAL_BILL_JSON`)

ฝั่ง Go: `gofmt -l .` ว่าง, `go vet ./...` ผ่าน, `go test -count=1 ./...` 132 test functions ผ่าน 0 ล้มเหลว

## งานค้าง

- ดูหน้าตา `/track/` เทียบกับหน้าแรกบน Safari และ Firefox (ภาพหน้าจอรอบนี้ใช้ Chrome)
- `/track/` ไม่มีโฆษณา Google แล้ว (ข้อ 40) ถ้าจะลองหมุนป้ายจริง ให้อัปโหลดป้ายอย่างน้อย 2 ป้ายแล้วลากไปช่องเดียวกันในแท็บ "เช็กพัสดุ" หรือ "ทุกหน้า"
- ทดสอบซื้อเครดิตด้วย Stripe PromptPay จริงแล้วดูว่าเครดิตใน `/track/` เพิ่มขึ้น (คีย์ live ใส่แล้ว ข้อ 52, E2E ใช้ mock)

- ทดสอบกับบริการติดตามจริงเมื่อได้คีย์ (ตอนนี้ทดสอบกับ mock เท่านั้น) และตรวจว่าข้อความเหตุการณ์จริงแสดงผลดีทั้งสามภาษา
- ทดสอบบน Windows จริง (ขั้นตอนใน README เขียนตามเครื่องมือมาตรฐานแต่ยังไม่ได้รันบน Windows) และบน Safari/Firefox (E2E ใช้ Chrome)
- ทดสอบกับบิลจริงรูปแบบอื่นนอกจาก "2315" และไฟล์ Excel จริงจากร้านค้า
- ตรวจชื่อผู้รับกับบิลจริง (`TRACKBATCH_REAL_BILL_JSON` แล้วดูว่า "real bill gives every parcel a recipient name" ผ่าน และชื่อในหน้าแอปไม่แตกหรือติดกันผิด) และคอลัมน์ชื่อของไฟล์ Excel จริงจากร้านค้า
- ถ้าต้องการชื่อจากรูปถ่าย ต้องเพิ่ม OCR ภาษาไทย (`tha`) เฉพาะบรรทัดผู้รับ (โหลดเพิ่มประมาณ 1–2 MB)
- รันสถานการณ์บิลจริงใน E2E อีกครั้งหลังเปลี่ยนเป็นปุ่ม "เช็กในเว็บ" (ต้องตั้ง `TRACKBATCH_REAL_BILL`)
- ทดสอบการหาขนส่งอัตโนมัติของ 17TRACK กับเลขจริงหลายขนส่ง (ตอนนี้ทดสอบกับ mock)
- ทดสอบการอ่านรูปกับรูปบิลจริงที่ถ่ายด้วยมือถือ (ตอนนี้ทดสอบกับรูปสังเคราะห์เท่านั้น) ใช้รูปจาก path นอก repo แล้วดูว่าเลขไหนอ่านผิดบ่อย
- ทดสอบปุ่ม "ถ่ายรูปบิล" บน iPhone (Safari) และ Android (Chrome) จริง และเวลาอ่านรูปบนมือถือรุ่นช้า
- ถ้ารูปจริงมักหมุน 90° โดยไม่มี EXIF ให้เพิ่มการลอง 0/90/180/270° ก่อน OCR, ถ้าต้องอ่านป้ายขนส่งภาษาไทยในรูป ให้ลอง `tha` เฉพาะบรรทัดที่ไม่มีเลข (ต้องโหลดข้อมูลภาษาเพิ่มประมาณ 1–2 MB)
