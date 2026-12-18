import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/workshop_store.dart';
import '../utils/formatters.dart';
import 'product_picker_dialog.dart';

class JobFormDialog extends StatefulWidget {
  final WorkshopStore store;
  final Job? existing;

  const JobFormDialog({
    super.key,
    required this.store,
    this.existing,
  });

  @override
  State<JobFormDialog> createState() => _JobFormDialogState();
}

class _JobFormDialogState extends State<JobFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late String _category;
  late String _unit;
  late List<JobProductItem> _attachedProducts;
  int _savedCount = 0;

  static const _categories = [
    'Mantenimiento',
    'Motor',
    'Frenos',
    'Suspensión',
    'Transmisión',
    'Eléctrico',
    'Diagnóstico',
    'Aire Acondicionado',
    'Otro',
  ];

  static const _units = [
    'Servicio',
    'Hora',
    'Trabajo',
    'Eje',
    'Rueda',
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final j = widget.existing;
    _nameCtrl = TextEditingController(text: j?.name ?? '');
    _descCtrl = TextEditingController(text: j?.description ?? '');
    _priceCtrl = TextEditingController(
      text: j != null ? j.unitPrice.toStringAsFixed(2) : '',
    );
    _category = j != null && _categories.contains(j.category)
        ? j.category
        : _categories.first;
    _unit = j != null && _units.contains(j.unit) ? j.unit : _units.first;
    _attachedProducts = List<JobProductItem>.from(j?.defaultProducts ?? []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _addProducts() async {
    final picked = await showDialog<List<JobProductItem>>(
      context: context,
      builder: (_) => ProductPickerDialog(
        store: widget.store,
        title: 'Agregar productos al trabajo',
      ),
    );
    if (picked == null || picked.isEmpty) return;

    setState(() {
      for (final item in picked) {
        final existingIdx = _attachedProducts.indexWhere(
          (p) =>
              (item.productId != null && p.productId == item.productId) ||
              (p.name.toLowerCase() == item.name.toLowerCase() &&
                  p.unitPrice == item.unitPrice),
        );
        if (existingIdx >= 0) {
          final current = _attachedProducts[existingIdx];
          _attachedProducts[existingIdx] =
              current.copyWith(quantity: current.quantity + item.quantity);
        } else {
          _attachedProducts.add(item);
        }
      }
    });
  }

  bool _saveCurrent() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    final price = double.parse(_priceCtrl.text.trim().replaceAll(',', '.'));
    final job = Job(
      id: widget.existing?.id ?? widget.store.nextId('job'),
      name: _nameCtrl.text.trim(),
      category: _category,
      description: _descCtrl.text.trim(),
      unit: _unit,
      unitPrice: price,
      defaultProducts: List<JobProductItem>.from(_attachedProducts),
    );

    if (_isEditing) {
      widget.store.updateJob(job);
    } else {
      widget.store.addJob(job);
    }
    return true;
  }

  void _onSaveAndClose() {
    if (_saveCurrent()) {
      Navigator.of(context).pop(true);
    }
  }

  void _onSaveAndAddAnother() {
    if (_saveCurrent()) {
      setState(() {
        _savedCount++;
        _nameCtrl.clear();
        _descCtrl.clear();
        _priceCtrl.clear();
        _attachedProducts = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Trabajo #$_savedCount guardado. Captura el siguiente.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsSubtotal =
        _attachedProducts.fold<double>(0, (sum, p) => sum + p.total);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.build_outlined),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isEditing ? 'Editar Trabajo' : 'Registrar Trabajo / Servicio',
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_savedCount > 0)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$_savedCount trabajo(s) registrado(s) en esta captura.',
                      style: const TextStyle(
                        color: Color(0xFF166534),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                TextFormField(
                  controller: _nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del trabajo *',
                    hintText: 'Ej. Afinación Mayor, Cambio de Balatas...',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa el nombre del trabajo'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*[.,]?\d{0,2}'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Mano de obra (P. unit.) *',
                          prefixText: r'$ ',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(
                            (v ?? '').trim().replaceAll(',', '.'),
                          );
                          if (parsed == null || parsed < 0) {
                            return 'Precio inválido';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _unit,
                        decoration: const InputDecoration(labelText: 'Unidad'),
                        items: _units
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Detalles de lo que incluye el servicio',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Productos / Refacciones',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _addProducts,
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: const Text('Agregar'),
                    ),
                  ],
                ),
                if (_attachedProducts.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Sin productos asociados. Puedes agregar refacciones o insumos que normalmente usa este trabajo.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        ..._attachedProducts.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final prod = entry.value;
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        prod.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 28, minHeight: 28),
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18, color: Colors.redAccent),
                                      onPressed: () {
                                        setState(() =>
                                            _attachedProducts.removeAt(idx));
                                      },
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${AppFormatters.currency(prod.unitPrice)} / ${prod.unit}',
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            color: Color(0xFF64748B)),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 28, minHeight: 28),
                                      icon: const Icon(
                                          Icons.remove_circle_outline,
                                          size: 18),
                                      onPressed: () {
                                        setState(() {
                                          if (prod.quantity <= 1) {
                                            _attachedProducts.removeAt(idx);
                                          } else {
                                            _attachedProducts[idx] =
                                                prod.copyWith(
                                              quantity: prod.quantity - 1,
                                            );
                                          }
                                        });
                                      },
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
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
                                          minWidth: 28, minHeight: 28),
                                      icon: const Icon(Icons.add_circle_outline,
                                          size: 18),
                                      onPressed: () {
                                        setState(() {
                                          _attachedProducts[idx] =
                                              prod.copyWith(
                                            quantity: prod.quantity + 1,
                                          );
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppFormatters.currency(prod.total),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(8),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Subtotal productos asociados:',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                AppFormatters.currency(productsSubtotal),
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(_savedCount > 0),
          child: const Text('Cerrar'),
        ),
        if (!_isEditing)
          OutlinedButton.icon(
            onPressed: _onSaveAndAddAnother,
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text('Guardar y otro'),
          ),
        FilledButton(
          onPressed: _onSaveAndClose,
          child: Text(_isEditing ? 'Guardar cambios' : 'Guardar'),
        ),
      ],
    );
  }
}
