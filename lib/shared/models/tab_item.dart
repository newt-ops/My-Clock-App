import 'package:flutter/widgets.dart';

class TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const TabItem({
    required this.icon,
    IconData? activeIcon,
    required this.label,
  }) : activeIcon = activeIcon ?? icon;
}
