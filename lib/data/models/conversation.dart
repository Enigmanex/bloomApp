class Conversation {
  final int? id;
  final int? userId;
  final String message;
  final String sender;     // 'user' or 'bot'
  final String timestamp;  // ISO8601

  Conversation({
    this.id,
    this.userId,
    required this.message,
    required this.sender,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'message': message,
    'sender': sender,
    'timestamp': timestamp,
  };

  factory Conversation.fromMap(Map<String, dynamic> m) => Conversation(
    id: m['id'] as int?,
    userId: m['user_id'] as int?,
    message: m['message'] as String,
    sender: m['sender'] as String,
    timestamp: m['timestamp'] as String,
  );
}
