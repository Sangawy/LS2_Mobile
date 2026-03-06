import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/manifest.dart';
import '../models/shipment.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import '../utils/constants.dart';

class ManifestPdfHelper {
  static pw.Font? _englishFont;
  static pw.Font? _englishBoldFont;
  static pw.Font? _kurdishFont;
  static pw.Font? _kurdishBoldFont;
  static pw.Font? _chineseFont;
  static pw.Font? _chineseBoldFont;
  static pw.Font? _chineseTCFont;
  static pw.Font? _chineseHKFont;
  static pw.Font? _symbolFont;

  static Future<void> _loadFonts() async {
    debugPrint('ManifestPdfHelper: Starting _loadFonts()...');
    try {
      debugPrint('Loading Inter fonts...');
      _englishFont ??= await PdfGoogleFonts.interRegular()
          .timeout(const Duration(seconds: 5));
      _englishBoldFont ??=
          await PdfGoogleFonts.interBold().timeout(const Duration(seconds: 5));

      debugPrint('Loading Kurdish/Arabic fonts...');
      _kurdishFont ??= await PdfGoogleFonts.notoSansArabicRegular()
          .timeout(const Duration(seconds: 5));
      _kurdishBoldFont ??= await PdfGoogleFonts.notoSansArabicBold()
          .timeout(const Duration(seconds: 5));

      debugPrint('Loading Chinese fonts...');
      _chineseFont ??= await PdfGoogleFonts.notoSansSCRegular()
          .timeout(const Duration(seconds: 3));
      _chineseBoldFont ??= await PdfGoogleFonts.notoSansSCBold()
          .timeout(const Duration(seconds: 3));

      try {
        debugPrint('Loading Symbol fonts...');
        _symbolFont ??= await PdfGoogleFonts.notoSansSymbolsRegular()
            .timeout(const Duration(seconds: 2));
      } catch (e) {
        debugPrint('ManifestPdfHelper: Symbol font skipped: $e');
      }

      debugPrint('ManifestPdfHelper: All fonts loaded or skipped.');
    } catch (e) {
      debugPrint('ManifestPdfHelper: Critical error loading fonts: $e');
      // If fonts fail, the PDF will fall back to Helvetica automatically
    }
  }

  static Future<Uint8List> generateManifestPdf({
    required Manifest manifest,
    required List<ShipmentModel> shipments,
    Map<String, dynamic>? companyInfo,
  }) async {
    debugPrint('Entering generateManifestPdf, type: ${manifest.manifestType}');
    if (manifest.manifestType == 'CLEARANCE') {
      return _generateClearancePdf(
        manifest: manifest,
        companyInfo: companyInfo,
      );
    }

    final pdf = pw.Document();
    await _loadFonts();

    final eng = _englishFont ?? pw.Font.helvetica();
    final engBold = _englishBoldFont ?? pw.Font.helveticaBold();
    final kurd = _kurdishFont ?? eng;
    final kurdBold = _kurdishBoldFont ?? kurd;
    final chi = _chineseFont ?? eng;
    final chiBold = _chineseBoldFont ?? chi;
    final chiTC = _chineseTCFont ?? chi;
    final chiHK = _chineseHKFont ?? chi;
    final sym = _symbolFont ?? eng;

    final fallbacks = [kurd, eng, chi, chiTC, chiHK, sym];
    final fallbacksBold = [kurdBold, engBold, chiBold, chiTC, chiHK, sym];

    final primaryColor = PdfColor.fromHex('#2C3E50');
    final accentColor = PdfColor.fromHex('#2D62ED');
    final tableHeaderColor = PdfColor.fromHex('#34495E');

    pw.TextStyle getTextStyle(
        {double size = 10, bool isBold = false, PdfColor? color}) {
      return pw.TextStyle(
        font: isBold ? engBold : eng,
        fontFallback: isBold ? fallbacksBold : fallbacks,
        fontSize: size,
        color: color ?? PdfColors.black,
      );
    }

    pw.Widget smartText(String text,
        {double size = 10,
        bool isBold = false,
        PdfColor? color,
        pw.TextAlign? align}) {
      final hasArabic = text.contains(RegExp(r'[\u0600-\u06FF]'));
      return pw.Directionality(
        textDirection: hasArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        child: pw.Text(
          text,
          textAlign: align,
          style: getTextStyle(size: size, isBold: isBold, color: color),
        ),
      );
    }

    // Process Logo
    pw.MemoryImage? logoImage;
    if (companyInfo != null && companyInfo['Logo_Path'] != null) {
      String logoPath = companyInfo['Logo_Path'].toString();
      // Remove leading slash if any
      if (logoPath.startsWith('/')) logoPath = logoPath.substring(1);
      // Remove 'backend/' prefix if it's already there (proxy expects path relative to backend)
      if (logoPath.startsWith('backend/')) {
        logoPath = logoPath.replaceFirst('backend/', '');
      }

      String fullLogoUrl = '';
      try {
        final baseUri = Uri.parse(AppConstants.baseUrl);
        final baseUrlDir =
            baseUri.path.substring(0, baseUri.path.lastIndexOf('/') + 1);
        // Backend root is one level up from 'api/'
        final backendRootPath = baseUrlDir.endsWith('/api/')
            ? baseUrlDir.substring(0, baseUrlDir.length - 4)
            : baseUrlDir;

        fullLogoUrl = baseUri.replace(
          path: '${backendRootPath}image_proxy.php',
          queryParameters: {
            ...baseUri.queryParameters,
            'path': logoPath,
          },
        ).toString();

        debugPrint('ManifestPdfHelper: Fetching logo bytes from: $fullLogoUrl');
        final response = await Dio().get<List<int>>(
          fullLogoUrl,
          options: Options(
            responseType: ResponseType.bytes,
            sendTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
          ),
        );
        if (response.data != null && response.data!.isNotEmpty) {
          logoImage = pw.MemoryImage(Uint8List.fromList(response.data!));
          debugPrint(
              'ManifestPdfHelper: Logo loaded, size: ${response.data!.length}');
        } else {
          debugPrint('ManifestPdfHelper: Logo response data empty');
        }
      } catch (e) {
        debugPrint(
            'ManifestPdfHelper: Error loading logo from $fullLogoUrl: $e');
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        header: (context) {
          // تەنها لە پەڕەی یەکەمدا header-ی سەرەکی پیشان بدە
          if (context.pageNumber == 1) {
            return pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logoImage != null) ...[
                          pw.Image(logoImage, width: 60, height: 60),
                          pw.SizedBox(width: 15),
                        ],
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            smartText(
                                companyInfo?['Company_Name_EN'] ?? 'LS Express',
                                size: 20,
                                isBold: true,
                                color: primaryColor),
                            pw.SizedBox(height: 4),
                            smartText(
                                companyInfo?['Company_Description_EN'] ??
                                    'For General Trading and Transportation / Limited',
                                size: 9,
                                color: PdfColors.grey700),
                            pw.SizedBox(height: 4),
                            smartText(
                                companyInfo?['Address_EN'] ??
                                    'Iraq - Sulaymaniyah, Kawa Street - Haji Salih Qasim Market',
                                size: 9,
                                color: PdfColors.grey700),
                            smartText(
                                'Tel: ${companyInfo?['Phone'] ?? ''} | Email: ${companyInfo?['Email'] ?? ''}',
                                size: 9,
                                color: PdfColors.grey700),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('MANIFEST',
                            style: pw.TextStyle(
                                font: engBold,
                                fontFallback: fallbacks,
                                fontSize: 24,
                                color: primaryColor)),
                        pw.Text('Shipping & Cargo Documentation',
                            style: pw.TextStyle(
                                font: eng,
                                fontFallback: fallbacks,
                                fontSize: 10,
                                fontStyle: pw.FontStyle.italic,
                                color: PdfColors.grey600)),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Divider(thickness: 1, color: PdfColors.grey300),
                pw.SizedBox(height: 20),
              ],
            );
          }
          // لە پەڕەکانی دیکەدا هیچ header-ێک نیە (تەنها header-ی خشتەکە لە build بەشدا)
          return pw.SizedBox.shrink();
        },
        build: (context) => [
          // ڕیزی یەکەم: زانیارییە سەرەکیەکان
          pw.Row(
            children: [
              _buildInfoBox('MANIFEST NO:', manifest.manifestNumber,
                  accentColor, getTextStyle),
              pw.SizedBox(width: 10),
              _buildInfoBox(
                  'CREATED DATE:',
                  manifest.createdAt?.split(' ')[0] ?? '-',
                  accentColor,
                  getTextStyle),
              pw.SizedBox(width: 10),
              _buildInfoBox('CONTAINER NO:', manifest.containerNumber ?? '-',
                  accentColor, getTextStyle),
            ],
          ),
          pw.SizedBox(height: 10),
          // ڕیزی دووەم: زانیاری warehouse و B/L
          pw.Row(
            children: [
              _buildInfoBox('B/L NUMBER:', manifest.blNumber ?? '-',
                  accentColor, getTextStyle),
              pw.SizedBox(width: 10),
              _buildInfoBox(
                  'DEPARTURE WAREHOUSE:',
                  manifest.departureWarehouse ?? '-',
                  accentColor,
                  getTextStyle),
              pw.SizedBox(width: 10),
              _buildInfoBox('ARRIVAL WAREHOUSE:',
                  manifest.arrivalWarehouse ?? '-', accentColor, getTextStyle),
            ],
          ),
          pw.SizedBox(height: 30),

          // Shipment Summary
          pw.Container(
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.blue, width: 2),
                bottom: pw.BorderSide(color: PdfColors.blue, width: 2),
              ),
            ),
            child: pw.Text('SHIPMENT SUMMARY',
                style: pw.TextStyle(
                    font: engBold, fontSize: 12, color: accentColor)),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem('SHIPMENTS', manifest.totalShipments.toString(),
                  getTextStyle),
              _buildSummaryItem(
                  'BOXES',
                  shipments
                      .fold(0, (sum, item) => sum + item.totalBoxes)
                      .toString(),
                  getTextStyle),
              _buildSummaryItem(
                  'PIECES',
                  shipments
                      .fold(0, (sum, item) => sum + item.totalPieces)
                      .toString(),
                  getTextStyle),
              _buildSummaryItem(
                  'WEIGHT (KG)',
                  shipments
                      .fold(0.0, (sum, item) => sum + item.weight)
                      .toStringAsFixed(2),
                  getTextStyle),
              _buildSummaryItem(
                  'CBM',
                  shipments
                      .fold(0.0, (sum, item) => sum + item.cbm)
                      .toStringAsFixed(3),
                  getTextStyle),
            ],
          ),
          pw.SizedBox(height: 30),

          // Detailed Table
          pw.Text('DETAILED SHIPMENT LIST',
              style: pw.TextStyle(
                  font: engBold, fontSize: 12, color: primaryColor)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            context: context,
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            headerDecoration: pw.BoxDecoration(color: tableHeaderColor),
            headerHeight: 25,
            cellHeight: 30,
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.center,
              4: pw.Alignment.center,
              5: pw.Alignment.center,
              6: pw.Alignment.centerRight,
              7: pw.Alignment.centerRight,
              8: pw.Alignment.centerLeft,
            },
            headerStyle: pw.TextStyle(
              font: engBold,
              fontFallback: fallbacks,
              fontSize: 7,
              color: PdfColors.white,
            ),
            cellStyle: getTextStyle(size: 8),
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            headers: [
              '#',
              'TRACKING NUMBER',
              'CUSTOMER NAME',
              'CODE',
              'BOXES',
              'PIECES',
              'WEIGHT (KG)',
              'CBM',
              'COMMODITY TYPE',
            ],
            data: shipments.asMap().entries.map((entry) {
              final i = entry.key;
              final s = entry.value;
              return [
                (i + 1).toString(),
                s.trackingNumber,
                s.customerName ?? '',
                s.customerLogo ?? '',
                s.totalBoxes.toString(),
                s.totalPieces.toString(),
                s.weight.toStringAsFixed(2),
                s.cbm.toStringAsFixed(4),
                s.commodityType ?? 'General Cargo',
              ];
            }).toList(),
          ),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 20),
          child: pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
              style: getTextStyle(size: 8, color: PdfColors.grey500)),
        ),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildInfoBox(
      String label,
      String value,
      PdfColor color,
      pw.TextStyle Function({double size, bool isBold, PdfColor? color})
          getStyle) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border(left: pw.BorderSide(color: color, width: 3)),
          color: PdfColors.grey100,
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: getStyle(size: 7, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: getStyle(size: 10, isBold: true)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildSummaryItem(
      String label,
      String value,
      pw.TextStyle Function({double size, bool isBold, PdfColor? color})
          getStyle) {
    return pw.Column(
      children: [
        pw.Text(label, style: getStyle(size: 7, color: PdfColors.grey600)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: getStyle(size: 14, isBold: true)),
      ],
    );
  }

  static Future<Uint8List> _generateClearancePdf({
    required Manifest manifest,
    Map<String, dynamic>? companyInfo,
  }) async {
    final pdf = pw.Document();
    await _loadFonts();

    final eng = _englishFont ?? pw.Font.helvetica();
    final engBold = _englishBoldFont ?? pw.Font.helveticaBold();
    final kurd = _kurdishFont ?? eng;
    final kurdBold = _kurdishBoldFont ?? kurd;
    final chi = _chineseFont ?? eng;
    final chiBold = _chineseBoldFont ?? chi;
    final chiTC = _chineseTCFont ?? chi;
    final chiHK = _chineseHKFont ?? chi;
    final sym = _symbolFont ?? eng;

    final fallbacks = [kurd, eng, chi, chiTC, chiHK, sym];
    final fallbacksBold = [kurdBold, engBold, chiBold, chiTC, chiHK, sym];

    final primaryRed = PdfColor.fromHex('#8B1C1C');
    final sectionBg = PdfColor.fromHex('#F8F9FA');
    final borderColor = PdfColor.fromHex('#E9ECEF');

    pw.TextStyle getTextStyle({
      double size = 10,
      bool isBold = false,
      PdfColor? color,
      bool useKurdishAsPrimary = false,
    }) {
      return pw.TextStyle(
        font: useKurdishAsPrimary
            ? (isBold ? kurdBold : kurd)
            : (isBold ? engBold : eng),
        fontFallback: isBold ? fallbacksBold : fallbacks,
        fontSize: size,
        color: color ?? PdfColors.black,
      );
    }

    // Process Logo
    pw.MemoryImage? logoImage;
    if (companyInfo != null && companyInfo['Logo_Path'] != null) {
      String logoPath = companyInfo['Logo_Path'].toString();
      if (logoPath.startsWith('/')) logoPath = logoPath.substring(1);
      if (logoPath.startsWith('backend/')) {
        logoPath = logoPath.replaceFirst('backend/', '');
      }
      String fullLogoUrl = '';
      try {
        final baseUri = Uri.parse(AppConstants.baseUrl);
        final baseUrlDir =
            baseUri.path.substring(0, baseUri.path.lastIndexOf('/') + 1);
        final backendRootPath = baseUrlDir.endsWith('/api/')
            ? baseUrlDir.substring(0, baseUrlDir.length - 4)
            : baseUrlDir;

        fullLogoUrl = baseUri.replace(
          path: '${backendRootPath}image_proxy.php',
          queryParameters: {
            ...baseUri.queryParameters,
            'path': logoPath,
          },
        ).toString();

        debugPrint(
            'ManifestPdfHelper: Fetching clearance logo from: $fullLogoUrl');
        final response = await Dio().get<List<int>>(fullLogoUrl,
            options: Options(
              responseType: ResponseType.bytes,
              sendTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
            ));
        if (response.data != null && response.data!.isNotEmpty) {
          logoImage = pw.MemoryImage(Uint8List.fromList(response.data!));
          debugPrint('ManifestPdfHelper: Clearance logo loaded');
        }
      } catch (e) {
        debugPrint('ManifestPdfHelper: Error loading clearance logo: $e');
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0),
        build: (context) {
          return pw.Column(
            children: [
              // HEADER
              pw.Container(
                height: 160,
                color: primaryRed,
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Row(
                      children: [
                        if (logoImage != null)
                          pw.Container(
                            width: 80,
                            height: 80,
                            decoration: pw.BoxDecoration(
                              color: PdfColors.white,
                              borderRadius: pw.BorderRadius.circular(8),
                            ),
                            padding: const pw.EdgeInsets.all(5),
                            child: pw.Image(logoImage),
                          ),
                        pw.SizedBox(width: 20),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.Text(
                                companyInfo?['Company_Name_EN'] ?? 'LS Express',
                                style: pw.TextStyle(
                                    font: engBold,
                                    fontSize: 24,
                                    color: PdfColors.white)),
                            pw.SizedBox(height: 5),
                            pw.Container(
                              width: 300,
                              child: pw.Text(
                                companyInfo?['Address_EN'] ??
                                    'Iraq - Sulaymaniyah, Kawa Street - Haji Salih Qasim Market - Floor 2 - Shop 34',
                                style: pw.TextStyle(
                                    font: eng,
                                    fontSize: 9,
                                    color: PdfColors.white),
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              '${companyInfo?['Phone'] ?? '+964 771 950 1156'} | ${companyInfo?['Email'] ?? 'info@ls-express.com'}',
                              style: pw.TextStyle(
                                  font: eng,
                                  fontSize: 9,
                                  color: PdfColors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Text('Customs',
                            style: pw.TextStyle(
                                font: engBold,
                                fontSize: 22,
                                color: PdfColors.white)),
                        pw.Text('Clearance',
                            style: pw.TextStyle(
                                font: engBold,
                                fontSize: 22,
                                color: PdfColors.white)),
                        pw.SizedBox(height: 10),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 15, vertical: 5),
                          decoration: pw.BoxDecoration(
                            color: const PdfColor(1, 1, 1, 0.9),
                            borderRadius: pw.BorderRadius.circular(20),
                          ),
                          child: pw.Text(manifest.manifestNumber,
                              style: pw.TextStyle(
                                  font: engBold,
                                  fontSize: 12,
                                  color: primaryRed)),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 15, vertical: 5),
                          decoration: pw.BoxDecoration(
                            color: const PdfColor(1, 1, 1, 0.9),
                            borderRadius: pw.BorderRadius.circular(20),
                          ),
                          child: pw.Text(
                            DateFormat('MMM d, yyyy').format(DateTime.tryParse(
                                    manifest.departureDate ?? '') ??
                                DateTime.now()),
                            style: pw.TextStyle(
                                font: engBold, fontSize: 10, color: primaryRed),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.Padding(
                padding: const pw.EdgeInsets.all(30),
                child: pw.Column(
                  children: [
                    // ROW 1: Details and Info
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: _buildClearanceBox(
                            title: 'CLEARANCE DETAILS',
                            items: [
                              {
                                'label': 'Clearance Number',
                                'value': manifest.manifestNumber
                              },
                              {
                                'label': 'B/L Number',
                                'value': manifest.blNumber ?? '-'
                              },
                              {
                                'label': 'Clearance Date',
                                'value':
                                    manifest.departureDate?.split(' ')[0] ?? '-'
                              },
                              {
                                'label': 'Status',
                                'value': manifest.status,
                                'isBadge': true
                              },
                            ],
                            primaryRed: primaryRed,
                            getStyle: getTextStyle,
                          ),
                        ),
                        pw.SizedBox(width: 20),
                        pw.Expanded(
                          child: _buildClearanceBox(
                            title: 'CONTAINER INFORMATION',
                            items: [
                              {
                                'label': 'Container Number',
                                'value': manifest.containerNumber ?? '-'
                              },
                              {
                                'label': 'Container Type',
                                'value': manifest.containerType ?? '-'
                              },
                              {
                                'label': 'Seal Number',
                                'value': manifest.sealNumber ?? '-'
                              },
                              {
                                'label': 'Vessel/Voyage',
                                'value': manifest.vesselArrivalDate ?? '-'
                              },
                            ],
                            primaryRed: primaryRed,
                            getStyle: getTextStyle,
                          ),
                        ),
                      ],
                    ),

                    pw.SizedBox(height: 25),

                    // CUSTOMER INFORMATION
                    _buildClearanceSectionHeader(
                        'CUSTOMER INFORMATION', primaryRed, getTextStyle),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          vertical: 15, horizontal: 10),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _buildFieldItem('Customer Name',
                              manifest.customerName ?? '-', 3, getTextStyle),
                          _buildFieldItem('Customer Code',
                              manifest.customerCode ?? '-', 1, getTextStyle),
                          _buildFieldItem('Phone',
                              manifest.customerPhone ?? '-', 1, getTextStyle),
                        ],
                      ),
                    ),

                    pw.SizedBox(height: 25),

                    // ORIGIN & DESTINATION
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _buildClearanceSectionHeader(
                                  'ORIGIN', primaryRed, getTextStyle),
                              pw.Container(
                                padding: const pw.EdgeInsets.all(12),
                                decoration: pw.BoxDecoration(
                                    border: pw.Border.all(color: borderColor),
                                    color: sectionBg),
                                child: pw.Column(
                                  children: [
                                    _buildLabelValueRow(
                                        'Port of Loading',
                                        manifest.portOfLoading ?? '-',
                                        getTextStyle),
                                    pw.SizedBox(height: 10),
                                    _buildLabelValueRow(
                                        'Origin Country', '-', getTextStyle),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        pw.SizedBox(width: 20),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _buildClearanceSectionHeader(
                                  'DESTINATION', primaryRed, getTextStyle),
                              pw.Container(
                                padding: const pw.EdgeInsets.all(12),
                                decoration: pw.BoxDecoration(
                                    border: pw.Border.all(color: borderColor),
                                    color: sectionBg),
                                child: pw.Column(
                                  children: [
                                    _buildLabelValueRow(
                                        'Port of Discharge',
                                        manifest.portOfDischarge ?? '-',
                                        getTextStyle),
                                    pw.SizedBox(height: 10),
                                    _buildLabelValueRow(
                                        'Destination Warehouse',
                                        manifest.arrivalWarehouse ?? '-',
                                        getTextStyle),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    pw.SizedBox(height: 25),

                    // CARGO DETAILS
                    _buildClearanceSectionHeader(
                        'CARGO DETAILS', primaryRed, getTextStyle),
                    pw.Table(
                      border: pw.TableBorder.all(color: borderColor),
                      children: [
                        pw.TableRow(
                          decoration:
                              const pw.BoxDecoration(color: PdfColors.white),
                          children: [
                            _buildTableHeader('Description', getTextStyle),
                            _buildTableHeader('Weight (KG)', getTextStyle),
                            _buildTableHeader('Packages', getTextStyle),
                            _buildTableHeader('CBM', getTextStyle),
                          ],
                        ),
                        pw.TableRow(
                          children: [
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(10),
                              child: pw.Text(manifest.cargoDescription ?? '-',
                                  textAlign: pw.TextAlign.center,
                                  style: getTextStyle(size: 9)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(10),
                              child: pw.Text(
                                  manifest.weightKg?.toStringAsFixed(2) ??
                                      '0.00',
                                  textAlign: pw.TextAlign.center,
                                  style: getTextStyle(size: 10, isBold: true)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(10),
                              child: pw.Text(
                                  manifest.numberOfPackages?.toString() ?? '0',
                                  textAlign: pw.TextAlign.center,
                                  style: getTextStyle(size: 10, isBold: true)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(10),
                              child: pw.Text(
                                  manifest.cbm?.toStringAsFixed(2) ?? '0.00',
                                  textAlign: pw.TextAlign.center,
                                  style: getTextStyle(size: 10, isBold: true)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // FOOTER
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: const pw.BoxDecoration(
                    border: pw.Border(
                        top: pw.BorderSide(color: PdfColors.grey200))),
                child: pw.Column(
                  children: [
                    pw.Text(
                        'Printed on: ${DateFormat('M/d/yyyy, h:mm:ss a').format(DateTime.now())}',
                        style: pw.TextStyle(
                            font: eng, fontSize: 8, color: PdfColors.grey600)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${companyInfo?['Company_Name_EN'] ?? 'LS Express'} - ${companyInfo?['Address_EN'] ?? 'Iraq - Sulaymaniyah, Kawa Street - Haji Salih Qasim Market - Floor 2 - Shop 34'}',
                      style: pw.TextStyle(
                          font: eng, fontSize: 8, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildClearanceBox({
    required String title,
    required List<Map<String, dynamic>> items,
    required PdfColor primaryRed,
    required pw.TextStyle Function(
            {double size,
            bool isBold,
            PdfColor? color,
            bool useKurdishAsPrimary})
        getStyle,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColor.fromHex('#E9ECEF')),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColor.fromHex('#E9ECEF')))),
            child: pw.Row(
              children: [
                pw.Text(title,
                    style: getStyle(size: 8, isBold: true, color: primaryRed)),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              children: items.map((item) {
                final val = item['value'].toString();
                final hasArabic = val.contains(RegExp(r'[\u0600-\u06FF]'));
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(item['label'],
                          style: getStyle(size: 8, color: PdfColors.grey600)),
                      if (item['isBadge'] == true)
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 15, vertical: 4),
                          decoration: pw.BoxDecoration(
                            color: const PdfColor(0.176, 0.384, 0.929),
                            borderRadius: pw.BorderRadius.circular(20),
                          ),
                          child: pw.Text(val,
                              style: getStyle(
                                  size: 8,
                                  isBold: true,
                                  color: PdfColors.white,
                                  useKurdishAsPrimary: hasArabic)),
                        )
                      else
                        pw.Directionality(
                          textDirection: hasArabic
                              ? pw.TextDirection.rtl
                              : pw.TextDirection.ltr,
                          child: pw.Text(val,
                              style: getStyle(
                                  size: 8,
                                  isBold: true,
                                  useKurdishAsPrimary: hasArabic)),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildClearanceSectionHeader(
      String title,
      PdfColor primaryRed,
      pw.TextStyle Function(
              {double size,
              bool isBold,
              PdfColor? color,
              bool useKurdishAsPrimary})
          getStyle) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title,
            style: getStyle(size: 8, isBold: true, color: primaryRed)),
        pw.SizedBox(height: 5),
        pw.Container(height: 1, color: primaryRed),
        pw.SizedBox(height: 5),
      ],
    );
  }

  static pw.Widget _buildFieldItem(
      String label,
      String value,
      int flex,
      pw.TextStyle Function(
              {double size,
              bool isBold,
              PdfColor? color,
              bool useKurdishAsPrimary})
          getStyle) {
    final hasArabic = value.contains(RegExp(r'[\u0600-\u06FF]'));
    return pw.Expanded(
      flex: flex,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: getStyle(size: 8, color: PdfColors.grey600)),
          pw.SizedBox(height: 2),
          pw.Directionality(
            textDirection:
                hasArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            child: pw.Text(value,
                style: getStyle(
                    size: 9, isBold: true, useKurdishAsPrimary: hasArabic)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildLabelValueRow(
      String label,
      String value,
      pw.TextStyle Function(
              {double size,
              bool isBold,
              PdfColor? color,
              bool useKurdishAsPrimary})
          getStyle) {
    final hasArabic = value.contains(RegExp(r'[\u0600-\u06FF]'));
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: getStyle(size: 8, color: PdfColors.grey600)),
        pw.Directionality(
          textDirection:
              hasArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Text(value,
              style: getStyle(
                  size: 8, isBold: true, useKurdishAsPrimary: hasArabic)),
        ),
      ],
    );
  }

  static pw.Widget _buildTableHeader(
      String title,
      pw.TextStyle Function(
              {double size,
              bool isBold,
              PdfColor? color,
              bool useKurdishAsPrimary})
          getStyle) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(title,
          textAlign: pw.TextAlign.center,
          style: getStyle(size: 8, isBold: true)),
    );
  }
}
