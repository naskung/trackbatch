import sys
from pathlib import Path

from openpyxl import Workbook

out = Path(sys.argv[1] if len(sys.argv) > 1 else "test/fixtures")
out.mkdir(parents=True, exist_ok=True)

book = Workbook()
orders = book.active
orders.title = "Orders"
orders.append(["รายการส่งของตัวอย่าง"])
orders.append(["ลำดับ", "ชื่อผู้รับ", "เลขพัสดุ", "ขนส่ง", "ยอด COD", "หมายเหตุ"])
orders.append([1, "ลูกค้าทดสอบ A", "TH10002SYN0002", "Flash Express", 100, ""])
orders.append([2, "ลูกค้าทดสอบ B", "EF000000003TH", "ไปรษณีย์ไทย", 250.5, "ส่งด่วน"])
orders.append([3, "ลูกค้าทดสอบ C", "th10007syn0007", "flash", 0, "ตัวพิมพ์เล็ก"])
orders.append([4, "ลูกค้าทดสอบ D", "KEXSYN000000002", "Kerry Express", 80, ""])
orders.append([None, None, None, None, None, None])
orders.append([5, "ลูกค้าทดสอบ E", "EF000000004TH", "", 60, "ไม่ระบุขนส่ง"])
orders.append([None, "รวม", "รวม", None, 490.5, None])
summary = book.create_sheet("Summary")
summary.append(["วันที่", "จำนวน"])
summary.append(["2026-01-01", 5])
book.save(out / "orders_with_carrier.xlsx")

book = Workbook()
sheet = book.active
sheet.title = "Sheet1"
sheet.append(["Order No", "Tracking", "Amount"])
for index, number in enumerate(["TH10010SYN0010", "TH10011SYN0011", "EF000000005TH"], start=1):
    sheet.append([index, number, 100 * index])
    sheet.cell(row=index + 1, column=1).number_format = "000000"
book.save(out / "orders_no_carrier.xlsx")

book = Workbook()
sheet = book.active
sheet.title = "Numbers"
sheet.append(["เลขพัสดุ", "ขนส่ง"])
sheet.append([12345678901, "J&T Express"])
sheet.cell(row=2, column=1).number_format = "000000000000"
sheet.append([123456789012345678, "J&T Express"])
sheet.append(["012345678902", "J&T Express"])
sheet.append([12345678903, "J&T Express"])
book.save(out / "numeric_numbers.xlsx")

(out / "corrupted.xlsx").write_bytes(b"PK\x03\x04 this is not a real workbook")
(out / "notes.txt").write_text("not a bill\n", encoding="utf-8")
print("wrote xlsx fixtures to", out)
