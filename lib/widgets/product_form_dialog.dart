import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/workshop_store.dart';

class ProductFormDialog extends StatefulWidget {
  final WorkshopStore store;
  final Product? existing;

  const ProductFormDialog({
    super.key,
    required this.store,
    this.existing,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late String _category;
  late String _unit;
  int _savedCount = 0;

  static const _categories = [
    'Refacciones',
    'Lubricantes',
    'Filtros',
    'Frenos',
    'Encendido',
    'Fluidos',
    'Suspensión',
    'Eléctrico',
    'Insumos',
  ];

  static const _units = [
    'Pza',
    'Litro',
    'Juego',
    'Kit',
    'Par',
    'Metro',
    'Galón',
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _priceCtrl = TextEditingController(
      text: p != null ? p.unitPrice.toStringAsFixed(2) : '',
    );
    _category = p != null && _categories.contains(p.category)
        ? p.category
        : _categories.first;
    _unit = p != null && _units.contains(p.unit) ? p.unit : _units.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  bool _saveCurrent() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    final price = double.parse(_priceCtrl.text.trim().replaceAll(',', '.'));
    final product = Product(
      id: widget.existing?.id ?? widget.store.nextId('prod'),
      name: _nameCtrl.text.trim(),
      sku: _skuCtrl.text.trim(),
      category: _category,
      unit: _unit,
      unitPrice: price,
    );

    if (_isEditing) {
      widget.store.updateProduct(product);
    } else {
      widget.store.addProduct(product);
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
        _skuCtrl.clear();
        _priceCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Producto #$_savedCount guardado. Captura el siguiente.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.inventory_2_outlined),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isEditing ? 'Editar Producto' : 'Registrar Producto / Refacción',
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                      '$_savedCount producto(s) registrado(s) en esta captura.',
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
                    labelText: 'Nombre del producto *',
                    hintText: 'Ej. Filtro de aceite, Aceite 5W-30...',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingresa el nombre del producto'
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
                          labelText: 'Precio unitario *',
                          prefixText: r'$ ',
                          hintText: '0.00',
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
                        decoration: const InputDecoration(
                          labelText: 'Unidad',
                        ),
                        items: _units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        items: _categories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _skuCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Código / SKU',
                          hintText: 'Opcional',
                        ),
                      ),
                    ),
                  ],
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
