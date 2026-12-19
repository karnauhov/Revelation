import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Delete a cached database once, even if Drift did not list it in its probe.
/// Drift 2.30 reads request.error on blocked, while the request is still
/// pending. Only success and error are terminal. An old tab may never close.
Future<bool> tryResetIndexedDb(String name) async {
  if (!web.window.has('indexedDB')) return true;

  final request = web.window.indexedDB.deleteDatabase(name);
  final done = Completer<bool>();
  request.onsuccess = ((web.Event _) => done.complete(true)).toJS;
  request.onerror = ((web.Event event) {
    event.preventDefault();
    done.completeError(request.error ?? StateError('Cannot reset $name'));
  }).toJS;

  // A delete cannot be cancelled. A late completion must not affect the
  // current session or commit a version for a database we never opened.
  return done.future.timeout(
    const Duration(seconds: 2),
    onTimeout: () => false,
  );
}
