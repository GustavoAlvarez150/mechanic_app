import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../utils/formatters.dart';

class QuotePdfService {
  static Future<Uint8List> buildPdfBytes({
    required Quote quote,
    required WorkshopSettings settings,
  }) async {
    final pdf = pw.Document(
      title: 'Cotización ${quote.folio}',
      author: settings.workshopName,
    );

    final primaryColor = PdfColor.fromHex('#1B263B');
    final accentColor = PdfColor.fromHex('#F97316');
    final lightBg = PdfColor.fromHex('#F4F6F9');
    final borderColor = PdfColor.fromHex('#CBD5E1');
    final mutedText = PdfColor.fromHex('#475569');

    final validUntil =
        quote.createdAt.add(Duration(days: settings.validityDays));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderColor, width: 0.6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${settings.workshopName}  |  Cotización ${quote.folio}',
                style: pw.TextStyle(fontSize: 8, color: mutedText),
              ),
              pw.Text(
                'Página ${context.pageNumber} de ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: mutedText),
              ),
            ],
          ),
        ),
        build: (context) {
          final widgets = <pw.Widget>[];

          // HEADER
          widgets.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: primaryColor,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          settings.workshopName.toUpperCase(),
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        if (settings.address.isNotEmpty)
                          pw.Text(
                            settings.address,
                            style: const pw.TextStyle(
                              color: PdfColors.grey200,
                              fontSize: 9,
                            ),
                          ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          [
                            if (settings.phone.isNotEmpty)
                              'Tel: ${settings.phone}',
                            if (settings.email.isNotEmpty) settings.email,
                            if (settings.rfc.isNotEmpty) 'RFC: ${settings.rfc}',
                          ].join('  |  '),
                          style: const pw.TextStyle(
                            color: PdfColors.grey200,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'COTIZACIÓN',
                          style: pw.TextStyle(
                            color: accentColor,
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          quote.folio,
                          style: pw.TextStyle(
                            color: primaryColor,
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Fecha: ${AppFormatters.date(quote.createdAt)}',
                          style: pw.TextStyle(fontSize: 8, color: mutedText),
                        ),
                        pw.Text(
                          'Vigencia: ${AppFormatters.date(validUntil)}',
                          style: pw.TextStyle(fontSize: 8, color: mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

          widgets.add(pw.SizedBox(height: 14));

          // CLIENT & VEHICLE INFO
          widgets.add(
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: lightBg,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: borderColor, width: 0.7),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DATOS DEL CLIENTE',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        _infoRow(
                          'Cliente:',
                          quote.clientName.isEmpty
                              ? 'Público General'
                              : quote.clientName,
                        ),
                        _infoRow(
                          'Teléfono:',
                          quote.clientPhone.isEmpty ? '-' : quote.clientPhone,
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: lightBg,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: borderColor, width: 0.7),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DATOS DEL VEHÍCULO',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        _infoRow(
                          'Vehículo:',
                          [
                            if (quote.vehicleMakeModel.isNotEmpty)
                              quote.vehicleMakeModel,
                            if (quote.vehicleYear.isNotEmpty)
                              quote.vehicleYear,
                          ].join(' ').trim().isEmpty
                              ? '-'
                              : [
                                  if (quote.vehicleMakeModel.isNotEmpty)
                                    quote.vehicleMakeModel,
                                  if (quote.vehicleYear.isNotEmpty)
                                    quote.vehicleYear,
                                ].join(' '),
                        ),
                        _infoRow(
                          'Placas / Km:',
                          '${quote.vehiclePlates.isEmpty ? "-" : quote.vehiclePlates}  |  ${quote.vehicleMileage.isEmpty ? "-" : "${quote.vehicleMileage} km"}',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );

          widgets.add(pw.SizedBox(height: 16));

          // ITEMS TABLE
          final tableRows = <pw.TableRow>[
            pw.TableRow(
              decoration: pw.BoxDecoration(color: primaryColor),
              children: [
                _tableHeaderCell('TIPO'),
                _tableHeaderCell('CONCEPTO / DESCRIPCIÓN'),
                _tableHeaderCell('CANT.', align: pw.TextAlign.center),
                _tableHeaderCell('UNIDAD', align: pw.TextAlign.center),
                _tableHeaderCell('P. UNIT.', align: pw.TextAlign.right),
                _tableHeaderCell('IMPORTE', align: pw.TextAlign.right),
              ],
            ),
          ];

          for (final job in quote.jobs) {
            // Job row (Labor)
            tableRows.add(
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  border: pw.Border(
                    top: pw.BorderSide(color: borderColor, width: 0.6),
                  ),
                ),
                children: [
                  _cell(
                    'TRABAJO',
                    bold: true,
                    color: primaryColor,
                    fontSize: 8,
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 6),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          job.name,
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        if (job.description.isNotEmpty)
                          pw.Text(
                            job.description,
                            style: pw.TextStyle(
                              fontSize: 8,
                              color: mutedText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _cell(AppFormatters.quantity(job.quantity),
                      align: pw.TextAlign.center, bold: true),
                  _cell(job.unit, align: pw.TextAlign.center),
                  _cell(AppFormatters.currency(job.unitPrice),
                      align: pw.TextAlign.right),
                  _cell(AppFormatters.currency(job.laborSubtotal),
                      align: pw.TextAlign.right, bold: true),
                ],
              ),
            );

            // Attached products for this job
            for (final prod in job.products) {
              tableRows.add(
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(
                          color: PdfColor.fromHex('#E2E8F0'), width: 0.4),
                    ),
                  ),
                  children: [
                    _cell('  Refacción', color: mutedText, fontSize: 8),
                    _cell('  - ${prod.name}', fontSize: 8.8),
                    _cell(AppFormatters.quantity(prod.quantity),
                        align: pw.TextAlign.center, fontSize: 8.8),
                    _cell(prod.unit, align: pw.TextAlign.center, fontSize: 8.8),
                    _cell(AppFormatters.currency(prod.unitPrice),
                        align: pw.TextAlign.right, fontSize: 8.8),
                    _cell(AppFormatters.currency(prod.total),
                        align: pw.TextAlign.right, fontSize: 8.8),
                  ],
                ),
              );
            }
          }

          // Standalone products
          if (quote.standaloneProducts.isNotEmpty) {
            tableRows.add(
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FFF7ED'),
                  border: pw.Border(
                    top: pw.BorderSide(color: borderColor, width: 0.8),
                  ),
                ),
                children: [
                  _cell('EXTRAS',
                      bold: true, color: accentColor, fontSize: 8),
                  _cell('PRODUCTOS / REFACCIONES ADICIONALES',
                      bold: true, color: primaryColor, fontSize: 8.5),
                  _cell(''),
                  _cell(''),
                  _cell(''),
                  _cell(''),
                ],
              ),
            );

            for (final prod in quote.standaloneProducts) {
              tableRows.add(
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(
                          color: PdfColor.fromHex('#E2E8F0'), width: 0.4),
                    ),
                  ),
                  children: [
                    _cell('Producto', color: mutedText, fontSize: 8),
                    _cell(prod.name, fontSize: 9),
                    _cell(AppFormatters.quantity(prod.quantity),
                        align: pw.TextAlign.center, fontSize: 9),
                    _cell(prod.unit, align: pw.TextAlign.center, fontSize: 9),
                    _cell(AppFormatters.currency(prod.unitPrice),
                        align: pw.TextAlign.right, fontSize: 9),
                    _cell(AppFormatters.currency(prod.total),
                        align: pw.TextAlign.right, bold: true, fontSize: 9),
                  ],
                ),
              );
            }
          }

          widgets.add(
            pw.Table(
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              columnWidths: const {
                0: pw.FixedColumnWidth(62),
                1: pw.FlexColumnWidth(3.4),
                2: pw.FixedColumnWidth(44),
                3: pw.FixedColumnWidth(54),
                4: pw.FixedColumnWidth(72),
                5: pw.FixedColumnWidth(76),
              },
              children: tableRows,
            ),
          );

          widgets.add(pw.SizedBox(height: 16));

          // NOTES + TOTALS
          widgets.add(
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (quote.notes.trim().isNotEmpty) ...[
                        pw.Text(
                          'OBSERVACIONES:',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          quote.notes.trim(),
                          style: pw.TextStyle(fontSize: 8.5, color: mutedText),
                        ),
                        pw.SizedBox(height: 10),
                      ],
                      if (settings.terms.trim().isNotEmpty) ...[
                        pw.Text(
                          'TÉRMINOS Y CONDICIONES:',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          settings.terms.trim(),
                          style: pw.TextStyle(fontSize: 8, color: mutedText),
                        ),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(width: 18),
                pw.Expanded(
                  flex: 2,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: lightBg,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: borderColor, width: 0.8),
                    ),
                    child: pw.Column(
                      children: [
                        _totalRow(
                          'Mano de obra:',
                          AppFormatters.currency(quote.laborSubtotal),
                        ),
                        _totalRow(
                          'Refacciones / Productos:',
                          AppFormatters.currency(quote.productsSubtotal),
                        ),
                        pw.Divider(color: borderColor, height: 10),
                        _totalRow(
                          'Subtotal:',
                          AppFormatters.currency(quote.subtotal),
                          bold: true,
                        ),
                        if (quote.includeTax)
                          _totalRow(
                            'IVA (${quote.taxRate.toStringAsFixed(0)}%):',
                            AppFormatters.currency(quote.taxAmount),
                          ),
                        pw.SizedBox(height: 6),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          decoration: pw.BoxDecoration(
                            color: primaryColor,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                'TOTAL:',
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              pw.Text(
                                AppFormatters.currency(quote.grandTotal),
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );

          widgets.add(pw.SizedBox(height: 36));

          // SIGNATURES
          widgets.add(
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _signatureBox('Autorización del Cliente'),
                _signatureBox('Responsable del Taller'),
              ],
            ),
          );

          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> previewAndPrint({
    required Quote quote,
    required WorkshopSettings settings,
  }) async {
    await Printing.layoutPdf(
      name: 'Cotizacion_${quote.folio}.pdf',
      onLayout: (_) => buildPdfBytes(quote: quote, settings: settings),
    );
  }

  static Future<void> sharePdf({
    required Quote quote,
    required WorkshopSettings settings,
  }) async {
    final bytes = await buildPdfBytes(quote: quote, settings: settings);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Cotizacion_${quote.folio}.pdf',
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 62,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 8.5)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _tableHeaderCell(String text,
      {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _cell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
    PdfColor? color,
    double fontSize = 9,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? PdfColors.black,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _signatureBox(String label) {
    return pw.Column(
      children: [
        pw.Container(
          width: 170,
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.8),
            ),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
      ],
    );
  }
}
