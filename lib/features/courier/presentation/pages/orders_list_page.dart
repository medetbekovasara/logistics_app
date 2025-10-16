import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../providers/order_provider.dart';
import '../providers/courier_status_provider.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/shift_state.dart';
import '../../domain/repositories/shift_repo.dart';
import '../../domain/usecases/guarded_orders.dart';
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
  late final Stream<List<Order>> _guardedOrdersStream;
  late final Stream<ShiftState> _shiftStream;
  bool _streamsInitialized = false;
  bool _isStartingShift = false;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamsInitialized) return;

    final shiftRepo = context.read<ShiftRepo>();
    final orderProvider = context.read<OrderProvider>();

    _guardedOrdersStream = guardedOrders(
      orderProvider.ordersStream,
      shiftRepo,
      initialOrders: orderProvider.activeOrders,
    );
    _shiftStream = shiftRepo.watch();
    _streamsInitialized = true;
  }

  Future<void> _loadOrders() async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    if (user != null) {
      await context.read<OrderProvider>().loadOrders(user.id);
    }
  }

  Future<void> _onStartShiftPressed() async {
    if (_isStartingShift) return;

    setState(() {
      _isStartingShift = true;
    });

    final statusProvider = context.read<CourierStatusProvider>();

    try {
      await statusProvider.startShift();
      await _loadOrders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Не удалось начать смену: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStartingShift = false;
        });
      }
    }
  }

  Future<void> _scanPackageQR() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _QRScannerPage(),
      ),
    );

    if (result != null && result is String) {
      final trackingNumber = result;

      // Получаем ID текущего курьера
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;

      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ошибка: пользователь не авторизован'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      try {
        // Ищем заказ через OrderProvider
        final orderProvider = context.read<OrderProvider>();
        await orderProvider.addOrderByQR(trackingNumber, user.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Заказ $trackingNumber найден и активирован'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Ошибка поиска заказа';

          // Парсим сообщение об ошибке
          final errorString = e.toString().toLowerCase();
          if (errorString.contains('не найден') || errorString.contains('404')) {
            errorMessage = 'Заказ с номером $trackingNumber не найден в системе';
          } else if (errorString.contains('network') || errorString.contains('connection')) {
            errorMessage = 'Ошибка подключения к серверу';
          }

          debugPrint('QR scan error: $e');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  Widget _buildOrdersContent() {
    return StreamBuilder<ShiftState>(
      stream: _shiftStream,
      initialData: ShiftState.offShift,
      builder: (context, shiftSnapshot) {
        final shiftState = shiftSnapshot.data ?? ShiftState.offShift;

        if (shiftState.isOffShift) {
          return _buildShiftPlaceholder();
        }

        return Consumer<OrderProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final error = provider.error;
            if (error != null) {
              return _buildErrorView(error);
            }

            return StreamBuilder<List<Order>>(
              stream: _guardedOrdersStream,
              initialData: provider.activeOrders,
              builder: (context, ordersSnapshot) {
                final orders = ordersSnapshot.data ?? const <Order>[];

                if (orders.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _loadOrders,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 32,
                      ),
                      children: const [
                        SizedBox(height: 80),
                        Center(child: Text('Нет активных заказов')),
                      ],
                    ),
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
          },
        );
      },
    );
  }

  Widget _buildShiftPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.pause_circle_outline,
              size: 72,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Начните смену',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Чтобы увидеть доступные заказы, начните рабочую смену.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isStartingShift ? null : _onStartShiftPressed,
                child: _isStartingShift
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Начать смену'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            message,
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

  @override
  Widget build(BuildContext context) {
    // Если используется как вкладка, не показываем AppBar
    if (widget.isTab) {
      return Scaffold(
        body: _buildOrdersContent(),
        floatingActionButton: FloatingActionButton(
          onPressed: _scanPackageQR,
          tooltip: 'Сканировать QR посылки',
          child: const Icon(Icons.qr_code_scanner),
        ),
      );
    }

    // Полная страница с AppBar (для standalone использования)
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заказы'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: _scanPackageQR,
            tooltip: 'Сканировать QR посылки',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadOrders,
          ),
        ],
      ),
      body: _buildOrdersContent(),
      floatingActionButton: FloatingActionButton(
        onPressed: _scanPackageQR,
        tooltip: 'Сканировать QR посылки',
        child: const Icon(Icons.qr_code_scanner),
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    final bool isLocked = order.status == OrderStatus.assigned;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: isLocked ? 0.6 : 1.0,
        child: Stack(
          children: [
            InkWell(
              onTap: isLocked ? null : () {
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
                        Expanded(
                          child: Text(
                            'Заказ #${order.id}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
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
                    if (isLocked) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.lock_outline, size: 18, color: Colors.orange.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Отсканируйте QR-код на посылке для активации',
                                style: TextStyle(
                                  color: Colors.orange.shade900,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _scanOrderQR(order),
                          icon: const Icon(Icons.qr_code_scanner, size: 20),
                          label: const Text('Сканировать QR-код'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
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
            if (isLocked)
              Positioned.fill(
                child: Container(
                  color: Colors.grey.withOpacity(0.1),
                ),
              ),
          ],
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

  Future<void> _scanOrderQR(Order order) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => _QRScannerPage(),
      ),
    );

    if (result != null && mounted) {
      // Показываем индикатор загрузки
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      try {
        final orderProvider = context.read<OrderProvider>();
        final activatedOrder = await orderProvider.activateOrderByQR(result);

        if (mounted) {
          Navigator.pop(context); // Закрываем индикатор загрузки

          if (activatedOrder != null) {
            // Показываем модальное окно с информацией о заказе
            await _showOrderActivatedDialog(activatedOrder);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Не удалось активировать заказ. Проверьте QR-код.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Закрываем индикатор загрузки
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Ошибка: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _showOrderActivatedDialog(Order order) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text('Заказ активирован!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Заказ #${order.id}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Адрес доставки:', order.dropoffAddress),
            const SizedBox(height: 8),
            _buildInfoRow('Контакт:', order.dropoffContact),
            const SizedBox(height: 8),
            _buildInfoRow(
              'Время:',
              '${_formatTime(order.dropoffWindowStart)} - ${_formatTime(order.dropoffWindowEnd)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => OrderDetailPage(order: order),
                ),
              );
            },
            icon: const Icon(Icons.route),
            label: const Text('Построить маршрут'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }
}

class _QRScannerPage extends StatefulWidget {
  @override
  State<_QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<_QRScannerPage> {
  bool _isScanning = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сканировать QR-код'),
        backgroundColor: Colors.black,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (!_isScanning) return;

              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final String? code = barcode.rawValue;
                if (code != null && code.isNotEmpty) {
                  setState(() {
                    _isScanning = false;
                  });
                  Navigator.pop(context, code);
                  break;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Наведите камеру на QR-код посылки',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
