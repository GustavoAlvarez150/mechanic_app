import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mechanic_app/main.dart';
import 'package:mechanic_app/models/models.dart';
import 'package:mechanic_app/services/quote_pdf_service.dart';
import 'package:mechanic_app/state/workshop_store.dart';

void main() {
  test('Quote calculations with jobs, attached products, and IVA', () {
    final store = WorkshopStore();
    store.addJobItemToQuote(
      const QuoteJobItem(
        id: 'qj1',
        name: 'Cambio de Aceite',
        unit: 'Servicio',
        unitPrice: 350.0,
        quantity: 1,
        products: [
          JobProductItem(
            id: 'jp1',
            name: 'Aceite 5W-30',
            unit: 'Litro',
            unitPrice: 200.0,
            quantity: 4,
          ),
        ],
      ),
    );

    store.addProductToQuoteJob(
      'qj1',
      const JobProductItem(
        id: 'jp2',
        name: 'Filtro de Aceite',
        unit: 'Pza',
        unitPrice: 150.0,
        quantity: 1,
      ),
    );

    store.addStandaloneProductToQuote(
      const JobProductItem(
        id: 'sp1',
        name: 'Anticongelante',
        unit: 'Litro',
        unitPrice: 100.0,
        quantity: 2,
      ),
    );

    final quote = store.activeQuote;
    expect(quote.laborSubtotal, 350.0);
    expect(quote.jobProductsSubtotal, 950.0);
    expect(quote.standaloneProductsSubtotal, 200.0);
    expect(quote.subtotal, 1500.0);
    expect(quote.taxAmount, closeTo(240.0, 0.01));
    expect(quote.grandTotal, closeTo(1740.0, 0.01));
  });

  test('PDF export generates valid PDF bytes', () async {
    final quote = Quote(
      id: 'q1',
      folio: 'COT-0001',
      createdAt: DateTime(2026, 12, 18),
      clientName: 'Juan Pérez',
      vehicleMakeModel: 'Nissan Versa',
      vehicleYear: '2021',
      vehiclePlates: 'ABC-123',
      jobs: const [
        QuoteJobItem(
          id: 'qj1',
          name: 'Afinación Mayor',
          unitPrice: 1200,
          quantity: 1,
          products: [
            JobProductItem(
              id: 'jp1',
              name: 'Bujía de Iridio',
              unit: 'Pza',
              unitPrice: 195,
              quantity: 4,
            ),
          ],
        ),
      ],
    );

    final bytes = await QuotePdfService.buildPdfBytes(
      quote: quote,
      settings: const WorkshopSettings(),
    );

    expect(bytes.length, greaterThan(500));
    // PDF files start with %PDF
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  testWidgets('App renders Quote screen and Export button without overflow on mobile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = WorkshopStore();
    store.addProduct(
      const Product(
        id: 'p1',
        name: 'Juego de Balatas Delanteras Cerámicas Premium',
        sku: 'FRE-BAL-01',
        category: 'Frenos',
        unit: 'Juego',
        unitPrice: 850.0,
      ),
    );
    store.addJob(
      const Job(
        id: 'j1',
        name: 'Afinación Mayor Completa de Motor',
        category: 'Motor',
        unit: 'Servicio',
        unitPrice: 1200.0,
        defaultProducts: [
          JobProductItem(
            id: 'dp1',
            productId: 'p1',
            name: 'Juego de Balatas Delanteras Cerámicas Premium',
            unit: 'Juego',
            unitPrice: 850.0,
            quantity: 2,
          ),
        ],
      ),
    );
    store.addCatalogJobToQuote(store.jobs.first);
    store.addStandaloneProductToQuote(
      const JobProductItem(
        id: 'sp1',
        name: 'Anticongelante Concentrado Largo Alcance',
        unit: 'Litro',
        unitPrice: 145.0,
        quantity: 3,
      ),
    );
    store.saveActiveQuote();

    await tester.pumpWidget(MechanicQuoteApp(store: store));
    await tester.pump();

    expect(find.text('Exportar Cotización'), findsOneWidget);

    // Switch through all tabs on 360px phone screen to verify zero RenderFlex overflow
    await tester.tap(find.text('Trabajos'));
    await tester.pump();
    expect(find.text('Nuevo trabajo'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pump();
    expect(find.text('Nuevo producto'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pump();
    expect(find.text('Datos del Taller'), findsOneWidget);
  });
}
