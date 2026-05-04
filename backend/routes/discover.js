const express = require("express");
const router = express.Router();
const User = require("../models/User");

// GET /users/discover?userId=...
router.get("/discover", async (req, res) => {
  try {
    const { userId } = req.query; // Giriş yapan kullanıcının ID'si
    
    // 1. Kendi dillerimi buluyorum
    const me = await User.findById(userId);
    if (!me) return res.status(404).json({ message: "Kullanıcı bulunamadı" });

    // 2. SAĞLAM MATCH LOGIC (Senin Core Logic görevin)[cite: 1, 4]:
    // Benim hedefim onun ana dili OLMALI VE onun hedefi benim ana dilim OLMALI.
    const matches = await User.find({
      _id: { $ne: userId }, // Kendimi listede görmeyim
      native_language: me.target_language,
      target_language: me.native_language
    })
    .select("username native_language target_language target_language_level") // Güvenlik için şifreyi çekme[cite: 1]
    .limit(20);

    res.json(matches);
  } catch (error) {
    res.status(500).json({ message: "Sunucu hatası" });
  }
});

module.exports = router;