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

module.exports = router;