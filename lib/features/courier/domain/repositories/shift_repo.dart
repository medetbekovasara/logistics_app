import '../entities/shift_state.dart';

abstract class ShiftRepo {
  Future<ShiftState> getState();
  Future<void> setState(ShiftState state);
  Stream<ShiftState> watch();
}
