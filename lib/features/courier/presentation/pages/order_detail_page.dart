import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';
import '../providers/order_provider.dart';
import 'package:intl/intl.dart';
import 'navigation_page.dart';

class OrderDetailPage extends StatefulWidget {
  final Order order;

  const OrderDetailPage({super.key, required this.order});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Заказ #${widget.order.id.substring(0, 8)}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 16),
            _buildPickupSection(),
            const SizedBox(height: 16),
            _buildDropoffSection(),
            const SizedBox(height: 16),
            _buildTimestampsSection(),
            if (widget.order.status == OrderStatus.delivered)
              ...[
                const SizedBox(height: 16),
                _buildDeliveredInfo(),
              ],
            if (widget.order.status == OrderStatus.failed)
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
              widget.order.status.displayName,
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
            _buildInfoRow('Адрес', widget.order.pickupAddress),
            _buildInfoRow(
              'Окно времени',
              '${_formatTime(widget.order.pickupWindowStart)} - ${_formatTime(widget.order.pickupWindowEnd)}',
            ),
            _buildInfoRow('Контакт', widget.order.pickupContact),
            if (widget.order.pickupNotes.isNotEmpty)
              _buildInfoRow('Заметки', widget.order.pickupNotes),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NavigationPage(
                        order: widget.order,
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
            _buildInfoRow('Адрес', widget.order.dropoffAddress),
            _buildInfoRow(
              'Окно времени',
              '${_formatTime(widget.order.dropoffWindowStart)} - ${_formatTime(widget.order.dropoffWindowEnd)}',
            ),
            _buildInfoRow('Контакт', widget.order.dropoffContact),
            if (widget.order.dropoffNotes.isNotEmpty)
              _buildInfoRow('Заметки входа', widget.order.dropoffNotes),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NavigationPage(
                        order: widget.order,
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
            if (widget.order.deliveredAt != null)
              _buildInfoRow(
                'Доставлено',
                DateFormat('dd.MM.yyyy HH:mm').format(widget.order.deliveredAt!),
              ),
            if (widget.order.deliveryPhotoUrl != null)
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
            if (widget.order.failureReason != null)
              _buildInfoRow('Причина', widget.order.failureReason!),
            if (widget.order.failureComment != null)
              _buildInfoRow('Комментарий', widget.order.failureComment!),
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
    if (widget.order.status == OrderStatus.delivered ||
        widget.order.status == OrderStatus.failed) {
      return null;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.order.status == OrderStatus.assigned ||
                widget.order.status == OrderStatus.onWayToPickup)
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
            if (widget.order.status == OrderStatus.pickedUp ||
                widget.order.status == OrderStatus.onWayToDropoff)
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
    // Опционально: сделать фото
    final photo = await _showPhotoDialog();

    if (!mounted) return;

    final provider = context.read<OrderProvider>();
    final success = await provider.markAsPickedUp(
      orderId: widget.order.id,
      photoUrl: photo,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заказ отмечен как забранный. Начинаем навигацию к доставке...')),
      );

      // Закрываем текущую страницу
      Navigator.pop(context);

      // Автоматически открываем навигацию к доставке
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NavigationPage(
            order: widget.order,
            isPickup: false,
          ),
        ),
      );
    } else if (provider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error!), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _handleDelivery() async {
    // Обязательно сделать фото
    final photo = await _takePhoto();

    if (!mounted) return;

    if (photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Требуется фото доставки')),
      );
      return;
    }

    final provider = context.read<OrderProvider>();
    final success = await provider.markAsDelivered(
      orderId: widget.order.id,
      photoUrl: photo,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заказ отмечен как доставленный')),
      );
      Navigator.pop(context);
    } else if (provider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error!), backgroundColor: Colors.red),
      );
    }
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
        final success = await provider.markAsFailed(
          orderId: widget.order.id,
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

  Future<String?> _showPhotoDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить фото?'),
        content: const Text('Хотите сделать фото упаковки?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Пропустить'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Сделать фото'),
          ),
        ],
      ),
    );

    if (result == true) {
      return await _takePhoto();
    }
    return null;
  }

  Future<String?> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        // TODO: Загрузить фото на сервер и вернуть URL
        return photo.path;
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
    }
    return null;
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
            _buildInfoRow('Создан', _formatDateTime(widget.order.createdAt)),
            _buildInfoRow('Обновлён', _formatDateTime(widget.order.updatedAt)),
            if (widget.order.pickedUpAt != null)
              _buildInfoRow('Забран', _formatDateTime(widget.order.pickedUpAt!)),
            if (widget.order.deliveredAt != null)
              _buildInfoRow('Доставлен', _formatDateTime(widget.order.deliveredAt!)),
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