const express = require("express");
const router = express.Router();
const Message = require("../models/Message");
const Conversation = require("../models/Conversation");

// 1. Belirli bir konuşmanın mesajlarını getir (Mesaj Geçmişi)
router.get("/:conversationId", async (req, res) => {
  try {
    const messages = await Message.find({ 
      conversation_id: req.params.conversationId 
    }).sort({ createdAt: 1 }); 
    res.json(messages);
  } catch (error) {
    res.status(500).json({ message: "Mesaj geçmişi yüklenemedi", error: error.message });
  }
});

// 2. Kullanıcının tüm konuşmalarını getir (Chat Listesi için)
router.get("/conversations/:userId", async (req, res) => {
  try {
    const conversations = await Conversation.find({
      participants: req.params.userId
    }).populate("participants", "username"); 
    res.json(conversations);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 3. İki kullanıcı arasında konuşma ID'sini bul
router.get("/find/:senderId/:receiverId", async (req, res) => {
  try {
    const { senderId, receiverId } = req.params;
    let conversation = await Conversation.findOne({
      participants: { $all: [senderId, receiverId] }
    });

    if (conversation) {
      res.json({ conversationId: conversation._id });
    } else {
      res.status(404).json({ message: "Henüz bir konuşma yok" });
    }
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// 4. Mesaj Gönder, Sohbet Oluştur ve Soket Yayını
router.post("/send", async (req, res) => {
  try {
    // DÜZELTME: reply_to değişkenini req.body'den almayı ekledik
    const { 
      sender_id, 
      receiver_id, 
      message_content, 
      correction, 
      reply_to, // Burası eksikti, eklendi
      original_message_id 
    } = req.body;

    // 1. Eksik Veri Kontrolü
    if (!sender_id || !receiver_id || !message_content) {
      return res.status(400).json({ 
        message: "Eksik bilgi gönderildi. sender_id, receiver_id ve message_content zorunludur." 
      });
    }

    // 2. Sohbeti bul veya oluştur
    let conversation = await Conversation.findOne({
      participants: { $all: [sender_id, receiver_id] }
    });

    if (!conversation) {
      conversation = new Conversation({
        participants: [sender_id, receiver_id]
      });
      await conversation.save();
    }

    // 3. Yeni mesaj nesnesini oluştur
    const newMessage = new Message({
      conversation_id: conversation._id, // Dinamik ID kullanıyoruz
      sender_id,
      message_content,
      reply_to: reply_to || null,
      correction: correction || null
    });

    // 4. Mesajı kaydet ve Konuşmayı (Chat Listesi için) güncelle
    await newMessage.save();
    
    // lastMessage güncellemesi yaparken conversation._id kullanmak en garantisidir
    await Conversation.findByIdAndUpdate(conversation._id, {
      lastMessage: message_content,
      updatedAt: Date.now()
    });

    // 5. SOKET İLE YAYINLA
    const io = req.app.get("socketio");
    if (io) {
      io.to(conversation._id.toString()).emit("receive_message", newMessage);
    }

    res.status(201).json(newMessage);

  } catch (error) {
    console.error("Mesaj Gönderme Hatası Detayı:", error);
    res.status(500).json({ 
      message: "Sunucu tarafında bir hata oluştu.",
      error: error.message 
    });
  }
});

module.exports = router;