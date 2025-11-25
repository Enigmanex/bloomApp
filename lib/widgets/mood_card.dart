import 'package:flutter/material.dart';

class MoodCard extends StatelessWidget {
  final String date;
  final String mood;
  final String emoji;

  const MoodCard({super.key, required this.date, required this.mood, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Text(emoji, style: const TextStyle(fontSize: 24)),
        title: Text(mood),
        subtitle: Text(date),
      ),
    );
  }
}
