import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:license_plate_checker/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LicensePlateCheckerApp());

    // Verify that the app title is displayed
    expect(find.text('License Plate Checker'), findsOneWidget);
  });
}

