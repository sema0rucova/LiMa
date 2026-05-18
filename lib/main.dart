import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  
  // Hafızadaki tüm gerekli bilgileri alıyoruz
  final bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  final String userId = prefs.getString('userId') ?? '';
  final String username = prefs.getString('username') ?? '';
  final String nativeLanguage = prefs.getString('nativeLanguage') ?? '';
  final String targetLanguage = prefs.getString('targetLanguage') ?? '';
  final String targetLanguageLevel = prefs.getString('targetLanguageLevel') ?? 'Beginner';

  runApp(MyApp(
    isLoggedIn: isLoggedIn,
    userData: {
      'userId': userId,
      'username': username,
      'nativeLanguage': nativeLanguage,
      'targetLanguage': targetLanguage,
      'targetLanguageLevel': targetLanguageLevel,
    },
  ));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  final Map<String, String> userData;

  const MyApp({super.key, required this.isLoggedIn, required this.userData});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // Giriş yapılmışsa HomeScreen'e tüm verileri göndererek başlat
      home: isLoggedIn 
          ? HomeScreen(
              userId: userData['userId']!,
              username: userData['username']!,
              nativeLanguage: userData['nativeLanguage']!,
              targetLanguage: userData['targetLanguage']!,
              targetLanguageLevel: userData['targetLanguageLevel']!,
              initialIndex: 2, 
            )
          : const LoginScreen(),
    );
  }
}