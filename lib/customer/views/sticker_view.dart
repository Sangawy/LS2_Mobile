import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:barcode_widget/barcode_widget.dart';
import '../../system/providers/shipment_provider.dart';

class StickerView extends StatefulWidget {
  final int shipmentId;

  const StickerView({super.key, required this.shipmentId});

  @override
  State<StickerView> createState() => _StickerViewState();
}

class _StickerViewState extends State<StickerView> {
  Map<String, dynamic>? _stickerData;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await context
        .read<ShipmentProvider>()
        .fetchStickerData(widget.shipmentId);
    if (mounted) {
      setState(() {
        _stickerData = data;
        _isLoading = false;
        _error = context.read<ShipmentProvider>().error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Box Stickers'),
        actions: [
          if (_stickerData != null)
            IconButton(
              icon: const Icon(Icons.print),
              onPressed: () => _printStickers(),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text('Error: $_error'));
    if (_stickerData == null) return const Center(child: Text('No data found'));

    final boxes = _stickerData!['boxes'] as List? ?? [];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Shipment: ${_stickerData!['tracking_number']}\nTotal Boxes: ${_stickerData!['box_count']}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: boxes.length,
            itemBuilder: (context, index) {
              final box = boxes[index];
              return _buildStickerPreview(box, index + 1);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStickerPreview(Map<String, dynamic> box, int boxNum) {
    final tracking = _stickerData!['tracking_number'] ?? '';
    final destination = _stickerData!['destination'] ?? 'Iraq';
    final city =
        (destination.contains(',') ? destination.split(',')[1] : destination)
            .trim();
    final country =
        (destination.contains(',') ? destination.split(',')[0] : destination)
            .trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(width: 2))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFC62828), // Red logo color
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          'LS',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('LS Express',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 18)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(tracking,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('BOX${boxNum.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 22)),
                  ],
                )
              ],
            ),
          ),
          // Info Grid
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(border: Border.all(width: 1)),
                  child: Column(
                    children: [
                      _gridRow('BOXES: ${_stickerData!['box_count']}',
                          'PCs : ${_stickerData!['pieces_count']}'),
                      _gridRow('Country: $country',
                          'Transport: ${_stickerData!['shipping_type'] ?? 'Air'}'),
                      _gridRow('Zone : ISU-IRQ',
                          'FROM: ${_stickerData!['origin_warehouse'] ?? 'China'}'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      border: Border.all(width: 1), color: Colors.grey[100]),
                  child: Column(
                    children: [
                      const Text('Destination & Pieces',
                          style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.bold)),
                      Text('$city - Box $boxNum',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // QR Code
                QrImageView(
                  data: tracking,
                  version: QrVersions.auto,
                  size: 150.0,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Colors.black,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                // Barcode
                BarcodeWidget(
                  barcode: Barcode.code128(),
                  data: tracking,
                  width: double.infinity,
                  height: 50,
                  drawText: false,
                ),
                const SizedBox(height: 4),
                Text(tracking,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(border: Border.all(width: 1)),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('+964 771 350 1155',
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
                Text('info@ls-express.com',
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridRow(String left, String right) {
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide())),
      child: Row(
        children: [
          Expanded(
              child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration:
                      const BoxDecoration(border: Border(right: BorderSide())),
                  child: Text(left,
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.bold)))),
          Expanded(
              child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Text(right,
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.bold)))),
        ],
      ),
    );
  }

  Future<void> _printStickers() async {
    final pdf = pw.Document();
    final boxes = _stickerData!['boxes'] as List? ?? [];

    // In a real app, you'd load the logo font/image here
    // For this demo, we'll use standard fonts and shapes

    for (int i = 0; i < boxes.length; i++) {
      final boxNum = i + 1;
      final tracking = _stickerData!['tracking_number'] ?? '';
      final destination = _stickerData!['destination'] ?? 'Iraq';
      final city =
          (destination.contains(',') ? destination.split(',')[1] : destination)
              .trim();
      final country =
          (destination.contains(',') ? destination.split(',')[0] : destination)
              .trim();

      pdf.addPage(
        pw.Page(
          pageFormat: const PdfPageFormat(
              100 * PdfPageFormat.mm, 150 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(5 * PdfPageFormat.mm),
              child: pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(width: 2)),
                child: pw.Column(
                  children: [
                    // Header
                    pw.Container(
                      padding: const pw.EdgeInsets.all(5),
                      decoration: const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(width: 2))),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('LS Express',
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 16)),
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text(tracking,
                                  style: const pw.TextStyle(fontSize: 10)),
                              pw.Text('BOX${boxNum.toString().padLeft(2, '0')}',
                                  style: pw.TextStyle(
                                      fontWeight: pw.FontWeight.bold,
                                      fontSize: 18)),
                            ],
                          )
                        ],
                      ),
                    ),
                    // Content
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(10),
                      child: pw.Column(
                        children: [
                          pw.Container(
                            decoration:
                                pw.BoxDecoration(border: pw.Border.all()),
                            child: pw.Column(
                              children: [
                                _pdfGridRow(
                                    'BOXES: ${_stickerData!['box_count']}',
                                    'PCs : ${_stickerData!['pieces_count']}'),
                                _pdfGridRow('Country: $country',
                                    'Transport: ${_stickerData!['shipping_type'] ?? 'Air'}'),
                                _pdfGridRow('Zone : ISU-IRQ',
                                    'FROM: ${_stickerData!['origin_warehouse'] ?? 'China'}',
                                    hasBorder: false),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 10),
                          pw.Container(
                            width: double.infinity,
                            padding: const pw.EdgeInsets.all(5),
                            decoration: pw.BoxDecoration(
                                border: pw.Border.all(),
                                color: PdfColors.grey100),
                            child: pw.Column(
                              children: [
                                pw.Text('Destination & Pieces',
                                    style: const pw.TextStyle(fontSize: 10)),
                                pw.Text('$city - Box $boxNum',
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        fontSize: 14)),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 15),
                          pw.BarcodeWidget(
                            barcode: pw.Barcode.qrCode(),
                            data: tracking,
                            width: 140,
                            height: 140,
                          ),
                          pw.SizedBox(height: 10),
                          pw.BarcodeWidget(
                            barcode: pw.Barcode.code128(),
                            data: tracking,
                            width: 180,
                            height: 30,
                            drawText: false,
                          ),
                          pw.Text(tracking,
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 20)),
                        ],
                      ),
                    ),
                    pw.Spacer(),
                    // Footer
                    pw.Container(
                      margin: const pw.EdgeInsets.all(5),
                      padding: const pw.EdgeInsets.all(3),
                      decoration: pw.BoxDecoration(border: pw.Border.all()),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('+964 771 350 1155',
                              style: pw.TextStyle(
                                  fontSize: 8, fontWeight: pw.FontWeight.bold)),
                          pw.Text('info@ls-express.com',
                              style: pw.TextStyle(
                                  fontSize: 8, fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save());
  }

  pw.Widget _pdfGridRow(String left, String right, {bool hasBorder = true}) {
    return pw.Container(
      decoration: pw.BoxDecoration(
          border: pw.Border(
              bottom: hasBorder ? const pw.BorderSide() : pw.BorderSide.none)),
      child: pw.Row(
        children: [
          pw.Expanded(
              child: pw.Container(
                  padding: const pw.EdgeInsets.all(4),
                  decoration: const pw.BoxDecoration(
                      border: pw.Border(right: pw.BorderSide())),
                  child: pw.Text(left,
                      style: pw.TextStyle(
                          fontSize: 9, fontWeight: pw.FontWeight.bold)))),
          pw.Expanded(
              child: pw.Container(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(right,
                      style: pw.TextStyle(
                          fontSize: 9, fontWeight: pw.FontWeight.bold)))),
        ],
      ),
    );
  }
}
