import 'package:courtiq/ui/match/view_models/match_result_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('canEdit is true at 4:59 and false at 5:01', () {
    final saved = DateTime(2026, 11, 26, 20);
    expect(
      canEdit(saved, saved.add(const Duration(minutes: 4, seconds: 59))),
      isTrue,
    );
    expect(
      canEdit(saved, saved.add(const Duration(minutes: 5, seconds: 1))),
      isFalse,
    );
  });
}
