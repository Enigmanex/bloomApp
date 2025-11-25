import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/character_selection_screen.dart';
import 'screens/home_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/mood_timeline_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/admin_screen.dart'; // صفحة الأدمن

final Map<String, WidgetBuilder> appRoutes = {
  '/': (context) => const SplashScreen(),
  '/login': (context) => const LoginScreen(),
  '/createAccount': (context) => const CreateAccountScreen(),
  '/characterSelection': (context) => const CharacterSelectionScreen(),
  '/home': (context) => const HomeScreen(),
  '/chat': (context) => const ChatScreen(),
  '/moodTimeline': (context) => const MoodTimelineScreen(),
  '/settings': (context) => const SettingsScreen(),
  '/admin': (context) => const AdminScreen(), // مسار صفحة الأدمن
};

