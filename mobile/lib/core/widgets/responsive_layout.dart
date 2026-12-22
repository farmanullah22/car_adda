import 'package:flutter/material.dart';

class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double mobileMax = 640;
  static const double tabletMax = 1024;

  static bool isMobile(BuildContext context) => MediaQuery.sizeOf(context).width < mobileMax;
  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= mobileMax && w < tabletMax;
  }

  static bool isDesktop(BuildContext context) => MediaQuery.sizeOf(context).width >= tabletMax;
  static bool useSideRail(BuildContext context) => MediaQuery.sizeOf(context).width >= 840;
}

/// Centers content cleanly on tablets/desktops while staying full-bleed on phones.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

/// Responsive grid builder that adapts columns smoothly from 320px phones to wide desktops.
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double spacing;
  final double mainAxisExtent;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 165,
    this.maxColumns = 4,
    this.spacing = 12,
    this.mainAxisExtent = 132,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final rawCols = ((width + spacing) / (minItemWidth + spacing)).floor();
        final cols = rawCols.clamp(1, maxColumns);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: children.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            mainAxisExtent: mainAxisExtent,
          ),
          itemBuilder: (_, index) => children[index],
        );
      },
    );
  }
}
