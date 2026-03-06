import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/auth_provider.dart';
import '../../system/providers/home_provider.dart';
import 'notification_badge.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final bool showLogoAndUser;
  final bool showLogoAsLeading;
  final VoidCallback? onLeadingTap;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final PreferredSizeWidget? bottom;
  final double? elevation;
  final bool forceMaterial3;
  final bool showNotifications;

  const CommonAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.showLogoAndUser = false,
    this.showLogoAsLeading = false,
    this.onLeadingTap,
    this.backgroundColor,
    this.foregroundColor,
    this.bottom,
    this.elevation,
    this.forceMaterial3 = true,
    this.showNotifications = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget? leadingWidget = leading;
    if (showLogoAsLeading) {
      leadingWidget = _buildLogoButton(context, colorScheme);
    }

    // Build actions with notification badge if enabled
    List<Widget>? appBarActions = actions;
    if (appBarActions == null && showNotifications) {
      appBarActions = [
        NotificationBadge(iconColor: foregroundColor),
        const SizedBox(width: 8),
      ];
    } else if (appBarActions != null && showNotifications) {
      appBarActions = [
        ...appBarActions,
        NotificationBadge(iconColor: foregroundColor),
        const SizedBox(width: 8),
      ];
    }

    // Modern Material 3 AppBar
    return AppBar(
      title: showLogoAndUser
          ? _buildLogoAndUserInfo(context)
          : (title != null
              ? Text(
                  title!,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: foregroundColor ?? colorScheme.onSurface,
                  ),
                )
              : null),
      actions: appBarActions,
      leading: leadingWidget,
      centerTitle: centerTitle,
      backgroundColor: backgroundColor ?? colorScheme.surface,
      foregroundColor: foregroundColor ?? colorScheme.onSurface,
      elevation: elevation ?? 0,
      scrolledUnderElevation: 4.0,
      surfaceTintColor: colorScheme.surfaceTint,
      shadowColor: colorScheme.shadow.withValues(alpha: 0.1),
      bottom: bottom,
    );
  }

  Widget _buildLogoButton(BuildContext context, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: InkWell(
          onTap: onLeadingTap,
          borderRadius: BorderRadius.circular(12),
          child: _buildLogoImage(context, colorScheme),
        ),
      ),
    );
  }

  Widget _buildLogoImage(BuildContext context, ColorScheme colorScheme) {
    final homeProvider = context.watch<HomeProvider>();
    final logoUrl = homeProvider.companyInfo?.logoUrl;

    if (logoUrl != null && logoUrl.isNotEmpty) {
      return Image.network(
        logoUrl,
        height: 32,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            Image.asset('assets/images/Lsexpresslogo.png', height: 32),
      );
    }
    return Image.asset('assets/images/Lsexpresslogo.png', height: 32);
  }

  Widget _buildLogoAndUserInfo(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        if (!showLogoAsLeading) ...[
          _buildLogoImage(context, colorScheme),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Welcome back,',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                user?.nameEn ?? 'User',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0.0));
}
