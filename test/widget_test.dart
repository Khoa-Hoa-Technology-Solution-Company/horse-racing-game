import 'package:flutter_test/flutter_test.dart';
import 'package:horse_racing_game/main.dart';

void main() {
  testWidgets('App starts and shows loading', (WidgetTester tester) async {
    await tester.pumpWidget(const HorseRacingApp());
    expect(find.text('ĐUA NGỰA'), findsOneWidget);
  });
}
