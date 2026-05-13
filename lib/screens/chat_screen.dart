import 'package:flutter/material.dart';
import 'chat_detail_screen.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Veritabanındaki gerçek verilere (Ahmet ve John) göre güncellendi
    final List<Map<String, String>> conversations = [
      {
        "name": "John", 
        "lastMessage": "I go to school", // Messages koleksiyonundaki içerik
        "conversationId": "69ffaa9f7ea6feb52e6a949c", // Conversations koleksiyonundaki _id
        "receiverId": "69f8affc2cf8fbca9d3ca212f6"    // John kullanıcısının _id değeri
      },
    ];

    // Ahmet'in (Senin) ID'n - Users koleksiyonundan
    const String myCurrentUserId = "69f8ffb4c8fbca9d3ca212f4";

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
                    myUserId: "65f123abc456def789012345", // Ahmet'in ID'si (Postman'den aldığın)
                    receiverId: chat['receiverId']!, // Listeden gelen alıcı ID'si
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