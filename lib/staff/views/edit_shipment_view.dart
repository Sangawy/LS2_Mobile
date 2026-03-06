import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/models/shipment.dart';
import '../../system/providers/shipment_provider.dart';
import 'package:intl/intl.dart';
import '../../system/providers/auth_provider.dart';
import 'edit_boxes_view.dart';

class EditShipmentView extends StatefulWidget {
  final ShipmentModel shipment;

  const EditShipmentView({super.key, required this.shipment});

  @override
  State<EditShipmentView> createState() => _EditShipmentViewState();
}

class _EditShipmentViewState extends State<EditShipmentView> {
  bool _isLoadingData = true;
  List<Map<String, dynamic>> _warehouses = [];
  List<Map<String, dynamic>> _shippingTypes = [];
  List<Map<String, dynamic>> _commodityTypes = [];
  List<Map<String, dynamic>> _carriers = [];
  List<Map<String, dynamic>> _customers = [];

  // Controllers
  late TextEditingController _trackingController;
  late TextEditingController _supplierNameController;
  late TextEditingController _otherNameController;
  late TextEditingController _boxesController;
  late TextEditingController _weightController;
  late TextEditingController _cbmController;
  late TextEditingController _notesController;

  // Selected values
  int? _selectedCustomerId;
  int? _selectedOriginWhId;
  int? _selectedDestWhId;
  int? _selectedShippingTypeId;
  int? _selectedCommodityTypeId;
  int? _selectedCarrierId;
  DateTime? _shipmentDate;
  String? _selectedCustomerName;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initControllers();
    _loadData();
  }

  void _initControllers() {
    _trackingController =
        TextEditingController(text: widget.shipment.trackingNumber);
    _supplierNameController = TextEditingController();
    _otherNameController = TextEditingController();
    _boxesController =
        TextEditingController(text: widget.shipment.totalBoxes.toString());
    _weightController =
        TextEditingController(text: widget.shipment.weight.toString());
    _cbmController =
        TextEditingController(text: widget.shipment.cbm.toString());
    _notesController =
        TextEditingController(text: widget.shipment.additionalNotes ?? '');

    if (widget.shipment.shipmentDate != null) {
      _shipmentDate = DateTime.tryParse(widget.shipment.shipmentDate!);
    }
  }

  Future<void> _loadData() async {
    final provider = context.read<ShipmentProvider>();

    try {
      final formData = await provider.getInitialShipmentFormData();
      if (formData != null && mounted) {
        setState(() {
          _warehouses = List<Map<String, dynamic>>.from(
              formData['allWarehouses'] ?? formData['warehouses'] ?? []);
          _shippingTypes =
              List<Map<String, dynamic>>.from(formData['shippingTypes'] ?? []);
          _commodityTypes =
              List<Map<String, dynamic>>.from(formData['commodityTypes'] ?? []);
          _carriers =
              List<Map<String, dynamic>>.from(formData['carriers'] ?? []);
          _customers =
              List<Map<String, dynamic>>.from(formData['customers'] ?? []);
        });
      }

      final details =
          await provider.fetchShipmentDetails(widget.shipment.shipmentId);
      if (details != null && details['shipment'] != null && mounted) {
        final s = details['shipment'];
        setState(() {
          _selectedCustomerId = _parseInt(s['Customer_Persson_ID']);
          _selectedOriginWhId = _parseInt(s['Origin_Warehouse_ID']);
          _selectedDestWhId = _parseInt(s['Final_Destination_Warehouse_ID']);
          _selectedShippingTypeId = _parseInt(s['Shipping_Type_ID']);
          _selectedCommodityTypeId = _parseInt(s['Default_Commodity_Type_ID']);
          _selectedCarrierId = _parseInt(s['International_Carrier_ID']);

          _supplierNameController.text =
              s['Supplier_Company_Name']?.toString() ?? '';
          _otherNameController.text = s['other_name']?.toString() ?? '';

          if (_selectedCustomerId != null && _customers.isNotEmpty) {
            final customer = _customers.firstWhere(
                (c) => _parseInt(c['id']) == _selectedCustomerId,
                orElse: () => {});
            if (customer.isNotEmpty) {
              _selectedCustomerName =
                  (customer['Name_en'] ?? customer['Naw'])?.toString();
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingData = false);
      }
    }
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Edit Shipment'),
        centerTitle: true,
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Tracking Number (Read-only)
                  _buildReadOnlyField('Tracking Number', _trackingController),
                  const SizedBox(height: 16),

                  // Customer
                  _buildSearchableField(
                    label: 'Customer *',
                    value: _selectedCustomerName ?? 'Select customer',
                    onTap: () => _showCustomerSelection(),
                  ),
                  const SizedBox(height: 16),

                  // Other Name
                  _buildTextField('Other Name', _otherNameController),
                  const SizedBox(height: 16),

                  // Supplier
                  _buildTextField('Supplier Company', _supplierNameController),
                  const SizedBox(height: 16),

                  // Warehouses Row
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          label: 'Origin Warehouse *',
                          items: _warehouses,
                          idKey: 'Warehouse_ID',
                          nameKey: 'Warehouse_Name',
                          value: _selectedOriginWhId,
                          onChanged: (v) =>
                              setState(() => _selectedOriginWhId = v),
                          required: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDropdown(
                          label: 'Destination',
                          items: _warehouses,
                          idKey: 'Warehouse_ID',
                          nameKey: 'Warehouse_Name',
                          value: _selectedDestWhId,
                          onChanged: (v) =>
                              setState(() => _selectedDestWhId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Shipping Type & Commodity
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          label: 'Shipping Type *',
                          items: _shippingTypes,
                          idKey: 'ShippingType_ID',
                          nameKey: 'ShippingType_Name_en',
                          value: _selectedShippingTypeId,
                          onChanged: (v) =>
                              setState(() => _selectedShippingTypeId = v),
                          required: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDropdown(
                          label: 'Commodity',
                          items: _commodityTypes,
                          idKey: 'CommodityType_ID',
                          nameKey: 'Commodity_Name_en',
                          value: _selectedCommodityTypeId,
                          onChanged: (v) =>
                              setState(() => _selectedCommodityTypeId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Carrier & Date
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          label: 'Carrier',
                          items: _carriers,
                          idKey: 'Carrier_ID',
                          nameKey: 'Carrier_Name',
                          value: _selectedCarrierId,
                          onChanged: (v) =>
                              setState(() => _selectedCarrierId = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDateField('Shipment Date', _shipmentDate,
                            (d) => setState(() => _shipmentDate = d)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Stats Section
                  Text('Package Details', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField('Boxes', _boxesController,
                            keyboardType: TextInputType.number),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField('Weight (kg)', _weightController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField('CBM', _cbmController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Notes
                  _buildTextField('Notes', _notesController, maxLines: 3),
                  const SizedBox(height: 24),

                  // Manage Boxes Button
                  FilledButton.icon(
                    onPressed: () => _navigateToBoxes(),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Manage Individual Boxes'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Save Button
                  FilledButton(
                    onPressed: _saveChanges,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Save Changes'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildReadOnlyField(String label, TextEditingController controller) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
      ),
      child: Text(
        controller.text,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required List<Map<String, dynamic>> items,
    required String idKey,
    required String nameKey,
    int? value,
    required Function(int?) onChanged,
    bool required = false,
  }) {
    if (value != null &&
        !items.any((item) => _parseInt(item[idKey]) == value)) {
      value = null;
    }

    return DropdownButtonFormField<int>(
      value: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items.map((item) {
        final id = _parseInt(item[idKey]);
        final name = item[nameKey]?.toString() ?? 'N/A';
        return DropdownMenuItem<int>(
          value: id,
          child: Text(name, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      validator: required ? (v) => v == null ? 'Required' : null : null,
      hint: const Text('Select'),
    );
  }

  Widget _buildDateField(
    String label,
    DateTime? selectedDate,
    Function(DateTime) onSelected,
  ) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (date != null) onSelected(date);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today),
        ),
        child: Text(
          selectedDate == null
              ? 'Select date'
              : DateFormat('yyyy-MM-dd').format(selectedDate),
        ),
      ),
    );
  }

  Widget _buildSearchableField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(value),
      ),
    );
  }

  void _showCustomerSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _SearchSelectionSheet(
        title: 'Select Customer',
        items: _customers,
        onSelected: (id, name) {
          setState(() {
            _selectedCustomerId = id;
            _selectedCustomerName = name;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _navigateToBoxes() async {
    final provider = context.read<ShipmentProvider>();
    final details =
        await provider.fetchShipmentDetails(widget.shipment.shipmentId);

    if (details != null && details['boxes'] != null && mounted) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EditBoxesView(
            shipmentId: widget.shipment.shipmentId,
            boxes: List<Map<String, dynamic>>.from(details['boxes']),
            shipment: details['shipment'],
          ),
        ),
      );
      if (result == true) {
        _loadData();
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill required fields')),
      );
      return;
    }

    final data = {
      'Customer_Persson_ID': _selectedCustomerId,
      'Origin_Warehouse_ID': _selectedOriginWhId,
      'Final_Destination_Warehouse_ID': _selectedDestWhId,
      'Shipping_Type_ID': _selectedShippingTypeId,
      'Shipment_Date': _shipmentDate != null
          ? DateFormat('yyyy-MM-dd').format(_shipmentDate!)
          : null,
      'Total_Boxes': int.tryParse(_boxesController.text) ?? 1,
      'Declared_Total_Weight_KG': double.tryParse(_weightController.text) ?? 0,
      'Declared_Total_CBM': double.tryParse(_cbmController.text) ?? 0,
      'Default_Commodity_Type_ID': _selectedCommodityTypeId,
      'International_Carrier_ID': _selectedCarrierId,
      'Additional_Notes': _notesController.text,
      'Supplier_Company_Name': _supplierNameController.text,
      'other_name': _otherNameController.text,
    };

    final auth = context.read<AuthProvider>();
    final provider = context.read<ShipmentProvider>();
    final success = await provider.updateShipment(
      widget.shipment.shipmentId,
      data,
      userId: auth.user?.id,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Updated successfully')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.error ?? 'Failed to update')),
        );
      }
    }
  }

  @override
  void dispose() {
    _trackingController.dispose();
    _supplierNameController.dispose();
    _otherNameController.dispose();
    _boxesController.dispose();
    _weightController.dispose();
    _cbmController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}

// Search Selection Sheet
class _SearchSelectionSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final Function(int id, String name) onSelected;

  const _SearchSelectionSheet({
    required this.title,
    required this.items,
    required this.onSelected,
  });

  @override
  State<_SearchSelectionSheet> createState() => _SearchSelectionSheetState();
}

class _SearchSelectionSheetState extends State<_SearchSelectionSheet> {
  late List<Map<String, dynamic>> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredItems = widget.items;
  }

  void _filter(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        _filteredItems = widget.items.where((item) {
          final nameEn = item['Name_en']?.toString().toLowerCase() ?? '';
          final nameKu = item['Naw']?.toString().toLowerCase() ?? '';
          return nameEn.contains(query.toLowerCase()) ||
              nameKu.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.title, style: theme.textTheme.headlineSmall),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SearchBar(
            controller: _searchController,
            hintText: 'Search customers...',
            onChanged: _filter,
            leading: const Icon(Icons.search),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _filteredItems.isEmpty
                ? const Center(child: Text('No customers found'))
                : ListView.builder(
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = _filteredItems[index];
                      final id = int.tryParse(item['id'].toString()) ?? 0;
                      final nameEn = item['Name_en']?.toString() ?? '';
                      final nameKu = item['Naw']?.toString() ?? '';
                      final name = nameEn.isNotEmpty ? nameEn : nameKu;

                      return ListTile(
                        title: Text(name),
                        subtitle: nameKu.isNotEmpty && nameKu != nameEn
                            ? Text(nameKu)
                            : null,
                        onTap: () => widget.onSelected(id, name),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
