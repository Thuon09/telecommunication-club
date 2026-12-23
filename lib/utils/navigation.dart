import 'package:flutter/material.dart';

import '../theme.dart';

/// Green success snackbar with a check icon, shown after sign-up/sign-in.
SnackBar successSnackBar(String message) {
  return SnackBar(
    backgroundColor: AppColors.success,
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 3),
    content: Row(
      children: [
        const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Red error snackbar with an error icon.
SnackBar errorSnackBar(String message) {
  return SnackBar(
    backgroundColor: AppColors.danger,
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 4),
    content: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Pushes a named route, avoiding duplicate entries when the user taps the
/// link for the page they are already on.
void goTo(BuildContext context, String route) {
  final current = ModalRoute.of(context)?.settings.name;
  if (current == route) return;
  Navigator.of(context).pushNamed(route);
}

void showComingSoon(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('$feature is coming soon. Join the club to hear first.'),
        duration: const Duration(seconds: 3),
      ),
    );
}
