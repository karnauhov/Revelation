import 'dart:async';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:revelation/app/di/app_di.dart';
import 'package:revelation/app/router/app_router.dart';
import 'package:revelation/app/startup/screens/app_startup_screen.dart';
import 'package:revelation/core/errors/app_failure.dart';
import 'package:revelation/core/errors/app_result.dart';
import 'package:revelation/features/settings/data/repositories/settings_repository.dart';
import 'package:revelation/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:revelation/features/settings/presentation/screens/settings_screen.dart';
import 'package:revelation/features/topics/data/models/topic_info.dart';
import 'package:revelation/features/topics/data/repositories/topics_repository.dart';
import 'package:revelation/features/topics/presentation/bloc/topics_catalog_cubit.dart';
import 'package:revelation/features/topics/presentation/screens/topic_screen.dart';
import 'package:revelation/features/topics/presentation/widgets/topic_list.dart';
import 'package:revelation/infra/db/common/db_common.dart';
import 'package:revelation/infra/db/data_sources/topics_data_source.dart';
import 'package:revelation/infra/db/localized/db_localized.dart';
import 'package:revelation/infra/db/runtime/gateways/articles_database_gateway.dart';
import 'package:revelation/l10n/app_localizations.dart';
import 'package:revelation/main.dart' as app;
import 'package:revelation/shared/models/app_settings.dart';
import 'package:revelation/shared/ui/markdown/revelation_markdown_image_view.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'smoke_test_harness.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cold settings preserves focus through startup on four locales', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.defaultRouteNameTestValue = '/settings';
    addTearDown(dispatcher.clearDefaultRouteNameTestValue);
    final results = <String>[];
    var activeLanguage = '';
    var stage = 'initialization';
    try {
      for (final language in ['en', 'es', 'uk', 'ru']) {
        activeLanguage = language;
        stage = 'configure startup';
        await GetIt.I.reset();
        final talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
        AppDi.registerCore(talker: talker);
        final settings = SettingsCubit(
          _FakeSettingsRepository(
            initialSettings: AppSettings(
              selectedLanguage: language,
              selectedTheme: 'manuscript',
              selectedFontSize: 'medium',
              soundEnabled: false,
            ),
          ),
        );
        await settings.loadSettings();
        final startup = Completer<SettingsCubit>();
        await app.startApp(
          talker,
          initializeSettingsCubit: (_) => startup.future,
        );
        stage = 'render splash';
        await tester.pump();
        expect(find.byType(AppStartupScreen), findsOneWidget);
        final materialAppState = tester.state(find.byType(MaterialApp));
        stage = 'capture semantics owner';
        final owner = tester.binding.renderViews.single.owner!.semanticsOwner!;
        var focusEvents = 0;
        void focusDuringSemantics() {
          focusEvents++;
          tester.binding.handleViewFocusChanged(
            ViewFocusEvent(
              viewId: tester.view.viewId,
              state: ViewFocusState.focused,
              direction: ViewFocusDirection.forward,
            ),
          );
        }

        owner.addListener(focusDuringSemantics);
        try {
          stage = 'complete startup';
          startup.complete(settings);
          await pumpAndSettleSmoke(tester);
          stage = 'verify startup';
          expect(tester.takeException(), isNull);
          expect(focusEvents, greaterThan(0));
          expect(
            tester.state(find.byType(MaterialApp)),
            same(materialAppState),
          );
          expect(find.byType(SettingsScreen), findsOneWidget);
          expect(
            AppRouter().router.routeInformationProvider.value.uri.path,
            '/settings',
          );
          // Release builds omit key debug names used by the simulator fallback.
          await tester.sendKeyEvent(
            LogicalKeyboardKey.tab,
            physicalKey: PhysicalKeyboardKey.tab,
          );
          await tester.pump();
          stage = 'verify keyboard focus';
          final focused = FocusManager.instance.primaryFocus;
          expect(focused, isNotNull);
          expect(focused!.context!.findRenderObject()!.attached, isTrue);
          expect(tester.takeException(), isNull);
          final l10n = AppLocalizations.of(
            tester.element(find.byType(SettingsScreen)),
          )!;
          stage = 'open language dialog';
          await tester.tap(find.widgetWithText(ListTile, l10n.language));
          final dialog = find.byType(AlertDialog);
          // Wait for this route, not unrelated keyboard focus frames. A cold
          // software-rendered Android emulator can take over 8s for one frame.
          const dialogTimeout = Duration(seconds: 30);
          await pumpUntilSmoke(
            tester,
            isReady: () =>
                dialog.evaluate().length == 1 &&
                ModalRoute.of(tester.element(dialog))!.animation!.isCompleted,
            reason: 'language dialog opened ($language)',
            timeout: dialogTimeout,
          );
          expect(
            find.descendant(of: dialog, matching: find.text(l10n.language)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: dialog, matching: find.byIcon(Icons.check)),
            findsOneWidget,
          );
          stage = 'close language dialog';
          await tester.tap(find.widgetWithText(TextButton, l10n.close));
          await pumpUntilSmoke(
            tester,
            isReady: () => dialog.evaluate().isEmpty,
            reason: 'language dialog closed ($language)',
            timeout: dialogTimeout,
          );
          expect(settings.state.settings.selectedLanguage, language);
          results.add(language);
        } finally {
          owner.removeListener(focusDuringSemantics);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      }
      binding.reportData = {
        'coldSettingsFocusLocales': results,
        'focusDuringSemantics': true,
        'materialAppStatePreserved': true,
      };
    } catch (error, stackTrace) {
      binding.reportData = {
        'failedLanguage': activeLanguage,
        'failedStage': stage,
        'error': error.toString(),
        'stack': stackTrace.toString(),
        'completedLocales': results,
      };
      rethrow;
    } finally {
      semantics.dispose();
      await GetIt.I.reset();
    }
  });

  testWidgets('Settings language change propagates to topics catalog', (
    tester,
  ) async {
    final settingsCubit = SettingsCubit(
      _FakeSettingsRepository(
        initialSettings: AppSettings(
          selectedLanguage: 'en',
          selectedTheme: 'manuscript',
          selectedFontSize: 'medium',
          soundEnabled: true,
        ),
      ),
    );
    addTearDown(settingsCubit.close);
    await settingsCubit.loadSettings();

    final topicsRepository = _FakeTopicsRepository(
      topicsByLanguage: <String, AppResult<List<TopicInfo>>>{
        'en': AppSuccess<List<TopicInfo>>(<TopicInfo>[
          TopicInfo(
            name: 'Topic EN',
            idIcon: '',
            description: 'Description EN',
            route: 'topic-en',
          ),
        ]),
        'ru': AppSuccess<List<TopicInfo>>(<TopicInfo>[
          TopicInfo(
            name: 'Topic RU',
            idIcon: '',
            description: 'Description RU',
            route: 'topic-ru',
          ),
        ]),
      },
    );
    final topicsCubit = TopicsCatalogCubit(
      topicsRepository: topicsRepository,
      settingsCubit: settingsCubit,
    );
    addTearDown(topicsCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider>[
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<TopicsCatalogCubit>.value(value: topicsCubit),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routes: <String, WidgetBuilder>{
            '/': (_) => const _TopicsHostScreen(),
            '/settings': (_) => const SettingsScreen(),
          },
        ),
      ),
    );
    await pumpAndSettleSmoke(tester);

    expect(find.text('Topic EN'), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-settings')));
    await pumpAndSettleSmoke(tester);

    final settingsContext = tester.element(find.byType(SettingsScreen));
    final l10n = AppLocalizations.of(settingsContext)!;
    await tester.tap(find.text(l10n.language));
    await pumpAndSettleSmoke(tester);
    await tester.tap(find.text('Русский').last);
    await pumpAndSettleSmoke(tester);

    await tester.pageBack();
    await pumpAndSettleSmoke(tester);

    expect(find.text('Topic RU'), findsOneWidget);
    expect(topicsRepository.requestedLanguages, contains('en'));
    expect(topicsRepository.requestedLanguages, contains('ru'));
  });

  for (final (language, title, sources) in const [
    ('en', 'Introduction', 'Primary sources'),
    ('es', 'Introducción', 'Fuentes primarias'),
    ('uk', 'Вступ', 'Першоджерела'),
    ('ru', 'Вступление', 'Первоисточники'),
  ]) {
    testWidgets(
      'Introduction opens collapsed from the catalog and its deep link ($language)',
      (tester) async {
        await GetIt.I.reset();
        final talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
        AppDi.registerCore(talker: talker);
        final settings = SettingsCubit(
          _FakeSettingsRepository(
            initialSettings: AppSettings(
              selectedLanguage: language,
              selectedTheme: 'manuscript',
              selectedFontSize: 'medium',
              soundEnabled: false,
            ),
          ),
        );
        await settings.loadSettings();
        final db = DbManagerArticlesDatabaseGateway();
        final card = find.widgetWithText(ListTile, title);
        final button = find.byKey(const Key('topic_study_deeper_button'));
        final manuscripts = find.descendant(
          of: find.byType(TopicScreen),
          matching: find.text(sources, findRichText: true),
        );
        try {
          await tester.runAsync(() => db.initialize(language));
          await app.startApp(
            talker,
            initializeSettingsCubit: (_) async => settings,
          );
          await tester.pump();
          final router = AppRouter().router;
          router.go('/');
          await pumpUntilSmoke(
            tester,
            isReady: () => card.evaluate().isNotEmpty,
            reason: 'Localized Introduction in the topics catalog',
          );
          await tester.ensureVisible(card);
          await tester.tap(card);
          await pumpUntilSmoke(
            tester,
            isReady: () => button.evaluate().isNotEmpty,
            reason: 'Collapsed opening on the existing Introduction card',
          );
          expect(manuscripts, findsNothing);
          final screen = find.byType(TopicScreen);
          final loadingImages = find.descendant(
            of: screen,
            matching: find.byType(LinearProgressIndicator),
          );
          final illustration = find.descendant(
            of: find.byType(RevelationMarkdownImageView),
            matching: find.byWidgetPredicate(
              (widget) => widget is RawImage && widget.image != null,
            ),
          );
          // The preload banner disappears when the bytes arrive. Wait for
          // the decoded illustration to give the opening its final height.
          await pumpUntilSmoke(
            tester,
            isReady: () =>
                ModalRoute.of(tester.element(button))!.animation!.isCompleted &&
                loadingImages.evaluate().isEmpty &&
                illustration.evaluate().isNotEmpty,
            reason: 'Introduction page and illustration ready ($language)',
            timeout: const Duration(seconds: 30),
          );
          await pumpAndSettleSmoke(tester);
          await tester.ensureVisible(button);
          await tester.pump();
          expect(button.hitTestable(), findsOneWidget);
          // Synthetic taps can go through Android's system navigation bar.
          final padding = MediaQuery.paddingOf(tester.element(screen));
          expect(
            tester.getBottomRight(button).dy,
            lessThanOrEqualTo(
              tester.getBottomRight(screen).dy - padding.bottom,
            ),
            reason: 'The full study button must clear system navigation',
          );
          await tester.tap(button);
          await pumpUntilSmoke(
            tester,
            isReady: () => manuscripts.evaluate().isNotEmpty,
            reason: 'Original manuscript section is expanded',
          );
          expect(find.byType(TopicScreen), findsOneWidget);

          final backTooltip = MaterialLocalizations.of(
            tester.element(button),
          ).backButtonTooltip;
          await tester.tap(find.byTooltip(backTooltip));
          await pumpUntilSmoke(
            tester,
            isReady: () =>
                card.hitTestable().evaluate().isNotEmpty &&
                find
                    .byType(TopicScreen, skipOffstage: false)
                    .evaluate()
                    .isEmpty,
            reason: 'Back removes the study route and restores the catalog',
          );
          unawaited(router.push<void>('/topic?file=topic_1'));
          await pumpUntilSmoke(
            tester,
            isReady: () => button.evaluate().isNotEmpty,
            reason: 'Existing Introduction deep link opens the short reading',
          );
          expect(manuscripts, findsNothing);
          final l10n = AppLocalizations.of(tester.element(button))!;
          expect(l10n.localeName, language);
          expect(find.text(l10n.topic_explore_passage), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await db.closeRuntime();
          await GetIt.I.reset();
        }
      },
    );
  }
}

class _TopicsHostScreen extends StatelessWidget {
  const _TopicsHostScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          IconButton(
            key: const Key('open-settings'),
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
          ),
        ],
      ),
      body: const TopicList(),
    );
  }
}

class _FakeSettingsRepository extends SettingsRepository {
  _FakeSettingsRepository({required this.initialSettings});

  AppSettings initialSettings;

  @override
  Future<AppSettings> getSettings() async => initialSettings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    initialSettings = settings;
  }
}

class _FakeTopicsRepository extends TopicsRepository {
  _FakeTopicsRepository({required this.topicsByLanguage})
    : super(dataSource: _NoopTopicsDataSource());

  final Map<String, AppResult<List<TopicInfo>>> topicsByLanguage;
  final List<String> requestedLanguages = <String>[];

  @override
  Future<AppResult<List<TopicInfo>>> getTopics({
    required String language,
  }) async {
    requestedLanguages.add(language);
    return topicsByLanguage[language] ??
        const AppFailureResult<List<TopicInfo>>(
          AppFailure.notFound('No topics for requested language.'),
        );
  }
}

class _NoopTopicsDataSource implements TopicsDataSource {
  @override
  Future<void> updateLanguage(String language) async {}

  @override
  Future<List<Article>> fetchArticles({bool onlyVisible = true}) async =>
      const <Article>[];

  @override
  Future<String> fetchArticleMarkdown(String route) async => '';

  @override
  Future<Article?> fetchArticleByRoute(String route) async => null;

  @override
  Future<CommonResource?> fetchCommonResource(String key) async => null;
}
