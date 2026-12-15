// OpenAPI v1.0.0 models for Scanner (S08).

enum ScannerSegment {
  equity('EQUITY', 'Equity'),
  fo('FO', 'F&O'),
  commodity('COMMODITY', 'Commodity');

  final String apiValue;
  final String label;
  const ScannerSegment(this.apiValue, this.label);

  static ScannerSegment? fromApi(String? value) {
    if (value == null) return null;
    for (final s in values) {
      if (s.apiValue == value) return s;
    }
    return null;
  }
}

enum OptionType {
  ce('CE', 'Call (CE)'),
  pe('PE', 'Put (PE)');

  final String apiValue;
  final String label;
  const OptionType(this.apiValue, this.label);

  static OptionType? fromApi(String? value) {
    if (value == null) return null;
    for (final o in values) {
      if (o.apiValue == value) return o;
    }
    return null;
  }
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime _parseDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return DateTime.now();
}

class ScannerCriteria {
  final ScannerSegment? segment;
  final String? exchange;
  final List<String>? instrumentTypes;
  final String? symbolContains;
  final String? underlyingSymbol;
  final OptionType? optionType;
  final double? minPrice;
  final double? maxPrice;
  final double? minChangePercent;
  final double? maxChangePercent;
  final int? minVolume;
  final bool activeOnly;

  const ScannerCriteria({
    this.segment,
    this.exchange,
    this.instrumentTypes,
    this.symbolContains,
    this.underlyingSymbol,
    this.optionType,
    this.minPrice,
    this.maxPrice,
    this.minChangePercent,
    this.maxChangePercent,
    this.minVolume,
    this.activeOnly = true,
  });

  factory ScannerCriteria.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ScannerCriteria();
    final rawTypes = json['instrument_types'];
    return ScannerCriteria(
      segment: ScannerSegment.fromApi(json['segment'] as String?),
      exchange: json['exchange'] as String?,
      instrumentTypes: rawTypes is List
          ? rawTypes.map((e) => '$e').toList()
          : null,
      symbolContains: json['symbol_contains'] as String?,
      underlyingSymbol: json['underlying_symbol'] as String?,
      optionType: OptionType.fromApi(json['option_type'] as String?),
      minPrice: _toDouble(json['min_price']),
      maxPrice: _toDouble(json['max_price']),
      minChangePercent: _toDouble(json['min_change_percent']),
      maxChangePercent: _toDouble(json['max_change_percent']),
      minVolume: _toInt(json['min_volume']),
      activeOnly: json['active_only'] as bool? ?? true,
    );
  }

  ScannerCriteria copyWith({
    ScannerSegment? segment,
    bool clearSegment = false,
    String? exchange,
    List<String>? instrumentTypes,
    String? symbolContains,
    String? underlyingSymbol,
    OptionType? optionType,
    bool clearOptionType = false,
    double? minPrice,
    double? maxPrice,
    double? minChangePercent,
    double? maxChangePercent,
    int? minVolume,
    bool? activeOnly,
  }) {
    return ScannerCriteria(
      segment: clearSegment ? null : (segment ?? this.segment),
      exchange: exchange ?? this.exchange,
      instrumentTypes: instrumentTypes ?? this.instrumentTypes,
      symbolContains: symbolContains ?? this.symbolContains,
      underlyingSymbol: underlyingSymbol ?? this.underlyingSymbol,
      optionType: clearOptionType ? null : (optionType ?? this.optionType),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minChangePercent: minChangePercent ?? this.minChangePercent,
      maxChangePercent: maxChangePercent ?? this.maxChangePercent,
      minVolume: minVolume ?? this.minVolume,
      activeOnly: activeOnly ?? this.activeOnly,
    );
  }

  /// Sends strictly the 12 API-allowed criteria fields; omits nulls/empties.
  Map<String, dynamic> toJson() => {
        if (segment != null) 'segment': segment!.apiValue,
        if (exchange != null && exchange!.trim().isNotEmpty)
          'exchange': exchange!.trim(),
        if (instrumentTypes != null && instrumentTypes!.isNotEmpty)
          'instrument_types': instrumentTypes,
        if (symbolContains != null && symbolContains!.trim().isNotEmpty)
          'symbol_contains': symbolContains!.trim(),
        if (segment == ScannerSegment.fo &&
            underlyingSymbol != null &&
            underlyingSymbol!.trim().isNotEmpty)
          'underlying_symbol': underlyingSymbol!.trim(),
        if (segment == ScannerSegment.fo && optionType != null)
          'option_type': optionType!.apiValue,
        if (minPrice != null) 'min_price': minPrice,
        if (maxPrice != null) 'max_price': maxPrice,
        if (minChangePercent != null) 'min_change_percent': minChangePercent,
        if (maxChangePercent != null) 'max_change_percent': maxChangePercent,
        if (minVolume != null) 'min_volume': minVolume,
        'active_only': activeOnly,
      };
}

class ScannerModel {
  final String id;
  final String ownerId;
  final String name;
  final String? description;
  final ScannerCriteria criteria;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScannerModel({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description,
    required this.criteria,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScannerModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final name = json['name']?.toString();
    if (id == null || name == null) {
      throw const FormatException('Missing required scanner fields.');
    }
    return ScannerModel(
      id: id,
      ownerId: json['owner_id']?.toString() ?? '',
      name: name,
      description: json['description'] as String?,
      criteria: ScannerCriteria.fromJson(
        json['criteria'] is Map<String, dynamic>
            ? json['criteria'] as Map<String, dynamic>
            : null,
      ),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  ScannerModel copyWith({
    String? name,
    String? description,
    ScannerCriteria? criteria,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return ScannerModel(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      criteria: criteria ?? this.criteria,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ScannerListPage {
  final int total;
  final int page;
  final int pageSize;
  final List<ScannerModel> data;

  const ScannerListPage({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.data,
  });

  factory ScannerListPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return ScannerListPage(
      total: _toInt(json['total']) ?? 0,
      page: _toInt(json['page']) ?? 1,
      pageSize: _toInt(json['page_size']) ?? 50,
      data: raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(ScannerModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class ScannerRunModel {
  final String id;
  final String scannerId;
  final String status;
  final int matchedCount;
  /// Free-form rows (shape not yet defined in OpenAPI spec).
  final List<Map<String, dynamic>> results;
  /// Free-form summary map (shape not yet defined in OpenAPI spec).
  final Map<String, dynamic> quoteSummary;
  final DateTime createdAt;

  const ScannerRunModel({
    required this.id,
    required this.scannerId,
    required this.status,
    required this.matchedCount,
    required this.results,
    required this.quoteSummary,
    required this.createdAt,
  });

  factory ScannerRunModel.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'];
    final rawSummary = json['quote_summary'];
    return ScannerRunModel(
      id: json['id']?.toString() ?? '',
      scannerId: json['scanner_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unknown',
      matchedCount: _toInt(json['matched_count']) ?? 0,
      results: rawResults is List
          ? rawResults
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList()
          : const [],
      quoteSummary: rawSummary is Map
          ? Map<String, dynamic>.from(rawSummary)
          : const {},
      createdAt: _parseDate(json['created_at']),
    );
  }
}
