import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class WorkshopStore extends ChangeNotifier {
  static const _kProductsKey = 'workshop_products_v1';
  static const _kJobsKey = 'workshop_jobs_v1';
  static const _kSavedQuotesKey = 'workshop_saved_quotes_v1';
  static const _kActiveQuoteKey = 'workshop_active_quote_v1';
  static const _kSettingsKey = 'workshop_settings_v1';
  static const _kFolioCounterKey = 'workshop_folio_counter_v1';

  List<Product> _products = [];
  List<Job> _jobs = [];
  List<Quote> _savedQuotes = [];
  WorkshopSettings _settings = const WorkshopSettings();
  late Quote _activeQuote;
  int _folioCounter = 1;
  bool _initialized = false;
  int _idSeed = 0;

  WorkshopStore() {
    _activeQuote = _createEmptyQuote();
  }

  bool get initialized => _initialized;
  List<Product> get products => List.unmodifiable(_products);
  List<Job> get jobs => List.unmodifiable(_jobs);
  List<Quote> get savedQuotes => List.unmodifiable(_savedQuotes);
  WorkshopSettings get settings => _settings;
  Quote get activeQuote => _activeQuote;

  String nextId([String prefix = 'id']) {
    _idSeed++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idSeed';
  }

  String _formatFolio(int number) =>
      'COT-${number.toString().padLeft(4, '0')}';

  Quote _createEmptyQuote() {
    return Quote(
      id: nextId('quote'),
      folio: _formatFolio(_folioCounter),
      createdAt: DateTime.now(),
      includeTax: true,
      taxRate: _settings.defaultTaxRate,
    );
  }

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();

    final settingsRaw = prefs.getString(_kSettingsKey);
    if (settingsRaw != null) {
      _settings = WorkshopSettings.fromJson(
        jsonDecode(settingsRaw) as Map<String, dynamic>,
      );
    }

    _folioCounter = prefs.getInt(_kFolioCounterKey) ?? 1;

    final productsRaw = prefs.getString(_kProductsKey);
    if (productsRaw != null) {
      final list = jsonDecode(productsRaw) as List;
      _products = list
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _products = _seedProducts();
    }

    final jobsRaw = prefs.getString(_kJobsKey);
    if (jobsRaw != null) {
      final list = jsonDecode(jobsRaw) as List;
      _jobs =
          list.map((e) => Job.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      _jobs = _seedJobs(_products);
    }

    final savedQuotesRaw = prefs.getString(_kSavedQuotesKey);
    if (savedQuotesRaw != null) {
      final list = jsonDecode(savedQuotesRaw) as List;
      _savedQuotes =
          list.map((e) => Quote.fromJson(e as Map<String, dynamic>)).toList();
    }

    final activeQuoteRaw = prefs.getString(_kActiveQuoteKey);
    if (activeQuoteRaw != null) {
      _activeQuote = Quote.fromJson(
        jsonDecode(activeQuoteRaw) as Map<String, dynamic>,
      );
    } else {
      _activeQuote = _createEmptyQuote();
    }

    _initialized = true;
    await _persistAll();
    notifyListeners();
  }

  List<Product> _seedProducts() {
    return const [
      Product(
        id: 'prod_aceite_5w30',
        name: 'Aceite Sintético 5W-30',
        sku: 'ACE-5W30',
        category: 'Lubricantes',
        unit: 'Litro',
        unitPrice: 220.00,
      ),
      Product(
        id: 'prod_filtro_aceite',
        name: 'Filtro de Aceite',
        sku: 'FIL-ACE-01',
        category: 'Filtros',
        unit: 'Pza',
        unitPrice: 165.00,
      ),
      Product(
        id: 'prod_filtro_aire',
        name: 'Filtro de Aire',
        sku: 'FIL-AIR-01',
        category: 'Filtros',
        unit: 'Pza',
        unitPrice: 240.00,
      ),
      Product(
        id: 'prod_bujias_iridio',
        name: 'Bujía de Iridio',
        sku: 'BUJ-IRI-04',
        category: 'Encendido',
        unit: 'Pza',
        unitPrice: 195.00,
      ),
      Product(
        id: 'prod_balatas_del',
        name: 'Juego de Balatas Delanteras Cerámicas',
        sku: 'FRE-BAL-DEL',
        category: 'Frenos',
        unit: 'Juego',
        unitPrice: 850.00,
      ),
      Product(
        id: 'prod_liquido_frenos',
        name: 'Líquido de Frenos DOT-4',
        sku: 'FRE-DOT4',
        category: 'Fluidos',
        unit: 'Pza',
        unitPrice: 145.00,
      ),
      Product(
        id: 'prod_anticongelante',
        name: 'Anticongelante Concentrado',
        sku: 'ENF-ANT-01',
        category: 'Fluidos',
        unit: 'Litro',
        unitPrice: 130.00,
      ),
      Product(
        id: 'prod_limpiador_cuerpo',
        name: 'Limpiador de Cuerpo de Aceleración',
        sku: 'QUI-LCA-01',
        category: 'Insumos',
        unit: 'Pza',
        unitPrice: 135.00,
      ),
    ];
  }

  List<Job> _seedJobs(List<Product> catalog) {
    Product? byId(String id) {
      for (final p in catalog) {
        if (p.id == id) return p;
      }
      return null;
    }

    JobProductItem fromProd(Product p, double qty) => JobProductItem(
          id: nextId('jp'),
          productId: p.id,
          name: p.name,
          unit: p.unit,
          unitPrice: p.unitPrice,
          quantity: qty,
        );

    final aceite = byId('prod_aceite_5w30');
    final filtroAceite = byId('prod_filtro_aceite');
    final filtroAire = byId('prod_filtro_aire');
    final bujias = byId('prod_bujias_iridio');
    final balatas = byId('prod_balatas_del');
    final liqFrenos = byId('prod_liquido_frenos');
    final limpiador = byId('prod_limpiador_cuerpo');

    return [
      Job(
        id: 'job_cambio_aceite',
        name: 'Cambio de Aceite y Filtro',
        category: 'Mantenimiento',
        description: 'Drenado de aceite usado, cambio de filtro y relleno.',
        unit: 'Servicio',
        unitPrice: 350.00,
        defaultProducts: [
          if (aceite != null) fromProd(aceite, 4),
          if (filtroAceite != null) fromProd(filtroAceite, 1),
        ],
      ),
      Job(
        id: 'job_afinacion_mayor',
        name: 'Afinación Mayor',
        category: 'Motor',
        description:
            'Cambio de bujías, filtros, aceite y limpieza de cuerpo de aceleración.',
        unit: 'Servicio',
        unitPrice: 1200.00,
        defaultProducts: [
          if (aceite != null) fromProd(aceite, 4),
          if (filtroAceite != null) fromProd(filtroAceite, 1),
          if (filtroAire != null) fromProd(filtroAire, 1),
          if (bujias != null) fromProd(bujias, 4),
          if (limpiador != null) fromProd(limpiador, 1),
        ],
      ),
      Job(
        id: 'job_cambio_balatas',
        name: 'Cambio de Balatas Delanteras',
        category: 'Frenos',
        description:
            'Sustitución de balatas delanteras, limpieza de mordazas y purgado.',
        unit: 'Servicio',
        unitPrice: 550.00,
        defaultProducts: [
          if (balatas != null) fromProd(balatas, 1),
          if (liqFrenos != null) fromProd(liqFrenos, 1),
        ],
      ),
      const Job(
        id: 'job_diagnostico_escaner',
        name: 'Diagnóstico con Escáner OBD-II',
        category: 'Diagnóstico',
        description: 'Lectura de códigos de falla y revisión de sensores.',
        unit: 'Servicio',
        unitPrice: 400.00,
      ),
      const Job(
        id: 'job_alineacion_balanceo',
        name: 'Alineación y Balanceo',
        category: 'Suspensión',
        description: 'Alineación computarizada y balanceo de las 4 ruedas.',
        unit: 'Servicio',
        unitPrice: 650.00,
      ),
    ];
  }

  Future<void> _persistAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kProductsKey,
        Quote.encodeList(_products, (p) => p.toJson()),
      );
      await prefs.setString(
        _kJobsKey,
        Quote.encodeList(_jobs, (j) => j.toJson()),
      );
      await prefs.setString(
        _kSavedQuotesKey,
        Quote.encodeList(_savedQuotes, (q) => q.toJson()),
      );
      await prefs.setString(
        _kActiveQuoteKey,
        jsonEncode(_activeQuote.toJson()),
      );
      await prefs.setString(
        _kSettingsKey,
        jsonEncode(_settings.toJson()),
      );
      await prefs.setInt(_kFolioCounterKey, _folioCounter);
    } catch (_) {
      // Ignore persistence errors in tests or restricted environments.
    }
  }

  // --- PRODUCTS CRUD ---

  void addProduct(Product product) {
    _products = [product, ..._products];
    _persistAll();
    notifyListeners();
  }

  void updateProduct(Product updated) {
    _products =
        _products.map((p) => p.id == updated.id ? updated : p).toList();
    _persistAll();
    notifyListeners();
  }

  void deleteProduct(String id) {
    _products = _products.where((p) => p.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  // --- JOBS CRUD ---

  void addJob(Job job) {
    _jobs = [job, ..._jobs];
    _persistAll();
    notifyListeners();
  }

  void updateJob(Job updated) {
    _jobs = _jobs.map((j) => j.id == updated.id ? updated : j).toList();
    _persistAll();
    notifyListeners();
  }

  void deleteJob(String id) {
    _jobs = _jobs.where((j) => j.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  // --- ACTIVE QUOTE ---

  void updateQuoteMetadata({
    String? clientName,
    String? clientPhone,
    String? vehicleMakeModel,
    String? vehicleYear,
    String? vehiclePlates,
    String? vehicleMileage,
    String? notes,
    bool? includeTax,
    double? taxRate,
  }) {
    _activeQuote = _activeQuote.copyWith(
      clientName: clientName,
      clientPhone: clientPhone,
      vehicleMakeModel: vehicleMakeModel,
      vehicleYear: vehicleYear,
      vehiclePlates: vehiclePlates,
      vehicleMileage: vehicleMileage,
      notes: notes,
      includeTax: includeTax,
      taxRate: taxRate,
    );
    _persistAll();
    notifyListeners();
  }

  void addCatalogJobToQuote(Job job, {double quantity = 1}) {
    final clonedProducts = job.defaultProducts
        .map(
          (p) => p.copyWith(
            id: nextId('qp'),
            quantity: p.quantity * quantity,
          ),
        )
        .toList();

    final item = QuoteJobItem(
      id: nextId('qj'),
      jobId: job.id,
      name: job.name,
      description: job.description,
      unit: job.unit,
      unitPrice: job.unitPrice,
      quantity: quantity,
      products: clonedProducts,
    );
    addJobItemToQuote(item);
  }

  void addJobItemToQuote(QuoteJobItem item) {
    _activeQuote = _activeQuote.copyWith(
      jobs: [..._activeQuote.jobs, item],
    );
    _persistAll();
    notifyListeners();
  }

  void updateQuoteJob(QuoteJobItem updated) {
    _activeQuote = _activeQuote.copyWith(
      jobs: _activeQuote.jobs
          .map((j) => j.id == updated.id ? updated : j)
          .toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void removeQuoteJob(String jobItemId) {
    _activeQuote = _activeQuote.copyWith(
      jobs: _activeQuote.jobs.where((j) => j.id != jobItemId).toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void addProductToQuoteJob(String quoteJobId, JobProductItem productItem) {
    _activeQuote = _activeQuote.copyWith(
      jobs: _activeQuote.jobs.map((job) {
        if (job.id != quoteJobId) return job;
        // If same productId or same name+unitPrice already exists, increment quantity
        final existingIdx = job.products.indexWhere(
          (p) =>
              (productItem.productId != null &&
                  p.productId == productItem.productId) ||
              (p.name.toLowerCase() == productItem.name.toLowerCase() &&
                  p.unitPrice == productItem.unitPrice),
        );
        if (existingIdx >= 0) {
          final updatedList = [...job.products];
          final existing = updatedList[existingIdx];
          updatedList[existingIdx] = existing.copyWith(
            quantity: existing.quantity + productItem.quantity,
          );
          return job.copyWith(products: updatedList);
        }
        return job.copyWith(products: [...job.products, productItem]);
      }).toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void updateProductInQuoteJob(String quoteJobId, JobProductItem updated) {
    _activeQuote = _activeQuote.copyWith(
      jobs: _activeQuote.jobs.map((job) {
        if (job.id != quoteJobId) return job;
        return job.copyWith(
          products: job.products
              .map((p) => p.id == updated.id ? updated : p)
              .toList(),
        );
      }).toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void removeProductFromQuoteJob(String quoteJobId, String productItemId) {
    _activeQuote = _activeQuote.copyWith(
      jobs: _activeQuote.jobs.map((job) {
        if (job.id != quoteJobId) return job;
        return job.copyWith(
          products:
              job.products.where((p) => p.id != productItemId).toList(),
        );
      }).toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void addStandaloneProductToQuote(JobProductItem item) {
    final existingIdx = _activeQuote.standaloneProducts.indexWhere(
      (p) =>
          (item.productId != null && p.productId == item.productId) ||
          (p.name.toLowerCase() == item.name.toLowerCase() &&
              p.unitPrice == item.unitPrice),
    );
    if (existingIdx >= 0) {
      final list = [..._activeQuote.standaloneProducts];
      final existing = list[existingIdx];
      list[existingIdx] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
      );
      _activeQuote = _activeQuote.copyWith(standaloneProducts: list);
    } else {
      _activeQuote = _activeQuote.copyWith(
        standaloneProducts: [..._activeQuote.standaloneProducts, item],
      );
    }
    _persistAll();
    notifyListeners();
  }

  void updateStandaloneProduct(JobProductItem updated) {
    _activeQuote = _activeQuote.copyWith(
      standaloneProducts: _activeQuote.standaloneProducts
          .map((p) => p.id == updated.id ? updated : p)
          .toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void removeStandaloneProduct(String itemId) {
    _activeQuote = _activeQuote.copyWith(
      standaloneProducts: _activeQuote.standaloneProducts
          .where((p) => p.id != itemId)
          .toList(),
    );
    _persistAll();
    notifyListeners();
  }

  void saveActiveQuote() {
    final idx = _savedQuotes.indexWhere((q) => q.id == _activeQuote.id);
    if (idx >= 0) {
      final list = [..._savedQuotes];
      list[idx] = _activeQuote;
      _savedQuotes = list;
    } else {
      _savedQuotes = [_activeQuote, ..._savedQuotes];
      _folioCounter++;
    }
    _persistAll();
    notifyListeners();
  }

  void startNewQuote() {
    _activeQuote = _createEmptyQuote();
    _persistAll();
    notifyListeners();
  }

  void loadQuoteIntoEditor(Quote quote) {
    _activeQuote = quote;
    _persistAll();
    notifyListeners();
  }

  void deleteSavedQuote(String id) {
    _savedQuotes = _savedQuotes.where((q) => q.id != id).toList();
    _persistAll();
    notifyListeners();
  }

  // --- WORKSHOP SETTINGS ---

  void updateSettings(WorkshopSettings newSettings) {
    _settings = newSettings;
    _persistAll();
    notifyListeners();
  }
}
