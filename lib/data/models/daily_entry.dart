class DailyEntry {
  final int? id;
  final int userId;
  final String date;          // 'YYYY-MM-DD'
  final String? moodSummary;
  final String? notesSummary;
  final String? createdAt;

  DailyEntry({
    this.id,
    required this.userId,
    required this.date,
    this.moodSummary,
    this.notesSummary,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'date': date,
    'mood_summary': moodSummary,
    'notes_summary': notesSummary,
    'created_at': createdAt,
  };

  factory DailyEntry.fromMap(Map<String, dynamic> m) => DailyEntry(
    id: m['id'] as int?,
    userId: m['user_id'] as int,
    date: m['date'] as String,
    moodSummary: m['mood_summary'] as String?,
    notesSummary: m['notes_summary'] as String?,
    createdAt: m['created_at'] as String?,
  );
}
