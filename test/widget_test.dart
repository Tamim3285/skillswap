import 'package:flutter_test/flutter_test.dart';
import 'package:skillswap/main.dart';

void main() {
  testWidgets('shows setup help when Supabase cannot connect',
      (tester) async {
    await tester.pumpWidget(const SkillSwapApp(setupError: 'not configured'));
    expect(find.text('Could not connect to Supabase'), findsOneWidget);
  });
}
