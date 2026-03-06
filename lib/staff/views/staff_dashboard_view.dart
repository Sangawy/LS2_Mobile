import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/auth_provider.dart';
import '../../system/providers/shipment_provider.dart';
import 'staff_shipments_view.dart';
import 'qr_scanner_view.dart';
import '../../system/providers/theme_provider.dart';

import 'manage_persons_view.dart';
import 'manage_manifests_view.dart';
import 'manage_receipts_view.dart';
import '../../system/providers/notification_provider.dart';
import '../../system/services/api_service.dart';
import 'staff_settings_view.dart';
import 'send_notification_view.dart';
import '../../customer/views/profile_view.dart';
import '../../shared/widgets/common_app_bar.dart';
import '../../system/models/shipment.dart';
import '../../shared/widgets/silver_card.dart';

class StaffDashboardView extends StatefulWidget {
  const StaffDashboardView({super.key});

  @override
  State<StaffDashboardView> createState() => _StaffDashboardViewState();
}

class _StaffDashboardViewState extends State<StaffDashboardView> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Company Info
  // Map<String, dynamic>? _companyInfo;
  // bool _loadingCompanyInfo = true;

  // Material 3 Silver Color Palette
  final Color _primarySilver = const Color(0xFF9E9E9E); // Silver
  final Color _surfaceContainerHighest = const Color(0xFFE7E0EC);
  final Color _onSurface = const Color(0xFF1D1B20);
  final Color _onSurfaceVariant = const Color(0xFF49454F);
  final Color _outline = const Color(0xFF79747E);
  // final Color _surfaceContainerLow = const Color(0xFFF7F2FA);

  final Color _primaryContainer = const Color(0xFFE0E0E0);
  final Color _onPrimaryContainer = const Color(0xFF424242);

  // Semantic colors for cards
  final Color _customerColor = const Color(0xFF90A4AE); // Blue Grey
  final Color _shipmentColor = const Color(0xFFB0BEC5); // Light Blue Grey

  final Color _qrScanColor = const Color(0xFF757575); // Darker Grey

  // Counts
  int _customersCount = 0;

  @override
  void initState() {
    super.initState();
    // _loadCompanyInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<ShipmentProvider>().fetchUserShipments(user.id);
        
        // Initialize notification provider
        final notifProv = context.read<NotificationProvider>();
        notifProv.setUserId(user.id, type: user.userType);
        notifProv.fetchNotifications();
        
        context.read<NotificationProvider>().fetchPendingPersons();
        _loadCounts();
      }
    });
  }

  Future<void> _loadCounts() async {
    if (!mounted) return;
    try {
      final api = ApiService();
      final response = await api.getDashboardCounts();
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        if (mounted) {
          setState(() {
            _customersCount = data['customers'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('Dashboard Counts Error: $e');
    }
  }

  // Future<void> _loadCompanyInfo() async {
  //   try {
  //     final response = await ApiService().getCompanyInfo();
  //     setState(() {
  //       _companyInfo = response;
  //       _loadingCompanyInfo = false;
  //     });
  //   } catch (e) {
  //     debugPrint('Error loading company info: $e');
  //     setState(() {
  //       _loadingCompanyInfo = false;
  //     });
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final shipmentProvider = context.watch<ShipmentProvider>();
    final notificationProvider = context.watch<NotificationProvider>();
    final shipmentCount = shipmentProvider.allStaffShipments.length;
    final pendingCount = notificationProvider.pendingCount;

    return Scaffold(
      key: _scaffoldKey,
      appBar: _buildAppBar(),
      drawer: _buildSideDrawer(user),
      bottomNavigationBar: StaffNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeBody(user, shipmentCount, pendingCount),
          const ManageManifestsView(),
          const ManageReceiptsView(),
        ],
      ),
    );
  }

  PreferredSizeWidget? _buildAppBar() {
    if (_selectedIndex != 0) {
      return null;
    }

    return CommonAppBar(
      showLogoAndUser: true,
      showLogoAsLeading: true,
      onLeadingTap: () {
        _scaffoldKey.currentState?.openDrawer();
      },
    );
  }

  Widget _buildHomeBody(user, int shipmentCount, int pendingCount) {
    final shipmentProvider = context.watch<ShipmentProvider>();
    final recentShipments = shipmentProvider.allStaffShipments.take(3).toList();

    return RefreshIndicator(
      onRefresh: () async {
        final user = context.read<AuthProvider>().user;
        if (user != null) {
          await Future.wait([
            context.read<ShipmentProvider>().fetchUserShipments(user.id),
            context.read<NotificationProvider>().fetchPendingPersons(),
            _loadCounts(),
            // _loadCompanyInfo(),
          ]);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildSearchBar(),
            const SizedBox(height: 24),
            _buildDashboardGrid(
                context, shipmentCount, pendingCount, _customersCount),
            const SizedBox(height: 24),
            _buildRecentShipments(recentShipments),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SearchBar(
        controller: _searchController,
        hintText: 'Search shipment...',
        leading: Icon(Icons.search, color: _onSurfaceVariant),
        trailing: [
          IconButton(
            icon: Icon(Icons.qr_code_scanner, color: _primarySilver),
            onPressed: _handleQRScan,
          ),
        ],
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(_surfaceContainerHighest),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        onSubmitted: (value) {
          if (value.isNotEmpty) {
            final provider = context.read<ShipmentProvider>();
            provider.setStaffSearchQuery(value);
            provider.setStaffSearchQuery(value);
            // Navigate to Shipments page
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StaffShipmentsView(initialSearch: value),
              ),
            );
          }
        },
      ),
    );
  }

  void _handleQRScan() async {
    debugPrint('--- QR Scanner Button Pressed ---');
    try {
      final scannedCode = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (context) => const QRScannerView()),
      );

      debugPrint('Scanned Code Result: $scannedCode');

      if (scannedCode != null && scannedCode.isNotEmpty) {
        _searchController.text = scannedCode;
        if (mounted) {
          final provider = context.read<ShipmentProvider>();
          provider.setStaffSearchQuery(scannedCode);
          provider.setStaffSearchQuery(scannedCode);
          // Navigate to Shipments page with search
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StaffShipmentsView(initialSearch: scannedCode),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Navigation Error: $e');
    }
  }

  Widget _buildDashboardGrid(BuildContext context, int shipmentCount,
      int pendingCount, int customersCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quick Access',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: _onSurface,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
            children: [
              _buildQuickAccessCard(
                assetPath: 'assets/images/Customers.png',
                label: 'Customers',
                subtitle: 'Manage Clients',
                color: _customerColor,
                badgeText: _customersCount > 1000
                    ? "1000+"
                    : (_customersCount > 0 ? "$_customersCount" : null),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ManagePersonsView()),
                  );
                },
              ),
              _buildQuickAccessCard(
                assetPath: 'assets/images/Shipments.png',
                label: 'Shipments',
                subtitle: 'Track & Update',
                color: _shipmentColor,
                badgeText: shipmentCount > 0 ? "$shipmentCount" : null,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const StaffShipmentsView()),
                  );
                },
              ),
              _buildQuickAccessCard(
                assetPath: 'assets/images/QR Scanner.png',
                label: 'QR Scanner',
                subtitle: 'Scan Code',
                color: _qrScanColor,
                onTap: _handleQRScan,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccessCard({
    required String assetPath,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    return SilverCard(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Image.asset(
                      assetPath,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _onSurface,
                        letterSpacing: 0.1,
                      ),
                      textAlign: TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: _onSurfaceVariant,
                        letterSpacing: 0.1,
                      ),
                      textAlign: TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (badgeText != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentShipments(List<ShipmentModel> recentShipments) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Shipments',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: _onSurface,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Latest shipping activities',
                      style: TextStyle(
                        fontSize: 14,
                        color: _onSurfaceVariant,
                        letterSpacing: 0.25,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StaffShipmentsView()),
                    );
                  },
                  child: Text(
                    'View All',
                    style: TextStyle(
                      color: _primarySilver,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (recentShipments.isEmpty)
            Card(
              elevation: 0,
              color: _surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: _outline.withValues(alpha: 0.12),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 56,
                        color: _onSurfaceVariant.withValues(alpha: 0.38),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No shipments yet',
                        style: TextStyle(
                          color: _onSurfaceVariant,
                          fontSize: 16,
                          letterSpacing: 0.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...recentShipments.map((shipment) => _buildShipmentCard(shipment)),
        ],
      ),
    );
  }

  Widget _buildShipmentCard(ShipmentModel shipment) {
    return SilverCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          // Navigation to details would happen here
          // Navigate to details would happen here
          // Navigate to Shipments page with search
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  StaffShipmentsView(initialSearch: shipment.trackingNumber),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    height: 54,
                    width: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF455A64).withValues(alpha: 0.1),
                          const Color(0xFF7B88EF).withValues(alpha: 0.1)
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.inventory_2_rounded,
                        color: Color(0xFF455A64),
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shipment.trackingNumber,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF2D3142)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          shipment.customerName ?? 'Unknown Customer',
                          style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(shipment.statusCode)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      shipment.statusNameEn,
                      style: TextStyle(
                          color: _getStatusColor(shipment.statusCode),
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Divider(height: 1),
            ),

            // Details Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _buildMiniDetail(Icons.warehouse_outlined,
                            '${shipment.originWarehouse} → ${shipment.destinationWarehouse ?? "N/A"}'),
                        const SizedBox(height: 8),
                        _buildMiniDetail(Icons.calendar_today_outlined,
                            shipment.shipmentDate?.split(' ')[0] ?? 'N/A'),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${shipment.totalBoxes}',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey),
                        ),
                        Text(
                          'Boxes',
                          style:
                              TextStyle(fontSize: 10, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Actions Section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildActionBtn(
                      Icons.visibility_rounded,
                      'View Details',
                      const Color(0xFF455A64),
                      () {
                        // Navigate to StaffShipmentsView searching for this tracking number
                        // Ideally this would go to ShipmentDetailsView directly but I don't have the import/access easily here without adding it
                        // Assuming StaffShipmentsView handles it or I can push a route.
                        // Actually I can push to StaffShipmentsView which I already import.
                        // Navigate to Shipments page with search
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StaffShipmentsView(
                                initialSearch: shipment.trackingNumber),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniDetail(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[400]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
                color: Colors.grey[700],
                fontSize: 13,
                fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildActionBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSideDrawer(user) {
    // Watch ThemeProvider to rebuild drawer when theme changes
    // ignore: unused_local_variable
    final themeProvider = context.watch<ThemeProvider>();
    final isAdmin = user?.roleId == 1 ||
        ['ADMIN', 'SUPER ADMIN'].contains(user?.roleName?.toUpperCase().trim());

    return NavigationDrawer(
      children: [
        // Drawer Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: _primaryContainer,
                foregroundColor: _onPrimaryContainer,
                child: Text(
                  user?.nameEn?.isNotEmpty == true
                      ? user!.nameEn![0].toUpperCase()
                      : 'S',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.nameEn ?? 'Staff Member',
                      style: TextStyle(
                        color: _onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.roleName ?? 'Administrator',
                      style: TextStyle(
                        color: _onSurfaceVariant,
                        fontSize: 14,
                        letterSpacing: 0.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(indent: 16, endIndent: 16),

        // Profile (Index 0)
        const NavigationDrawerDestination(
          icon: Icon(Icons.person_outline),
          label: Text('My Profile'),
        ),

        const Padding(
          padding: EdgeInsets.fromLTRB(28, 16, 28, 8),
          child: Text(
            'Appearance',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Theme Options (Indices 1, 2)
        const NavigationDrawerDestination(
          icon: Icon(Icons.palette_outlined),
          selectedIcon: Icon(Icons.palette),
          label: Text('Original Theme'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.wallet_outlined),
          selectedIcon: Icon(Icons.wallet),
          label: Text('Wallet Theme'),
        ),

        const Padding(
          padding: EdgeInsets.fromLTRB(28, 16, 28, 8),
          child: Text(
            'Configuration',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),

        // Management Hub (Index 3 if admin)
        if (isAdmin)
          const NavigationDrawerDestination(
            icon: Icon(Icons.dashboard_customize_outlined),
            selectedIcon: Icon(Icons.dashboard_customize),
            label: Text('Management Hub'),
          ),

        if (isAdmin)
          const NavigationDrawerDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: Text('Send Notification'),
          ),

        const Divider(indent: 16, endIndent: 16, height: 32),

        // Logout (Index 3+1 = 4 if admin, else 3)
        const NavigationDrawerDestination(
          icon: Icon(Icons.logout, color: Colors.red),
          label: Text(
            'Logout',
            style: TextStyle(color: Colors.red),
          ),
        ),

        const SizedBox(height: 16),
      ],
      onDestinationSelected: (index) {
        Navigator.pop(context);

        // Map indices
        if (index == 0) {
          // My Profile
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileView()),
          );
        } else if (index == 1) {
          // Original Theme
          context.read<ThemeProvider>().setTheme(0);
        } else if (index == 2) {
          // Wallet Theme
          context.read<ThemeProvider>().setTheme(1);
        } else {
          // Dynamic indices
          int logoutIndex = isAdmin ? 5 : 3;
          int? hubIndex = isAdmin ? 3 : null;
          int? notifyIndex = isAdmin ? 4 : null;

          if (hubIndex != null && index == hubIndex) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StaffSettingsView()),
            );
          } else if (notifyIndex != null && index == notifyIndex) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SendNotificationView()),
            );
          } else if (index == logoutIndex) {
            _showLogoutDialog();
          }
        }
      },
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout, color: Colors.red, size: 32),
        title: const Text(
          'Confirm Logout',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out? Any unsaved changes might be lost.',
          style: TextStyle(
            fontSize: 14,
            letterSpacing: 0.25,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              context.read<AuthProvider>().logout();
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? statusCode) {
    if (statusCode == null) return _onSurfaceVariant;
    final code = statusCode.toUpperCase();
    if (code.contains('NEW') || code.contains('RECEIVED')) {
      return const Color(0xFF616161); // Dark Grey
    } else if (code.contains('ARRIVED') || code.contains('DELIVERED')) {
      return const Color(0xFF43A047); // Green
    } else if (code.contains('IN_TRANSIT') || code.contains('DEPARTED')) {
      return const Color(0xFFFB8C00); // Orange
    }
    return _onSurfaceVariant;
  }
}

class StaffNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const StaffNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.assignment_outlined),
          selectedIcon: Icon(Icons.assignment),
          label: 'Manifests',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Receipts',
        ),
      ],
    );
  }
}
