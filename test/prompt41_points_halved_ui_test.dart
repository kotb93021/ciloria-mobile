// PROMPT 41C — UI +N labels come from server mission points (halved rules).
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/models/points_models.dart';

void main() {
  test('mission chips render server points values (halved)', () {
    final today = PointsToday.fromJson({
      'missions': [
        {'event_type': 'app_open', 'done': false, 'points': 3},
        {'event_type': 'routine_morning', 'done': false, 'points': 5},
        {'event_type': 'routine_evening', 'done': false, 'points': 5},
        {'event_type': 'scan_daily', 'done': false, 'points': 2},
      ],
    });
    final byType = {for (final m in today.missions) m.eventType: m.points};
    expect(byType['app_open'], 3);
    expect(byType['routine_morning'], 5);
    expect(byType['routine_evening'], 5);
    expect(byType['scan_daily'], 2);
    // Never show the pre-halving baseline in UI payloads.
    expect(byType.values, isNot(contains(10)));
    expect(byType.values, isNot(contains(20)));
  });
}
