import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/order.dart';
import '../../domain/entities/scan_action.dart';
import '../../domain/entities/shift_state.dart';
import '../../domain/repositories/shift_repo.dart';
import '../providers/order_provider.dart';

class ScanScreen extends StatefulWidget {
  final ScanAction action;

  const ScanScreen({
    super.key,
    required this.action,
  });

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
    formats: const <BarcodeFormat>[
      BarcodeFormat.qrCode,
      BarcodeFormat.code128,
      BarcodeFormat.ean13,
    ],
  );
  final ImagePicker _picker = ImagePicker();

  Order? _scannedOrder;
  String? _lastScannedCode;
  String? _scanError;
  bool _isProcessing = false;
  bool _cameraReady = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guardShiftState();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _guardShiftState() async {
    final shiftRepo = context.read<ShiftRepo>();
    final shiftState = await shiftRepo.getState();

    if (!mounted) return;

    if (shiftState.isOffShift) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Начните смену'),
          content: const Text(
            'Сканирование доступно только во время активной смены. '
            'Перейдите на главный экран и начните смену.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Понятно'),
            ),
          ],
        ),
      );
      if (mounted) {
        Navigator.pop(context);
      }
      return;
    }

    setState(() {
      _cameraReady = true;
    });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!mounted || _isProcessing) return;

    final value = capture.barcodes
        .map((code) => code.rawValue)
        .firstWhere(
          (raw) => raw != null && raw.isNotEmpty,
          orElse: () => null,
        );
    if (value == null || value.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _scanError = null;
    });

    final orderProvider = context.read<OrderProvider>();
    _lastScannedCode = value;
    await _controller.stop();
    final order = await orderProvider.verifyScan(value, widget.action);

    if (!mounted) return;

    if (order == null) {
      setState(() {
        _scanError = 'Заказ не найден или не назначен вам';
        _scannedOrder = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Заказ не найден или не назначен вам'),
          backgroundColor: Colors.red,
        ),
      );
      await _controller.start();
    } else {
      setState(() {
        _scannedOrder = order;
      });
    }

    setState(() {
      _isProcessing = false;
    });
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    final torchState = _controller.value.torchState;
    if (!mounted) return;
    setState(() {
      _torchOn = torchState == TorchState.on;
    });
  }

  Future<void> _resetScanner() async {
    setState(() {
      _scannedOrder = null;
      _scanError = null;
      _lastScannedCode = null;
    });
    await _controller.start();
  }

  Future<void> _handleAction() async {
    final order = _scannedOrder;
    if (order == null) return;

    final provider = context.read<OrderProvider>();
    bool success = false;

    switch (widget.action) {
      case ScanAction.pickUp:
        success = await provider.markAsPickedUp(
          orderId: order.id,
          barcode: _lastScannedCode,
        );
        break;
      case ScanAction.deliver:
        final photoPath = await _takeDeliveryPhoto();
        if (photoPath == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Требуется фото доставки'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        success = await provider.markAsDelivered(
          orderId: order.id,
          photoUrl: photoPath,
        );
        break;
    }

    if (!mounted) return;

    if (success) {
      final updatedOrder = provider.orders.firstWhere(
        (o) => o.id == order.id,
        orElse: () => order,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.action == ScanAction.pickUp
                ? 'Заказ отмечен как забранный'
                : 'Заказ отмечен как доставленный',
          ),
        ),
      );
      Navigator.pop(context, updatedOrder);
    } else {
      final error = provider.error;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String?> _takeDeliveryPhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      return photo?.path;
    } catch (e) {
      debugPrint('Error taking delivery photo: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.action == ScanAction.pickUp ? 'Сканирование для забора' : 'Сканирование для доставки',
        ),
        actions: [
          TextButton.icon(
            onPressed: _toggleTorch,
            icon: Icon(
              _torchOn ? Icons.flash_off : Icons.flash_on,
              color: Colors.white,
            ),
            label: Text(
              _torchOn ? 'Выключить' : 'Включить',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (_cameraReady)
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                  )
                else
                  const Center(child: CircularProgressIndicator()),
                if (_cameraReady)
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.8),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 12,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_scanError != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.redAccent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _scanError!,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              TextButton(
                                onPressed: _resetScanner,
                                child: const Text('Повторить'),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _toggleTorch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(_torchOn ? 'Выключить фонарик' : 'Включить фонарик'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_scannedOrder != null) _ScannedOrderCard(order: _scannedOrder!, action: widget.action, onAction: _handleAction, onRescan: _resetScanner),
        ],
      ),
    );
  }
}

class _ScannedOrderCard extends StatelessWidget {
  final Order order;
  final ScanAction action;
  final FutureOr<void> Function() onAction;
  final FutureOr<void> Function() onRescan;

  const _ScannedOrderCard({
    required this.order,
    required this.action,
    required this.onAction,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 34),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Заказ #${order.id}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoRow(
            icon: Icons.store,
            title: 'Пикап',
            value: order.pickupAddress,
          ),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.location_on,
            title: 'Доставка',
            value: order.dropoffAddress,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: action == ScanAction.pickUp ? Colors.blue : Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              action.ctaText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRescan,
            child: const Text('Сканировать снова'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}
