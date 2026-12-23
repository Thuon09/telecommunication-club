import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/backgrounds.dart';
import '../../widgets/responsive.dart';

class CoursesHeader extends StatelessWidget {
  const CoursesHeader({
    super.key,
    required this.searchController,
    required this.onSearch,
    required this.onClearSearch,
    this.subjectCount = 0,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final int subjectCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF1F6FC)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: GridPainter(
                  color: Color(0x070B3D91),
                  spacing: 48,
                ),
              ),
            ),
          ),
          const Positioned(
            right: -120,
            top: -160,
            child: GlowOrb(size: 420, opacity: 0.16),
          ),
          Section(
            top: 40,
            bottom: 52,
            child: ContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Breadcrumb(
                    onHome: () => goTo(context, '/'),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'COURSE CATALOGUE',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Find your next telecom skill',
                    style:
                        (context.isMobile
                                ? Theme.of(context).textTheme.headlineLarge
                                : Theme.of(context).textTheme.displaySmall)
                            ?.copyWith(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Text(
                      'Every subject from the Telecom Club curriculum, loaded live from the database. Search by subject name, code, or professor, or filter by academic year and semester.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  _SearchField(
                    controller: searchController,
                    onChanged: onSearch,
                    onClear: onClearSearch,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      _HeaderStat(
                        icon: Icons.menu_book_rounded,
                        label: '${subjectCount > 0 ? subjectCount : ''} subjects'
                            .trim(),
                      ),
                      const _HeaderStat(
                        icon: Icons.calendar_month_outlined,
                        label: '5 academic years',
                      ),
                      const _HeaderStat(
                        icon: Icons.layers_outlined,
                        label: 'Semester 1 & 2',
                      ),
                      const _HeaderStat(
                        icon: Icons.folder_open_outlined,
                        label: 'Free to browse',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: AppColors.textMuted,
    );
    return Row(
      children: [
        InkWell(
          onTap: onHome,
          borderRadius: BorderRadius.circular(4),
          child: Text(
            'Home',
            style: style?.copyWith(color: AppColors.primary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text('/', style: style),
        ),
        Text('Courses', style: style),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 15,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Search subjects, codes, professors...',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 6, right: 2),
              child: Icon(Icons.search_rounded, size: 21),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: onClear,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
          ),
        ),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 7),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
