import 'package:flutter/material.dart';
import '../../system/models/manifest.dart';
import '../../system/models/shipment.dart';
import '../../system/services/api_service.dart';
import 'package:provider/provider.dart';
import '../../system/providers/auth_provider.dart';
import '../../system/utils/manifest_pdf_helper.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../../shared/widgets/common_app_bar.dart';
import '../../shared/widgets/silver_card.dart';

class ManifestDetailsView extends StatefulWidget {
  final int manifestId;

  const ManifestDetailsView({super.key, required this.manifestId});

  @override
  State<ManifestDetailsView> createState() => _ManifestDetailsViewState();
}

class _ManifestDetailsViewState extends State<ManifestDetailsView> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _error;
  Manifest? _manifest;
  List<ShipmentModel> _shipments = [];
  List<ShipmentModel> _filteredShipments = [];
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _statuses = [];
  List<dynamic> _shipmentStatuses = [];
  Map<String, dynamic>? _companyInfo;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _filteredShipments = _shipments.where((s) {
        final query = _searchController.text.toLowerCase();
        return s.trackingNumber.toLowerCase().contains(query) ||
            (s.customerName?.toLowerCase().contains(query) ?? false);
      }).toList();
    });
  }

  Future<void> _fetchDetails() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.getManifestDetails(widget.manifestId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (mounted) {
          setState(() {
            _manifest = Manifest.fromJson(data['manifest']);
            _companyInfo = data['company_info'];
            final List shipmentsData = data['shipments'] ?? [];
            _shipments =
                shipmentsData.map((e) => ShipmentModel.fromJson(e)).toList();
            _filteredShipments = List.from(_shipments);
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

      _fetchAuxData();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load manifest details.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchAuxData() async {
    try {
      final sRes = await _apiService.getManifestStatuses();
      if (sRes.data['success'] == true && mounted) {
        setState(() {
          _statuses = sRes.data['data']['statuses'];
        });
      }

      final ssRes = await _apiService.getAllStatuses();
      if (ssRes.data['success'] == true && mounted) {
        setState(() {
          _shipmentStatuses = ssRes.data['data'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching aux data: $e');
    }
  }

  Future<void> _generateAndPrintPdf() async {
    if (_manifest == null) return;

    if (_manifest!.manifestType != 'CLEARANCE' && _shipments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No shipments found')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generating PDF...'),
          ],
        ),
      ),
    );

    try {
      final pdfData = await ManifestPdfHelper.generateManifestPdf(
        manifest: _manifest!,
        shipments: _shipments,
        companyInfo: _companyInfo,
      );

      if (mounted) Navigator.pop(context);

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfData,
        name: 'Manifest_${_manifest!.manifestNumber}',
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: 'Manifest Details',
        centerTitle: true,
        actions: _manifest != null
            ? [
                IconButton(
                  onPressed: () => _showUpdateStatusModal(_manifest!),
                  icon: const Icon(Icons.sync_rounded),
                  tooltip: 'Update Status',
                ),
                IconButton(
                  onPressed: _generateAndPrintPdf,
                  icon: const Icon(Icons.print_rounded),
                  tooltip: 'Print Manifest',
                ),
              ]
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline,
                          size: 64, color: colorScheme.error),
                      const SizedBox(height: 16),
                      Text(_error!, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _fetchDetails,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _manifest == null
                  ? const Center(child: Text('Manifest not found'))
                  : RefreshIndicator(
                      onRefresh: _fetchDetails,
                      child: _manifest!.manifestType == 'CLEARANCE'
                          ? _buildClearanceView()
                          : _buildStandardView(),
                    ),
    );
  }

  Widget _buildStandardView() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status Card
        _buildStatusCard(),

        const SizedBox(height: 16),

        const SizedBox(height: 16),

        // Stats Card
        SilverCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Container Stats',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(
                      'Weight',
                      '${_calculateTotalWeight()}kg',
                      Icons.scale_outlined,
                    ),
                    _buildStatItem(
                      'CBM',
                      _calculateTotalCbm(),
                      Icons.view_in_ar_outlined,
                    ),
                    _buildStatItem(
                      'Boxes',
                      '${_calculateTotalBoxes()}',
                      Icons.inventory_2_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Search
        SearchBar(
          controller: _searchController,
          hintText: 'Search shipments...',
          leading: const Icon(Icons.search_rounded),
          trailing: _searchController.text.isNotEmpty
              ? [
                  IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => _searchController.clear(),
                  ),
                ]
              : null,
        ),

        const SizedBox(height: 16),

        // Shipments
        Text(
          'Shipments (${_filteredShipments.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),

        if (_filteredShipments.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'No shipments found',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          )
        else
          ..._filteredShipments.map((s) => _buildShipmentCard(s)),
      ],
    );
  }

  Widget _buildClearanceView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Status Card
        _buildStatusCard(),

        const SizedBox(height: 16),

        // Basic Info Grid
        _buildInfoCard('Merchant', _manifest!.customerName ?? 'N/A'),
        _buildInfoCard('Container', _manifest!.containerNumber ?? 'N/A'),
        _buildInfoCard('B/L Number', _manifest!.blNumber ?? 'N/A'),
        _buildInfoCard('Fee',
            '${_manifest!.clearanceFee ?? 0} ${_manifest!.currency ?? 'USD'}'),
      ],
    );
  }

  Widget _buildStatusCard() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    Color statusColor = colorScheme.primary;
    final status = _manifest!.status.toUpperCase();

    if (status.contains('DELIVERED') || status.contains('ARRIVED')) {
      statusColor = Colors.green;
    } else if (status.contains('TRANSIT') || status.contains('DEPARTED')) {
      statusColor = Colors.orange;
    } else if (status.contains('NEW') || status.contains('REGISTERED')) {
      statusColor = Colors.blue;
    }

    return SilverCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manifest #${_manifest!.manifestNumber}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF2D3142),
                      ),
                    ),
                    if (_manifest!.manifestType != 'CLEARANCE')
                      Text(
                        '${_shipments.length} Shipments',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    _manifest!.status,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String label, String value) {
    final theme = Theme.of(context);

    return SilverCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(label, style: theme.textTheme.bodySmall),
        subtitle: Text(
          value,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Icon(icon, color: colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildShipmentCard(ShipmentModel shipment) {
    return SilverCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _showShipmentDetails(shipment),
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

  Color _getStatusColor(String? statusCode) {
    if (statusCode == null) return Colors.grey;
    final code = statusCode.toUpperCase();
    if (code.contains('NEW') || code.contains('RECEIVED')) {
      return const Color(0xFF616161); // Dark Grey
    } else if (code.contains('ARRIVED') || code.contains('DELIVERED')) {
      return const Color(0xFF43A047); // Green
    } else if (code.contains('IN_TRANSIT') || code.contains('DEPARTED')) {
      return const Color(0xFFFB8C00); // Orange
    }
    return Colors.grey;
  }

  int _calculateTotalWeight() {
    return _shipments.fold(0, (sum, s) => sum + s.weight.toInt());
  }

  String _calculateTotalCbm() {
    return _shipments.fold(0.0, (sum, s) => sum + s.cbm).toStringAsFixed(2);
  }

  int _calculateTotalBoxes() {
    return _shipments.fold(0, (sum, s) => sum + s.totalBoxes);
  }

  void _showShipmentDetails(ShipmentModel shipment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(shipment.trackingNumber),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Customer', shipment.customerName ?? 'N/A'),
            _buildDetailRow('Boxes', '${shipment.totalBoxes}'),
            _buildDetailRow('Weight', '${shipment.weight} kg'),
            _buildDetailRow('CBM', '${shipment.cbm.toStringAsFixed(3)} m³'),
            _buildDetailRow('Status', shipment.statusNameEn),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showUpdateStatusModal(Manifest manifest) {
    int? selectedManifestStatusId;
    int? selectedShipmentStatusId;
    DateTime selectedDate = DateTime.now();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);

            return AlertDialog(
              title: const Text('Update Status'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manifest: ${manifest.manifestNumber}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),

                  // Manifest Status
                  Text('Manifest Status', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: selectedManifestStatusId,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    hint: const Text('Select status'),
                    items: _statuses.map((s) {
                      return DropdownMenuItem<int>(
                        value: int.tryParse(s['Status_ID'].toString()),
                        child: Text(s['Status_Name_en'] as String),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setModalState(() => selectedManifestStatusId = val);
                    },
                  ),

                  if (manifest.manifestType != 'CLEARANCE') ...[
                    const SizedBox(height: 16),
                    Text('Shipment Status', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: selectedShipmentStatusId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Select status'),
                      items: _shipmentStatuses.map((s) {
                        return DropdownMenuItem<int>(
                          value: int.tryParse(s['id'].toString()),
                          child: Text(s['name_en'] as String),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setModalState(() => selectedShipmentStatusId = val);
                      },
                    ),
                  ],

                  const SizedBox(height: 16),
                  Text('Update Date', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        "${selectedDate.month}/${selectedDate.day}/${selectedDate.year}",
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (selectedManifestStatusId == null &&
                              selectedShipmentStatusId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a status'),
                              ),
                            );
                            return;
                          }

                          setModalState(() => isSubmitting = true);
                          try {
                            final auth = context.read<AuthProvider>();
                            final response =
                                await _apiService.updateManifestStatus(
                              manifestId: manifest.id,
                              statusId: selectedManifestStatusId,
                              updateShipments: selectedShipmentStatusId != null,
                              shipmentStatusId: selectedShipmentStatusId,
                              updateDate:
                                  selectedDate.toIso8601String().split('T')[0],
                              userId: auth.user?.id ?? 0,
                            );

                            if (response.data['success'] == true &&
                                context.mounted) {
                              Navigator.pop(context);
                              _fetchDetails();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Updated successfully')),
                              );
                            }
                          } catch (e) {
                            setModalState(() => isSubmitting = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
