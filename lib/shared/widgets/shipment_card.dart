import 'package:flutter/material.dart';
import '../../system/models/shipment.dart';

class ShipmentCard extends StatelessWidget {
  final ShipmentModel shipment;
  final VoidCallback onTap;
  final bool isHorizontal;
  final String? statusLabel;

  const ShipmentCard({
    super.key,
    required this.shipment,
    required this.onTap,
    this.isHorizontal = false,
    this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isHorizontal) {
      return _buildHorizontalCard(context, colorScheme, theme);
    }
    return _buildVerticalCard(context, colorScheme, theme);
  }

  Widget _buildHorizontalCard(
      BuildContext context, ColorScheme colorScheme, ThemeData theme) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.8)),
      ),
      color: colorScheme.secondaryContainer.withValues(alpha: 0.4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _getStatusBadge(colorScheme),
                  Text(
                    shipment.shipmentDate?.substring(0, 10) ?? 'N/A',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '#${shipment.trackingNumber}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: colorScheme.onSecondaryContainer,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 14, color: colorScheme.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      shipment.originWarehouse,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSecondaryContainer
                            .withValues(alpha: 0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniInfo(Icons.inventory_2_outlined,
                      '${shipment.totalBoxes} Boxes', colorScheme, theme),
                  Icon(Icons.arrow_forward_rounded,
                      size: 18, color: colorScheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalCard(
      BuildContext context, ColorScheme colorScheme, ThemeData theme) {
    IconData transportIcon = _getTransportIcon();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.8)),
      ),
      color: colorScheme.surfaceContainerHigh,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:
                          colorScheme.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(transportIcon,
                        color: colorScheme.primary, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _getStatusBadge(colorScheme),
                            Text(
                              shipment.shipmentDate?.substring(0, 10) ?? 'N/A',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '#${shipment.trackingNumber}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildInfoColumn(
                      context,
                      Icons.warehouse_outlined,
                      'Origin',
                      shipment.originWarehouse,
                    ),
                  ),
                  Expanded(
                    child: _buildInfoColumn(
                      context,
                      Icons.category_outlined,
                      'Type',
                      shipment.commodityType ?? 'N/A',
                    ),
                  ),
                  Expanded(
                    child: _buildInfoColumn(
                      context,
                      Icons.inventory_2_outlined,
                      'Boxes',
                      '${shipment.totalBoxes}',
                      crossAxisAlignment: CrossAxisAlignment.center,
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

  Widget _getStatusBadge(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        statusLabel ?? shipment.statusNameEn,
        style: TextStyle(
          color: colorScheme.onSecondaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildMiniInfo(
      IconData icon, String label, ColorScheme colorScheme, ThemeData theme) {
    return Row(
      children: [
        Icon(icon, size: 14, color: colorScheme.secondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoColumn(
      BuildContext context, IconData icon, String label, String value,
      {CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Row(
          mainAxisAlignment: crossAxisAlignment == CrossAxisAlignment.center
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: crossAxisAlignment == CrossAxisAlignment.center
              ? TextAlign.center
              : TextAlign.start,
        ),
      ],
    );
  }

  IconData _getTransportIcon() {
    final typeName = shipment.shippingTypeName.toLowerCase();
    final modeName = shipment.shipmentMode?.toLowerCase() ?? '';
    final originName = shipment.originWarehouse.toLowerCase();

    if (typeName.contains('air') ||
        modeName.contains('air') ||
        originName.contains('air')) {
      return Icons.flight_takeoff;
    } else if (typeName.contains('sea') ||
        typeName.contains('boat') ||
        modeName.contains('sea') ||
        modeName.contains('lcl') ||
        modeName.contains('fcl') ||
        originName.contains('sea')) {
      return Icons.directions_boat_filled;
    }
    return Icons.local_shipping_rounded;
  }
}
