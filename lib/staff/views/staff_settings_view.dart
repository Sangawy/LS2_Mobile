import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/auth_provider.dart';
import 'whatsapp_settings_view.dart';
import 'manage_users_view.dart';
import 'manage_slides_view.dart';

class StaffSettingsView extends StatefulWidget {
  const StaffSettingsView({super.key});

  @override
  State<StaffSettingsView> createState() => _StaffSettingsViewState();
}

class _StaffSettingsViewState extends State<StaffSettingsView> {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    // Direct access check
    final isAdmin = user?.roleId == 1 ||
        ['ADMIN', 'SUPER ADMIN'].contains(user?.roleName?.toUpperCase().trim());

    if (!isAdmin) {
      return const Scaffold(
        body: Center(child: Text('Access Denied. Admins Only.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text('Management Hub',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF455A64),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System Configuration',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3142),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Select a module to manage your application.',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 24),

            // Grid of Management Cards
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _buildDashboardCard(
                  title: 'WhatsApp',
                  subtitle: 'Automation',
                  icon: Icons.chat_bubble_outline_rounded,
                  color: const Color(0xFF25D366),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const WhatsAppSettingsView()),
                  ),
                ),
                _buildDashboardCard(
                  title: 'Users',
                  subtitle: 'Staff Roles',
                  icon: Icons.people_alt_rounded,
                  color: const Color(0xFF7B88EF),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ManageUsersView()),
                  ),
                ),
                _buildDashboardCard(
                  title: 'Promotions',
                  subtitle: 'Slides',
                  icon: Icons.view_carousel_rounded,
                  color: const Color(0xFFF4A143),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ManageSlidesView()),
                  ),
                ),
                _buildDashboardCard(
                  title: 'App Info',
                  subtitle: 'v1.0.0+1',
                  icon: Icons.info_outline_rounded,
                  color: Colors.blueGrey,
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'LS2 Logistics',
                      applicationVersion: '1.0.0+1',
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF2D3142),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
