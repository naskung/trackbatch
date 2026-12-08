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

## ผลการทดสอบล่าสุด (2026-12-08)

```text
$ fvm flutter analyze
No issues found! (ran in 5.5s)

$ fvm flutter test
+97 ~1: All tests passed!          (~1 = real_bill_test ถูกข้ามเมื่อไม่ตั้ง TRACKBATCH_REAL_BILL_JSON)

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
SKIP real bill (set TRACKBATCH_REAL_BILL to the PDF path)
17/17 scenarios passed
```

Flutter 3.35.4 (Dart 3.9.2) ผ่าน fvm รอบนี้ไม่ได้รันบิลจริงหรือรูปบิลจริง (ไม่ได้ตั้ง `TRACKBATCH_REAL_BILL`, `TRACKBATCH_REAL_BILL_JSON`) รอบล่าสุดที่รันบิลจริงคือข้อ 20 สถานการณ์บิลจริงใน E2E ถูกแก้ให้ใช้ปุ่มเช็กทั้งหมด (1 เลขไปรษณีย์ไทย) แล้ว "เช็กในเว็บ 26 เลข" แต่ยังไม่ได้รันกับบิลจริงหลังแก้

ฝั่ง Go: `gofmt -l .` ว่าง, `go vet ./...` ผ่าน, `go test -count=1 ./...` 83 test functions ผ่าน

## งานค้าง

- ทดสอบกับบริการติดตามจริงเมื่อได้คีย์ (ตอนนี้ทดสอบกับ mock เท่านั้น) และตรวจว่าข้อความเหตุการณ์จริงแสดงผลดีทั้งสามภาษา
- ทดสอบบน Windows จริง (ขั้นตอนใน README เขียนตามเครื่องมือมาตรฐานแต่ยังไม่ได้รันบน Windows) และบน Safari/Firefox (E2E ใช้ Chrome)
- ทดสอบกับบิลจริงรูปแบบอื่นนอกจาก "2315" และไฟล์ Excel จริงจากร้านค้า
- รันสถานการณ์บิลจริงใน E2E อีกครั้งหลังเปลี่ยนเป็นปุ่ม "เช็กในเว็บ" (ต้องตั้ง `TRACKBATCH_REAL_BILL`)
- ทดสอบการหาขนส่งอัตโนมัติของ 17TRACK กับเลขจริงหลายขนส่ง (ตอนนี้ทดสอบกับ mock)
- ทดสอบการอ่านรูปกับรูปบิลจริงที่ถ่ายด้วยมือถือ (ตอนนี้ทดสอบกับรูปสังเคราะห์เท่านั้น) ใช้รูปจาก path นอก repo แล้วดูว่าเลขไหนอ่านผิดบ่อย
- ทดสอบปุ่ม "ถ่ายรูปบิล" บน iPhone (Safari) และ Android (Chrome) จริง และเวลาอ่านรูปบนมือถือรุ่นช้า
- ถ้ารูปจริงมักหมุน 90° โดยไม่มี EXIF ให้เพิ่มการลอง 0/90/180/270° ก่อน OCR, ถ้าต้องอ่านป้ายขนส่งภาษาไทยในรูป ให้ลอง `tha` เฉพาะบรรทัดที่ไม่มีเลข (ต้องโหลดข้อมูลภาษาเพิ่มประมาณ 1–2 MB)
