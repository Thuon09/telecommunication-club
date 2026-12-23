import 'package:flutter/material.dart';

import '../../data/courses.dart';
import '../../theme.dart';
import '../../widgets/responsive.dart';

class CourseFilterBar extends StatelessWidget {
  const CourseFilterBar({
    super.key,
    required this.selectedCategory,
    required this.selectedLevel,
    required this.resultCount,
    required this.hasFilters,
    required this.onCategoryChanged,
    required this.onLevelChanged,
    required this.onClear,
  });

  final String selectedCategory;
  final String selectedLevel;
  final int resultCount;
  final bool hasFilters;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onLevelChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'DOMAIN',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                if (hasFilters)
                  TextButton(
                    onPressed: onClear,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('Clear all filters'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill(
                  label: 'All courses',
                  selected: selectedCategory == 'All',
                  onTap: () => onCategoryChanged('All'),
                ),
                for (final category in courseCategories)
                  FilterPill(
                    label: category,
                    icon: categoryIcon(category),
                    selected: selectedCategory == category,
                    onTap: () => onCategoryChanged(category),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final levelFilters = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'LEVEL',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.4,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    FilterPill(
                      label: 'Any level',
                      selected: selectedLevel == 'All',
                      compact: true,
                      onTap: () => onLevelChanged('All'),
                    ),
                    for (final level in courseLevels)
                      FilterPill(
                        label: level,
                        selected: selectedLevel == level,
                        compact: true,
                        onTap: () => onLevelChanged(level),
                      ),
                  ],
                );
                final count = Text(
                  '$resultCount ${resultCount == 1 ? 'course' : 'courses'} found',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                );
                if (constraints.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [levelFilters, const SizedBox(height: 12), count],
                  );
                }
                return Row(
                  children: [Expanded(child: levelFilters), count],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class FilterPill extends StatefulWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool compact;

  @override
  State<FilterPill> createState() => _FilterPillState();
}

class _FilterPillState extends State<FilterPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 13 : 15,
            vertical: widget.compact ? 8 : 9,
          ),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primary
                : (_hovered ? AppColors.surfaceMuted : Colors.white),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: active
                  ? AppColors.primary
                  : (_hovered ? AppColors.accent : AppColors.border),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 14,
                  color: active ? Colors.white : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: widget.compact ? 12.5 : 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
