import 'package:flutter/material.dart';

import '../theme.dart';

abstract final class Breakpoints {
  static const double mobile = 700;
  static const double tablet = 1024;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isMobile => screenWidth < Breakpoints.mobile;

  bool get isTablet =>
      screenWidth >= Breakpoints.mobile && screenWidth < Breakpoints.tablet;

  bool get isDesktop => screenWidth >= Breakpoints.tablet;

  bool get reduceMotion => MediaQuery.maybeOf(this)?.disableAnimations ?? false;
}

double horizontalPaddingFor(double width) {
  if (width < Breakpoints.mobile) return 20;
  if (width < Breakpoints.tablet) return 32;
  return 48;
}

/// Centres page content and applies responsive horizontal padding.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppTheme.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = horizontalPaddingFor(constraints.maxWidth);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth + horizontal * 2,
            ),
            child: Padding(
              padding:
                  padding ??
                  EdgeInsets.symmetric(horizontal: horizontal),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Adds a consistent vertical rhythm between page sections.
class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.child,
    this.top = 88,
    this.bottom = 88,
    this.color,
    this.gradient,
    this.border,
    this.backgroundDecoration,
  });

  final Widget child;
  final double top;
  final double bottom;
  final Color? color;
  final Gradient? gradient;
  final Border? border;
  final Decoration? backgroundDecoration;

  @override
  Widget build(BuildContext context) {
    final compact = context.isMobile;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: compact ? top * 0.62 : top,
        bottom: compact ? bottom * 0.62 : bottom,
      ),
      decoration:
          backgroundDecoration ??
          (color != null || gradient != null || border != null
              ? BoxDecoration(
                  color: color,
                  gradient: gradient,
                  border: border,
                )
              : null),
      child: child,
    );
  }
}
