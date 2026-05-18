import 'package:flutter/material.dart';
import 'chat_detail_screen.dart'; // Mesajlaşma sayfasına gitmek için gerekli

class ProfileDetailScreen extends StatelessWidget {
  final Map<String, dynamic> user;
  final String myUserId; // Kendi kullanıcı ID'si
  
  const ProfileDetailScreen({super.key, required this.user, required this.myUserId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("${user['username']}'s Profile"),
        backgroundColor: const Color(0xFF1E1E38),
        foregroundColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Profil Fotoğrafı Yerine Baş Harf
            CircleAvatar(
              radius: 60,
              backgroundColor: const Color(0xFF9A7EF1),
              child: Text(
                user['username'][0].toUpperCase(),
                style: const TextStyle(fontSize: 50, color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 30),
            
            // Kullanıcı Bilgileri Kartları
            _buildInfoTile("Username", user['username'], Icons.person),
            _buildInfoTile("Native Language", user['native_language'], Icons.language),
            _buildInfoTile("Target Language", user['target_language'], Icons.flag),
            _buildInfoTile("Language Level", user['target_language_level'], Icons.trending_up),
            
            const SizedBox(height: 40),
            
            // MESAJ GÖNDER BUTONU
            // Bu buton seni senin az önce paylaştığın "ChatDetailScreen"e götürecek
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatDetailScreen(
                      userName: user['username'],
                      conversationId: user['_id'], // Yeni sohbet için
                      myUserId: myUserId, 
                      receiverId: user['_id'], // Profilin sahibi alıcıdır
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text("Start Conversation", style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9A7EF1),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bilgi satırlarını oluşturan yardımcı widget
  Widget _buildInfoTile(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F2FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF9A7EF1).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF9A7EF1), size: 24),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }
}