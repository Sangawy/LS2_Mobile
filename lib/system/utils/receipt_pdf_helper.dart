import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/receipt.dart';
import 'constants.dart';

class ReceiptPdfHelper {
  static const PdfColor lsRed = PdfColor.fromInt(0xFFB71C1C); // Dark Red

  static Future<Uint8List> generateReceiptPdf({
    required ReceiptModel receipt,
    required List<dynamic> items,
    Map<String, dynamic>? companyInfo,
  }) async {
    final pdf = pw.Document();

    // Load Fonts: Use Google Fonts for standard fonts to ensure reliability
    final fontRegular = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    final fontIcons = await PdfGoogleFonts.materialIcons();
    final fontChinese = await PdfGoogleFonts.notoSansSCRegular();

    // Kurdish Font: Try local asset first for best rendering, fallback to Google if asset fails
    pw.Font fontArabic;
    pw.Font fontArabicBold;

    try {
      final fontArabicData =
          await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf');
      final fontArabicBoldData =
          await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf');
      fontArabic = pw.Font.ttf(fontArabicData);
      fontArabicBold = pw.Font.ttf(fontArabicBoldData);
    } catch (e) {
      fontArabic = await PdfGoogleFonts.notoSansArabicRegular();
      fontArabicBold = await PdfGoogleFonts.notoSansArabicBold();
    }

    // Company Data
    final companyName = companyInfo?['Company_Name_en'] ??
        companyInfo?['Company_Name_EN'] ??
        'LS Express';
    final companyAddress = companyInfo?['Address_en'] ??
        companyInfo?['Address_EN'] ??
        'Iraq - Sulaymaniyah';
    final companyPhone = companyInfo?['Phone_Number'] ??
        companyInfo?['Phone'] ??
        companyInfo?['Mobile'] ??
        '';
    final companyEmail =
        companyInfo?['Email'] ?? companyInfo?['email'] ?? 'info@ls-express.com';
    final companyHeader = companyInfo?['Header_Text_en'] ??
        'For General Trading and Transportation / Limited';

    // Load Logo
    pw.ImageProvider? logoImage;
    if (companyInfo != null) {
      try {
        // Try all casing variants
        final logoPath = companyInfo['Company_Logo'] ??
            companyInfo['Logo_Path'] ??
            companyInfo['Logo_Alt_Path'] ??
            companyInfo['logo_path'] ??
            companyInfo['company_logo'];

        if (logoPath != null && logoPath.toString().isNotEmpty) {
          final apiUrl = AppConstants.baseUrl;
          // Clean base URL to get root (remove api/customer_app_api.php)
          var rootUrl =
              apiUrl.replaceAll(RegExp(r'api/customer_app_api\.php.*'), '');

          String path = logoPath.toString();
          // Remove leading slash from path if rootUrl ends with slash
          if (rootUrl.endsWith('/') && path.startsWith('/')) {
            path = path.substring(1);
          } else if (!rootUrl.endsWith('/') && !path.startsWith('/')) {
            rootUrl += '/';
          }

          final logoUrl = rootUrl + path;
          // print('Loading Logo from: $logoUrl');
          logoImage = await networkImage(logoUrl);
        }
      } catch (_) {}
    }

    // Fallback to local asset if network failed
    if (logoImage == null) {
      try {
        // loading from local assets
        final logoBytes =
            await rootBundle.load('assets/images/Lsexpresslogo.png');
        logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
      } catch (_) {}
    }

    // Theme setup for automatic TextDirection handling if possible, but manual is safer for mixed
    // For proper Arabic rendering, we rely on the font capabilities and TextDirection

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        theme: pw.ThemeData.withFont(
          base: fontRegular,
          bold: fontBold,
          icons: fontIcons,
          fontFallback: [fontArabic, fontArabicBold, fontChinese],
        ),
        build: (pw.Context context) {
          return [
            // Header Section
            _buildHeader(
                companyName,
                companyHeader,
                companyAddress,
                companyPhone,
                companyEmail,
                fontBold,
                fontRegular,
                fontArabic,
                fontIcons,
                logoImage),
            pw.SizedBox(height: 10),

            pw.Center(
                child: pw.Text('Customer Goods Receipt',
                    style: pw.TextStyle(
                        font: fontBold, fontSize: 16, color: lsRed))),
            pw.SizedBox(height: 15),

            // Receipt Info Bar
            _buildReceiptInfoBar(receipt, fontBold, fontRegular),
            pw.SizedBox(height: 15),

            // Customer Details Section
            _buildSectionHeader('CUSTOMER DETAILS', fontBold),
            _buildCustomerDetails(receipt, fontRegular, fontBold, fontArabic),
            pw.SizedBox(height: 15),

            // Items List Section
            _buildSectionHeader('LIST OF ITEMS', fontBold),
            _buildItemsTable(items, fontRegular, fontBold, fontArabic),
            pw.SizedBox(height: 15),

            // Notes Section
            if (receipt.notes != null && receipt.notes!.isNotEmpty) ...[
              _buildSectionHeader('NOTES', fontBold),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                color: PdfColors.yellow50,
                child: pw.Text(receipt.notes!,
                    style: pw.TextStyle(
                        font: fontArabic, fontFallback: [fontRegular]),
                    textDirection: _getTextDirection(receipt.notes!)),
              ),
              pw.SizedBox(height: 15),
            ],

            // Receiver ID Image
            if (receipt.receiverIdImagePath != null) ...[
              pw.SizedBox(height: 10),
              pw.Text('Receiver ID:',
                  style: pw.TextStyle(font: fontBold, fontSize: 10)),
              pw.SizedBox(height: 5),
            ],
          ];
        },
        footer: (pw.Context context) {
          return pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
            // Signatures
            _buildFooter(fontRegular),
            pw.SizedBox(height: 20),
            _buildGeneratedFooter(receipt, fontRegular),
          ]);
        },
      ),
    );

    return pdf.save();
  }

  static pw.TextDirection _getTextDirection(String text) {
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    return hasArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  }

  static pw.Widget _buildHeader(
      String name,
      String subHeader,
      String address,
      String phone,
      String email,
      pw.Font fontBold,
      pw.Font fontRegular,
      pw.Font fontArabic,
      pw.Font fontIcons,
      pw.ImageProvider? logoImage) {
    return pw.Column(children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        if (logoImage != null)
          pw.Image(logoImage, width: 80, height: 80)
        else
          pw.Container(
            width: 70,
            height: 70,
            decoration:
                const pw.BoxDecoration(color: lsRed, shape: pw.BoxShape.circle),
            child: pw.Center(
                child: pw.Text('LS',
                    style: pw.TextStyle(
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 24))),
          ),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text(name,
              style: pw.TextStyle(font: fontBold, fontSize: 24, color: lsRed)),
          pw.Text(subHeader,
              style: pw.TextStyle(
                  font: fontRegular, fontSize: 10, color: PdfColors.grey600)),
        ])
      ]),
      pw.SizedBox(height: 15),
      pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFFFF5F5), // Very light pink
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFFFCDD2))),
          child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                // Address Row
                pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(String.fromCharCode(0xe0c8), // Location
                          style: pw.TextStyle(
                              font: fontIcons, fontSize: 14, color: lsRed)),
                      pw.SizedBox(width: 6),
                      pw.Text(address,
                          style: pw.TextStyle(
                              fontSize: 9,
                              font: fontRegular,
                              fontFallback: [fontArabic],
                              color: PdfColors.grey800)),
                    ]),
                pw.SizedBox(height: 8),
                // Contact Row (Phone + Email)
                pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(String.fromCharCode(0xe0b0), // Phone
                          style: pw.TextStyle(
                              font: fontIcons, fontSize: 14, color: lsRed)),
                      pw.SizedBox(width: 6),
                      pw.Text(phone,
                          style: pw.TextStyle(
                              fontSize: 10,
                              font: fontRegular,
                              color: PdfColors.grey800)),
                      pw.SizedBox(width: 25),
                      pw.Text(String.fromCharCode(0xe158), // Email
                          style: pw.TextStyle(
                              font: fontIcons, fontSize: 14, color: lsRed)),
                      pw.SizedBox(width: 6),
                      pw.Text(email,
                          style: pw.TextStyle(
                              fontSize: 10,
                              font: fontRegular,
                              color: PdfColors.grey800)),
                    ])
              ]))
    ]);
  }

  static pw.Widget _buildReceiptInfoBar(
      ReceiptModel receipt, pw.Font fontBold, pw.Font fontRegular) {
    return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 6),
        decoration: const pw.BoxDecoration(
            border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300),
                bottom: pw.BorderSide(color: PdfColors.grey300))),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.RichText(
                  text: pw.TextSpan(children: [
                pw.TextSpan(
                    text: 'Receipt No.: ',
                    style: pw.TextStyle(font: fontBold, fontSize: 10)),
                pw.TextSpan(
                    text: '${receipt.receiptId}',
                    style: pw.TextStyle(
                        font: fontRegular, fontSize: 10, color: lsRed)),
              ])),
              pw.RichText(
                  text: pw.TextSpan(children: [
                pw.TextSpan(
                    text: 'Date: ',
                    style: pw.TextStyle(font: fontBold, fontSize: 10)),
                pw.TextSpan(
                    text: receipt.receiptDate ?? '',
                    style: pw.TextStyle(font: fontRegular, fontSize: 10)),
              ])),
            ]));
  }

  static pw.Widget _buildSectionHeader(String title, pw.Font fontBold) {
    return pw.Container(
        width: double.infinity,
        color: lsRed,
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: pw.Text(title,
            style: pw.TextStyle(
                color: PdfColors.white, font: fontBold, fontSize: 10)));
  }

  static pw.Widget _buildCustomerDetails(ReceiptModel receipt,
      pw.Font fontRegular, pw.Font fontBold, pw.Font fontArabic) {
    return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 5),
        decoration: pw.BoxDecoration(
            color: PdfColors.grey50,
            border: pw.Border.all(color: PdfColors.grey200)),
        child: pw.Row(children: [
          pw.Expanded(
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                _buildField('NAME:', receipt.customerName, fontRegular,
                    fontBold, fontArabic),
                pw.SizedBox(height: 5),
                _buildField('CUST PHONE:', receipt.customerMobil ?? '-',
                    fontRegular, fontBold, fontArabic),
              ])),
          pw.SizedBox(width: 20),
          pw.Expanded(
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                _buildField('RECEIVED BY:', receipt.receivedByName, fontRegular,
                    fontBold, fontArabic),
                pw.SizedBox(height: 5),
                _buildField('RECV PHONE:', receipt.receivedByPhone ?? '-',
                    fontRegular, fontBold, fontArabic),
              ])),
        ]));
  }

  static pw.Widget _buildField(String label, String value, pw.Font regular,
      pw.Font bold, pw.Font arabic) {
    return pw.Row(children: [
      pw.SizedBox(
          width: 70,
          child: pw.Text(label,
              style: pw.TextStyle(
                  font: bold, fontSize: 8, color: PdfColors.grey700))),
      pw.Expanded(
          child: pw.Text(value,
              style: pw.TextStyle(
                  font: arabic,
                  fontFallback: [regular],
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black),
              textDirection: _getTextDirection(value)))
    ]);
  }

  static pw.Widget _buildItemsTable(
      List<dynamic> items, pw.Font regular, pw.Font bold, pw.Font arabic) {
    return pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        columnWidths: {
          0: const pw.FixedColumnWidth(30),
          1: const pw.FlexColumnWidth(2),
          2: const pw.FlexColumnWidth(1),
          3: const pw.FlexColumnWidth(1),
          4: const pw.FlexColumnWidth(1),
          5: const pw.FlexColumnWidth(2),
        },
        children: [
          // Header Row
          pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey100),
              children: [
                _tableCell('#', bold),
                _tableCell('TRACK NUMBER', bold),
                _tableCell('BOX', bold),
                _tableCell('KILO', bold),
                _tableCell('METER (CBM)', bold),
                _tableCell('COMMODITY TYPE', bold),
              ]),
          // Data Rows
          ...items.asMap().entries.map((entry) {
            final i = entry.key + 1;
            final item = entry.value;
            return pw.TableRow(children: [
              _tableCell('$i', regular, align: pw.TextAlign.center),
              _tableCell(item['Tracking_Number'] ?? '', regular),
              _tableCell('${item['Total_Boxes']}', regular,
                  align: pw.TextAlign.center),
              _tableCell('${item['Declared_Total_Weight_KG']}', regular,
                  align: pw.TextAlign.center),
              _tableCell('${item['Declared_Total_CBM']}', regular,
                  align: pw.TextAlign.center),
              _tableCell(
                  item['Commodity_Type_Name_KU'] ??
                      item['Commodity_Type_Name'] ??
                      '',
                  arabic,
                  fallback: regular,
                  align: pw.TextAlign.left),
            ]);
          })
        ]);
  }

  static pw.Widget _tableCell(String text, pw.Font font,
      {pw.TextAlign align = pw.TextAlign.left, pw.Font? fallback}) {
    return pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(text,
            textAlign: align,
            style: pw.TextStyle(
                font: font,
                fontFallback: fallback != null ? [fallback] : [],
                fontSize: 8),
            textDirection: _getTextDirection(text)));
  }

  static pw.Widget _buildFooter(pw.Font regular) {
    return pw
        .Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        pw.Container(width: 150, height: 1, color: PdfColors.grey400),
        pw.SizedBox(height: 5),
        pw.Text('Receiver Signature',
            style: pw.TextStyle(font: regular, fontSize: 9)),
      ]),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        pw.Container(width: 150, height: 1, color: PdfColors.grey400),
        pw.SizedBox(height: 5),
        pw.Text('Staff Signature',
            style: pw.TextStyle(font: regular, fontSize: 9)),
      ]),
    ]);
  }

  static pw.Widget _buildGeneratedFooter(
      ReceiptModel receipt, pw.Font regular) {
    return pw.Container(
        padding: const pw.EdgeInsets.only(top: 10),
        decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: PdfColors.grey200))),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Generated By:',
                        style: pw.TextStyle(
                            font: regular,
                            fontSize: 7,
                            color: PdfColors.grey600)),
                    pw.Text(receipt.generatedByName,
                        style: pw.TextStyle(font: regular, fontSize: 8)),
                  ]),
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Generated At:',
                        style: pw.TextStyle(
                            font: regular,
                            fontSize: 7,
                            color: PdfColors.grey600)),
                    pw.Text(DateTime.now().toString().split('.')[0],
                        style: pw.TextStyle(font: regular, fontSize: 8)),
                  ]),
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Total Shipments:',
                        style: pw.TextStyle(
                            font: regular,
                            fontSize: 7,
                            color: PdfColors.grey600)),
                    pw.Text('${receipt.itemsCount}',
                        style: pw.TextStyle(font: regular, fontSize: 8)),
                  ]),
            ]));
  }
}
