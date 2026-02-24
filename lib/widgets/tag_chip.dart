import 'package:flutter/material.dart';
import '../models/tag.dart';

class TagChip extends StatelessWidget {
  final Tag tag;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;

  const TagChip({
    super.key,
    required this.tag,
    this.selected = false,
    this.onTap,
    this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text(
          tag.name,
          style: TextStyle(
            color: selected ? Colors.white : tag.color,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: selected ? tag.color : tag.color.withOpacity(0.12),
        side: BorderSide(color: tag.color, width: 1.2),
        deleteIcon: onDeleted != null
            ? Icon(Icons.close, size: 16, color: selected ? Colors.white : tag.color)
            : null,
        onDeleted: onDeleted,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}
