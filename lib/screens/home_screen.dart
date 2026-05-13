import 'package:flutter/material.dart';
import 'chat_screen.dart';
import 'discover_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;
  final String userId;
  final String username;
  final String nativeLanguage;
  final String targetLanguage;
  final String targetLanguageLevel;

  const HomeScreen({
    super.key,
    this.initialIndex = 0,
    required this.userId,
    required this.username,
    required this.nativeLanguage,
    required this.targetLanguage,
    required this.targetLanguageLevel,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int selectedIndex;

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    // DOĞRU HALİ (const kelimesini kaldır):
    final List<Widget> screens = [
      ChatScreen(
        myUserId: widget.userId
        ),      // const silindi
      // HomeScreen.dart içinde:
      DiscoverScreen(
        myUserId: widget.userId,
        myNativeLanguage: widget.nativeLanguage,
        myTargetLanguage: widget.targetLanguage,
      ),
      ProfileScreen(
        userId: widget.userId,
        username: widget.username,
        nativeLanguage: widget.nativeLanguage,
        targetLanguage: widget.targetLanguage,
        targetLanguageLevel: widget.targetLanguageLevel,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: screens[selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            label: 'Discover',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}