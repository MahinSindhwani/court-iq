import 'package:courtiq/domain/models/match_result.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/ui/record/view_models/record_match_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a set at 21 needs a 2-point lead with no cap', () {
    expect(isValidSet(21, 20, 21), isFalse);
    expect(isValidSet(25, 23, 21), isTrue);
    expect(isValidSet(20, 22, 21), isTrue);
    expect(isValidSet(23, 15, 21), isFalse);
  });

  test('1–1 in sets is a draw', () {
    expect(
      matchResult(const [SetScore(21, 15), SetScore(19, 21)]),
      MatchResult.draw,
    );
  });
}
