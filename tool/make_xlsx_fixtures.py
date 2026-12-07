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

book = Workbook()
sheet = book.active
sheet.title = "Orders"
sheet.append(["ลำดับ", "เลขออเดอร์", "ชื่อผู้รับ", "เลขพัสดุ", "ขนส่ง", "ยอด COD"])
guide_rows = [
    ("A-1001", "TH01234ABCDE5F", "Flash"),
    ("A-1002", "EF123456789TH", "EMS"),
    ("A-1003", "5000000000123", "Kerry Express"),
    ("A-1004", "800000000456", "J&T"),
    ("A-1005", "TH0000000789A", "Shopee Express"),
    ("A-1006", "7100000000654", "Lazada Express"),
    ("A-1007", "7200000000321", "Ninja Van"),
    ("A-1008", "7300000000987", "BEST Express"),
    ("A-1009", "7400000000111", "Nim Express"),
    ("A-1010", "5200000000222", "SCG Express"),
    ("A-1011", "5300000000333", ""),
]
for index, (order, number, carrier) in enumerate(guide_rows, start=1):
    sheet.append([index, order, f"ลูกค้าทดสอบ {index}", number, carrier, 100])
sheet.column_dimensions["D"].width = 18
sheet.column_dimensions["E"].width = 16
book.save(out / "guide_sample_orders.xlsx")

(out / "corrupted.xlsx").write_bytes(b"PK\x03\x04 this is not a real workbook")
(out / "notes.txt").write_text("not a bill\n", encoding="utf-8")
print("wrote xlsx fixtures to", out)
