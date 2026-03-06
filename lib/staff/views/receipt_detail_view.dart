import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../system/models/receipt.dart';
import '../../system/services/api_service.dart';
import '../../system/utils/constants.dart';
import 'receipt_print_view.dart';
import '../../shared/widgets/common_app_bar.dart';

class ReceiptDetailView extends StatefulWidget {
  final ReceiptModel receipt;

  const ReceiptDetailView({super.key, required this.receipt});

  @override
  State<ReceiptDetailView> createState() => _ReceiptDetailViewState();
}

class _ReceiptDetailViewState extends State<ReceiptDetailView> {
  late ReceiptModel _receipt;
  List<dynamic> _items = [];
  bool _isUploading = false;
  bool _isLoading = false;
  String? _receiverIdImagePath;

  @override
  void initState() {
    super.initState();
    _receipt = widget.receipt;
    _receiverIdImagePath = _receipt.receiverIdImagePath;
    _fetchLatestDetails();
  }

  Future<void> _fetchLatestDetails() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService().getReceiptDetails(_receipt.receiptId);
      if (response.data['success'] == true) {
        final data = response.data['data']['receipt'];
        final itemsData = response.data['data']['items'] ?? [];
        if (mounted) {
          setState(() {
            _receipt = ReceiptModel.fromJson(data);
            _items = itemsData;
            _receiverIdImagePath = _receipt.receiverIdImagePath;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      debugPrint('Error fetching receipt details: $e');
    }
  }

  String _getImageUrl() {
    if (_receiverIdImagePath == null || _receiverIdImagePath!.isEmpty) {
      return '';
    }

    final apiUrl = AppConstants.baseUrl;
    var rootUrl = apiUrl.replaceAll(
        RegExp(r'api/customer_app_api\.php.*', caseSensitive: false), '');

    String path = _receiverIdImagePath!;
    if (path.startsWith('/')) {
      path = path.substring(1);
    }

    if (!rootUrl.endsWith('/')) {
      rootUrl += '/';
    }

    return '${rootUrl}image_proxy.php?path=$path';
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() => _isUploading = true);

      final api = ApiService();

      dynamic imageBytes;
      if (kIsWeb) {
        imageBytes = await image.readAsBytes();
      } else {
        imageBytes = await File(image.path).readAsBytes();
      }

      final response = await api.updateReceiptImage(
        receiptId: _receipt.receiptId,
        idImageBytes: imageBytes,
        idImageName: image.name,
      );

      if (response.data['success']) {
        final newPath = response.data['data']['image_path'];
        setState(() {
          _receiverIdImagePath = newPath;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('ID Document uploaded successfully'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        }
      } else {
        throw Exception(response.data['message']);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final dateStr = _receipt.receiptDate != null
        ? DateFormat('MMM dd, yyyy • hh:mm a')
            .format(DateTime.parse(_receipt.receiptDate!))
        : 'Unknown Date';

    final imageUrl = _getImageUrl();

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: 'Receipt Details',
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ReceiptPrintView(receiptId: _receipt.receiptId),
                ),
              );
            },
            icon: const Icon(Icons.print_rounded),
            tooltip: 'Preview & Print PDF',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isLoading)
            LinearProgressIndicator(
              backgroundColor: Colors.transparent,
              color: colorScheme.primary,
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Info Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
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
                                    'Receipt #${_receipt.receiptId}',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dateStr,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${_receipt.itemsCount} Items',
                                  style: TextStyle(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          _buildDetailRow(
                              context, 'Customer', _receipt.customerName),
                          if (_receipt.customerNaw != null &&
                              _receipt.customerNaw!.isNotEmpty)
                            _buildDetailRow(
                                context, 'Local Name', _receipt.customerNaw!),
                          _buildDetailRow(
                              context, 'Warehouse', _receipt.warehouseName),
                          _buildDetailRow(
                              context, 'Received By', _receipt.receivedByName),
                          if (_receipt.receivedByPhone != null &&
                              _receipt.receivedByPhone!.isNotEmpty)
                            _buildDetailRow(
                                context, 'Phone', _receipt.receivedByPhone!),
                          if (_receipt.notes != null &&
                              _receipt.notes!.isNotEmpty)
                            _buildDetailRow(context, 'Notes', _receipt.notes!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Shipment Items Section
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Text(
                      'Shipment Items',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (_items.isEmpty && !_isLoading)
                    Card(
                      elevation: 0,
                      color: colorScheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 48,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No shipments found',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ..._items
                        .map((item) => _buildShipmentItemCard(context, item)),

                  const SizedBox(height: 24),

                  // Receiver ID Image Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Receiver ID Document',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_receiverIdImagePath == null ||
                          _receiverIdImagePath!.isEmpty)
                        FilledButton.tonalIcon(
                          onPressed: _isUploading ? null : _pickAndUploadImage,
                          icon: _isUploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.upload_file),
                          label: Text(_isUploading ? 'Uploading...' : 'Upload'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (imageUrl.isNotEmpty) ...[
                    Stack(
                      children: [
                        Card(
                          elevation: 0,
                          clipBehavior: Clip.antiAlias,
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              height: 200,
                              color: colorScheme.surfaceContainerHighest,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      size: 48,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Image failed to load',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                height: 200,
                                color: colorScheme.surfaceContainerHighest,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: FilledButton.tonal(
                            onPressed:
                                _isUploading ? null : _pickAndUploadImage,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.all(12),
                              shape: const CircleBorder(),
                            ),
                            child: _isUploading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.edit_outlined),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    InkWell(
                      onTap: _isUploading ? null : _pickAndUploadImage,
                      borderRadius: BorderRadius.circular(12),
                      child: Card(
                        elevation: 0,
                        color: colorScheme.surfaceContainerLow,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              _isUploading
                                  ? const CircularProgressIndicator()
                                  : Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 48,
                                      color: colorScheme.primary,
                                    ),
                              const SizedBox(height: 12),
                              Text(
                                _isUploading
                                    ? 'Uploading...'
                                    : 'Tap to upload Receiver ID',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentItemCard(
      BuildContext context, Map<String, dynamic> item) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {}, // No detail view for receipt items specifically currently
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['Tracking_Number'] ?? 'N/A',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          item['Commodity_Type_Name'] ?? 'Standard',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item['Total_Boxes'] ?? 0} Box',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildItemInfo(
                    context,
                    Icons.scale_outlined,
                    '${item['Declared_Total_Weight_KG'] ?? 0} KG',
                  ),
                  _buildItemInfo(
                    context,
                    Icons.view_in_ar_outlined,
                    '${item['Declared_Total_CBM'] ?? 0} CBM',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemInfo(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
