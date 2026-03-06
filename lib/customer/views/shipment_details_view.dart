import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/models/shipment.dart';
import '../../system/providers/auth_provider.dart';
import '../../system/utils/dialog_utils.dart';
import 'sticker_view.dart';
import '../../shared/widgets/common_app_bar.dart';

class ShipmentDetailsView extends StatefulWidget {
  final int shipmentId;

  const ShipmentDetailsView({super.key, required this.shipmentId});

  @override
  State<ShipmentDetailsView> createState() => _ShipmentDetailsViewState();
}

class _ShipmentDetailsViewState extends State<ShipmentDetailsView> {
  Map<String, dynamic>? _details;
  Map<String, dynamic>? _receipt;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isBoxesExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  void _loadDetails() async {
    try {
      final details = await context
          .read<ShipmentProvider>()
          .fetchShipmentDetails(widget.shipmentId);
      if (mounted) {
        if (details != null) {
          setState(() {
            _details = details;
            _receipt = details['receipt'] is Map<String, dynamic>
                ? details['receipt']
                : null;
            _isLoading = false;
          });
        } else {
          final error = context.read<ShipmentProvider>().error;
          setState(() {
            _errorMessage = error ??
                "Shipment data could not be retrieved from the server.";
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Error: $e";
          _isLoading = false;
        });
      }
    }
  }

  String _getModeEmoji(String? shippingType) {
    if (shippingType == null) return '📦';
    final type = shippingType.toLowerCase();
    if (type.contains('air')) return '✈️';
    if (type.contains('sea')) return '🚢';
    return '🚚';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return const Scaffold(
        appBar: CommonAppBar(
          title: 'Loading...',
        ),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: const CommonAppBar(
          title: 'Error',
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 80,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 24),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: _loadDetails,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_details == null) {
      return const Scaffold(
        appBar: CommonAppBar(
          title: 'Shipment Details',
        ),
        body: Center(child: Text('Shipment not found')),
      );
    }

    final shipmentJson = _details!['shipment'];
    if (shipmentJson == null) {
      return const Scaffold(
        appBar: CommonAppBar(
          title: 'Details',
        ),
        body: Center(child: Text('Shipment record missing.')),
      );
    }

    final shipment = ShipmentModel.fromJson(shipmentJson);
    final boxes = _details!['boxes'] as List? ?? [];
    final history = _details!['history'] as List? ?? [];

    final user = context.watch<AuthProvider>().user;
    final isStaff = user?.userType == 'user';

    return Scaffold(
      appBar: CommonAppBar(
        title:
            '${_getModeEmoji(shipment.shippingTypeName)} ${shipment.trackingNumber}',
        centerTitle: true,
        actions: [
          if (isStaff) ...[
            IconButton(
              icon: const Icon(Icons.qr_code_2),
              tooltip: 'Print Stickers',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StickerView(shipmentId: shipment.shipmentId),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.sync),
              tooltip: 'Update Status',
              onPressed: () =>
                  DialogUtils.showUpdateStatusDialog(context, shipment),
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadDetails();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildStatusCard(shipment, colorScheme, theme),
              const SizedBox(height: 16),
              _buildStatsCard(shipment, colorScheme, theme),
              const SizedBox(height: 16),
              _buildDetailsCard(
                  shipment, shipmentJson, colorScheme, theme, isStaff),
              const SizedBox(height: 16),
              _buildTimelineCard(history, shipment, colorScheme, theme),
              if (_receipt != null) ...[
                const SizedBox(height: 16),
                _buildDeliveryCard(colorScheme, theme, isStaff),
              ],
              const SizedBox(height: 16),
              _buildBoxesCard(boxes, shipment, colorScheme, theme, isStaff),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(
      ShipmentModel shipment, ColorScheme colorScheme, ThemeData theme) {
    Color statusColor = colorScheme.primary;
    final status = shipment.statusCode.toUpperCase();

    if (status.contains('DELIVERED') || status.contains('ARRIVED')) {
      statusColor = Colors.green;
    } else if (status.contains('TRANSIT') || status.contains('DEPARTED')) {
      statusColor = Colors.orange;
    } else if (status.contains('NEW') || status.contains('REGISTERED')) {
      statusColor = Colors.blue;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                shipment.statusNameEn,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (shipment.estimatedArrivalDate != null &&
                shipment.estimatedArrivalDate!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Est. Arrival: ${shipment.estimatedArrivalDate!.substring(0, 10)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(
      ShipmentModel shipment, ColorScheme colorScheme, ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              Icons.inventory_2,
              '${shipment.totalBoxes}',
              'Boxes',
              colorScheme,
              theme,
            ),
            Container(
              width: 1,
              height: 50,
              color: colorScheme.outlineVariant,
            ),
            _buildStatItem(
              Icons.monitor_weight,
              '${shipment.weight}',
              'KG',
              colorScheme,
              theme,
            ),
            Container(
              width: 1,
              height: 50,
              color: colorScheme.outlineVariant,
            ),
            _buildStatItem(
              Icons.square_foot,
              '${shipment.cbm}',
              'CBM',
              colorScheme,
              theme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label,
      ColorScheme colorScheme, ThemeData theme) {
    return Column(
      children: [
        Icon(icon, size: 28, color: colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // Continued in next file part...
  Widget _buildDetailsCard(
      ShipmentModel shipment,
      Map<String, dynamic> shipmentJson,
      ColorScheme colorScheme,
      ThemeData theme,
      bool isStaff) {
    final supplierCompanyName =
        shipmentJson['Supplier_Company_Name']?.toString() ?? '';
    final supplierRefNumber =
        shipmentJson['Supplier_Reference_Number']?.toString() ?? '';
    String senderText = '';
    if (supplierCompanyName.isNotEmpty) {
      senderText = supplierCompanyName;
      if (supplierRefNumber.isNotEmpty) {
        senderText += ' ($supplierRefNumber)';
      }
    } else {
      senderText = 'N/A';
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Shipment Details',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailTile(
              Icons.confirmation_number,
              'Tracking Number',
              shipment.trackingNumber,
              colorScheme,
              theme,
              showCopy: true,
            ),
            if (shipment.manifestNumber != null &&
                shipment.manifestNumber!.isNotEmpty)
              _buildDetailTile(
                Icons.description,
                'Manifest',
                'FAX-${shipment.manifestNumber!.length >= 4 ? shipment.manifestNumber!.substring(shipment.manifestNumber!.length - 4) : shipment.manifestNumber}',
                colorScheme,
                theme,
                showCopy: true,
              ),
            _buildDetailTile(
                Icons.person, 'Sender', senderText, colorScheme, theme),
            if (shipment.originWarehouse.isNotEmpty)
              _buildDetailTile(Icons.warehouse, 'Origin',
                  shipment.originWarehouse, colorScheme, theme),
            if (shipment.destinationWarehouse != null &&
                shipment.destinationWarehouse!.isNotEmpty)
              _buildDetailTile(Icons.flag, 'Destination',
                  shipment.destinationWarehouse!, colorScheme, theme),
            if (shipment.shippingTypeName.isNotEmpty)
              _buildDetailTile(Icons.local_shipping, 'Shipping Type',
                  shipment.shippingTypeName, colorScheme, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailTile(IconData icon, String label, String value,
      ColorScheme colorScheme, ThemeData theme,
      {bool showCopy = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: colorScheme.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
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
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (showCopy)
            IconButton(
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied to clipboard'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(List history, ShipmentModel shipment,
      ColorScheme colorScheme, ThemeData theme) {
    // Build timeline items
    List<Map<String, String>> timelineItems = [];

    if (shipment.shipmentDate != null) {
      timelineItems.add({
        'title': 'Shipment Recorded',
        'subtitle': 'Shipment created/received',
        'date': shipment.shipmentDate!.substring(0, 10),
        'status': 'done',
      });
    }

    if (shipment.manifestNumber != null &&
        shipment.manifestNumber!.isNotEmpty) {
      timelineItems.add({
        'title': 'Manifest Created',
        'subtitle': 'Manifest: ${shipment.manifestNumber}',
        'date':
            shipment.manifestDate != null && shipment.manifestDate!.length >= 10
                ? shipment.manifestDate!.substring(0, 10)
                : 'Date N/A',
        'status': 'done',
      });
    }

    if (history.isNotEmpty) {
      final reversedHistory = history.reversed.toList();
      for (var item in reversedHistory) {
        timelineItems.add({
          'title': item['Status_Name_en'] ?? 'Status Update',
          'subtitle': item['Notes'] ?? '',
          'date': item['Created_At']?.toString().substring(0, 10) ?? '',
          'status': 'done',
        });
      }
    }

    if (shipment.estimatedArrivalDate != null &&
        shipment.estimatedArrivalDate!.isNotEmpty) {
      timelineItems.add({
        'title': 'Estimated Arrival',
        'subtitle': 'Expected delivery date',
        'date': shipment.estimatedArrivalDate!.substring(0, 10),
        'status': 'future',
      });
    }

    if (timelineItems.isEmpty) return const SizedBox();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.timeline, color: colorScheme.primary, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Shipment Timeline',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ...timelineItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final isLast = index == timelineItems.length - 1;
              final isFuture = item['status'] == 'future';

              return _buildTimelineStep(
                item['title']!,
                item['subtitle']!,
                item['date']!,
                isLast: isLast,
                isFuture: isFuture,
                colorScheme: colorScheme,
                theme: theme,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineStep(
    String title,
    String subtitle,
    String date, {
    required bool isLast,
    required bool isFuture,
    required ColorScheme colorScheme,
    required ThemeData theme,
  }) {
    final color = isFuture ? colorScheme.outlineVariant : colorScheme.primary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: isFuture ? colorScheme.surface : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: color.withValues(alpha: 0.3),
                    margin: const EdgeInsets.only(top: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isFuture ? colorScheme.onSurfaceVariant : null,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    date,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard(
      ColorScheme colorScheme, ThemeData theme, bool isStaff) {
    if (_receipt == null) return const SizedBox();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delivery Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailTile(
              Icons.receipt_long,
              'Receipt Number',
              '#${_receipt!['Receipt_ID']}',
              colorScheme,
              theme,
            ),
            _buildDetailTile(
              Icons.location_on,
              'Delivered To',
              _receipt!['Warehouse_Name'] ?? 'N/A',
              colorScheme,
              theme,
            ),
            _buildDetailTile(
              Icons.person_pin,
              'Received By',
              _receipt!['Received_By_Name'] ?? 'N/A',
              colorScheme,
              theme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoxesCard(List boxes, ShipmentModel shipment,
      ColorScheme colorScheme, ThemeData theme, bool isStaff) {
    if (boxes.isEmpty) return const SizedBox();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _isBoxesExpanded,
          onExpansionChanged: (expanded) {
            setState(() => _isBoxesExpanded = expanded);
          },
          title: Row(
            children: [
              Icon(Icons.inventory_2, color: colorScheme.primary, size: 24),
              const SizedBox(width: 12),
              Text(
                'Inventory (${boxes.length} boxes)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: boxes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final box = entry.value;
                  return _buildBoxItem(box, index, colorScheme, theme);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoxItem(Map<String, dynamic> box, int index,
      ColorScheme colorScheme, ThemeData theme) {
    final markLabel = box['Mark_Label']?.toString().isNotEmpty == true
        ? box['Mark_Label']
        : '${index + 1}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.inventory_2,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          'Box $markLabel',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: box['Description']?.toString().isNotEmpty == true
            ? Text(box['Description'])
            : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          // Show box details dialog
        },
      ),
    );
  }
}
