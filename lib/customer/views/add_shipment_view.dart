import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/shipment_provider.dart';
import '../../system/providers/auth_provider.dart';
import 'package:intl/intl.dart';
import '../../shared/widgets/common_app_bar.dart';

class AddShipmentView extends StatefulWidget {
  const AddShipmentView({super.key});

  @override
  State<AddShipmentView> createState() => _AddShipmentViewState();
}

class _AddShipmentViewState extends State<AddShipmentView> {
  bool _isLoadingData = true;
  List<Map<String, dynamic>> _warehouses = [];
  List<Map<String, dynamic>> _shippingTypes = [];
  List<Map<String, dynamic>> _commodityTypes = [];
  List<Map<String, dynamic>> _carriers = [];
  List<Map<String, dynamic>> _customers = [];
  int _nextShipmentId = 1;

  // Controllers
  final TextEditingController _trackingNumberController =
      TextEditingController();
  final TextEditingController _supplierNameController = TextEditingController();
  final TextEditingController _supplierRefController = TextEditingController();
  final TextEditingController _otherNameController = TextEditingController();
  final TextEditingController _destCountryController = TextEditingController();
  final TextEditingController _destCityController = TextEditingController();
  final TextEditingController _boxesController =
      TextEditingController(text: '1');
  final TextEditingController _piecesController =
      TextEditingController(text: '0');
  final TextEditingController _weightController =
      TextEditingController(text: '0');
  final TextEditingController _cbmController = TextEditingController(text: '0');
  final TextEditingController _notesController = TextEditingController();

  // Selected values
  int? _selectedCustomerId;
  String? _selectedCustomerName;
  int? _selectedOriginWhId;
  int? _selectedDestWhId;
  int? _selectedShippingTypeId;
  int? _selectedCommodityTypeId;
  String? _selectedCommodityName;
  int? _selectedCarrierId;
  DateTime? _shipmentDate = DateTime.now();
  DateTime? _estDeliveryDate;
  String _packageType = 'Box';
  bool _isAutoTracking = true;

  final _formKey = GlobalKey<FormState>();

  // Visibility states
  bool _isCustomerSelected = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = context.read<ShipmentProvider>();
    try {
      final formData = await provider.getInitialShipmentFormData();
      if (formData != null) {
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
          _nextShipmentId =
              int.tryParse(formData['next_shipment_id'].toString()) ?? 1;

          // Set some defaults
          if (_shippingTypes.isNotEmpty) {
            _selectedShippingTypeId =
                _parseInt(_shippingTypes[0]['ShippingType_ID']);
          }
          if (_commodityTypes.isNotEmpty) {
            _selectedCommodityTypeId =
                _parseInt(_commodityTypes[0]['CommodityType_ID']);
            _selectedCommodityName =
                _commodityTypes[0]['Commodity_Name_en']?.toString();
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  void _generateTrackingNumber() {
    if (!_isAutoTracking || _selectedCustomerId == null) return;

    final customer = _customers.firstWhere(
        (c) => _parseInt(c['id']) == _selectedCustomerId,
        orElse: () => {});
    if (customer.isEmpty) return;

    // Logic: [p_code or Persson_Code]-[Month]-[NextID padded]
    String code = customer['p_code']?.toString() ??
        customer['Persson_Code']?.toString() ??
        'N/A';
    String month = DateFormat('MM').format(_shipmentDate ?? DateTime.now());
    String sequence = _nextShipmentId.toString().padLeft(4, '0');

    setState(() {
      _trackingNumberController.text = '$code-$month-$sequence';
    });
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: CommonAppBar(
        title: 'Add New Shipment',
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black54),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      bottomNavigationBar: _isCustomerSelected ? _buildBottomButtons() : null,
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildStepHeader(1, 'Select Customer',
                        completed: _isCustomerSelected),
                    const SizedBox(height: 12),
                    _buildCustomerSection(),
                    if (_isCustomerSelected) ...[
                      const SizedBox(height: 24),
                      _buildStepHeader(2, 'Shipment Details'),
                      const SizedBox(height: 12),
                      _buildDetailsSection(),
                      const SizedBox(height: 100),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStepHeader(int step, String title, {bool completed = false}) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
              color: completed ? Colors.green : const Color(0xFF455A64),
              shape: BoxShape.circle),
          child: Center(
              child: completed
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : Text('$step',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14))),
        ),
        const SizedBox(width: 12),
        Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3142))),
      ],
    );
  }

  Widget _buildCustomerSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ]),
      child: _buildSearchableField(
        label: 'Search & Select Customer *',
        value: _selectedCustomerName ?? 'Click to search customers...',
        onTap: () => _showSearchableSelection(
          title: 'Select Customer',
          items: _customers,
          idKey: 'id',
          nameKey: 'Name_en',
          subNameKey: 'Naw',
          onSelected: (id, name) {
            setState(() {
              _selectedCustomerId = id;
              _selectedCustomerName = name;
              _isCustomerSelected = true;

              final customer = _customers.firstWhere(
                  (c) => _parseInt(c['id']) == id,
                  orElse: () => {});
              if (customer.isNotEmpty) {
                _destCountryController.text =
                    customer['Country']?.toString() ?? '';
                _destCityController.text =
                    customer['Address']?.toString() ?? '';
              }
              _generateTrackingNumber();
            });
          },
        ),
      ),
    );
  }

  Widget _buildDetailsSection() {
    return Column(
      children: [
        // Tracking & Supplier
        _buildExpandingCard(
          title: 'Tracking & Supplier',
          icon: Icons.local_shipping_outlined,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tracking Number Source',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF455A64))),
                      const SizedBox(height: 6),
                      Container(
                        height: 45,
                        decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200)),
                        child: Row(
                          children: [
                            _buildToggleTab(
                                'Auto',
                                _isAutoTracking,
                                () => setState(() {
                                      _isAutoTracking = true;
                                      _generateTrackingNumber();
                                    })),
                            _buildToggleTab('Manual', !_isAutoTracking,
                                () => setState(() => _isAutoTracking = false)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                          'Tracking Number', _trackingNumberController,
                          readOnly: _isAutoTracking),
                      if (_isAutoTracking)
                        Padding(
                            padding: const EdgeInsets.only(top: 4, left: 4),
                            child: Text(
                                'Suggested: ${_trackingNumberController.text}',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade500))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildTextField(
                        'Supplier Company Name', _supplierNameController)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildTextField(
                        'Sender Reference Number', _supplierRefController)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildTextField(
                        'Destination Country', _destCountryController)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildTextField(
                        'Destination City (Address)', _destCityController)),
              ],
            ),
            const SizedBox(height: 16),
            _buildDropdownMapping(
              label: 'Final Destination Warehouse',
              items: _warehouses,
              idKey: 'Warehouse_ID',
              nameKey: 'Warehouse_Name',
              value: _selectedDestWhId,
              onChanged: (v) => setState(() => _selectedDestWhId = v),
            ),
            const SizedBox(height: 16),
            _buildTextField('Other Name (Receiver)', _otherNameController),
          ],
        ),
        const SizedBox(height: 16),

        // Package Summary
        _buildExpandingCard(
          title: 'Package Summary',
          icon: Icons.inventory_2_outlined,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                    child: _buildTextField('Total Boxes *', _boxesController,
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200)),
                  child: Row(
                    children: [
                      _buildRadio('Box', _packageType == 'Box',
                          (v) => setState(() => _packageType = 'Box')),
                      _buildRadio('Pallet', _packageType == 'Pallet',
                          (v) => setState(() => _packageType = 'Pallet')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildTextField(
                        'Total Pieces (PIC)', _piecesController,
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSearchableField(
                    label: 'Commodity Type',
                    value: _selectedCommodityName ?? 'Select Commodity...',
                    onTap: () => _showSearchableSelection(
                      title: 'Select Commodity',
                      items: _commodityTypes,
                      idKey: 'CommodityType_ID',
                      nameKey: 'Commodity_Name_en',
                      allowCustom: true,
                      onSelected: (id, name) {
                        setState(() {
                          _selectedCommodityTypeId = id;
                          _selectedCommodityName = name;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildTextField('Weight (KG)', _weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true))),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildTextField('Total CBM', _cbmController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true))),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        _buildExpandingCard(
          title: 'Warehouse & Shipping',
          icon: Icons.warehouse_outlined,
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildDropdownMapping(
                    label: 'Origin Warehouse *',
                    items: _warehouses,
                    idKey: 'Warehouse_ID',
                    nameKey: 'Warehouse_Name',
                    value: _selectedOriginWhId,
                    onChanged: (v) => setState(() => _selectedOriginWhId = v),
                    required: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDropdownMapping(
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
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDropdownMapping(
                    label: 'International Carrier',
                    items: _carriers,
                    idKey: 'Carrier_ID',
                    nameKey: 'Carrier_Name',
                    value: _selectedCarrierId,
                    onChanged: (v) => setState(() => _selectedCarrierId = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child:
                        _buildDateField('Shipment Date *', _shipmentDate, (d) {
                  setState(() => _shipmentDate = d);
                  _generateTrackingNumber();
                })),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField('Additional Notes', _notesController),
          ],
        ),
      ],
    );
  }

  Widget _buildToggleTab(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF455A64) : Colors.transparent,
              borderRadius: BorderRadius.circular(10)),
          child: Text(label,
              style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {TextInputType keyboardType = TextInputType.text,
      bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF455A64))),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          style: TextStyle(
              color: readOnly ? Colors.grey.shade600 : Colors.black87),
          decoration: InputDecoration(
            filled: true,
            fillColor: readOnly ? Colors.grey.shade100 : Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF455A64), width: 1.5)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  // Helper widgets (Dropdown, Searchable, BottomButtons, Card, Radio, DateField) - Reused/Simplified
  Widget _buildExpandingCard(
      {required String title,
      required IconData icon,
      required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ]),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: const Color(0xFF455A64), size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF2D3142)))
            ]),
            const Divider(height: 24),
            ...children,
          ])),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4))
      ]),
      child: Row(children: [
        Expanded(
            child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Cancel',
                    style: TextStyle(
                        color: Colors.black87, fontWeight: FontWeight.bold)))),
        const SizedBox(width: 16),
        Expanded(
            child: ElevatedButton(
                onPressed: _saveShipment,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF455A64),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0),
                child: const Text('Add Shipment',
                    style: TextStyle(fontWeight: FontWeight.bold)))),
      ]),
    );
  }

  Widget _buildDropdownMapping(
      {required String label,
      required List<Map<String, dynamic>> items,
      required String idKey,
      required String nameKey,
      int? value,
      required Function(int?) onChanged,
      bool required = false}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF455A64))),
      const SizedBox(height: 6),
      DropdownButtonFormField<int>(
        value: value,
        onChanged: onChanged,
        isExpanded: true,
        decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200))),
        items: items.map((item) {
          final id = _parseInt(item[idKey]);
          final name = item[nameKey]?.toString() ?? 'N/A';
          return DropdownMenuItem<int>(
              value: id, child: Text(name, overflow: TextOverflow.ellipsis));
        }).toList(),
        validator: required ? (v) => v == null ? 'Required' : null : null,
      ),
    ]);
  }

  Widget _buildSearchableField(
      {required String label,
      required String value,
      required VoidCallback onTap}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF455A64))),
      const SizedBox(height: 6),
      InkWell(
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200)),
              child: Row(children: [
                Expanded(
                    child: Text(value,
                        style: TextStyle(
                            fontSize: 14,
                            color: value.contains('Click')
                                ? Colors.grey.shade400
                                : Colors.black87))),
                const Icon(Icons.arrow_drop_down, color: Colors.grey),
              ]))),
    ]);
  }

  Widget _buildRadio(String label, bool isSelected, Function(bool) onChanged) {
    return InkWell(
        onTap: () => onChanged(true),
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: isSelected ? const Color(0xFF455A64) : Colors.grey),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      color: isSelected
                          ? const Color(0xFF455A64)
                          : Colors.grey.shade600,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal)),
            ])));
  }

  Widget _buildDateField(
      String label, DateTime? selectedDate, Function(DateTime) onSelected) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF455A64))),
      const SizedBox(height: 6),
      InkWell(
          onTap: () async {
            final date = await showDatePicker(
                context: context,
                initialDate: selectedDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2030));
            if (date != null) onSelected(date);
          },
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200)),
              child: Row(children: [
                Icon(Icons.calendar_today_outlined,
                    size: 16, color: Colors.grey.shade400),
                const SizedBox(width: 10),
                Text(
                    selectedDate == null
                        ? 'Select Date'
                        : DateFormat('yyyy-MM-dd').format(selectedDate),
                    style: const TextStyle(fontSize: 14)),
              ]))),
    ]);
  }

  void _showSearchableSelection(
      {required String title,
      required List<Map<String, dynamic>> items,
      required String idKey,
      required String nameKey,
      String? subNameKey,
      bool allowCustom = false,
      required Function(dynamic id, String name) onSelected}) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _SearchSelectionSheet(
            title: title,
            items: items,
            idKey: idKey,
            nameKey: nameKey,
            subNameKey: subNameKey,
            allowCustom: allowCustom,
            onSelected: (id, name) {
              onSelected(id, name);
              Navigator.pop(context);
            }));
  }

  Future<void> _saveShipment() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final data = {
      'Customer_Persson_ID': _selectedCustomerId,
      'Entry_User_ID': auth.user?.id,
      'Tracking_Number': _trackingNumberController.text,
      'Origin_Warehouse_ID': _selectedOriginWhId,
      'Final_Destination_Warehouse_ID': _selectedDestWhId,
      'Shipping_Type_ID': _selectedShippingTypeId,
      'Shipment_Date': _shipmentDate != null
          ? DateFormat('yyyy-MM-dd').format(_shipmentDate!)
          : null,
      'Estimated_Delivery_Date': _estDeliveryDate != null
          ? DateFormat('yyyy-MM-dd').format(_estDeliveryDate!)
          : null,
      'Total_Boxes': int.tryParse(_boxesController.text) ?? 1,
      'Total_Pieces': int.tryParse(_piecesController.text) ?? 0,
      'Declared_Total_Weight_KG': double.tryParse(_weightController.text) ?? 0,
      'Declared_Total_CBM': double.tryParse(_cbmController.text) ?? 0,
      'Default_Commodity_Type_ID': _selectedCommodityTypeId == 0
          ? _selectedCommodityName
          : _selectedCommodityTypeId,
      'International_Carrier_ID': _selectedCarrierId,
      'Additional_Notes': _notesController.text,
      'Destination_Country': _destCountryController.text,
      'Destination_City': _destCityController.text,
      'Supplier_Company_Name': _supplierNameController.text,
      'Supplier_Reference_Number': _supplierRefController.text,
      'other_name': _otherNameController.text,
      'Package_Type': _packageType,
    };

    final provider = context.read<ShipmentProvider>();
    final success = await provider.addShipment(data, userId: auth.user?.id);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Shipment created successfully'),
            backgroundColor: Colors.green));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(provider.error ?? 'Failed to create shipment'),
            backgroundColor: Colors.red));
      }
    }
  }
}

class _SearchSelectionSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String idKey;
  final String nameKey;
  final String? subNameKey;
  final bool allowCustom;
  final Function(dynamic id, String name) onSelected;
  const _SearchSelectionSheet(
      {required this.title,
      required this.items,
      required this.idKey,
      required this.nameKey,
      this.subNameKey,
      this.allowCustom = false,
      required this.onSelected});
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
          final name = item[widget.nameKey]?.toString().toLowerCase() ?? '';
          final subName =
              item[widget.subNameKey]?.toString().toLowerCase() ?? '';
          final logo = item['Logo']?.toString().toLowerCase() ?? '';
          final pCode = item['p_code']?.toString().toLowerCase() ?? '';

          return name.contains(query.toLowerCase()) ||
              subName.contains(query.toLowerCase()) ||
              logo.contains(query.toLowerCase()) ||
              pCode.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      child: Column(children: [
        Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2))),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context))
                ])),
        Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
                controller: _searchController,
                onChanged: _filter,
                autofocus: true,
                decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none)))),
        if (widget.allowCustom && _searchController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: InkWell(
              onTap: () => widget.onSelected(0, _searchController.text),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF455A64).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: const Color(0xFF455A64).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.add_circle_outline,
                        color: Color(0xFF455A64)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Add "${_searchController.text}"',
                        style: const TextStyle(
                          color: Color(0xFF455A64),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
            child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredItems.length,
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  final id = int.tryParse(item[widget.idKey].toString()) ?? 0;
                  final nameMain = item[widget.nameKey]?.toString() ?? '';
                  final nameSub = widget.subNameKey != null
                      ? item[widget.subNameKey]?.toString()
                      : null;
                  final country = item['Country']?.toString();
                  final pCode = item['p_code']?.toString();
                  final logoInfo = item['Logo']?.toString();

                  return Column(children: [
                    InkWell(
                        onTap: () => widget.onSelected(
                            id,
                            nameMain.isNotEmpty
                                ? nameMain
                                : (nameSub ?? 'N/A')),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 8),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(
                                            nameMain.isNotEmpty
                                                ? nameMain
                                                : (nameSub ?? 'N/A'),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Color(0xFF2D3142))),
                                        if (nameSub != null &&
                                            nameSub.isNotEmpty &&
                                            nameSub != nameMain)
                                          Text(nameSub,
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey.shade600)),
                                        if (country != null) ...[
                                          const SizedBox(height: 4),
                                          Text('$country (LS-$id)',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade400)),
                                        ],
                                      ])),
                                  if ((logoInfo != null &&
                                          logoInfo.isNotEmpty) ||
                                      (pCode != null && pCode.isNotEmpty))
                                    Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                            border: Border.all(
                                                color: Colors.red.shade100,
                                                width: 0.5),
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                        child: Text(
                                            (logoInfo != null &&
                                                    logoInfo.isNotEmpty)
                                                ? logoInfo
                                                : (pCode ?? ''),
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.red.shade400,
                                                fontWeight: FontWeight.bold))),
                                ]))),
                    Divider(
                        height: 1, thickness: 0.5, color: Colors.grey.shade100),
                  ]);
                })),
      ]),
    );
  }
}
