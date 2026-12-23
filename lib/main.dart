import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'router.dart';
import 'services/academic_service.dart';
import 'services/auth_service.dart';
import 'services/community_service.dart';
import 'services/membership_service.dart';
import 'services/resource_service.dart';
import 'services/supabase_service.dart';
import 'theme.dart';
import 'utils/url_strategy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();

  // Initialize Supabase
  await SupabaseService.instance.initialize();

  // Initialize auth service
  AuthService.instance.initialize();

  // Load existing membership data
  await MembershipService.instance.ensureLoaded();

  runApp(const TelecomClubApp());
}

class TelecomClubApp extends StatelessWidget {
  const TelecomClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: AuthService.instance),
        ChangeNotifierProvider.value(value: AcademicService.instance),
        ChangeNotifierProvider.value(value: ResourceService.instance),
        ChangeNotifierProvider.value(value: CommunityService.instance),
      ],
      child: MaterialApp(
        title: 'Telecommunication Club',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/',
        onGenerateRoute: AppRouter.onGenerateRoute,
        scrollBehavior: const _AppScrollBehavior(),
      ),
    );
  }
}

/// Lets desktop users drag-scroll the page, in addition to the wheel.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}