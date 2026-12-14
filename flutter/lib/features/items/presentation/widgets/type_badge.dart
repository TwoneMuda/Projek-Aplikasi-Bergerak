import 'package:flutter/material.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';

class TypeBadge extends StatelessWidget {
  const TypeBadge({super.key, required this.type});

  final ItemType type;

  @override
  Widget build(BuildContext context) {
    final color = type.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            type.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
