import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  final String username;
  final String nativeLanguage;
  final String targetLanguage;
  final String targetLanguageLevel;

  const ProfileScreen({
    super.key,
    required this.userId,
    required this.username,
    required this.nativeLanguage,
    required this.targetLanguage,
    required this.targetLanguageLevel,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late String username;
  late String nativeLanguage;
  late String targetLanguage;
  late String targetLanguageLevel;

  final List<String> languageLevels = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Fluent',
  ];

  @override
  void initState() {
    super.initState();
    username = widget.username;
    nativeLanguage = widget.nativeLanguage;
    targetLanguage = widget.targetLanguage;
    targetLanguageLevel = widget.targetLanguageLevel;
  }

  int getLevelCount(String level) {
    switch (level) {
      case 'Beginner':
        return 1;
      case 'Intermediate':
        return 2;
      case 'Advanced':
        return 3;
      case 'Fluent':
        return 4;
      default:
        return 0;
    }
  }

  Widget buildLevelSquares(String level) {
    final count = getLevelCount(level);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (index) {
        final filled = index < count;
        return Container(
          margin: const EdgeInsets.only(left: 4),
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: filled ? Colors.black : Colors.transparent,
            border: Border.all(color: Colors.black54),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget buildFullSquares() {
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(4, (index) {
            return Container(
                margin: const EdgeInsets.only(left: 4),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: Colors.black,
                    border: Border.all(color: Colors.black54),
                    borderRadius: BorderRadius.circular(2),
                ),
            );
    }),
    );
  }

  Widget buildInfoRow({
    required String label,
    required String value,
    bool editable = false,
    VoidCallback? onEdit,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              '$label\n$value',
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Colors.black,
              ),
            ),
          ),
          if (trailing != null) trailing,
          if (editable)
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
    );
  }

  Future<void> editUsernameDialog() async {
    final controller = TextEditingController(text: username);

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Username'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Enter username',
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                String newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  // BACKEND ÇAĞRISI BURADA YAPILIYOR
                  bool success = await ApiService.updateUsername(widget.userId, newName);
                  if (success) {
                    Navigator.pop(context, newName); // Başarılıysa ismi geri döndür
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Failed to update on server")),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Username cannot be empty")),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
              ),
              child: const Text(
                'Save',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        username = result;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved successfully')),
      );
    }
  }

  Future<void> editLevelDialog() async {
    String tempLevel = targetLanguageLevel;

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Target Language Level'),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: languageLevels.map((level) {
                  return RadioListTile<String>(
                    value: level,
                    groupValue: tempLevel,
                    title: Row(
                      children: [
                        Text(level),
                        const SizedBox(width: 10),
                        buildLevelSquares(level),
                      ],
                    ),
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        tempLevel = value;
                      });
                    },
                  );
                }).toList(),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, tempLevel),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
              ),
              child: const Text(
                'Save',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result != null) {
      setState(() {
        targetLanguageLevel = result;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved successfully')),
      );
    }
  }

  Future<void> changePasswordDialog() async {
    final newPasswordController = TextEditingController();
    final verifyPasswordController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'New password',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: verifyPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: 'Verify password',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (newPasswordController.text.isNotEmpty &&
                    newPasswordController.text ==
                        verifyPasswordController.text) {
                  Navigator.pop(context, true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
              ),
              child: const Text(
                'Save',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved successfully')),
      );
    }
  }

  Future<void> showLogoutDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
              ),
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      logout();
    }
  }

  void logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () {
            showLogoutDialog();
          },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildInfoRow(
              label: 'Username',
              value: username,
              editable: true,
              onEdit: editUsernameDialog,
            ),
            buildInfoRow(
              label: 'Native Language',
              value: nativeLanguage,
              trailing: buildFullSquares(),
            ),
            buildInfoRow(
                label: 'Target Language',
                value: targetLanguage,
            ),
            buildInfoRow(
                label: 'Target Language Level',
                value: targetLanguageLevel,
                editable: true,
                onEdit: editLevelDialog,
                trailing: buildLevelSquares(targetLanguageLevel),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: changePasswordDialog,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: const [
                    Text(
                      'Change Password',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.edit_outlined, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}