import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/bible_bookmark_preferences.dart';
import 'support/bible_bookmarks_scenario.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Bible bookmarks across translations and reader reopening', (
    tester,
  ) async {
    // Live bindings use the platform keyboard. Register before focusing the
    // editor so enterText sends the real client ID, also in release mode.
    final keyboard = tester.testTextInput;
    if (!keyboard.isRegistered) {
      keyboard.register();
      addTearDown(keyboard.unregister);
    }
    isolateNativeBibleBookmarks();
    try {
      await exerciseBibleBookmarks(tester);
    } catch (error, stack) {
      binding.reportData = {
        'error': error.toString(),
        'stack': stack.toString(),
      };
      rethrow;
    }
  });
}
