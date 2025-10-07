import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'order_detail_page.dart';
import 'package:intl/intl.dart';

class OrdersListPage extends StatefulWidget {
  final bool isTab;
  const OrdersListPage({super.key, this.isTab = false});

  @override
  State<OrdersListPage> createState() => _OrdersListPageState();
}

class _OrdersListPageState extends State<OrdersListPage> {
  @override
  void initState() {
    super.initState();
    // Загружаем заказы после построения виджета только если isTab
    if (!widget.isTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadOrders();
      });
    }
  }

  Future<void> _loadOrders() async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    if (user != null) {
      await context.read<OrderProvider>().loadOrders(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Если используется как вкладка, не показываем AppBar
    if (widget.isTab) {
      return Consumer<OrderProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider.error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadOrders,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }

          final orders = provider.activeOrders;

          if (orders.isEmpty) {
            return const Center(
              child: Text('Нет активных заказов'),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadOrders,
            child: ListView.builder(
              itemCount: orders.length,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) {
                final order = orders[index];
                return _buildOrderCard(order);
              },
            ),
          );
        },
      );
    }

    // Полная страница с AppBar (для standalone использования)
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заказы'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadOrders,
          ),
        ],
      ),
      body: Consumer<OrderProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider.error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadOrders,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }

          final orders = provider.activeOrders;

          if (orders.isEmpty) {
            return const Center(
              child: Text('Нет активных заказов'),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadOrders,
            child: ListView.builder(
              itemCount: orders.length,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) {
                final order = orders[index];
                return _buildOrderCard(order);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailPage(order: order),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Заказ #${order.id.substring(0, 8)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  _buildStatusChip(order),
                ],
              ),
              const SizedBox(height: 12),
              _buildAddressRow(
                icon: Icons.store,
                label: 'Пикап',
                address: order.pickupAddress,
                timeWindow:
                    '${_formatTime(order.pickupWindowStart)} - ${_formatTime(order.pickupWindowEnd)}',
              ),
              const SizedBox(height: 8),
              _buildAddressRow(
                icon: Icons.location_on,
                label: 'Доставка',
                address: order.dropoffAddress,
                timeWindow:
                    '${_formatTime(order.dropoffWindowStart)} - ${_formatTime(order.dropoffWindowEnd)}',
              ),
              if (!order.isSynced) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.sync, size: 16, color: Colors.orange.shade700),
                    const SizedBox(width: 4),
                    Text(
                      'Ожидает синхронизации',
                      style: TextStyle(
                        color: Colors.orange.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressRow({
    required IconData icon,
    required String label,
    required String address,
    required String timeWindow,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                address,
                style: const TextStyle(fontSize: 14),
              ),
              Text(
                timeWindow,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(Order order) {
    Color color;
    switch (order.status) {
      case OrderStatus.assigned:
        color = Colors.blue;
        break;
      case OrderStatus.onWayToPickup:
        color = Colors.orange;
        break;
      case OrderStatus.pickedUp:
        color = Colors.purple;
        break;
      case OrderStatus.onWayToDropoff:
        color = Colors.amber;
        break;
      case OrderStatus.delivered:
        color = Colors.green;
        break;
      case OrderStatus.failed:
        color = Colors.red;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        order.status.displayName,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }
}