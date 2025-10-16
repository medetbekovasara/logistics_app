enum ScanAction {
  pickUp,
  deliver,
}

extension ScanActionX on ScanAction {
  String get apiValue {
    switch (this) {
      case ScanAction.pickUp:
        return 'pick_up';
      case ScanAction.deliver:
        return 'deliver';
    }
  }

  String get ctaText {
    switch (this) {
      case ScanAction.pickUp:
        return 'Забрать';
      case ScanAction.deliver:
        return 'Доставить';
    }
  }
}
