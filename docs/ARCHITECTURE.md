# สถาปัตยกรรม trackbatch

## ภาพรวม

```text
ไฟล์ PDF/Excel ──► bill_import (BillImportBloc) ──► รายการ ParcelEntry + BillSource
                                                        │
                              results (buildResultRows) ◄┤ รวมกับผลเช็ก
                                                        │
                tracking (TrackingCheckBloc) ◄── คีย์ไม่ซ้ำ (carrier, number)
                       │
                       └── HttpTrackingRepository ──► Go /api/tracking/check
                                                        │
                              export (ExportCubit) ◄────┘ ไฟล์ .xlsx
```

แอปใช้ `flutter_bloc` แยกโฟลเดอร์ตามฟีเจอร์ แต่ละฟีเจอร์มี `domain/` (โมเดลบริสุทธิ์), `data/` (อ่านไฟล์หรือเรียก API), `bloc/` (สถานะ), `widgets/` (UI) ตามที่จำเป็น ทุก BLoC สร้างครั้งเดียวใน `lib/app/app.dart`

## BLoC และหน้าที่

| BLoC/Cubit | ไฟล์ | หน้าที่ |
| --- | --- | --- |
| `LanguageCubit` | `core/l10n/language_cubit.dart` | ภาษาปัจจุบัน อ่านและบันทึกผ่าน `LanguagePreference` |
| `ServiceInfoCubit` | `features/tracking/bloc/service_info_cubit.dart` | โหลด `/api/meta`: ตั้งค่าบริการแล้วหรือยัง ขนส่งไหนพร้อม โควตา |
| `BillImportBloc` | `features/bill_import/bloc/` | อ่านไฟล์ เก็บ `BillSource` และ `ParcelEntry` แก้ ลบ เปลี่ยนชีตและคอลัมน์ ข้อความแจ้งปัญหา |
| `TrackingCheckBloc` | `features/tracking/bloc/tracking_check_bloc.dart` | ส่งคีย์ที่ไม่ซ้ำเป็นชุดละไม่เกิน 10 รายงานความคืบหน้า เก็บผลรายคีย์ |
| `ResultsFilterCubit` | `features/results/bloc/results_filter_cubit.dart` | คำค้น บิล ขนส่ง สถานะ และมุมมองแยกบิล/รวม |
| `ExportCubit` | `features/export/bloc/export_cubit.dart` | สร้างไฟล์ .xlsx แล้วสั่งดาวน์โหลด |

`BillFilesAdded` ใช้ transformer `sequential()` ไฟล์จึงถูกอ่านตามลำดับ `TrackingCheckRequested` ใช้ `droppable()` กดเช็กซ้ำระหว่างเช็กอยู่จะไม่เริ่มรอบใหม่ `ImportCleared` และ `TrackingResultsCleared` เพิ่มตัวนับรุ่น เพื่อทิ้งผลที่มาถึงหลังผู้ใช้ล้างข้อมูล

## การนำเข้าไฟล์

`BillFileReader.read` (`features/bill_import/data/bill_file_reader.dart`) ตรวจชนิดและขนาด แล้วคืน `PdfBillRead`, `ExcelBillRead` หรือ `BillReadFailed`

### PDF

1. `web/pdf_bridge.js` (โหลดแบบ lazy ด้วย `importModule`) ใช้ pdf.js 4.10.38 ที่ฝังใน `web/pdfjs/` พร้อม cmaps ดึงข้อความรายหน้าเป็น `[ข้อความ, x, y, กว้าง, สูง]` หน้าไหนพังจะมี `failed: true` ไฟล์ที่มีรหัสผ่านหรือเสียตอบ `{"error": ...}`
2. `PdfLineBuilder` รวมชิ้นข้อความเป็นบรรทัดตามแกน y (ยอมคลาด 45% ของความสูงตัวอักษร) เรียงตาม x และเติมช่องว่างเมื่อห่างพอ
3. `BillPdfParser` แบ่งเป็น "รายการ" ที่ขึ้นต้นด้วยลำดับ เช่น `1.` แล้วหาเลขพัสดุ
   - เลขที่อยู่ติดกันเป็นก้อนเดียว (`TH01234ABCDE5F`) หรือแยกด้วยช่องว่าง/ขีด (`EF 000000002 TH`) ระบบลองต่อก้อนสั้นที่สุดที่ได้รูปแบบเลขพัสดุ
   - จับคู่ป้ายขนส่ง (`FLASH`, `EMS`, `ไปรษณีย์`, `KERRY`/`KEX`, `J&T`, `SPX`, `LAZADA EXPRESS`, `NINJA VAN`, `BEST EXPRESS`, `NIM EXPRESS` ฯลฯ ใน `core/carriers/carrier_label.dart`) ที่อยู่บรรทัดเดียวกันก่อน ไม่มีจึงใช้ป้ายแรกในรายการ ป้ายของขนส่งนอกรายการ (เช่น `DHL`, `SCG EXPRESS`) ได้ขนส่ง `other` และเก็บข้อความป้ายไว้
   - เลขที่ไม่มีป้ายขนส่ง: รูปแบบ S10 ที่ลงท้าย `TH` เป็นไปรษณีย์ไทย นอกนั้นเป็น `other` (ให้ระบบหาขนส่ง) ระบบไม่เดาว่าเลขขึ้นต้น `TH` เป็น Flash เพราะ SPX ก็ใช้เลขขึ้นต้น `TH`
   - รายการที่มีป้ายขนส่งแต่ไม่มีเลขรูปแบบ S10 หรือ `TH...` ระบบใช้ก้อนตัวอักษรหรือตัวเลขแรกในบรรทัดแรก ยาว 8–30 ตัว มีตัวเลขอย่างน้อย 4 ตัว และไม่ใช่เบอร์โทร (`isLabelledCandidate`)
   - รายการที่ไม่มีเลขพัสดุ (เช่นกล่องหรือค่าบริการ) นับเป็น "แถวที่ข้าม"
4. หน้าที่ไม่มีข้อความได้ notice `pdfPageNoText` (ชื่อไฟล์ + หน้า) ถ้าทั้งไฟล์ไม่มีข้อความได้ `pdfNoText` ไม่มี OCR

### Excel

1. `XlsxReader` (`core/xlsx/`) อ่าน .xlsx เองด้วย `archive` + `xml`: shared strings, รูปแบบตัวเลข, วันที่ (รวมระบบ 1904), ชีตที่ซ่อน จำกัด 50,000 แถว 256 คอลัมน์
   - เซลล์ตัวเลขที่ใช้รูปแบบเติมศูนย์ เช่น `000000` จะได้ข้อความที่มีศูนย์นำหน้า (`paddedByFormat`)
   - ตัวเลขเกิน 15 หลักถูก Excel ปัดแล้ว ติดธง `precisionLost`
2. `ExcelColumnGuesser` เลือกชีต แถวหัวตาราง คอลัมน์เลขพัสดุ และคอลัมน์ขนส่งจากคำในหัวตาราง (ไทย อังกฤษ จีน) และจากเนื้อหา
3. `ExcelEntryBuilder` สร้างรายการจากการจับคู่ปัจจุบัน ข้ามเซลล์ว่าง นับเซลล์ที่ไม่มีตัวเลขเป็นแถวที่ข้าม ขนส่งมาจากคอลัมน์ขนส่ง (ข้อความที่ไม่รู้จักได้ `other` พร้อมเก็บข้อความ) → ขนส่งที่เลือกให้ทั้งไฟล์ → เดาจากรูปแบบเลข (เฉพาะไปรษณีย์ไทย) → `other` ติดธง `leadingZerosRestored`, `leadingZerosMaybeLost` (สั้นกว่าความยาวที่พบบ่อย) และ `labelMismatch`
4. เปลี่ยนชีตหรือคอลัมน์ (`ExcelSheetSelected`, `ExcelMappingChanged`) สร้างรายการของไฟล์นั้นใหม่ทั้งหมด

### รายการ

`ParcelEntry` เก็บ `sourceId` (ไฟล์/บิล), `page` หรือ `row`, เลขเดิม (`originalText`), เลขที่ทำให้เป็นมาตรฐาน, ขนส่ง, ป้ายขนส่งในบิล และธง ทุกรายการมีขนส่งเสมอ (ค่าเริ่มต้น `Carrier.other`) `issues` คำนวณปัญหาที่ต้องแก้ก่อนเช็ก (`blockingIssues`: เลขผิดรูปแบบของขนส่งนั้น, ตัวเลขเพี้ยน) ผู้ใช้แก้ด้วย `EditEntryDialog` → `ParcelEntryEdited` ลบด้วย `ParcelEntryRemoved` (แถว Excel ที่ลบถูกจดใน `removedRows` เพื่อใส่หมายเหตุตอนส่งออก)

## การเช็กสถานะ

1. `TrackPage` สร้างแถวผลด้วย `buildResultRows` แล้วหา `uniqueKeys(rows, trackable: ...)` คือคู่ `(carrier, number)` ที่ไม่ซ้ำ ไม่มีปัญหาที่ต้องแก้ และขนส่งนั้นพร้อมใช้ตาม `/api/meta`
2. `TrackingCheckBloc` แบ่งชุดละ `min(maxItemsPerRequest ของเซิร์ฟเวอร์, 10)` ส่งทีละชุด และ emit ความคืบหน้าหลังทุกชุด
3. ผลแต่ละคีย์เป็น `TrackingRecord` (`checking`, `done`, `failed`) ผลที่สำเร็จก่อนหน้ายังอยู่ถ้ารอบใหม่ล้มเหลว
4. เมื่อเซิร์ฟเวอร์ตอบ 429 พร้อม `Retry-After` ไม่เกิน 60 วินาที BLoC รอแล้วส่งชุดเดิมซ้ำ (สูงสุด 3 ครั้ง) ถ้าเกินโควตา เครือข่ายล่ม หรือเซิร์ฟเวอร์ขัดข้อง จะหยุดส่งชุดที่เหลือ ตั้ง `blocking` ให้แสดงแถบอธิบาย และทำเครื่องหมายรายการที่เหลือว่าล้มเหลว
5. "เช็กซ้ำเฉพาะที่ไม่สำเร็จ" ส่ง `uniqueKeys(rows, trackable: ..., onlyFailed: true)`
6. ถ้า `/api/meta` บอกว่ายังไม่ตั้งค่าบริการ ปุ่มเช็กถูกปิดและแสดงแถบ "ยังไม่ได้ตั้งค่าบริการติดตาม" ไม่มีสถานะปลอม

## การรวมผลกับรายการ (dedup fan-out)

`features/results/domain/result_selectors.dart`

- `buildResultRows(importState, trackingState)` สร้าง `ResultRow` หนึ่งแถวต่อ `ParcelEntry` แล้วผูกผลจาก `trackingState.records[entry.trackingKey]` เลขเดียวกันในหลายบิลจึงได้ผลเดียวกันทุกแถว `duplicateCount` บอกว่าเลขนี้ซ้ำกี่แถว
- `ResultRow.carrier` คือขนส่งที่แสดง: ถ้ารายการเป็น `other` และผลเช็กมี `detectedCarrier` จะใช้ขนส่งที่ 17TRACK หาเจอ ชื่อขนส่งในตาราง รายละเอียด ลิงก์ ตัวกรอง และไฟล์ส่งออกใช้ค่านี้ ส่วนคีย์เช็ก (`trackingKey`) ยังเป็น `other` เหมือนเดิม
- `ResultRow.group` จัดเป็น ส่งถึงแล้ว / ระหว่างทาง / ต้องตรวจ (`StatusSummary.of` นับให้แต่ละบิลและภาพรวม)
- `filterRows` ใช้ `ResultsFilter` (คำค้น บิล ขนส่ง สถานะ) ตัวเลือกขนส่งในตัวกรองมีเฉพาะขนส่งที่อยู่ในผลตอนนั้น
- UI: `ResultsTableHeader` + `ResultTableRow` บนจอกว้าง ≥ 900px, `ResultListTile` บนมือถือ, `ParcelDetailView` แสดงเหตุการณ์ (dialog บนเดสก์ท็อป, bottom sheet บนมือถือ)

## ลิงก์เว็บขนส่ง

`core/carriers/carrier_catalog.dart` สร้างลิงก์ตรงเฉพาะเมื่อเลขตรงรูปแบบ โดเมนตรงกับโดเมนทางการ และใช้ https (ตอนนี้มีแค่ Flash และไปรษณีย์ไทย) ไม่อย่างนั้น `CarrierLinks` ให้ปุ่มคัดลอกเลขและเปิดหน้าค้นหาทางการ ขนส่ง `other` ที่ยังหาไม่เจอไม่มีลิงก์ มีแค่ปุ่มคัดลอกเลข ลิงก์เปิดแท็บใหม่ด้วย `noopener,noreferrer` ข้อมูลชุดนี้ต้องตรงกับ `api-trackbatch/internal/carrier/carrier.go`

## การส่งออก

`ExportWorkbookBuilder` (`features/export/data/`) สร้าง `XlsxOutSheet` แล้ว `XlsxWriter` เขียนไฟล์ ชื่อไฟล์ `trackbatch-yyyyMMdd-HHmm.xlsx`

- บิล PDF: หนึ่งชีตต่อบิล คอลัมน์ ลำดับ, เลขพัสดุ, ขนส่ง, ป้ายขนส่งในบิล, บิล, หน้า, สถานะ, รายละเอียด, เวลาเหตุการณ์ล่าสุด, เวลาที่เช็ก, หมายเหตุ
- ไฟล์ Excel: คงคอลัมน์และลำดับแถวเดิม (คอลัมน์เลขพัสดุเป็นข้อความ) แล้วต่อท้าย สถานะ, รายละเอียด, เวลาเหตุการณ์, เวลาที่เช็ก, หมายเหตุ แถวที่ลบหรือแก้มีหมายเหตุ
- หัวคอลัมน์ที่ระบบเพิ่มมาจากไฟล์ภาษา (`exportColumn*`) ตามภาษาปัจจุบัน
- ส่งออกได้แม้ยังไม่เช็ก เช็กล้มเหลว หรือไม่ได้ตั้งค่าบริการ (สถานะจะเป็น "ยังไม่ได้เช็ก" หรือข้อความข้อผิดพลาด)
- ชื่อชีตไม่ซ้ำ ไม่เกิน 31 ตัวอักษร และไม่มีอักขระต้องห้าม (`uniqueSheetNames`)

## เบราว์เซอร์

`core/browser/browser_services.dart` กำหนด interface ส่วน `browser_services_web.dart` ใช้ `package:web` + `dart:js_interop` และ `browser_services_stub.dart` ใช้ในเทสต์ (เลือกด้วย conditional export)

| บริการ | ทำงานอย่างไร |
| --- | --- |
| `FilePicker` | `<input type=file multiple>` ที่ซ่อนไว้ |
| `FileDropTarget` | ฟัง `dragover`/`drop` ทั้งหน้าต่าง |
| `FileSaver` | Blob + `<a download>` แล้ว revoke URL |
| `LinkOpener` | `openInNewTab`: `window.open(url, '_blank', 'noopener,noreferrer')` สำหรับเว็บขนส่ง / `navigate`: `window.location.assign(url)` สำหรับหน้าแรก วิธีใช้ และความเป็นส่วนตัว |
| `LanguagePreference` | อ่านคุกกี้ `tb_lang` ก่อน แล้ว localStorage `trackbatch.lang` เฉพาะเมื่อคุกกี้ `tb_consent=accepted` ตอนบันทึก: ยินยอมแล้วเก็บ localStorage + คุกกี้ 1 ปี ไม่อย่างนั้นลบ localStorage และใช้ session cookie ตั้ง `<html lang>` ทุกครั้ง แอปไม่มีแถบยินยอมเอง (แถบอยู่ในหน้าเว็บของ Go) |

เมนูหน้าแรก วิธีใช้ และความเป็นส่วนตัวใน `/track/` เปิดในแถบเดิม ถ้ามีไฟล์ที่นำเข้าแล้วหรือกำลังอ่านไฟล์ จะถามยืนยันก่อน (`leavePageConfirm*`) เพราะข้อมูลบิลอยู่แค่ในหน่วยความจำของแถบนั้น ลิงก์เว็บขนส่งยังเปิดแถบใหม่เพื่อไม่ให้ผลที่เช็กแล้วหาย

ข้อจำกัดจาก CSP ของ Go: ห้ามโหลดสคริปต์จากโดเมนอื่น ห้าม `eval` (pdf.js ตั้ง `isEvalSupported: false`) worker ของ pdf.js มาจากเซิร์ฟเวอร์เราเอง

## ภาษา

ดู [I18N.md](I18N.md)

## Widget กลาง

ดู [SHARED_WIDGETS.md](SHARED_WIDGETS.md)

## เทสต์

| โฟลเดอร์ | ครอบคลุม |
| --- | --- |
| `test/core/` | รูปแบบเลขและป้ายขนส่ง, ลิงก์ทางการ, อ่าน/เขียน xlsx, ภาษาและรูปแบบวันที่ |
| `test/features/bill_import/` | แยก PDF (fixture สังเคราะห์), Excel (ศูนย์นำหน้า ไม่มีคอลัมน์ขนส่ง), BLoC นำเข้าหลายไฟล์ แก้ ลบ และบิลจริงผ่านตัวแปร env |
| `test/features/tracking/` | แบ่งชุด ความคืบหน้า ล้มเหลวบางส่วน โควตา rate limit เช็กซ้ำ ล้างผล และ HTTP repository |
| `test/features/results/` | จัดกลุ่ม ตัดซ้ำแล้วกระจายผล ตัวกรอง |
| `test/features/export/` | ชีตต่อบิล คงคอลัมน์ Excel เดิม เปิดไฟล์ที่ส่งออกกลับมาอ่าน ส่งออกเมื่อไม่มี API |
| `test/widgets/` | หน้า `/track/` ครบ 3 ภาษา × มือถือ/เดสก์ท็อป รายละเอียดและลิงก์ แก้รายการ ลากวาง ตัวกรอง ไฟล์มีปัญหา เซิร์ฟเวอร์ล่ม |
| `e2e/` | เบราว์เซอร์จริงกับ Go และ mock ผู้ให้บริการ (ดู README) |
