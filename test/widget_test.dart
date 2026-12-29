import 'package:flutter_test/flutter_test.dart';
import 'package:gps_speedometerlayout/main.dart';

void main() {
  testWidgets('Splash screen opens and navigates to speedometer',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GPSApp());

    expect(find.text('GPS Speedometer'), findsOneWidget);
    expect(find.text('GET STARTED'), findsOneWidget);

    await tester.tap(find.text('GET STARTED'));
    await tester.pumpAndSettle();

    expect(find.text('START TRIP'), findsOneWidget);
    expect(find.text('DEMO MODE • GPS INTEGRATION PENDING'), findsOneWidget);
  });
}
