import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/quote_pdf_service.dart';
import '../state/workshop_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class HistorySettingsScreen extends StatefulWidget {
  final WorkshopStore store;
  final VoidCallback onQuoteLoaded;

  const HistorySettingsScreen({
    super.key,
    required this.store,
    required this.onQuoteLoaded,
  });

  @override
  State<HistorySettingsScreen> createState() => _HistorySettingsScreenState();
}

class _HistorySettingsScreenState extends State<HistorySettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _rfcCtrl;
  late final TextEditingController _taxCtrl;
  late final TextEditingController _validityCtrl;
  late final TextEditingController _termsCtrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final s = widget.store.settings;
    _nameCtrl = TextEditingController(text: s.workshopName);
    _phoneCtrl = TextEditingController(text: s.phone);
    _addressCtrl = TextEditingController(text: s.address);
    _emailCtrl = TextEditingController(text: s.email);
    _rfcCtrl = TextEditingController(text: s.rfc);
    _taxCtrl = TextEditingController(text: s.defaultTaxRate.toStringAsFixed(0));
    _validityCtrl = TextEditingController(text: s.validityDays.toString());
    _termsCtrl = TextEditingController(text: s.terms);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _rfcCtrl.dispose();
    _taxCtrl.dispose();
    _validityCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    final tax = double.tryParse(_taxCtrl.text.trim()) ?? 16.0;
    final validity = int.tryParse(_validityCtrl.text.trim()) ?? 15;
    widget.store.updateSettings(
      WorkshopSettings(
        workshopName: _nameCtrl.text.trim().isEmpty
            ? 'Taller Mecánico Automotriz'
            : _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        rfc: _rfcCtrl.text.trim(),
        defaultTaxRate: tax.clamp(0, 100),
        validityDays: validity.clamp(1, 365),
        terms: _termsCtrl.text.trim(),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Datos del taller guardados.')),
    );
  }

  Future<void> _exportQuote(Quote quote) async {
    try {
      await QuotePdfService.previewAndPrint(
        quote: quote,
        settings: widget.store.settings,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al exportar PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.store.savedQuotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial y Datos del Taller'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentOrange,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Cotizaciones (${saved.length})'),
            const Tab(text: 'Datos del Taller'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Saved quotes
          saved.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 56, color: Colors.grey),
                      SizedBox(height: 8),
                      Text(
                        'Aún no hay cotizaciones guardadas.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: saved.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final q = saved[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primarySlate,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          q.folio,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        AppFormatters.dateTime(q.createdAt),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  AppFormatters.currency(q.grandTotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: AppTheme.primarySlate,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Cliente: ${q.clientName.isEmpty ? "Público General" : q.clientName}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            if (q.vehicleMakeModel.isNotEmpty ||
                                q.vehiclePlates.isNotEmpty)
                              Text(
                                'Vehículo: ${[
                                  q.vehicleMakeModel,
                                  q.vehicleYear,
                                  q.vehiclePlates
                                ].where((s) => s.isNotEmpty).join(" • ")}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            Text(
                              '${q.jobs.length} trabajo(s) • ${q.standaloneProducts.length} producto(s) extra',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              alignment: WrapAlignment.end,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                IconButton(
                                  tooltip: 'Eliminar',
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent),
                                  onPressed: () =>
                                      widget.store.deleteSavedQuote(q.id),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed: () {
                                    widget.store.loadQuoteIntoEditor(q);
                                    widget.onQuoteLoaded();
                                  },
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text('Abrir'),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.accentOrange,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed: () => _exportQuote(q),
                                  icon: const Icon(Icons.picture_as_pdf,
                                      size: 16),
                                  label: const Text('PDF'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          // TAB 2: Workshop settings
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Información que aparecerá en el encabezado de tus cotizaciones',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del taller',
                            prefixIcon: Icon(Icons.garage_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _phoneCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Teléfono',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _rfcCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'RFC (opcional)',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _addressCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Dirección',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _taxCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'IVA por defecto (%)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _validityCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Vigencia (días)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _termsCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Términos y garantía',
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _saveSettings,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Guardar datos del taller'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
