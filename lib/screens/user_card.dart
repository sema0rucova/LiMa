import 'package:flutter/material.dart';

class UserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final VoidCallback onTap;

  UserCard({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFF9A7EF1), // LiMa Temasına uygun mavi
              child: Text(
                user['username'] != null ? user['username'][0].toUpperCase() : '?',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['username'] ?? "Unknown", 
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Native: ${user['native_language']}", 
                    style: TextStyle(color: Colors.grey[700], fontSize: 13)
                  ),
                  Text(
                    "Learning: ${user['target_language']} (${user['target_language_level']})",
                    style: TextStyle(color: const Color(0xFF9A7EF1), fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}