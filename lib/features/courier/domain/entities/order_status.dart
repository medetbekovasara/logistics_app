enum OrderStatus {
  assigned('Назначен'),
  onWayToPickup('В пути к пикапу'),
  pickedUp('Забран'),
  onWayToDropoff('В пути к получателю'),
  delivered('Доставлен'),
  failed('Неуспешно');

  final String displayName;
  const OrderStatus(this.displayName);
}