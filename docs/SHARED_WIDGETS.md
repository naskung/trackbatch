# Widget กลาง

widget ที่ใช้ซ้ำทั้งแอปอยู่ใน `lib/shared/widgets/` แยกเป็นสองระดับ

- `atoms/` ชิ้นเล็กที่สุด ไม่รู้จักฟีเจอร์ใด รับข้อความและ callback จากภายนอก
- `composites/` ประกอบจาก atoms เป็นรูปแบบ UI ที่ใช้ซ้ำ เช่น dialog ยืนยัน กล่องข้อผิดพลาด

ค่าสี ระยะ มุมโค้ง และ breakpoint อยู่ที่ `lib/core/theme/app_theme.dart` (`AppColors`, `AppSpacing`, `AppRadius`, `AppBreakpoints.desktop = 900`) ใช้ค่าจากที่นี่แทนตัวเลขตรง ๆ

## กติกา

- widget กลางไม่เรียก `context.l10n` และไม่อ่าน BLoC ผู้เรียกส่งข้อความที่แปลแล้วเข้ามา ทำให้ใช้ได้ทุกฟีเจอร์และทดสอบง่าย
- ถ้า UI แบบเดียวกันเกิดในฟีเจอร์ที่สอง ให้ย้ายมาไว้ที่นี่แทนการคัดลอก
- widget ที่ผูกกับฟีเจอร์เดียว (เช่นแถวผลลัพธ์) อยู่ใน `features/<ฟีเจอร์>/widgets/`
- ทุกปุ่มที่มีแค่ไอคอนต้องมี tooltip ที่แปลแล้ว เพื่อ screen reader และ E2E

## Atoms

| Widget | ใช้เมื่อ | พารามิเตอร์หลัก |
| --- | --- | --- |
| `AppButton` | ปุ่มทุกแบบในแอป | `label`, `onPressed` (null = ปิด), `icon`, `variant` (`primary`, `secondary`, `text`, `danger`), `busy` (แสดงวงหมุนและปิดปุ่ม), `expand` (เต็มความกว้าง) |
| `AppTextField` | ช่องกรอกข้อความ | `controller`, `label`, `hint`, `errorText`, `prefixIcon`, `onChanged`, `onSubmitted`, `onClear` + `clearLabel` (ปุ่มกากบาทล้างข้อความ), `monospace` (เลขพัสดุ), `textCapitalization` |
| `StatusBadge` | ป้ายสถานะสั้น ๆ มีไอคอนตามความหมาย (`progress` เป็นวงหมุน) ที่อื่นที่แสดงสถานะใช้ `StatusBadge.iconFor(tone)` และ `StatusBadge.colorsFor(tone)` ให้ไอคอนและสีตรงกัน | `label`, `tone` (`success`, `info`, `warning`, `danger`, `neutral`, `progress`) |
| `LoadingIndicator` | กำลังโหลดหรือความคืบหน้า | `label`, `value` (0–1 หรือ null = ไม่รู้ความคืบหน้า), `size` |
| `CarrierLogo` | โลโก้จริงของขนส่งจาก `assets/carriers/<code>.png` (`CarrierBadges.logoAsset`) มุมโค้ง โหลดไม่ได้ใช้ป้ายตัวอักษรสีจาก `CarrierBadges` แทน `other` เป็นเครื่องหมาย ? สีเทา ซ่อนจากโปรแกรมอ่านหน้าจอเพราะชื่อขนส่งอยู่ข้าง ๆ เสมอ | `carrier`, `size` (ค่าเริ่มต้น 28) |
| `FileTypeCard` | แผ่นชนิดไฟล์มีสี (PDF แดง XLSX เขียว รูปเหลือง เลขที่พิมพ์เองฟ้า) ซ่อนจากโปรแกรมอ่านหน้าจอเพราะชื่อไฟล์อยู่ข้าง ๆ สีต้องตรงกับ `.file-*` ใน `site.css` ของ repo Go | `kind` (`FileCardKind`), `label` (แทนชื่อชนิด เช่น PNG), `width` (ค่าเริ่มต้น 40), `raised` (มีเงา) |
| `Reveal` | ของที่เพิ่งขึ้นจอ: ค่อย ๆ ชัดและเลื่อนเข้าที่ครั้งเดียว | `child`, `delay`, `duration`, `offset` (จุดเริ่ม ค่าเริ่มต้นต่ำลง 14 px), `turn` (องศาที่เอียงตอนเริ่ม) |
| `ChangeMotion` | ของที่เปลี่ยนค่าในที่เดิม เช่น ป้ายสถานะ ตัวเลข | `value` (เปลี่ยนแล้วจึงเคลื่อนไหว), `effect` (`fade`, `pop` เด้งเข้า, `bump` ขยายแล้วหด ไม่จาง), `delay` (ระหว่างรอยังเห็นของเดิม), `alignment` |
| `SmoothSize` | กล่องที่ความสูงเปลี่ยนตามเนื้อหา | `child` |

```dart
AppButton(
  label: l10n.checkAllButton(count),
  icon: Icons.local_shipping_outlined,
  busy: progress?.running ?? false,
  onPressed: count > 0 ? onCheck : null,
);

StatusBadge(label: l10n.statusDelivered, tone: BadgeTone.success);
```

## Composites

| Widget | ใช้เมื่อ | พารามิเตอร์หลัก |
| --- | --- | --- |
| `ConfirmDialog` | ถามก่อนทำสิ่งที่ย้อนไม่ได้ | `ConfirmDialog.show(context, title:, body:, confirmLabel:, cancelLabel:, destructive:)` คืน `Future<bool>` |
| `ErrorBox` | แถบข้อผิดพลาด คำเตือน หรือข้อมูล | `message`, `details` (รายการย่อย), `tone` (`error`, `warning`, `info`), `actionLabel` + `onAction`, `onDismiss` + `dismissTooltip` |
| `EmptyState` | ยังไม่มีข้อมูล หรือกรองแล้วไม่พบ | `icon`, `title`, `body`, `action` |
| `LanguageMenu<T>` | เมนูเลือกภาษา หน้าตาเดียวกับ `[data-lang-menu]` ของหน้าเว็บ Go (ไอคอนแปลภาษา ชื่อภาษา ▾ เมนูสีขาวมีขอบ เปิดใต้ปุ่ม เครื่องหมายถูกที่ภาษาปัจจุบัน) | `current`, `options` (`LanguageOption(value:, label:)`), `tooltip`, `onSelected` |
| `CarrierPicker` | ตารางปุ่มเลือกขนส่ง (โลโก้ + ชื่อ) 2 คอลัมน์ หรือ 3 คอลัมน์เมื่อกว้าง ≥ 480px แต่ละปุ่มเป็น `Semantics(button, selected, onTap)` | `carriers`, `nameOf`, `onSelected`, `selected` |
| `CarrierDropdown` | dropdown ขนส่งที่มีโลโก้ (ช่องพิมพ์เลข และหน้าต่างแก้รายการ) | `value`, `carriers`, `nameOf`, `label`, `onChanged` |
| `PhotoSnippet` | แสดงส่วนของรูปบิลที่อ่านเลขมา พร้อมกรอบรอบเลขและตัวที่ควรตรวจ | `bytes`, `imageWidth`, `imageHeight`, `region` (`Rect` เป็นสัดส่วน 0–1 ของภาพ), `label`, `text`, `highlights` (ตำแหน่งตัวอักษรที่ขีดเส้นใต้สี `AppColors.attention`), `hint` (แสดงเมื่อมี highlights), `maxHeight` (ค่าเริ่มต้น 120) |
| `FileTypeStack` | แผ่น PDF, XLSX, JPG ซ้อนกันแบบภาพขั้นที่ 1 ของหน้าแรก | `cardWidth`, `spread` (กางออกเมื่อลากไฟล์มา), `scanning` (เส้นสแกนระหว่างอ่านไฟล์) |
| `PageBar` | ปุ่มเลือกหน้าของรายการยาว (ก่อนหน้า เลขหน้า ถัดไป) พร้อมข้อความช่วงแถว เลขหน้าที่เกินย่อเป็น `…` | `index`, `count`, `rangeLabel`, `previousLabel`, `nextLabel`, `pageLabel`, `onPage`, `layout`: `spread` (ข้อความซ้าย ปุ่มขวา สูงสุด 7 ช่อง), `centered` (มือถือ จัดกลาง สูงสุด 5 ช่อง), `inline` (ต่อท้ายหัวบิลในแถวเดียว), `stepper` (มีแค่ `‹ 1 / 4 ›`) |
| `BackToTopButton` | ปุ่มลอย "ขึ้นบนสุด" ที่ขึ้นเองเมื่อเลื่อนลงไกล | `visible` (`ValueListenable<bool>`), `label`, `onPressed`, `compact` (มือถือ: วงกลมมีแค่ลูกศร) |

`PhotoSnippet` ตัดภาพรอบกรอบ (เผื่อบนล่างเท่าความสูงตัวอักษร ซ้ายขวาสองเท่า) แล้วย่อด้วย `FittedBox` ไม่ใช้ `LayoutBuilder` จึงวางใน `AlertDialog` ได้ (dialog วัดขนาดด้วย `IntrinsicWidth`) ในฟีเจอร์ใช้ผ่าน `EntryPhoto.of(entry, image)` (`features/bill_import/widgets/entry_photo.dart`) ซึ่งคืน `null` เมื่อรายการไม่มีรูปหรือกรอบ

```dart
final confirmed = await ConfirmDialog.show(
  context,
  title: l10n.clearAllConfirmTitle,
  body: l10n.clearAllConfirmBody,
  confirmLabel: l10n.clearAllButton,
  cancelLabel: l10n.cancelButton,
  destructive: true,
);

ErrorBox(
  message: l10n.serviceInfoFailed,
  tone: ErrorBoxTone.warning,
  actionLabel: l10n.retryButton,
  onAction: () => context.read<ServiceInfoCubit>().load(),
);
```

## การเคลื่อนไหว

ระยะเวลาและเส้นโค้งอยู่ที่ `AppMotion` (`lib/core/theme/app_motion.dart`) ใช้ค่าจากที่นี่แทนตัวเลขตรง ๆ ทุกชิ้นต้องตรวจ `AppMotion.still(context)` และแสดงผลสุดท้ายทันทีเมื่อผู้ใช้ลดการเคลื่อนไหว ภาพรวมของหน้าอยู่ใน `ARCHITECTURE.md` หัวข้อ "ภาพเคลื่อนไหวของหน้า `/track/`"

ตัวคุมรายการและการเลื่อนอยู่ใน `lib/shared/motion/`

| คลาส | ใช้เมื่อ | วิธีใช้ |
| --- | --- | --- |
| `ListMotion` + `ListMotionItem` | รายการที่แถวเพิ่ม หาย หรือย้ายที่ | สร้าง `ListMotion(vsync:)` หนึ่งตัวต่อรายการ เรียก `show(groups, known:, still:)` ทุกครั้งที่ลำดับเปลี่ยน แล้วห่อแต่ละแถวด้วย `ListMotionItem(motion:, id:, child:)` |
| `ScrollGlide` | เลื่อนหน้าไปหาชิ้นที่มี `GlobalKey` | `to(key, above:, still:)`, `isVisible(key)` หยุดเองเมื่อผู้ใช้เลื่อน |

## ตัวอย่างการใช้ในฟีเจอร์

| ฟีเจอร์ | widget กลางที่ใช้ |
| --- | --- |
| `bill_import/widgets/file_drop_zone.dart` | `AppButton`, `FileTypeStack`, `LoadingIndicator` (กำลังอ่านไฟล์) |
| `bill_import/widgets/source_badge.dart` (ใช้ใน `source_card.dart` และหัวบิลของตารางผล) | `FileTypeCard` |
| `bill_import/widgets/import_notices_panel.dart` | `ErrorBox` แสดงไฟล์และหน้าที่อ่านไม่ได้ |
| `bill_import/widgets/edit_entry_dialog.dart` | `AppTextField`, `CarrierDropdown`, `AppButton` |
| `tracking/widgets/service_banner.dart` | `ErrorBox` แถบยังไม่ตั้งค่าบริการ โควตา และข้อผิดพลาด |
| `tracking/widgets/check_actions_bar.dart` | `AppButton`, `ErrorBox` |
| `results/widgets/result_row_views.dart` | `StatusBadge`, `CarrierLogo` |
| `results/widgets/carrier_choice.dart` | `CarrierPicker` |
| `bill_import/widgets/typed_number_bar.dart` | `AppTextField`, `CarrierDropdown`, `AppButton` |
| `results/widgets/results_toolbar.dart` | `AppTextField` (ช่องค้นหา มีปุ่มล้าง), `CarrierLogo` ในตัวเลือกขนส่ง |
| `results/widgets/status_tabs.dart` (`StatusTabs`, `StatusCounts`) | ไอคอนและสีของ `StatusBadge` |
| `results/widgets/parcel_detail_view.dart` | `CarrierLogo`, `AppButton`, `ErrorBox` |
| `results/widgets/carrier_links.dart` | `CarrierLogo`, `AppButton` (เปิดเว็บขนส่ง, คัดลอกเลข, เปิดหน้าค้นหาทางการ) |
| `track_page/track_page.dart` | `ConfirmDialog` (ล้างทั้งหมด, ลบรายการ), `EmptyState`, `PageBar`, `BackToTopButton` |
| `site/widgets/site_header.dart` | `LanguageMenu<AppLanguage>` |

## เพิ่ม widget กลางใหม่

1. เลือกระดับ: ไม่ประกอบจาก widget กลางอื่น → `atoms/` ประกอบจาก atoms หรือเป็นรูปแบบทั้งชุด → `composites/`
2. รับข้อความทั้งหมดเป็นพารามิเตอร์ ใช้ค่าจาก `app_theme.dart`
3. ทำงานได้ทั้งมือถือและเดสก์ท็อป (ทดสอบที่ 390 และ 1280 px)
4. ไม่ใส่คอมเมนต์อธิบายในโค้ด ถ้าต้องอธิบายให้เพิ่มในเอกสารนี้
5. เพิ่มแถวในตารางข้างบน
