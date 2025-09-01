enum ChatRole { user, assistant, system }

class ChatMessage {
  final ChatRole role;
  String text;
  final DateTime createdAt;

  ChatMessage({
    required this.role,
    required this.text,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}