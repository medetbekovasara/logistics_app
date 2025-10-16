import 'dart:async';

import '../../domain/entities/shift_state.dart';
import '../../domain/repositories/shift_repo.dart';

class InMemoryShiftRepo implements ShiftRepo {
  final _controller = StreamController<ShiftState>.broadcast();
  ShiftState _state;

  InMemoryShiftRepo([this._state = ShiftState.offShift]);

  @override
  Future<ShiftState> getState() async => _state;

  @override
  Future<void> setState(ShiftState state) async {
    if (_state == state) return;
    _state = state;
    if (!_controller.isClosed) {
      _controller.add(_state);
    }
  }

  @override
  Stream<ShiftState> watch() {
    return Stream.multi((controller) {
      controller.add(_state);
      final sub = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = () => sub.cancel();
    });
  }

  void dispose() {
    _controller.close();
  }
}
