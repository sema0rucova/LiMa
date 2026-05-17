const express = require("express");
const router = express.Router();
const User = require("../models/User");

// GET /users/discover?userId=...
router.get("/discover", async (req, res) => {
  try {
    const { userId } = req.query; // Giriş yapan kullanıcının ID'si
    
    // 1. Girdi Kontrolü (400 Bad Request)
    // Eğer userId hiç gönderilmezse sistem boş yere veritabanına gitmesin.
    if (!userId) {
      return res.status(400).json({ 
        message: "Eksik parametre: 'userId' query parametresi zorunludur." 
      });
    }

    // 2. Kendi dillerimi buluyorum
    const me = await User.findById(userId);
    
    // Eğer ID yanlışsa veya kullanıcı silindiyse 404 dönüyoruz.
    if (!me) {
      return res.status(404).json({ message: "Sorgulayan kullanıcı bulunamadı." });
    }

    // 3. SAĞLAM MATCH LOGIC (Core Logic):
    const matches = await User.find({
      _id: { $ne: userId ,$nin: me.blockedUsers }, 
      native_language: me.target_language,
      target_language: me.native_language
    })
    .select("username native_language target_language target_language_level") 
    .limit(20)
    .lean(); // Performans için: Verileri sadece 'okunabilir' (düz obje) olarak getirir.

    // 4. Boş Sonuç Kontrolü
    // Eğer eşleşme yoksa 200 döneriz ama boş bir liste olduğunu belirtiriz.
    res.json({
      count: matches.length,
      results: matches
    });

  } catch (error) {
    // 5. Teknik Hata Detayı (Geliştirici takibi için terminale log)
    console.error("Discover API Hatası:", error);
    res.status(500).json({ 
      message: "Eşleşmeler getirilirken bir sunucu hatası oluştu.",
      error: process.env.NODE_ENV === 'development' ? error.message : undefined 
    });
  }
});

module.exports = router;