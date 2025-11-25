import 'package:flutter/material.dart';
import '../data/models/user.dart';
import '../widgets/home_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final User user = args['user'];
    final String character = args['character'];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.settings, color: Colors.blue),
                    onPressed: () {
                      // تعديل هنا: إرسال الـ arguments للـ SettingsScreen
                      Navigator.pushNamed(
                        context,
                        '/settings',
                        arguments: {'user': user, 'character': character},
                      );
                    },
                  ),
                ],
              ),
            ),
            Center(
              child: Text(
                "Welcome, ${user.nickname} 👋",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "How do you feel today?",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Image.asset(
                character.toLowerCase() == 'girl'
                    ? 'assets/images/girl.png'
                    : 'assets/images/boy.png',
                width: 120,
                height: 120,
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  HomeCard(
                    title: "Chat with Companion",
                    icon: Icons.chat_bubble,
                    color: Colors.blue,
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/chat',
                        arguments: {'user': user, 'character': character},
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  HomeCard(
                    title: "Mood Timeline",
                    icon: Icons.timeline,
                    color: Colors.blue,
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/moodTimeline',
                        arguments: {'user': user, 'character': character},
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

