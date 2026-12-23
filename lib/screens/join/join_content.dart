import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/responsive.dart';
import 'membership_panel.dart';
import 'signup_form.dart';

class JoinContent extends StatelessWidget {
  const JoinContent({super.key, this.initialInterest});

  final String? initialInterest;

  @override
  Widget build(BuildContext context) {
    return Section(
      top: 30,
      bottom: 76,
      child: ContentWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            if (!wide) {
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    const MembershipPanel(compact: true),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: SignupForm(initialInterest: initialInterest),
                    ),
                  ],
                ),
              );
            }

            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.border),
                boxShadow: AppTheme.cardShadow,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(width: 384, child: MembershipPanel()),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: SignupForm(initialInterest: initialInterest),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
