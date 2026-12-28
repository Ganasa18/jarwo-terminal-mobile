import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

/// One changed file's diff against the last commit, as the PC sends it.
class FileDiffCubit extends LoadCubit<Json> {
  FileDiffCubit(this._pc, {required this.session, required this.path});

  final PcClient _pc;
  final String session, path;

  @override
  Future<Json> fetch() =>
      _pc.request('file_diff', {'id': session, 'path': path});
}
