import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String uid;
  final String text;
  final bool fromBot;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.uid,
    required this.text,
    required this.fromBot,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'text': text,
        'fromBot': fromBot,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ChatMessage.fromMap(String id, Map<String, dynamic> m) {
    final ts = m['createdAt'];
    final createdAt = ts is Timestamp
        ? ts.toDate()
        : (ts is DateTime ? ts : DateTime.now());
    return ChatMessage(
      id: id,
      uid: m['uid'] as String,
      text: m['text'] as String,
      fromBot: m['fromBot'] as bool,
      createdAt: createdAt,
    );
  }
}
