import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Disposes a closing screen's text fields (and focus / page controllers)
/// once the screen is really gone.
///
/// GetX closes a page's controller as soon as its route is removed, but the
/// page is still drawn while it animates out — and `Get.offAllNamed` builds
/// it once more. Disposing in `onClose` straight away makes those last
/// frames throw "A TextEditingController was used after being disposed".
/// A short wait outlasts any route transition.
void disposeLater(Iterable<ChangeNotifier> notifiers) {
  final pending = notifiers.toList();
  void disposeAll() {
    for (final notifier in pending) {
      try {
        notifier.dispose();
      } catch (_) {
        // Already disposed — nothing left to free.
      }
    }
  }

  // Widget tests don't animate routes out, and fail on timers left running.
  if (_inWidgetTest) {
    disposeAll();
    return;
  }
  Timer(const Duration(seconds: 1), disposeAll);
}

final bool _inWidgetTest =
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
