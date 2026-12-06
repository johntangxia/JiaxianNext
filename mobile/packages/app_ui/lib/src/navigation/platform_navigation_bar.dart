import 'package:flutter/material.dart';

import '../glass_card.dart';
import 'navigation_item_spec.dart';

class PlatformNavigationBar extends StatelessWidget {
  PlatformNavigationBar({
    super.key,
    required List<NavigationItemSpec> items,
    required this.selectedId,
    required this.collapsed,
    required this.onSelect,
    required this.activeColor,
    required this.inactiveColor,
  }) : items = List.unmodifiable(items) {
    final ids = items.map((item) => item.id).toSet();
    if (items.length < 2 ||
        items.length > 5 ||
        ids.length != items.length ||
        ids.any((id) => id.isEmpty) ||
        !ids.contains(selectedId)) {
      throw ArgumentError(
        'Expected 2–5 unique navigation IDs and an existing selectedId',
      );
    }
  }
  final List<NavigationItemSpec> items;
  final String selectedId;
  final bool collapsed;
  final ValueChanged<String> onSelect;
  final Color activeColor, inactiveColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: GlassCard(
      radius: 50,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [for (final item in items) Expanded(child: _item(item))],
      ),
    ),
  );
  Widget _item(NavigationItemSpec item) {
    final selected = selectedId == item.id;
    final color = selected ? activeColor : inactiveColor;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        key: Key('tab.${item.id}'),
        borderRadius: BorderRadius.circular(24),
        onTap: () => onSelect(item.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          constraints: BoxConstraints(minHeight: collapsed ? 44 : 64),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 1),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: .75)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              item.iconBuilder(selected),
              if (!collapsed)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
