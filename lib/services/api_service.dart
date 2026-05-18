import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "http://localhost:5000"; 

  // 1. Keşfet: Senin Core Logic'ini burada çağırıyoruz
  static Future<List<dynamic>> getDiscover(String userId) async {
    final response = await http.get(Uri.parse('$baseUrl/users/discover?userId=$userId'));
    if (response.statusCode == 200) {
      return json.decode(response.body)['results'];
    } else {
      throw Exception('Eşleşmeler yüklenemedi');
    }
  }

  
  static Future<Map<String, dynamic>?> sendMessage(Map<String, dynamic> messageData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/messages/send'),
        headers: {"Content-Type": "application/json"},
        body: json.encode(messageData),
      );
      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Send Message Error: ${response.body}');
      }
    } catch (e) {
      print("Network Error: $e");
      return null; // Hata durumunda null dönebiliriz
    }
  }
    
  static Future<List<dynamic>> getMessages(String conversationId) async {
    final response = await http.get(Uri.parse('$baseUrl/messages/$conversationId'));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Mesajlar yüklenemedi');
    }
  }

  static Future<Map<String, dynamic>> signUp(Map<String, dynamic> userData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/signup'), // Backend'deki doğru route neyse onu yaz
      headers: {"Content-Type": "application/json"},
      body: json.encode(userData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else{
      throw Exception('Kayıt başarısız: ${response.body}');
    }
  }

  // lib/services/api_service.dart içine ekle
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "email": email,
        "password": password,
      }),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      // Hata mesajını backend'den gelen JSON'dan al
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Login failed');
    }
  }

  // api_service.dart
  static Future<bool> logout(String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"token": token}), // Silinecek token'ı gönder
    );
      return response.statusCode == 200;
  }   catch (e) {
      print("Logout Error: $e");
      return false;
    }
  }


  static Future<void> saveUserSession(String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', userId);
    await prefs.setBool('isLoggedIn', true);
  }


  static Future<bool> updateUsername(String userId, String newUsername) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/auth/update-username/$userId'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"username": newUsername}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print("Update Error: $e");
      return false;
    }
  }

  static Future<bool> updateTargetLanguageLevel(String userId, String newLevel) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/auth/update-level/$userId'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"target_language_level": newLevel}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print("Update Level Error: $e");
      return false;
    }
  }

  static Future<Map<String, dynamic>> changePassword(String userId, String oldPassword, String newPassword) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/auth/change-password/$userId'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "oldPassword": oldPassword,
          "newPassword": newPassword,
        }),
      );

      // Backend'den gelen cevabı map olarak dönüyorum ki hata mesajlarını arayüzde gösterebileyim
      return {
        "success": response.statusCode == 200,
        "message": json.decode(response.body)['error'] ?? json.decode(response.body)['message'] ?? ''
      };
    } catch (e) {
      print("Change Password Error: $e");
      return {"success": false, "message": "Network error occurred."};
    }
  }

  static Future<String?> findConversation(String myId, String otherId) async {
    final response = await http.get(Uri.parse("$baseUrl/messages/find/$myId/$otherId"));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['conversationId'];
  }
     return null;
}

  static Future<List<dynamic>> getConversations(String userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/messages/conversations/$userId'),
      headers: {"Content-Type": "application/json"},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Konuşmalar yüklenemedi');
    }
  }


  static Future<bool> blockUser(String myUserId, String blockUserId) async {
  try {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/block'),
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "userId": myUserId,
        "blockId": blockUserId,
      }),
    );
    return response.statusCode == 200;
  } catch (e) {
    print("Block Error: $e");
    return false;
  }
}
   

   static Future<bool> checkBlockStatus(String myId, String otherId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/check-block/$myId/$otherId'),
    );
      if (response.statusCode == 200) {
        return json.decode(response.body)['isBlocked'] ?? false;
    }
      return false;
  }   catch (e) {
      print("Check Block Error: $e");
      return false;
  }
}

   static Future<bool> unblockUser(String myUserId, String unblockUserId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/unblock'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "userId": myUserId,
          "unblockId": unblockUserId,
      }),
    );
      return response.statusCode == 200;
  }   catch (e) {
      print("Unblock Error: $e");
      return false;
  }
} 

  static Future<bool> suggestCorrection(String messageId, String correctionText) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/messages/correct/$messageId'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"correction": correctionText}),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Correction Error: $e");
      return false;
    }
  }

  // Şifre Sıfırlama 1. Adım: Bilgileri Doğrula
  static Future<Map<String, dynamic>> verifyRecovery(String email, String nativeLanguage) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verify-recovery'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "email": email,
          "native_language": nativeLanguage,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {"success": false, "error": e.toString()};
    }
  }

  // Şifre Sıfırlama 2. Adım: Yeni Şifreyi Gönder
  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String nativeLanguage,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/reset-password'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "email": email,
          "native_language": nativeLanguage,
          "newPassword": newPassword,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {"success": false, "error": e.toString()};
    }
  }
}