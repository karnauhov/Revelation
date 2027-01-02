import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:revelation/features/primary_sources/application/services/description_content_service.dart';
import 'package:revelation/features/primary_sources/application/services/nomina_sacra_pronunciation_service.dart';
import 'package:revelation/features/primary_sources/presentation/bloc/image_preview_controller.dart';
import 'package:revelation/features/primary_sources/presentation/widgets/image_preview.dart';
import 'package:revelation/features/primary_sources/presentation/widgets/image_preview_painters.dart';
import 'package:revelation/features/primary_sources/presentation/widgets/primary_source_description_panel.dart';
import 'package:revelation/infra/db/data_sources/description_data_source.dart';
import 'package:revelation/l10n/app_localizations.dart';
import 'package:revelation/shared/models/description_kind.dart';
import 'package:revelation/shared/models/page_rect.dart';
import 'package:revelation/shared/models/page_word.dart';

class _EnglishSource implements DescriptionDataSource {
  @override
  bool get isInitialized => true;
  @override
  String get languageCode => 'en';
  @override
  List<Never> get greekWords => const [];
  @override
  List<Never> get greekDescs => const [];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => NominaSacraPronunciationService.loadDefaultConfig());

  for (final (sn, manuscript, reading, split) in [
    (2424, 'ΙΗ', 'Ἰησοῦ', false),
    (5547, 'ΧΡ', 'Χριστοῦ', false),
    (3498, 'ΝΕΚΡΩ\u0305', 'ΝΕΚΡΩΝ', false),
    (2254, 'ΗΜΙ\u0305', 'ΗΜΙΝ', false),
    (3841, 'ΠΑ\u0305ΤΟΚΡΑΤΩΡ', 'ΠΑΝΤΟΚΡΑΤΩΡ', true),
    (5083, 'ΤΗΡΟΥ\u0305ΤΕΣ', 'ΤΗΡΟΥΝΤΕΣ', true),
    (3588, 'ΤΗ\u0305', 'ΤΗΝ', false),
    (2033, 'Ζ\u0305', 'ἑπτά', false),
  ]) {
    testWidgets('$manuscript keeps its overline and reads the expanded form', (
      tester,
    ) async {
      final service = DescriptionContentService(dataSource: _EnglishSource());
      final word = PageWord(
        manuscript,
        [PageRect(.84, .1, .9, .15), if (split) PageRect(.1, .16, .45, .21)],
        sn: sn,
        snPronounce: sn == 2424 || sn == 5547,
        notExist: sn == 2254 ? const [2] : const [],
      );
      final expanded = service.buildSharedWordSupplementContent(
        lookupAppLocalizations(const Locale('en')),
        [PageWord(reading, const [], sn: sn)],
      )!;
      final details = service.buildSharedWordSupplementContent(
        lookupAppLocalizations(const Locale('en')),
        [word],
      )!;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PrimarySourceDescriptionPanel(
              descriptionContent:
                  '## ${service.formatWordText(word)}\n\n${details.markdown}',
              currentDescriptionType: DescriptionKind.word,
              onGreekStrongTap: (_, _) {},
              onGreekStrongPickerTap: (_, _) {},
              onWordTap: (_, _, _, _) {},
              showStrongInfoIcon: false,
              canNavigate: false,
              enableSwipeNavigation: false,
              referenceTooltipKey: GlobalKey<TooltipState>(),
              onNavigateBackward: () {},
              onNavigateForward: () {},
              onHorizontalDragEnd: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('\u0305', findRichText: true), findsWidgets);
      expect(details.markdown, expanded.markdown);
      if (sn == 3841) {
        expect(
          find.textContaining('pantokrator', findRichText: true),
          findsWidgets,
        );
      }
      expect(find.textContaining('$sn', findRichText: true), findsWidgets);
    });
  }

  testWidgets(
    'a verse link opens a text-only word without highlighting other occurrences',
    (tester) async {
      final controller = ImagePreviewController(20);
      addTearDown(controller.dispose);
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.white, BlendMode.src);
      final picture = recorder.endRecording();
      final raster = picture.toImageSync(160, 120);
      picture.dispose();
      addTearDown(raster.dispose);
      final png = await tester.runAsync(
        () => raster.toByteData(format: ui.ImageByteFormat.png),
      );
      final imageData = png!.buffer.asUint8List();

      final mapped = PageWord('ΑΥΤΟΥ', [PageRect(0.1, 0.1, 0.2, 0.2)], sn: 846);
      final fragment = PageWord('ΑΥ', [], sn: 846);
      final correction = PageWord('Σ', [PageRect(0.16, 0.12, 0.19, 0.16)]);
      var selectedIndex = 0;
      final referenceKey = GlobalKey<TooltipState>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => Row(
                children: [
                  Expanded(
                    child: ImagePreview(
                      imageData: imageData,
                      imageName: '197r',
                      controller: controller,
                      decodeImage: (_) async => raster.clone(),
                      pipetteMode: false,
                      selectAreaMode: false,
                      isNegative: false,
                      isMonochrome: false,
                      brightness: 0,
                      contrast: 100,
                      replaceRegion: null,
                      colorToReplace: Colors.white,
                      newColor: Colors.white,
                      tolerance: 0,
                      showWordSeparators: false,
                      showStrongNumbers: false,
                      showVerseNumbers: false,
                      words: [mapped, fragment, correction],
                      verses: const [],
                      currentDescriptionType: DescriptionKind.word,
                      currentDescriptionNumber: selectedIndex,
                      selectedVerseIndex: null,
                      onFinishSelectAreaMode: (_) {},
                      onFinishPipetteMode: (_) {},
                      onWordTap: (i) => update(() => selectedIndex = i),
                      onStrongNumberTap: (_) {},
                      onVerseTap: (_) {},
                      onRestorePositionAndScale: () {},
                    ),
                  ),
                  Expanded(
                    child: PrimarySourceDescriptionPanel(
                      descriptionContent: switch (selectedIndex) {
                        0 => '[ΑΥ](word:U004:197r:1)',
                        1 => '## ΑΥ\n\nG846',
                        _ => '## Σ',
                      },
                      currentDescriptionType: selectedIndex == 0
                          ? DescriptionKind.verse
                          : DescriptionKind.word,
                      onGreekStrongTap: (_, _) {},
                      onGreekStrongPickerTap: (_, _) {},
                      onWordTap: (source, page, index, _) {
                        expect(source, 'U004');
                        expect(page, '197r');
                        update(() => selectedIndex = index!);
                      },
                      showStrongInfoIcon: false,
                      canNavigate: false,
                      enableSwipeNavigation: false,
                      referenceTooltipKey: referenceKey,
                      onNavigateBackward: () {},
                      onNavigateForward: () {},
                      onHorizontalDragEnd: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final overlays = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            (w.painter is RelativeRectsPainter ||
                w.painter is RelativeRectsDashedPainter),
      );
      expect(overlays, findsNWidgets(2));
      await tester.tap(find.text('ΑΥ'));
      await tester.pumpAndSettle();
      expect(selectedIndex, 1);
      expect(find.text('G846'), findsOneWidget);
      expect(overlays, findsNothing);
      expect(find.byType(RawImage), findsOneWidget);

      final viewport = tester.getRect(find.byType(InteractiveViewer));
      final image = tester.renderObject<RenderBox>(find.byType(RawImage));
      const correctionCenter = Offset(28, 17);
      Offset correctionPoint() => image.localToGlobal(correctionCenter);
      // The viewer fills the taller dimension. In portrait the correction
      // can start outside the visible part of the image, in the text pane.
      if (!viewport.contains(correctionPoint())) {
        final shift = viewport.center - correctionPoint();
        controller.setTransformParams(
          shift.dx < 0 ? shift.dx : 0,
          shift.dy < 0 ? shift.dy : 0,
          controller.minScale,
        );
        await tester.pumpAndSettle();
      }
      expect(viewport.contains(correctionPoint()), isTrue);
      await tester.tapAt(correctionPoint());
      await tester.pumpAndSettle();
      expect(selectedIndex, 2);
      expect(find.text('Σ'), findsOneWidget);
      expect(overlays, findsOneWidget);
    },
  );
}
