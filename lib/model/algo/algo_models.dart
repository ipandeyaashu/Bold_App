// OpenAPI v1.0.0 models for Algo (S12).

enum AlgoDirection {
  buy('BUY', 'BUY'),
  sell('SELL', 'SELL');

  final String apiValue;
  final String label;
  const AlgoDirection(this.apiValue, this.label);

  static AlgoDirection fromApi(String? value) {
    return value == 'SELL' ? AlgoDirection.sell : AlgoDirection.buy;
  }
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

class AlgoConfig {
  final AlgoDirection direction;
  final int quantity;

  const AlgoConfig({
    this.direction = AlgoDirection.buy,
    this.quantity = 1,
  });

  factory AlgoConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AlgoConfig();
    return AlgoConfig(
      direction: AlgoDirection.fromApi(json['direction'] as String?),
      quantity: _toInt(json['quantity']) ?? 1,
    );
  }

  AlgoConfig copyWith({
    AlgoDirection? direction,
    int? quantity,
  }) {
    return AlgoConfig(
      direction: direction ?? this.direction,
      quantity: quantity ?? this.quantity,
    );
  }

  /// Strictly the 2 API-allowed config fields.
  Map<String, dynamic> toJson() => {
        'direction': direction.apiValue,
        'quantity': quantity,
      };
}

class AlgoModel {
  final String id;
  final String ownerId;
  final String name;
  final String? description;
  final String scannerId;
  final AlgoConfig config;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AlgoModel({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description,
    required this.scannerId,
    required this.config,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AlgoModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final name = json['name']?.toString();
    final scannerId = json['scanner_id']?.toString();
    if (id == null || name == null || scannerId == null) {
      throw const FormatException('Missing required algo fields.');
    }
    return AlgoModel(
      id: id,
      ownerId: json['owner_id']?.toString() ?? '',
      name: name,
      description: json['description'] as String?,
      scannerId: scannerId,
      config: AlgoConfig.fromJson(
        json['config'] is Map<String, dynamic>
            ? json['config'] as Map<String, dynamic>
            : null,
      ),
      isActive: json['is_active'] as bool? ?? false,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  AlgoModel copyWith({
    String? name,
    String? description,
    String? scannerId,
    AlgoConfig? config,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return AlgoModel(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      scannerId: scannerId ?? this.scannerId,
      config: config ?? this.config,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AlgoListPage {
  final int total;
  final int page;
  final int pageSize;
  final List<AlgoModel> data;

  const AlgoListPage({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.data,
  });

  factory AlgoListPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return AlgoListPage(
      total: _toInt(json['total']) ?? 0,
      page: _toInt(json['page']) ?? 1,
      pageSize: _toInt(json['page_size']) ?? 50,
      data: raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(AlgoModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class AlgoRunModel {
  final String id;
  final String algoId;
  final String status;
  final int signalCount;
  /// Free-form rows (shape not yet defined in OpenAPI spec).
  final List<Map<String, dynamic>> signals;
  final DateTime createdAt;

  const AlgoRunModel({
    required this.id,
    required this.algoId,
    required this.status,
    required this.signalCount,
    required this.signals,
    required this.createdAt,
  });

  factory AlgoRunModel.fromJson(Map<String, dynamic> json) {
    final rawSignals = json['signals'];
    return AlgoRunModel(
      id: json['id']?.toString() ?? '',
      algoId: json['algo_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unknown',
      signalCount: _toInt(json['signal_count']) ?? 0,
      signals: rawSignals is List
          ? rawSignals
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList()
          : const [],
      createdAt: _parseDate(json['created_at']),
    );
  }
}
