import 'package:flutter/material.dart';
import '../data/dao/user_dao.dart';
import '../data/models/user.dart';

class CharacterSelectionScreen extends StatefulWidget {
  const CharacterSelectionScreen({super.key});

  @override
  State<CharacterSelectionScreen> createState() =>
      _CharacterSelectionScreenState();
}

class _CharacterSelectionScreenState extends State<CharacterSelectionScreen> {
  int selectedIndex = -1;

  final List<Map<String, String>> characters = [
    {'name': 'Girl', 'image': 'assets/images/girl.png'},
    {'name': 'Boy', 'image': 'assets/images/boy.png'},
  ];

  void saveCharacter(User user) async {
    if (selectedIndex == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a character')),
      );
      return;
    }

    final selectedCharacter = characters[selectedIndex]['name']!;

    // تحديث المستخدم في الداتا مع character و isNew = 0
    final updatedUser = user.copyWith(character: selectedCharacter, isNew: 0);
    await UserDao.update(updatedUser);

    Navigator.pushReplacementNamed(
      context,
      '/home',
      arguments: {
        'user': updatedUser,
        'character': selectedCharacter,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ModalRoute.of(context)!.settings.arguments as User;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const SizedBox(height: 60),
          Text(
            "Welcome, ${user.nickname}!\nChoose your character",
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: characters.length,
              itemBuilder: (context, index) {
                final character = characters[index];
                final isSelected = selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => selectedIndex = index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected ? Colors.blue : Colors.transparent,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white.withOpacity(0.8),
                      boxShadow: [
                        if (isSelected)
                          const BoxShadow(
                            color: Colors.blueAccent,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          character['image']!,
                          width: 120,
                          height: 120,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          character['name']!,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color:
                            isSelected ? Colors.blue : Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 200,
            height: 50,
            child: ElevatedButton(
              onPressed: () => saveCharacter(user),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "Continue",
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
