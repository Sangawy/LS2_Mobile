import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'dart:typed_data';
import '../../system/models/receipt.dart';
import '../../system/services/api_service.dart';
import '../../system/utils/receipt_pdf_helper.dart';

class ReceiptPrintView extends StatefulWidget {
  final int receiptId;

  const ReceiptPrintView({super.key, required this.receiptId});

  @override
  State<ReceiptPrintView> createState() => _ReceiptPrintViewState();
}

class _ReceiptPrintViewState extends State<ReceiptPrintView> {
  ReceiptModel? _receipt;
  List<dynamic> _receiptItems = [];
  Map<String, dynamic>? _companyInfo;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchReceiptDetails();
  }

  Future<void> _fetchReceiptDetails() async {
    try {
      final response = await ApiService().getReceiptDetails(widget.receiptId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        setState(() {
          _receipt = ReceiptModel.fromJson(data['receipt'] ?? {});
          _receiptItems = data['items'] ?? [];
          _companyInfo = data['company_info'];
          _isLoading = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = response.data['message'] ?? 'Failed to load receipt';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_errorMessage!),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: $e';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<Uint8List> _generatePdf(PdfPageFormat format) async {
    if (_receipt == null) return Uint8List(0);
    return await ReceiptPdfHelper.generateReceiptPdf(
      receipt: _receipt!,
      items: _receiptItems,
      companyInfo: _companyInfo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Receipt Preview'),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Loading receipt...',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : _receipt == null
              ? Center(
                  child: Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerLow,
                    margin: const EdgeInsets.all(24),
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 64,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Receipt not found',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton.tonal(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Go Back'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : PdfPreview(
                  build: (format) => _generatePdf(format),
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                  pdfFileName: 'Receipt_${widget.receiptId}.pdf',
                  allowPrinting: true,
                  allowSharing: true,
                  maxPageWidth: 700,
                  useActions: true,
                  actions: const [
                    // Custom actions if needed
                  ],
                ),
    );
  }
}
