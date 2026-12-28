import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// Tokens one model used through one CLI, as Buddy sums them from the logs
/// on the PC (Buddy `tokens`).
class ModelUsage {
  ModelUsage.fromJson(Json j)
    : model = text(j, 'model'),
      cli = text(j, 'cli'),
      provider = text(j, 'provider'),
      tokens = number(j, 'tokens'),
      input = number(j, 'input'),
      output = number(j, 'output'),
      cacheRead = number(j, 'cache_read'),
      cacheWrite = number(j, 'cache_write'),
      requests = number(j, 'requests'),
      cost = (j['cost'] as num?)?.toDouble() ?? 0,
      daily = _ints(j['daily']);

  final String model, cli, provider;
  final int tokens, input, output, cacheRead, cacheWrite, requests;
  final double cost;
  final List<int> daily;
}

class TokenReport {
  TokenReport.fromJson(Json j)
    : days = number(j, 'days'),
      tokens = number(j, 'tokens'),
      requests = number(j, 'requests'),
      daily = _ints(j['daily']),
      models = [for (final m in objects(j['models'])) ModelUsage.fromJson(m)];

  final int days, tokens, requests;
  final List<int> daily;
  final List<ModelUsage> models;
}

List<int> _ints(Object? value) => value is List
    ? [for (final v in value) v is num ? v.toInt() : 0]
    : const [];
