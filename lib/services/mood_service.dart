class MoodService {
  static final List<Map<String, String>> _moodHistory = [];

  static void addMood(String date, String mood) {
    _moodHistory.add({'date': date, 'mood': mood});
  }

  static List<Map<String, String>> getMoodHistory() {
    return _moodHistory;
  }
}
