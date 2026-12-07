# CLAUDE.md — trackbatch

Flutter Web app for "เช็กยกบิล", served by the Go repo `../api-trackbatch` at `/track/`. Users drop PDF/Excel bills, review the parsed entries, check statuses once, and export .xlsx.

Read before changing things: `README.md`, `docs/ARCHITECTURE.md`, `docs/I18N.md`, `docs/SHARED_WIDGETS.md`, `docs/WORK_LOG.md`. For feature work follow `.claude/skills/flutter-feature/SKILL.md`.

## Commands

```sh
flutter pub get
flutter analyze
flutter test
flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
cd e2e && npm install && node run.mjs   # needs build/web, Go, Chrome, python3 + openpyxl
```

Flutter 3.29.0 / Dart 3.7: null-aware collection elements (`?x` in a list) are not available; use `.nonNulls`.

Files in `lib/` import and export each other as `package:trackbatch/...`, never `../`. The `always_use_package_imports` lint catches imports; check exports yourself. Tests import `test/helpers/` relatively.

## Hard rules

- No explanatory comments in Dart, JS, HTML, CSS or test source. Explanations belong in `docs/`.
- Bill data stays in page memory. Never write it to localStorage, IndexedDB, cookies, URLs or logs.
- Only `carrier` and `trackingNumber` go to the server. Never send files, recipient names or COD amounts anywhere.
- No ad or analytics scripts in this app. No parcel data in URLs of our site.
- Never commit a real bill, customer data, or screenshots of one. Real-bill checks run only through `TRACKBATCH_REAL_BILL_JSON` (unit test) and `TRACKBATCH_REAL_BILL` (E2E) pointing outside the repo; `test/private/` and `e2e/output/` are git-ignored.
- Fixtures are synthetic (`TH1000xSYN000x`, `EF00000000xTH`, `ลูกค้าทดสอบ`).
- Every user-visible string lives in `lib/l10n/app_*.arb` (all three files), including Excel headers the app adds. Never edit `lib/l10n/generated/`.
- Go status and error codes are translated in `lib/features/results/widgets/result_texts.dart`; carrier event text is shown as-is.
- Without tracking service configuration the UI says "ยังไม่ได้ตั้งค่าบริการติดตาม" and never shows fake statuses. Export must keep working.
- Direct carrier links only for formats verified on the carrier's own site; keep `lib/core/carriers/carrier_catalog.dart` in step with `../api-trackbatch/internal/carrier/carrier.go`.
- Reuse `lib/shared/widgets` atoms and composites; shared widgets take translated strings as parameters and do not read BLoCs.
- Layout must work on mobile (390 px, tappable list) and desktop (≥ 900 px, table).

## Structure

`lib/core` (browser services, carriers, l10n, theme, xlsx) · `lib/features/<feature>/{domain,data,bloc,widgets}` · `lib/shared/widgets/{atoms,composites}` · `web/pdf_bridge.js` + `web/pdfjs/` (self-hosted pdf.js) · `test/` (fixtures + helpers) · `tool/` · `e2e/`.

## After each subtask

Append to `docs/WORK_LOG.md`: what changed, files, why, commands with their real results, problems and fixes, what is pending. Update README/ARCHITECTURE/I18N/SHARED_WIDGETS when behaviour changes.
