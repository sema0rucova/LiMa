import 'package:flutter/material.dart';
import 'chat_detail_screen.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Şimdilik örnek veri, arkadaşınla bağlayınca burası API'den gelecek
    final List<Map<String, String>> conversations = [
      {"name": "Rojina", "lastMessage": "How are you?", "conversationId": "1"},
      {"name": "Sama", "lastMessage": "See you soon!", "conversationId": "2"},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: ListView.builder(
        itemCount: conversations.length,
        itemBuilder: (context, index) {
          final chat = conversations[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF4A90E2),
              child: Text(chat['name']![0], style: const TextStyle(color: Colors.white)),
            ),
            title: Text(chat['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(chat['lastMessage']!),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatDetailScreen(
                    userName: chat['name']!,
                    conversationId: chat['conversationId']!,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}