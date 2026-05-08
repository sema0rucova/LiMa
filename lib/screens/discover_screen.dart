import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'user_card.dart';
import 'profile_detail_screen.dart';

class DiscoverScreen extends StatefulWidget {
  final String myNativeLanguage;
  final String myTargetLanguage;

  const DiscoverScreen({
    super.key, 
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
      final String apiUrl = 'http://10.0.2.2:5000/api/users/discover'; 
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        List fetchedUsers = json.decode(response.body);
        
        if (mounted) {
          setState(() {
            allUsers = fetchedUsers;
            
            // AKILLI EŞLEŞTİRME (Smart Matching)
            matchedUsers = allUsers.where((user) {
              return user['native_language'].toString().toLowerCase() == widget.myTargetLanguage.toLowerCase() &&
                     user['target_language'].toString().toLowerCase() == widget.myNativeLanguage.toLowerCase();
            }).toList();

            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Matched Partners", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : matchedUsers.isEmpty
              ? const Center(child: Text("No perfect matches found yet. Keep looking!"))
              : ListView.builder(
                  itemCount: matchedUsers.length,
                  itemBuilder: (context, index) {
                    return UserCard(
                      user: matchedUsers[index],
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ProfileDetailScreen(user: matchedUsers[index])),
                        );
                      },
                    );
                  },
                ),
    );
  }
}