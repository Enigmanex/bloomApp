class ChatService {
  static Future<String> getReply(String userMessage) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return "Companion reply to: $userMessage";
  }
}
