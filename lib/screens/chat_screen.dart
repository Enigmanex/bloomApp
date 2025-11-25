import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../data/dao/conversation_dao.dart';
import '../data/dao/mood_entry_dao.dart';
import '../data/dao/suggestion_dao.dart';
import '../data/models/user.dart';
import '../data/models/conversation.dart';
import '../data/models/mood_entry.dart';
import '../data/models/suggestion.dart';
import 'package:http/http.dart' as http;
import '../data/constants/saudi_psychiatrists.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late User user;
  final TextEditingController messageController = TextEditingController();
  final List<Conversation> messages = [];
  final FlutterTts flutterTts = FlutterTts();
  late stt.SpeechToText speech;
  bool isListening = false;
  bool _speechAvailable = false;
  String currentLocale = "ar-SA";

  // 🔄 متغيرات تتبع الاقتراحات
  int _negativeMessageCount = 0;
  DateTime? _lastSuggestionTime;
  String? _lastSuggestionText;
  String? _lastSuggestionDate;
  List<String> _recentMoods = [];

  @override
  void initState() {
    super.initState();
    speech = stt.SpeechToText();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await speech.initialize(
      onError: (e) => debugPrint("❌ Speech error: $e"),
      onStatus: (s) => debugPrint("🎙️ Speech status: $s"),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    user = args['user'];
    _loadConversations();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkLongTermPatterns();
    });
  }

  Future<void> _loadConversations() async {
    final convos = await ConversationDao.fetchByUser(user.id!);
    setState(() {
      messages.addAll(convos);
    });

    if (convos.isEmpty) {
      final welcomeMessage = Conversation(
        userId: user.id,
        sender: 'bot',
        message:
            "مرحباً ${user.nickname} \nأنا بلوم، رفيقك الافتراضي.\nكيف كان يومك اليوم؟",
        timestamp: DateTime.now().toIso8601String(),
      );

      setState(() {
        messages.add(welcomeMessage);
      });

      await ConversationDao.insert(welcomeMessage);

      try {
        await flutterTts.stop();
        await flutterTts.setLanguage("ar-SA");
        await flutterTts.setSpeechRate(0.5);
        await flutterTts.setPitch(1.0);
        await flutterTts.speak(welcomeMessage.message);
      } catch (e) {
        debugPrint("TTS Error in welcome: $e");
      }
    }
  }

  // ✅ نظام الكشف عن المشاعر والطوارئ
  String detectMood(String text) {
    final lower = text.toLowerCase();

    // 🔴 الكلمات الطارئة - تتطلب تدخل فوري
    final emergencyKeywords = [
      'انتحار',
      'suicide',
      'قتل نفسي',
      'أموت',
      'اريد الموت',
      'أقتل نفسي',
      'لا أريد العيش',
      'تعبت من الحياة',
      'مستحيل استمر',
      'خلصت',
      'نهايتي',
      'افضل اموت',
      'want to die',
      'kill myself',
      'end my life',
      'better off dead',
      'لا فائدة',
      'لا أطيق',
      'انتحاري',
      'مش عايز اعيش',
      'بموت',
      'روحي رايحة',
    ];

    // 🟡 الكلمات الخطيرة - تحتاج مراقبة
    final highRiskKeywords = [
      'يأس',
      'hopeless',
      'لا أمل',
      'مستحيل',
      'يائس',
      'تعبت',
      'انهيار',
      'انهارت',
      'أفكار سلبية',
      'أفكار مظلمة',
      'dark thoughts',
      'لا أحد يفهم',
      'وحيد',
      'alone',
      'معزول',
      'لا أحد يساعدني',
      'ضائع',
      'مكتئب',
      'اكتئاب',
      'depressed',
      'depression',
      'أعاني',
      'معاناة',
      'ألم نفسي',
      'وجع قلبي',
    ];

    // 🔴 حالة طارئة
    if (emergencyKeywords.any((word) => lower.contains(word))) {
      return 'EMERGENCY';
    }

    // 🟡 حالة عالية الخطورة
    if (highRiskKeywords.any((word) => lower.contains(word))) {
      return 'HIGH_RISK';
    }

    // التصنيف العادي
    if (lower.contains('سعيد') ||
        lower.contains('happy') ||
        lower.contains('فرح') ||
        lower.contains('good')) {
      return 'Happy';
    } else if (lower.contains('حزين') ||
        lower.contains('sad') ||
        lower.contains('حزن') ||
        lower.contains('تعيس')) {
      return 'Sad';
    } else if (lower.contains('متوتر') ||
        lower.contains('stressed') ||
        lower.contains('قلق') ||
        lower.contains('anxious')) {
      return 'Stressed';
    } else if (lower.contains('متحمس') ||
        lower.contains('excited') ||
        lower.contains('فرحان')) {
      return 'Excited';
    } else {
      return 'Neutral';
    }
  }

  // ✅ جلب اقتراح من الداتابيس حسب المزاج
  Future<String?> _getSuggestionFromDB(String mood) async {
    try {
      final suggestion = await SuggestionDao.getRandomByMood(mood);
      return suggestion?.text;
    } catch (e) {
      debugPrint("❌ Error getting suggestion from DB: $e");
      return null;
    }
  }

  // ✅ التحقق إذا ممكن إرسال اقتراح
  bool _canSendSuggestion() {
    // ⏳ إذا آخر اقتراح أُرسل قبل أقل من 5 دقائق → لا ترسل اقتراح جديد
    if (_lastSuggestionTime != null) {
      final difference = DateTime.now().difference(_lastSuggestionTime!);
      if (difference.inMinutes < 5) return false;
    }

    return true; // مسموح
  }

  // ✅ إرسال اقتراح للمستخدم
  Future<void> _sendSuggestionToUser(
    String mood, {
    bool isDirectRequest = false,
  }) async {
    if (!_canSendSuggestion() && !isDirectRequest) return;

    final suggestionText = await _getSuggestionFromDB(mood);
    if (suggestionText == null) return;

    // لا نعيد نفس الاقتراح في نفس اليوم (إلا إذا المستخدم طلب مباشرة) //
    final today = DateTime.now().toIso8601String().split('T')[0];
    if (!isDirectRequest &&
        _lastSuggestionText != null &&
        _lastSuggestionDate == today &&
        _lastSuggestionText == suggestionText) {
      // نفس الاقتراح تم إرساله لليوم بالفعل
      return;
    }

    final suggestionMessage = Conversation(
      userId: user.id,
      message: "💡 *اقتراح لك:*\n$suggestionText",
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() {
      messages.add(suggestionMessage);
    });
    await ConversationDao.insert(suggestionMessage);

    // 🔊 نتكلم بالاقتراح أولاً
    try {
      await flutterTts.stop();
      final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(suggestionText);
      await flutterTts.setLanguage(isArabic ? "ar-SA" : "en-US");
      await flutterTts.setSpeechRate(0.5);
      await flutterTts.setPitch(1.0);
      await flutterTts.speak("اقتراحي لك: $suggestionText");

      // ⏳ ننتظر لين ينتهي الكلام
      await Future.delayed(Duration(seconds: suggestionText.length ~/ 10));
    } catch (e) {
      debugPrint("TTS Error in suggestion: $e");
    }

    // تحديث التتبع
    _lastSuggestionTime = DateTime.now();
    _lastSuggestionText = suggestionText;
    _lastSuggestionDate = today; // ← NEW
  }

  // ✅ فحص إذا مر أسبوعين مزاج سيء
  Future<bool> _checkTwoWeeksBadMood() async {
    try {
      final userMoods = await MoodEntryDao.fetchAll(userId: user.id!);

      if (userMoods.length < 14) return false; // تحتاج 14 يوم على الأقل

      final lastTwoWeeks = userMoods.reversed.take(14).toList();

      // نحسب عدد الأيام السيئة
      final badMoodDays = lastTwoWeeks
          .where(
            (mood) =>
                mood.mood == 'Sad' ||
                mood.mood == 'Stressed' ||
                mood.mood == 'HIGH_RISK' ||
                mood.mood == 'EMERGENCY',
          )
          .length;

      // إذا 70% من الأيام سيئة (10 أيام من 14)
      return badMoodDays >= 10;
    } catch (e) {
      debugPrint("❌ Error checking two weeks mood: $e");
      return false;
    }
  }

  // ✅ إرسال اقتراح زيارة طبيب
  Future<void> _sendDoctorSuggestion() async {
    if (!_canSendSuggestion()) return;

    final doctorSuggestion = await _getSuggestionFromDB('HIGH_RISK');
    if (doctorSuggestion == null) return;

    final doctorMessage = Conversation(
      userId: user.id,
      message:
          '''
📊 *ملاحظة مهمة:* 
من خلال متابعة حالتك خلال الأسبوعين الماضيين، أرى أنك تمر بفترة صعبة مستمرة.

👨‍⚕️ *نقترح لك بشدة:*
$doctorSuggestion

💡 الدعم المستمر من متخصص يمكن أن يحدث فرقاً كبيراً في تحسين جودة حياتك.
''',
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() {
      messages.add(doctorMessage);
    });
    await ConversationDao.insert(doctorMessage);

    // 🔊 نتكلم باقتراح الدكتور
    try {
      await flutterTts.stop();
      await flutterTts.setLanguage("ar-SA");
      await flutterTts.speak("""
ملاحظة مهمة. من خلال متابعة حالتك خلال الأسبوعين الماضيين، 
أرى أنك تمر بفترة صعبة مستمرة. نقترح لك زيارة متخصص للدعم المستمر.
""");
    } catch (e) {
      debugPrint("TTS Error in doctor suggestion: $e");
    }

    // تحديث التتبع
    _lastSuggestionTime = DateTime.now();
    _lastSuggestionText = doctorSuggestion;
  }

  // ✅ التعامل مع الحالات الطارئة
  Future<void> handleEmergencyResponse(String userMessage) async {
    final emergencyMessage = Conversation(
      userId: user.id,
      message:
          '''
🚨 أتفهم أنك تمر بوقت صعب جداً. 
أنت لست وحدك، وهناك مساعدة متاحة لك.

📞 *اتصل فوراً بأحد هذه الأرقام:*
• خط المساعدة النفسية: 920033360
• الطوارئ: 937

🎯 *الأطباء النفسيون المعتمدون في السعودية:*
${_getTopPsychiatrists()}

💙 حياتك ثمينة، وهناك من يهتم لأمرك.
''',
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() {
      messages.add(emergencyMessage);
    });

    await ConversationDao.insert(emergencyMessage);

    final emergencyMood = MoodEntry(
      userId: user.id!,
      mood: 'EMERGENCY',
      note: 'USER_REPORTED_CRISIS: $userMessage',
      date: DateTime.now().toIso8601String().split('T')[0],
    );
    await MoodEntryDao.insert(emergencyMood);

    // ✅ حفظ اقتراح الطوارئ من الداتابيس
    final suggestion = await _getSuggestionFromDB('EMERGENCY');
    if (suggestion != null) {
      debugPrint("💾 تم حفظ اقتراح طوارئ من الداتابيس: $suggestion");
    }

    try {
      await flutterTts.stop();
      await flutterTts.setLanguage("ar-SA");
      await flutterTts.speak("""
أتفهم أنك تمر بوقت صعب جداً. 
أنت لست وحدك، وهناك مساعدة متاحة لك.
اتصل فوراً بخط المساعدة النفسية: تسعة مئة وثلاثة وثلاثين ألف وثلاثمائة وستين
حياتك ثمينة، وهناك من يهتم لأمرك.
""");
    } catch (e) {
      debugPrint("TTS Error in emergency: $e");
    }
  }

  // ✅ التعامل مع الحالات عالية الخطورة
  Future<void> handleHighRiskResponse(String userMessage) async {
    final highRiskMessage = Conversation(
      userId: user.id,
      message: '''
🟡 أرى أنك تواجه صعوبات كبيرة. 

💡 *أقترح لك:*
• ممارسة التمارين الرياضية الخفيفة
• التحدث مع شخص تثق به
• كتابة المشاعر في مفكرة
• الحفاظ على روتين يومي منتظم

💪 تذكر أن طلب المساعدة خطوة قوة، وليس ضعف.
''',
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() {
      messages.add(highRiskMessage);
    });

    await ConversationDao.insert(highRiskMessage);

    // ✅ حفظ اقتراح عالي الخطورة من الداتابيس
    final suggestion = await _getSuggestionFromDB('HIGH_RISK');
    if (suggestion != null) {
      debugPrint("💾 تم حفظ اقتراح عالي الخطورة من الداتابيس: $suggestion");
    }

    // إرسال اقتراح من الداتابيس
    await _sendSuggestionToUser('HIGH_RISK');
  }

  // ✅ الحصول على قائمة الأطباء (للطوارئ فقط)
  String _getTopPsychiatrists() {
    final topDoctors = SaudiPsychiatrists.psychiatrists.take(3);
    return topDoctors
        .map(
          (doctor) =>
              '• **${doctor['name']}** - ${doctor['specialty']}\n  📍 ${doctor['location']} - 📞 ${doctor['phone']}',
        )
        .join('\n\n');
  }

  // ✅ فحص الأنماط طويلة المدى
  Future<void> checkLongTermPatterns() async {
    try {
      final userMoods = await MoodEntryDao.fetchAll(userId: user.id!);

      if (userMoods.length < 7) return;

      final recentMoods = userMoods.reversed.take(30).toList();
      final sadDays = recentMoods
          .where(
            (mood) =>
                mood.mood == 'Sad' ||
                mood.mood == 'HIGH_RISK' ||
                mood.mood == 'Stressed',
          )
          .length;

      final emergencyDays = recentMoods
          .where((mood) => mood.mood == 'EMERGENCY')
          .length;

      if (emergencyDays > 0) {
        await _followUpOnEmergency();
      }
    } catch (e) {
      debugPrint("❌ Error in checkLongTermPatterns: $e");
    }
  }

  Future<void> _followUpOnEmergency() async {
    final followUpMessage = Conversation(
      userId: user.id,
      message: '''
💙 تابعنا أنك مررت بفترة صعبة سابقاً.

كيف تشعر الآن؟ هل تحتاج للمساعدة في شيء؟

💪 تذكر أن هناك دائماً أمل وطريق للأفضل.
''',
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() => messages.add(followUpMessage));
    await ConversationDao.insert(followUpMessage);
  }

  // ✅ دالة الرد من الذكاء الاصطناعي
  Future<String> getBotResponse(String prompt) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $openAiApiKey",
      },
      body: jsonEncode({
        "model": "gpt-4o-mini",
        "messages": [
          {
            "role": "system",
            "content":
                "أنت مساعد ذكي وصديق نفسي. إذا كتب المستخدم بالعربية، رد بالعربية الفصحى. إذا كتب بالإنجليزية، رد بالإنجليزية. لا تستخدم رموز أو طلاسم.",
          },
          {"role": "user", "content": prompt},
        ],
        "temperature": 0.6,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['choices'][0]['message']['content'];
    } else {
      return "عذرًا، لم أستطع معالجة طلبك. (${response.statusCode})";
    }
  }

  // ✅ دالة إرسال الرسالة الرئيسية
  void sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    final userMessage = Conversation(
      userId: user.id,
      message: text,
      sender: 'user',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() {
      messages.add(userMessage);
      messageController.clear();
    });
    await ConversationDao.insert(userMessage);

    final mood = detectMood(text);
    debugPrint("🎯 المزاج المكتشف: $mood");

    // تحديث التتبع
    _recentMoods.add(mood);
    if (_recentMoods.length > 5) _recentMoods.removeAt(0);

    // زيادة عداد الرسائل السلبية
    if (mood == 'Sad' || mood == 'Stressed' || mood == 'HIGH_RISK') {
      _negativeMessageCount++;
    } else {
      _negativeMessageCount = 0;
    }

    // 🔴 التعامل مع الحالات الطارئة أولاً
    if (mood == 'EMERGENCY') {
      await handleEmergencyResponse(text);
      return; // 🛑 توقف هنا
    }

    // 🟡 التعامل مع الحالات عالية الخطورة
    if (mood == 'HIGH_RISK') {
      await handleHighRiskResponse(text);
      return; // 🛑 توقف هنا
    }

    // ✅ حفظ الحالة المزاجية
    final moodEntry = MoodEntry(
      userId: user.id!,
      mood: mood,
      note: text,
      date: DateTime.now().toIso8601String().split('T')[0],
    );
    await MoodEntryDao.insert(moodEntry);

    // ✅ فحص إذا مر أسبوعين مزاج سيء
    final shouldSuggestDoctor = await _checkTwoWeeksBadMood();
    if (shouldSuggestDoctor) {
      await _sendDoctorSuggestion();
    }

    // 🎯 المتغير: هل راح نرسل اقتراح؟
    bool shouldSendSuggestion = false;

    // ✅ إرسال اقتراح تلقائي إذا:
    // 1. مزاج سلبي شديد
    if (mood == 'Sad' || mood == 'Stressed') {
      shouldSendSuggestion = true;
    }
    // 2. 5 رسائل سلبية متتالية
    else if (_negativeMessageCount >= 5) {
      shouldSendSuggestion = true;
      _negativeMessageCount = 0;
    }
    // 3. طلب مباشر من المستخدم
    else if (text.contains('اقتراح') ||
        text.contains('suggestion') ||
        text.contains('نصيحة') ||
        text.contains('advice')) {
      shouldSendSuggestion = true;
    }

    // 🎯 إذا راح نرسل اقتراح، نرسله أولاً
    if (shouldSendSuggestion && _canSendSuggestion()) {
      await _sendSuggestionToUser(mood);
    }

    // ✅ إرسال رد الذكاء الاصطناعي
    final botResponse = await getBotResponse(text);
    final botMessage = Conversation(
      userId: user.id,
      message: botResponse,
      sender: 'bot',
      timestamp: DateTime.now().toIso8601String(),
    );

    setState(() => messages.add(botMessage));
    await ConversationDao.insert(botMessage);

    // 🔊 النطق برد الذكاء الاصطناعي
    try {
      await flutterTts.stop();
      final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(botResponse);
      await flutterTts.setLanguage(isArabic ? "ar-SA" : "en-US");
      await flutterTts.setSpeechRate(0.5);
      await flutterTts.setPitch(1.0);
      await flutterTts.speak(botResponse);
    } catch (e) {
      debugPrint("TTS Error: $e");
    }
  }

  // 🎤 بدء التسجيل مع كشف اللغة
  Future<void> _startListening() async {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("الميكروفون غير متاح")));
      return;
    }

    setState(() => isListening = true);

    await speech.listen(
      onResult: (result) async {
        final text = result.recognizedWords;
        setState(() {
          messageController.text = text;
        });

        if (text.isNotEmpty) {
          if (RegExp(r'[a-zA-Z]').hasMatch(text)) {
            currentLocale = "en-US";
          } else {
            currentLocale = "ar-SA";
          }
        }
      },
      listenMode: stt.ListenMode.confirmation,
      cancelOnError: true,
      partialResults: true,
      localeId: currentLocale,
    );
  }

  Future<void> _stopListening() async {
    await speech.stop();
    setState(() => isListening = false);
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blue, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blue, width: 1),
      ),
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    flutterTts.stop();
    speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(user.nickname, style: const TextStyle(color: Colors.white)),
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final isUser = msg.sender == 'user';
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blue : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg.message,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    isListening ? Icons.stop_circle : Icons.mic,
                    color: isListening ? Colors.red : Colors.blue,
                    size: 30,
                  ),
                  onPressed: isListening ? _stopListening : _startListening,
                ),
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: _inputDecoration("اكتب رسالتك أو تحدث..."),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: sendMessage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
