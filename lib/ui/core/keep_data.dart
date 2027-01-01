import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

const keepDataFor = Duration(minutes: 5);

extension KeepData on Ref {
  /// Keeps an autoDispose provider's live data for a while after its last
  /// screen closes, so going back shows it right away. After an error nothing
  /// is kept, so opening the screen again retries.
  Stream<T> keepData<T>(Stream<T> stream) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(keepDataFor, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
    return stream.handleError((Object error, StackTrace stackTrace) {
      link.close();
      Error.throwWithStackTrace(error, stackTrace);
    });
  }
}
