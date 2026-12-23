import 'package:flutter/material.dart';

import '../widgets/site_scaffold.dart';
import 'join/join_content.dart';

class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key, this.initialInterest});

  /// Pre-selects a track when the visitor arrives from a course page.
  final String? initialInterest;

  @override
  Widget build(BuildContext context) {
    return SiteScaffold(
      currentPath: '/join',
      sections: [JoinContent(initialInterest: initialInterest)],
    );
  }
}
