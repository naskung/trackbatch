import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/l10n/language_cubit.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/typed_numbers.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/bill_import/widgets/edit_entry_dialog.dart';
import 'package:trackbatch/features/bill_import/widgets/excel_mapping_panel.dart';
import 'package:trackbatch/features/bill_import/widgets/file_drop_zone.dart';
import 'package:trackbatch/features/bill_import/widgets/import_notices_panel.dart';
import 'package:trackbatch/features/bill_import/widgets/source_badge.dart';
import 'package:trackbatch/features/bill_import/widgets/source_card.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/bill_import/widgets/typed_number_bar.dart';
import 'package:trackbatch/features/export/bloc/export_cubit.dart';
import 'package:trackbatch/features/export/widgets/export_labels_factory.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/results/bloc/results_filter_cubit.dart';
import 'package:trackbatch/features/results/domain/result_page.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/result_selectors.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/results/widgets/carrier_choice.dart';
import 'package:trackbatch/features/results/widgets/carrier_links.dart';
import 'package:trackbatch/features/results/widgets/parcel_detail_view.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/results/widgets/results_toolbar.dart';
import 'package:trackbatch/features/results/widgets/status_tabs.dart';
import 'package:trackbatch/features/site/bloc/chat_cubit.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/account_menu.dart';
import 'package:trackbatch/features/site/widgets/ad_zone_box.dart';
import 'package:trackbatch/features/site/widgets/chat_dock.dart';
import 'package:trackbatch/features/site/widgets/consent_bar.dart';
import 'package:trackbatch/features/site/widgets/site_footer.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';
import 'package:trackbatch/features/tracking/bloc/service_info_cubit.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_bloc.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/widgets/check_actions_bar.dart';
import 'package:trackbatch/features/tracking/widgets/service_banner.dart';
import 'package:trackbatch/shared/motion/list_motion.dart';
import 'package:trackbatch/shared/motion/list_motion_item.dart';
import 'package:trackbatch/shared/motion/scroll_glide.dart';
import 'package:trackbatch/shared/widgets/atoms/reveal.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/composites/back_to_top_button.dart';
import 'package:trackbatch/shared/widgets/composites/confirm_dialog.dart';
import 'package:trackbatch/shared/widgets/composites/empty_state.dart';
import 'package:trackbatch/shared/widgets/composites/page_bar.dart';

class TrackPage extends StatefulWidget {
  const TrackPage({
    super.key,
    required this.maxFileMb,
    this.presence,
    this.onConsentSaved,
  });

  final int maxFileMb;
  final ValueListenable<PresenceStats?>? presence;
  final VoidCallback? onConsentSaved;

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> with TickerProviderStateMixin {
  StreamSubscription<Object?>? _drops;
  StreamSubscription<ServiceInfoState>? _serviceInfo;
  StreamSubscription<BillImportState>? _entries;
  StreamSubscription<TrackingCheckState>? _checks;
  AppLifecycleListener? _lifecycle;
  final _scroll = ScrollController();
  final _farDown = ValueNotifier(false);
  late final _glide = ScrollGlide(vsync: this, controller: _scroll);
  late final _motion = ListMotion(vsync: this);
  final _groupKeys = <String, GlobalKey>{};
  final _sourceKeys = <String, GlobalKey>{};
  final _noticesKey = GlobalKey();
  final _progressKey = GlobalKey();
  final _resultsKey = GlobalKey();
  BillImportState? _beforeReading;
  var _shownFresh = false;
  ConsentChoice? _consent;
  final _closedAds = <String>{};

  BrowserServices get _services => context.read<BrowserServices>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    final bloc = context.read<BillImportBloc>();
    _drops = context.read<BrowserServices>().dropTarget.drops.listen(
      (files) => bloc.add(BillFilesAdded(files)),
    );
    final tracking = context.read<TrackingCheckBloc>();
    _entries = bloc.stream.listen((state) {
      tracking.add(
        TrackingKeysKept(
          state.entries.map((entry) => entry.trackingKey).nonNulls.toSet(),
        ),
      );
      _followReading(state);
    });
    var running = tracking.state.isRunning;
    _checks = tracking.stream.listen((state) {
      final started = state.isRunning && !running;
      running = state.isRunning;
      if (started && (state.progress?.total ?? 0) > 1) {
        _glideTo(_progressKey, unless: _resultsKey);
      }
    });
    final service = context.read<ServiceInfoCubit>();
    final chat = context.read<ChatCubit>();
    _consent = _services.sitePreferences.consent();
    void startChat(ServiceInfoState state) {
      final site = state.info?.site;
      if (site != null && site.chatEnabled) {
        chat.start(active: site.chatActive);
      }
    }

    startChat(service.state);
    _serviceInfo = service.stream.listen((state) {
      final quota = state.info?.quota;
      if (state.status == ServiceInfoStatus.ready && quota != null) {
        tracking.add(TrackingQuotaRefreshed(quota));
      }
      startChat(state);
    });
    _lifecycle = AppLifecycleListener(
      onResume: () {
        service.refresh();
        chat.resumed();
      },
    );
  }

  @override
  void dispose() {
    _drops?.cancel();
    _serviceInfo?.cancel();
    _entries?.cancel();
    _checks?.cancel();
    _lifecycle?.dispose();
    _glide.dispose();
    _motion.dispose();
    _scroll.dispose();
    _farDown.dispose();
    super.dispose();
  }

  void _followReading(BillImportState state) {
    final before = _beforeReading;
    if (before == null) {
      if (state.isReading) {
        _beforeReading = state;
        _shownFresh = false;
      }
      return;
    }
    final told = !listEquals(state.notices, before.notices);
    final known = {for (final source in before.sources) source.id};
    final fresh =
        state.sources.where((source) => !known.contains(source.id)).firstOrNull;
    if (fresh != null && !told && !_shownFresh) {
      _shownFresh = true;
      _glideTo(_keyOfSource(fresh.id), above: 56);
    }
    if (!state.isReading) {
      if (told && state.notices.isNotEmpty) {
        _glideTo(_noticesKey, above: 80, unless: _noticesKey);
      }
      _beforeReading = null;
    }
  }

  void _glideTo(GlobalKey target, {double above = 12, GlobalKey? unless}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || (unless != null && _glide.isVisible(unless))) {
        return;
      }
      _glide.to(target, above: above, still: AppMotion.still(context));
    });
  }

  void _onScroll() {
    final position = _scroll.position;
    _farDown.value =
        position.pixels > math.max(600, position.viewportDimension);
  }

  void _toTop() {
    if (!_scroll.hasClients) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(0);
      return;
    }
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  GlobalKey _keyOfGroup(String group) =>
      _groupKeys.putIfAbsent(group, GlobalKey.new);

  GlobalKey _keyOfSource(String source) =>
      _sourceKeys.putIfAbsent(source, GlobalKey.new);

  void _showPageOf(String entryId) {
    final filter = context.read<ResultsFilterCubit>();
    final imports = context.read<BillImportBloc>().state;
    final place = pageOfEntry(
      buildResultRows(imports, context.read<TrackingCheckBloc>().state),
      filter.state.forBills(imports.sources.length),
      entryId,
    );
    if (place != null) {
      filter.showPage(place.group, place.page);
    }
  }

  void _showPage(String group, int page, {required bool scroll}) {
    context.read<ResultsFilterCubit>().showPage(group, page);
    if (!scroll) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _groupKeys[group]?.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          duration:
              MediaQuery.disableAnimationsOf(target)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _chooseConsent(ConsentChoice choice) {
    _services.sitePreferences.saveConsent(choice);
    _services.languagePreference.save(context.read<LanguageCubit>().state.code);
    setState(() => _consent = choice);
    widget.onConsentSaved?.call();
  }

  void _closeAd(ZoneInfo zone) {
    _services.sitePreferences.closeAd(zone.close);
    setState(() => _closedAds.add(zone.close));
  }

  void _openOutside(Uri url) => _services.linkOpener.openInNewTab(url);

  void _openAccount({required bool topUp}) {
    _services.linkOpener.openInNewTab(
      Uri.base.resolve(topUp ? '/account#topup' : '/account'),
    );
  }

  Future<void> _pickFiles() async {
    final files = await _services.filePicker.pickFiles(
      accept: BillFileReader.acceptedTypes,
    );
    if (!mounted || files.isEmpty) {
      return;
    }
    context.read<BillImportBloc>().add(BillFilesAdded(files));
  }

  Future<void> _takePhoto() async {
    final files = await _services.filePicker.pickFiles(
      accept: BillFileReader.imageTypes,
      camera: true,
    );
    if (!mounted || files.isEmpty) {
      return;
    }
    context.read<BillImportBloc>().add(BillFilesAdded(files));
  }

  Future<void> _openSitePage(SitePage page) async {
    final path = switch (page) {
      SitePage.home => '/',
      SitePage.nearby => '/nearby',
      SitePage.guide => '/guide',
      SitePage.articles => '/articles',
      SitePage.privacy => '/privacy',
      SitePage.terms => '/terms',
      SitePage.account => '/account',
      SitePage.cookies => '/privacy#cookies',
      SitePage.track => null,
    };
    if (path == null) {
      _toTop();
      return;
    }
    if (await _mayLeave()) {
      _services.linkOpener.navigate(Uri.base.resolve(path));
    }
  }

  Future<bool> _mayLeave() async {
    final imports = context.read<BillImportBloc>().state;
    if (imports.isEmpty && !imports.isReading) {
      return true;
    }
    final l10n = context.l10n;
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.leavePageConfirmTitle,
      body: l10n.leavePageConfirmBody,
      confirmLabel: l10n.leavePageButton,
      cancelLabel: l10n.cancelButton,
      destructive: true,
    );
    return confirmed && mounted;
  }

  Future<void> _onAccountAction(AccountMenuAction action) async {
    final path = switch (action) {
      AccountMenuAction.account => '/account',
      AccountMenuAction.topUp => '/account#topup',
      AccountMenuAction.transfer => '/account#transfer',
      AccountMenuAction.signOut => '/account/logout',
    };
    if (!await _mayLeave()) {
      return;
    }
    final url = Uri.base.resolve(path);
    if (action == AccountMenuAction.signOut) {
      _services.linkOpener.post(url);
    } else {
      _services.linkOpener.navigate(url);
    }
  }

  Future<void> _clearAll() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.clearAllConfirmTitle,
      body: l10n.clearAllConfirmBody,
      confirmLabel: l10n.clearAllButton,
      cancelLabel: l10n.cancelButton,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    context.read<BillImportBloc>().add(const ImportCleared());
    context.read<TrackingCheckBloc>().add(const TrackingResultsCleared());
    context.read<ResultsFilterCubit>().clearFilters();
  }

  void _copyNumber(String number) {
    Clipboard.setData(ClipboardData(text: number));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.copiedTrackingNumber(number))),
      );
  }

  void _checkInSite(TrackingKey key) {
    context.read<TrackingCheckBloc>().add(
      TrackingCheckRequested(keys: [key], batchSize: 1),
    );
  }

  Future<String?> _lookUpTyped(String text, Carrier carrier) async {
    final l10n = context.l10n;
    final chosen = carrier == Carrier.other ? null : carrier;
    final typed = parseTypedNumbers(text, carrier: chosen);
    if (typed.isEmpty) {
      return l10n.typedNumberEmpty;
    }
    if (typed.invalid.isNotEmpty) {
      final numbers = typed.invalid.join(', ');
      return chosen == null
          ? l10n.typedNumberInvalid(numbers)
          : l10n.typedNumberInvalidForCarrier(
            numbers,
            l10n.carrierName(chosen),
          );
    }
    final imports = context.read<BillImportBloc>();
    bool listed(BillImportState state) => typed.numbers.every(
      (number) => state.entries.any(
        (entry) =>
            entry.trackingNumber == number &&
            (chosen == null || entry.carrier == chosen),
      ),
    );
    final added =
        typed.numbers
            .where(
              (number) =>
                  !imports.state.entries.any(
                    (entry) => entry.trackingNumber == number,
                  ),
            )
            .length;
    if (!listed(imports.state)) {
      imports.add(TrackingNumbersTyped(typed.numbers, carrier: chosen));
      try {
        await imports.stream
            .firstWhere(listed)
            .timeout(const Duration(seconds: 5));
      } on Object {
        return null;
      }
    }
    if (!mounted) {
      return null;
    }
    final entries = [
      for (final entry in imports.state.entries)
        if (typed.numbers.contains(entry.trackingNumber)) entry,
    ];
    _checkFreeNow(entries);
    if (added > 0) {
      _showPageOf(entries.last.id);
    }
    if (typed.numbers.length == 1) {
      final entry = entries.firstWhere(
        (entry) => entry.trackingNumber == typed.numbers.single,
      );
      unawaited(_showDetail(entry.id));
    } else {
      _glideTo(_resultsKey);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.typedNumbersAdded(added))));
    }
    return null;
  }

  Future<void> _chooseCarrier(String entryId, Carrier carrier) async {
    final imports = context.read<BillImportBloc>();
    bool chosen(BillImportState state) => state.entries.any(
      (entry) => entry.id == entryId && entry.carrier == carrier,
    );
    if (!chosen(imports.state)) {
      imports.add(ParcelCarrierChosen(entryId: entryId, carrier: carrier));
      try {
        await imports.stream
            .firstWhere(chosen)
            .timeout(const Duration(seconds: 5));
      } on Object {
        return;
      }
    }
    if (!mounted) {
      return;
    }
    _checkFreeNow([
      for (final entry in imports.state.entries)
        if (entry.id == entryId) entry,
    ]);
  }

  Future<void> _pickCarrierFor(ResultRow row) async {
    final carrier = await CarrierChoiceDialog.show(context, row);
    if (carrier != null && mounted) {
      await _chooseCarrier(row.entry.id, carrier);
    }
  }

  void _checkFreeNow(List<ParcelEntry> entries) {
    final info = context.read<ServiceInfoCubit>().state.info;
    final tracking = context.read<TrackingCheckBloc>();
    if (info == null || !info.trackingConfigured || tracking.state.isRunning) {
      return;
    }
    final keys = <TrackingKey>{
      for (final entry in entries)
        if (entry.trackingKey case final key?)
          if (info.canCheckFree(key.carrier) &&
              (tracking.state.recordOf(key)?.phase ?? TrackingPhase.failed) ==
                  TrackingPhase.failed)
            key,
    };
    if (keys.isEmpty) {
      return;
    }
    tracking.add(
      TrackingCheckRequested(
        keys: keys.toList(),
        batchSize: math.min(
          info.maxItemsPerRequest,
          TrackingCheckBloc.maxBatchSize,
        ),
      ),
    );
  }

  void _openCarrier(ResultRow row) {
    final url = carrierUrlFor(row.carrier, row.entry.trackingNumber);
    if (url != null) {
      _services.linkOpener.openInNewTab(url);
    }
  }

  Future<void> _showDetail(String entryId) async {
    final desktop = AppBreakpoints.isDesktop(context);
    Widget content(BuildContext sheetContext) => _LiveDetail(
      entryId: entryId,
      onClose: () => Navigator.of(sheetContext).pop(),
      onOpen: _services.linkOpener.openInNewTab,
      onCopy: _copyNumber,
      onCheckInSite: _checkInSite,
      onChooseCarrier: _chooseCarrier,
      onEdit: (row) async {
        final correction = await EditEntryDialog.show(
          sheetContext,
          row.entry,
          image: row.source.imageOfPage(row.entry.page),
        );
        if (correction != null && mounted) {
          context.read<BillImportBloc>().add(
            ParcelEntryEdited(
              entryId: row.entry.id,
              trackingNumber: correction.trackingNumber,
              carrier: correction.carrier,
            ),
          );
        }
      },
      onRemove: (row) async {
        final l10n = context.l10n;
        final confirmed = await ConfirmDialog.show(
          sheetContext,
          title: l10n.removeEntryConfirmTitle,
          body: l10n.removeEntryConfirmBody(row.entry.trackingNumber),
          confirmLabel: l10n.removeButton,
          cancelLabel: l10n.cancelButton,
          destructive: true,
        );
        if (confirmed && mounted && sheetContext.mounted) {
          context.read<BillImportBloc>().add(ParcelEntryRemoved(row.entry.id));
          Navigator.of(sheetContext).pop();
        }
      },
    );
    if (desktop) {
      await showDialog<void>(
        context: context,
        builder:
            (dialogContext) => Dialog(
              insetPadding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: content(dialogContext),
                ),
              ),
            ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: AppColors.surface,
        builder:
            (sheetContext) => DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.75,
              maxChildSize: 0.95,
              builder:
                  (context, controller) => SingleChildScrollView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: content(sheetContext),
                  ),
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.watch<LanguageCubit>().state;
    final site = context.select<ServiceInfoCubit, SiteInfo>(
      (cubit) => cubit.state.info?.site ?? const SiteInfo(),
    );
    final liveCredits = context.select<TrackingCheckBloc, int?>(
      (bloc) => bloc.state.quota?.account?.credits,
    );
    final compact = SiteLayout.isCompact(context);
    final rails = SiteLayout.hasRail(context);
    final chatEnabled = context.select<ChatCubit, bool>(
      (cubit) => cubit.state.enabled,
    );
    Widget? zoneBox(
      AdZone zone, {
      bool tall = false,
      bool raised = false,
      double maxImageHeight = double.infinity,
    }) {
      final info = site.zones[zone];
      if (info == null || _closedAds.contains(info.close)) {
        return null;
      }
      return AdZoneBox(
        key: ValueKey(zone),
        zone: info,
        support: site.support,
        tall: tall,
        raised: raised,
        maxImageHeight: maxImageHeight,
        onOpen: _openOutside,
        onClose: () => _closeAd(info),
        onChat: chatEnabled ? context.read<ChatCubit>().openPanel : null,
      );
    }

    final corner = zoneBox(
      AdZone.corner,
      raised: true,
      maxImageHeight: compact ? 100 : 250,
    );
    final height = MediaQuery.sizeOf(context).height;
    final rightBesideCorner = corner != null;
    final rightRails =
        rails &&
        (!rightBesideCorner || height >= SiteLayout.railBesideCornerHeight);
    final leftRail = rails ? zoneBox(AdZone.left, tall: true) : null;
    final rightRail =
        rightRails
            ? zoneBox(
              AdZone.right,
              tall: !rightBesideCorner,
              maxImageHeight:
                  rightBesideCorner
                      ? height - SiteLayout.railCornerSpace
                      : double.infinity,
            )
            : null;
    final body = BlocListener<ExportCubit, ExportState>(
      listener: (context, state) {
        final l10n = context.l10n;
        final message = switch (state.status) {
          ExportStatus.done => l10n.exportReady(state.fileName ?? ''),
          ExportStatus.failed => l10n.exportFailed,
          _ => null,
        };
        if (message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        }
      },
      child: _TrackBody(
        language: language,
        maxFileMb: widget.maxFileMb,
        scrollController: _scroll,
        motion: _motion,
        keyOfGroup: _keyOfGroup,
        keyOfSource: _keyOfSource,
        noticesKey: _noticesKey,
        progressKey: _progressKey,
        resultsKey: _resultsKey,
        onPage: _showPage,
        onPick: _pickFiles,
        onTakePhoto: _takePhoto,
        onClear: _clearAll,
        onShowDetail: _showDetail,
        onOpenCarrier: _openCarrier,
        onChooseCarrier: _pickCarrierFor,
        onCheckInSite: _checkInSite,
        onOpenAccount: _openAccount,
        onTyped: _lookUpTyped,
        topAd: zoneBox(AdZone.top),
        middleAd: zoneBox(AdZone.middle),
        footerAds:
            [
              if (!rails) zoneBox(AdZone.left),
              if (!rightRails) zoneBox(AdZone.right),
              zoneBox(AdZone.bottom),
            ].nonNulls.toList(),
        footer: SiteFooter(
          support: site.support,
          paidOnly: site.paidOnly,
          stats: widget.presence,
          onOpenPage: _openSitePage,
          onCall: _openOutside,
        ),
      ),
    );
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SiteHeader(
            language: language,
            onLanguageSelected: context.read<LanguageCubit>().select,
            onOpenPage: _openSitePage,
            accountLabel:
                site.membersEnabled
                    ? (site.signedIn ? l10n.navAccount : l10n.navSignIn)
                    : null,
            member: site.member?.withCredits(liveCredits),
            onAccountAction: _onAccountAction,
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: body),
                if (leftRail != null)
                  Positioned(
                    top: 32,
                    left: 24,
                    width: SiteLayout.railBoxWidth,
                    child: leftRail,
                  ),
                if (rightRail != null)
                  Positioned(
                    top: 32,
                    right: 24,
                    width: SiteLayout.railBoxWidth,
                    child: rightRail,
                  ),
                Positioned(
                  top: 0,
                  right: compact ? 12 : 16,
                  bottom: compact ? 12 : 16,
                  left: compact ? 12 : null,
                  child: ChatDock(
                    support: site.support,
                    leading: BackToTopButton(
                      visible: _farDown,
                      label: l10n.backToTop,
                      compact: compact,
                      onPressed: _toTop,
                    ),
                    ad:
                        corner == null
                            ? null
                            : SizedBox(
                              width:
                                  compact
                                      ? double.infinity
                                      : SiteLayout.cornerAdWidth,
                              child: corner,
                            ),
                  ),
                ),
              ],
            ),
          ),
          if (_consent == null)
            ConsentBar(
              adsEnabled: site.adsEnabled,
              onAccept: () => _chooseConsent(ConsentChoice.accepted),
              onDecline: () => _chooseConsent(ConsentChoice.declined),
              onMore: () => _openSitePage(SitePage.cookies),
            ),
        ],
      ),
    );
  }
}

class _TrackBody extends StatelessWidget {
  const _TrackBody({
    required this.language,
    required this.maxFileMb,
    required this.scrollController,
    required this.motion,
    required this.keyOfGroup,
    required this.keyOfSource,
    required this.noticesKey,
    required this.progressKey,
    required this.resultsKey,
    required this.onPage,
    required this.footer,
    this.topAd,
    this.middleAd,
    this.footerAds = const [],
    required this.onPick,
    required this.onTakePhoto,
    required this.onClear,
    required this.onShowDetail,
    required this.onOpenCarrier,
    required this.onChooseCarrier,
    required this.onCheckInSite,
    required this.onOpenAccount,
    required this.onTyped,
  });

  final AppLanguage language;
  final int maxFileMb;
  final ScrollController scrollController;
  final ListMotion motion;
  final GlobalKey Function(String group) keyOfGroup;
  final GlobalKey Function(String source) keyOfSource;
  final GlobalKey noticesKey;
  final GlobalKey progressKey;
  final GlobalKey resultsKey;
  final void Function(String group, int page, {required bool scroll}) onPage;
  final Widget footer;
  final Widget? topAd;
  final Widget? middleAd;
  final List<Widget> footerAds;
  final VoidCallback onPick;
  final VoidCallback onTakePhoto;
  final VoidCallback onClear;
  final ValueChanged<String> onShowDetail;
  final ValueChanged<ResultRow> onOpenCarrier;
  final ValueChanged<ResultRow> onChooseCarrier;
  final ValueChanged<TrackingKey> onCheckInSite;
  final void Function({required bool topUp}) onOpenAccount;
  final Future<String?> Function(String text, Carrier carrier) onTyped;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final imports = context.watch<BillImportBloc>().state;
    final tracking = context.watch<TrackingCheckBloc>().state;
    final service = context.watch<ServiceInfoCubit>().state;
    final filter = context.watch<ResultsFilterCubit>().state.forBills(
      imports.sources.length,
    );
    final exporting = context.select<ExportCubit, bool>(
      (cubit) => cubit.state.status == ExportStatus.exporting,
    );
    final formats = AppFormats(language);
    final info = service.info;
    bool trackable(Carrier carrier) => info?.canTrack(carrier) ?? false;
    bool free(Carrier carrier) => info?.canCheckFree(carrier) ?? false;
    bool metered(Carrier carrier) => info?.canCheckMetered(carrier) ?? false;

    final rows = buildResultRows(imports, tracking);
    final visible = filterRows(rows, filter);
    final counted = filterRows(rows, filter.copyWith(group: () => null));
    final configured = info?.trackingConfigured ?? false;
    final quota = configured ? tracking.quota ?? info?.quota : null;
    final meteredAvailable = quota?.meteredAvailable ?? 0;
    final recheckDays = _recheckDaysFor(info, quota);
    final checkKeys = uniqueKeys(rows, trackable: free);
    final meteredKeys = uniqueKeys(rows, trackable: metered, onlyPending: true);
    final checkableCount =
        configured
            ? checkKeys.length
            : uniqueKeys(rows, trackable: (_) => true).length;
    final retryKeys = uniqueKeys(rows, trackable: free, onlyFailed: true);
    VoidCallback? checkInSite(ResultRow row) {
      final key = row.key;
      if (key == null ||
          tracking.isRunning ||
          _checkOptionOf(row, info, meteredAvailable, recheckDays) !=
              CheckOption.inSite ||
          !row.pending) {
        return null;
      }
      return () => onCheckInSite(key);
    }

    VoidCallback? chooseCarrier(ResultRow row) =>
        row.needsCarrierChoice && !tracking.isRunning
            ? () => onChooseCarrier(row)
            : null;

    final unavailable = {
      for (final row in rows)
        if (info != null &&
            info.trackingConfigured &&
            !trackable(row.entry.carrier))
          row.entry.carrier,
    };
    final batchSize = math.min(
      info?.maxItemsPerRequest ?? TrackingCheckBloc.maxBatchSize,
      TrackingCheckBloc.maxBatchSize,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= AppBreakpoints.desktop;
        final side = SiteLayout.sideOf(constraints.maxWidth);
        final padding = EdgeInsets.symmetric(horizontal: side);
        Widget zoneRow(Widget ad, double width) => Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: ad,
          ),
        );
        final top = <Widget>[
          const SizedBox(height: AppSpacing.lg),
          if (topAd case final ad?) ...[
            zoneRow(ad, SiteLayout.rowAdWidth),
            const SizedBox(height: AppSpacing.lg),
          ],
          ServiceBanner(
            state: service,
            unavailableCarriers: unavailable,
            onRetry: context.read<ServiceInfoCubit>().load,
          ),
          if (service.status == ServiceInfoStatus.failed ||
              unavailable.isNotEmpty ||
              (info != null && !info.trackingConfigured))
            const SizedBox(height: AppSpacing.md),
          FileDropZone(
            hovering: context.read<BrowserServices>().dropTarget.hovering,
            onPick: onPick,
            onTakePhoto: desktop ? null : onTakePhoto,
            compact: !imports.isEmpty,
            readingCount: imports.readingCount,
          ),
          const SizedBox(height: AppSpacing.md),
          TypedNumberBar(onSubmit: onTyped),
          ImportNoticesPanel(
            key: noticesKey,
            notices: imports.notices,
            maxFileMb: maxFileMb,
            onDismiss:
                () => context.read<BillImportBloc>().add(
                  const ImportNoticesDismissed(),
                ),
          ),
          if (middleAd case final ad?) ...[
            const SizedBox(height: AppSpacing.xl),
            zoneRow(ad, SiteLayout.rowAdWidth),
          ],
        ];
        final bills = <Widget>[
          if (imports.sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.sectionBills,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            SmoothSize(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final source in imports.sources)
                    Padding(
                      key: keyOfSource(source.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Reveal(
                        child: SourceCard(
                          source: source,
                          maxFileMb: maxFileMb,
                          summary: StatusSummary.of(
                            rows.where((row) => row.source.id == source.id),
                          ),
                          onRemove: () {
                            context.read<BillImportBloc>().add(
                              BillSourceRemoved(source.id),
                            );
                            context.read<ResultsFilterCubit>().sourceRemoved(
                              source.id,
                            );
                          },
                          mappingPanel:
                              source.kind == SourceKind.excel
                                  ? ExcelMappingPanel(
                                    source: source,
                                    onSheetSelected:
                                        (index) =>
                                            context.read<BillImportBloc>().add(
                                              ExcelSheetSelected(
                                                source.id,
                                                index,
                                              ),
                                            ),
                                    onMappingChanged:
                                        (mapping) =>
                                            context.read<BillImportBloc>().add(
                                              ExcelMappingChanged(
                                                source.id,
                                                mapping,
                                              ),
                                            ),
                                  )
                                  : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Reveal(
              delay: const Duration(milliseconds: 90),
              child: CheckActionsBar(
                progressKey: progressKey,
                checkCount: checkableCount,
                meteredCount: meteredKeys.length,
                retryCount: retryKeys.length,
                waitingCount: tracking.waitingKeys.length,
                trackingEnabled: configured,
                progress: tracking.progress,
                blocking: tracking.blocking,
                quota: quota,
                exporting: exporting,
                canExport: imports.sources.isNotEmpty && !imports.isReading,
                onCheck:
                    () => context.read<TrackingCheckBloc>().add(
                      TrackingCheckRequested(
                        keys: checkKeys,
                        batchSize: batchSize,
                      ),
                    ),
                onCheckMetered:
                    () => context.read<TrackingCheckBloc>().add(
                      TrackingCheckRequested(
                        keys:
                            recheckDays > 0
                                ? meteredKeys
                                : meteredKeys.take(meteredAvailable).toList(),
                        batchSize: batchSize,
                        stopOnQuota: recheckDays == 0,
                      ),
                    ),
                onRetry:
                    () => context.read<TrackingCheckBloc>().add(
                      TrackingCheckRequested(
                        keys: retryKeys,
                        batchSize: batchSize,
                      ),
                    ),
                onExport:
                    () => context.read<ExportCubit>().export(
                      sources: imports.sources,
                      rows: rows,
                      labels: exportLabelsFor(l10n),
                    ),
                onClear: onClear,
                onSignIn: () => onOpenAccount(topUp: false),
                onTopUp: () => onOpenAccount(topUp: true),
                paidOnly: info?.site.paidOnly ?? false,
                freeRecheckDays: info?.site.freeRecheckDays ?? 0,
                recheckFree: recheckDays > 0,
              ),
            ),
          ],
        ];
        final results = <Widget>[
          if (rows.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Reveal(
              delay: const Duration(milliseconds: 180),
              child: ResultsToolbar(
                key: resultsKey,
                filter: filter,
                summary: StatusSummary.of(counted),
                sources: imports.sources,
                carriers: {for (final row in rows) row.carrier},
                onSearch: context.read<ResultsFilterCubit>().search,
                onSourceSelected:
                    context.read<ResultsFilterCubit>().selectSource,
                onCarrierSelected:
                    context.read<ResultsFilterCubit>().selectCarrier,
                onGroupSelected: context.read<ResultsFilterCubit>().selectGroup,
                onViewSelected: context.read<ResultsFilterCubit>().selectView,
              ),
            ),
          ] else if (imports.sources.isNotEmpty && !imports.isReading) ...[
            const SizedBox(height: AppSpacing.lg),
            Reveal(
              child: EmptyState(
                icon: Icons.search_off,
                title: l10n.noEntriesTitle,
                body: l10n.noEntriesBody,
              ),
            ),
          ],
        ];

        final groups = _resultGroups(visible, counted, imports.sources, filter);
        final order = _orderOf(rows, filter);
        motion.show(
          {
            for (final group in groups)
              group.id: [for (final row in group.page.items) row.entry.id],
          },
          known: {for (final row in rows) row.entry.id},
          still: AppMotion.still(context),
        );
        final compact = SiteLayout.isCompact(context);
        final severalBills = imports.sources.length > 1;
        Widget pageBar(_ResultGroup group, {required bool foot}) => PageBar(
          index: group.page.index,
          count: group.page.count,
          rangeLabel: l10n.pageRange(
            formats.number(group.page.from),
            formats.number(group.page.to),
            formats.number(group.page.total),
          ),
          previousLabel: l10n.pagePrevious,
          nextLabel: l10n.pageNext,
          pageLabel: l10n.pageNumber,
          layout: switch ((foot, desktop, compact)) {
            (true, _, true) => PageBarLayout.centered,
            (false, true, _) when group.source != null => PageBarLayout.inline,
            (false, false, _) => PageBarLayout.stepper,
            _ => PageBarLayout.spread,
          },
          onPage: (page) => onPage(group.id, page, scroll: foot),
        );
        Widget rowOf(
          ResultRow row, {
          required int index,
          required bool showSource,
        }) => ListMotionItem(
          key: ValueKey(row.entry.id),
          motion: motion,
          id: row.entry.id,
          child: _Bordered(
            child:
                desktop
                    ? ResultTableRow(
                      row: row,
                      order: order[row.entry.id] ?? 0,
                      showSource: showSource,
                      formats: formats,
                      onTap: () => onShowDetail(row.entry.id),
                      onOpenCarrier: () => onOpenCarrier(row),
                      onCheckInSite: checkInSite(row),
                      onChooseCarrier: chooseCarrier(row),
                      changeDelay: AppMotion.stepOf(
                        index,
                        AppMotion.statusStep,
                      ),
                    )
                    : ResultListTile(
                      row: row,
                      order: order[row.entry.id] ?? 0,
                      showSource: showSource,
                      formats: formats,
                      onTap: () => onShowDetail(row.entry.id),
                      onChooseCarrier: chooseCarrier(row),
                      changeDelay: AppMotion.stepOf(
                        index,
                        AppMotion.statusStep,
                      ),
                    ),
          ),
        );
        List<Widget> groupSlivers(_ResultGroup group, {required bool first}) {
          final source = group.source;
          final split = group.page.isSplit;
          final headerRows = desktop ? 1 : 0;
          return [
            SliverPadding(
              padding: padding,
              sliver: SliverToBoxAdapter(
                child: KeyedSubtree(
                  key: keyOfGroup(group.id),
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: first ? AppSpacing.lg : AppSpacing.xl,
                      bottom:
                          source == null && split && desktop
                              ? AppSpacing.sm
                              : 0,
                    ),
                    child:
                        source == null
                            ? split
                                ? pageBar(group, foot: false)
                                : null
                            : Reveal(
                              child: SourceGroupHeader(
                                leading: SourceBadge(source: source, width: 32),
                                title: l10n.sourceTitle(source),
                                subtitle: l10n.sourceKindLabel(source),
                                wide: desktop,
                                counts:
                                    severalBills
                                        ? StatusCounts(summary: group.summary)
                                        : null,
                                pager:
                                    split ? pageBar(group, foot: false) : null,
                              ),
                            ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: padding,
              sliver: DecoratedSliver(
                decoration: BoxDecoration(
                  color:
                      motion.isEntering(
                            group.page.items.map((row) => row.entry.id),
                          )
                          ? null
                          : AppColors.surface,
                ),
                sliver: SliverList.builder(
                  itemCount: headerRows + group.page.items.length,
                  findChildIndexCallback: (key) {
                    final index = group.page.items.indexWhere(
                      (row) => ValueKey(row.entry.id) == key,
                    );
                    return index < 0 ? null : index + headerRows;
                  },
                  itemBuilder:
                      (context, index) =>
                          index < headerRows
                              ? ClipRRect(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(
                                    source == null ? AppRadius.medium : 0,
                                  ),
                                ),
                                child: _Bordered(
                                  child: ResultsTableHeader(
                                    showSource: source == null,
                                  ),
                                ),
                              )
                              : rowOf(
                                group.page.items[index - headerRows],
                                index: index - headerRows,
                                showSource: source == null,
                              ),
                ),
              ),
            ),
            if (split)
              SliverPadding(
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: _TableFoot(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: pageBar(group, foot: true),
                    ),
                  ),
                ),
              ),
          ];
        }

        return CustomScrollView(
          controller: scrollController,
          slivers: [
            for (final (name, children) in [
              ('top', top),
              ('bills', bills),
              ('results', results),
            ])
              SliverPadding(
                key: ValueKey(name),
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            if (rows.isNotEmpty && visible.isEmpty)
              SliverPadding(
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: Reveal(
                    duration: AppMotion.quick,
                    child: EmptyState(
                      icon: Icons.filter_alt_off_outlined,
                      title: l10n.noResultsForFilter,
                      body: l10n.resultsCount(0),
                      action: TextButton(
                        onPressed:
                            context.read<ResultsFilterCubit>().clearFilters,
                        child: Text(l10n.clearFilters),
                      ),
                    ),
                  ),
                ),
              ),
            for (final (index, group) in groups.indexed)
              ...groupSlivers(group, first: index == 0),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.xxl * 2),
                  for (final ad in footerAds)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        side,
                        0,
                        side,
                        AppSpacing.xxl,
                      ),
                      child: zoneRow(ad, SiteLayout.inlineAdWidth),
                    ),
                  const Spacer(),
                  footer,
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static Map<String, int> _orderOf(List<ResultRow> rows, ResultsFilter filter) {
    final order = <String, int>{};
    final counts = <String, int>{};
    for (final row in rows) {
      order[row.entry.id] = counts.update(
        filter.groupOf(row),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return order;
  }

  static List<_ResultGroup> _resultGroups(
    List<ResultRow> visible,
    List<ResultRow> counted,
    List<BillSource> sources,
    ResultsFilter filter,
  ) {
    if (visible.isEmpty) {
      return const [];
    }
    if (filter.view == ResultsView.combined) {
      const id = ResultsFilter.combinedGroup;
      return [
        _ResultGroup(
          id: id,
          source: null,
          summary: StatusSummary.of(counted),
          page: ResultPage.of(visible, filter.pageOf(id)),
        ),
      ];
    }
    Map<String, List<ResultRow>> bySource(List<ResultRow> rows) {
      final groups = <String, List<ResultRow>>{};
      for (final row in rows) {
        groups.putIfAbsent(row.source.id, () => []).add(row);
      }
      return groups;
    }

    final shown = bySource(visible);
    final all = bySource(counted);
    return [
      for (final source in sources)
        if (shown[source.id] case final rows?)
          _ResultGroup(
            id: source.id,
            source: source,
            summary: StatusSummary.of(all[source.id] ?? rows),
            page: ResultPage.of(rows, filter.pageOf(source.id)),
          ),
    ];
  }
}

class _ResultGroup {
  const _ResultGroup({
    required this.id,
    required this.source,
    required this.summary,
    required this.page,
  });

  final String id;
  final BillSource? source;
  final StatusSummary summary;
  final ResultPage<ResultRow> page;
}

class _Bordered extends StatelessWidget {
  const _Bordered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border.symmetric(vertical: BorderSide(color: AppColors.border)),
    ),
    child: child,
  );
}

class _TableFoot extends StatelessWidget {
  const _TableFoot({required this.child});

  static const _side = BorderSide(color: AppColors.border);

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(left: _side, right: _side, bottom: _side),
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.medium),
      ),
    ),
    child: child,
  );
}

CheckOption _checkOptionOf(
  ResultRow row,
  ServiceInfo? info,
  int meteredAvailable,
  int recheckDays,
) {
  final key = row.key;
  if (info == null || key == null) {
    return CheckOption.checkAll;
  }
  final option = info.optionFor(
    key.carrier,
    meteredAvailable: meteredAvailable,
  );
  return recheckDays > 0 && option == CheckOption.inSiteUsedUp
      ? CheckOption.inSite
      : option;
}

int _recheckDaysFor(ServiceInfo? info, QuotaInfo? quota) {
  final site = info?.site;
  final account = quota?.account;
  if (site == null || site.freeRecheckDays <= 0 || account == null) {
    return 0;
  }
  return account.signedIn && account.freeRechecks > 0
      ? site.freeRecheckDays
      : 0;
}

class _LiveDetail extends StatelessWidget {
  const _LiveDetail({
    required this.entryId,
    required this.onClose,
    required this.onOpen,
    required this.onCopy,
    required this.onCheckInSite,
    required this.onChooseCarrier,
    required this.onEdit,
    required this.onRemove,
  });

  final String entryId;
  final VoidCallback onClose;
  final ValueChanged<Uri> onOpen;
  final ValueChanged<String> onCopy;
  final ValueChanged<TrackingKey> onCheckInSite;
  final Future<void> Function(String entryId, Carrier carrier) onChooseCarrier;
  final ValueChanged<ResultRow> onEdit;
  final ValueChanged<ResultRow> onRemove;

  @override
  Widget build(BuildContext context) {
    final imports = context.watch<BillImportBloc>().state;
    final tracking = context.watch<TrackingCheckBloc>().state;
    final info = context.watch<ServiceInfoCubit>().state.info;
    final language = context.watch<LanguageCubit>().state;
    final row =
        buildResultRows(
          imports,
          tracking,
        ).where((row) => row.entry.id == entryId).firstOrNull;
    if (row == null) {
      return const SizedBox.shrink();
    }
    final quota =
        (info?.trackingConfigured ?? false)
            ? tracking.quota ?? info?.quota
            : null;
    final meteredAvailable = quota?.meteredAvailable ?? 0;
    final recheckDays = _recheckDaysFor(info, quota);
    final key = row.key;
    return ParcelDetailView(
      row: row,
      formats: AppFormats(language),
      checkOption: _checkOptionOf(row, info, meteredAvailable, recheckDays),
      meteredAvailable: meteredAvailable,
      usingCredits: quota?.usingCredits ?? false,
      freeMeteredOff: quota?.freeMeteredOff ?? false,
      paidOnly: info?.site.paidOnly ?? false,
      recheckDays: recheckDays,
      onCheckInSite:
          key == null || tracking.isRunning ? null : () => onCheckInSite(key),
      onClose: onClose,
      onOpen: onOpen,
      onCopy: () => onCopy(row.entry.trackingNumber),
      onChooseCarrier:
          tracking.isRunning
              ? null
              : (carrier) => onChooseCarrier(row.entry.id, carrier),
      onEdit: () => onEdit(row),
      onRemove: () => onRemove(row),
    );
  }
}
