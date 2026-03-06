import 'dart:convert';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/person.dart';

class ShippingFormPdfHelper {
  static pw.Font? _englishFont;
  static pw.Font? _englishBoldFont;
  static pw.Font? _kurdishFont;
  static pw.Font? _kurdishBoldFont;
  static pw.Font? _chineseFont;

  static Future<void> _loadFonts() async {
    try {
      _englishFont ??= await PdfGoogleFonts.interRegular();
      _englishBoldFont ??= await PdfGoogleFonts.interBold();
    } catch (_) {}

    try {
      _kurdishFont ??= await PdfGoogleFonts.notoSansArabicRegular();
      _kurdishBoldFont ??= await PdfGoogleFonts.notoSansArabicBold();
    } catch (_) {}

    try {
      _chineseFont ??= await PdfGoogleFonts.notoSansSCRegular();
    } catch (_) {}
  }

  static Future<Uint8List> generatePdf({
    required Person person,
    required Map<String, dynamic> addressData,
    required Map<String, dynamic> designSettings,
    String? destination,
    String? otherLogo,
  }) async {
    final pdf = pw.Document();

    try {
      await _loadFonts();
    } catch (e) {
      return Uint8List(0);
    }

    final eng = _englishFont;
    final engBold = _englishBoldFont;
    final kurd = _kurdishFont;
    final kurdBold = _kurdishBoldFont;
    final chi = _chineseFont;

    // Default fonts if loading failed
    final defFont = eng ?? pw.Font.helvetica();
    final defFontBold = engBold ?? pw.Font.helveticaBold();
    final defKurd = kurd ?? defFont;
    final defKurdBold = kurdBold ?? defKurd;

    final fallbacks = [
      if (kurd != null) kurd,
      if (chi != null) chi,
      pw.Font.helvetica(),
    ];

    PdfColor hexToPdfColor(String hex) {
      try {
        hex = hex.replaceAll('#', '');
        if (hex.length == 6) hex = 'FF$hex';
        return PdfColor.fromInt(int.parse(hex, radix: 16));
      } catch (e) {
        return PdfColors.red;
      }
    }

    final headerColor =
        hexToPdfColor(designSettings['header_color'] ?? '#E71D36');
    final labelColor =
        hexToPdfColor(designSettings['label_color'] ?? '#E71D36');
    final contactBgColor =
        hexToPdfColor(designSettings['contact_bg_color'] ?? '#2c3e50');

    pw.Widget smartText(String text,
        {double size = 12,
        bool isBold = false,
        PdfColor? color,
        pw.TextAlign? align,
        pw.TextDirection? dir}) {
      // Improved RTL/Arabic detection for Kurdish characters
      final hasArabic = text.contains(RegExp(r'[\u0600-\u06FF]'));
      final textDir =
          dir ?? (hasArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr);

      return pw.Directionality(
        textDirection: textDir,
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            // CRITICAL: Use Arabic font as primary for Arabic/Kurdish text to ensure correct joining
            font: hasArabic
                ? (isBold ? defKurdBold : defKurd)
                : (isBold ? defFontBold : defFont),
            fontFallback: hasArabic
                ? [if (eng != null) eng, if (chi != null) chi]
                : fallbacks,
            fontSize: size,
            color: color ?? PdfColors.black,
          ),
        ),
      );
    }

    // Decode logos
    pw.Widget? leftLogo;
    if (addressData['left_logo'] != null &&
        addressData['left_logo'].toString().isNotEmpty) {
      try {
        leftLogo = pw.Image(
            pw.MemoryImage(base64Decode(addressData['left_logo'])),
            height: 50,
            width: 50);
      } catch (e) {
        // Logo decoding failed
      }
    }

    pw.Widget? rightLogo;
    if (addressData['right_logo'] != null &&
        addressData['right_logo'].toString().isNotEmpty) {
      try {
        rightLogo = pw.Image(
            pw.MemoryImage(base64Decode(addressData['right_logo'])),
            height: 50);
      } catch (e) {
        // Right logo decoding failed
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(35),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Container(
                decoration: pw.BoxDecoration(
                    border: pw.Border(
                        bottom: pw.BorderSide(color: headerColor, width: 3))),
                padding: const pw.EdgeInsets.only(bottom: 12),
                margin: const pw.EdgeInsets.only(bottom: 25),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    if (leftLogo != null)
                      leftLogo
                    else
                      pw.SizedBox(width: 50, height: 50),
                    pw.Column(
                      children: [
                        smartText('LS Express Company',
                            size: 18, isBold: true, color: PdfColors.grey900),
                        pw.SizedBox(height: 5),
                        smartText('کۆمپانیای لوتکەی شاهۆ',
                            size: 15, color: PdfColors.grey700),
                      ],
                    ),
                    if (rightLogo != null)
                      rightLogo
                    else
                      pw.SizedBox(width: 50, height: 50),
                  ],
                ),
              ),

              // Title Section
              pw.Container(
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey50,
                  border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                padding:
                    const pw.EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                margin: const pw.EdgeInsets.only(bottom: 30),
                child: pw.Column(
                  children: [
                    smartText(addressData['title_en'] ?? 'Shipping Address',
                        size: 17, isBold: true, align: pw.TextAlign.center),
                    if (addressData['subtitle'] != null) ...[
                      pw.SizedBox(height: 5),
                      smartText(addressData['subtitle'],
                          size: 13, align: pw.TextAlign.center),
                    ],
                  ],
                ),
              ),

              // Info Table - Fixed overflow error
              pw.Container(
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300, width: 1),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                margin: const pw.EdgeInsets.only(bottom: 30),
                child: pw.ClipRRect(
                  horizontalRadius: 12,
                  verticalRadius: 12,
                  child: pw.Column(
                    children: [
                      _buildRow(
                          'Customer code:',
                          person.logo +
                              (otherLogo != null && otherLogo.isNotEmpty
                                  ? ' / $otherLogo'
                                  : ''),
                          labelColor,
                          defFontBold,
                          fallbacks),
                      _buildRow('Customer name:', person.nameEn, labelColor,
                          defFontBold, fallbacks),
                      _buildRow('SHIPPING Mark:', person.logo, labelColor,
                          defFontBold, fallbacks),
                      _buildRow(
                          'Destination:',
                          destination ?? person.country ?? '',
                          labelColor,
                          defFontBold,
                          fallbacks,
                          isLast: true),
                    ],
                  ),
                ),
              ),

              // Contact Section
              pw.Container(
                decoration: pw.BoxDecoration(
                    color: contactBgColor,
                    borderRadius: pw.BorderRadius.circular(12)),
                padding: const pw.EdgeInsets.all(20),
                margin: const pw.EdgeInsets.only(bottom: 30),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    smartText('Warehouse Contact Information',
                        size: 14, isBold: true, color: PdfColors.white),
                    pw.SizedBox(height: 15),
                    // Simplified color opacity logic
                    smartText('Address:',
                        size: 10, isBold: true, color: PdfColors.white),
                    smartText(addressData['address'] ?? '',
                        size: 11, color: PdfColors.white),
                    pw.SizedBox(height: 15),
                    if (addressData['staff_data'] != null) ...[
                      smartText('Staff Contacts:',
                          size: 10, isBold: true, color: PdfColors.white),
                      for (var staff in (addressData['staff_data'] as List))
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 8),
                          child: smartText(
                              '${staff['role']}: ${staff['name']} - ${staff['phone']}',
                              size: 11,
                              color: PdfColors.white),
                        ),
                    ],
                  ],
                ),
              ),

              // Notes
              if (addressData['notes'] != null &&
                  addressData['notes'].toString().isNotEmpty)
                pw.Container(
                  decoration: pw.BoxDecoration(
                      color: PdfColors.amber50,
                      border:
                          pw.Border.all(color: PdfColors.amber200, width: 1),
                      borderRadius: pw.BorderRadius.circular(10)),
                  padding: const pw.EdgeInsets.all(15),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      smartText('Important Notes:',
                          size: 11, isBold: true, color: PdfColors.amber900),
                      pw.SizedBox(height: 8),
                      smartText(addressData['notes'],
                          size: 10, color: PdfColors.amber800),
                    ],
                  ),
                ),

              pw.Spacer(),
              pw.Container(
                alignment: pw.Alignment.center,
                child: smartText(
                    'Generated by LS Express Logistics System - ${DateTime.now().toString().split('.')[0]}',
                    size: 9,
                    color: PdfColors.grey500),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildRow(String label, String value, PdfColor labelColor,
      pw.Font fontBold, List<pw.Font> fallbacks,
      {bool isLast = false}) {
    return pw.Container(
      decoration: pw.BoxDecoration(
          border: isLast
              ? null
              : const pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
      child: pw.Row(
        children: [
          pw.Container(
            width: 150,
            padding: const pw.EdgeInsets.all(15),
            color: labelColor,
            child: pw.Text(label,
                style: pw.TextStyle(
                    font: fontBold, fontSize: 12, color: PdfColors.white)),
          ),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(15),
              child: pw.Text(value,
                  style: pw.TextStyle(fontFallback: fallbacks, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}
