import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// SharedPreferences.setMockInitialValues only isolates the legacy API.
/// Native readers may otherwise pick up markers from an existing install.
void isolateNativeBibleBookmarks() {
  // The Web driver already has a fresh browser profile for each scenario.
  if (kIsWeb) return;
  final previous = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
}
