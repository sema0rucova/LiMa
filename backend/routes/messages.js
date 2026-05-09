const express = require("express");
const router = express.Router();
const Message = require("../models/Message");
const Conversation = require("../models/Conversation");

// GET /messages/:conversationId (Mesaj Geçmişini Getirir)
router.get("/:conversationId", async (req, res) => {
  try {
    const { conversationId } = req.params;

    // Mesajları bul ve tarihe göre (eskiden yeniye) sırala
    const messages = await Message.find({ conversation_id: conversationId })
      .sort({ createdAt: 1 }); 

    res.json(messages);
  } catch (error) {
    res.status(500).json({ message: "Mesaj geçmişi yüklenemedi" });
  }
});

// Mesaj Gönder, Sohbet Yoksa Oluştur, Yanıtla ve Düzelt
router.post("/send", async (req, res) => {
  try {
    const { sender_id, receiver_id, message_content, reply_to, correction } = req.body;

    // 1. Eksik Veri Kontrolü (400 Bad Request)
    if (!sender_id || !receiver_id || !message_content) {
      return res.status(400).json({ 
        message: "Eksik bilgi gönderildi. sender_id, receiver_id ve message_content zorunludur." 
      });
    }

    let conversation = await Conversation.findOne({
      participants: { $all: [sender_id, receiver_id] }
    });

    if (!conversation) {
      conversation = new Conversation({
        participants: [sender_id, receiver_id]
      });
      await conversation.save();
    }

    const newMessage = new Message({
      conversation_id: conversation._id,
      sender_id,
      message_content,
      reply_to: reply_to || null,
      correction: correction || null
    });

    await newMessage.save();
    res.status(201).json(newMessage);

  } catch (error) {
    // 2. Teknik Hata Detayı (Geliştirici için terminale, kullanıcı için genel mesaj)
    console.error("Mesaj Gönderme Hatası Detayı:", error);
    res.status(500).json({ 
      message: "Sunucu tarafında bir hata oluştu.",
      error: error.message // Sadece test aşamasında açık bırakmak iyidir
    });
  }
});

module.exports = router;