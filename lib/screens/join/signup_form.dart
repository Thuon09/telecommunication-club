import 'package:flutter/material.dart';

import '../../data/courses.dart';
import '../../models/member.dart';
import '../../services/membership_service.dart';
import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/buttons.dart';

class SignupForm extends StatefulWidget {
  const SignupForm({super.key, this.initialInterest});

  final String? initialInterest;

  @override
  State<SignupForm> createState() => _SignupFormState();
}

class _SignupFormState extends State<SignupForm> {
  static const String _undecided = 'Not sure yet — help me choose';
  static const List<String> _experienceOptions = [
    'Student',
    'Career switcher',
    'Early-career engineer (0–3 yrs)',
    'Experienced engineer (3+ yrs)',
    'Other',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _goalsController = TextEditingController();

  late String _interest;
  String _experience = _experienceOptions.first;
  bool _newsletter = true;
  bool _acceptedTerms = false;
  bool _termsError = false;
  bool _submitting = false;
  String? _error;
  Member? _createdMember;

  List<String> get _interestOptions => [...courseCategories, _undecided];

  @override
  void initState() {
    super.initState();
    final requested = widget.initialInterest;
    _interest = requested != null && courseCategories.contains(requested)
        ? requested
        : _undecided;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _goalsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_acceptedTerms) {
      setState(() => _termsError = true);
    }
    if (!formValid || !_acceptedTerms) return;

    setState(() {
      _submitting = true;
      _error = null;
      _termsError = false;
    });

    final member = Member(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      interest: _interest,
      experience: _experience,
      goals: _goalsController.text.trim(),
      newsletter: _newsletter,
      joinedAt: DateTime.now(),
    );

    final result = await MembershipService.instance.register(member);
    if (!mounted) return;

    setState(() {
      _submitting = false;
      if (result.isSuccess) {
        _createdMember = member;
      } else {
        _error = result.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final created = _createdMember;
    if (created != null) {
      return _SuccessView(
        member: created,
        membershipNumber: MembershipService.instance.membershipNumberFor(
          created,
        ),
        onBrowse: () => goTo(context, '/courses'),
        onHome: () => goTo(context, '/'),
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FREE MEMBERSHIP',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primary,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Create your member profile',
            style: Theme.of(
              context,
            ).textTheme.headlineLarge?.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 8),
          Text(
            'It takes about a minute. Tell us what you are interested in and what you would like to learn.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 26),
          if (_error != null) ...[
            _ErrorBanner(message: _error!),
            const SizedBox(height: 18),
          ],
          _Field(
            label: 'Full name',
            child: TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'e.g. Aisha Bello'),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Please tell us your name.';
                if (name.length < 2) return 'That name looks a little short.';
                return null;
              },
            ),
          ),
          const SizedBox(height: 18),
          _Field(
            label: 'Email address',
            child: TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'you@example.com',
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'We need an email to reach you.';
                final valid = RegExp(
                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                ).hasMatch(email);
                if (!valid) return 'Please enter a valid email address.';
                return null;
              },
            ),
          ),
          const SizedBox(height: 18),
          _Field(
            label: 'Phone number',
            optional: true,
            child: TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: '+1 555 000 0000',
              ),
              validator: (value) {
                final phone = value?.trim() ?? '';
                if (phone.isEmpty) return null;
                final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                if (digits.length < 7 || digits.length > 15) {
                  return 'Please enter a valid phone number.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 18),
          _Field(
            label: 'Main area of interest',
            child: DropdownButtonFormField<String>(
              initialValue: _interest,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              icon: const Icon(Icons.expand_more_rounded, size: 20),
              decoration: const InputDecoration(),
              items: [
                for (final option in _interestOptions)
                  DropdownMenuItem(
                    value: option,
                    child: Text(
                      option,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _interest = value);
              },
            ),
          ),
          const SizedBox(height: 18),
          _Field(
            label: 'Where are you now?',
            child: DropdownButtonFormField<String>(
              initialValue: _experience,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              icon: const Icon(Icons.expand_more_rounded, size: 20),
              decoration: const InputDecoration(),
              items: [
                for (final option in _experienceOptions)
                  DropdownMenuItem(
                    value: option,
                    child: Text(
                      option,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _experience = value);
              },
            ),
          ),
          const SizedBox(height: 18),
          _Field(
            label: 'What do you want to learn?',
            optional: true,
            child: TextFormField(
              controller: _goalsController,
              minLines: 3,
              maxLines: 5,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText:
                    'e.g. I want to move from IT support into RF planning…',
              ),
            ),
          ),
          const SizedBox(height: 20),
          _CheckRow(
            value: _newsletter,
            onChanged: (value) => setState(() => _newsletter = value),
            label: 'I would like updates about new subjects and study materials.',
          ),
          const SizedBox(height: 12),
          _CheckRow(
            value: _acceptedTerms,
            onChanged: (value) => setState(() {
              _acceptedTerms = value;
              if (value) _termsError = false;
            }),
            label: 'I agree to the club code of conduct and privacy policy.',
            hasError: _termsError,
          ),
          if (_termsError)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 30),
              child: Text(
                'Please accept the code of conduct to join.',
                style: TextStyle(fontSize: 12, color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 22),
          GradientButton(
            label: _submitting
                ? 'Creating your membership…'
                : 'Join the club',
            icon: _submitting ? null : Icons.arrow_forward_rounded,
            expanded: true,
            onPressed: _submitting ? null : _submit,
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Free forever. No payment details required.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.optional = false,
  });

  final String label;
  final Widget child;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (optional) ...[
              const SizedBox(width: 6),
              Text(
                'optional',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.value,
    required this.onChanged,
    required this.label,
    this.hasError = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Checkbox(
            value: value,
            onChanged: (checked) => onChanged(checked ?? false),
            side: BorderSide(
              color: hasError ? AppColors.danger : AppColors.border,
              width: 1.4,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 17,
            color: AppColors.danger,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({
    required this.member,
    required this.membershipNumber,
    required this.onBrowse,
    required this.onHome,
  });

  final Member member;
  final String membershipNumber;
  final VoidCallback onBrowse;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final firstName = member.fullName.split(' ').first;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 18),
            child: child,
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              shape: BoxShape.circle,
              boxShadow: AppTheme.glowShadow,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'You are in, $firstName.',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontSize: 30,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your profile is saved and your interest in ${member.interest} is noted. You can now explore the curriculum and browse the study materials.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 14.5,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF1F7FE), Color(0xFFF7FAFE)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.badge_outlined,
                    size: 19,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEMBERSHIP NUMBER',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        letterSpacing: 1.3,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      membershipNumber,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                const Icon(
                  Icons.verified_rounded,
                  size: 20,
                  color: AppColors.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'WHAT HAPPENS NEXT',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.3,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          const _NextStep(
            icon: Icons.menu_book_rounded,
            title: 'Explore the curriculum',
            detail: 'Browse subjects by academic year and semester.',
          ),
          const _NextStep(
            icon: Icons.folder_open_rounded,
            title: 'Open a subject',
            detail: 'Check its chapters, lessons and attached slides or PDFs.',
          ),
          const _NextStep(
            icon: Icons.groups_2_outlined,
            title: 'Share materials',
            detail: 'Engineers and admins can upload slides or PDFs to a subject.',
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              GradientButton(
                label: 'Explore courses',
                icon: Icons.arrow_forward_rounded,
                onPressed: onBrowse,
              ),
              OutlinedButton(
                onPressed: onHome,
                child: const Text('Back to home'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Note: this profile is stored in your browser on this device.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
