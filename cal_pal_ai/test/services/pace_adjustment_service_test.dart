import 'package:cal_pal_ai/models/user_profile.dart';
import 'package:cal_pal_ai/services/pace_adjustment_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('paceAdjustment — spec §1.3', () {
    test('lose × slowly = -250', () {
      expect(paceAdjustment(Goal.lose, Pace.slowly), -250);
    });
    test('lose × steadily = -500', () {
      expect(paceAdjustment(Goal.lose, Pace.steadily), -500);
    });
    test('lose × aggressively = -750', () {
      expect(paceAdjustment(Goal.lose, Pace.aggressively), -750);
    });
    test('maintain × any = 0', () {
      for (final p in Pace.values) {
        expect(paceAdjustment(Goal.maintain, p), 0, reason: '$p');
      }
    });
    test('gain × slowly = +250', () {
      expect(paceAdjustment(Goal.gain, Pace.slowly), 250);
    });
    test('gain × steadily = +300', () {
      expect(paceAdjustment(Goal.gain, Pace.steadily), 300);
    });
    test('gain × aggressively = +500', () {
      expect(paceAdjustment(Goal.gain, Pace.aggressively), 500);
    });
  });
}
