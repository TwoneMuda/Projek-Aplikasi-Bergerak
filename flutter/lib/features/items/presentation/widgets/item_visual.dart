import 'package:flutter/material.dart';
import 'package:laporin/features/items/domain/item.dart';
import 'package:laporin/features/items/presentation/item_style.dart';

class ItemVisual extends StatelessWidget {
  const ItemVisual({
    super.key,
    required this.item,
    this.size,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.iconSize,
  });

  final Item item;
  final double? size;
  final BorderRadius borderRadius;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final color = item.type.color;

    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          item.category.kind.icon,
          size: iconSize ?? (size == null ? 88 : size! * 0.4),
          color: color,
        ),
      ),
    );

    final imageUrl = item.imageUrl;
    final content = imageUrl == null
        ? placeholder
        : Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => placeholder,
          );

    final visual = ClipRRect(
      borderRadius: borderRadius,
      child: content,
    );

    if (size == null) {
      return visual;
    }
    return SizedBox(width: size, height: size, child: visual);
  }
}
