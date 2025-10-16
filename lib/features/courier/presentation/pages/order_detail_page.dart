import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/scan_action.dart';
import '../providers/order_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'package:intl/intl.dart';
import 'navigation_page.dart';
import 'scan_screen.dart';

class OrderDetailPage extends StatefulWidget {
  final Order order;

  const OrderDetailPage({super.key, required this.order});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Order _order;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    _order = provider.orders.firstWhere(
      (o) => o.id == _order.id,
      orElse: () => _order,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Заказ #${_order.id}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 16),
            _buildDropoffSection(),
            const SizedBox(height: 16),
            _buildTimestampsSection(),
            if (_order.status == OrderStatus.delivered)
              ...[
                const SizedBox(height: 16),
                _buildDeliveredInfo(),
              ],
            if (_order.status == OrderStatus.failed)
              ...[
                const SizedBox(height: 16),
                _buildFailedInfo(),
              ],
          ],
        ),
      ),
      bottomNavigationBar: _buildActionButtons(),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Статус',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _order.status.displayName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPickupSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.store, color: Colors.blue),
                const SizedBox(width: 8),
                const Text(
                  'Пикап',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow('Адрес', _order.pickupAddress),
            _buildInfoRow(
              'Окно времени',
              '${_formatTime(_order.pickupWindowStart)} - ${_formatTime(_order.pickupWindowEnd)}',
            ),
            _buildInfoRow('Контакт', _order.pickupContact),
            if (_order.pickupNotes.isNotEmpty)
              _buildInfoRow('Заметки', _order.pickupNotes),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NavigationPage(
                        order: _order,
                        isPickup: true,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.navigation),
                label: const Text('Начать навигацию к забору'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropoffSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.green),
                const SizedBox(width: 8),
                const Text(
                  'Доставка',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            // Адрес доставки
            _buildInfoRow('Адрес доставки', _order.dropoffAddress),
            const SizedBox(height: 8),

            // Номер телефона получателя
            if (_order.recipientPhone != null && _order.recipientPhone!.isNotEmpty)
              _buildInfoRow('Номер телефона', _order.recipientPhone!)
            else if (_order.dropoffContact.isNotEmpty)
              _buildInfoRow('Номер телефона', _order.dropoffContact),
            const SizedBox(height: 8),

            // Имя получателя
            if (_order.recipientName != null && _order.recipientName!.isNotEmpty)
              _buildInfoRow('Имя получателя', _order.recipientName!)
            else if (_order.dropoffContact.isNotEmpty)
              _buildInfoRow('Имя получателя', _order.dropoffContact),
            const SizedBox(height: 8),

            // Поставщик товара (от кого)
            if (_order.deliveryNotes != null && _order.deliveryNotes!.isNotEmpty)
              _buildInfoRow('Поставщик товара', _order.deliveryNotes!)
            else if (_order.dropoffNotes.isNotEmpty)
              _buildInfoRow('Поставщик товара', _order.dropoffNotes),

            // Дополнительная информация о посылке
            if (_order.packageDescription != null && _order.packageDescription!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow('Описание посылки', _order.packageDescription!),
            ],
            if (_order.weight != null) ...[
              const SizedBox(height: 8),
              _buildInfoRow('Вес', '${_order.weight} кг'),
            ],
            if (_order.dimensions != null && _order.dimensions!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow('Размеры', _order.dimensions!),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NavigationPage(
                        order: _order,
                        isPickup: false,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.navigation),
                label: const Text('Начать навигацию к доставке'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveredInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Информация о доставке',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 24),
            if (_order.deliveredAt != null)
              _buildInfoRow(
                'Доставлено',
                DateFormat('dd.MM.yyyy HH:mm').format(_order.deliveredAt!),
              ),
            if (_order.deliveryPhotoUrl != null)
              _buildInfoRow('Фото', 'Прикреплено'),
          ],
        ),
      ),
    );
  }

  Widget _buildFailedInfo() {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Неуспешная доставка',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const Divider(height: 24),
            if (_order.failureReason != null)
              _buildInfoRow('Причина', _order.failureReason!),
            if (_order.failureComment != null)
              _buildInfoRow('Комментарий', _order.failureComment!),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget? _buildActionButtons() {
    if (_order.status == OrderStatus.delivered || _order.status == OrderStatus.failed) {
      return null;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_order.status == OrderStatus.assigned || _order.status == OrderStatus.onWayToPickup)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _handlePickup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Забрал',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            if (_order.status == OrderStatus.pickedUp || _order.status == OrderStatus.onWayToDropoff)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _handleDelivery,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Доставил',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: _handleFailure,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                child: const Text('Неуспешно'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePickup() async {
    final updatedOrder = await Navigator.of(context).push<Order?>(
      MaterialPageRoute(
        builder: (context) => const ScanScreen(action: ScanAction.pickUp),
      ),
    );

    if (!mounted || updatedOrder == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NavigationPage(
          order: updatedOrder,
          isPickup: false,
        ),
      ),
    );
  }

  Future<void> _handleDelivery() async {
    await Navigator.of(context).push<Order?>(
      MaterialPageRoute(
        builder: (context) => const ScanScreen(action: ScanAction.deliver),
      ),
    );
  }

  Future<void> _handleFailure() async {
    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (context) => _FailureDialog(),
    );

    if (result != null && mounted) {
      // Подтверждение отмены
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Подтверждение отмены'),
          content: Text(
            'Вы действительно хотите отметить заказ как неуспешный?\n\n'
            'Причина: ${result['reason']}\n'
            'Комментарий: ${result['comment'] ?? 'Не указан'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Подтвердить'),
            ),
          ],
        ),
      );

      if (confirmed == true && mounted) {
        final provider = context.read<OrderProvider>();
        final authProvider = context.read<AuthProvider>();
        final courierId = authProvider.currentUser?.id ?? '';

        final success = await provider.markAsFailed(
          orderId: _order.id,
          courierId: courierId,
          reason: result['reason']!,
          comment: result['comment'],
          photoUrl: result['photo'],
        );

        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✓ Заказ отменен и отмечен как неуспешный'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
          Navigator.pop(context);
        }
      }
    }
  }

  String _formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('dd.MM.yyyy HH:mm').format(dateTime);
  }

  Widget _buildTimestampsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.access_time, color: Colors.grey),
                const SizedBox(width: 8),
                const Text(
                  'Временные метки',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow('Создан', _formatDateTime(_order.createdAt)),
            _buildInfoRow('Обновлён', _formatDateTime(_order.updatedAt)),
            if (_order.pickedUpAt != null)
              _buildInfoRow('Забран', _formatDateTime(_order.pickedUpAt!)),
            if (_order.deliveredAt != null)
              _buildInfoRow('Доставлен', _formatDateTime(_order.deliveredAt!)),
          ],
        ),
      ),
    );
  }
}

class _FailureDialog extends StatefulWidget {
  @override
  State<_FailureDialog> createState() => _FailureDialogState();
}

class _FailureDialogState extends State<_FailureDialog> {
  String? _selectedReason;
  final _commentController = TextEditingController();
  String? _photoPath;

  final List<String> _reasons = [
    'Закрыто',
    'Нет груза',
    'Получатель не отвечает',
    'Неверный адрес',
    'Отказ от получения',
    'Другое',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Причина неуспешной доставки'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedReason,
              hint: const Text('Выберите причину'),
              items: _reasons.map((reason) {
                return DropdownMenuItem(
                  value: reason,
                  child: Text(reason),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedReason = value;
                });
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _commentController,
              decoration: const InputDecoration(
                labelText: 'Комментарий *',
                hintText: 'Обязательно опишите причину отмены',
                border: OutlineInputBorder(),
                errorText: null,
              ),
              maxLines: 3,
              onChanged: (value) {
                setState(() {});
              },
            ),
            const SizedBox(height: 8),
            Text(
              '* Комментарий обязателен для заполнения',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const SizedBox(height: 16),
            if (_photoPath == null)
              TextButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Добавить фото'),
              )
            else
              Text('Фото добавлено: ${_photoPath!.split('/').last}'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: (_selectedReason == null || _commentController.text.trim().isEmpty)
              ? null
              : () {
                  Navigator.pop(context, {
                    'reason': _selectedReason!,
                    'comment': _commentController.text.trim(),
                    'photo': _photoPath,
                  });
                },
          child: const Text('Подтвердить'),
        ),
      ],
    );
  }

  Future<void> _takePhoto() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _photoPath = photo.path;
        });
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
    }
  }
}
