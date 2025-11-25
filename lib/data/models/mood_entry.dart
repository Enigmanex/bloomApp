class MoodEntry {
  final int? id;
  final int? userId;
  final String mood;
  final String? note;
  final String date; // ISO8601

  MoodEntry({
    this.id,
    this.userId,
    required this.mood,
    this.note,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'mood': mood,
    'note': note,
    'date': date,
  };

  factory MoodEntry.fromMap(Map<String, dynamic> m) => MoodEntry(
    id: m['id'] as int?,
    userId: m['user_id'] as int?,
    mood: m['mood'] as String,
    note: m['note'] as String?,
    date: m['date'] as String,
  );
}
