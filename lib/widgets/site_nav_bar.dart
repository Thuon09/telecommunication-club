import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/navigation.dart';
import 'backgrounds.dart';
import 'buttons.dart';
import 'responsive.dart';

class NavDestination {
  const NavDestination(this.label, this.route);

  final String label;
  final String route;
}

const List<NavDestination> navDestinations = [
  NavDestination('Home', '/'),
  NavDestination('Courses', '/courses'),
  NavDestination('Learning', '/learning'),
  NavDestination('About', '/about'),
];

class SiteNavBar extends StatelessWidget {
  const SiteNavBar({
    super.key,
    required this.currentPath,
    this.overHero = false,
    this.scrolled = false,
  });

  final String currentPath;
  final bool overHero;
  final bool scrolled;

  bool _isActive(String route) {
    if (route == '/') return currentPath == '/';
    if (route == '/courses') {
      return currentPath == '/courses' || currentPath.startsWith('/course/');
    }
    if (route == '/learning') {
      return currentPath == '/learning' ||
          currentPath.startsWith('/year/') ||
          currentPath.startsWith('/semester/') ||
          currentPath.startsWith('/subject/') ||
          currentPath.startsWith('/chapter/') ||
          currentPath.startsWith('/lesson/');
    }
    return currentPath == route;
  }

  AuthService? _authOf(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<AuthService>(context, listen: listen);
    } catch (_) {
      // Widget tests may render SiteScaffold without providers.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final onDark = overHero && !scrolled;
    final auth = _authOf(context);
    final isAuthenticated = auth?.isAuthenticated ?? false;
    final foreground = onDark ? Colors.white : AppColors.textPrimary;
    final height = context.isMobile ? 68.0 : AppTheme.navHeight;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: onDark
            ? Colors.transparent
            : Colors.white.withValues(alpha: scrolled ? 0.96 : 1),
        border: Border(
          bottom: BorderSide(
            color: onDark
                ? Colors.transparent
                : (scrolled ? AppColors.border : Colors.transparent),
          ),
        ),
        boxShadow: !onDark && scrolled
            ? [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: ContentWidth(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPaddingFor(context.screenWidth),
          ),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                _Logo(
                  onTap: () {
                    if (currentPath != '/') goTo(context, '/');
                  },
                  foreground: foreground,
                  dark: onDark,
                ),
                const Spacer(),
                if (!context.isMobile) ...[
                  ...navDestinations.map(
                    (destination) => _NavLink(
                      label: destination.label,
                      active: _isActive(destination.route),
                      onDark: onDark,
                      onTap: () {
                        if (!_isActive(destination.route)) {
                          goTo(context, destination.route);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 20),
                  const _NavDivider(),
                  const SizedBox(width: 12),
                  if (isAuthenticated)
                    _AccountMenu(auth: auth!, onDark: onDark)
                  else ...[
                    _SignInButton(
                      onDark: onDark,
                      onPressed: () => goTo(context, '/login'),
                    ),
                    const SizedBox(width: 8),
                    _JoinButton(
                      label: 'Sign up',
                      onDark: onDark,
                      onPressed: () => goTo(context, '/register'),
                    ),
                  ],
                ] else ...[
                  if (context.screenWidth > 380)
                    _JoinButton(
                      label: isAuthenticated ? 'Profile' : 'Sign up',
                      onDark: onDark,
                      onPressed: () => goTo(
                        context,
                        isAuthenticated ? '/profile' : '/register',
                      ),
                      compact: true,
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Open menu',
                    onPressed: () => _openMenu(context, onDark),
                    icon: Icon(Icons.menu_rounded, color: foreground),
                    style: IconButton.styleFrom(
                      backgroundColor: onDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.surfaceMuted,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openMenu(BuildContext context, bool onDark) {
    final auth = _authOf(context, listen: false);
    final isAuthenticated = auth?.isAuthenticated ?? false;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            24 + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ...navDestinations.map(
                (destination) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: _isActive(destination.route)
                        ? AppColors.primary.withValues(alpha: 0.06)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        if (!_isActive(destination.route)) {
                          goTo(context, destination.route);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _iconFor(destination.route),
                              size: 20,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 14),
                            Text(
                              destination.label,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (isAuthenticated) ...[
                GradientButton(
                  label: 'My profile',
                  icon: Icons.person_rounded,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    goTo(context, '/profile');
                  },
                ),
                if (auth?.isAdmin ?? false) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      goTo(context, '/admin');
                    },
                    child: const Text('Admin dashboard'),
                  ),
                ],
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await auth?.signOut();
                    if (context.mounted) goTo(context, '/');
                  },
                  child: const Text('Sign out'),
                ),
              ] else ...[
                GradientButton(
                  label: 'Sign up',
                  icon: Icons.arrow_forward_rounded,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    goTo(context, '/register');
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    goTo(context, '/login');
                  },
                  child: const Text('Sign in'),
                ),
              ],
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close menu'),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _iconFor(String route) {
    switch (route) {
      case '/courses':
        return Icons.menu_book_rounded;
      case '/learning':
        return Icons.school_rounded;
      case '/about':
        return Icons.diversity_3_rounded;
      default:
        return Icons.home_rounded;
    }
  }
}

class _Logo extends StatelessWidget {
  const _Logo({
    required this.onTap,
    required this.foreground,
    required this.dark,
  });

  final VoidCallback onTap;
  final Color foreground;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.brandGradient,
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: GridPainter(
                        color: Color(0x1AFFFFFF),
                        spacing: 10,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.cell_tower_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Telecom Club',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'LEARN · CONNECT · BUILD',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 8.5,
                    letterSpacing: 1.5,
                    color: dark
                        ? Colors.white.withValues(alpha: 0.55)
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
    required this.onDark,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool onDark;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.onDark
        ? Colors.white.withValues(alpha: widget.active || _hovered ? 1 : 0.72)
        : (widget.active ? AppColors.primary : AppColors.textSecondary);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: widget.active ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 2,
                width: widget.active || _hovered ? 18 : 0,
                decoration: BoxDecoration(
                  gradient: AppTheme.accentGradient,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDivider extends StatelessWidget {
  const _NavDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 22, color: AppColors.border);
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({
    required this.onDark,
    required this.onPressed,
    this.compact = false,
    this.label = 'Join the club',
  });

  final bool onDark;
  final VoidCallback onPressed;
  final bool compact;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size(0, compact ? 42 : 46),
        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 22),
        backgroundColor: onDark ? Colors.white : AppColors.primary,
        foregroundColor: onDark ? AppColors.navy : Colors.white,
      ),
      child: Text(
        compact && label.length > 6 ? label.split(' ').first : label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 14,
          color: onDark ? AppColors.navy : Colors.white,
        ),
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  const _SignInButton({required this.onDark, required this.onPressed});

  final bool onDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: onDark ? Colors.white : AppColors.textPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      child: Text(
        'Sign in',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: onDark ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.auth, required this.onDark});

  final AuthService auth;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;
    final initials = (user?.initials.isNotEmpty ?? false)
        ? user!.initials
        : 'U';

    return PopupMenuButton<String>(
      tooltip: 'Account',
      onSelected: (value) async {
        switch (value) {
          case 'profile':
            goTo(context, '/profile');
          case 'admin':
            goTo(context, '/admin');
          case 'signout':
            await auth.signOut();
            if (context.mounted) {
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/',
                (route) => false,
              );
            }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'profile',
          child: ListTile(
            leading: Icon(Icons.person_rounded),
            title: Text('My profile'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (auth.isAdmin)
          const PopupMenuItem(
            value: 'admin',
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings_rounded),
              title: Text('Admin dashboard'),
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        const PopupMenuItem(
          value: 'signout',
          child: ListTile(
            leading: Icon(Icons.logout_rounded),
            title: Text('Sign out'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
      child: CircleAvatar(
        radius: 19,
        backgroundColor: onDark
            ? Colors.white.withValues(alpha: 0.16)
            : AppColors.primary.withValues(alpha: 0.12),
        backgroundImage:
            (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
            ? NetworkImage(user.avatarUrl!)
            : null,
        child: (user?.avatarUrl == null || user!.avatarUrl!.isEmpty)
            ? Text(
                initials,
                style: TextStyle(
                  color: onDark ? Colors.white : AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              )
            : null,
      ),
    );
  }
}
