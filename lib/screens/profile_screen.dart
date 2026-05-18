import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;
  final String username;
  final String nativeLanguage;
  final String targetLanguage;
  String targetLanguageLevel;
  final Function(String newLevel) onLevelChanged;

  ProfileScreen({
    super.key,
    required this.userId,
    required this.username,
    required this.nativeLanguage,
    required this.targetLanguage,
    required this.targetLanguageLevel,
    required this.onLevelChanged,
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
            color: filled ? const Color(0xFF9A7EF1) : Colors.transparent,
            border: Border.all(color: const Color(0xFF9A7EF1)),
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
                    color: const Color(0xFF1E1E38),
                    border: Border.all(color: const Color(0xFF1E1E38)),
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
        color: const Color(0xFFF0EFF5),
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
                color: const Color(0xFF1E1E38),
                fontWeight: FontWeight.w500,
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
              fillColor: const Color(0xFFF0EFF5),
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
                backgroundColor: const Color(0xFF1E1E38),
                elevation: 0,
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
              onPressed: () async {
                // BACKEND ÇAĞRISI BURADA YAPILIYOR
                bool success = await ApiService.updateTargetLanguageLevel(widget.userId, tempLevel);
                if (success) {
                  Navigator.pop(context, tempLevel); // Başarılıysa yeni seviyeyi geri döndür
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Failed to update on server")),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E1E38),
                elevation: 0,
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
        widget.targetLanguageLevel = result;
      });
      
      // Ana sayfaya haber ver:
      widget.onLevelChanged(result);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved successfully')),
      );
    }
  }

  void _showChangePasswordBottomSheet() {
    final formKey = GlobalKey<FormState>();
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final verifyPasswordController = TextEditingController();
    
    bool isPasswordVisible = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Klavyenin içeriği yukarı itebilmesi için şart
      backgroundColor: const Color(0xFF1E1E38),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setBottomSheetState) {
            return Padding(
              // Klavye açıldığında içeriğin klavyenin üstünde kalmasını sağlar
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Üstteki tutamaç çizgisi - Lila tonuna uyarlandı
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFF9A7EF1).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Başlık rengi koyu zeminde net okunması için BEYAZ yapıldı
                    const Text(
                      'Change Password',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 20),

                    // Current Password Field
                    TextFormField(
                      controller: oldPasswordController,
                      obscureText: !isPasswordVisible,
                      style: const TextStyle(color: Color(0xFF1E1E38)),
                      decoration: InputDecoration(
                        hintText: 'Current password',
                        hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                        filled: true,
                        fillColor: const Color(0xFFF0EFF5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                    
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: const Color(0xFF1E1E38),
                        ),
                        onPressed: () {
                          setBottomSheetState(() {
                            isPasswordVisible = !isPasswordVisible;
                          });
                        },
                      ),
                    ),
                    // Alanın altındaki uyarı mesajı buradaki validator ile tetiklenir:
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Current password is required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // New Password Field
                  TextFormField(
                    controller: newPasswordController,
                    obscureText: !isPasswordVisible,
                    style: const TextStyle(color: Color(0xFF1E1E38)),
                    decoration: InputDecoration(
                      hintText: 'New password',
                      hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                      filled: true,
                      fillColor: const Color(0xFFF0EFF5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "New password is required";
                      }
                      if (value.trim().length < 6) {
                        return "Password must be at least 6 characters long";
                      }
                      if (value.trim() == oldPasswordController.text.trim()) {
                        return "New password cannot be the same as current password";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Verify New Password Field
                  TextFormField(
                    controller: verifyPasswordController,
                    obscureText: !isPasswordVisible,
                    style: const TextStyle(color: Color(0xFF1E1E38)),
                    decoration: InputDecoration(
                      hintText: 'Verify new password',
                      hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                      filled: true,
                      fillColor: const Color(0xFFF0EFF5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please verify your new password";
                      }
                      if (value.trim() != newPasswordController.text.trim()) {
                        return "Passwords do not match";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Butonlar Row'u
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Cancel', 
                            style: TextStyle(color: Color(0xFFEDE9F8), fontWeight: FontWeight.w600)
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            // Save butonuna basılınca formKey üzerindeki tüm validator'ları tetikler
                            if (formKey.currentState!.validate()) {
                              String oldPass = oldPasswordController.text.trim();
                              String newPass = newPasswordController.text.trim();

                              final response = await ApiService.changePassword(widget.userId, oldPass, newPass);

                              if (response['success'] == true) {
                                Navigator.pop(context); // Bottom sheet'i kapat
                                _showCustomSnackBar("Password updated successfully!", isError: false);
                              } else {
                                // Eğer yanlış mevcut şifre gibi backend'den hata dönerse bottom sheet kapanmadan önce SnackBar yerine diyalog üstünde de gösterebiliriz, ya da kapatıp gösterebiliriz:
                                Navigator.pop(context);
                                _showCustomSnackBar(response['message'] ?? 'Failed to update password', isError: true);
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF9A7EF1),
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          },
        );
      },
    );
  }

  Future<void> showLogoutDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white, // Dialog içi: standart beyaz
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Logout',
            style: TextStyle(color: Color(0xFF1E1E38), fontWeight: FontWeight.w600)
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: Color(0xFF6B6B80)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: Color(0xFF9A7EF1), fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E1E38),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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

  void logout() async {
  // Yerel hafızayı temizler
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    //  Hafızadaki token'ı al 
    final String? token = prefs.getString('token');

    // Backend tarafındaki session'ı sil
    if (token != null) {
      await ApiService.logout(token);
  }
    await prefs.clear(); // Tüm verileri siler

  //  Kullanıcıyı Login sayfasına yönlendir ve geçmişi temizler
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false, // Geri dönme butonunu deaktif eder
    );
  }

  void _showCustomSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar(); // Varsa eski uyarımı temizle
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.redAccent.shade400 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating, // Havada asılı durmasını sağlar
        margin: const EdgeInsets.all(16), // Kenarlardan boşluk vererek oval kart yapar
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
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
        foregroundColor: const Color(0xFF1E1E38),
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
              onTap: _showChangePasswordBottomSheet,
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