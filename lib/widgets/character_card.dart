import 'package:flutter/material.dart';

class CharacterCard extends StatelessWidget {
  final String? name;
  final String? message;
  final bool isSelected;
  final bool isUser;

  const CharacterCard({
    super.key,
    this.name,
    this.message,
    this.isSelected = false,
    this.isUser = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUser ? Colors.blue[100] : Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
        border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
      ),
      child: Text(name ?? message ?? '', style: const TextStyle(fontSize: 16)),
    );
  }
}
