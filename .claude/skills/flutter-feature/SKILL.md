---
name: flutter-feature
description: Add or change a feature in the trackbatch Flutter Web app (bill import, tracking checks, results, export, or the /track/ page), including new BLoC state, widgets, translations and tests. Use for any change under trackbatch/lib or trackbatch/test.
---

# Adding or changing a Flutter feature

Background: `docs/ARCHITECTURE.md` (BLoCs and flows), `docs/I18N.md` (translations), `docs/SHARED_WIDGETS.md` (reusable widgets), `CLAUDE.md` (hard rules).

## Related files

| Area | Files |
| --- | --- |
| App wiring | `lib/app/app.dart` (BlocProviders), `lib/app/app_dependencies.dart` (services, repository, file reader) |
| Page | `lib/features/track_page/track_page.dart` |
| Site parts | `lib/features/site/{domain,data,bloc,widgets}` (header, footer, cookie bar, chat, sponsor box; keep in step with `../api-trackbatch/internal/web/templates/layout.html`) |
| Import | `lib/features/bill_import/{domain,data,bloc,widgets}`, `lib/core/xlsx/`, `web/pdf_bridge.js` |
| Tracking | `lib/features/tracking/{domain,data,bloc,widgets}` |
| Results | `lib/features/results/{domain,bloc,widgets}` |
| Export | `lib/features/export/{data,bloc,widgets}` |
| Carriers | `lib/core/carriers/` (must match `../api-trackbatch/internal/carrier/carrier.go`) |
| Browser access | `lib/core/browser/` (web implementation + stub for tests) |
| Text | `lib/l10n/app_th.arb` (template), `app_en.arb`, `app_zh.arb` |
| Shared UI | `lib/shared/widgets/atoms`, `lib/shared/widgets/composites`, `lib/core/theme/app_theme.dart` |
| Tests | `test/helpers/{fakes,fixtures,app_harness}.dart`, `test/fixtures/` |
| Browser tests | `e2e/run.mjs`, `e2e/mock_providers.mjs` |

## Steps

1. **Place the code.** Pick the feature folder; create `domain/` for plain models (Equatable, no Flutter imports), `data/` for parsing or HTTP, `bloc/` for state, `widgets/` for UI. A new feature gets its own folder under `lib/features/`.
2. **Model first.** Write pure functions/classes in `domain/` or `data/` and unit-test them before touching UI. Keep tracking numbers as `String`; never convert to numbers.
3. **State.** Add events/states to the BLoC that owns the data (one responsibility per BLoC). Use `bloc_concurrency` transformers where order or duplicate taps matter (`sequential`, `droppable`). Guard async work against `ImportCleared` / `TrackingResultsCleared` with the generation counter pattern. Register new BLoCs in `lib/app/app.dart`.
4. **Browser access** goes through an interface in `lib/core/browser/browser_services.dart`, with the real code in `browser_services_web.dart` and a no-op in `browser_services_stub.dart`, plus a fake in `test/helpers/fakes.dart`.
5. **Text.** Add every new string to all three ARB files with placeholders/plurals, run `flutter gen-l10n`, and use `context.l10n`. New server codes get a case in `result_texts.dart`.
6. **UI.** Compose from shared atoms/composites; use `AppSpacing`/`AppColors`; switch layouts at `AppBreakpoints.desktop` (900). Give icon-only buttons a translated tooltip. Check 390 px and 1280 px.
7. **Privacy check.** Bill data stays in memory; only `carrier` + `trackingNumber` go to the API; nothing goes into URLs, storage, or logs; no third-party scripts in the app document (the Google ad lives only in the `/ads/frame` iframe and gets nothing but its size).
8. **Export.** If the feature adds data users expect in the spreadsheet, extend `ExportWorkbookBuilder` and `ExportLabels` (headers come from ARB via `exportLabelsFor`).
9. **Tests.**
   - Unit/bloc tests next to similar ones in `test/features/<feature>/` (use `bloc_test`).
   - Widget test in `test/widgets/track_page_test.dart` using `pumpTrackApp`, `reveal`, `tapVisible` from `app_harness.dart`, with `FakeBrowser` and `FakeTrackingRepository`.
   - New fixture files must be synthetic; PDF fixtures need a `.json` text dump (`node tool/pdf_text_dump.mjs`).
   - If behaviour is visible in the browser, add or extend a scenario in `e2e/run.mjs`.
10. **Docs.** Update `docs/ARCHITECTURE.md` (and I18N/SHARED_WIDGETS if touched) and add a `docs/WORK_LOG.md` entry.

## Checklist before finishing

- [ ] `flutter analyze` → No issues found.
- [ ] `flutter test` → all pass (real-bill test may be skipped).
- [ ] `flutter build web --release --base-href /track/ --no-web-resources-cdn --csp --pwa-strategy=none` succeeds.
- [ ] E2E (`cd e2e && node run.mjs`) passes after the build, if UI or API behaviour changed.
- [ ] No comments added in Dart/JS/HTML/test source; no files edited in `lib/l10n/generated/` by hand.
- [ ] All three ARB files have the new keys; the UI was checked in th, en and zh-Hans.
- [ ] Mobile and desktop layouts verified.
- [ ] No real bill data, names, COD amounts or real tracking numbers in code, tests, fixtures, screenshots or docs.
- [ ] Without tracking service configuration, import and export still work and no fake status appears.
- [ ] `docs/WORK_LOG.md` entry with commands and real results.
