import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../system/providers/auth_provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/providers/home_provider.dart';
import '../../system/providers/notification_provider.dart';
import 'branches_view.dart';
import 'shipment_details_view.dart';
import 'shipment_list_view.dart';
import '../../shared/widgets/common_app_bar.dart';
import '../../shared/widgets/common_navigation_bar.dart';
import 'profile_view.dart';
import '../../system/models/home_data.dart';
import '../../shared/widgets/qr_scanner_widget.dart';
import '../../system/utils/constants.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _selectedIndex = 1; // Default to Services (Dashboard)
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _trackingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      final homeProv = context.read<HomeProvider>();
      final shipProv = context.read<ShipmentProvider>();

      homeProv.fetchHomeData().then((_) => _startSliderTimer());
      if (user != null) {
        shipProv.fetchShipments(user.id);

        // Initialize notification provider
        final notifProv = context.read<NotificationProvider>();
        notifProv.setUserId(user.id, type: user.userType);
        notifProv.fetchNotifications();
      }
    });
  }

  void _startSliderTimer() {
    final slidesCount = context.read<HomeProvider>().slides.length;
    if (slidesCount > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_currentPage < slidesCount - 1) {
          _currentPage++;
        } else {
          _currentPage = 0;
        }
        if (_pageController.hasClients) {
          _pageController.animateToPage(
            _currentPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _trackingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          const ShipmentListView(initialTabIndex: 2), // 0: In Transit
          _buildServicesView(), // 1: Services (Dashboard)
          const BranchesView(), // 2: Branches
        ],
      ),
      bottomNavigationBar: CommonNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final titles = {
      0: 'My Shipments',
      1: null, // Dashboard
      2: 'Our Branches',
    };

    final title = titles[_selectedIndex];

    return CommonAppBar(
      showLogoAndUser: title == null,
      title: title,
      showLogoAsLeading: true,
      onLeadingTap: () {
        _scaffoldKey.currentState?.openDrawer();
      },
    );
  }

  Widget _buildDrawer() {
    return const Drawer(
      child: ProfileView(),
    );
  }

  Widget _buildServicesView() {
    final theme = Theme.of(context);
    final homeProvider = context.watch<HomeProvider>();
    final shipmentProvider = context.watch<ShipmentProvider>();
    final user = context.watch<AuthProvider>().user;

    return Container(
      color: theme.colorScheme.surface,
      child: RefreshIndicator(
        onRefresh: () async {
          await homeProvider.fetchHomeData();
          if (user != null) {
            await shipmentProvider.fetchShipments(user.id);
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSlider(homeProvider),
              const SizedBox(height: 12),
              _buildTrackingSearch(),
              const SizedBox(height: 12),
              _buildServicesSection(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlider(HomeProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (provider.isLoading && provider.slides.isEmpty) {
      return Container(
        height: 220,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    // Fallback slides if provider has none
    final List<PromotionalSlideModel> localDefaults = [
      PromotionalSlideModel(
        id: -1,
        imageUrl: 'assets/images/china.jpeg',
        title: 'داواکردن لە چینەوە',
        description: 'بۆ کوردستان بە زووترین کات و کەمترین تێچوو',
      ),
      PromotionalSlideModel(
        id: -2,
        imageUrl: 'assets/images/usa.jpeg',
        title: 'بارکردن لە ئەمریکاوە',
        description: 'خزمەتگوزاری گواستنەوەی خێرا و سەلامەت',
      ),
      PromotionalSlideModel(
        id: -3,
        imageUrl: 'assets/images/dubai.jpeg',
        title: 'داواکردن لە دوبەی',
        description: 'گەیاندنی ڕۆژانە و ڕاستەوخۆ بۆ هەموو شارەکان',
      ),
    ];

    final displaySlides =
        provider.slides.isNotEmpty ? provider.slides : localDefaults;

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _pageController,
            itemCount: displaySlides.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final slide = displaySlides[index];
              final imageUrl = slide.imageUrl;
              final isAsset = imageUrl.startsWith('assets/');

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Card(
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      isAsset
                          ? Image.asset(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: colorScheme.primaryContainer,
                                child: Icon(Icons.image_not_supported,
                                    color: colorScheme.onPrimaryContainer),
                              ),
                            )
                          : Image.network(
                              imageUrl.startsWith('http')
                                  ? imageUrl
                                  : '${AppConstants.baseUrl.substring(0, AppConstants.baseUrl.indexOf('/api/'))}/$imageUrl',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: colorScheme.primaryContainer,
                                child: Icon(Icons.image_not_supported,
                                    color: colorScheme.onPrimaryContainer),
                              ),
                            ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.8),
                              Colors.black.withValues(alpha: 0.2),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.5, 0.8],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (slide.title != null)
                              Text(
                                slide.title!,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (slide.description != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                slide.description!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(displaySlides.length, (index) {
            final active = _currentPage == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: active ? 20 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: active
                    ? colorScheme.primary
                    : colorScheme.primary.withValues(alpha: 0.2),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTrackingSearch() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              'Track Shipment',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _trackingController,
              decoration: InputDecoration(
                hintText: 'Enter tracking number...',
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
                prefixIcon:
                    Icon(Icons.search_rounded, color: colorScheme.primary),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.qr_code_scanner_rounded,
                          color: colorScheme.primary),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const QRScannerWidget(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilledButton(
                        onPressed: () {
                          final trackingNum = _trackingController.text.trim();
                          if (trackingNum.isNotEmpty) {
                            final shipmentId = int.tryParse(trackingNum);
                            if (shipmentId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ShipmentDetailsView(
                                    shipmentId: shipmentId,
                                  ),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Please enter a valid tracking number'),
                                ),
                              );
                            }
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Track'),
                      ),
                    ),
                  ],
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesSection() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 16, 12),
          child: Text(
            'High Impact Services',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
            children: [
              _buildServiceCard(
                  'Customer Survey',
                  'assets/images/Customer Survey.png',
                  'Share your feedback',
                  0),
              _buildServiceCard('Request Quote',
                  'assets/images/Request Quote.png', 'Get pricing', 1),
              _buildServiceCard('Book Pickup', 'assets/images/Book Pickup.png',
                  'Home collection', 2),
              _buildServiceCard('Ship from USA',
                  'assets/images/Ship from USA.png', 'Global courier', 3),
              _buildServiceCard('Our Stores', 'assets/images/Our Stores.png',
                  'Find us near you', 4),
              _buildServiceCard('Direct Shop', 'assets/images/Direct Shop.png',
                  'Buy & Ship', 5),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServiceCard(
      String title, String assetPath, String subtitle, int index) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: () {
          if (index == 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Customer Survey Coming Soon!'),
                duration: Duration(seconds: 2),
              ),
            );
          } else if (index == 4) {
            setState(() => _selectedIndex = 2); // Switch to Branches tab
          }
        },
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
