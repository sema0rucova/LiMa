import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'home_screen.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isPasswordHidden = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> handleLogin() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;

    try {
      // API'ye istek gönder
      final response = await ApiService.login(
        emailController.text.trim(),
        passwordController.text,
      );

      final userData = response['user'];
      final String token = response['token']; // Backend'den gelen yeni token

// SHARPED PREFERENCES - VERİLERİ KAYDET
    // Bu kısım, uygulama kapansa bile kullanıcının login kalmasını sağlar
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('token', token); // Logout için bu şart!
    
    // main.dart dosyasının açılışta okuduğu bilgileri de kaydedelim:
    await prefs.setString('userId', userData['id'] ?? userData['_id']);
    await prefs.setString('username', userData['username']);
    await prefs.setString('nativeLanguage', userData['native_language']);
    await prefs.setString('targetLanguage', userData['target_language']);
    await prefs.setString('targetLanguageLevel', userData['target_language_level']);

    if (!mounted) return;

      // Başarılı girişten sonra HomeScreen'e veritabanından gelen gerçek bilgileri yolla
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            initialIndex: 2,
            userId: userData['id'] ?? userData['_id'], // Backend'den gelen user ID'sini kullan
            username: userData['username'], // Backend'den gelen username alanını kullan
            nativeLanguage: userData['native_language'],
            targetLanguage: userData['target_language'],
            targetLanguageLevel: userData['target_language_level'],
            
          ),
        ),
      );
    } catch (e) {
      // Hata durumunda kullanıcıya bilgi ver
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } 
  }

  void _showForgotPasswordBottomSheet() {
    final formKey = GlobalKey<FormState>();
    final emailForgotController = TextEditingController();
    final newPasswordController = TextEditingController();
    final verifyPasswordController = TextEditingController();
    
    String? selectedNativeLanguage; // Doğrulama için kullanılacak gizli soru
    bool isVerified = false;
    bool isPasswordVisible = false;
    String? sheetError; // Panel içinde gösterilecek dinamik hata mesajı değişkeni

    // Signup ekranındaki dil listesinin aynısı
    final List<String> languages = [
      'English', 'Turkish', 'German', 'French', 'Spanish', 
      'Italian', 'Arabic', 'Azerbaijani','Persian', 'Russian', 'Chinese', 'Japanese', 
      'Korean', 'Portuguese', 'Hindi',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E38), // Derin Lacivert Gece Modu Paneli
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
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
                    // Üst çizgi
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
                    Text(
                      isVerified ? 'Reset Password' : 'Account Recovery',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isVerified 
                        ? 'Choose a strong new password for your account.'
                        : 'Verify your account details to reset your password.',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                    ),
                    const SizedBox(height: 20),

                    // 1. ADIM: DOĞRULAMA FORMU
                    if (!isVerified) ...[
                      // Email Girişi
                      TextFormField(
                        controller: emailForgotController,
                        style: const TextStyle(color: Color(0xFF1E1E38)),
                        decoration: InputDecoration(
                          hintText: 'Enter your registered email',
                          hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                          filled: true,
                          fillColor: const Color(0xFFF0EFF5), // Kontrastı yüksek lila-gri slate
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF1E1E38)),
                        ),
                        validator: (value) => (value == null || value.isEmpty) ? "Email is required" : null,
                      ),
                      const SizedBox(height: 16),
                      
                      // Güvenlik Sorusu: Native Language Dropdown
                      DropdownButtonFormField<String>(
                        value: selectedNativeLanguage,
                        dropdownColor: const Color(0xFFF0EFF5),
                        style: const TextStyle(color: Color(0xFF1E1E38), fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'Select your native language',
                          hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                          filled: true,
                          fillColor: const Color(0xFFF0EFF5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          prefixIcon: const Icon(Icons.language_outlined, color: Color(0xFF1E1E38)),
                        ),
                        items: languages.map((lang) {
                          return DropdownMenuItem<String>(value: lang, child: Text(lang));
                        }).toList(),
                        onChanged: (value) => setSheetState(() => selectedNativeLanguage = value),
                        validator: (value) => value == null ? 'Please select your native language' : null,
                      ),
                    ],

                    // 2. ADIM: YENİ ŞİFRE FORMU
                    if (isVerified) ...[
                      // Yeni Şifre
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: !isPasswordVisible,
                        style: const TextStyle(color: Color(0xFF1E1E38)),
                        decoration: InputDecoration(
                          hintText: 'Enter new password',
                          hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                          filled: true,
                          fillColor: const Color(0xFFF0EFF5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1E1E38)),
                        ),
                        validator: (value) => (value == null || value.length < 6) ? "Must be at least 6 characters" : null,
                      ),
                      const SizedBox(height: 12),
                      
                      // Şifre Tekrar
                      TextFormField(
                        controller: verifyPasswordController,
                        obscureText: !isPasswordVisible,
                        style: const TextStyle(color: Color(0xFF1E1E38)),
                        decoration: InputDecoration(
                          hintText: 'Re-enter new password',
                          hintStyle: TextStyle(color: const Color(0xFF1E1E38).withOpacity(0.5)),
                          filled: true,
                          fillColor: const Color(0xFFF0EFF5),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1E1E38)),
                        ),
                        validator: (value) {
                          if (value != newPasswordController.text) return "Passwords do not match";
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 20),

                    // PANEL İÇİ HATA MESAJI ALANI
                    if (sheetError != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, left: 4),
                        child: Text(
                          sheetError!,
                          style: const TextStyle(
                            color: Colors.redAccent, 
                            fontSize: 14, 
                            fontWeight: FontWeight.w600
                          ),
                        ),
                      ),
                    ],

                    // BUTONLAR
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel', style: TextStyle(color: Color(0xFFEDE9F8), fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState!.validate()) {
                                // İstek başlamadan önce eski hataları temizleyelim
                                setSheetState(() => sheetError = null);

                                if (!isVerified) {
                                  // GERÇEK API: 1. ADIM (DOĞRULAMA)
                                  final res = await ApiService.verifyRecovery(
                                    emailForgotController.text.trim(),
                                    selectedNativeLanguage!,
                                  );

                                  if (res['success'] == true) {
                                    setSheetState(() {
                                      isVerified = true; // Doğrulama başarılı, şifre ekranına geç
                                      sheetError = null; // Hatayı sıfırla
                                    });
                                  } else {
                                    // Hata varsa SnackBar yerine doğrudan ekrana lila/lacivert uyumlu basar
                                    setSheetState(() {
                                      sheetError = res['error'] ?? res['message'] ?? "Verification failed.";
                                    });
                                  }
                                } else {
                                  // GERÇEK API: 2. ADIM (ŞİFRE DEĞİŞTİRME)
                                  final res = await ApiService.resetPassword(
                                    email: emailForgotController.text.trim(),
                                    nativeLanguage: selectedNativeLanguage!,
                                    newPassword: newPasswordController.text,
                                  );

                                  if (res['success'] == true) {
                                    Navigator.pop(context); // Bottom sheet'i kapat
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("Password reset successfully! Please login."),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  } else {
                                    setSheetState(() {
                                      sheetError = res['error'] ?? res['message'] ?? "Failed to reset password.";
                                    });
                                  }
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF9A7EF1), // Canlı Lila Buton Gövdesi
                                minimumSize: const Size(double.infinity, 52),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0, // Flat premium modern tasarım
                              ),
                              child: Text(
                                isVerified ? 'Reset Password' : 'Verify Details',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                              ),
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


  Widget buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
    IconData? prefixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: const Color(0xFFF5F2FF),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: const Color(0xFF1E1E38)) : null,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        title: const Text("Login"),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                const Text(
                  "Welcome Back",
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E38)
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  "Login to continue your language journey.",
                  style: const TextStyle(color: Color(0xFF6B6B80)),
                ),

                const SizedBox(height: 30),

                // EMAIL
                const Text(
                  "Email Address",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),

                buildTextField(
                  controller: emailController,
                  hintText: "Enter your email",
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Email is required";
                    }
                    if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$')
                        .hasMatch(value.trim())) {
                      return "Enter valid email";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // PASSWORD
                const Text(
                  "Password",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),

                buildTextField(
                  controller: passwordController,
                  hintText: "Enter your password",
                  obscureText: isPasswordHidden,
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      isPasswordHidden
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        isPasswordHidden = !isPasswordHidden;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Password is required";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),

                // FORGOT PASSWORD
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showForgotPasswordBottomSheet, // Yazdığımız fonksiyonu buraya bağlıyoruz!
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(color: Color(0xFF9A7EF1), fontWeight: FontWeight.w600), // Şık bir lila link rengi
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // LOGIN BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E1E38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "Login",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // SIGN UP REDIRECT
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account?"),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignupScreen(),
                          ),
                        );
                      },
                      child: const Text("Sign Up", style: TextStyle(color: Color(0xFF9A7EF1), fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}