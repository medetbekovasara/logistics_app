import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../features/courier/domain/entities/order_status.dart';

class StatusBadge extends StatelessWidget {
  final OrderStatus status;
  final bool isSmall;

  const StatusBadge({
    super.key,
    required this.status,
    this.isSmall = false,
  });

  Color _getBackgroundColor() {
    switch (status) {
      case OrderStatus.assigned:
        return const Color(0xFFFEF3C7);
      case OrderStatus.onWayToPickup:
        return const Color(0xFFDBEAFE);
      case OrderStatus.pickedUp:
        return const Color(0xFFE0E7FF);
      case OrderStatus.onWayToDropoff:
        return const Color(0xFFE0E7FF);
      case OrderStatus.delivered:
        return AppTheme.primaryLight;
      case OrderStatus.failed:
        return const Color(0xFFFEE2E2);
    }
  }

  Color _getTextColor() {
    switch (status) {
      case OrderStatus.assigned:
        return const Color(0xFF92400E);
      case OrderStatus.onWayToPickup:
        return const Color(0xFF1E40AF);
      case OrderStatus.pickedUp:
        return const Color(0xFF4338CA);
      case OrderStatus.onWayToDropoff:
        return const Color(0xFF4338CA);
      case OrderStatus.delivered:
        return const Color(0xFF065F46);
      case OrderStatus.failed:
        return const Color(0xFF991B1B);
    }
  }

  String _getStatusText() {
    return status.displayName;
  }

  IconData _getIcon() {
    switch (status) {
      case OrderStatus.assigned:
        return Icons.schedule;
      case OrderStatus.onWayToPickup:
        return Icons.directions_walk;
      case OrderStatus.pickedUp:
        return Icons.inventory_2_outlined;
      case OrderStatus.onWayToDropoff:
        return Icons.local_shipping_outlined;
      case OrderStatus.delivered:
        return Icons.check_circle;
      case OrderStatus.failed:
        return Icons.cancel_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppTheme.spacing8 : AppTheme.spacing12,
        vertical: isSmall ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(isSmall ? 8 : 12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getIcon(),
            size: isSmall ? 14 : 16,
            color: _getTextColor(),
          ),
          SizedBox(width: isSmall ? 4 : 6),
          Text(
            _getStatusText(),
            style: TextStyle(
              fontSize: isSmall ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: _getTextColor(),
            ),
          ),
        ],
      ),
    );
  }
}
