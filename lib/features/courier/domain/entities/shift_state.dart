enum ShiftState {
  offShift,
  onShift,
}

extension ShiftStateX on ShiftState {
  bool get isOnShift => this == ShiftState.onShift;
  bool get isOffShift => this == ShiftState.offShift;
}
