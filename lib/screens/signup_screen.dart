import 'package:flutter/material.dart';
import 'profile_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import '../services/api_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController verifyPasswordController = TextEditingController();

  String? selectedNativeLanguage;
  String? selectedTargetLanguage;
  String? selectedTargetLanguageLevel;

  bool isPasswordHidden = true;
  bool isVerifyPasswordHidden = true;
  bool showSelectionErrors = false;

  final List<String> languages = [
    'English',
    'Turkish',
    'German',
    'French',
    'Spanish',
    'Italian',
    'Arabic',
    'Russian',
    'Chinese',
    'Japanese',
    'Korean',
    'Portuguese',
    'Persian',
    'Hindi',
  ];

  final List<String> languageLevels = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Fluent',
  ];

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    verifyPasswordController.dispose();
    super.dispose();
  }

  void openLanguagePicker({
    required String title,
    required Function(String) onSelected,
  }) {
    final TextEditingController searchController = TextEditingController();
    List<String> filteredLanguages = List.from(languages);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SizedBox(
                height: 500,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search language...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (value) {
                        setModalState(() {
                          filteredLanguages = languages
                              .where(
                                (language) => language
                                    .toLowerCase()
                                    .contains(value.toLowerCase()),
                              )
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: filteredLanguages.isEmpty
                          ? const Center(
                              child: Text('No language found.'),
                            )
                          : ListView.builder(
                              itemCount: filteredLanguages.length,
                              itemBuilder: (context, index) {
                                final language = filteredLanguages[index];
                                return ListTile(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  title: Text(language),
                                  onTap: () {
                                    onSelected(language);
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            ),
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

  bool isLoading = false;

  Future<void> handleSignup() async {
    setState(() => isLoading = true); // Yükleniyor...

    final isFormValid = _formKey.currentState!.validate();

    final areSelectionsValid = selectedNativeLanguage != null &&
        selectedTargetLanguage != null &&
        selectedTargetLanguageLevel != null;

    if (!isFormValid || !areSelectionsValid) {
      setState(() => isLoading = false);
      return;
    }
    
    if (selectedNativeLanguage == selectedTargetLanguage) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Native language and target language cannot be the same.',
          ),
        ),
      );
      return;
    }

    try {
      // Verileri bir harita (Map) yapısında hazırla
      final userData = {
        "username": usernameController.text.trim(),
        "email": emailController.text.trim(),
        "password": passwordController.text, // Backend'de User modelindeki alanlarla aynı olmalı
        "native_language": selectedNativeLanguage,
        "target_language": selectedTargetLanguage,
        "target_language_level": selectedTargetLanguageLevel,
      };

      // 1. Backend'den dönen cevabı değişken olarak alıyoruz
      final response = await ApiService.signUp(userData);

      // 2. Backend'in gönderdiği 'user' objesinin içindeki ID'yi alıyoruz
      final newUser = response['user'];
      final dynamicUserId = newUser['_id']; // MongoDB varsayılan olarak _id döner

      // 3. Başarılıysa ana ekrana yönlendir
      if (!mounted) return;
    
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => const LoginScreen(),
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created successfully! Please login.')),
      );
  } catch (e) {
      setState(() => isLoading = false); // Hata olursa yüklemeyi durdur
      // Hata durumunda kullanıcıya göster
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    }
  }

  Widget buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 16),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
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
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: const Color(0xFFF5F2FF),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: const Color(0xFF1E1E38)) : null,
        suffixIcon: suffixIcon,
        errorStyle: const TextStyle(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
      ),
    );
  }

  Widget buildLanguageSelector({
    required String title,
    required String? selectedValue,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F2FF),
          borderRadius: BorderRadius.circular(14),
          border: showSelectionErrors && selectedValue == null
              ? Border.all(color: Colors.red)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selectedValue ?? title,
              style: TextStyle(
                fontSize: 16,
                color:
                    selectedValue == null ? Colors.grey.shade600 : Colors.black,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: Color(0xFF1E1E38)),
          ],
        ),
      ),
    );
  }

  Widget buildSelectionError(String message, bool showError) {
    if (!showError) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.red,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget buildTargetLanguageLevelDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedTargetLanguageLevel,
      decoration: InputDecoration(
        hintText: 'Select target language level',
        filled: true,
        fillColor: const Color(0xFFF5F2FF),
        errorStyle: const TextStyle(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
      ),
      items: languageLevels.map((level) {
        return DropdownMenuItem<String>(
          value: level,
          child: Text(level),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          selectedTargetLanguageLevel = value;
        });
      },
      validator: (value) {
        if (showSelectionErrors && value == null) {
          return 'Please select target language level';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account'),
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
                const SizedBox(height: 10),
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Create your account and start your language journey.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 24),

                buildLabel('Username'),
                buildTextField(
                  controller: usernameController,
                  hintText: 'Enter your username',
                  prefixIcon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Username is required';
                    }
                    return null;
                  },
                ),

                buildLabel('Email Address'),
                buildTextField(
                  controller: emailController,
                  hintText: 'Enter your email',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }

                    // Düzenli ifade (Regex) kontrolü
                    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
                    
                    if (!emailRegex.hasMatch(value.trim())){
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),

                buildLabel('Password'),
                buildTextField(
                  controller: passwordController,
                  hintText: 'Enter your password',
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
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters long'; // 6 karakterden azsa
                    }
                    return null;
                  },
                ),

                buildLabel('Verify Password'),
                buildTextField(
                  controller: verifyPasswordController,
                  hintText: 'Re-enter your password',
                  obscureText: isVerifyPasswordHidden,
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      isVerifyPasswordHidden
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        isVerifyPasswordHidden = !isVerifyPasswordHidden;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please verify your password';
                    }
                    if (value != passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),

                buildLabel('Native Language'),
                buildLanguageSelector(
                  title: 'Select native language',
                  selectedValue: selectedNativeLanguage,
                  onTap: () {
                    openLanguagePicker(
                      title: 'Select Native Language',
                      onSelected: (language) {
                        setState(() {
                          selectedNativeLanguage = language;
                        });
                      },
                    );
                  },
                ),
                buildSelectionError(
                  'Please select native language',
                  showSelectionErrors && selectedNativeLanguage == null,
                ),

                buildLabel('Target Language'),
                buildLanguageSelector(
                  title: 'Select target language',
                  selectedValue: selectedTargetLanguage,
                  onTap: () {
                    openLanguagePicker(
                      title: 'Select Target Language',
                      onSelected: (language) {
                        setState(() {
                          selectedTargetLanguage = language;
                        });
                      },
                    );
                  },
                ),
                buildSelectionError(
                  'Please select target language',
                  showSelectionErrors && selectedTargetLanguage == null,
                ),

                buildLabel('Target Language Level'),
                buildTargetLanguageLevelDropdown(),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : handleSignup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E1E38),
                      disabledBackgroundColor: const Color(0xFF1E1E38).withOpacity(0.4), // Devre dışıyken renk
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                    : const Text(
                      'Create Account',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),  
                        );
                      },
                      child: const Text('Login'),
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