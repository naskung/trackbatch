# CLAUDE.md — trackbatch

Flutter Web app for "เช็กยกบิล", served by the Go repo `../api-trackbatch` at `/track/`. Users drop PDF/Excel bills or bill photos, review the parsed entries, check statuses once, and export .xlsx.

Read before changing things: `README.md`, `docs/ARCHITECTURE.md`, `docs/I18N.md`, `docs/SHARED_WIDGETS.md`, `docs/WORK_LOG.md`. For feature work follow `.claude/skills/flutter-feature/SKILL.md`.

## Commands

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none
cd e2e && npm install && node run.mjs   # needs build/web, Go, Chrome, python3 + openpyxl
```

Flutter is pinned with fvm to 3.35.4 (Dart 3.9) in `.fvmrc`; run every command as `fvm flutter ...` so `build/web` never mixes SDKs. `pubspec.yaml` keeps `sdk: ^3.7.0-0` (formatter style) and requires `flutter: >=3.35.0` (`DropdownButtonFormField.initialValue`). Null-aware collection elements (`?x`) need language 3.8, so keep using `.nonNulls`.

Files in `lib/` import and export each other as `package:trackbatch/...`, never `../`. The `always_use_package_imports` lint catches imports; check exports yourself. Tests import `test/helpers/` relatively.

## Hard rules

- No explanatory comments in Dart, JS, HTML, CSS or test source. Explanations belong in `docs/`.
- Bill data stays in page memory. Never write it to localStorage, IndexedDB, cookies, URLs or logs.
- Only `carrier` and `trackingNumber` go to the server. Never send files, recipient names or COD amounts anywhere.
- Photos and scanned pages are read only in the browser by the vendored tesseract.js in `web/ocr/` (served from our origin, `cacheMethod: "none"`, eng only). No cloud OCR, no CDN, no IndexedDB; images and OCR results live only in page memory (`PageImage` in `BillSource.pageImages`).
- No ad or analytics scripts and no iframes in the app document; Google ads never appear in `/track/`. The app shows only first-party sponsor banners from `site.zones` of `/api/meta` (`AdZoneBox`, one per zone: top, left/right rails at ≥ 1544 px or inline before the footer, middle under the typed-number bar, bottom, corner above the chat). Besides `/api/meta` and `/api/tracking/check`, the app document may call only: the empty `POST /api/presence` heartbeat from `PresenceReporter` (once a minute while the page is visible; it must never carry data), the support chat `GET`/`POST /chat/messages` (only after the visitor opens the chat or already has a conversation; the body is only what they typed), the signed-in member's own picture at `/account/picture` (the path comes from `site.member.picture`; other addresses are refused), and the first-party sponsor image under `/media/sponsor/`. The E2E `assertAppRequests` enforces this list. No parcel data in URLs of our site.
- The page header, footer, cookie bar, chat and ad zones in `lib/features/site` copy the Go site pages (`../api-trackbatch/internal/web/templates/layout.html`, `static/site.css`); change both together. They read the `site` block of `/api/meta` and share the site cookies `tb_consent`, `tb_lang` and `tb_ads_closed`. The server alone sets and reads `tb_seen` (HttpOnly, first visit date, only with consent) on the heartbeat; the app never touches it.
- Never commit a real bill, customer data, or screenshots of one. Real-bill checks run only through `TRACKBATCH_REAL_BILL_JSON` (unit test) and `TRACKBATCH_REAL_BILL` (E2E) pointing outside the repo; `test/private/` and `e2e/output/` are git-ignored.
- Fixtures are synthetic (`TH1000xSYN000x`, `EF00000000xTH`, `ลูกค้าทดสอบ`). Real bill photos are used only from paths outside the repo and never committed. Photo fixtures come from `node e2e/make_photo_fixtures.mjs`; OCR results that `flutter test` reads are recorded next to each file as `.ocr.json` with `node tool/ocr_dump.mjs <file> <file>.ocr.json`.
- Every user-visible string lives in `lib/l10n/app_*.arb` (all three files), including Excel headers the app adds. Never edit `lib/l10n/generated/`.
- Go status and error codes are translated in `lib/features/results/widgets/result_texts.dart`; carrier event text is shown as-is.
- Without tracking service configuration the UI says "ยังไม่ได้ตั้งค่าบริการติดตาม" and never shows fake statuses. Export must keep working.
- Carriers the server marks `metered` (they cost money or member credits per number; with `site.paidOnly` that is every carrier, Thailand Post included) are never sent by "เช็กสถานะทั้งหมด" or the retry button; they go only through "เช็กเลย" (one row or the bulk button) and never more than `quota.metered.available`, except that with `site.freeRecheckDays` a signed-in member whose `account.freeRechecks` is above 0 may send every pending number (even with no credits) because the server charges only numbers that member has not paid for in that window and answers `credits_required` for the rest; the bulk check then keeps going past `credits_required`/`quota_exceeded` (`stopOnQuota: false`). `credits_required` (no or too few credits) and `quota_exceeded` (daily caps or the free budget) have their own texts and blocking banners; never show one for the other. Numbers answered `provider_pending` keep loading (`TrackingPhase.waiting`): the bloc asks again only for them every 30 s, for at most 20 rounds, and only while they are still in the bill (`TrackingKeysKept`). The prefilled "เปิดเว็บขนส่ง" link must stay available for them.
- Carrier logos are bundled PNGs in `assets/carriers/<code>.png` shown by `CarrierLogo` (text badge fallback); keep them in step with `../api-trackbatch/internal/web/static/carriers/` and never load a logo from another site.
- Direct carrier links only for formats verified on the carrier's own site; keep `lib/core/carriers/carrier_catalog.dart` in step with `../api-trackbatch/internal/carrier/carrier.go`.
- Reuse `lib/shared/widgets` atoms and composites; shared widgets take translated strings as parameters and do not read BLoCs.
- Layout must work on mobile (390 px, tappable list) and desktop (≥ 900 px, table).

## Structure

`lib/core` (browser services, carriers, l10n, theme, xlsx) · `lib/features/<feature>/{domain,data,bloc,widgets}` (`site` holds the header, footer, cookie bar, chat and ad zones) · `lib/shared/widgets/{atoms,composites}` · `web/pdf_bridge.js` + `web/pdfjs/` (self-hosted pdf.js) · `web/ocr_bridge.js` + `web/ocr/` (self-hosted tesseract.js 7.0.0; core `.js`/`.wasm` must stay next to `worker.min.js`) · `test/` (fixtures + helpers) · `tool/` · `e2e/`.

## After each subtask

Append to `docs/WORK_LOG.md`: what changed, files, why, commands with their real results, problems and fixes, what is pending. Update README/ARCHITECTURE/I18N/SHARED_WIDGETS when behaviour changes.
