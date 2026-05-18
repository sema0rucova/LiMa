import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'user_card.dart';
import 'profile_detail_screen.dart';

class DiscoverScreen extends StatefulWidget {
  final String myUserId; // Login ekranından gelen kullanıcı ID'si
  final String myNativeLanguage;
  final String myTargetLanguage;

  const DiscoverScreen({
    super.key, 
    required this.myUserId, // Login'den gelen gerçek kullanıcı ID'si
    required this.myNativeLanguage, 
    required this.myTargetLanguage
  });

  @override
  _DiscoverScreenState createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  List allUsers = [];
  List matchedUsers = []; // Sadece eşleşenler
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAndMatchUsers();
  }

  Future<void> fetchAndMatchUsers() async {
    try {
        // Backend'deki akıllı eşleşme algoritmasını çağırıyoruz
        // Buradaki 'myUserId' bilgisini Login ekranından HomeScreen'e taşımalısın
        final users = await ApiService.getDiscover(widget.myUserId); 
    
        if (mounted) {
          setState(() {
            matchedUsers = users; // Backend'den gelen 'results' listesi
            isLoading = false;
          });
        }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
      // Hata durumunda kullanıcıya bilgi ver
      debugPrint("Discover Hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EFF5),
      appBar: AppBar(
        title: const Text("Matched Partners", style: TextStyle(color: Color(0xFF1E1E38), fontWeight: FontWeight.bold)),
        foregroundColor: const Color(0xFF1E1E38),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF9A7EF1),
            )
          )
          : matchedUsers.isEmpty
              ? const Center(
                child: Text(
                  "No perfect matches found yet. Keep looking!",
                  style: TextStyle(
                    color: Color(0xFF6B6B80), // Soft lacivert-gri
                    fontWeight: FontWeight.w500,
                  ),
                )
              )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8), // Üstten ve alttan 8px boşluk
                  itemCount: matchedUsers.length,
                  itemBuilder: (context, index) {
                    return UserCard(
                      user: matchedUsers[index],
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProfileDetailScreen(
                            user: matchedUsers[index],
                            myUserId: widget.myUserId, // Kendi ID'ni (Joe'nun ID'si) buraya ekle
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