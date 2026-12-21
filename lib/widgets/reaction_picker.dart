import 'package:flutter/material.dart';

class ReactionPicker extends StatelessWidget {
  final void Function(String emoji) onSelect;

  const ReactionPicker({super.key, required this.onSelect});

  static const List<String> emojis = ['❤️', '😂', '👍', '😮', '😢'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(28),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: emojis.map((emoji) {
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSelect(emoji),
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
