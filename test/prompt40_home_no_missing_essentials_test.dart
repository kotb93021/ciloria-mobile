// PROMPT 40.4 — Home must not show Missing essentials / routine-gap cards.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HomeScreen source has no Missing essentials card builder', () {
    final src = File('lib/ui/screens/home_screen.dart').readAsStringSync();
    expect(src.contains('_buildMissingStepsCard'), isFalse);
    expect(src.contains('homeMissingStepsTitle'), isFalse);
    expect(src.contains('Missing essentials'), isFalse);
    expect(src.contains('missingEssentialSteps'), isFalse);
  });
}
