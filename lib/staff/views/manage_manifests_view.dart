import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/models/manifest.dart';
import '../../system/services/api_service.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/providers/auth_provider.dart';
import 'manifest_details_view.dart';
import 'manifest_tracking_view.dart';
import '../../shared/widgets/common_app_bar.dart';

class ManageManifestsView extends StatefulWidget {
  const ManageManifestsView({super.key});

  @override
  State<ManageManifestsView> createState() => _ManageManifestsViewState();
}

class _ManageManifestsViewState extends State<ManageManifestsView>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Manifest> _manifests = [];
  bool _isLoading = true;
  String? _error;
  late TabController _tabController;

  String _selectedStatus = 'All';
  String? _filterStatus;
  int? _filterWarehouseId;
  String _currentManifestType = 'INTERNATIONAL';

  List<dynamic> _warehouses = [];
  List<dynamic> _statuses = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _fetchAuxData();
    _fetchManifests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    String newType;
    switch (_tabController.index) {
      case 0:
        newType = 'INTERNATIONAL';
        break;
      case 1:
        newType = 'INTERNAL';
        break;
      case 2:
        newType = 'CLEARANCE';
        break;
      default:
        newType = 'INTERNATIONAL';
    }

    if (_currentManifestType != newType) {
      setState(() {
        _currentManifestType = newType;
        _isLoading = true;
      });
      _fetchManifests();
    }
  }

  Future<void> _fetchAuxData() async {
    try {
      final wRes = await _apiService.getBranches();
      if (wRes.data['success'] == true) {
        if (mounted) {
          setState(() {
            _warehouses = wRes.data['data']['warehouses'];
          });
        }
      }

      final sRes = await _apiService.getManifestStatuses();
      if (sRes.data['success'] == true) {
        if (mounted) {
          setState(() {
            _statuses = sRes.data['data']['statuses'];
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching aux data: $e');
    }
  }

  Future<void> _fetchManifests() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.getManifests(
        search: _searchController.text,
        status: _filterStatus,
        manifestType: _currentManifestType,
        departureWarehouseId: _filterWarehouseId,
      );

      if (response.data['success'] == true) {
        final List data = response.data['data']['manifests'];
        if (mounted) {
          setState(() {
            _manifests = data.map((e) => Manifest.fromJson(e)).toList();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _error = response.data['message'];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load manifests';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: CommonAppBar(
        title: 'Manifests Management',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              // Add manifest
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'International'),
            Tab(text: 'Internal'),
            Tab(text: 'Clearance'),
          ],
        ),
      ),
      body: Column(
        children: [
          // بەشی گەڕان
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _fetchManifests(),
              decoration: InputDecoration(
                hintText: 'Search manifest or container...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: _showFilterModal,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
            ),
          ),

          // فلتەرە خێراکان
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildQuickFilter('All', Icons.list, colorScheme),
                _buildQuickFilter('Pending', Icons.timer, colorScheme),
                _buildQuickFilter(
                    'In Transit', Icons.local_shipping, colorScheme),
                _buildQuickFilter('Arrived', Icons.check_circle, colorScheme),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // لیستی مانیفێستەکان
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchManifests,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _manifests.isEmpty
                          ? _buildEmptyState(colorScheme, theme)
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _manifests.length,
                              itemBuilder: (context, index) {
                                return _buildManifestCard(
                                  _manifests[index],
                                  colorScheme,
                                  theme,
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilter(
      String label, IconData icon, ColorScheme colorScheme) {
    final isActive = _selectedStatus == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        selected: isActive,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 4),
            Text(label),
          ],
        ),
        onSelected: (selected) {
          setState(() {
            _selectedStatus = label;
            _filterStatus = label == 'All' ? null : label;
          });
          _fetchManifests();
        },
      ),
    );
  }

  Widget _buildManifestCard(
      Manifest manifest, ColorScheme colorScheme, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    ManifestDetailsView(manifestId: manifest.id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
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
                          Icons.inventory_rounded,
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
                            manifest.manifestNumber,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF2D3142)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'B/L: ${manifest.blNumber ?? 'N/A'}',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusChip(manifest.status, colorScheme),
                  ],
                ),

                const SizedBox(height: 16),
                Divider(height: 1, color: colorScheme.outlineVariant),
                const SizedBox(height: 16),

                // زانیاری
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        Icons.category,
                        'Type',
                        manifest.manifestType,
                        colorScheme,
                        theme,
                      ),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.inventory_2,
                        'Shipments',
                        '${manifest.totalShipments}',
                        colorScheme,
                        theme,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        Icons.calendar_today,
                        'Departure',
                        manifest.departureDate?.split(' ')[0] ?? 'N/A',
                        colorScheme,
                        theme,
                      ),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.event,
                        'Arrival',
                        manifest.arrivalDate?.split(' ')[0] ?? 'N/A',
                        colorScheme,
                        theme,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // دوگمەکان
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showUpdateStatusModal(manifest),
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Update'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 0, horizontal: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ManifestTrackingView(manifest: manifest),
                            ),
                          );
                        },
                        icon: const Icon(Icons.map, size: 18),
                        label: const Text('Track'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 0, horizontal: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value,
      ColorScheme colorScheme, ThemeData theme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status, ColorScheme colorScheme) {
    Color color = colorScheme.primary;
    final s = status.toUpperCase();

    if (s.contains('TRANSIT')) {
      color = Colors.blue;
    } else if (s.contains('ARRIVED')) {
      color = Colors.green;
    } else if (s.contains('PENDING')) {
      color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory,
            size: 80,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No manifests found',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create or search for manifests',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        String? localStatus = _filterStatus;
        int? localWarehouseId = _filterWarehouseId;
        String localManifestType = _currentManifestType;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            return Container(
              padding: const EdgeInsets.all(24),
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Advanced Filters',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Status Filter
                  Text('Status', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: localStatus,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                    ),
                    hint: const Text('All Statuses'),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Statuses')),
                      ..._statuses.map((s) {
                        return DropdownMenuItem<String>(
                          value: s['Status_ID'].toString(),
                          child: Text(s['Status_Name_en'] ?? 'Unknown'),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setModalState(() => localStatus = val);
                    },
                  ),

                  const SizedBox(height: 24),

                  // Warehouse Filter
                  Text('Warehouse', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: localWarehouseId,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                    ),
                    hint: const Text('All Warehouses'),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Warehouses')),
                      ..._warehouses.map((w) {
                        return DropdownMenuItem<int>(
                          value: int.tryParse(w['Warehouse_ID'].toString()),
                          child: Text(w['Warehouse_Name'] ?? 'Unknown'),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setModalState(() => localWarehouseId = val);
                    },
                  ),

                  const Spacer(),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setModalState(() {
                              localStatus = null;
                              localWarehouseId = null;
                              localManifestType = 'INTERNATIONAL';
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              _filterStatus = localStatus;
                              _filterWarehouseId = localWarehouseId;
                              _currentManifestType = localManifestType;
                              _selectedStatus =
                                  localStatus == null ? 'All' : 'Custom';

                              if (localManifestType == 'INTERNATIONAL') {
                                _tabController.animateTo(0);
                              } else if (localManifestType == 'INTERNAL') {
                                _tabController.animateTo(1);
                              } else if (localManifestType == 'CLEARANCE') {
                                _tabController.animateTo(2);
                              }
                            });
                            Navigator.pop(context);
                            _fetchManifests();
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Apply Filters'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showUpdateStatusModal(Manifest manifest) {
    showDialog(
      context: context,
      builder: (context) => BulkStatusUpdateDialog(manifest: manifest),
    ).then((result) {
      if (result == true) {
        _fetchManifests();
      }
    });
  }
}

class BulkStatusUpdateDialog extends StatefulWidget {
  final Manifest manifest;
  const BulkStatusUpdateDialog({super.key, required this.manifest});

  @override
  State<BulkStatusUpdateDialog> createState() => _BulkStatusUpdateDialogState();
}

class _BulkStatusUpdateDialogState extends State<BulkStatusUpdateDialog> {
  int? _manifestStatusId;
  int? _shipmentStatusId;
  DateTime _updateDate = DateTime.now();
  List<Map<String, dynamic>> _manifestStatuses = [];
  List<Map<String, dynamic>> _shipmentStatuses = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = context.read<ShipmentProvider>();
    final results = await Future.wait([
      provider.getManifestStatuses(),
      provider.getAllStatuses(),
    ]);

    if (mounted) {
      setState(() {
        _manifestStatuses = results[0];
        _shipmentStatuses = results[1];
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _updateDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _updateDate) {
      setState(() {
        _updateDate = picked;
      });
    }
  }

  Future<void> _performUpdate() async {
    if (_manifestStatusId == null && _shipmentStatusId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one status to update')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final provider = context.read<ShipmentProvider>();
    final auth = context.read<AuthProvider>();
    
    final success = await provider.updateManifestStatusBulk(
      manifestId: widget.manifest.id,
      manifestStatusId: _manifestStatusId,
      shipmentStatusId: _shipmentStatusId,
      updateDate: _updateDate.toIso8601String(),
      userId: auth.user!.id,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status updated successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((provider.error?.isNotEmpty == true) ? provider.error! : 'Failed to update status')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return AlertDialog(
      titlePadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Update Status',
                style: TextStyle(color: Colors.white, fontSize: 18)),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
      content: _isLoading
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: theme.textTheme.bodyMedium,
                      children: [
                        const TextSpan(text: 'Manifest: '),
                        TextSpan(
                          text: widget.manifest.manifestNumber,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Update manifest status and/or shipment statuses separately.',
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),

                  // ── Manifest Status Section ──
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.primaryContainer, width: 0.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Manifest Status',
                            style: theme.textTheme.labelLarge?.copyWith(
                                color: cs.primary, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        const Text('Update Manifest Status',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: _manifestStatusId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            fillColor: cs.surface,
                            filled: true,
                          ),
                          hint: const Text('Select Manifest Status...'),
                          items: _manifestStatuses.map((s) {
                            return DropdownMenuItem<int>(
                              value: int.tryParse(s['Status_ID']?.toString() ?? ''),
                              child: Text(s['Status_Name_en'] ?? 'Unknown'),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _manifestStatusId = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Shipment Status Section ──
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.withValues(alpha: 0.2), width: 0.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Shipment Status',
                            style: TextStyle(
                                color: Colors.green, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        const Text('Update All Shipments Status',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: _shipmentStatusId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            fillColor: cs.surface,
                            filled: true,
                          ),
                          hint: const Text('Select Shipment Status...'),
                          items: _shipmentStatuses.map((s) {
                            return DropdownMenuItem<int>(
                              value: int.tryParse(s['Status_ID']?.toString() ?? s['id']?.toString() ?? ''),
                              child: Text(s['Status_Name_en'] ?? s['name_en'] ?? 'Unknown'),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _shipmentStatusId = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Date Picker ──
                  const Text('Update Date',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _selectDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outlineVariant),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_updateDate.year}/${_updateDate.month.toString().padLeft(2, '0')}/${_updateDate.day.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 15),
                          ),
                          Icon(Icons.calendar_today, size: 18, color: cs.primary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: _isSaving ? null : _performUpdate,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check, size: 18),
                          SizedBox(width: 8),
                          Text('Update Status'),
                        ],
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  side: const BorderSide(color: Color(0xFF94A3B8)),
                  foregroundColor: const Color(0xFF64748B),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
