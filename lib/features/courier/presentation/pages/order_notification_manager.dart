import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../widgets/order_notification_dialog.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/order.dart';

/// Менеджер уведомлений о новых заказах
class OrderNotificationManager extends StatefulWidget {
  final Widget child;

  const OrderNotificationManager({
    super.key,
    required this.child,
  });

  @override
  State<OrderNotificationManager> createState() => _OrderNotificationManagerState();
}

class _OrderNotificationManagerState extends State<OrderNotificationManager> {
  Timer? _checkTimer;

  @override
  void initState() {
    super.initState();
    _startChecking();
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    super.dispose();
  }

  void _startChecking() {
    // Проверяем новые заказы каждые 10 секунд
    _checkTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _checkForNewOrders();
    });

    // Устанавливаем callback для показа уведомления
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final orderProvider = context.read<OrderProvider>();
        orderProvider.onNewOrderAssigned = _showOrderNotification;
      }
    });
  }

  Future<void> _checkForNewOrders() async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final orderProvider = context.read<OrderProvider>();
    final user = authProvider.currentUser;

    if (user != null && user.role == UserRole.courier) {
      await orderProvider.checkForNewOrders(user.id);
    }
  }

  void _showOrderNotification(Order order) {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final orderProvider = context.read<OrderProvider>();
    final user = authProvider.currentUser;

    if (user == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => OrderNotificationDialog(
        order: order,
        onAccept: () async {
          Navigator.of(context).pop();

          final success = await orderProvider.acceptOrder(order.id, user.id);

          if (mounted && context.mounted) {
            if (success) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Заказ принят'),
                  backgroundColor: Colors.green,
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ошибка при принятии заказа'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
        onReject: () async {
          Navigator.of(context).pop();

          // Показываем диалог для ввода причины отказа
          final reason = await showDialog<String>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Причина отказа'),
              content: TextField(
                decoration: const InputDecoration(
                  hintText: 'Укажите причину (необязательно)',
                ),
                onSubmitted: (value) => Navigator.of(context).pop(value),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(''),
                  child: const Text('Отклонить'),
                ),
              ],
            ),
          );

          if (reason != null && mounted) {
            final success = await orderProvider.rejectOrder(
              order.id,
              user.id,
              reason: reason.isEmpty ? null : reason,
            );

            if (mounted && context.mounted) {
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Заказ отклонен'),
                    backgroundColor: Colors.orange,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ошибка при отклонении заказа'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
