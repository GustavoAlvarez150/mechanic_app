import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/workshop_store.dart';
import '../utils/formatters.dart';

/// Allows picking one or more jobs from the catalog (with quantities)
/// OR capturing a custom job directly into the quote.
class JobPickerDialog extends StatefulWidget {
  final WorkshopStore store;

  const JobPickerDialog({super.key, required this.store});

  @override
  State<JobPickerDialog> createState() => _JobPickerDialogState();
}

class _JobPickerDialogState extends State<JobPickerDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _search = '';
  final Map<String, double> _selectedQuantities = {};

  final _customFormKey = GlobalKey<FormState>();
  final _customNameCtrl = TextEditingController();
  final _customDescCtrl = TextEditingController();
  final _customPriceCtrl = TextEditingController();
  final _customQtyCtrl = TextEditingController(text: '1');
  String _customUnit = 'Servicio';
  bool _saveToCatalog = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _customNameCtrl.dispose();
    _customDescCtrl.dispose();
    _customPriceCtrl.dispose();
    _customQtyCtrl.dispose();
    super.dispose();
  }

  void _confirmCatalogSelection() {
    for (final entry in _selectedQuantities.entries) {
      if (entry.value <= 0) continue;
      final job = widget.store.jobs.firstWhere((j) => j.id == entry.key);
      widget.store.addCatalogJobToQuote(job, quantity: entry.value);
    }
    Navigator.of(context).pop(true);
  }

  void _confirmCustomJob() {
    if (!(_customFormKey.currentState?.validate() ?? false)) return;
    final name = _customNameCtrl.text.trim();
    final desc = _customDescCtrl.text.trim();
    final price = double.parse(_customPriceCtrl.text.trim().replaceAll(',', '.'));
    final qty = double.parse(_customQtyCtrl.text.trim().replaceAll(',', '.'));

    String? catalogId;
    if (_saveToCatalog) {
      catalogId = widget.store.nextId('job');
      widget.store.addJob(
        Job(
          id: catalogId,
          name: name,
          description: desc,
          unit: _customUnit,
          unitPrice: price,
        ),
      );
    }

    widget.store.addJobItemToQuote(
      QuoteJobItem(
        id: widget.store.nextId('qj'),
        jobId: catalogId,
        name: name,
        description: desc,
        unit: _customUnit,
        unitPrice: price,
        quantity: qty,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.store.jobs.where((j) {
      if (_search.trim().isEmpty) return true;
      final q = _search.toLowerCase();
      return j.name.toLowerCase().contains(q) ||
          j.category.toLowerCase().contains(q) ||
          j.description.toLowerCase().contains(q);
    }).toList();

    final selectedCount =
        _selectedQuantities.values.where((qty) => qty > 0).length;

    return AlertDialog(
      title: const Text('Agregar Trabajos a la Cotización'),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: 540,
        height: 450,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Del catálogo'),
                Tab(text: 'Captura rápida'),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // TAB 1: Catalog multi-select
                  Column(
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Buscar trabajo o servicio...',
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'No se encontraron trabajos.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final job = filtered[index];
                                  final qty = _selectedQuantities[job.id] ?? 0;
                                  final isSelected = qty > 0;
                                  return ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 2),
                                    leading: Checkbox(
                                      value: isSelected,
                                      onChanged: (checked) {
                                        setState(() {
                                          if (checked == true) {
                                            _selectedQuantities[job.id] = 1;
                                          } else {
                                            _selectedQuantities.remove(job.id);
                                          }
                                        });
                                      },
                                    ),
                                    title: Text(
                                      job.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      'Mano de obra: ${AppFormatters.currency(job.unitPrice)} / ${job.unit}'
                                      '${job.defaultProducts.isNotEmpty ? " • +${job.defaultProducts.length} refacción(es)" : ""}',
                                    ),
                                    trailing: isSelected
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                        minWidth: 28,
                                                        minHeight: 28),
                                                icon: const Icon(
                                                    Icons.remove_circle_outline,
                                                    size: 20),
                                                onPressed: () {
                                                  setState(() {
                                                    if (qty <= 1) {
                                                      _selectedQuantities
                                                          .remove(job.id);
                                                    } else {
                                                      _selectedQuantities[
                                                          job.id] = qty - 1;
                                                    }
                                                  });
                                                },
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 2),
                                                child: Text(
                                                  AppFormatters.quantity(qty),
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold),
                                                ),
                                              ),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                        minWidth: 28,
                                                        minHeight: 28),
                                                icon: const Icon(
                                                    Icons.add_circle_outline,
                                                    size: 20),
                                                onPressed: () {
                                                  setState(() {
                                                    _selectedQuantities[job.id] =
                                                        qty + 1;
                                                  });
                                                },
                                              ),
                                            ],
                                          )
                                        : null,
                                    onTap: () {
                                      setState(() {
                                        if (isSelected) {
                                          _selectedQuantities.remove(job.id);
                                        } else {
                                          _selectedQuantities[job.id] = 1;
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  // TAB 2: Quick custom job
                  SingleChildScrollView(
                    child: Form(
                      key: _customFormKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _customNameCtrl,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Nombre del trabajo *',
                              hintText: 'Ej. Cambio de amortiguadores',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Requerido'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _customPriceCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*[.,]?\d{0,2}')),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Precio unitario *',
                                    prefixText: r'$ ',
                                  ),
                                  validator: (v) {
                                    final parsed = double.tryParse(
                                      (v ?? '').trim().replaceAll(',', '.'),
                                    );
                                    if (parsed == null || parsed < 0) {
                                      return 'Inválido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _customQtyCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*[.,]?\d{0,2}')),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Cantidad *',
                                  ),
                                  validator: (v) {
                                    final parsed = double.tryParse(
                                      (v ?? '').trim().replaceAll(',', '.'),
                                    );
                                    if (parsed == null || parsed <= 0) {
                                      return 'Inválido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _customUnit,
                            decoration:
                                const InputDecoration(labelText: 'Unidad'),
                            items: const [
                              'Servicio',
                              'Hora',
                              'Trabajo',
                              'Eje',
                              'Rueda',
                            ]
                                .map((u) => DropdownMenuItem(
                                    value: u, child: Text(u)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _customUnit = v);
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _customDescCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Descripción (opcional)',
                            ),
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _saveToCatalog,
                            title: const Text(
                              'Guardar también en el catálogo de trabajos',
                              style: TextStyle(fontSize: 13),
                            ),
                            onChanged: (v) =>
                                setState(() => _saveToCatalog = v ?? true),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) {
            if (_tabController.index == 0) {
              return FilledButton.icon(
                onPressed: selectedCount > 0 ? _confirmCatalogSelection : null,
                icon: const Icon(Icons.check, size: 18),
                label: Text(
                  selectedCount > 0
                      ? 'Agregar ($selectedCount)'
                      : 'Agregar seleccionados',
                ),
              );
            }
            return FilledButton.icon(
              onPressed: _confirmCustomJob,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Agregar trabajo'),
            );
          },
        ),
      ],
    );
  }
}
