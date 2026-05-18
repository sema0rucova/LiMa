const express = require("express");
const router = express.Router();
const crypto = require("crypto");// Token üretmek için Node.js'in kendi paketidir
const User = require("../models/User");
const Session = require("../models/Session");

// TEST rotası
router.get("/test", (req, res) => res.send("Auth çalışıyor"));

// KAYIT (Signup) rotası
router.post("/signup", async (req, res) => {
  try {
    const { username, email, password, native_language, target_language, target_language_level } = req.body;

    // Yeni kullanıcıyı oluştur
    const newUser = new User({
      username,
      email,
      password, // Gerçek projede bunu 'bcrypt' ile şifrelemelisin
      native_language,
      target_language,
      target_language_level
    });

    // MongoDB'ye kaydet
    await newUser.save();

    res.status(201).json({ message: "Kullanıcı başarıyla oluşturuldu", user: newUser });
  } catch (error) {
    res.status(400).json({ error: "Kayıt sırasında hata oluştu: " + error.message });
  }
});

// LOGIN rotası
router.post("/login", async (req, res) => {
  try {
    const { email, password } = req.body;

    // 1. Kullanıcıyı e-posta adresine göre bul
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(404).json({ error: "User not found" });
    }

    // 2. Şifreyi kontrol et (Gerçek projede bcrypt.compare kullanılmalı)
    if (user.password !== password) {
      return res.status(401).json({ error: "Invalid password" });
    }

    // 1. RASTGELE TOKEN OLUŞTURMA
    const token = crypto.randomBytes(40).toString("hex");

    // 2. OTURUMU VERİTABANINA KAYDETME
    const newSession = new Session({
      userId: user._id,
      token: token});
    
    await newSession.save();

    // 3. TOKEN VE KULLANICI BİLGİLERİNİ DÖN
    res.status(200).json({
      message: "Login successful",
      token: token, // Flutter bu token'ı SharedPrefs'e kaydetmeli
      user: {
        id: user._id,
        username: user.username,
        native_language: user.native_language,
        target_language: user.target_language,
        target_language_level: user.target_language_level
      }
    });
  } catch (error) {
    res.status(500).json({ error: "Server error: " + error.message });
  }
});


// LOGOUT ROTASI
router.post("/logout", async (req, res) => {
  try {
    const { token } = req.body; // Flutter'dan gelen geçersiz kılınacak token

    if (!token) {
      return res.status(400).json({ success: false, error: "Token is required for logout" });
    }

    // Veritabanındaki o spesifik oturum kaydını sil
    const result = await Session.findOneAndDelete({ token: token });

    if (result) {
      res.status(200).json({ success: true, message: "Session deleted from DB" });
    } else {
      res.status(404).json({ success: false, error: "Session not found" });
    }
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// KULLANICI GÜNCELLEME (Username update) rotası
router.patch("/update-username/:id", async (req, res) => {
  try {
    const { username } = req.body; // Flutter'dan gelen yeni kullanıcı adı
    const userId = req.params.id;  // URL'den gelen kullanıcı ID'si

    // Veritabanında kullanıcıyı bul ve güncelle
    const updatedUser = await User.findByIdAndUpdate(
      userId,
      { username: username },
      { new: true } // Güncellenmiş halini geri döndür
    );

    if (!updatedUser) {
      return res.status(404).json({ error: "User not found" });
    }

    res.status(200).json({ 
      message: "Username updated successfully", 
      user: updatedUser 
    });
  } catch (error) {
    res.status(500).json({ error: "Update failed: " + error.message });
  }
});

// KULLANICI DİL SEVİYESİ GÜNCELLEME (Target Language Level update) rotası
router.patch("/update-level/:id", async (req, res) => {
  try {
    const { target_language_level } = req.body; // Flutter'dan gelen yeni seviye
    const userId = req.params.id;               // URL'den gelen kullanıcı ID'si

    // User.js modelindeki enum kontrolü: ["Beginner", "Intermediate", "Advanced", "Fluent"]
    // Gelen değerin geçerli olup olmadığını kontrol et
    const validLevels = ["Beginner", "Intermediate", "Advanced", "Fluent"];
    if (!validLevels.includes(target_language_level)) {
      return res.status(400).json({ error: "Invalid language level value" });
    }

    // Veritabanında güncelleme işlemini yap
    const updatedUser = await User.findByIdAndUpdate(
      userId,
      { target_language_level: target_language_level },
      { new: true } // Güncellenmiş dökümanı geri dön
    );

    if (!updatedUser) {
      return res.status(404).json({ error: "User not found" });
    }

    res.status(200).json({ 
      message: "Language level updated successfully", 
      user: updatedUser 
    });
  } catch (error) {
    res.status(500).json({ error: "Update failed: " + error.message });
  }
});

// ŞİFRE GÜNCELLEME (Change Password) rotası
router.patch("/change-password/:id", async (req, res) => {
  try {
    const { oldPassword, newPassword } = req.body; // Flutter'dan gelen şifreler
    const userId = req.params.id;                  // URL'den gelen kullanıcı ID'si

    // 1. Kullanıcıyı veritabanında bul
    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ error: "User not found" });
    }

    // 2. Eski şifre doğru mu kontrol et
    // (İleride bcrypt kullanırsan burayı bcrypt.compare ile değiştirmelisin)
    if (user.password !== oldPassword) {
      return res.status(401).json({ error: "Current password is incorrect" });
    }

    // 3. Yeni şifreyi güncelle ve kaydet
    user.password = newPassword;
    await user.save();

    res.status(200).json({ message: "Password changed successfully" });
  } catch (error) {
    res.status(500).json({ error: "Password update failed: " + error.message });
  }
});

// Kullanıcı Engelleme Rotası
router.post("/block", async (req, res) => {
  try {
    const { userId, blockId } = req.body; // userId: engelleyen, blockId: engellenen

    await User.findByIdAndUpdate(userId, {
      $addToSet: { blockedUsers: blockId } // $addToSet tekrar eklenmesini önler
    });

    res.status(200).json({ message: "Kullanıcı başarıyla engellendi." });
  } catch (error) {
    res.status(500).json({ error: "Engelleme sırasında hata oluştu." });
  }
});


// İki kullanıcı arasındaki engelleme durumunu kontrol et
router.get("/check-block/:myId/:otherId", async (req, res) => {
  try {
    const { myId, otherId } = req.params;

    // Her iki kullanıcıyı da veritabanından çekiyoruz
    const me = await User.findById(myId);
    const other = await User.findById(otherId);

    // Kullanıcılar bulunamazsa hata dön (çökme önleyici)
    if (!me || !other) {
      return res.status(404).json({ error: "User not found" });
    }

    // BEN onu engelledim mi?
    const iBlocked = me.blockedUsers.some(id => id.toString() === otherId.toString());
    // O BENİ engelledi mi?
    const amIBlocked = other.blockedUsers.some(id => id.toString() === myId.toString());

    // Eğer taraflardan biri diğerini engellediyse sonuç 'true' döner
    res.status(200).json({ 
      iBlocked: iBlocked, 
      amIBlocked: amIBlocked 
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});


  // Unblock User Rotası
router.post("/unblock", async (req, res) => {
  try {
    const { userId, unblockId } = req.body;

    await User.findByIdAndUpdate(userId, {
      $pull: { blockedUsers: unblockId } // Listeden ID'yi çıkarır
    });

    res.status(200).json({ message: "User unblocked successfully." });
  } catch (error) {
    res.status(500).json({ error: "Unblock failed." });
  }
});

// Forgot Password İşlemi için iki adımlı rota
// 1. Adım: Hesap Detaylarını Doğrulama (E-posta ve Ana Dil uyuşuyor mu?)
router.post("/verify-recovery", async (req, res) => {
  try {
    const { email, native_language } = req.body;

    // Küçük/büyük harf hatalarını önlemek için trim ve toLowerCase kullanıyoruz
    const user = await User.findOne({ 
      email: email.trim().toLowerCase(), 
      native_language: native_language 
    });

    if (!user) {
      return res.status(404).json({ 
        success: false, 
        error: "Account details could not be verified." 
      });
    }

    res.status(200).json({ success: true, message: "Account verified successfully." });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 2. Adım: Yeni Şifreyi Kaydetme
router.post("/reset-password", async (req, res) => {
  try {
    const { email, native_language, newPassword } = req.body;

    // Güvenlik amacıyla bilgileri işlem esnasında tekrar doğrula
    const user = await User.findOne({ 
      email: email.trim().toLowerCase(), 
      native_language: native_language 
    });

    if (!user) {
      return res.status(404).json({ 
        success: false, 
        error: "Security verification failed." 
      });
    }

    // Mevcut auth.js yapınızla %100 uyumlu olması için şifreyi düz metin olarak güncelliyoruz
    user.password = newPassword;
    await user.save();

    res.status(200).json({ success: true, message: "Password reset successfully." });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
});

module.exports = router;