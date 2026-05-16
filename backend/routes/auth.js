const express = require("express");
const router = express.Router();
const User = require("../models/User");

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

    // 3. Başarılıysa kullanıcı bilgilerini dön
    res.status(200).json({
      message: "Login successful",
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

module.exports = router;