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

## ผลการทดสอบล่าสุด (2026-12-07)

```text
$ flutter analyze
No issues found!

$ flutter test
+70 ~1: All tests passed!          (~1 = real_bill_test ถูกข้ามเมื่อไม่ตั้ง TRACKBATCH_REAL_BILL_JSON)

$ TRACKBATCH_REAL_BILL_JSON=<ไฟล์ชั่วคราวนอก repo> flutter test test/features/bill_import/real_bill_test.dart
+1: All tests passed!

$ flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
✓ Built build/web

$ TRACKBATCH_REAL_BILL=<path นอก repo> node e2e/run.mjs
PASS th mobile: import, review and export without a tracking service
PASS th desktop: import, review and export without a tracking service
PASS en mobile: import, review and export without a tracking service
PASS en desktop: import, review and export without a tracking service
PASS zh-Hans mobile: import, review and export without a tracking service
PASS zh-Hans desktop: import, review and export without a tracking service
PASS check all, partial failure, retry failed only, details and carrier link
PASS rows without a carrier are detected by the tracking service
PASS quota exceeded keeps checked items and explains the limit
PASS rate-limited checks wait for Retry-After and finish every batch
PASS unreadable and scanned files are reported per file and page
PASS direct /track/ links and refresh load the app
PASS language choice is shared between site pages and the app
PASS real bill: 26 Flash, 1 Thailand Post, 2 non-parcel rows skipped

14/14 scenarios passed
```

ฝั่ง Go: `gofmt -l .` ว่าง, `go vet ./...` ผ่าน, `go test ./...` 57 test functions ผ่าน

## งานค้าง

- ทดสอบกับบริการติดตามจริงเมื่อได้คีย์ (ตอนนี้ทดสอบกับ mock เท่านั้น) และตรวจว่าข้อความเหตุการณ์จริงแสดงผลดีทั้งสามภาษา
- ทดสอบบน Windows จริง (ขั้นตอนใน README เขียนตามเครื่องมือมาตรฐานแต่ยังไม่ได้รันบน Windows) และบน Safari/Firefox (E2E ใช้ Chrome)
- ทดสอบกับบิลจริงรูปแบบอื่นนอกจาก "2315" และไฟล์ Excel จริงจากร้านค้า
- ยืนยันรูปแบบลิงก์ตรงของ KEX, J&T, SPX, LEX, Ninja Van, BEST และ Nim จากเว็บทางการ ถ้ายืนยันได้ค่อยเพิ่ม `directUrlTemplate` ทั้งสองฝั่ง
- ทดสอบการหาขนส่งอัตโนมัติของ 17TRACK กับเลขจริงหลายขนส่ง (ตอนนี้ทดสอบกับ mock)
