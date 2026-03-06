import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/providers/auth_provider.dart';

class EditBoxesView extends StatefulWidget {
  final int shipmentId;
  final List<Map<String, dynamic>> boxes;
  final Map<String, dynamic> shipment;

  const EditBoxesView({
    super.key,
    required this.shipmentId,
    required this.boxes,
    required this.shipment,
  });

  @override
  State<EditBoxesView> createState() => _EditBoxesViewState();
}

class _EditBoxesViewState extends State<EditBoxesView> {
  late List<Map<String, dynamic>> _boxes;
  late double _totalWeight;
  late double _totalCBM;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _boxes = widget.boxes.map((box) {
      final b = Map<String, dynamic>.from(box);
      b['Length_cm'] = b['Length_cm']?.toString() ?? '';
      b['Width_cm'] = b['Width_cm']?.toString() ?? '';
      b['Height_cm'] = b['Height_cm']?.toString() ?? '';
      return b;
    }).toList();

    _totalWeight = double.tryParse(
            widget.shipment['Declared_Total_Weight_KG']?.toString() ?? '0') ??
        0;
    _totalCBM = double.tryParse(
            widget.shipment['Declared_Total_CBM']?.toString() ?? '0') ??
        0;
  }

  double _calculateCBM(dynamic l, dynamic w, dynamic h) {
    final double length = double.tryParse(l?.toString() ?? '0') ?? 0;
    final double width = double.tryParse(w?.toString() ?? '0') ?? 0;
    final double height = double.tryParse(h?.toString() ?? '0') ?? 0;
    return length * width * height;
  }

  void _updateDimensions(int index, String dim, String val) {
    setState(() {
      if (dim == 'L') _boxes[index]['Length_cm'] = val;
      if (dim == 'W') _boxes[index]['Width_cm'] = val;
      if (dim == 'H') _boxes[index]['Height_cm'] = val;

      final cbm = _calculateCBM(
        _boxes[index]['Length_cm'],
        _boxes[index]['Width_cm'],
        _boxes[index]['Height_cm'],
      );
      _boxes[index]['CBM'] = cbm.toStringAsFixed(4);
    });
  }

  Future<void> _saveBoxes() async {
    setState(() => _isSaving = true);
    try {
      final shipmentProvider = context.read<ShipmentProvider>();
      final authProvider = context.read<AuthProvider>();

      final boxesData = _boxes
          .map((b) => {
                'weight_kg':
                    double.tryParse(b['Weight']?.toString() ?? '0') ?? 0,
                'cbm': double.tryParse(b['CBM']?.toString() ?? '0') ?? 0,
                'length_cm':
                    double.tryParse(b['Length_cm']?.toString() ?? '') ?? 0,
                'width_cm':
                    double.tryParse(b['Width_cm']?.toString() ?? '') ?? 0,
                'height_cm':
                    double.tryParse(b['Height_cm']?.toString() ?? '') ?? 0,
                'contents_description':
                    b['Description'] ?? b['Contents_Description'] ?? '',
                'is_copy': (b['Is_Copy'] == 1 || b['Is_Copy'] == true) ? 1 : 0,
                'has_battery':
                    (b['Has_Battery'] == 1 || b['Has_Battery'] == true) ? 1 : 0,
                'pieces': int.tryParse(b['Pieces']?.toString() ?? '1') ?? 1,
                'package_type': b['Package_Type'] ?? 'box',
                'commodity_type_id': b['CommodityType_ID'],
                'commodity_name': b['Commodity_Name'] ?? '',
                'value_usd':
                    double.tryParse(b['Value_USD']?.toString() ?? '0') ?? 0,
                'special_category': b['Special_Category'] ?? 'Standard',
                'notes': b['Notes'] ?? '',
              })
          .toList();

      final success = await shipmentProvider.updateShipmentBoxes(
        widget.shipmentId,
        boxesData,
        userId: authProvider.user?.id,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved successfully')),
        );
        Navigator.pop(context, true);
      } else {
        throw Exception(shipmentProvider.error ?? 'Save failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Edit Boxes'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            onPressed: _isSaving ? null : _saveBoxes,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryHeader(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _boxes.length,
              itemBuilder: (context, index) => _buildBoxCard(index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStat('Boxes', '${_boxes.length}', Icons.inventory_2_outlined),
            _buildStat('Weight', '${_totalWeight.toStringAsFixed(1)}kg',
                Icons.scale_outlined),
            _buildStat('CBM', '${_totalCBM.toStringAsFixed(4)}m³',
                Icons.view_in_ar_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, IconData icon) {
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

  Widget _buildBoxCard(int index) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final box = _boxes[index];
    final isCopy = box['Is_Copy'] == 1 || box['Is_Copy'] == true;
    final hasBattery = box['Has_Battery'] == 1 || box['Has_Battery'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: Text('${index + 1}'),
        ),
        title: Text(
          'Box ${index + 1}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${box['Length_cm'] ?? '0'}×${box['Width_cm'] ?? '0'}×${box['Height_cm'] ?? '0'} cm • ${box['CBM'] ?? '0'} m³',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasBattery)
              Icon(Icons.battery_alert_rounded,
                  size: 18, color: colorScheme.error),
            if (hasBattery) const SizedBox(width: 4),
            if (isCopy)
              Icon(Icons.copyright_rounded,
                  size: 18, color: colorScheme.tertiary),
            if (isCopy) const SizedBox(width: 4),
            const Icon(Icons.expand_more),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Checkboxes
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        title: const Text('Copy'),
                        value: isCopy,
                        onChanged: (v) =>
                            setState(() => box['Is_Copy'] = v == true ? 1 : 0),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ),
                    Expanded(
                      child: CheckboxListTile(
                        title: const Text('Battery'),
                        value: hasBattery,
                        onChanged: (v) => setState(
                            () => box['Has_Battery'] = v == true ? 1 : 0),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dimensions
                Text('Dimensions (L × W × H) cm',
                    style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildDimField('L', box['Length_cm'].toString(),
                          (v) => _updateDimensions(index, 'L', v)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildDimField('W', box['Width_cm'].toString(),
                          (v) => _updateDimensions(index, 'W', v)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildDimField('H', box['Height_cm'].toString(),
                          (v) => _updateDimensions(index, 'H', v)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Weight & CBM
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: TextEditingController(
                            text: box['Weight']?.toString() ?? '0'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) => setState(() => box['Weight'] = v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: TextEditingController(
                            text: box['CBM']?.toString() ?? '0'),
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: 'CBM (Auto)',
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description
                TextField(
                  controller: TextEditingController(
                    text:
                        box['Description'] ?? box['Contents_Description'] ?? '',
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                  onChanged: (v) => setState(() => box['Description'] = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDimField(String label, String value, Function(String) onChange) {
    return TextField(
      controller: TextEditingController(text: value),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChange,
    );
  }
}
