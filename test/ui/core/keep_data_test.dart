import 'dart:async';

import 'package:courtiq/ui/core/keep_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int loads;
  late StreamController<int> source;
  final provider = StreamProvider.autoDispose<int>((ref) {
    loads++;
    return ref.keepData(source.stream);
  });

  setUp(() {
    loads = 0;
    source = StreamController<int>.broadcast();
  });

  testWidgets('data is kept after leaving, then dropped', (tester) async {
    final container = ProviderContainer(retry: (_, _) => null);
    addTearDown(container.dispose);

    container.listen(provider, (_, _) {}).close();
    await tester.pump(keepDataFor - const Duration(seconds: 1));
    container.listen(provider, (_, _) {}).close();
    expect(loads, 1);

    await tester.pump(keepDataFor + const Duration(seconds: 1));
    container.listen(provider, (_, _) {}).close();
    expect(loads, 2);
    container.dispose();
  });

  testWidgets('an error is not kept', (tester) async {
    final container = ProviderContainer(retry: (_, _) => null);
    addTearDown(container.dispose);

    final screen = container.listen(provider, (_, _) {});
    source.addError('denied');
    await tester.pump();
    expect(container.read(provider).hasError, isTrue);
    screen.close();
    await tester.pump(const Duration(milliseconds: 1));

    container.listen(provider, (_, _) {}).close();
    expect(loads, 2);
    container.dispose();
  });
}
