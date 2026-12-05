import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:revelation/features/primary_sources/application/services/description_content_service.dart';
import 'package:revelation/features/primary_sources/presentation/bloc/primary_source_description_cubit.dart';
import 'package:revelation/features/primary_sources/presentation/bloc/primary_source_description_state.dart';
import 'package:revelation/features/primary_sources/presentation/widgets/primary_source_description_panel.dart';
import 'package:revelation/infra/db/common/db_common.dart' show GreekWord;
import 'package:revelation/infra/db/data_sources/description_data_source.dart';
import 'package:revelation/infra/db/localized/db_localized.dart' show GreekDesc;
import 'package:revelation/l10n/app_localizations.dart';
import 'package:revelation/shared/models/page.dart' as manuscript;
import 'package:revelation/shared/models/page_word.dart';
import 'package:revelation/shared/models/primary_source.dart';
import 'package:revelation/shared/models/verse.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('word arrows read the correction in its verse position', (
    tester,
  ) async {
    final page = manuscript.Page(
      name: '325v',
      content: '',
      image: '',
      words: [
        for (final text in ['ΓΗΣ', 'ΑΓΑΠΩΝΤΙ', 'ΕΚ', 'ΤΩ']) PageWord(text, []),
        PageWord('ΒΑΣΙΛΕΙΑ̅', [], sn: 932),
        PageWord('ΪΕΡΕΙΣ', [], sn: 2409),
        PageWord('ϗ', [], sn: 2532),
      ],
      verses: const [
        Verse(
          chapterNumber: 1,
          verseNumber: 5,
          labelPosition: Offset.zero,
          wordIndexes: [0, 3, 1],
        ),
        Verse(
          chapterNumber: 1,
          verseNumber: 6,
          labelPosition: Offset.zero,
          wordIndexes: [4, 6, 5],
        ),
      ],
    );
    final source = PrimarySource(
      id: 'U001',
      title: 'Sinaiticus',
      date: '',
      content: '',
      quantity: 1,
      material: '',
      textStyle: '',
      found: '',
      classification: '',
      currentLocation: '',
      preview: '',
      maxScale: 20,
      isMonochrome: false,
      pages: [page],
      attributes: null,
      permissionsReceived: true,
    );
    final cubit = PrimarySourceDescriptionCubit(
      descriptionService: DescriptionContentService(
        dataSource: _ManuscriptDataSource(),
      ),
    );
    addTearDown(cubit.close);
    final tooltipKey = GlobalKey<TooltipState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body:
              BlocBuilder<
                PrimarySourceDescriptionCubit,
                PrimarySourceDescriptionState
              >(
                bloc: cubit,
                builder: (context, state) {
                  final loc = AppLocalizations.of(context)!;
                  return PrimarySourceDescriptionPanel(
                    descriptionContent: state.content,
                    currentDescriptionType: state.currentType,
                    currentDescriptionNumber: state.currentNumber,
                    onGreekStrongTap: (_, _) {},
                    onGreekStrongPickerTap: (_, _) {},
                    onWordTap: (_, _, _, _) {},
                    showStrongInfoIcon: false,
                    canNavigate: true,
                    enableSwipeNavigation: false,
                    referenceTooltipKey: tooltipKey,
                    onNavigateBackward: () => cubit.navigateSelection(
                      loc,
                      forward: false,
                      source: source,
                      selectedPage: page,
                    ),
                    onNavigateForward: () => cubit.navigateSelection(
                      loc,
                      forward: true,
                      source: source,
                      selectedPage: page,
                    ),
                    onHorizontalDragEnd: (_) {},
                  );
                },
              ),
        ),
      ),
    );
    final loc = AppLocalizations.of(
      tester.element(find.byType(PrimarySourceDescriptionPanel)),
    )!;
    expect(
      cubit.showInfoForWord(
        wordIndex: 0,
        localizations: loc,
        source: source,
        selectedPage: page,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    final forward = find.byKey(const Key('description_nav_forward'));
    final back = find.byKey(const Key('description_nav_back'));
    for (final (button, index) in [
      (forward, 3),
      (forward, 1),
      (back, 3),
      (back, 0),
      (back, 5),
      (forward, 0),
    ]) {
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(cubit.state.currentNumber, index);
    }

    expect(
      cubit.showInfoForWord(
        wordIndex: 4,
        localizations: loc,
        source: source,
        selectedPage: page,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    await tester.tap(forward);
    await tester.pumpAndSettle();
    expect(cubit.state.currentNumber, 6);
    expect(cubit.state.content, contains('## ϗ'));
    expect(cubit.state.content, contains('[2532](strong:G2532)'));
    expect(cubit.state.content, contains('**kai**'));
  });
}

class _ManuscriptDataSource implements DescriptionDataSource {
  @override
  bool get isInitialized => true;

  @override
  String get languageCode => 'en';

  @override
  List<GreekWord> get greekWords => const [];

  @override
  List<GreekDesc> get greekDescs => const [];
}
