@Tags(['widget'])
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revelation/features/topics/presentation/widgets/drawer_item.dart';

import '../../../../test_harness/widget_test_harness.dart';

void main() {
  testWidgets('a failed Bible icon does not break the menu or poison a retry', (
    tester,
  ) async {
    final bundle = _FailOnceBundle();
    var taps = 0;
    Future<void> showItem() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DefaultAssetBundle(
              bundle: bundle,
              child: DrawerItem(
                assetPath: 'assets/images/UI/bible.svg',
                text: 'Біблія',
                onClick: () => taps++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SvgPicture)), const Size.square(24));
      await tester.tap(find.text('Біблія'));
    }

    await showItem();
    await tester.pumpWidget(const SizedBox.shrink());
    await showItem();
    expect(taps, 2);
    expect(bundle.requests, 2);
  });

  testWidgets('DrawerItem renders label and invokes callback on tap', (
    tester,
  ) async {
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DrawerItem(
            assetPath: 'assets/images/UI/settings.svg',
            text: 'Settings',
            onClick: () {
              tapped += 1;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);

    final icon = find.byType(SvgPicture);
    await expectHandCursor(tester, icon);
    await tester.tap(icon);
    await tester.pumpAndSettle();

    expect(tapped, 1);
  }, variant: const TargetPlatformVariant({TargetPlatform.windows}));

  testWidgets('DrawerItem constrains long labels inside narrow drawers', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 304,
            child: DrawerItem(
              assetPath: 'assets/images/UI/menu.svg',
              text: 'Very long planned feature title that should fit',
              onClick: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Very long planned feature title that should fit'),
      findsOneWidget,
    );
  });
}

class _FailOnceBundle extends CachingAssetBundle {
  int requests = 0;

  @override
  Future<ByteData> load(String key) async {
    if (++requests == 1) throw FlutterError('Unable to load asset: "$key".');
    return rootBundle.load(key);
  }
}
