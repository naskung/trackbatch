import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/app/app_dependencies.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/l10n/language_cubit.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/export/bloc/export_cubit.dart';
import 'package:trackbatch/features/results/bloc/results_filter_cubit.dart';
import 'package:trackbatch/features/site/bloc/chat_cubit.dart';
import 'package:trackbatch/features/site/data/chat_repository.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';
import 'package:trackbatch/features/track_page/track_page.dart';
import 'package:trackbatch/features/tracking/bloc/service_info_cubit.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_bloc.dart';

class TrackBatchApp extends StatelessWidget {
  const TrackBatchApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final browser = dependencies.browser;
    final repository = dependencies.trackingRepository;
    return RepositoryProvider<BrowserServices>.value(
      value: browser,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => LanguageCubit(browser.languagePreference),
          ),
          BlocProvider(create: (_) => ServiceInfoCubit(repository)..load()),
          BlocProvider(
            create: (_) => BillImportBloc(reader: dependencies.fileReader),
          ),
          BlocProvider(
            create: (_) => TrackingCheckBloc(repository: repository),
          ),
          BlocProvider(create: (_) => ResultsFilterCubit()),
          BlocProvider(create: (_) => ExportCubit(saver: browser.fileSaver)),
          BlocProvider(
            create:
                (_) => ChatCubit(
                  dependencies.chatRepository ?? const _NoChatRepository(),
                ),
          ),
        ],
        child: BlocBuilder<LanguageCubit, AppLanguage>(
          builder:
              (context, language) => MaterialApp(
                debugShowCheckedModeBanner: false,
                onGenerateTitle: (context) => context.l10n.appTitle,
                theme: AppTheme.light(),
                locale: language.locale,
                supportedLocales: [
                  for (final option in AppLanguage.values) option.locale,
                ],
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder:
                    (context, child) => _MotionScope(
                      preference: browser.motionPreference,
                      child: child ?? const SizedBox.shrink(),
                    ),
                home: TrackPage(
                  maxFileMb: dependencies.maxFileMb,
                  presence: dependencies.presence?.stats,
                  onConsentSaved: dependencies.presence?.ping,
                ),
              ),
        ),
      ),
    );
  }
}

class _MotionScope extends StatelessWidget {
  const _MotionScope({required this.preference, required this.child});

  final MotionPreference preference;
  final Widget child;

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: preference.changes,
    builder: (context, snapshot) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(
          disableAnimations:
              media.disableAnimations || (snapshot.data ?? preference.reduced),
        ),
        child: child,
      );
    },
  );
}

class _NoChatRepository implements ChatRepository {
  const _NoChatRepository();

  @override
  Future<ChatPage> messages({required int after}) async =>
      const ChatPage(active: false);

  @override
  Future<ChatMessage> send(String body) async =>
      throw const ChatSendException(ChatSendError.closed);
}
