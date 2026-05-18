import 'package:flutter/material.dart';
import 'chat_detail_screen.dart';
import '../services/api_service.dart'; // ApiService yolunun doğru olduğundan emin ol

class ChatScreen extends StatefulWidget {
  final String myUserId;
  const ChatScreen({super.key, required this.myUserId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<dynamic> conversations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchConversations();
  }

  // Backend'den konuşma listesini çeken fonksiyon
  Future<void> fetchConversations() async {
    print("DEBUG: Chat listesi isteniyor. MyUserId: ${widget.myUserId}");
    try {
      final response = await ApiService.getConversations(widget.myUserId);
      setState(() {
        conversations = response;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint("Konuşma çekme hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(color: Color(0xFF1E1E38), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF1E1E38)),
            onPressed: fetchConversations, // Manuel yenileme butonu
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : conversations.isEmpty
              ? const Center(child: Text("No conversations found."))
              : ListView.builder(
                  itemCount: conversations.length,
                  itemBuilder: (context, index) {
                    final chat = conversations[index];
                    
                    final participants = chat['participants'] as List;

                    // Backend'den gelen veride 'otherUser' bilgilerini buluyoruz
                    final otherUser = participants.firstWhere(
                      (p) => p['_id'] != widget.myUserId,
                      orElse: () => participants[0],
                    );

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF9A7EF1),
                        child: Text(
                          otherUser['username'][0].toUpperCase(),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        otherUser['username'],
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E1E38)),
                      ),
                      subtitle: Text(
                        chat['lastMessage'] ?? "No messages yet",
                        style: const TextStyle(color: Color(0xFF6B6B80)), // Soft lacivert gri
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatDetailScreen(
                              userName: otherUser['username'],
                              conversationId: chat['_id'], // Konuşmanın ID'si
                              myUserId: widget.myUserId,
                              receiverId: otherUser['_id'], // Karşı tarafın ID'si
                            ),
                          ),
                        ).then((_) => fetchConversations()); // Geri dönüldüğünde listeyi yenile
                      },
                    );
                  },
                ),
    );
  }
}