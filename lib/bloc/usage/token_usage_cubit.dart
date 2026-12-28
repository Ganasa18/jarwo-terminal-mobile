import 'dart:async';

import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/usage/token_report.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

/// Tokens per model over [days] days; 0 is everything logged.
class TokenUsageCubit extends LoadCubit<TokenReport> {
  TokenUsageCubit(this._pc);

  final PcClient _pc;
  int days = 30;

  void period(int next) {
    days = next;
    unawaited(load());
  }

  @override
  Future<TokenReport> fetch() async => TokenReport.fromJson(
    await _pc.request('tokens', {'days': days}, const Duration(minutes: 1)),
  );
}
