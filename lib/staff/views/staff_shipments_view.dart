import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../system/providers/auth_provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/models/shipment.dart';
import '../../system/services/api_service.dart';

import '../../customer/views/shipment_details_view.dart';
import 'edit_shipment_view.dart';
import '../../system/utils/dialog_utils.dart';
import '../../customer/views/sticker_view.dart';
import '../../customer/views/add_shipment_view.dart';
import 'receipt_print_view.dart';
import '../../shared/widgets/silver_card.dart';

class StaffShipmentsView extends StatefulWidget {
  final String? initialSearch;
  final String? shippingTypeFilter;

  const StaffShipmentsView({
    super.key,
    this.initialSearch,
    this.shippingTypeFilter,
  });

  @override
  State<StaffShipmentsView> createState() => _StaffShipmentsViewState();
}

class _StaffShipmentsViewState extends State<StaffShipmentsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _paxFilterController = TextEditingController();
  String _searchQuery = '';

  String? _selectedWarehouse;
  String? _selectedCommodityType;
  String? _selectedMode;
  String? _selectedCarrier;
  String? _paxManifest;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  bool get _hasActiveFilters =>
      _selectedWarehouse != null ||
      _selectedCommodityType != null ||
      _selectedMode != null ||
      _selectedCarrier != null ||
      _paxManifest != null ||
      _dateFrom != null ||
      _dateTo != null;

  void _resetFilters() {
    setState(() {
      _selectedWarehouse = null;
      _selectedCommodityType = null;
      _selectedMode = null;
      _selectedCarrier = null;
      _paxManifest = null;
      _paxFilterController.clear();
      _dateFrom = null;
      _dateTo = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    final globalQuery = context.read<ShipmentProvider>().staffSearchQuery;
    if (widget.initialSearch != null || globalQuery.isNotEmpty) {
      final q = widget.initialSearch ?? globalQuery;
      _searchController.text = q;
      _searchQuery = q;
    }
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final globalQuery = context.watch<ShipmentProvider>().staffSearchQuery;
    if (globalQuery.isNotEmpty && globalQuery != _searchQuery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _searchController.text = globalQuery;
            _searchQuery = globalQuery;
          });
          context.read<ShipmentProvider>().setStaffSearchQuery('');
        }
      });
    }
  }

  void _refreshData() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      context.read<ShipmentProvider>().fetchUserShipments(user.id);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _paxFilterController.dispose();
    super.dispose();
  }

  List<ShipmentModel> _filterShipments(List<ShipmentModel> shipments) {
    Iterable<ShipmentModel> filtered = shipments;

    if (widget.shippingTypeFilter != null) {
      final filter = widget.shippingTypeFilter!.toLowerCase();
      filtered = filtered
          .where((s) => s.shippingTypeName.toLowerCase().contains(filter));
    }
    if (_selectedWarehouse != null) {
      filtered = filtered.where((s) => s.originWarehouse == _selectedWarehouse);
    }
    if (_selectedCommodityType != null) {
      filtered =
          filtered.where((s) => s.commodityType == _selectedCommodityType);
    }
    if (_selectedMode != null) {
      filtered = filtered.where((s) => s.shippingTypeName == _selectedMode);
    }
    if (_selectedCarrier != null) {
      filtered =
          filtered.where((s) => s.internationalCarrier == _selectedCarrier);
    }
    if (_paxManifest != null && _paxManifest!.isNotEmpty) {
      final pm = _paxManifest!.toLowerCase();
      filtered = filtered.where(
          (s) => (s.manifestNumber?.toLowerCase().contains(pm) ?? false));
    }
    if (_dateFrom != null) {
      final start = _dateFrom!.subtract(const Duration(days: 1));
      filtered = filtered.where((s) {
        if (s.shipmentDate == null) return false;
        final date = DateTime.tryParse(s.shipmentDate!);
        return date != null && date.isAfter(start);
      });
    }
    if (_dateTo != null) {
      final end = _dateTo!.add(const Duration(days: 1));
      filtered = filtered.where((s) {
        if (s.shipmentDate == null) return false;
        final date = DateTime.tryParse(s.shipmentDate!);
        return date != null && date.isBefore(end);
      });
    }
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((s) {
        final manifestAbbr = s.manifestNumber != null &&
                s.manifestNumber!.length >= 4
            ? 'FAX-${s.manifestNumber!.substring(s.manifestNumber!.length - 4)}'
            : '';
        return s.trackingNumber.toLowerCase().contains(query) ||
            (s.manifestNumber?.toLowerCase().contains(query) ?? false) ||
            manifestAbbr.toLowerCase().contains(query) ||
            (s.customerName?.toLowerCase().contains(query) ?? false) ||
            (s.customerNaw?.toLowerCase().contains(query) ?? false) ||
            (s.otherName?.toLowerCase().contains(query) ?? false) ||
            (s.supplierCompanyName?.toLowerCase().contains(query) ?? false);
      });
    }

    return filtered.toList();
  }

  // ── Tab categorisation ────────────────────────────────────────────
  _CategorisedShipments _categorise(List<ShipmentModel> filtered) {
    final arrived = <ShipmentModel>[];
    final inTransit = <ShipmentModel>[];
    final newList = <ShipmentModel>[];
    final missing = <ShipmentModel>[];

    for (final s in filtered) {
      final code = s.statusCode.toUpperCase();
      final name = s.statusNameEn.toUpperCase();
      final hasManifest =
          s.manifestNumber != null && s.manifestNumber!.isNotEmpty;

      if (code.contains('OFFLOAD') ||
          code.contains('LOST') ||
          code.contains('MISSING') ||
          code.contains('SHORTAGE') ||
          name.contains('OFFLOAD') ||
          name.contains('LOST') ||
          name.contains('MISSING') ||
          name.contains('SHORTAGE') ||
          name.contains('وون بوو')) {
        missing.add(s);
        continue;
      }
      if (code.contains('ARRIVED')) {
        arrived.add(s);
        continue;
      }
      if (code.contains('DELIVERED') ||
          code.contains('OUT_FOR_DELIVERY') ||
          code.contains('READY_FOR_PICKUP')) {
        continue;
      }
      if (hasManifest ||
          code.contains('TRANSIT') ||
          code.contains('DISPATCHED') ||
          code.contains('SHIPPED')) {
        inTransit.add(s);
        continue;
      }
      if (code == 'NEW_SHIPMENT' || code == 'RECEIVED' || !hasManifest) {
        newList.add(s);
      }
    }

    return _CategorisedShipments(
      newList: newList,
      inTransit: inTransit,
      arrived: arrived,
      missing: missing,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final provider = context.watch<ShipmentProvider>();

    final allFiltered = _filterShipments(provider.allStaffShipments);
    final cat = _categorise(allFiltered);

    final tabCounts = [
      cat.newList.length,
      cat.inTransit.length,
      cat.arrived.length,
      cat.missing.length,
      allFiltered.length,
    ];
    final currentCount = tabCounts[_tabController.index];

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 0,
            floating: false,
            pinned: true,
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            leadingWidth: null,
            centerTitle: true,
            title: Text(
              'Shipments',
              style: theme.textTheme.titleLarge?.copyWith(
                color: cs.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              _NewButton(
                  cs: cs,
                  onPressed: () async {
                    final ok = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddShipmentView(),
                      ),
                    );
                    if (ok == true) _refreshData();
                  }),
              const SizedBox(width: 8),
              _CountChip(count: currentCount, cs: cs),
              const SizedBox(width: 12),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: ColoredBox(
                color: cs.surface,
                child: TabBar(
                  controller: _tabController,
                  labelColor: cs.primary,
                  unselectedLabelColor: cs.onSurfaceVariant,
                  indicatorColor: cs.primary,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: const TextStyle(fontSize: 13),
                  tabs: const [
                    Tab(text: 'New'),
                    Tab(text: 'In Transit'),
                    Tab(text: 'Arrived'),
                    Tab(text: 'Missing'),
                    Tab(text: 'All'),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            // ── Search bar ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Search tracking, customer…',
                onChanged: (v) => setState(() => _searchQuery = v),
                leading: const Icon(Icons.search_rounded),
                elevation: const WidgetStatePropertyAll(1),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 16),
                ),
                trailing: [
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.filter_list_rounded,
                      color:
                          _hasActiveFilters ? cs.primary : cs.onSurfaceVariant,
                    ),
                    onPressed: () => _showAdvancedFilters(context),
                  ),
                ],
              ),
            ),

            // ── Tab views ───────────────────────────────────────────
            Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _ShipmentList(
                          shipments: cat.newList,
                          groupByDate: true,
                          dateField: 'created',
                          onRefresh: _refreshData,
                          onTap: _openDetail,
                          onUpdateStatus: _showUpdateStatusDialog,
                          onAction: _handleAction,
                          tabIndex: _tabController.index,
                        ),
                        _ShipmentList(
                          shipments: cat.inTransit,
                          groupByDate: true,
                          dateField: 'manifest',
                          onRefresh: _refreshData,
                          onTap: _openDetail,
                          onUpdateStatus: _showUpdateStatusDialog,
                          onAction: _handleAction,
                          tabIndex: _tabController.index,
                        ),
                        _ShipmentList(
                          shipments: cat.arrived,
                          groupByDate: true,
                          dateField: 'updated',
                          onRefresh: _refreshData,
                          onTap: _openDetail,
                          onUpdateStatus: _showUpdateStatusDialog,
                          onAction: _handleAction,
                          tabIndex: _tabController.index,
                        ),
                        _ShipmentList(
                          shipments: cat.missing,
                          groupByDate: true,
                          dateField: 'updated',
                          onRefresh: _refreshData,
                          onTap: _openDetail,
                          onUpdateStatus: _showUpdateStatusDialog,
                          onAction: _handleAction,
                          tabIndex: _tabController.index,
                        ),
                        _ShipmentList(
                          shipments: allFiltered,
                          onRefresh: _refreshData,
                          onTap: _openDetail,
                          onUpdateStatus: _showUpdateStatusDialog,
                          onAction: _handleAction,
                          tabIndex: _tabController.index,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────
  void _openDetail(ShipmentModel s) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShipmentDetailsView(shipmentId: s.shipmentId),
      ),
    );
  }

  void _showUpdateStatusDialog(ShipmentModel s) {
    DialogUtils.showUpdateStatusDialog(context, s);
  }

  void _handleAction(String value, ShipmentModel shipment) async {
    switch (value) {
      case 'view':
        _openDetail(shipment);
      case 'edit':
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditShipmentView(shipment: shipment),
            fullscreenDialog: true,
          ),
        );
        if (result == true) _refreshData();
      case 'sticker':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StickerView(shipmentId: shipment.shipmentId),
          ),
        );
      case 'process_delivery':
        final ok = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          builder: (_) => ProcessDeliveryModal(shipment: shipment),
        );
        if (ok == true) _refreshData();
    }
  }

  void _showAdvancedFilters(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<ShipmentProvider>();

    final warehouses = provider.allStaffShipments
        .map((e) => e.originWarehouse)
        .toSet()
        .toList();
    final commodities = provider.allStaffShipments
        .map((e) => e.commodityType)
        .where((e) => e != null)
        .cast<String>()
        .toSet()
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                child: Row(
                  children: [
                    Text('Filters',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        )),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _resetFilters();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  children: [
                    _FilterDropdown(
                      label: 'Warehouse',
                      value: _selectedWarehouse,
                      items: warehouses,
                      onChanged: (v) => setModal(() => _selectedWarehouse = v),
                    ),
                    const SizedBox(height: 16),
                    _FilterDropdown(
                      label: 'Commodity Type',
                      value: _selectedCommodityType,
                      items: commodities,
                      onChanged: (v) =>
                          setModal(() => _selectedCommodityType = v),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  onPressed: () {
                    setState(() {});
                    Navigator.pop(ctx);
                  },
                  child: const Text('Apply Filters',
                      style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Small reusable widgets
// ═══════════════════════════════════════════════════════════════════

class _NewButton extends StatelessWidget {
  final ColorScheme cs;
  final VoidCallback onPressed;
  const _NewButton({required this.cs, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: cs.onPrimary.withValues(alpha: 0.18),
        foregroundColor: cs.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
        minimumSize: const Size(0, 36),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_rounded, size: 18),
          SizedBox(width: 4),
          Text('New',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final int count;
  final ColorScheme cs;
  const _CountChip({required this.count, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: cs.onPrimary.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: cs.onPrimary,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            )),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          hint: Text('All $label'),
          items: [
            const DropdownMenuItem<String>(value: null, child: Text('All')),
            ...items.map((e) => DropdownMenuItem(value: e, child: Text(e))),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Shipment list (grouped or flat)
// ═══════════════════════════════════════════════════════════════════

class _ShipmentList extends StatelessWidget {
  final List<ShipmentModel> shipments;
  final bool groupByDate;
  final String dateField;
  final VoidCallback onRefresh;
  final void Function(ShipmentModel) onTap;
  final void Function(ShipmentModel) onUpdateStatus;
  final void Function(String, ShipmentModel) onAction;
  final int tabIndex;

  const _ShipmentList({
    required this.shipments,
    this.groupByDate = false,
    this.dateField = 'updated',
    required this.onRefresh,
    required this.onTap,
    required this.onUpdateStatus,
    required this.onAction,
    required this.tabIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (shipments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 72, color: cs.outlineVariant),
            const SizedBox(height: 16),
            Text('No shipments found',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 6),
            Text('Registered shipments will appear here',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      );
    }

    if (!groupByDate) {
      return RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          itemCount: shipments.length,
          itemBuilder: (_, i) => _ShipmentCard(
            shipment: shipments[i],
            onTap: onTap,
            onUpdateStatus: onUpdateStatus,
            onAction: onAction,
            tabIndex: tabIndex,
          ),
        ),
      );
    }

    // ── Group by date ───────────────────────────────────────────────
    final Map<String, List<ShipmentModel>> grouped = {};
    for (final s in shipments) {
      String key = 'Unknown Date';
      String? raw;
      if (dateField == 'created') {
        raw = s.createdAt ?? s.shipmentDate;
      } else if (dateField == 'manifest') {
        raw = s.manifestDate ?? s.updatedAt;
      } else {
        raw = s.updatedAt ?? s.createdAt ?? s.shipmentDate;
      }
      if (raw != null) {
        try {
          final d = DateTime.parse(raw);
          final now = DateTime.now();
          if (d.year == now.year && d.month == now.month && d.day == now.day) {
            key = 'Today';
          } else {
            key = raw.split(' ')[0].replaceAll('-', '/');
          }
        } catch (_) {}
      }
      grouped.putIfAbsent(key, () => []).add(s);
    }

    final sortedDates = grouped.keys.toList()
      ..sort((a, b) {
        if (a == 'Today') return -1;
        if (b == 'Today') return 1;
        return b.compareTo(a);
      });

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        itemCount: sortedDates.length,
        itemBuilder: (_, di) {
          final date = sortedDates[di];
          final items = grouped[date]!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      date.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${items.length} pkgs',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...items.map((s) => _ShipmentCard(
                    shipment: s,
                    onTap: onTap,
                    onUpdateStatus: onUpdateStatus,
                    onAction: onAction,
                    tabIndex: tabIndex,
                  )),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Single shipment card
// ═══════════════════════════════════════════════════════════════════

class _ShipmentCard extends StatelessWidget {
  final ShipmentModel shipment;
  final void Function(ShipmentModel) onTap;
  final void Function(ShipmentModel) onUpdateStatus;
  final void Function(String, ShipmentModel) onAction;
  final int tabIndex;

  const _ShipmentCard({
    required this.shipment,
    required this.onTap,
    required this.onUpdateStatus,
    required this.onAction,
    required this.tabIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = shipment;

    final manifestShort = (s.manifestNumber != null &&
            s.manifestNumber!.isNotEmpty)
        ? 'FAX-${s.manifestNumber!.length >= 4 ? s.manifestNumber!.substring(s.manifestNumber!.length - 4) : s.manifestNumber}'
        : null;

    return SilverCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => onTap(s),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(_modeEmoji(s.shippingTypeName),
                            style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.trackingNumber,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (manifestShort != null)
                                Text(
                                  manifestShort,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(shipment: s),
                ],
              ),

              const SizedBox(height: 12),
              Divider(height: 1, color: cs.outlineVariant),
              const SizedBox(height: 12),

              // ── Customer ──────────────────────────────────────────
              Row(
                children: [
                  Icon(Icons.person_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.customerName ?? 'Unknown Customer',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (s.customerNaw != null && s.customerNaw!.isNotEmpty)
                          Text(
                            s.customerNaw!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Stats ─────────────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat(
                        icon: Icons.inventory_2_outlined,
                        value: '${s.totalBoxes}',
                        label: 'Boxes'),
                    Container(width: 1, height: 20, color: cs.outlineVariant),
                    _Stat(
                        icon: Icons.scale_outlined,
                        value: '${s.weight}',
                        label: 'kg'),
                    Container(width: 1, height: 20, color: cs.outlineVariant),
                    _Stat(
                        icon: Icons.square_foot_outlined,
                        value: '${s.cbm}',
                        label: 'CBM'),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Actions ───────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => onUpdateStatus(s),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text('Update Status',
                          style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    onSelected: (v) => onAction(v, s),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    itemBuilder: (_) => [
                      _menuItem(
                          'view', 'View Details', Icons.visibility_outlined),
                      _menuItem('edit', 'Edit', Icons.edit_outlined),
                      _menuItem(
                          'sticker', 'Print Sticker', Icons.label_outlined),
                      if (tabIndex == 2)
                        _menuItem('process_delivery', 'Process Delivery',
                            Icons.handshake_outlined),
                    ],
                    child: OutlinedButton(
                      onPressed: null,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 20),
                        side: BorderSide(
                            color:
                                Theme.of(context).colorScheme.outlineVariant),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Actions',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600)),
                          SizedBox(width: 4),
                          Icon(Icons.expand_more_rounded, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String value, String text, IconData icon) =>
      PopupMenuItem(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Text(text),
          ],
        ),
      );

  String _modeEmoji(String? mode) {
    if (mode == null) return '📦';
    final m = mode.toLowerCase();
    if (m.contains('air') || m.contains('flight')) return '✈️';
    if (m.contains('sea') || m.contains('ship') || m.contains('ocean')) {
      return '🚢';
    }
    if (m.contains('land') || m.contains('truck') || m.contains('road')) {
      return '🚛';
    }
    return '📦';
  }
}

// ── Status badge ───────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final ShipmentModel shipment;
  const _StatusBadge({required this.shipment});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = shipment.statusNameEn.toLowerCase();

    Color color = cs.primary;
    if (status.contains('arrived') || status.contains('delivered')) {
      color = cs.tertiary;
    } else if (status.contains('transit') || status.contains('dispatched')) {
      color = cs.secondary;
    } else if (status.contains('offload') ||
        status.contains('lost') ||
        status.contains('missing')) {
      color = cs.error;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        shipment.statusNameEn.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

// ── Stat item ──────────────────────────────────────────────────────
class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: cs.onSurfaceVariant),
        const SizedBox(width: 5),
        Text(value,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(width: 3),
        Text(label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// Helper data class
// ═══════════════════════════════════════════════════════════════════

class _CategorisedShipments {
  final List<ShipmentModel> newList;
  final List<ShipmentModel> inTransit;
  final List<ShipmentModel> arrived;
  final List<ShipmentModel> missing;

  const _CategorisedShipments({
    required this.newList,
    required this.inTransit,
    required this.arrived,
    required this.missing,
  });
}

// ═══════════════════════════════════════════════════════════════════
// Process Delivery Modal (unchanged logic, cleaner UI)
// ═══════════════════════════════════════════════════════════════════

class ProcessDeliveryModal extends StatefulWidget {
  final ShipmentModel shipment;
  const ProcessDeliveryModal({super.key, required this.shipment});

  @override
  State<ProcessDeliveryModal> createState() => _ProcessDeliveryModalState();
}

class _ProcessDeliveryModalState extends State<ProcessDeliveryModal> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isSaving = false;
  final Set<int> _selectedShipmentIds = {};
  Uint8List? _idImageBytes;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _selectedShipmentIds.add(widget.shipment.shipmentId);
    _nameController.text = widget.shipment.otherName ?? '';
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _idImageBytes = bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _processDelivery() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receiver name is required')),
      );
      return;
    }
    setState(() => _isSaving = true);

    try {
      final auth = context.read<AuthProvider>();
      final response = await ApiService().createReceipt(
        customerId: widget.shipment.customerPerssonId ?? 0,
        warehouseId: auth.user?.defaultWarehouseId ?? 1,
        receivedByName: _nameController.text.trim(),
        receivedByPhone: _phoneController.text.trim(),
        notes: '',
        userId: auth.user!.id,
        shipmentIds: _selectedShipmentIds.toList(),
        idImageBytes: _idImageBytes,
        idImageName: 'id_image.jpg',
      );

      if (response.data['success'] == true && mounted) {
        Navigator.pop(context, true);
        final receiptId = response.data['data']['receipt_id'];
        if (receiptId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  ReceiptPrintView(receiptId: int.parse(receiptId.toString())),
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text('Process Delivery',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),

          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Receiver Name',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.person_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone (Optional)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                Text('ID Document',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickImage,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(color: cs.outlineVariant, width: 1.5),
                      borderRadius: BorderRadius.circular(16),
                      color: cs.surfaceContainerLow,
                    ),
                    child: _idImageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child:
                                Image.memory(_idImageBytes!, fit: BoxFit.cover),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  size: 40, color: cs.onSurfaceVariant),
                              const SizedBox(height: 8),
                              Text('Tap to add ID image',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  )),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: FilledButton(
              onPressed: _isSaving ? null : _processDelivery,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Complete Delivery',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
