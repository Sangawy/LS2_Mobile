import 'package:flutter/material.dart';

class CommonSliverAppBar extends StatelessWidget {
  final String? title;
  final Widget? flexibleSpace;
  final List<Widget>? actions;
  final double expandedHeight;
  final bool pinned;
  final bool floating;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Widget? leading;
  final bool large;

  const CommonSliverAppBar({
    super.key,
    this.title,
    this.flexibleSpace,
    this.actions,
    this.expandedHeight = 200.0,
    this.pinned = true,
    this.floating = false,
    this.backgroundColor,
    this.foregroundColor,
    this.leading,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (large) {
      return SliverAppBar.large(
        title: title != null
            ? Text(
                title!,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
        actions: actions,
        leading: leading,
        pinned: pinned,
        floating: floating,
        backgroundColor: backgroundColor ?? colorScheme.surface,
        foregroundColor: foregroundColor ?? colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 4.0,
        surfaceTintColor: colorScheme.surfaceTint,
        flexibleSpace: flexibleSpace,
      );
    }

    return SliverAppBar(
      expandedHeight: expandedHeight,
      pinned: pinned,
      floating: floating,
      leading: leading,
      backgroundColor: backgroundColor ?? colorScheme.surface,
      foregroundColor: foregroundColor ?? colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 4.0,
      surfaceTintColor: colorScheme.surfaceTint,
      centerTitle: true,
      title: title != null
          ? LayoutBuilder(
              builder: (context, constraints) {
                // Only show title when app bar is collapsed
                // constraints.biggest.height will be around 56 when collapsed
                final isCollapsed = constraints.biggest.height <= 100;
                return AnimatedOpacity(
                  opacity: isCollapsed ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    title!,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            )
          : null,
      flexibleSpace: flexibleSpace,
      actions: actions,
    );
  }
}
