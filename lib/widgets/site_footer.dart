import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../utils/navigation.dart';
import 'backgrounds.dart';
import 'responsive.dart';

const String _ownerName = 'PHOEURN Sithuon';
const String _contactPhoneDisplay = '088 315 2641';
const String _contactPhoneUrl = 'tel:+855883152641';
const String _contactTelegramUrl = 'https://t.me/+855883152641';
const String _contactEmail = 'phoeurnsithuon@gmail.com';
const String _contactLinkedInUrl =
    'https://www.linkedin.com/in/phoeurn-sithuon-5a7941273/';
const String _contactGitHubUrl = 'https://github.com/Thuon09';

Future<void> _openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Ignore failures when no external handler is available.
  }
}

class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyDeep, Color(0xFF07203F)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: GridPainter(color: Color(0x08FFFFFF), spacing: 56),
              ),
            ),
          ),
          const Positioned(
            right: -120,
            top: -160,
            child: GlowOrb(size: 440, opacity: 0.14),
          ),
          ContentWidth(
            padding: EdgeInsets.only(
              top: 72,
              bottom: 28,
              left: horizontalPaddingFor(context.screenWidth),
              right: horizontalPaddingFor(context.screenWidth),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    if (!wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _BrandBlock(),
                          const SizedBox(height: 40),
                          const _LinkGroups(isNarrow: true),
                          const SizedBox(height: 40),
                          const _ContactBlock(),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(flex: 4, child: _BrandBlock()),
                        const SizedBox(width: 40),
                        const Expanded(
                          flex: 5,
                          child: _LinkGroups(isNarrow: false),
                        ),
                        const SizedBox(width: 48),
                        const Expanded(flex: 4, child: _ContactBlock()),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 56),
                const Divider(color: Color(0x1AFFFFFF), height: 1),
                const SizedBox(height: 24),
                const _LegalBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppTheme.brandGradient,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.cell_tower_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Telecom Club',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'A free learning hub for telecom engineering students, engineers and anyone interested in how networks work. Browse the curriculum and study the slides and PDFs attached to each subject.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.62),
            height: 1.7,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SocialButton(
              icon: Icons.mail_outline_rounded,
              tooltip: 'Email PHOEURN Sithuon',
              onTap: () => _openLink('mailto:$_contactEmail'),
            ),
            _SocialButton(
              icon: Icons.work_outline_rounded,
              tooltip: 'LinkedIn',
              onTap: () => _openLink(_contactLinkedInUrl),
            ),
            _SocialButton(
              icon: Icons.send_rounded,
              tooltip: 'Telegram',
              onTap: () => _openLink(_contactTelegramUrl),
            ),
            _SocialButton(
              icon: Icons.code_rounded,
              tooltip: 'GitHub',
              onTap: () => _openLink(_contactGitHubUrl),
            ),
          ],
        ),
      ],
    );
  }
}

class _LinkGroups extends StatelessWidget {
  const _LinkGroups({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final groups = [
      const _FooterColumn(
        title: 'Explore',
        links: [
          _FooterLink('Home', '/'),
          _FooterLink('Course catalogue', '/courses'),
          _FooterLink('Learning hub', '/learning'),
          _FooterLink('About the hub', '/about'),
        ],
      ),
      const _FooterColumn(
        title: 'Curriculum',
        links: [
          _FooterLink('All subjects', '/courses'),
          _FooterLink('Academic years', '/learning'),
          _FooterLink('Resource library', '/resources'),
          _FooterLink('Profile', '/join'),
        ],
      ),
      const _FooterColumn(
        title: 'More',
        links: [
          _FooterLink('FAQ', '/about'),
          _FooterLink('Community', '/community'),
          _FooterLink('Articles', '/articles'),
          _FooterLink('Join / sign up', '/join'),
        ],
      ),
    ];

    if (isNarrow) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final columnWidth = (constraints.maxWidth - 24) / 2;
          return Wrap(
            spacing: 24,
            runSpacing: 32,
            children: [
              for (final group in groups)
                SizedBox(width: columnWidth, child: group),
            ],
          );
        },
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          Expanded(child: groups[i]),
          if (i != groups.length - 1) const SizedBox(width: 16),
        ],
      ],
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.links});

  final String title;
  final List<_FooterLink> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.45),
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 16),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: _FooterLinkTile(link: link),
          ),
      ],
    );
  }
}

class _FooterLink {
  const _FooterLink(this.label, this.route);

  final String label;
  final String route;
}

class _FooterLinkTile extends StatefulWidget {
  const _FooterLinkTile({required this.link});

  final _FooterLink link;

  @override
  State<_FooterLinkTile> createState() => _FooterLinkTileState();
}

class _FooterLinkTileState extends State<_FooterLinkTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => goTo(context, widget.link.route),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 160),
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
            color: _hovered
                ? Colors.white
                : Colors.white.withValues(alpha: 0.66),
            fontSize: 14,
          ),
          child: Text(widget.link.label),
        ),
      ),
    );
  }
}

class _ContactBlock extends StatelessWidget {
  const _ContactBlock();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUESTIONS OR MATERIALS?',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.45),
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Have a question about a subject, or a PDF or slide deck to share? Contact PHOEURN Sithuon directly, or open a subject page to upload study materials if you are an engineer or admin.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.62),
            height: 1.65,
          ),
        ),
        const SizedBox(height: 16),
        _ContactLink(
          icon: Icons.phone_outlined,
          label: 'Phone',
          value: _contactPhoneDisplay,
          url: _contactPhoneUrl,
        ),
        _ContactLink(
          icon: Icons.send_outlined,
          label: 'Telegram',
          value: _ownerName,
          url: _contactTelegramUrl,
        ),
        _ContactLink(
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          value: _contactEmail,
          url: 'mailto:$_contactEmail',
        ),
        _ContactLink(
          icon: Icons.work_outline_rounded,
          label: 'LinkedIn',
          value: _ownerName,
          url: _contactLinkedInUrl,
        ),
        _ContactLink(
          icon: Icons.code_rounded,
          label: 'GitHub',
          value: 'Thuon09',
          url: _contactGitHubUrl,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _openLink('mailto:$_contactEmail'),
          icon: const Icon(Icons.mail_outline_rounded, size: 17),
          label: const Text('Email PHOEURN Sithuon'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
      ],
    );
  }
}

class _ContactLink extends StatefulWidget {
  const _ContactLink({
    required this.icon,
    required this.label,
    required this.value,
    required this.url,
  });

  final IconData icon;
  final String label;
  final String value;
  final String url;

  @override
  State<_ContactLink> createState() => _ContactLinkState();
}

class _ContactLinkState extends State<_ContactLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Tooltip(
        message: 'Open ${widget.label}',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openLink(widget.url),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: _hovered ? 0.11 : 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: _hovered ? 0.28 : 0.12),
                ),
              ),
              child: Row(
                children: [
                  Icon(widget.icon, size: 16, color: AppColors.accentSoft),
                  const SizedBox(width: 9),
                  Text(
                    '${widget.label}: ',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _hovered
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 13,
                    color: Colors.white.withValues(
                      alpha: _hovered ? 0.85 : 0.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalBar extends StatelessWidget {
  const _LegalBar();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Colors.white.withValues(alpha: 0.42),
      fontSize: 12.5,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 700;
        final legal = Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            _LegalLink(
              'Privacy',
              () => showComingSoon(context, 'Privacy policy'),
            ),
            _LegalLink('Terms', () => showComingSoon(context, 'Terms of use')),
            _LegalLink(
              'Code of conduct',
              () => showComingSoon(context, 'Code of conduct'),
            ),
          ],
        );
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('© 2026 Telecommunication Club', style: style),
              const SizedBox(height: 12),
              legal,
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Text('© 2026 Telecommunication Club', style: style),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '· A learning hub for telecom engineering.',
                      overflow: TextOverflow.ellipsis,
                      style: style?.copyWith(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            legal,
          ],
        );
      },
    );
  }
}

class _LegalLink extends StatefulWidget {
  const _LegalLink(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  State<_LegalLink> createState() => _LegalLinkState();
}

class _LegalLinkState extends State<_LegalLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: _hovered
                ? Colors.white
                : Colors.white.withValues(alpha: 0.42),
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatefulWidget {
  const _SocialButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_SocialButton> createState() => _SocialButtonState();
}

class _SocialButtonState extends State<_SocialButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: _hovered ? 0.14 : 0.06),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: Colors.white.withValues(alpha: _hovered ? 0.24 : 0.12),
              ),
            ),
            child: Icon(widget.icon, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
