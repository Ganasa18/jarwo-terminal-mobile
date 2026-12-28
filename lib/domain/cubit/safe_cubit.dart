import 'package:bloc/bloc.dart';

/// A cubit whose late answers are dropped once it is closed: requests to the
/// PC often finish after their screen is gone.
abstract class SafeCubit<State> extends Cubit<State> {
  SafeCubit(super.initialState);

  @override
  void emit(State state) {
    if (!isClosed) super.emit(state);
  }
}
