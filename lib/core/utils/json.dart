typedef Json = Map<String, dynamic>;

String text(Json json, String key, [String fallback = '']) =>
    json[key] is String ? json[key] as String : fallback;

int number(Json json, String key) => (json[key] as num?)?.toInt() ?? 0;

List<Json> objects(Object? value) =>
    value is List ? value.whereType<Json>().toList(growable: false) : const [];

List<String> strings(Object? value) => value is List
    ? value
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false)
    : const [];
