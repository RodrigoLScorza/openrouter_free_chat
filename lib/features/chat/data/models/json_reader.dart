/// Leitura defensiva de JSON: campo ausente ou com tipo errado vira `null`
/// em vez de derrubar o app com um cast.
Map<String, dynamic>? asJsonMap(Object? value) =>
    value is Map<String, dynamic> ? value : null;

String? readString(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return value is String && value.isNotEmpty ? value : null;
}

int? readInt(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return value is num ? value.toInt() : null;
}

double? readDouble(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return switch (value) {
    num() => value.toDouble(),
    String() => double.tryParse(value),
    _ => null,
  };
}

/// Lista de strings; itens de outro tipo são descartados.
List<String>? readStringList(Map<String, dynamic>? json, String key) {
  final value = json?[key];
  return value is List ? value.whereType<String>().toList() : null;
}
