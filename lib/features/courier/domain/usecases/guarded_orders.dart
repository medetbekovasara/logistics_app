import 'dart:async';

import '../entities/order.dart';
import '../entities/shift_state.dart';
import '../repositories/shift_repo.dart';

Stream<List<Order>> guardedOrders(
  Stream<List<Order>> source,
  ShiftRepo shiftRepo, {
  List<Order> initialOrders = const <Order>[],
}) {
  late StreamController<List<Order>> controller;
  StreamSubscription<List<Order>>? ordersSubscription;
  StreamSubscription<ShiftState>? shiftSubscription;

  var currentShift = ShiftState.offShift;
  var latestOrders = List<Order>.unmodifiable(initialOrders);

  void emit() {
    if (controller.isClosed) return;
    if (currentShift.isOffShift) {
      controller.add(const <Order>[]);
    } else {
      controller.add(latestOrders);
    }
  }

  controller = StreamController<List<Order>>(
    onListen: () async {
      currentShift = await shiftRepo.getState();
      emit();

      ordersSubscription = source.listen(
        (orders) {
          latestOrders = List<Order>.unmodifiable(orders);
          emit();
        },
        onError: controller.addError,
        onDone: () async {
          await shiftSubscription?.cancel();
          await controller.close();
        },
      );

      shiftSubscription = shiftRepo.watch().listen(
        (state) {
          currentShift = state;
          emit();
        },
        onError: controller.addError,
      );
    },
    onCancel: () async {
      await ordersSubscription?.cancel();
      await shiftSubscription?.cancel();
    },
  );

  return controller.stream.asBroadcastStream();
}
