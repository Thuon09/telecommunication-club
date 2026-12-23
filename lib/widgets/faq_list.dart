import 'package:flutter/material.dart';

import '../data/site_data.dart';
import '../theme.dart';

class FaqList extends StatelessWidget {
  const FaqList({super.key, required this.items, this.dark = false});

  final List<Faq> items;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 12),
            child: _FaqTile(item: items[i], dark: dark),
          ),
      ],
    );
  }
}

class _FaqTile extends StatefulWidget {
  const _FaqTile({required this.item, required this.dark});

  final Faq item;
  final bool dark;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _open
              ? AppColors.accent.withValues(alpha: dark ? 0.5 : 0.55)
              : (dark ? Colors.white.withValues(alpha: 0.1) : AppColors.border),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.item.question,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15.5,
                          height: 1.45,
                          color: dark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    AnimatedRotation(
                      turns: _open ? 0.125 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: _open
                              ? AppColors.accent.withValues(alpha: 0.14)
                              : (dark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : AppColors.surfaceMuted),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: _open
                              ? AppColors.accent
                              : (dark
                                    ? Colors.white70
                                    : AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _open
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12, right: 32),
                          child: Text(
                            widget.item.answer,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  height: 1.65,
                                  color: dark
                                      ? Colors.white.withValues(alpha: 0.64)
                                      : AppColors.textSecondary,
                                ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
