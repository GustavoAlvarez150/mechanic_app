import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/workshop_store.dart';
import '../utils/formatters.dart';

/// Allows picking one or more products from the catalog (with quantities)
/// OR capturing a custom product directly on the spot.
class ProductPickerDialog extends StatefulWidget {
  final WorkshopStore store;
  final String title;

  const ProductPickerDialog({
    super.key,
    required this.store,
    this.title = 'Agregar Productos / Refacciones',
  });

  @override
  State<ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<ProductPickerDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _search = '';

  // Map of productId -> selected quantity (>0 means selected)
  final Map<String, double> _selectedQuantities = {};

  // Custom product form
  final _customFormKey = GlobalKey<FormState>();
  final _customNameCtrl = TextEditingController();
  final _customPriceCtrl = TextEditingController();
  final _customQtyCtrl = TextEditingController(text: '1');
  String _customUnit = 'Pza';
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
    _customPriceCtrl.dispose();
    _customQtyCtrl.dispose();
    super.dispose();
  }

  void _confirmCatalogSelection() {
    final result = <JobProductItem>[];
    for (final entry in _selectedQuantities.entries) {
      if (entry.value <= 0) continue;
      final prod = widget.store.products.firstWhere((p) => p.id == entry.key);
      result.add(
        JobProductItem(
          id: widget.store.nextId('jp'),
          productId: prod.id,
          name: prod.name,
          unit: prod.unit,
          unitPrice: prod.unitPrice,
          quantity: entry.value,
        ),
      );
    }
    Navigator.of(context).pop(result);
  }

  void _confirmCustomProduct() {
    if (!(_customFormKey.currentState?.validate() ?? false)) return;
    final name = _customNameCtrl.text.trim();
    final price = double.parse(_customPriceCtrl.text.trim().replaceAll(',', '.'));
    final qty = double.parse(_customQtyCtrl.text.trim().replaceAll(',', '.'));

    String? catalogId;
    if (_saveToCatalog) {
      catalogId = widget.store.nextId('prod');
      widget.store.addProduct(
        Product(
          id: catalogId,
          name: name,
          unit: _customUnit,
          unitPrice: price,
        ),
      );
    }

    Navigator.of(context).pop([
      JobProductItem(
        id: widget.store.nextId('jp'),
        productId: catalogId,
        name: name,
        unit: _customUnit,
        unitPrice: price,
        quantity: qty,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.store.products.where((p) {
      if (_search.trim().isEmpty) return true;
      final q = _search.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();

    final selectedCount =
        _selectedQuantities.values.where((qty) => qty > 0).length;

    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: 520,
        height: 440,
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
                          hintText: 'Buscar refacción, código o categoría...',
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'No se encontraron productos.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final p = filtered[index];
                                  final qty = _selectedQuantities[p.id] ?? 0;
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
                                            _selectedQuantities[p.id] = 1;
                                          } else {
                                            _selectedQuantities.remove(p.id);
                                          }
                                        });
                                      },
                                    ),
                                    title: Text(
                                      p.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      '${AppFormatters.currency(p.unitPrice)} / ${p.unit}'
                                      '${p.sku.isNotEmpty ? " • ${p.sku}" : ""}',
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
                                                          .remove(p.id);
                                                    } else {
                                                      _selectedQuantities[p.id] =
                                                          qty - 1;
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
                                                    _selectedQuantities[p.id] =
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
                                          _selectedQuantities.remove(p.id);
                                        } else {
                                          _selectedQuantities[p.id] = 1;
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  // TAB 2: Quick custom product
                  SingleChildScrollView(
                    child: Form(
                      key: _customFormKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _customNameCtrl,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Nombre del producto *',
                              hintText: 'Ej. Banda de accesorios',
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
                            decoration: const InputDecoration(
                              labelText: 'Unidad',
                            ),
                            items: const [
                              'Pza',
                              'Litro',
                              'Juego',
                              'Kit',
                              'Par',
                              'Metro',
                            ]
                                .map((u) => DropdownMenuItem(
                                    value: u, child: Text(u)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _customUnit = v);
                            },
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _saveToCatalog,
                            title: const Text(
                              'Guardar también en el catálogo de productos',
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
          onPressed: () => Navigator.of(context).pop(),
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
              onPressed: _confirmCustomProduct,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Agregar producto'),
            );
          },
        ),
      ],
    );
  }
}
