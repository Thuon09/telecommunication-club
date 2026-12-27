import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telecommunication_web/router.dart';
import 'package:telecommunication_web/services/membership_service.dart';
import 'package:telecommunication_web/theme.dart';
import 'package:telecommunication_web/widgets/buttons.dart';

Widget _appAt(String route) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    initialRoute: route,
    onGenerateRoute: AppRouter.onGenerateRoute,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MembershipService.instance.resetForTesting();
  });

  testWidgets('join form validates required fields', (tester) async {
    tester.view.physicalSize = const Size(1400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_appAt('/join'));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.ensureVisible(find.byType(GradientButton));
    await tester.tap(find.byType(GradientButton));
    await tester.pump();

    expect(find.text('Please tell us your name.'), findsOneWidget);
    expect(find.text('We need an email to reach you.'), findsOneWidget);
    expect(
      find.text('Please accept the code of conduct to join.'),
      findsOneWidget,
    );
  });

  testWidgets('join form creates a membership and shows confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_appAt('/join'));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(find.byType(TextFormField).at(0), 'Aisha Bello');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'aisha@example.com',
    );

    // Let the focused text field finish its caret-reveal scroll animation;
    // scroll animations ignore pointer events while they are running.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final terms = find.byType(Checkbox).at(1);
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    await tester.pump();

    final submit = find.byType(GradientButton);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.textContaining('You are in, Aisha'), findsOneWidget);
    expect(find.text('TC-01848'), findsOneWidget);
    expect(MembershipService.instance.totalMembers.value, 1848);

    // Unmount so visibility-detector timers can settle before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
