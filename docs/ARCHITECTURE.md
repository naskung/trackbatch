# สถาปัตยกรรม trackbatch

## ภาพรวม

```text
ไฟล์ PDF/Excel/รูป ──► bill_import (BillImportBloc) ──► รายการ ParcelEntry + BillSource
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
| `ServiceInfoCubit` | `features/tracking/bloc/service_info_cubit.dart` | โหลด `/api/meta`: ตั้งค่าบริการแล้วหรือยัง ขนส่งไหนพร้อม ขนส่งไหนคิดเงินต่อเลข (`meteredCarriers`) โควตา |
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
4. หน้าที่ไม่มีข้อความ (สแกน) ถูกส่งไปอ่านจากภาพ (ดูหัวข้อถัดไป) แล้วใช้ผลแทนหน้าเดิมก่อนเข้า `BillPdfParser` หน้าที่ยังว่างได้ notice `pdfPageNoText` (ชื่อไฟล์ + หน้า) ถ้าทั้งไฟล์ไม่มีข้อความได้ `pdfNoText`

### รูปถ่ายและหน้าสแกน (OCR ในเบราว์เซอร์)

รูป `.jpg`/`.jpeg`/`.png`/`.webp` ได้ `SourceKind.image` ผ่านเส้นทางเดียวกับ PDF: ข้อความจากรูปถูกแปลงเป็น `PdfPageText` แล้วใช้ `BillPdfParser` ตัวเดิม ผลออกมาเป็น `PdfBillRead` ที่มี `kind` และ `pageImages`

1. `web/ocr_bridge.js` (โหลดแบบ lazy ด้วย `importModule` ผ่าน `ocr_engine_web.dart`) ใช้ tesseract.js 7.0.0 ที่ฝังใน `web/ocr/` สร้าง worker ครั้งแรกที่มีรูปให้อ่าน ปิดเองเมื่อว่าง 120 วินาที
   - ตั้งค่า: ภาษา `eng` อย่างเดียว (ลอง `eng+tha` แล้วเลข S10 เพี้ยนมากกว่า), LSTM (`oem 1`), `psm 6`, `preserve_interword_spaces=1`, `thresholding_method=2` (Sauvola ทนเงา), `cacheMethod: "none"` (ไม่เขียน IndexedDB), `workerBlobURL: false` (worker มาจาก URL ของเรา ผ่าน CSP `worker-src 'self'`)
   - เลือก `tesseract-core-simd-lstm` ถ้า `WebAssembly.validate` รับคำสั่ง SIMD ไม่อย่างนั้นใช้ `tesseract-core-lstm`
   - โหลดครั้งแรกประมาณ 6 MB (core wasm 2.86 MB + `eng.traineddata.gz` 2.95 MB) เฉพาะเมื่อผู้ใช้เพิ่มรูปหรือ PDF สแกน
2. เตรียมภาพก่อนอ่าน
   - ถอดรูปด้วย `createImageBitmap(blob, {imageOrientation: "from-image"})` (หมุนตาม EXIF) ถ้าไม่ได้ใช้ `<img>` จาก object URL รูปที่ถอดไม่ได้ตอบ `{"error":"unreadable"}`
   - หาความเอียง: ย่อเหลือด้านยาว 600 px หาจุดมืดด้วยค่าเฉลี่ยรอบจุด (หน้าต่าง 30 px ผ่าน integral image, มืดถ้าต่ำกว่า 85% ของค่าเฉลี่ย) แล้วลองมุม −15° ถึง 15° ทีละ 0.5° เลือกมุมที่ผลรวมกำลังสองของ projection profile สูงสุด
   - หมุนกลับบน canvas พื้นขาว ปรับด้านยาวให้อยู่ระหว่าง 1,600–3,000 px แล้วส่งให้ tesseract
   - ภาพสำหรับแสดงผลเป็น JPEG ด้านยาว 1,600 px คุณภาพ 0.85 อยู่ในหน่วยความจำเท่านั้น
   - ผลเป็น JSON `{width, height, angle, confidence, lines: [[text, x0, y0, x1, y1, conf, words], ...]}` และไบต์ของภาพแสดงผล (`OcrPage` ใน `data/ocr/ocr_page.dart`)
3. `OcrReading` (`data/ocr/ocr_reading.dart`)
   - `fixLine` ต่อก้อนที่แยกด้วยช่องว่างหรือขีด (ไม่เกิน 3 ก้อน) ให้ได้ 13 ตัว แล้วใช้ `coerceS10`: ช่องตัวเลขแปลง O/Q/D→0, I/L→1, Z→2, S→5, G→6, B→8 ช่องตัวอักษรแปลงกลับ ต้องมีตัวอักษรเดิมในช่องตัวอักษรอย่างน้อย 3 ตัวและแก้ไม่เกิน 3 ตัว ได้รูปแบบ S10 แม้เลขตรวจสอบไม่ผ่าน (รายการนั้นจะติดธงไม่แน่ใจ)
   - เลขตรวจสอบ S10 ตาม UPU: น้ำหนัก 8,6,4,2,3,5,9,7 แล้ว `11 − ผลรวม mod 11` (10→0, 11→5)
   - `pageText` แปลงคำเป็นชิ้นข้อความแบบ pdf.js (`y` นับจากล่าง) เพื่อให้ `PdfLineBuilder` และ `BillPdfParser` ทำงานเหมือนเดิม
   - `annotate` หาคำที่ประกอบเป็นเลขแต่ละรายการ (เทียบแบบแปลงตัวคล้ายเป็นตัวเลขก่อน) เก็บกรอบเป็นสัดส่วนของภาพใน `TextRegion` และติด `EntryFlag.photoUncertain` เมื่อ: เลข S10 ที่เลขตรวจสอบไม่ผ่าน หรือเลขอื่นที่ความมั่นใจต่ำกว่า 75 หรือมีตัวอักษรที่คล้ายตัวเลข (`OQDILZSGB`) ตั้งแต่ตัวที่ 3 เป็นต้นไป เลข `TH...` ของ Flash/SPX ไม่มีเลขตรวจสอบ ระบบจึงไม่เดาแก้ ให้ผู้ใช้เทียบกับรูป
4. หน้าสแกนใน PDF: `pdf_bridge.js` `renderPage` วาดหน้าเป็น PNG ด้านยาว 2,400 px (scale ไม่เกิน 4) แล้วอ่านแบบเดียวกับรูป อ่านเฉพาะหน้าที่ไม่มีข้อความ สูงสุด `BillFileReader.maxOcrPages` (20) หน้าต่อไฟล์ เกินได้ `ocrPageLimit`
5. Notice ของรูป: `imageUnreadable` (ถอดรูปไม่ได้), `imageNoText`, `imageNoTrackingNumbers`, `ocrUnavailable` (โหลดตัวอ่านไม่สำเร็จ หรือไม่มี `OcrEngine` เช่นใน `flutter test`)
6. `BillImportBloc` เก็บภาพไว้ใน `BillSource.pageImages` (`Map<int, PageImage>`) ถ้าเพิ่มรูปหลายรูปของบิลยาว เลขที่มีอยู่แล้วจากรูปก่อนหน้าจะถูกข้ามและนับใน `duplicatesSkipped` (เทียบเฉพาะกับแหล่งที่เป็นรูป)
7. UI: `ParcelEntry.region` + `BillSource.imageOfPage(page)` → `EntryPhoto.of` สร้าง `PhotoSnippet` ในรายละเอียด (`ParcelDetailView`) และใน `EditEntryDialog` ขีดเส้นใต้ตำแหน่งจาก `OcrReading.confusablePositions` เฉพาะรายการที่ไม่แน่ใจ `EntryIssue.photoUncertain` ไม่บล็อกการเช็ก แก้เลขแล้ว (`corrected`) ธงหายแต่กรอบยังอยู่ บนมือถือ `FileDropZone` มีปุ่ม `takePhotoButton` ที่เรียก `FilePicker.pickFiles(accept: imageTypes, camera: true)`

ทดสอบ: `flutter test` ไม่มีเบราว์เซอร์ จึงใช้ `FixtureOcrEngine` ที่อ่านผล OCR จริงที่บันทึกไว้ใน `test/fixtures/*.ocr.json` (สร้างด้วย `tool/ocr_dump.mjs`) ส่วน E2E ใช้ตัวอ่านจริงใน Chrome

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

1. `TrackPage` สร้างแถวผลด้วย `buildResultRows` แล้วหา `uniqueKeys(rows, trackable: ...)` คือคู่ `(carrier, number)` ที่ไม่ซ้ำ ไม่มีปัญหาที่ต้องแก้ และขนส่งนั้นพร้อมใช้ตาม `/api/meta` แบ่งเป็นสองทาง
   - "เช็กสถานะทั้งหมด" ส่งเฉพาะขนส่งฟรี (`ServiceInfo.canCheckFree` ตอนนี้คือไปรษณีย์ไทย)
   - ขนส่งที่คิดเงินต่อเลข (`canCheckMetered` คือขนส่งที่เซิร์ฟเวอร์ส่ง `metered: true` ตอนนี้คือทุกเจ้าที่ใช้ 17TRACK) ส่งเฉพาะเมื่อผู้ใช้กด "เช็กในเว็บ": ปุ่มรวมในการ์ด (`CheckActionsBar` ส่วน `_MeteredSection`) ส่ง `uniqueKeys(..., onlyPending: true)` ไม่เกิน `quota.metered.available` ส่วนปุ่มรายแถว (ในรายละเอียด และไอคอนในตารางบนเดสก์ท็อป) ส่งเลขเดียว แถวที่ `pending` คือยังไม่เช็กหรือเช็กไม่สำเร็จ
   - `ServiceInfo.optionFor(carrier, meteredAvailable:)` คืน `CheckOption` (`checkAll`, `inSite`, `inSiteUsedUp`, `carrierSiteOnly`) ใช้เลือกข้อความ "ยังไม่ได้เช็ก" และปุ่มในรายละเอียด เมื่อโควตาหมดหรือขนส่งยังไม่ตั้งค่า แอปบอกให้กด "เปิดเว็บขนส่ง" ซึ่งเปิดพร้อมเลขพัสดุ
   - จำนวนที่เหลือมาจาก `quota.metered.available` ของคำตอบเช็กล่าสุด (`TrackingCheckState.quota`) หรือของ `/api/meta` ถ้ายังไม่เคยเช็ก
2. `TrackingCheckBloc` แบ่งชุดละ `min(maxItemsPerRequest ของเซิร์ฟเวอร์, 10)` ส่งทีละชุด และ emit ความคืบหน้าหลังทุกชุด
3. ผลแต่ละคีย์เป็น `TrackingRecord` (`checking`, `done`, `failed`) ผลที่สำเร็จก่อนหน้ายังอยู่ถ้ารอบใหม่ล้มเหลว
4. เมื่อเซิร์ฟเวอร์ตอบ 429 พร้อม `Retry-After` ไม่เกิน 60 วินาที BLoC รอแล้วส่งชุดเดิมซ้ำ (สูงสุด 3 ครั้ง) ถ้าเกินโควตา เครือข่ายล่ม หรือเซิร์ฟเวอร์ขัดข้อง จะหยุดส่งชุดที่เหลือ ตั้ง `blocking` ให้แสดงแถบอธิบาย และทำเครื่องหมายรายการที่เหลือว่าล้มเหลว
5. "เช็กซ้ำเฉพาะที่ไม่สำเร็จ" ส่ง `uniqueKeys(rows, trackable: ..., onlyFailed: true)` เฉพาะขนส่งฟรี รายการขนส่งที่คิดเงินที่ไม่สำเร็จยังนับเป็น `pending` และอยู่ในปุ่ม "เช็กในเว็บ" 
6. ถ้า `/api/meta` บอกว่ายังไม่ตั้งค่าบริการ ปุ่มเช็กถูกปิดและแสดงแถบ "ยังไม่ได้ตั้งค่าบริการติดตาม" ไม่มีสถานะปลอม

## การรวมผลกับรายการ (dedup fan-out)

`features/results/domain/result_selectors.dart`

- `buildResultRows(importState, trackingState)` สร้าง `ResultRow` หนึ่งแถวต่อ `ParcelEntry` แล้วผูกผลจาก `trackingState.records[entry.trackingKey]` เลขเดียวกันในหลายบิลจึงได้ผลเดียวกันทุกแถว `duplicateCount` บอกว่าเลขนี้ซ้ำกี่แถว
- `ResultRow.carrier` คือขนส่งที่แสดง: ถ้ารายการเป็น `other` และผลเช็กมี `detectedCarrier` จะใช้ขนส่งที่ 17TRACK หาเจอ ชื่อขนส่งในตาราง รายละเอียด ลิงก์ ตัวกรอง และไฟล์ส่งออกใช้ค่านี้ ส่วนคีย์เช็ก (`trackingKey`) ยังเป็น `other` เหมือนเดิม
- `ResultRow.group` จัดเป็น ส่งถึงแล้ว / ระหว่างทาง / ต้องตรวจ (`StatusSummary.of` นับให้แต่ละบิลและภาพรวม)
- `filterRows` ใช้ `ResultsFilter` (คำค้น บิล ขนส่ง สถานะ) ตัวเลือกขนส่งในตัวกรองมีเฉพาะขนส่งที่อยู่ในผลตอนนั้น
- UI: `ResultsTableHeader` + `ResultTableRow` บนจอกว้าง ≥ 900px, `ResultListTile` บนมือถือ, `ParcelDetailView` แสดงเหตุการณ์ (dialog บนเดสก์ท็อป, bottom sheet บนมือถือ)

## ลิงก์เว็บขนส่ง

`core/carriers/carrier_catalog.dart` สร้างลิงก์ตรงเฉพาะเมื่อเลขตรงรูปแบบ โดเมนตรงกับโดเมนทางการ และใช้ https (ทุกขนส่งยกเว้น `other` รูปแบบและวิธียืนยันอยู่ใน `../api-trackbatch/docs/PROVIDERS.md`) ไม่อย่างนั้น `CarrierLinks` ให้ปุ่มคัดลอกเลขและเปิดหน้าค้นหาทางการ ขนส่ง `other` ที่ยังหาไม่เจอไม่มีลิงก์ มีแค่ปุ่มคัดลอกเลข ลิงก์เปิดแท็บใหม่ด้วย `noopener,noreferrer` ข้อมูลชุดนี้ต้องตรงกับ `api-trackbatch/internal/carrier/carrier.go`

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
| `FilePicker` | `<input type=file multiple>` ที่ซ่อนไว้ ถ้า `camera: true` เลือกได้ไฟล์เดียวและตั้ง `capture="environment"` (กล้องหลังบนมือถือ) |
| `FileDropTarget` | ฟัง `dragover`/`drop` ทั้งหน้าต่าง |
| `FileSaver` | Blob + `<a download>` แล้ว revoke URL |
| `LinkOpener` | `openInNewTab`: `window.open(url, '_blank', 'noopener,noreferrer')` สำหรับเว็บขนส่ง / `navigate`: `window.location.assign(url)` สำหรับหน้าแรก วิธีใช้ และความเป็นส่วนตัว |
| `LanguagePreference` | อ่านคุกกี้ `tb_lang` ก่อน แล้ว localStorage `trackbatch.lang` เฉพาะเมื่อคุกกี้ `tb_consent=accepted` ตอนบันทึก: ยินยอมแล้วเก็บ localStorage + คุกกี้ 1 ปี ไม่อย่างนั้นลบ localStorage และใช้ session cookie ตั้ง `<html lang>` ทุกครั้ง แอปไม่มีแถบยินยอมเอง (แถบอยู่ในหน้าเว็บของ Go) |

เมนูหน้าแรก วิธีใช้ และความเป็นส่วนตัวใน `/track/` เปิดในแถบเดิม ถ้ามีไฟล์ที่นำเข้าแล้วหรือกำลังอ่านไฟล์ จะถามยืนยันก่อน (`leavePageConfirm*`) เพราะข้อมูลบิลอยู่แค่ในหน่วยความจำของแถบนั้น ลิงก์เว็บขนส่งยังเปิดแถบใหม่เพื่อไม่ให้ผลที่เช็กแล้วหาย

## ตัวนับผู้เข้าชม

`features/presence/data/presence_reporter.dart` ส่ง `POST /api/presence` แบบไม่มี body ทันทีที่แอปเริ่ม (`main.dart` เรียก `AppDependencies.presence?.start()`) แล้วทุก 1 นาที ข้ามเมื่อ `WidgetsBinding.lifecycleState` เป็น `hidden`/`paused`/`detached` (แท็บไม่แสดง) ไม่สนใจผลตอบกลับและความผิดพลาดของเครือข่าย แอปไม่แสดงตัวเลข ตัวเลขแสดงท้ายหน้าเว็บของ Go วิธีนับและสิ่งที่เซิร์ฟเวอร์เก็บอยู่ใน `../api-trackbatch/docs/ARCHITECTURE.md` เทสต์ใน widget/E2E ไม่ส่ง `presence` จึงไม่มีสัญญาณ ยกเว้น E2E "visitor counter"

ข้อจำกัดจาก CSP ของ Go: ห้ามโหลดสคริปต์จากโดเมนอื่น ห้าม `eval` (pdf.js ตั้ง `isEvalSupported: false`) worker ของ pdf.js และ tesseract.js มาจากเซิร์ฟเวอร์เราเอง WebAssembly ของ tesseract ใช้ `'wasm-unsafe-eval'` ตัวเดียวกับ CanvasKit

## ภาษา

ดู [I18N.md](I18N.md)

## Widget กลาง

ดู [SHARED_WIDGETS.md](SHARED_WIDGETS.md)

## เทสต์

| โฟลเดอร์ | ครอบคลุม |
| --- | --- |
| `test/core/` | รูปแบบเลขและป้ายขนส่ง, ลิงก์ทางการ, อ่าน/เขียน xlsx, ภาษาและรูปแบบวันที่ |
| `test/features/bill_import/` | แยก PDF (fixture สังเคราะห์), Excel (ศูนย์นำหน้า ไม่มีคอลัมน์ขนส่ง), BLoC นำเข้าหลายไฟล์ แก้ ลบ, รูปถ่ายและหน้าสแกน (`ocr_reading_test`, `photo_import_test`) และบิลจริงผ่านตัวแปร env |
| `test/features/tracking/` | แบ่งชุด ความคืบหน้า ล้มเหลวบางส่วน โควตา rate limit เช็กซ้ำ ล้างผล และ HTTP repository |
| `test/features/results/` | จัดกลุ่ม ตัดซ้ำแล้วกระจายผล ตัวกรอง |
| `test/features/export/` | ชีตต่อบิล คงคอลัมน์ Excel เดิม เปิดไฟล์ที่ส่งออกกลับมาอ่าน ส่งออกเมื่อไม่มี API |
| `test/widgets/` | หน้า `/track/` ครบ 3 ภาษา × มือถือ/เดสก์ท็อป รายละเอียดและลิงก์ แก้รายการ ลากวาง ตัวกรอง ไฟล์มีปัญหา เซิร์ฟเวอร์ล่ม |
| `e2e/` | เบราว์เซอร์จริงกับ Go และ mock ผู้ให้บริการ (ดู README) |
