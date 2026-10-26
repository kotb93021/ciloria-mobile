import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/data/irritation_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('comfort prompt gates on windowDateKey not wall clock', () async {
    SharedPreferences.setMockInitialValues({});
    const userId = 'u-comfort';
    // Same routine evening day spanning midnight.
    const windowDay = '2026-10-26';

    expect(
      await IrritationStorage.wasComfortPrompted(
        userId: userId,
        slot: 'evening',
        windowDateKey: windowDay,
      ),
      isFalse,
    );

    await IrritationStorage.markComfortPrompted(
      userId: userId,
      slot: 'morning',
      windowDateKey: windowDay,
    );

    // Day-wide gate: evening same window day already prompted.
    expect(
      await IrritationStorage.wasComfortPrompted(
        userId: userId,
        slot: 'evening',
        windowDateKey: windowDay,
      ),
      isTrue,
    );

    // Next routine day is independent.
    expect(
      await IrritationStorage.wasComfortPrompted(
        userId: userId,
        slot: 'morning',
        windowDateKey: '2026-10-27',
      ),
      isFalse,
    );
  });
}
