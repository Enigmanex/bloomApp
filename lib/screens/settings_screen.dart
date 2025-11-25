import 'package:flutter/material.dart';
import '../data/models/user.dart';
import '../data/dao/user_dao.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _confirmDelete(BuildContext context, User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text("Are you sure you want to delete your account? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await UserDao.delete(user.id!);
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  void _logout(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // استلام الـ arguments من HomeScreen أو أي صفحة أخرى
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final User user = args['user'];
    final String character = args['character']; // يمكن استخدامه إذا احتجت

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Colors.blue, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Nickname: ${user.nickname}"),
                    Text("Age: ${user.age}"),
                    Text("Gender: ${user.gender}"),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            TextButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout, color: Colors.blue),
              label: const Text("Logout", style: TextStyle(color: Colors.blue)),
            ),
            TextButton.icon(
              onPressed: () => _confirmDelete(context, user),
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text("Delete Account", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}
