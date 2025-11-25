class Suggestion {
  final int? id;
  final String category; // 'sad', 'stressed', 'emergency', 'general'
  final String text;     // نص الاقتراح
  final String targetMood; // 'Sad', 'Stressed', 'EMERGENCY', etc.

  Suggestion({
    this.id,
    required this.category,
    required this.text,
    required this.targetMood,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'category': category,
    'text': text,
    'target_mood': targetMood,
  };

  factory Suggestion.fromMap(Map<String, dynamic> m) => Suggestion(
    id: m['id'] as int?,
    category: m['category'] as String,
    text: m['text'] as String,
    targetMood: m['target_mood'] as String,
  );
}
