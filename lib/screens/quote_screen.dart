import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/quote_pdf_service.dart';
import '../state/workshop_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/job_picker_dialog.dart';
import '../widgets/product_picker_dialog.dart';

class QuoteScreen extends StatefulWidget {
  final WorkshopStore store;

  const QuoteScreen({super.key, required this.store});

  @override
  State<QuoteScreen> createState() => _QuoteScreenState();
}

class _QuoteScreenState extends State<QuoteScreen> {
  late final TextEditingController _clientNameCtrl;
  late final TextEditingController _clientPhoneCtrl;
  late final TextEditingController _vehicleCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _platesCtrl;
  late final TextEditingController _mileageCtrl;
  late final TextEditingController _notesCtrl;
  String _loadedQuoteId = '';
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _clientNameCtrl = TextEditingController();
    _clientPhoneCtrl = TextEditingController();
    _vehicleCtrl = TextEditingController();
    _yearCtrl = TextEditingController();
    _platesCtrl = TextEditingController();
    _mileageCtrl = TextEditingController();
    _notesCtrl = TextEditingController();
    _syncControllersFromStore();
  }

  void _syncControllersFromStore() {
    final q = widget.store.activeQuote;
    if (_loadedQuoteId == q.id) return;
    _loadedQuoteId = q.id;
    _clientNameCtrl.text = q.clientName;
    _clientPhoneCtrl.text = q.clientPhone;
    _vehicleCtrl.text = q.vehicleMakeModel;
    _yearCtrl.text = q.vehicleYear;
    _platesCtrl.text = q.vehiclePlates;
    _mileageCtrl.text = q.vehicleMileage;
    _notesCtrl.text = q.notes;
  }

  @override
  void dispose() {
    _clientNameCtrl.dispose();
    _clientPhoneCtrl.dispose();
    _vehicleCtrl.dispose();
    _yearCtrl.dispose();
    _platesCtrl.dispose();
    _mileageCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addJobs() async {
    await showDialog(
      context: context,
      builder: (_) => JobPickerDialog(store: widget.store),
    );
  }

  Future<void> _addProductsToJob(QuoteJobItem job) async {
    final picked = await showDialog<List<JobProductItem>>(
      context: context,
      builder: (_) => ProductPickerDialog(
        store: widget.store,
        title: 'Agregar productos a "${job.name}"',
      ),
    );
    if (picked == null || picked.isEmpty) return;
    for (final item in picked) {
      widget.store.addProductToQuoteJob(job.id, item);
    }
  }

  Future<void> _addStandaloneProducts() async {
    final picked = await showDialog<List<JobProductItem>>(
      context: context,
      builder: (_) => ProductPickerDialog(
        store: widget.store,
        title: 'Agregar productos adicionales',
      ),
    );
    if (picked == null || picked.isEmpty) return;
    for (final item in picked) {
      widget.store.addStandaloneProductToQuote(item);
    }
  }

  Future<void> _editPriceAndQuantity({
    required String title,
    required double unitPrice,
    required double quantity,
    required void Function(double newPrice, double newQty) onSave,
  }) async {
    final priceCtrl = TextEditingController(text: unitPrice.toStringAsFixed(2));
    final qtyCtrl = TextEditingController(text: AppFormatters.quantity(quantity));
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar: $title'),
        content: Form(
          key: formKey,
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: qtyCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*[.,]?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(labelText: 'Cantidad'),
                  validator: (v) {
                    final n = double.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'));
                    if (n == null || n <= 0) return 'Inválida';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: priceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*[.,]?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Precio unit.',
                    prefixText: r'$ ',
                  ),
                  validator: (v) {
                    final n = double.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'));
                    if (n == null || n < 0) return 'Inválido';
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final newQty =
                  double.parse(qtyCtrl.text.trim().replaceAll(',', '.'));
              final newPrice =
                  double.parse(priceCtrl.text.trim().replaceAll(',', '.'));
              onSave(newPrice, newQty);
              Navigator.of(ctx).pop();
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    priceCtrl.dispose();
    qtyCtrl.dispose();
  }

  Future<void> _showExportOptions() async {
    final quote = widget.store.activeQuote;
    if (quote.jobs.isEmpty && quote.standaloneProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Agrega al menos un trabajo o producto antes de exportar la cotización.',
          ),
        ),
      );
      return;
    }

    // Save automatically to history before exporting
    widget.store.saveActiveQuote();

    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exportar Cotización ${quote.folio}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primarySlate,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${AppFormatters.currency(quote.grandTotal)}',
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFF7ED),
                  child: Icon(Icons.picture_as_pdf, color: AppTheme.accentOrange),
                ),
                title: const Text(
                  'Vista previa / Guardar / Imprimir PDF',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Abre el formato de cotización listo para imprimir o guardar como PDF.',
                ),
                onTap: () => Navigator.of(ctx).pop('preview'),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEFF6FF),
                  child: Icon(Icons.share, color: AppTheme.primarySlate),
                ),
                title: const Text(
                  'Exportar / Compartir archivo PDF',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Genera el archivo Cotizacion_${quote.folio}.pdf para enviar al cliente.',
                ),
                onTap: () => Navigator.of(ctx).pop('share'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !mounted) return;
    setState(() => _exporting = true);
    try {
      if (choice == 'preview') {
        await QuotePdfService.previewAndPrint(
          quote: quote,
          settings: widget.store.settings,
        );
      } else {
        await QuotePdfService.sharePdf(
          quote: quote,
          settings: widget.store.settings,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo exportar el PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncControllersFromStore();
    final quote = widget.store.activeQuote;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cotización ${quote.folio}'),
            Text(
              widget.store.settings.workshopName,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Guardar cotización en historial',
            icon: const Icon(Icons.save_outlined),
            onPressed: () {
              widget.store.saveActiveQuote();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Cotización ${quote.folio} guardada en historial.'),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Nueva cotización en blanco',
            icon: const Icon(Icons.note_add_outlined),
            onPressed: () {
              widget.store.startNewQuote();
              _syncControllersFromStore();
              setState(() {});
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildClientVehicleCard(),
                      const SizedBox(height: 16),
                      _buildJobsSection(quote),
                      const SizedBox(height: 16),
                      _buildStandaloneProductsSection(quote),
                      const SizedBox(height: 16),
                      _buildNotesAndTaxCard(quote),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _buildBottomSummaryBar(quote),
        ],
      ),
    );
  }

  Widget _buildClientVehicleCard() {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        leading: const Icon(Icons.directions_car_outlined,
            color: AppTheme.primarySlate),
        title: const Text(
          'Datos del Cliente y Vehículo',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _clientNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del cliente',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(clientName: v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _clientPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(clientPhone: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _vehicleCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Marca y Modelo',
                    hintText: 'Ej. Nissan Versa, VW Jetta',
                  ),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(vehicleMakeModel: v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _yearCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Año'),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(vehicleYear: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _platesCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Placas',
                    hintText: 'ABC-123-D',
                  ),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(vehiclePlates: v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _mileageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kilometraje',
                    suffixText: 'km',
                  ),
                  onChanged: (v) =>
                      widget.store.updateQuoteMetadata(vehicleMileage: v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJobsSection(Quote quote) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.build_outlined,
                    color: AppTheme.primarySlate),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Trabajos (${quote.jobs.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  onPressed: _addJobs,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (quote.jobs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: const Text(
                  'No has agregado trabajos a esta cotización. Presiona "Agregar trabajo" para elegir del catálogo o capturar uno nuevo, y podrás asignarle sus productos/refacciones.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              )
            else
              Column(
                children: quote.jobs
                    .map((job) => _buildQuoteJobCard(job))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteJobCard(QuoteJobItem job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Job header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppTheme.primarySlate,
                        ),
                      ),
                      if (job.description.isNotEmpty)
                        Text(
                          job.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () => _editPriceAndQuantity(
                          title: job.name,
                          unitPrice: job.unitPrice,
                          quantity: job.quantity,
                          onSave: (newPrice, newQty) {
                            widget.store.updateQuoteJob(
                              job.copyWith(
                                unitPrice: newPrice,
                                quantity: newQty,
                              ),
                            );
                          },
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Mano de obra: ${AppFormatters.quantity(job.quantity)} ${job.unit} × ${AppFormatters.currency(job.unitPrice)} = ${AppFormatters.currency(job.laborSubtotal)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primarySlate,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.edit,
                                size: 14, color: AppTheme.accentOrange),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar trabajo',
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.redAccent),
                  onPressed: () => widget.store.removeQuoteJob(job.id),
                ),
              ],
            ),
          ),
          // Nested products list
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.cardBorder)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Refacciones (${job.products.length})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.accentOrange,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => _addProductsToJob(job),
                      icon: const Icon(Icons.add_circle_outline, size: 16),
                      label: const Text('Agregar producto'),
                    ),
                  ],
                ),
                if (job.products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Sin refacciones asignadas a este trabajo.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  )
                else
                  ...job.products.map(
                    (prod) => Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.subdirectory_arrow_right,
                                  size: 16, color: Color(0xFF94A3B8)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _editPriceAndQuantity(
                                    title: prod.name,
                                    unitPrice: prod.unitPrice,
                                    quantity: prod.quantity,
                                    onSave: (newPrice, newQty) {
                                      widget.store.updateProductInQuoteJob(
                                        job.id,
                                        prod.copyWith(
                                          unitPrice: newPrice,
                                          quantity: newQty,
                                        ),
                                      );
                                    },
                                  ),
                                  child: Text(
                                    prod.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 28, minHeight: 28),
                                icon: const Icon(Icons.close,
                                    size: 16, color: Colors.redAccent),
                                onPressed: () => widget.store
                                    .removeProductFromQuoteJob(job.id, prod.id),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const SizedBox(width: 20),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _editPriceAndQuantity(
                                    title: prod.name,
                                    unitPrice: prod.unitPrice,
                                    quantity: prod.quantity,
                                    onSave: (newPrice, newQty) {
                                      widget.store.updateProductInQuoteJob(
                                        job.id,
                                        prod.copyWith(
                                          unitPrice: newPrice,
                                          quantity: newQty,
                                        ),
                                      );
                                    },
                                  ),
                                  child: Text(
                                    '${AppFormatters.currency(prod.unitPrice)} / ${prod.unit}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 30, minHeight: 30),
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 18),
                                onPressed: () {
                                  if (prod.quantity <= 1) {
                                    widget.store.removeProductFromQuoteJob(
                                        job.id, prod.id);
                                  } else {
                                    widget.store.updateProductInQuoteJob(
                                      job.id,
                                      prod.copyWith(
                                          quantity: prod.quantity - 1),
                                    );
                                  }
                                },
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  AppFormatters.quantity(prod.quantity),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 30, minHeight: 30),
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 18),
                                onPressed: () {
                                  widget.store.updateProductInQuoteJob(
                                    job.id,
                                    prod.copyWith(quantity: prod.quantity + 1),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppFormatters.currency(prod.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Job total footer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total del trabajo:',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  AppFormatters.currency(job.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppTheme.primarySlate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandaloneProductsSection(Quote quote) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    color: AppTheme.primarySlate),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Productos Extra (${quote.standaloneProducts.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  onPressed: _addStandaloneProducts,
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: const Text('Agregar'),
                ),
              ],
            ),
            if (quote.standaloneProducts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Opcional: agrega refacciones o insumos que se vendan por separado sin estar ligados a un trabajo.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
              )
            else ...[
              const SizedBox(height: 10),
              ...quote.standaloneProducts.map(
                (prod) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _editPriceAndQuantity(
                                title: prod.name,
                                unitPrice: prod.unitPrice,
                                quantity: prod.quantity,
                                onSave: (newPrice, newQty) {
                                  widget.store.updateStandaloneProduct(
                                    prod.copyWith(
                                      unitPrice: newPrice,
                                      quantity: newQty,
                                    ),
                                  );
                                },
                              ),
                              child: Text(
                                prod.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 28, minHeight: 28),
                            icon: const Icon(Icons.delete_outline,
                                size: 18, color: Colors.redAccent),
                            onPressed: () =>
                                widget.store.removeStandaloneProduct(prod.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${AppFormatters.currency(prod.unitPrice)} / ${prod.unit}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 30, minHeight: 30),
                            icon: const Icon(Icons.remove_circle_outline,
                                size: 18),
                            onPressed: () {
                              if (prod.quantity <= 1) {
                                widget.store.removeStandaloneProduct(prod.id);
                              } else {
                                widget.store.updateStandaloneProduct(
                                  prod.copyWith(quantity: prod.quantity - 1),
                                );
                              }
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              AppFormatters.quantity(prod.quantity),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 30, minHeight: 30),
                            icon:
                                const Icon(Icons.add_circle_outline, size: 18),
                            onPressed: () {
                              widget.store.updateStandaloneProduct(
                                prod.copyWith(quantity: prod.quantity + 1),
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppFormatters.currency(prod.total),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotesAndTaxCard(Quote quote) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Incluir IVA (${quote.taxRate.toStringAsFixed(0)}%)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Activa o desactiva el impuesto en el total'),
              value: quote.includeTax,
              onChanged: (v) =>
                  widget.store.updateQuoteMetadata(includeTax: v),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observaciones / Diagnóstico (opcional)',
                hintText:
                    'Ej. Se recomienda revisar suspensión trasera en el próximo servicio.',
              ),
              onChanged: (v) => widget.store.updateQuoteMetadata(notes: v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSummaryBar(Quote quote) {
    final summaryInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 2,
          children: [
            Text(
              'Mano de obra: ${AppFormatters.currency(quote.laborSubtotal)}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
            Text(
              'Productos: ${AppFormatters.currency(quote.productsSubtotal)}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
            if (quote.includeTax)
              Text(
                'IVA: ${AppFormatters.currency(quote.taxAmount)}',
                style:
                    const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'TOTAL: ${AppFormatters.currency(quote.grandTotal)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppTheme.primarySlate,
          ),
        ),
      ],
    );

    final exportBtn = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.accentOrange,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      onPressed: _exporting ? null : _showExportOptions,
      icon: _exporting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.picture_as_pdf_outlined, size: 20),
      label: const Text(
        'Exportar Cotización',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 480) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      summaryInfo,
                      const SizedBox(height: 8),
                      exportBtn,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: summaryInfo),
                    const SizedBox(width: 12),
                    exportBtn,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
