import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/auth_provider.dart';
import '../../system/providers/shipment_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final shipmentProvider = context.watch<ShipmentProvider>();
    final user = authProvider.user;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (user == null) {
      return Scaffold(
        body: Center(
          child: Text(
            'Not logged in',
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    final bool isStaff = user.userType == 'user';

    int totalShipments = 0;
    int arrived = 0;
    int notArrived = 0;

    if (isStaff) {
      totalShipments = shipmentProvider.allStaffShipments.length;
      arrived = shipmentProvider.allStaffShipments
          .where((s) => s.statusCode.toUpperCase() == 'DELIVERED')
          .length;
      notArrived = totalShipments - arrived;
    } else {
      totalShipments = shipmentProvider.newShipments.length +
          shipmentProvider.dispatchedShipments.length +
          shipmentProvider.arrivedShipments.length;
      arrived = shipmentProvider.arrivedShipments.length;
      notArrived = totalShipments - arrived;
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            pinned: true,
            stretch: true,
            backgroundColor: colorScheme.surface,
            surfaceTintColor: colorScheme.surfaceTint,
            expandedHeight: 280,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  // Navigate to settings
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.blurBackground,
              ],
              title: Text(
                user.nameEn
                    .toLowerCase()
                    .split(' ')
                    .map((e) => e.capitalize())
                    .join(' '),
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Decorative background
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colorScheme.primaryContainer.withValues(alpha: 0.3),
                          colorScheme.surface,
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),
                        Hero(
                          tag: 'profile_avatar',
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.surface,
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                                width: 1,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: colorScheme.primaryContainer,
                              child: Text(
                                user.nameEn.isNotEmpty
                                    ? user.nameEn[0].toUpperCase()
                                    : 'U',
                                style: TextStyle(
                                  fontSize: 40,
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 50), // Spacer for title
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Stats
                  _buildStatsRow(totalShipments, arrived, notArrived, isStaff,
                      colorScheme, theme),
                  const SizedBox(height: 24),

                  // Sections
                  _buildSectionHeader(
                      'Personal Information', theme, colorScheme),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        if (user.userType == 'user')
                          _buildListTile(
                            Icons.store_outlined,
                            'Assigned Warehouse',
                            'Dohuk Hub',
                            colorScheme,
                            theme,
                          ),
                        if (user.mobil.isNotEmpty)
                          _buildListTile(
                            Icons.phone_outlined,
                            'Phone Number',
                            user.mobil,
                            colorScheme,
                            theme,
                            onTap: () => _launchWhatsApp(context, user.mobil),
                            trailingIcon: FontAwesomeIcons.whatsapp,
                            trailingColor: const Color(0xFF25D366),
                          ),
                        _buildListTile(
                          Icons.location_on_outlined,
                          'Address',
                          user.address ?? 'Iraq, Dohuk',
                          colorScheme,
                          theme,
                        ),
                        _buildListTile(
                          Icons.qr_code,
                          'Code',
                          user.logo,
                          colorScheme,
                          theme,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _buildSectionHeader('Account', theme, colorScheme),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        _buildListTile(
                          Icons.security,
                          'Security',
                          'Password & Biometrics',
                          colorScheme,
                          theme,
                        ),
                        _buildListTile(
                          Icons.language,
                          'Language',
                          'English',
                          colorScheme,
                          theme,
                        ),
                        _buildListTile(
                          Icons.logout,
                          'Logout',
                          'Sign out of device',
                          colorScheme,
                          theme,
                          titleColor: colorScheme.error,
                          iconColor: colorScheme.error,
                          onTap: () => _showLogoutDialog(context, colorScheme),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
      String title, ThemeData theme, ColorScheme colorScheme) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildListTile(
    IconData icon,
    String title,
    String subtitle,
    ColorScheme colorScheme,
    ThemeData theme, {
    bool isLast = false,
    Color? iconColor,
    Color? titleColor,
    IconData? trailingIcon,
    Color? trailingColor,
    VoidCallback? onTap,
  }) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:
                  (iconColor ?? colorScheme.secondary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor ?? colorScheme.secondary),
          ),
          title: Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: titleColor ?? colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.outline,
            ),
          ),
          trailing: trailingIcon != null
              ? Icon(trailingIcon, color: trailingColor)
              : const Icon(Icons.chevron_right, size: 16),
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: 56,
            endIndent: 16,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
      ],
    );
  }

  Widget _buildStatsRow(int total, int arrived, int notArrived, bool isStaff,
      ColorScheme scheme, ThemeData theme) {
    return SizedBox(
      height: 110,
      child: Row(
        children: [
          Expanded(
              child: _buildStatCard('Total', total, Icons.inventory_2,
                  scheme.primaryContainer, scheme.onPrimaryContainer, theme)),
          const SizedBox(width: 8),
          Expanded(
              child: _buildStatCard('Arrived', arrived, Icons.check_circle,
                  scheme.tertiaryContainer, scheme.onTertiaryContainer, theme)),
          const SizedBox(width: 8),
          Expanded(
              child: _buildStatCard(
                  'Pending',
                  notArrived,
                  Icons.pending,
                  scheme.secondaryContainer,
                  scheme.onSecondaryContainer,
                  theme)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int value, IconData icon, Color bg,
      Color fg, ThemeData theme) {
    return Card(
      elevation: 0,
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: fg, size: 28),
          const SizedBox(height: 8),
          Text(
            value.toString(),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchWhatsApp(BuildContext context, String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final url = Uri.parse("https://wa.me/$cleanPhone");
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch WhatsApp')));
    }
  }

  void _showLogoutDialog(BuildContext context, ColorScheme colorScheme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton.tonal(
              style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer),
              onPressed: () {
                Navigator.pop(context);
                context.read<AuthProvider>().logout();
                // Navigator pop to ensure we go back to root if nested
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Logout')),
        ],
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
