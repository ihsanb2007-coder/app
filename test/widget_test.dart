import 'package:flutter_test/flutter_test.dart';
import 'package:focus_hq/core/state/app_state.dart';
import 'package:focus_hq/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('FOCUS HQ end-to-end navigation and core workflows', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.init();

    await tester.pumpWidget(FocusHqApp(state: state));
    await tester.pump(const Duration(milliseconds: 200));

    // 1. Home screen
    expect(find.textContaining('Welcome back'), findsOneWidget);
    expect(find.text("Today's Focus Goal"), findsOneWidget);

    // 2. Navigate to Focus & start/complete a session
    await tester.tap(find.text('Focus'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Start Focus Session'), findsOneWidget);

    await tester.ensureVisible(find.text('Start Focus Session'));
    await tester.tap(find.text('Start Focus Session'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.activeSession, isNotNull);

    await tester.ensureVisible(find.text('Complete'));
    await tester.tap(find.text('Complete'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(state.activeSession, isNull);
    expect(state.sessionHistory.length, 1);

    // 3. Navigate to Blocker & add a website rule
    await tester.tap(find.text('Blocker'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('App & Reels/Shorts Blocker'), findsOneWidget);

    final domainField = find.widgetWithText(
      TextField,
      'e.g., instagram.com or news',
    );
    await tester.ensureVisible(domainField);
    await tester.enterText(domainField, 'tiktok.com');
    await tester.tap(find.text('Add'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('tiktok.com'), findsOneWidget);

    // 4. Navigate to Analytics
    await tester.tap(find.text('Analytics'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('App Usage Breakdown'), findsOneWidget);

    // 5. Navigate to AI Coach
    await tester.tap(find.text('Coach'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Grounded Recommendations'), findsOneWidget);

    // 6. Navigate to Planner & add a task
    await tester.tap(find.text('Planner'));
    await tester.pump(const Duration(milliseconds: 200));
    final taskField = find.widgetWithText(
      TextField,
      'Add a task or study block...',
    );
    await tester.ensureVisible(taskField);
    await tester.enterText(taskField, 'Verify Flutter Tests');
    await tester.tap(find.text('Add').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Verify Flutter Tests'), findsOneWidget);

    // 7. Navigate to Profile & verify Privacy Centre
    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Permission Health Monitor'), findsOneWidget);
    expect(find.text('Export My Data'), findsOneWidget);

    state.dispose();
  });
}
