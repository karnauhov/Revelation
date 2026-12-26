@Tags(['widget'])
import 'package:flutter_test/flutter_test.dart';
import 'package:revelation/features/primary_sources/application/services/description_content_service.dart';
import 'package:revelation/features/primary_sources/application/services/manuscript_greek_text_converter.dart';
import 'package:revelation/features/primary_sources/application/services/nomina_sacra_pronunciation_service.dart';
import 'package:revelation/features/primary_sources/application/services/primary_source_reference_service.dart';
import 'package:revelation/features/primary_sources/data/repositories/primary_sources_db_repository.dart';
import 'package:revelation/features/strongs_dictionary/application/services/strongs_dictionary_markdown_tokens.dart';
import 'package:revelation/infra/db/common/db_common.dart' as common_db;
import 'package:revelation/infra/db/data_sources/description_data_source.dart';
import 'package:revelation/infra/db/localized/db_localized.dart'
    as localized_db;
import 'package:revelation/l10n/app_localizations.dart';
import 'package:revelation/shared/models/description_kind.dart';
import 'package:revelation/shared/models/description_request.dart';
import 'package:revelation/shared/models/page.dart' as model;
import 'package:revelation/shared/models/page_word.dart';
import 'package:revelation/shared/models/primary_source.dart';
import 'package:revelation/shared/models/verse.dart';
import 'package:revelation/shared/services/bible_verse_map.dart';

import '../../../../test_harness/test_harness.dart';

void main() {
  late BibleVerseMap verseMap;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    verseMap = await BibleVerseMap.loadFromAssets();
  });

  testWidgets('overlines expand only in attested readings', (tester) async {
    final loc = await _loadLocalizations(tester);
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(isInitialized: true),
    );
    for (final (sn, short, full) in [
      (3498, 'ΝΕΚΡΩ\u0305', 'ΝΕΚΡΩΝ'),
      (2254, 'ΗΜΙ\u0305', 'ΗΜΙΝ'),
      (3588, 'ΝΕΚΡΩ\u0305', 'ΝΕΚΡΩ'),
      (2248, 'ΗΜΙ\u0305', 'ΗΜΙ'),
      (3588, 'ΤΩ\u0305', 'ΤΩΝ'),
      (3588, 'ΤΗ\u0305', 'ΤΗΝ'),
      (5083, 'ΤΗΡΟΥ\u0305ΤΕΣ', 'ΤΗΡΟΥΝΤΕΣ'),
      (5083, 'ΤΗ\u0305', 'ΤΗ'),
      (3588, 'ΤΗΡΟΥ\u0305ΤΕΣ', 'ΤΗΡΟΥΤΕΣ'),
      (266, 'ΑΜΑΡΤΙΩ\u0305', 'ΑΜΑΡΤΙΩΝ'),
      (3841, 'ΠΑ\u0305ΤΟΚΡΑΤΩΡ', 'ΠΑΝΤΟΚΡΑΤΩΡ'),
      (3173, 'ΜΕΓΑΛΗ\u0305', 'ΜΕΓΑΛΗΝ'),
      (3087, 'ΛΥΧΝΙΩ\u0305', 'ΛΥΧΝΙΩΝ'),
      (3087, 'ΛΥΧΝΙΑ\u0305', 'ΛΥΧΝΙΑΝ'),
      (2033, 'Ζ\u0305', 'ἑπτά'),
      (3588, 'Ζ\u0305', 'Ζ'),
      (2033, 'Η\u0305', 'Η'),
      (3087, 'ΤΩ\u0305', 'ΤΩ'),
    ]) {
      final word = PageWord(short, const [], sn: sn);
      expect(service.formatWordText(word), contains('\u0305'));
      final actual = service.buildSharedWordSupplementContent(loc, [word]);
      final expected = service.buildSharedWordSupplementContent(loc, [
        PageWord(full, const [], sn: sn),
      ]);
      expect(actual!.markdown, expected!.markdown, reason: short);
    }
  });

  testWidgets('buildContent returns null when data source not initialized', (
    tester,
  ) async {
    final localizations = await _loadLocalizations(tester);
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(isInitialized: false),
    );

    final content = service.buildContent(
      localizations,
      const StrongDescriptionRequest(strongNumber: 1),
    );

    expect(content, isNull);
  });

  test('getGreekStrongPickerEntries filters invalid entries and caches', () {
    final words = <common_db.GreekWord>[
      const common_db.GreekWord(
        id: 1,
        word: 'Alpha',
        category: '',
        synonyms: '',
        origin: '',
        usage: '',
      ),
      const common_db.GreekWord(
        id: 2717, // forbidden
        word: 'Forbidden',
        category: '',
        synonyms: '',
        origin: '',
        usage: '',
      ),
      const common_db.GreekWord(
        id: 2,
        word: '',
        category: '',
        synonyms: '',
        origin: '',
        usage: '',
      ),
    ];
    final dataSource = _FakeDescriptionDataSource(
      isInitialized: true,
      greekWords: words,
    );
    final service = DescriptionContentService(dataSource: dataSource);

    final entries = service.getGreekStrongPickerEntries();
    expect(entries.length, 1);
    expect(entries.first.number, 1);
    expect(entries.first.word, 'Alpha');

    words.add(
      const common_db.GreekWord(
        id: 3,
        word: 'Beta',
        category: '',
        synonyms: '',
        origin: '',
        usage: '',
      ),
    );
    final cached = service.getGreekStrongPickerEntries();
    expect(cached.length, 1);
  });

  testWidgets('buildStrongContent returns markdown and kind', (tester) async {
    final localizations = await _loadLocalizations(tester);
    final dataSource = _FakeDescriptionDataSource(
      isInitialized: true,
      greekWords: const [
        common_db.GreekWord(
          id: 1,
          word: 'Logos',
          category: '',
          synonyms: '',
          origin: '',
          usage: '',
        ),
      ],
      greekDescs: const [
        localized_db.GreekDesc(id: 1, desc: 'Strong description'),
      ],
    );
    final service = DescriptionContentService(dataSource: dataSource);

    final content = service.buildStrongContent(localizations, 1);

    expect(content, isNotNull);
    expect(content!.kind, DescriptionKind.strongNumber);
    expect(content.markdown, contains('Logos'));
    expect(
      content.markdown,
      contains('${localizations.strong_number}: **G1**'),
    );
    expect(content.markdown, isNot(contains('strong_picker:G1')));
    expect(content.markdown, isNot(contains('[<-]')));
    expect(content.markdown, isNot(contains('[->]')));
  });

  testWidgets('buildWordContent includes strong link and description', (
    tester,
  ) async {
    final localizations = await _loadLocalizations(tester);
    final source = _buildSource();
    final referenceResolver = PrimarySourceReferenceService(
      repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
    );
    final dataSource = _FakeDescriptionDataSource(
      isInitialized: true,
      greekWords: const [
        common_db.GreekWord(
          id: 1,
          word: 'Alpha',
          category: '',
          synonyms: '',
          origin: '',
          usage: '',
        ),
      ],
      greekDescs: const [
        localized_db.GreekDesc(id: 1, desc: 'Word description'),
      ],
    );
    final service = DescriptionContentService(
      dataSource: dataSource,
      referenceResolver: referenceResolver,
    );

    final content = service.buildContent(
      localizations,
      const WordDescriptionRequest(
        sourceId: 'source-1',
        pageName: 'page-1',
        wordIndex: 0,
      ),
    );

    expect(content, isNotNull);
    expect(content!.kind, DescriptionKind.word);
    expect(content.markdown, contains('strong:G1'));
    expect(content.markdown, contains('Word description'));
  });

  testWidgets(
    'buildSharedWordSupplementContent ignores words without strong numbers',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final dataSource = _FakeDescriptionDataSource(
        isInitialized: true,
        greekWords: const [
          common_db.GreekWord(
            id: 1,
            word: 'Alpha',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 2,
            word: 'Beta',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
        ],
        greekDescs: const [
          localized_db.GreekDesc(id: 1, desc: 'Only strong description'),
          localized_db.GreekDesc(id: 2, desc: 'Other strong description'),
        ],
      );
      final service = DescriptionContentService(dataSource: dataSource);

      final oneStrongContent = service.buildSharedWordSupplementContent(
        localizations,
        [PageWord('Alpha', const [], sn: 1), PageWord('Different', const [])],
      );
      final onlyNoStrongContent = service.buildSharedWordSupplementContent(
        localizations,
        [PageWord('Different', const [])],
      );
      final mixedStrongContent = service
          .buildSharedWordSupplementContent(localizations, [
            PageWord('Alpha', const [], sn: 1),
            PageWord('Beta', const [], sn: 2),
            PageWord('Different', const []),
          ]);

      expect(oneStrongContent, isNotNull);
      expect(oneStrongContent!.markdown, contains('strong:G1'));
      expect(oneStrongContent.markdown, contains('Only strong description'));
      expect(onlyNoStrongContent, isNull);
      expect(mixedStrongContent, isNull);
    },
  );

  testWidgets(
    'buildWordContent expands and overlines nomina sacra when snPronounce is set',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-nomina',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('Ι̅Σ', const [], sn: 1, snPronounce: true)],
            verses: const [],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(
          isInitialized: true,
          languageCode: 'en',
          greekWords: const [
            common_db.GreekWord(
              id: 1,
              word: 'Λόγος',
              category: '',
              synonyms: '',
              origin: '',
              usage: '',
            ),
          ],
        ),
        referenceResolver: referenceResolver,
        nominaSacraPronunciation: NominaSacraPronunciationService(
          pronunciationSourcesByVariant: const <String, String>{'ΙΣ': 'Ἰησοῦς'},
        ),
      );

      final content = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-nomina',
          pageName: 'page-1',
          wordIndex: 0,
        ),
      );

      expect(content, isNotNull);
      expect(content!.markdown, contains('## Ι̅Σ̅'));
      expect(content.markdown, contains('**iesous**'));
      expect(content.markdown, isNot(contains('logos')));
    },
  );

  testWidgets(
    'buildWordContent uses regular pronunciation when nomina sacra flag is absent',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-not-nomina',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('ΙΣ', const [], sn: 1, snPronounce: false)],
            verses: const [],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(
          isInitialized: true,
          languageCode: 'en',
          greekWords: const [
            common_db.GreekWord(
              id: 1,
              word: 'Λόγος',
              category: '',
              synonyms: '',
              origin: '',
              usage: '',
            ),
          ],
        ),
        referenceResolver: referenceResolver,
        nominaSacraPronunciation: NominaSacraPronunciationService(
          pronunciationSourcesByVariant: const <String, String>{'ΙΣ': 'Ἰησοῦς'},
        ),
      );

      final content = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-not-nomina',
          pageName: 'page-1',
          wordIndex: 0,
        ),
      );

      expect(content, isNotNull);
      expect(content!.markdown, contains('## ΙΣ'));
      expect(content.markdown, contains('**is**'));
      expect(content.markdown, isNot(contains('## Ι̅Σ̅')));
      expect(content.markdown, isNot(contains('iesous')));
      expect(content.markdown, isNot(contains('logos')));
    },
  );

  testWidgets(
    'buildWordContent uses regular pronunciation when snPronounce variant is unknown',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-unknown-nomina',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('ΑΒ', const [], sn: 1, snPronounce: true)],
            verses: const [],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(
          isInitialized: true,
          languageCode: 'en',
          greekWords: const [
            common_db.GreekWord(
              id: 1,
              word: 'Λόγος',
              category: '',
              synonyms: '',
              origin: '',
              usage: '',
            ),
          ],
        ),
        referenceResolver: referenceResolver,
        nominaSacraPronunciation: NominaSacraPronunciationService(
          pronunciationSourcesByVariant: const <String, String>{'ΙΣ': 'Ἰησοῦς'},
        ),
      );

      final content = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-unknown-nomina',
          pageName: 'page-1',
          wordIndex: 0,
        ),
      );

      expect(content, isNotNull);
      expect(content!.markdown, contains('## ΑΒ'));
      expect(content.markdown, contains('**ab**'));
      expect(content.markdown, isNot(contains('λόγος')));
      expect(content.markdown, isNot(contains('logos')));
    },
  );

  testWidgets('buildVerseContent creates word links', (tester) async {
    final localizations = await _loadLocalizations(tester);
    final source = _buildSource();
    final referenceResolver = PrimarySourceReferenceService(
      repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
    );
    final dataSource = _FakeDescriptionDataSource(isInitialized: true);
    final service = DescriptionContentService(
      dataSource: dataSource,
      referenceResolver: referenceResolver,
    );

    final content = service.buildContent(
      localizations,
      const VerseDescriptionRequest(
        sourceId: 'source-1',
        pageName: 'page-1',
        chapterNumber: 1,
        verseNumber: 1,
      ),
    );

    expect(content, isNotNull);
    expect(content!.kind, DescriptionKind.verse);
    expect(content.markdown, contains('word:source-1:page-1:0'));
  });

  testWidgets('buildVerseContent overlines nomina sacra word links', (
    tester,
  ) async {
    final localizations = await _loadLocalizations(tester);
    final source = PrimarySource(
      id: 'source-nomina-verse',
      title: 'Title',
      date: 'Date',
      content: 'Content',
      quantity: 1,
      material: 'Material',
      textStyle: 'Text style',
      found: 'Found',
      classification: 'Classification',
      currentLocation: 'Location',
      preview: 'preview.png',
      maxScale: 1,
      isMonochrome: false,
      pages: [
        model.Page(
          name: 'page-1',
          content: 'content',
          image: 'page-1.png',
          words: [
            PageWord('ΙΥ', const [], snPronounce: true),
            PageWord('ΧΥ', const [], snPronounce: true),
            PageWord('ΛΟΓΟΣ', const [], snPronounce: false),
          ],
          verses: const [
            Verse(
              chapterNumber: 1,
              verseNumber: 1,
              labelPosition: Offset.zero,
              wordIndexes: [0, 1, 2],
            ),
          ],
        ),
      ],
      attributes: const [],
      permissionsReceived: true,
    );
    final referenceResolver = PrimarySourceReferenceService(
      repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
    );
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(isInitialized: true),
      referenceResolver: referenceResolver,
      nominaSacraPronunciation: NominaSacraPronunciationService(
        pronunciationSourcesByVariant: const <String, String>{
          'ΙΥ': 'Ἰησοῦ',
          'ΧΥ': 'Χριστοῦ',
        },
      ),
    );

    final content = service.buildContent(
      localizations,
      const VerseDescriptionRequest(
        sourceId: 'source-nomina-verse',
        pageName: 'page-1',
        chapterNumber: 1,
        verseNumber: 1,
      ),
    );

    expect(content, isNotNull);
    expect(
      content!.markdown,
      contains('[Ι̅Υ̅](word:source-nomina-verse:page-1:0)'),
    );
    expect(
      content.markdown,
      contains('[Χ̅Υ̅](word:source-nomina-verse:page-1:1)'),
    );
    expect(
      content.markdown,
      contains('[ΛΟΓΟΣ](word:source-nomina-verse:page-1:2)'),
    );
  });

  testWidgets(
    'buildContent converts primary-source manuscript words but not Strong words',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-greek',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('ΑΒΓΜΨΩ', const [], sn: 1, snPronounce: false)],
            verses: const [
              Verse(
                chapterNumber: 1,
                verseNumber: 1,
                labelPosition: Offset.zero,
                wordIndexes: [0],
              ),
            ],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final dataSource = _FakeDescriptionDataSource(
        isInitialized: true,
        greekWords: const [
          common_db.GreekWord(
            id: 1,
            word: 'ΑΒΓΜΨΩ',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
        ],
        greekDescs: const [
          localized_db.GreekDesc(id: 1, desc: 'See [G1](strong:G1)'),
        ],
      );
      final service = DescriptionContentService(
        dataSource: dataSource,
        referenceResolver: referenceResolver,
        manuscriptGreekTextConverter: ManuscriptGreekTextConverter(
          letterReplacements: const <String, String>{
            'Α': 'Α',
            'Β': 'Ⲃ',
            'Γ': 'Ⲅ',
            'Μ': 'Μ',
            'Ψ': 'ⲯ',
            'Ω': 'Ⲱ',
          },
        ),
      );

      final wordContent = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-greek',
          pageName: 'page-1',
          wordIndex: 0,
        ),
      );
      final verseContent = service.buildContent(
        localizations,
        const VerseDescriptionRequest(
          sourceId: 'source-greek',
          pageName: 'page-1',
          chapterNumber: 1,
          verseNumber: 1,
        ),
      );
      final strongContent = service.buildStrongContent(localizations, 1);

      expect(wordContent, isNotNull);
      expect(wordContent!.markdown, contains('## ΑⲂⲄΜⲯⲰ'));
      expect(verseContent, isNotNull);
      expect(
        verseContent!.markdown,
        contains('[ΑⲂⲄΜⲯⲰ](word:source-greek:page-1:0)'),
      );
      expect(strongContent, isNotNull);
      expect(strongContent!.markdown, contains('## ΑΒΓΜΨΩ'));
      expect(strongContent.markdown, contains('**ΑΒΓΜΨΩ** ([G1](strong:G1))'));
    },
  );

  test('doesStrongNumberExist validates boundaries and forbidden ranges', () {
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(isInitialized: true),
    );

    expect(service.doesStrongNumberExist(0), isFalse);
    expect(service.doesStrongNumberExist(1), isTrue);
    expect(service.doesStrongNumberExist(2717), isFalse);
    expect(service.doesStrongNumberExist(3203), isFalse);
    expect(service.doesStrongNumberExist(3302), isFalse);
    expect(service.doesStrongNumberExist(3303), isTrue);
    expect(service.doesStrongNumberExist(5624), isTrue);
    expect(service.doesStrongNumberExist(5625), isFalse);
  });

  test('getNeighborStrongNumber skips blocked values and wraps around', () {
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(
        isInitialized: true,
        greekWords: const [
          common_db.GreekWord(
            id: 1,
            word: 'Alpha',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 2718,
            word: 'Allowed after blocked',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 3202,
            word: 'Before blocked range',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 3303,
            word: 'Allowed after range',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 5624,
            word: 'Old max',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
          common_db.GreekWord(
            id: 5625,
            word: 'Out of range',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
        ],
      ),
    );

    expect(service.getNeighborStrongNumber(2716, forward: true), 2718);
    expect(service.getNeighborStrongNumber(3202, forward: true), 3303);
    expect(service.getNeighborStrongNumber(3303, forward: false), 3202);
    expect(service.getNeighborStrongNumber(5624, forward: true), 1);
    expect(service.getNeighborStrongNumber(1, forward: false), 5624);
  });

  testWidgets('buildStrongContent formats origins, synonyms, usage and links', (
    tester,
  ) async {
    final localizations = await _loadLocalizations(tester);
    final dataSource = _FakeDescriptionDataSource(
      isInitialized: true,
      greekWords: const [
        common_db.GreekWord(
          id: 1,
          word: 'Logos',
          category: '@noun',
          synonyms: '2,2717,3',
          origin: 'G2,H123,G2717',
          usage: 'sample: [001;002], 2\nother: [NZYx3], 3',
        ),
        common_db.GreekWord(
          id: 2,
          word: 'Alpha',
          category: '',
          synonyms: '',
          origin: '',
          usage: '',
        ),
        common_db.GreekWord(
          id: 3,
          word: 'Beta',
          category: '',
          synonyms: '',
          origin: '',
          usage: '',
        ),
      ],
      greekDescs: const [
        localized_db.GreekDesc(id: 1, desc: 'See [G2](strong:G2) and text'),
      ],
    );
    final service = DescriptionContentService(
      dataSource: dataSource,
      verseMap: verseMap,
    );

    final content = service.buildStrongContent(localizations, 1);

    expect(content, isNotNull);
    expect(
      content!.markdown,
      contains(
        '${localizations.strong_origin}:$strongOriginInfoMarkdownMarker',
      ),
    );
    expect(content.markdown, contains('**Alpha** ([G2](strong:G2))'));
    expect(content.markdown, contains('[H123](strong:H123)'));
    expect(content.markdown, contains('**Beta** ([G3](strong:G3))'));
    expect(
      content.markdown,
      contains('${localizations.strong_usage}:$strongUsageInfoMarkdownMarker'),
    );
    expect(
      content.markdown,
      contains(
        '**sample** (2): [Gen 1:1](bible:Gen1:1 "strong_usage_ref:001"); '
        '[Gen 1:2](bible:Gen1:2 "strong_usage_ref:002")',
      ),
    );
    expect(
      content.markdown,
      contains(
        '**other** (3): [Rev 22:21 x3](bible:Rev22:21 "strong_usage_ref:NZY")',
      ),
    );
    expect(
      content.markdown,
      contains(
        '[Gen 1:2](bible:Gen1:2 "strong_usage_ref:002");\n\r'
        '**other** (3):',
      ),
    );
    expect(content.markdown, isNot(contains('@noun')));
  });

  testWidgets('buildStrongContent returns null when word is absent or blank', (
    tester,
  ) async {
    final localizations = await _loadLocalizations(tester);
    final service = DescriptionContentService(
      dataSource: _FakeDescriptionDataSource(
        isInitialized: true,
        greekWords: const [
          common_db.GreekWord(
            id: 1,
            word: '  ',
            category: '',
            synonyms: '',
            origin: '',
            usage: '',
          ),
        ],
      ),
    );

    expect(service.buildStrongContent(localizations, 999), isNull);
    expect(service.buildStrongContent(localizations, 1), isNull);
  });

  testWidgets(
    'buildWordContent applies strike and skips pronunciation for non letters',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-2',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [
              PageWord(
                'ab',
                const [],
                notExist: const [1],
                sn: 2,
                snPronounce: false,
              ),
              PageWord('123', const []),
            ],
            verses: const [],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(
          isInitialized: true,
          greekWords: const [
            common_db.GreekWord(
              id: 2,
              word: 'Alpha',
              category: '',
              synonyms: '',
              origin: '',
              usage: '',
            ),
          ],
        ),
        referenceResolver: referenceResolver,
      );

      final first = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-2',
          pageName: 'page-1',
          wordIndex: 0,
        ),
      );
      final second = service.buildContent(
        localizations,
        const WordDescriptionRequest(
          sourceId: 'source-2',
          pageName: 'page-1',
          wordIndex: 1,
        ),
      );

      expect(first, isNotNull);
      expect(first!.markdown, contains('\u200E~~b~~'));
      expect(first.markdown, contains('[2](strong:G2)'));
      expect(second, isNotNull);
      expect(
        second!.markdown,
        isNot(contains(localizations.strong_pronunciation)),
      );
    },
  );

  testWidgets(
    'buildVerseContent shows fallback text when verse has no valid word indexes',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-3',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('Word', const [])],
            verses: const [
              Verse(
                chapterNumber: 1,
                verseNumber: 1,
                labelPosition: Offset.zero,
                wordIndexes: [99],
              ),
            ],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(isInitialized: true),
        referenceResolver: referenceResolver,
      );

      final content = service.buildContent(
        localizations,
        const VerseDescriptionRequest(
          sourceId: 'source-3',
          pageName: 'page-1',
          chapterNumber: 1,
          verseNumber: 1,
        ),
      );

      expect(content, isNotNull);
      expect(content!.markdown, contains(localizations.click_for_info));
    },
  );

  testWidgets(
    'buildVerseContent combines same verse across pages when requested',
    (tester) async {
      final localizations = await _loadLocalizations(tester);
      final source = PrimarySource(
        id: 'source-4',
        title: 'Title',
        date: 'Date',
        content: 'Content',
        quantity: 1,
        material: 'Material',
        textStyle: 'Text style',
        found: 'Found',
        classification: 'Classification',
        currentLocation: 'Location',
        preview: 'preview.png',
        maxScale: 1,
        isMonochrome: false,
        pages: [
          model.Page(
            name: 'page-1',
            content: 'content',
            image: 'page-1.png',
            words: [PageWord('One', const [])],
            verses: const [
              Verse(
                chapterNumber: 1,
                verseNumber: 1,
                labelPosition: Offset.zero,
                wordIndexes: [0],
              ),
            ],
          ),
          model.Page(
            name: 'page-2',
            content: 'content',
            image: 'page-2.png',
            words: [PageWord('Two', const [])],
            verses: const [
              Verse(
                chapterNumber: 1,
                verseNumber: 1,
                labelPosition: Offset.zero,
                wordIndexes: [0],
              ),
            ],
          ),
        ],
        attributes: const [],
        permissionsReceived: true,
      );
      final referenceResolver = PrimarySourceReferenceService(
        repository: _FakePrimarySourcesDbRepository(<PrimarySource>[source]),
      );
      final service = DescriptionContentService(
        dataSource: _FakeDescriptionDataSource(isInitialized: true),
        referenceResolver: referenceResolver,
      );

      final content = service.buildContent(
        localizations,
        const VerseDescriptionRequest(
          sourceId: 'source-4',
          chapterNumber: 1,
          verseNumber: 1,
          combineAcrossPages: true,
        ),
        fallbackSource: source,
        fallbackPage: source.pages.first,
      );

      expect(content, isNotNull);
      expect(content!.markdown, contains('word:source-4:page-1:0'));
      expect(content.markdown, contains('word:source-4:page-2:0'));
    },
  );
}

Future<AppLocalizations> _loadLocalizations(WidgetTester tester) async {
  final context = await pumpLocalizedContext(tester);
  return AppLocalizations.of(context)!;
}

class _FakeDescriptionDataSource implements DescriptionDataSource {
  _FakeDescriptionDataSource({
    required this.isInitialized,
    this.languageCode = 'en',
    List<common_db.GreekWord>? greekWords,
    List<localized_db.GreekDesc>? greekDescs,
  }) : greekWords = greekWords ?? const [],
       greekDescs = greekDescs ?? const [];

  @override
  final bool isInitialized;

  @override
  final String languageCode;

  @override
  final List<common_db.GreekWord> greekWords;

  @override
  final List<localized_db.GreekDesc> greekDescs;
}

class _FakePrimarySourcesDbRepository extends PrimarySourcesDbRepository {
  _FakePrimarySourcesDbRepository(this._sources);

  final List<PrimarySource> _sources;

  @override
  List<PrimarySource> getAllSourcesSync() => _sources;
}

PrimarySource _buildSource() {
  return PrimarySource(
    id: 'source-1',
    title: 'Title',
    date: 'Date',
    content: 'Content',
    quantity: 1,
    material: 'Material',
    textStyle: 'Text style',
    found: 'Found',
    classification: 'Classification',
    currentLocation: 'Location',
    preview: 'preview.png',
    maxScale: 1,
    isMonochrome: false,
    pages: [
      model.Page(
        name: 'page-1',
        content: 'content',
        image: 'page-1.png',
        words: [PageWord('Word', const [], sn: 1, snPronounce: false)],
        verses: const [
          Verse(
            chapterNumber: 1,
            verseNumber: 1,
            labelPosition: Offset.zero,
            wordIndexes: [0],
          ),
        ],
      ),
    ],
    attributes: const [],
    permissionsReceived: true,
  );
}
