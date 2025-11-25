import 'package:flutter/material.dart';
import '../data/dao/user_dao.dart';
import '../data/dao/mood_entry_dao.dart';
import '../data/models/user.dart';
import '../data/models/mood_entry.dart';

class TestDbPage extends StatefulWidget {
  const TestDbPage({super.key});

  @override
  State<TestDbPage> createState() => _TestDbPageState();
}

class _TestDbPageState extends State<TestDbPage> {
  List<MoodEntry> items = [];

  Future<void> _ensureUserAndInsertMood() async {
    // جيبي أول مستخدم أو أنشئي واحد وارجعي id
    final existing = await UserDao.fetchAll();

    final int userId = existing.isEmpty
        ? await UserDao.insert(
      User(nickname: 'Reno', gender: 'female', age: 22),
    )
        : existing.first.id!;

    // أضيفي mood
    await MoodEntryDao.insert(MoodEntry(
      userId: userId,
      mood: 'happy',
      note: 'first test',
      date: DateTime.now().toIso8601String(),
    ));

    await _refresh();
  }


  Future<void> _refresh() async {
    final data = await MoodEntryDao.fetchAll();
    setState(() => items = data);
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DB Test')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _ensureUserAndInsertMood,
                    child: const Text('Insert dummy mood'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _refresh,
                    child: const Text('Fetch all'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 0),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) {
                final e = items[i];
                return ListTile(
                  leading: const Icon(Icons.mood),
                  title: Text('${e.mood} • ${e.date}'),
                  subtitle: Text(e.note ?? ''),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
