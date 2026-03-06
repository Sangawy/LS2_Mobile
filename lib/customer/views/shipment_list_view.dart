import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/providers/auth_provider.dart';
import '../../../shared/widgets/shipment_card.dart';
import '../../shared/widgets/loading_shimmer.dart';
import 'shipment_details_view.dart';

class ShipmentListView extends StatefulWidget {
  final int initialTabIndex;
  const ShipmentListView({super.key, this.initialTabIndex = 0});

  @override
  State<ShipmentListView> createState() => _ShipmentListViewState();
}

class _ShipmentListViewState extends State<ShipmentListView> {
  int _selectedValue = 0; // بۆ کۆنتڕۆڵکردنی فلتەرەکان

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.initialTabIndex;
  }

  @override
  Widget build(BuildContext context) {
    final shipmentProvider = context.watch<ShipmentProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Stack(
      children: [
        Column(
          children: [
            // بەشی فلتەرەکان (Segmented Button)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                        value: 0,
                        label: Text('All'),
                        icon: Icon(Icons.view_list_rounded)),
                    ButtonSegment(
                        value: 1,
                        label: Text('New'),
                        icon: Icon(Icons.auto_awesome)),
                    ButtonSegment(
                        value: 2,
                        label: Text('Transit'),
                        icon: Icon(Icons.local_shipping_rounded)),
                    ButtonSegment(
                        value: 3,
                        label: Text('Arrived'),
                        icon: Icon(Icons.check_circle_rounded)),
                  ],
                  selected: {_selectedValue},
                  onSelectionChanged: (Set<int> newSelection) {
                    setState(() {
                      _selectedValue = newSelection.first;
                    });
                  },
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.comfortable,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ),

            // پیشاندانی لیستەکە یان لۆدینگ
            Expanded(
              child: shipmentProvider.isLoading
                  ? const LoadingShimmer()
                  : _buildList(shipmentProvider, colorScheme, theme),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildList(
      ShipmentProvider provider, ColorScheme colorScheme, ThemeData theme) {
    List shipments;
    String label;
    IconData icon;

    // لۆژیکی هەڵبژاردنی لیستەکە بەپێی فلتەر
    switch (_selectedValue) {
      case 1:
        shipments = provider.newShipments;
        label = 'New';
        icon = Icons.fiber_new_rounded;
        break;
      case 2:
        shipments = provider.dispatchedShipments;
        label = 'In Transit';
        icon = Icons.local_shipping_rounded;
        break;
      case 3:
        shipments = provider.arrivedShipments;
        label = 'Arrived';
        icon = Icons.verified_rounded;
        break;
      default:
        shipments = [
          ...provider.newShipments,
          ...provider.dispatchedShipments,
          ...provider.arrivedShipments
        ];
        label = 'All Shipments';
        icon = Icons.inventory_2_rounded;
    }

    if (shipments.isEmpty) {
      return Center(
        child: _buildEmptyState(icon, label, colorScheme, theme),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: shipments.length,
      itemBuilder: (context, index) {
        final shipment = shipments[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ShipmentCard(
            shipment: shipment,
            statusLabel: label,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ShipmentDetailsView(shipmentId: shipment.shipmentId),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(
      IconData icon, String label, ColorScheme colorScheme, ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 80, color: colorScheme.outlineVariant),
        const SizedBox(height: 16),
        Text(
          'No $label Found',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Try refreshing or check back later.',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        FilledButton.tonalIcon(
          onPressed: () async {
            final user = context.read<AuthProvider>().user;
            if (user != null) {
              await context.read<ShipmentProvider>().fetchShipments(user.id);
            }
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh Now'),
        ),
      ],
    );
  }
}
