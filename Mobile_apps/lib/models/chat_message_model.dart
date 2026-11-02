enum ChatSender { user, ai }

class ChatMessage {
  final String id;
  final ChatSender sender;
  final String text;
  final String timestamp;
  final List<String>? quickReplies;

  ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.quickReplies,
  });

  bool get isUser => sender == ChatSender.user;
}
