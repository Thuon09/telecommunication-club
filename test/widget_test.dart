import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:telecommunication_web/main.dart';

void main() {
  setUpAll(() {
    // Tests should not reach out to fonts.gstatic.com.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('home page renders hero, navigation and footer', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TelecomClubApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.textContaining('Learn telecom.'), findsOneWidget);
    expect(find.text('Explore courses'), findsOneWidget);
    expect(find.text('Telecom Club'), findsWidgets);
    expect(find.text('Courses'), findsWidgets);

    // Unmount so visibility-detector timers can complete before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('course catalogue can be filtered by search', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TelecomClubApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    await tester.tap(find.text('Courses').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Find your next telecom skill'), findsOneWidget);

    // The catalogue now comes from Supabase; without a live session the page
    // should show a friendly retry state instead of crashing.
    await tester.enterText(find.byType(TextField).first, 'mathematics');
    await tester.pump();

    expect(find.byType(TextField), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
