import 'package:flutter/material.dart';

import '../theme.dart';
import 'responsive.dart';
import 'site_footer.dart';
import 'site_nav_bar.dart';

/// Shared page chrome: sticky navigation, scrolling content and footer.
class SiteScaffold extends StatefulWidget {
  const SiteScaffold({
    super.key,
    required this.currentPath,
    required this.sections,
    this.hero,
    this.backgroundColor,
  });

  final String currentPath;
  final List<Widget> sections;

  /// When provided, the hero is rendered edge-to-edge behind the nav bar.
  final Widget? hero;
  final Color? backgroundColor;

  @override
  State<SiteScaffold> createState() => _SiteScaffoldState();
}

class _SiteScaffoldState extends State<SiteScaffold> {
  final ScrollController _controller = ScrollController();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleScroll);
  }

  void _handleScroll() {
    final scrolled = _controller.offset > 12;
    if (scrolled != _scrolled) {
      setState(() => _scrolled = scrolled);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navSpace = (context.isMobile ? 68.0 : AppTheme.navHeight) + 16;
    return Scaffold(
      backgroundColor: widget.backgroundColor ?? AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Scrollbar(
              controller: _controller,
              child: SingleChildScrollView(
                controller: _controller,
                child: Column(
                  children: [
                    if (widget.hero != null)
                      widget.hero!
                    else
                      SizedBox(height: navSpace),
                    ...widget.sections,
                    const SiteFooter(),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SiteNavBar(
              currentPath: widget.currentPath,
              overHero: widget.hero != null,
              scrolled: _scrolled,
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard top padding for pages that open with a light header section.
double lightHeaderTopPadding(BuildContext context) =>
    (context.isMobile ? 68.0 : AppTheme.navHeight) + 40;

/// Standard top padding for dark hero sections that sit behind the nav.
double heroTopPadding(BuildContext context) =>
    (context.isMobile ? 68.0 : AppTheme.navHeight) + (context.isMobile ? 44 : 72);
