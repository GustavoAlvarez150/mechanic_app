import 'dart:convert';

class Product {
  final String id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double unitPrice;

  const Product({
    required this.id,
    required this.name,
    this.sku = '',
    this.category = 'Refacciones',
    this.unit = 'Pza',
    required this.unitPrice,
  });

  Product copyWith({
    String? id,
    String? name,
    String? sku,
    String? category,
    String? unit,
    double? unitPrice,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sku': sku,
        'category': category,
        'unit': unit,
        'unitPrice': unitPrice,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        sku: (json['sku'] as String?) ?? '',
        category: (json['category'] as String?) ?? 'Refacciones',
        unit: (json['unit'] as String?) ?? 'Pza',
        unitPrice: (json['unitPrice'] as num).toDouble(),
      );
}

class JobProductItem {
  final String id;
  final String? productId;
  final String name;
  final String unit;
  final double unitPrice;
  final double quantity;

  const JobProductItem({
    required this.id,
    this.productId,
    required this.name,
    this.unit = 'Pza',
    required this.unitPrice,
    this.quantity = 1,
  });

  double get total => unitPrice * quantity;

  JobProductItem copyWith({
    String? id,
    String? productId,
    String? name,
    String? unit,
    double? unitPrice,
    double? quantity,
  }) {
    return JobProductItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'name': name,
        'unit': unit,
        'unitPrice': unitPrice,
        'quantity': quantity,
      };

  factory JobProductItem.fromJson(Map<String, dynamic> json) => JobProductItem(
        id: json['id'] as String,
        productId: json['productId'] as String?,
        name: json['name'] as String,
        unit: (json['unit'] as String?) ?? 'Pza',
        unitPrice: (json['unitPrice'] as num).toDouble(),
        quantity: (json['quantity'] as num).toDouble(),
      );
}

class Job {
  final String id;
  final String name;
  final String category;
  final String description;
  final String unit;
  final double unitPrice;
  final List<JobProductItem> defaultProducts;

  const Job({
    required this.id,
    required this.name,
    this.category = 'Mantenimiento',
    this.description = '',
    this.unit = 'Servicio',
    required this.unitPrice,
    this.defaultProducts = const [],
  });

  double get defaultProductsTotal =>
      defaultProducts.fold(0, (sum, item) => sum + item.total);

  double get estimatedTotal => unitPrice + defaultProductsTotal;

  Job copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    String? unit,
    double? unitPrice,
    List<JobProductItem>? defaultProducts,
  }) {
    return Job(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      defaultProducts: defaultProducts ?? this.defaultProducts,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'description': description,
        'unit': unit,
        'unitPrice': unitPrice,
        'defaultProducts': defaultProducts.map((e) => e.toJson()).toList(),
      };

  factory Job.fromJson(Map<String, dynamic> json) => Job(
        id: json['id'] as String,
        name: json['name'] as String,
        category: (json['category'] as String?) ?? 'Mantenimiento',
        description: (json['description'] as String?) ?? '',
        unit: (json['unit'] as String?) ?? 'Servicio',
        unitPrice: (json['unitPrice'] as num).toDouble(),
        defaultProducts: ((json['defaultProducts'] as List?) ?? const [])
            .map((e) => JobProductItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class QuoteJobItem {
  final String id;
  final String? jobId;
  final String name;
  final String description;
  final String unit;
  final double unitPrice;
  final double quantity;
  final List<JobProductItem> products;

  const QuoteJobItem({
    required this.id,
    this.jobId,
    required this.name,
    this.description = '',
    this.unit = 'Servicio',
    required this.unitPrice,
    this.quantity = 1,
    this.products = const [],
  });

  double get laborSubtotal => unitPrice * quantity;

  double get productsSubtotal =>
      products.fold(0, (sum, item) => sum + item.total);

  double get total => laborSubtotal + productsSubtotal;

  QuoteJobItem copyWith({
    String? id,
    String? jobId,
    String? name,
    String? description,
    String? unit,
    double? unitPrice,
    double? quantity,
    List<JobProductItem>? products,
  }) {
    return QuoteJobItem(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      name: name ?? this.name,
      description: description ?? this.description,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      products: products ?? this.products,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'jobId': jobId,
        'name': name,
        'description': description,
        'unit': unit,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'products': products.map((e) => e.toJson()).toList(),
      };

  factory QuoteJobItem.fromJson(Map<String, dynamic> json) => QuoteJobItem(
        id: json['id'] as String,
        jobId: json['jobId'] as String?,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        unit: (json['unit'] as String?) ?? 'Servicio',
        unitPrice: (json['unitPrice'] as num).toDouble(),
        quantity: (json['quantity'] as num).toDouble(),
        products: ((json['products'] as List?) ?? const [])
            .map((e) => JobProductItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WorkshopSettings {
  final String workshopName;
  final String phone;
  final String address;
  final String email;
  final String rfc;
  final double defaultTaxRate;
  final int validityDays;
  final String terms;

  const WorkshopSettings({
    this.workshopName = 'Taller Mecánico Automotriz',
    this.phone = '(55) 1234-5678',
    this.address = 'Av. Principal #123, Col. Centro',
    this.email = 'contacto@tallermecanico.mx',
    this.rfc = '',
    this.defaultTaxRate = 16.0,
    this.validityDays = 15,
    this.terms =
        'Precios sujetos a cambio sin previo aviso después de la vigencia. '
            'Garantía de 30 días en mano de obra. Refacciones garantizadas por el fabricante.',
  });

  WorkshopSettings copyWith({
    String? workshopName,
    String? phone,
    String? address,
    String? email,
    String? rfc,
    double? defaultTaxRate,
    int? validityDays,
    String? terms,
  }) {
    return WorkshopSettings(
      workshopName: workshopName ?? this.workshopName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      email: email ?? this.email,
      rfc: rfc ?? this.rfc,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      validityDays: validityDays ?? this.validityDays,
      terms: terms ?? this.terms,
    );
  }

  Map<String, dynamic> toJson() => {
        'workshopName': workshopName,
        'phone': phone,
        'address': address,
        'email': email,
        'rfc': rfc,
        'defaultTaxRate': defaultTaxRate,
        'validityDays': validityDays,
        'terms': terms,
      };

  factory WorkshopSettings.fromJson(Map<String, dynamic> json) =>
      WorkshopSettings(
        workshopName:
            (json['workshopName'] as String?) ?? 'Taller Mecánico Automotriz',
        phone: (json['phone'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        rfc: (json['rfc'] as String?) ?? '',
        defaultTaxRate: (json['defaultTaxRate'] as num?)?.toDouble() ?? 16.0,
        validityDays: (json['validityDays'] as num?)?.toInt() ?? 15,
        terms: (json['terms'] as String?) ?? '',
      );
}

class Quote {
  final String id;
  final String folio;
  final DateTime createdAt;
  final String clientName;
  final String clientPhone;
  final String vehicleMakeModel;
  final String vehicleYear;
  final String vehiclePlates;
  final String vehicleMileage;
  final String notes;
  final bool includeTax;
  final double taxRate;
  final List<QuoteJobItem> jobs;
  final List<JobProductItem> standaloneProducts;

  const Quote({
    required this.id,
    required this.folio,
    required this.createdAt,
    this.clientName = '',
    this.clientPhone = '',
    this.vehicleMakeModel = '',
    this.vehicleYear = '',
    this.vehiclePlates = '',
    this.vehicleMileage = '',
    this.notes = '',
    this.includeTax = true,
    this.taxRate = 16.0,
    this.jobs = const [],
    this.standaloneProducts = const [],
  });

  double get laborSubtotal =>
      jobs.fold(0, (sum, job) => sum + job.laborSubtotal);

  double get jobProductsSubtotal =>
      jobs.fold(0, (sum, job) => sum + job.productsSubtotal);

  double get standaloneProductsSubtotal =>
      standaloneProducts.fold(0, (sum, p) => sum + p.total);

  double get productsSubtotal =>
      jobProductsSubtotal + standaloneProductsSubtotal;

  double get subtotal => laborSubtotal + productsSubtotal;

  double get taxAmount => includeTax ? subtotal * (taxRate / 100.0) : 0.0;

  double get grandTotal => subtotal + taxAmount;

  int get totalItemsCount =>
      jobs.length +
      jobs.fold<int>(0, (sum, j) => sum + j.products.length) +
      standaloneProducts.length;

  Quote copyWith({
    String? id,
    String? folio,
    DateTime? createdAt,
    String? clientName,
    String? clientPhone,
    String? vehicleMakeModel,
    String? vehicleYear,
    String? vehiclePlates,
    String? vehicleMileage,
    String? notes,
    bool? includeTax,
    double? taxRate,
    List<QuoteJobItem>? jobs,
    List<JobProductItem>? standaloneProducts,
  }) {
    return Quote(
      id: id ?? this.id,
      folio: folio ?? this.folio,
      createdAt: createdAt ?? this.createdAt,
      clientName: clientName ?? this.clientName,
      clientPhone: clientPhone ?? this.clientPhone,
      vehicleMakeModel: vehicleMakeModel ?? this.vehicleMakeModel,
      vehicleYear: vehicleYear ?? this.vehicleYear,
      vehiclePlates: vehiclePlates ?? this.vehiclePlates,
      vehicleMileage: vehicleMileage ?? this.vehicleMileage,
      notes: notes ?? this.notes,
      includeTax: includeTax ?? this.includeTax,
      taxRate: taxRate ?? this.taxRate,
      jobs: jobs ?? this.jobs,
      standaloneProducts: standaloneProducts ?? this.standaloneProducts,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'folio': folio,
        'createdAt': createdAt.toIso8601String(),
        'clientName': clientName,
        'clientPhone': clientPhone,
        'vehicleMakeModel': vehicleMakeModel,
        'vehicleYear': vehicleYear,
        'vehiclePlates': vehiclePlates,
        'vehicleMileage': vehicleMileage,
        'notes': notes,
        'includeTax': includeTax,
        'taxRate': taxRate,
        'jobs': jobs.map((e) => e.toJson()).toList(),
        'standaloneProducts':
            standaloneProducts.map((e) => e.toJson()).toList(),
      };

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
        id: json['id'] as String,
        folio: json['folio'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        clientName: (json['clientName'] as String?) ?? '',
        clientPhone: (json['clientPhone'] as String?) ?? '',
        vehicleMakeModel: (json['vehicleMakeModel'] as String?) ?? '',
        vehicleYear: (json['vehicleYear'] as String?) ?? '',
        vehiclePlates: (json['vehiclePlates'] as String?) ?? '',
        vehicleMileage: (json['vehicleMileage'] as String?) ?? '',
        notes: (json['notes'] as String?) ?? '',
        includeTax: (json['includeTax'] as bool?) ?? true,
        taxRate: (json['taxRate'] as num?)?.toDouble() ?? 16.0,
        jobs: ((json['jobs'] as List?) ?? const [])
            .map((e) => QuoteJobItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        standaloneProducts:
            ((json['standaloneProducts'] as List?) ?? const [])
                .map((e) => JobProductItem.fromJson(e as Map<String, dynamic>))
                .toList(),
      );

  static String encodeList<T>(
      List<T> items, Map<String, dynamic> Function(T) toJson) {
    return jsonEncode(items.map(toJson).toList());
  }
}
