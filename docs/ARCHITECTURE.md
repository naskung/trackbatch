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
| `ServiceInfoCubit` | `features/tracking/bloc/service_info_cubit.dart` | โหลด `/api/meta`: ตั้งค่าบริการแล้วหรือยัง ขนส่งไหนพร้อม ขนส่งไหนคิดเงินต่อเลข (`meteredCarriers`) โควตา และบัญชีสมาชิก (`quota.account`) `refresh()` โหลดใหม่แบบเงียบ (ไม่แสดงสถานะกำลังโหลด ล้มเหลวก็คงค่าเดิม) เรียกเมื่อแท็บกลับมาแสดง (`AppLifecycleListener.onResume` ใน `TrackPage`) |
| `BillImportBloc` | `features/bill_import/bloc/` | อ่านไฟล์ เก็บ `BillSource` และ `ParcelEntry` แก้ ลบ เปลี่ยนชีตและคอลัมน์ ข้อความแจ้งปัญหา รับเลขที่ผู้ใช้พิมพ์เอง (`TrackingNumbersTyped` เลือกขนส่งได้) และขนส่งที่ผู้ใช้เลือกให้แถว (`ParcelCarrierChosen`) |
| `TrackingCheckBloc` | `features/tracking/bloc/tracking_check_bloc.dart` | ส่งคีย์ที่ไม่ซ้ำเป็นชุดละไม่เกิน 10 รายงานความคืบหน้า เก็บผลรายคีย์ และถามซ้ำเลขที่ยังไม่มีข้อมูลให้เอง (`TrackingWaitingPolled`) |
| `ResultsFilterCubit` | `features/results/bloc/results_filter_cubit.dart` | คำค้น บิล ขนส่ง สถานะ และมุมมองแยกบิล/รวม |
| `ExportCubit` | `features/export/bloc/export_cubit.dart` | สร้างไฟล์ .xlsx แล้วสั่งดาวน์โหลด |
| `ChatCubit` | `features/site/bloc/chat_cubit.dart` | แชทกับทีมงาน: เปิด/ปิดหน้าต่าง ข้อความ จุดแจ้งข้อความใหม่ ส่งข้อความ และดึงข้อความใหม่ (ทุก 5 วินาทีเมื่อเปิดหน้าต่าง ทุก 30 วินาทีเมื่อปิด เฉพาะเมื่อมีบทสนทนาแล้วและแท็บแสดงอยู่) |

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
   - ชื่อผู้รับ (`ParsedParcel.recipient`): `recipientOnLine` (`data/recipient_name.dart`) หาบรรทัดที่ขึ้นต้นด้วย `ผู้รับ`/`ชื่อผู้รับ`/`ผู้รับสินค้า`, `Recipient:`/`Receiver:`/`Consignee:` หรือ `收件人`/`收货人` แล้วตัดเบอร์โทร และคำว่า โทร/เบอร์/ที่อยู่ กับข้อความหลังคำนั้นทิ้ง ชื่อยาวเกิน 60 ตัวถูกตัดแล้วต่อ `…` ถ้าบรรทัดผู้รับบรรทัดแรกของไฟล์อยู่ก่อนรายการแรก (แบบบิลที่ใช้อยู่: ผู้ส่ง → ผู้รับ → `1. เลข ขนส่ง`) แต่ละรายการได้ชื่อจากบรรทัดผู้รับล่าสุดก่อนรายการนั้น ไม่อย่างนั้นได้จากบรรทัดผู้รับแรกในรายการเอง ชื่อที่อยู่บรรทัดเดียวกับลำดับใช้ก่อนเสมอ เลขนอกรายการที่มีลำดับไม่มีชื่อ
   - pdf.js ใส่ช่องว่างเกินรอบสระและวรรณยุกต์ไทย (`ร้ าน`, `ลู กค้า`) `joinThaiPdfSpacing` ลบช่องว่างก่อนสระหรือเครื่องหมายที่ขึ้นต้นคำไม่ได้ และช่องว่างหลังสระบน/ล่างหรือวรรณยุกต์ที่ตามด้วยพยัญชนะไทย ข้อเสียคือชื่อที่คำแรกลงท้ายด้วยสระบน/ล่างหรือวรรณยุกต์ (เช่น `มณี ใจดี`) จะติดกัน เลือกแบบนี้เพราะคำที่แตกกลางอ่านยากกว่า ยังไม่ได้ตรวจกับบิลจริง (ดู `real_bill_test.dart`)
   - OCR ใช้ภาษาอังกฤษอย่างเดียว รูปถ่ายและหน้าสแกนจึงไม่มีชื่อผู้รับภาษาไทย
   - หน้าที่อ่านจากภาพ (`parse(..., scannedPages:)`: รูปถ่ายคือหน้า 1 ส่วน PDF สแกนคือหน้าที่ผ่าน OCR) รับเลขเพิ่มจาก `findScannedTokens` แม้ไม่อยู่ในรายการที่มีลำดับ เพราะใบรับฝากหรือใบเสร็จ เช่นของ J&T พิมพ์เลขลอย ๆ ใต้คำว่า Waybill:
     - เลขตัวเลขล้วน 12 หลัก (รูปแบบที่ J&T ใช้บ่อย) ก้อนเดียว หรือหลายก้อนที่แยกด้วยช่องว่าง/ขีด 1–2 ตัว ไม่เกิน 4 ก้อน ก้อนละอย่างน้อย 3 หลัก ถ้าก้อนข้างหน้าหรือข้างหลังเป็นตัวเลขที่ต่อกันได้ (เช่น `1234 5678 9012 3456`) ถือว่าเป็นเลขยาวกว่าและไม่รับ เบอร์โทร (9–10 หลัก) วันที่ และยอดเงินไม่ถึง 12 หลักจึงไม่ถูกรับ
     - เลขรูปแบบอื่น (ยาว ≥ 10 ตัว มีตัวเลข ≥ 6 ตัว ผ่าน `isLabelledCandidate`) รับเฉพาะเมื่อบรรทัดมีป้ายขนส่ง หรืออยู่หลังคำ `TRACKING`/`TRACK NO`/`WAYBILL`/`AWB`/`PARCEL NO|ID` ในบรรทัดเดียวกัน หรือบรรทัดก่อนหน้ามีคำเหล่านั้น เลขที่อยู่ก่อนคำ (เช่น Order ID) ไม่ถูกรับ
     - ขนส่ง: ป้ายที่ใกล้ที่สุดในบรรทัด → ป้ายในรายการ → ถ้าทั้งหน้ามีป้ายขนส่งที่รู้จักเพียงเจ้าเดียว ใช้เจ้านั้น → `other` (ให้ระบบหาขนส่งเหมือนเลขที่พิมพ์เอง)
     - PDF ที่มีข้อความจริงไม่ใช้กฎนี้ ผลของบิลเดิมจึงไม่เปลี่ยน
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
   - `coerceDigits`: ก้อนยาว 12 ตัวที่สองตัวแรกไม่ใช่ตัวอักษรทั้งคู่ มีตัวอักษรคล้ายตัวเลข 1–2 ตัว (เช่น `8000O0000017`) แปลงเป็นตัวเลขล้วน รายการนั้นติดธงไม่แน่ใจเสมอ (`annotate` เทียบข้อความเดิมของคำกับเลขที่ได้)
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
2. `ExcelColumnGuesser` เลือกชีต แถวหัวตาราง คอลัมน์เลขพัสดุ และคอลัมน์ขนส่งจากคำในหัวตาราง (ไทย อังกฤษ จีน) และจากเนื้อหา คอลัมน์ชื่อผู้รับ (`nameColumn`) เดาจากหัวตารางเท่านั้น: คำของผู้รับ (`ชื่อผู้รับ`, `Recipient`, `收件人`) มาก่อนคำทั่วไป (`ชื่อลูกค้า`, `Customer`, `Name`, `姓名`) และไม่เลือกหัวที่มีคำของเบอร์ ที่อยู่ ผู้ส่ง ร้าน สินค้า ไฟล์ ขนส่ง หรือรหัส ผู้ใช้เปลี่ยนหรือเลือก "ไม่มีคอลัมน์ชื่อ" ได้ใน `ExcelMappingPanel` `ExcelEntryBuilder` เก็บชื่อผ่าน `cleanRecipient` (ตัดเบอร์โทรและจำกัด 60 ตัวเหมือน PDF)
3. `ExcelEntryBuilder` สร้างรายการจากการจับคู่ปัจจุบัน ข้ามเซลล์ว่าง นับเซลล์ที่ไม่มีตัวเลขเป็นแถวที่ข้าม ขนส่งมาจากคอลัมน์ขนส่ง (ข้อความที่ไม่รู้จักได้ `other` พร้อมเก็บข้อความ) → ขนส่งที่เลือกให้ทั้งไฟล์ → เดาจากรูปแบบเลข (เฉพาะไปรษณีย์ไทย) → `other` ติดธง `leadingZerosRestored`, `leadingZerosMaybeLost` (สั้นกว่าความยาวที่พบบ่อย) และ `labelMismatch`
4. เปลี่ยนชีตหรือคอลัมน์ (`ExcelSheetSelected`, `ExcelMappingChanged`) สร้างรายการของไฟล์นั้นใหม่ทั้งหมด

### เลขที่พิมพ์เอง

`TypedNumberBar` (ใต้ `FileDropZone`) ให้พิมพ์หรือวางเลขโดยไม่ต้องมีไฟล์ มี `CarrierDropdown` ให้เลือกขนส่ง ค่าเริ่มต้นคือ "ให้ระบบหาขนส่ง" (`other`) ช่องพิมพ์ถูกครอบด้วย `Semantics(label: typedNumberTitle)` ให้โปรแกรมอ่านหน้าจออ่านชื่อช่องได้ (E2E หาช่องนี้ด้วยชื่อเดียวกัน)

1. `parseTypedNumbers` (`data/typed_numbers.dart`) แยกด้วยจุลภาค เซมิโคลอน หรือขึ้นบรรทัด ส่วนที่มีช่องว่าง: ถ้ารวมกันแล้วเป็นรูปแบบที่รู้จัก (เช่น `EF 000000002 TH`) ถือเป็นเลขเดียว ถ้าไม่ใช่และทุกคำเป็นเลขที่ใช้ได้ ถือเป็นหลายเลข นอกนั้นรวมเป็นเลขเดียว เลขต้องผ่าน `CarrierProfile.accepts` ของขนส่งที่ผู้ใช้เลือก (`parseTypedNumbers(text, carrier:)`) หรือของขนส่งที่เดาได้เมื่อไม่ได้เลือก (8–30 ตัว มีตัวเลขอย่างน้อย 4 ตัว) ถ้ามีเลขไม่ผ่านแม้แต่เลขเดียว แสดง `typedNumberInvalid` (หรือ `typedNumberInvalidForCarrier` เมื่อเลือกขนส่งไว้) และไม่เพิ่มอะไร
2. ขนส่งคือขนส่งที่ผู้ใช้เลือก ถ้าไม่ได้เลือกมาจาก `inferCarrier` (S10 ลงท้าย `TH` เป็นไปรษณีย์ไทย) นอกนั้นเป็น `other` ให้บริการติดตามหาขนส่งเอง
3. `TrackingNumbersTyped` เพิ่มรายการเข้า `BillSource` ชนิด `SourceKind.manual` ซึ่งมีได้แหล่งเดียว (ชื่อแสดงมาจาก `sourceManualTitle` ผ่าน `SourceTexts`) เลขที่มีอยู่แล้วในแหล่งไหนก็ตามไม่ถูกเพิ่มซ้ำ แต่ถ้าผู้ใช้เลือกขนส่งมา รายการเดิมของเลขนั้นจะเปลี่ยนเป็นขนส่งที่เลือก (`ParcelEntry.withCarrier`) ลบรายการสุดท้ายของแหล่งนี้แล้วแหล่งหายไปด้วย
4. `TrackPage._lookUpTyped` รอให้เลขขึ้นในรายการ แล้วเช็กทันทีเฉพาะเลขของขนส่งฟรีที่ยังไม่มีผลหรือเคยล้มเหลว ขนส่งที่คิดเงินไม่เช็กเอง พิมพ์เลขเดียวจะเปิดรายละเอียดของเลขนั้น (มีปุ่ม "เช็กเลย" และลิงก์เว็บขนส่งตามปกติ) พิมพ์หลายเลขขึ้น snackbar `typedNumbersAdded`

### ให้ผู้ใช้เลือกขนส่ง

`ResultRow.needsCarrierChoice` เป็นจริงเมื่อแถวเช็กได้ และขนส่งเป็น `other` หรือเช็กแล้วได้ `notFound` (`carrierNotFound`) หรือเซิร์ฟเวอร์ตอบ `unsupportedCarrier` ใช้ได้กับทุกที่มา (พิมพ์เอง PDF Excel รูป)

- ในรายละเอียด (`ParcelDetailView`) ขึ้น `CarrierChoiceCard` ใต้ปุ่ม "เช็กเลย" มี `CarrierPicker` แสดงเฉพาะขนส่งที่รูปแบบเลขรับได้ (`CarrierBadges.acceptingNumber`) ไม่มีเลยแสดง `carrierChoiceNone` ข้อความบอกว่าขนส่งเดิมหาไม่เจอ (`carrierChoiceNotFound`) หรือยังไม่รู้ขนส่ง (`carrierChoiceUnknown`)
- ในรายการ (ตารางและการ์ดมือถือ) มีลิงก์ `ChooseCarrierLink` "เลือกขนส่ง" เปิด `CarrierChoiceDialog` ปิดไว้ระหว่างกำลังเช็ก
- เลือกแล้ว `TrackPage._chooseCarrier` ส่ง `ParcelCarrierChosen` (`ParcelEntry.withCarrier`: เก็บทุกช่อง ล้างเฉพาะธง `labelMismatch` ตั้ง `edited`) รอให้รายการเปลี่ยน แล้วเช็กทันทีเฉพาะขนส่งฟรี (`_checkFreeNow`) ขนส่งที่คิดเงินยังรอปุ่ม "เช็กเลย" ตามกติกาเดิม

### โลโก้ขนส่ง

เจ้าของเว็บขอใช้โลโก้จริง (2026-12-20) `CarrierLogo` แสดงไฟล์ `assets/carriers/<code>.png` (192×192 พื้นขาว ประกาศใน `pubspec.yaml`) จาก `CarrierBadges.logoAsset` ตัดมุมโค้งด้วย `ClipRRect` และเส้นขอบบาง ใช้ในตาราง การ์ดมือถือ รายละเอียด การ์ดเว็บขนส่ง ตัวเลือกขนส่ง และ dropdown ขนส่ง `other` ไม่มีโลโก้ แสดง ? สีเทา ถ้าโหลดไฟล์ไม่ได้ (`errorBuilder`) กลับไปใช้ป้ายตัวอักษรสีตามแบรนด์ใน `CarrierBadges` (`core/carriers/carrier_badge.dart`: ตัวอักษร สีพื้น สีตัวอักษร และลำดับ `order` ที่ใช้ในตัวเลือก) ไฟล์อยู่ในแอปเอง ไม่โหลดจากเว็บอื่น

ที่มาของไฟล์ (ดาวน์โหลดจากแหล่งทางการ แล้วทำเป็นสี่เหลี่ยมจัตุรัสพื้นขาวด้วย Pillow):

| ขนส่ง | แหล่ง | การปรับ |
| --- | --- | --- |
| ไปรษณีย์ไทย | ไอคอนแอป App Store id 6754161167 | ตัดขอบขาวรอบนก แล้ววางกลาง |
| Flash | ไอคอนแอป App Store id 1322972724 | ย่อทั้งภาพ |
| J&T | ไอคอนแอป App Store id 6759824107 | ตัดขอบ 3% (มุมขาวที่ติดมา) |
| KEX | ไอคอนแอป App Store id 909585896 | ย่อทั้งภาพ |
| SPX | ไอคอนแอป App Store id 6741678490 | ย่อทั้งภาพ |
| LEX | favicon ของ lex.th (96×96) | วางกลางพื้นขาว |
| Ninja Van | `android-chrome-512x512` ของ ninjavan.co | วางกลางพื้นขาว |
| BEST | ไอคอนแอป App Store id 1440590301 | ย่อทั้งภาพ |
| Nim | โลโก้บนหน้าเว็บ nimexpress.com | วางกลางพื้นขาว |

ชุดเดียวกันขนาด 96×96 อยู่ที่ `../api-trackbatch/internal/web/static/carriers/` สำหรับหน้าแรกและคู่มือ เปลี่ยนโลโก้ต้องเปลี่ยนทั้งสองที่ โลโก้เป็นเครื่องหมายการค้าของขนส่ง ใช้เพื่อบอกว่าเป็นขนส่งไหนเท่านั้น คู่มือมีข้อความ `guide.carriers.logo_note` บอกเรื่องนี้ ถ้าขนส่งรายใดขอให้เลิกใช้ ลบไฟล์ของรายนั้นทั้งสองที่ แอปจะกลับไปใช้ป้ายตัวอักษร (ฝั่งเว็บต้องเอา `<img>` ของรายนั้นออกจากเทมเพลตด้วย)

### รายละเอียดพัสดุ

`ParcelDetailView`: หัวมีโลโก้ เลขพัสดุ (เลือกคัดลอกได้) ชื่อขนส่ง และปุ่มปิด → ชิปข้อมูล (ผู้รับ ที่มา เลขซ้ำ ศูนย์นำหน้า) → รูปและปัญหา → การ์ดสถานะ (วงไอคอนสีตามสถานะ ข้อความจากขนส่ง เวลาเช็ก) → ปุ่ม "เช็กเลย" → การ์ดเลือกขนส่ง (ถ้าต้องเลือก) → ลำดับเหตุการณ์ (`detailEventCount` จุดล่าสุดเป็นวงสีพร้อมวงรอบ จุดอื่นเป็นวงกลวง เชื่อมด้วยเส้น 2px) → `CarrierLinks` (การ์ดโลโก้ ปุ่ม "เปิดเว็บขนส่ง" ที่ใส่เลขให้แล้ว คัดลอกเลข หรือเปิดหน้าค้นหาทางการ จอแคบกว่า 420px ปุ่มเรียงลง) → แก้ไข/ลบ dialog ทั้งแอปพื้นขาว (`dialogTheme` ใน `AppTheme`)

### รายการ

`ParcelEntry` เก็บ `sourceId` (ไฟล์/บิล), `page` หรือ `row`, เลขเดิม (`originalText`), เลขที่ทำให้เป็นมาตรฐาน, ขนส่ง, ป้ายขนส่งในบิล, ชื่อผู้รับ (`recipient`, ถ้ามี) และธง ชื่อผู้รับอยู่ในหน่วยความจำของหน้าเท่านั้น ไม่ถูกส่งไปเซิร์ฟเวอร์ ทุกรายการมีขนส่งเสมอ (ค่าเริ่มต้น `Carrier.other`) `issues` คำนวณปัญหาที่ต้องแก้ก่อนเช็ก (`blockingIssues`: เลขผิดรูปแบบของขนส่งนั้น, ตัวเลขเพี้ยน) ผู้ใช้แก้ด้วย `EditEntryDialog` → `ParcelEntryEdited` ลบด้วย `ParcelEntryRemoved` (แถว Excel ที่ลบถูกจดใน `removedRows` เพื่อใส่หมายเหตุตอนส่งออก)

## การเช็กสถานะ

1. `TrackPage` สร้างแถวผลด้วย `buildResultRows` แล้วหา `uniqueKeys(rows, trackable: ...)` คือคู่ `(carrier, number)` ที่ไม่ซ้ำ ไม่มีปัญหาที่ต้องแก้ และขนส่งนั้นพร้อมใช้ตาม `/api/meta` แบ่งเป็นสองทาง
   - "เช็กสถานะทั้งหมด" ส่งเฉพาะขนส่งฟรี (`ServiceInfo.canCheckFree` ตอนนี้คือไปรษณีย์ไทย)
   - ขนส่งที่คิดเงินต่อเลข (`canCheckMetered` คือขนส่งที่เซิร์ฟเวอร์ส่ง `metered: true` ตอนนี้คือทุกเจ้าที่ใช้ 17TRACK) ส่งเฉพาะเมื่อผู้ใช้กด "เช็กเลย": ปุ่มรวมในการ์ด (`CheckActionsBar` ส่วน `_MeteredSection`) ส่ง `uniqueKeys(..., onlyPending: true)` ไม่เกิน `quota.metered.available` ส่วนปุ่มรายแถว (ในรายละเอียด และไอคอนในตารางบนเดสก์ท็อป) ส่งเลขเดียว แถวที่ `pending` คือยังไม่เช็กหรือเช็กไม่สำเร็จ
   - ชื่อปุ่มและราคา (เจ้าของเว็บเลือกคำว่า "เช็กเลย" แทน "เช็กในเว็บ" ที่คนงงว่าหมายถึงเว็บขนส่ง): ปุ่มรวมเป็นปุ่มหลักสีฟ้า (`AppButtonVariant.primary`) ข้อความเลือกตามโหมด: `QuotaInfo.usingCredits` → `checkMeteredCreditsButton(count, credits)` "เช็กเลย N เลข · ไม่เกิน M เครดิต" โดย M = น้อยกว่าระหว่างจำนวนที่ส่งกับเครดิตที่เหลือ (บอกได้แค่ "ไม่เกิน" เพราะแอปไม่รู้ว่าเลขไหนเช็กซ้ำฟรี), สมาชิกที่เครดิตหมดแต่มีช่วงเช็กซ้ำฟรี → `checkMeteredFreeButton` "เช็กซ้ำเลขเดิมฟรี" (ไม่มีจำนวน เพราะแอปไม่รู้ว่าเลขไหนเคยจ่าย กดแล้วส่งทุกเลข เซิร์ฟเวอร์เช็กฟรีเฉพาะเลขที่จ่ายแล้ว เลขใหม่ได้ `credits_required` เดิมเขียน "เช็กเลย N เลข · ไม่หักเครดิต" ซึ่งเจ้าของเว็บอ่านแล้วเข้าใจว่าเลขที่ไม่เคยเช็กก็ฟรี), โควตาฟรีรายวัน → `checkMeteredButton` ปุ่มในรายละเอียดเป็น `checkInSiteCreditButton` "เช็กเลย · 1 เครดิต" เมื่อใช้เครดิตและยังมีเครดิต ไม่อย่างนั้น `checkInSiteButton` "เช็กเลย" ข้อความข้างปุ่มบอกเครดิตที่เหลือ (`checkInSiteCreditHint`, `checkInSiteRecheckHint`)
   - `ServiceInfo.optionFor(carrier, meteredAvailable:)` คืน `CheckOption` (`checkAll`, `inSite`, `inSiteUsedUp`, `carrierSiteOnly`) ใช้เลือกข้อความ "ยังไม่ได้เช็ก" และปุ่มในรายละเอียด เมื่อโควตาหมดหรือขนส่งยังไม่ตั้งค่า แอปบอกให้กด "เปิดเว็บขนส่ง" ซึ่งเปิดพร้อมเลขพัสดุ
   - จำนวนที่เหลือมาจาก `quota.metered.available` ของคำตอบเช็กล่าสุด (`TrackingCheckState.quota`) หรือของ `/api/meta` ถ้ายังไม่เคยเช็ก ทุกครั้งที่ `ServiceInfoCubit` ได้ meta ใหม่ `TrackPage` ส่ง `TrackingQuotaRefreshed` ให้ `TrackingCheckBloc` แทนค่าเดิม (เช่น หลังเติมเครดิตในแท็บอื่นแล้วกลับมา)
   - สมาชิก: เมื่อเซิร์ฟเวอร์เปิดระบบสมาชิก meta และผลเช็กมี `account: {signedIn, credits}` (`AccountInfo` ใน `QuotaInfo.account`) และ `quota.metered.source` (`MeteredSource.free`/`credits`) ถ้า `QuotaInfo.usingCredits` จำนวนที่เหลือคือเครดิต `_MeteredSection` แสดง "ใช้เครดิตสมาชิกอยู่ เหลือ N เครดิต" และรายละเอียดแสดง "ใช้ 1 เครดิต" ถ้าเซิร์ฟเวอร์ไม่ให้โควตาฟรีเลย (`freeMeteredOff`: `monthlyLimit == 0` และไม่ได้ใช้เครดิต) แสดงว่าเช็กในเว็บต้องใช้เครดิต และเมื่อ `noFreeMetered` (`monthlyLimit == 0` ไม่ว่าจะใช้เครดิตอยู่หรือไม่) คำอธิบายส่วนขนส่งเอกชนเป็น `meteredSectionBodyCredits` แทนข้อความ "วันละจำนวนจำกัด" ปุ่ม "เข้าสู่ระบบเพื่อใช้เครดิต" หรือ "เติมเครดิต" เปิด `/account` หรือ `/account#topup` ในแท็บใหม่ (`LinkOpener.openInNewTab`) รายการบิลในแท็บนี้จึงไม่หาย คุกกี้ `tb_session` ส่งไปกับ `/api/meta` และ `/api/tracking/check` เองเพราะเป็น origin เดียวกัน แอปไม่อ่านหรือเก็บคุกกี้นี้
   - ทุกขนส่งใช้เครดิต: เมื่อเซิร์ฟเวอร์ตั้ง `CHARGE_ALL_CARRIERS=true` ทุกขนส่งรวมไปรษณีย์ไทยมาเป็น `metered: true` และบล็อก `site` มี `paidOnly: true` (`SiteInfo.paidOnly` ส่งให้ทุกคน และ `MemberSummary.paidOnly` สำหรับเมนูบัญชี) แอปไม่ต้องเปลี่ยนการทำงาน: `checkKeys` ว่าง ปุ่ม "เช็กสถานะทั้งหมด" จึงหายเมื่อมีรายการที่ต้องใช้เครดิต และทุกเลขรวมอยู่ใน `_MeteredSection` ที่ใช้ข้อความ `meteredSectionTitlePaid` ("ยังไม่ได้เช็ก N เลข") `meteredSectionBodyPaid` และ `meteredCreditsOnlyPaid` `CheckActionsBar` ซ่อน `quotaInfo` (โควตาฟรีรายคนไม่ถูกใช้) รายละเอียดพัสดุ ส่วนท้าย (`footerFreePaid`) และเมนูบัญชี (`accountMenuCheckablePaid`, `accountWarnEmptyPaid`) ใช้ข้อความ `*Paid`
   - เช็กซ้ำฟรี: `site.freeRecheckDays` (`SiteInfo.freeRecheckDays` นับเฉพาะเมื่อ `paidOnly`) บอกว่าสมาชิกเช็กเลขที่จ่ายแล้วซ้ำได้ฟรีกี่วัน แอปไม่รู้ว่าเลขไหนจ่ายแล้ว (เซิร์ฟเวอร์จำเป็น HMAC) แต่ `account.freeRechecks` (`AccountInfo.freeRechecks`) บอกจำนวนเลขที่สมาชิกเช็กซ้ำฟรีได้ตอนนี้ จึงให้สมาชิกที่เข้าสู่ระบบและมี `freeRechecks > 0` (`_recheckDaysFor`) กด "เช็กเลย" ได้ทุกเลขแม้เครดิตหมด ถ้า `freeRechecks` เป็น 0 (ยังไม่เคยเช็ก หรือพ้นช่วงแล้ว) แอปทำเหมือนไม่มีเช็กซ้ำฟรี: ส่งได้ไม่เกินเครดิต และเมื่อเครดิตเป็น 0 ไม่มีปุ่มเช็ก มีแค่ `meteredCreditsOnlyPaid` กับปุ่มเติมเครดิต (เจ้าของเว็บถามว่าทำไมขึ้น "ไม่หักเครดิต" ทั้งที่ยังไม่เคยเช็ก): ปุ่มรวมส่งทุกเลขที่ยังไม่เช็กด้วย `TrackingCheckRequested(stopOnQuota: false)` ให้ BLoC ส่งชุดถัดไปต่อแม้เจอ `credits_required` หรือ `quota_exceeded` แล้วค่อยแสดงแถบเตือนตอนจบ (`_refusalOf`: มี `credits_required` → `BlockingIssue.creditsRequired`/`blockingCreditsRequired` "เครดิตไม่พอ ..." ไม่งั้น `quota_exceeded` → `blockingQuotaExceeded`) เลขที่ถูกปฏิเสธแสดง `errorCreditsRequired` "เครดิตไม่พอ เติมเครดิตแล้วเช็กอีกครั้ง" แทน "เกินโควตาวันนี้" `_checkOptionOf` เปลี่ยน `inSiteUsedUp` เป็น `inSite` ข้อความที่ใช้: `meteredSectionBodyPaid(days)`, `meteredRecheckOnly(days)` (เครดิตหมด) และ `checkInSiteRecheckHint(count, days)` ในรายละเอียดพัสดุ
2. `TrackingCheckBloc` แบ่งชุดละ `min(maxItemsPerRequest ของเซิร์ฟเวอร์, 10)` ส่งทีละชุด และ emit ความคืบหน้าหลังทุกชุด
3. ผลแต่ละคีย์เป็น `TrackingRecord` (`checking`, `waiting`, `done`, `failed`) ผลที่สำเร็จก่อนหน้ายังอยู่ถ้ารอบใหม่ล้มเหลว
   - `provider_pending` ทำให้คีย์เป็น `waiting` (แถวหมุน "กำลังรอข้อมูล" ไม่ใช่ "เช็กไม่สำเร็จ") เช็กจบแล้วแอปใช้งานได้ตามปกติ `TrackingCheckBloc` ตั้ง `Timer` ทุก `waitInterval` (30 วินาที) ส่งเฉพาะคีย์ที่ยังรอ (`_askAgain`) คีย์ที่ได้ผลเปลี่ยนเป็นผลจริงทันที ครบ `waitRounds` (20 รอบ ราว 10 นาที) แล้วยังไม่มาเป็น `failed` + `provider_pending` แสดง "ยังไม่มีข้อมูล" สีส้ม มีปุ่มเช็กซ้ำและ "เลือกขนส่ง" (`ResultRow.noDataYet`)
   - ระหว่างที่มีการเช็กอื่นกำลังทำงานจะข้ามรอบนั้นไปโดยไม่นับ เน็ตหลุดยังรอต่อ `credits_required`/`quota_exceeded` ระหว่างรอทำให้หยุดรอและขึ้นแบนเนอร์
   - `TrackPage` ส่ง `TrackingKeysKept` ทุกครั้งที่รายการบิลเปลี่ยน เลขที่ถูกลบหรือแก้จึงไม่ถูกถามต่อ (ไม่เสียเครดิตให้เลขที่ไม่อยู่แล้ว) `TrackingResultsCleared` และการปิดหน้าหยุดการรอทั้งหมด
4. เมื่อเซิร์ฟเวอร์ตอบ 429 พร้อม `Retry-After` ไม่เกิน 60 วินาที BLoC รอแล้วส่งชุดเดิมซ้ำ (สูงสุด 3 ครั้ง) ถ้าเกินโควตา เครือข่ายล่ม หรือเซิร์ฟเวอร์ขัดข้อง จะหยุดส่งชุดที่เหลือ ตั้ง `blocking` ให้แสดงแถบอธิบาย และทำเครื่องหมายรายการที่เหลือว่าล้มเหลว
5. "เช็กซ้ำเฉพาะที่ไม่สำเร็จ" ส่ง `uniqueKeys(rows, trackable: ..., onlyFailed: true)` เฉพาะขนส่งฟรี รายการขนส่งที่คิดเงินที่ไม่สำเร็จยังนับเป็น `pending` และอยู่ในปุ่ม "เช็กเลย" 
6. ถ้า `/api/meta` บอกว่ายังไม่ตั้งค่าบริการ ปุ่มเช็กถูกปิดและแสดงแถบ "ยังไม่ได้ตั้งค่าบริการติดตาม" ไม่มีสถานะปลอม

## การรวมผลกับรายการ (dedup fan-out)

`features/results/domain/result_selectors.dart`

- `buildResultRows(importState, trackingState)` สร้าง `ResultRow` หนึ่งแถวต่อ `ParcelEntry` แล้วผูกผลจาก `trackingState.records[entry.trackingKey]` เลขเดียวกันในหลายบิลจึงได้ผลเดียวกันทุกแถว `duplicateCount` บอกว่าเลขนี้ซ้ำกี่แถว
- `ResultRow.carrier` คือขนส่งที่แสดง: ถ้ารายการเป็น `other` และผลเช็กมี `detectedCarrier` จะใช้ขนส่งที่ 17TRACK หาเจอ ชื่อขนส่งในตาราง รายละเอียด ลิงก์ ตัวกรอง และไฟล์ส่งออกใช้ค่านี้ ส่วนคีย์เช็ก (`trackingKey`) ยังเป็น `other` เหมือนเดิม
- `ResultRow.group` จัดเป็น ส่งถึงแล้ว / ระหว่างทาง / ต้องตรวจ (`StatusSummary.of` นับให้แต่ละบิลและภาพรวม)
- `filterRows` ใช้ `ResultsFilter` (คำค้น บิล ขนส่ง สถานะ) ตัวเลือกขนส่งในตัวกรองมีเฉพาะขนส่งที่อยู่ในผลตอนนั้น คำค้นตรงกับชื่อผู้รับแบบไม่สนตัวพิมพ์และช่องว่าง ถ้าคำค้นมีแต่ตัวอักษรอังกฤษ ตัวเลข ช่องว่าง และขีด จะเทียบกับเลขพัสดุ (`normalizeTrackingNumber`) ด้วย คำค้นภาษาไทย เช่น `ลูกค้า 2` จึงไม่ไปตรงกับเลข 2 ในเลขพัสดุ
- แบ่งหน้า: รายการแสดงหน้าละ 25 แถวต่อบิล (มุมมองรวมนับเป็นกลุ่มเดียว คีย์ `ResultsFilter.combinedGroup`) `ResultPage.of(rows, page)` ตัดแถวและดึงกลับหน้าสุดท้ายถ้ารายการสั้นลง หน้าของแต่ละบิลอยู่ใน `ResultsFilter.pages` ค้นหา กรอง หรือสลับมุมมองแล้วเริ่มหน้าแรกใหม่ (`copyWith`) ลบบิลแล้วลืมหน้าของบิลนั้น `PageBar` อยู่หัวและท้ายตารางเมื่อเกิน 25 แถว กดที่ท้ายตารางแล้ว `TrackPage._showPage` เลื่อนกลับไปหัวบิล พิมพ์เลขเพิ่มเองแล้ว `pageOfEntry` หาหน้าที่มีเลขนั้นให้ การค้นหา ตัวเลขสรุป เช็กทั้งหมด และไฟล์ Excel ใช้ทุกแถว ไม่ใช่เฉพาะหน้าที่แสดง
- ปุ่มขึ้นบนสุด: `_farDown` ใน `TrackPage` เป็นจริงเมื่อเลื่อนลงเกินหนึ่งจอ (อย่างน้อย 600 px) แล้ว `BackToTopButton` ขึ้นข้างปุ่มแชทผ่าน `ChatDock.leading` (ขึ้นแม้ปิดแชท ซ่อนตอนเปิดหน้าต่างแชท) เลื่อนนุ่มนวล 350 ms หรือกระโดดทันทีถ้าผู้ใช้ปิดภาพเคลื่อนไหว
- ลำดับ: `_orderOf` ใน `TrackPage` นับจากแถวทั้งหมดก่อนกรอง (มุมมองแยกบิลนับใหม่ทุกบิล มุมมองรวมนับต่อกัน) ค้นหาหรือกรองแล้วแถวยังมีลำดับเดิม แถวที่ข้าม (เช่นกล่อง) ไม่ถูกนับ ลำดับจึงอาจไม่ตรงกับเลขลำดับที่พิมพ์ในบิล
- UI: `ResultsTableHeader` + `ResultTableRow` บนจอกว้าง ≥ 900px (คอลัมน์ ลำดับ, เลขพัสดุ, ชื่อผู้รับ, ขนส่ง, สถานะ, เหตุการณ์ล่าสุด, เวลาที่เช็ก และบิลในมุมมองรวม; สองคอลัมน์เวลากว้างคงที่ 144 px และไม่ตัดบรรทัด ถ้าแถวแคบกว่า 950 px (1,050 px เมื่อมีคอลัมน์บิล) เหลือ 96 px และใช้ `AppFormats.shortDateTime` ซึ่งตัดปีของปีนี้ออก ส่วนวันที่ของปีอื่นแสดงปีแทนเวลา), `ResultListTile` บนมือถือ (`1.` หน้าเลข ชื่อผู้รับใต้เลข), `ParcelDetailView` แสดงชื่อผู้รับและเหตุการณ์ (dialog บนเดสก์ท็อป, bottom sheet บนมือถือ)

## ลิงก์เว็บขนส่ง

`core/carriers/carrier_catalog.dart` สร้างลิงก์ตรงเฉพาะเมื่อเลขตรงรูปแบบ โดเมนตรงกับโดเมนทางการ และใช้ https (ทุกขนส่งยกเว้น `other` รูปแบบและวิธียืนยันอยู่ใน `../api-trackbatch/docs/PROVIDERS.md`) ไม่อย่างนั้น `CarrierLinks` ให้ปุ่มคัดลอกเลขและเปิดหน้าค้นหาทางการ ขนส่ง `other` ที่ยังหาไม่เจอไม่มีลิงก์ มีแค่ปุ่มคัดลอกเลข ลิงก์เปิดแท็บใหม่ด้วย `noopener,noreferrer` ข้อมูลชุดนี้ต้องตรงกับ `api-trackbatch/internal/carrier/carrier.go`

## การส่งออก

`ExportWorkbookBuilder` (`features/export/data/`) สร้าง `XlsxOutSheet` แล้ว `XlsxWriter` เขียนไฟล์ ชื่อไฟล์ `trackbatch-yyyyMMdd-HHmm.xlsx`

- บิล PDF และรูป: หนึ่งชีตต่อบิล คอลัมน์ ลำดับ, เลขพัสดุ, ชื่อผู้รับ, ขนส่ง, ป้ายขนส่งในบิล, บิล, หน้า, สถานะ, รายละเอียด, เวลาเหตุการณ์ล่าสุด, เวลาที่เช็ก, หมายเหตุ
- เลขที่พิมพ์เอง: ชีตชื่อตาม `sourceManualTitle` คอลัมน์เดียวกับบิล PDF (ชื่อผู้รับว่าง)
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
| `LinkOpener` | `openInNewTab`: `window.open(url, '_blank', 'noopener,noreferrer')` สำหรับเว็บขนส่ง / `navigate`: `window.location.assign(url)` สำหรับหน้าแรก วิธีใช้ และความเป็นส่วนตัว / `post`: สร้างฟอร์ม POST เปล่าแล้ว submit (ใช้กับ "ออกจากระบบ" เท่านั้น เป็นการเปลี่ยนหน้า ไม่ใช่ fetch) |
| `LanguagePreference` | อ่านคุกกี้ `tb_lang` ก่อน แล้ว localStorage `trackbatch.lang` เฉพาะเมื่อคุกกี้ `tb_consent=accepted` ตอนบันทึก: ยินยอมแล้วเก็บ localStorage + คุกกี้ 1 ปี ไม่อย่างนั้นลบ localStorage และใช้ session cookie ตั้ง `<html lang>` ทุกครั้ง |
| `SitePreferences` | อ่านคุกกี้ `tb_consent` (ไม่มีคือยังไม่เลือก จึงแสดงแถบคุกกี้) บันทึกคำตอบเป็นคุกกี้ 180 วันแบบเดียวกับ `POST /consent` ของ Go `closeAd(key)` เพิ่มชื่อช่องที่ปิด (`close` ของช่อง ตัวอักษร a–z เท่านั้น) ในคุกกี้ session `tb_ads_closed` |

ลิงก์หน้าแรก วิธีใช้ ความเป็นส่วนตัว และบัญชีในส่วนหัว และลิงก์ท้ายหน้าเปิดในแถบเดิม ถ้ามีไฟล์ที่นำเข้าแล้วหรือกำลังอ่านไฟล์ จะถามยืนยันก่อน (`leavePageConfirm*`) เพราะข้อมูลบิลอยู่แค่ในหน่วยความจำของแถบนั้น ลิงก์เว็บขนส่งยังเปิดแถบใหม่เพื่อไม่ให้ผลที่เช็กแล้วหาย

## ตัวนับผู้เข้าชม

`features/presence/data/presence_reporter.dart` ส่ง `POST /api/presence` แบบไม่มี body ทันทีที่แอปเริ่ม (`main.dart` เรียก `AppDependencies.presence?.start()`) แล้วทุก 1 นาที และส่งทันทีหลังผู้ใช้เลือกในแถบคุกกี้ (`TrackPage.onConsentSaved`) เพื่อให้เซิร์ฟเวอร์ตั้งหรือลบคุกกี้ `tb_seen` ตามคำตอบ ข้ามเมื่อ `WidgetsBinding.lifecycleState` เป็น `hidden`/`paused`/`detached` (แท็บไม่แสดง) ไม่สนใจความผิดพลาดของเครือข่าย คำตอบ `{online, visitors}` เก็บใน `PresenceReporter.stats` (`ValueListenable`) แล้วแสดงท้ายหน้าเหมือนหน้าเว็บของ Go ถ้าคำตอบผิดรูปก็คงตัวเลขเดิม วิธีนับและสิ่งที่เซิร์ฟเวอร์เก็บอยู่ใน `../api-trackbatch/docs/ARCHITECTURE.md` เทสต์ใน widget/E2E ไม่ส่ง `presence` จึงไม่มีสัญญาณ ยกเว้น E2E "visitor counter"

ข้อจำกัดจาก CSP ของ Go: ห้ามโหลดสคริปต์จากโดเมนอื่น ห้าม `eval` (pdf.js ตั้ง `isEvalSupported: false`) worker ของ pdf.js และ tesseract.js มาจากเซิร์ฟเวอร์เราเอง WebAssembly ของ tesseract ใช้ `'wasm-unsafe-eval'` ตัวเดียวกับ CanvasKit

## ส่วนหัว ท้ายหน้า แชท แถบคุกกี้ และพื้นที่โฆษณา

หน้า `/track/` ใช้ส่วนหัว ท้ายหน้า แชท แถบคุกกี้ และกล่องผู้สนับสนุนหน้าตาเดียวกับหน้าเว็บของ Go (`../api-trackbatch/internal/web/templates/layout.html` และ `static/site.css`) โค้ดอยู่ใน `features/site`:

| ไฟล์ | หน้าที่ |
| --- | --- |
| `domain/site_info.dart` | อ่านบล็อก `site` ของ `/api/meta`: `adsEnabled`, `membersEnabled`, `signedIn`, `support` (เบอร์ ลิงก์ `tel:` เวลา วัน), `chat` (มีคือเปิดแชท `active` คือมีบทสนทนาแล้ว), `zones` (`Map<AdZone, ZoneInfo>`: รับเฉพาะชื่อช่องที่รู้จัก `close` ที่เป็น a–z และป้ายที่มีรูป `/media/sponsor/` ของเรา ช่องที่ไม่มีป้ายถูกทิ้ง ยกเว้น `right` ที่ว่างได้เพื่อแสดงพื้นที่ว่าง) ลิงก์รับเฉพาะ http/https ที่มีโดเมน |
| `widgets/site_layout.dart` | ค่ากลางที่ตรงกับ CSS: กว้าง 1120, มือถือ ≤ 640, แถบซ้ายขวาเมื่อจอ ≥ 1544 กว้าง 180, แถวโฆษณาบน/กลาง/ล่างกว้างไม่เกิน 970, ซ้ายขวาที่ย้ายมาท้ายเนื้อหากว้างไม่เกิน 728, มุมขวาล่างกว้าง 318 (มือถือเต็มความกว้าง), แถบขวาเมื่อมีมุมขวาล่างด้วยต้องการจอสูง ≥ 800 และรูปสูงไม่เกินความสูงจอ − 580 (`.has-corner` ใน CSS) |
| `widgets/site_header.dart` | โลโก้ ลิงก์ หน้าแรก/ขนส่งใกล้ฉัน/คู่มือ/บทความ/ความเป็นส่วนตัว ปุ่มภาษา ปุ่ม "เข้าสู่ระบบ"/"บัญชีของฉัน" (`OutlinedButton.icon` รูปคน มีเมื่อเปิดระบบสมาชิก) และปุ่ม "เริ่มเช็กพัสดุ" (`SiteLayout.headerHasCta`: จอ ≥ 970 px ภาษาอังกฤษ ≥ 1020 เมื่อเข้าสู่ระบบ ≥ 1110 ส่วนอังกฤษไม่แสดงเลย) จอ ≤ 1159 px (`tightHeaderWidth`) หรือเมื่อเข้าสู่ระบบ ช่องไฟแคบลง จอ ≤ 739 px, ≤ 859 px เมื่อมีปุ่มบัญชี หรือ ≤ 1019 px เมื่อเข้าสู่ระบบ (`twoRowHeaderWidth`) หัวเว็บเป็นสองแถว ถ้ามีปุ่มบัญชี แถวบนคือโลโก้กับปุ่มบัญชี แถวล่างคือลิงก์ (เลื่อนแนวนอนได้) กับปุ่มภาษา ถ้าไม่มี แถวบนคือโลโก้กับปุ่มภาษา แถวล่างคือลิงก์ ตรงกับ `.header-account` และ media query ใน `site.css` เมื่อ `/api/meta` มี `site.member` (เข้าสู่ระบบแล้ว) ปุ่มบัญชีเป็น `AccountMenu` แทน บนจอสองแถวปุ่มกว้างได้ไม่เกินพื้นที่ที่เหลือจากโลโก้ (`brandMinWidth`: 120 หรือ 144 ภาษาอังกฤษ จอต่ำกว่า 360 px เป็น 96) ชื่อปุ่มตัดด้วย … ถ้าไม่พอ ความกว้างชื่อ (`memberNameInFull`, `memberNameWidth`) ตรงกับ `site.css`: ≤ 640 px ชื่อต้น, 641–1019 ชื่อเต็มไม่เกิน 168 px, 1020–1159 ชื่อต้นไม่เกิน 84 px, ≥ 1160 ชื่อเต็มไม่เกิน 140 px |
| `widgets/account_menu.dart` | `AccountMenu` (`PopupMenuButton`): ปุ่มพื้นขาว รูปและชื่อจาก Google (`MemberSummary.name`, `picture` รับเฉพาะ `/account/picture?…`) ถ้าไม่มีหรือโหลดไม่ได้ใช้รูปคนในวงกลมสีแบรนด์และ "บัญชีของฉัน" (โปรแกรมอ่านหน้าจออ่าน "บัญชีของฉัน: ชื่อ") กับป้ายเครดิตพื้นฟ้าอ่อนรูปเหรียญ (จุดส้มบนรูปคนเมื่อมีคำเตือน จอ ≤ 640 px ไม่มีลูกศรและย่อระยะ ให้ตรงกับ `.header-member` ใน `site.css`) เมนูมีชื่อเต็ม เครดิตคงเหลือ "เช็กขนส่งเอกชนได้อีก N เลข" (หรือ "เช็กพัสดุได้อีก N เลข" เมื่อ `paidOnly`) คำเตือนข้อแรกจาก `MemberSummary.warnings` (`empty` ใช้ `accountWarnEmptyPaid` เมื่อ `paidOnly` หรือ `accountWarnEmptyCredits` เมื่อ `site.member.creditsOnly`, `low` เมื่อ ≤ `lowCredits`, `expiring` เมื่อ `expiringSoon`) จำนวนแจ้งโอนที่รอตรวจ และ `AccountMenuAction` (บัญชีของฉัน, เติมเครดิต `/account#topup`, แจ้งโอนเงิน `/account#transfer` เมื่อ `transferOpen`, ออกจากระบบ) `TrackPage._onAccountAction` ถามก่อนออกเมื่อมีบิลค้าง (`_mayLeave` ชุดเดียวกับลิงก์ส่วนหัว) แล้ว `navigate` หรือ `LinkOpener.post` (ฟอร์ม POST ไป `/account/logout` ซึ่ง CSP `form-action 'self'` อนุญาต) เครดิตบนปุ่มใช้ค่าล่าสุดจาก `TrackingCheckBloc.state.quota.account` (`MemberSummary.withCredits`) จึงลดลงทันทีหลังเช็กในเว็บ ตรงกับ `details.account-menu` ใน `layout.html` |
| `widgets/site_footer.dart` | ชื่อเว็บ ข้อความใช้ฟรี (`footerFreePaid` เมื่อ `paidOnly`) เบอร์และเวลาทำการ ตัวนับผู้เข้าชม ลิงก์ และเลขเวอร์ชันตัวเล็ก (`footerVersion` จาก `lib/core/app_version.dart` ค่า `APP_VERSION` ที่ใส่ด้วย `--dart-define` ตอน build ไม่ใส่จะเป็น `dev`) |
| `widgets/consent_bar.dart` | แถบคุกกี้ปุ่มยอมรับและปฏิเสธน้ำหนักเท่ากัน แสดงจนกว่าจะเลือก ทั้งในแอปและหน้าเว็บ ใช้คุกกี้ `tb_consent` เดียวกัน หลังเลือกแล้วบันทึกภาษาใหม่เพื่อให้คุกกี้ภาษาเป็นแบบ 1 ปีหรือ session ตามคำตอบ |
| `widgets/chat_dock.dart` | ปุ่มแชทมุมขวาล่างและหน้าต่างแชท ส่งเฉพาะข้อความที่พิมพ์ (`POST /chat/messages` `{"body"}`) ไม่ส่งข้อมูลบิล |
| `widgets/ad_zone_box.dart` | `AdZoneBox` กล่อง "โฆษณา" พร้อมปุ่มปิดของหนึ่งช่อง ป้ายหลายอันซ้อนใน `IndexedStack` (สูงเท่าป้ายที่สูงสุด ไม่กระโดด) หมุนทุก `rotateEvery` 7 วินาทีด้วย `Timer.periodic` หยุดเมื่อเมาส์ชี้ (`MouseRegion`) หรือโฟกัสอยู่ข้างใน และไม่หมุนเมื่อ `MediaQuery.disableAnimationsOf` จุด (`_Dot`) เป็นปุ่มที่มี tooltip และ semantics `adShowSlide` กดแล้วนับเวลาใหม่ ป้ายเปิดลิงก์ในแท็บใหม่ ช่องที่ไม่มีป้าย (เฉพาะขอบขวา) แสดงพื้นที่ว่าง เบอร์โทร และปุ่มแชท |

หน้าแอปไม่โหลดสคริปต์โฆษณาของ Google และไม่มี analytics คำขอที่หน้าแอปส่งได้มีแค่ `/api/meta`, `/api/tracking/check`, `/api/presence`, `/chat/messages` รูปสมาชิก `/account/picture` และรูป `/media/sponsor/{id}` (E2E ตรวจด้วย `assertAppRequests`)

ช่องโฆษณาใน `TrackPage`: `top` อยู่บนสุดของรายการที่เลื่อนได้ `middle` ใต้ `TypedNumberBar`/`ImportNoticesPanel` `left`/`right` เป็น `Positioned` ลอยด้านข้างเมื่อจอ ≥ 1544 (`SiteLayout.hasRail`) ไม่อย่างนั้นอยู่ก่อน `bottom` ใน `SliverFillRemaining` เหนือ footer `corner` ส่งให้ `ChatDock` วางเหนือปุ่มแชทและเอาออกตอนเปิดแชท ปิดช่องแล้ว `_closedAds` เก็บ `close` ไว้และ `SitePreferences.closeAd` เขียนคุกกี้ แอปไม่มีโฆษณา Google เลย (AdSense ห้ามโฆษณาในกรอบ และสคริปต์โฆษณาต้องไม่อยู่ใกล้ข้อมูลบิล) CSP ของแอปจึงเป็น `frame-src 'none'`

`AdZoneBox` ใช้ `Semantics(container: true, explicitChildNodes: true)` และ `SiteCloseButton` เป็น semantics node ของตัวเอง ให้ screen reader เจอปุ่มปิด ลิงก์ผู้สนับสนุน และจุดเลือกป้ายแยกกัน (ไม่อย่างนั้น Flutter รวมทั้งกล่องเป็นปุ่มเดียว) ป้ายที่ซ่อนอยู่ใน `IndexedStack` ไม่อยู่ใน semantics

## ภาษา

ดู [I18N.md](I18N.md)

## Widget กลาง

ดู [SHARED_WIDGETS.md](SHARED_WIDGETS.md)

## เทสต์

| โฟลเดอร์ | ครอบคลุม |
| --- | --- |
| `test/core/` | รูปแบบเลขและป้ายขนส่ง, ลิงก์ทางการ, อ่าน/เขียน xlsx, ภาษาและรูปแบบวันที่ |
| `test/features/bill_import/` | แยก PDF (fixture สังเคราะห์) พร้อมชื่อผู้รับ (`recipient_name_test`), Excel (ศูนย์นำหน้า ไม่มีคอลัมน์ขนส่ง คอลัมน์ชื่อ), เลขที่พิมพ์เอง (`typed_numbers_test`), BLoC นำเข้าหลายไฟล์ แก้ ลบ เพิ่มเลขที่พิมพ์, รูปถ่ายและหน้าสแกน (`ocr_reading_test`, `photo_import_test`) และบิลจริงผ่านตัวแปร env |
| `test/features/tracking/` | แบ่งชุด ความคืบหน้า ล้มเหลวบางส่วน โควตา rate limit เช็กซ้ำ ล้างผล และ HTTP repository |
| `test/features/results/` | จัดกลุ่ม ตัดซ้ำแล้วกระจายผล ตัวกรอง ค้นหาด้วยชื่อผู้รับ แบ่งหน้าละ 25 (`result_page_test`) |
| `test/features/export/` | ชีตต่อบิล คอลัมน์ชื่อผู้รับ ชีตของเลขที่พิมพ์เอง คงคอลัมน์ Excel เดิม เปิดไฟล์ที่ส่งออกกลับมาอ่าน ส่งออกเมื่อไม่มี API |
| `test/features/site/` | อ่านบล็อก `site` และทิ้งลิงก์/รูปที่ไม่ปลอดภัย, `HttpChatRepository` (URL, body, แปลงรหัสผิดพลาด), `ChatCubit` (ไม่ดึงข้อความเมื่อยังไม่มีบทสนทนา จุดแจ้งข้อความใหม่ ส่งข้อความ ข้อผิดพลาด แท็บซ่อน) |
| `test/features/presence/` | สัญญาณทุก 1 นาที ข้ามเมื่อแท็บซ่อน เก็บตัวเลขผู้เข้าชม |
| `test/widgets/` | หน้า `/track/` ครบ 3 ภาษา × มือถือ/เดสก์ท็อป รายละเอียดและลิงก์ แก้รายการ ลากวาง ตัวกรอง ลำดับและชื่อผู้รับ พิมพ์เลขเอง เลือกขนส่งจากรายละเอียด รายการ และช่องพิมพ์ ไฟล์มีปัญหา เซิร์ฟเวอร์ล่ม บิล 100 ชื่อ (`long_bill_test`: แบ่งหน้า ค้นหา เช็กและ Excel ครบทุกหน้า ปุ่มขึ้นบนสุด) `page_bar_test` และ `site_chrome_test` (ส่วนหัว ปุ่มภาษา ท้ายหน้า แถบคุกกี้ แชท กล่องผู้สนับสนุนด้านขวาและใต้เนื้อหา) |
| `e2e/` | เบราว์เซอร์จริงกับ Go และ mock ผู้ให้บริการ (ดู README) |
