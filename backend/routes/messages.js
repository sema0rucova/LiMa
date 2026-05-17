const express = require("express");
const router = express.Router();
const Message = require("../models/Message");
const Conversation = require("../models/Conversation");
const mongoose = require("mongoose");
const User = require("../models/User"); 

// 1. Kullanıcının tüm konuşmalarını getir (Chat Listesi için)
router.get("/conversations/:userId", async (req, res) => {
  try {
    const userId = req.params.userId;
    const conversations = await Conversation.find({
      participants: { $in: [new mongoose.Types.ObjectId(userId)] }
    })
    .populate("participants", "username")
    .sort({ updatedAt: -1 }); // En yeni mesaj en üste gelsin

    res.json(conversations);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// --- SONRA GENEL ID ROTASINI YAZMALISIN ---
// 2. Belirli bir konuşmanın mesajlarını getir (Mesaj Geçmişi)
router.get("/:conversationId", async (req, res) => {
  try {
    const messages = await Message.find({ 
      conversation_id: req.params.conversationId 
    })
    .populate({
      path: 'reply_to', // Yanıtlanan mesajı bul
      populate: { path: 'sender_id', select: 'username' } // O mesajı yazan kullanıcının adını al
    })
    .sort({ createdAt: 1 }); 

    res.json(messages);
  } catch (error) {
    res.status(500).json({ message: "Mesaj geçmişi yüklenemedi", error: error.message });
  }
});

// 2. İki kullanıcı arasında konuşma ID'sini bul
router.get("/find/:senderId/:receiverId", async (req, res) => {
  try {
    const { senderId, receiverId } = req.params;
    let conversation = await Conversation.findOne({
      participants: { $all: [new mongoose.Types.ObjectId(senderId), new mongoose.Types.ObjectId(receiverId)] }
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
    } = req.body;

    // 1. Eksik Veri Kontrolü
    if (!sender_id || !receiver_id || !message_content) {
      return res.status(400).json({ 
        message: "Eksik bilgi gönderildi. sender_id, receiver_id ve message_content zorunludur." 
      });
    }
    // ENGELLEME KONTROLÜ 
    // Mesajı işleme almadan önce kullanıcıların birbirini engelleyip engellemediğine bakıyoruz
    const receiver = await User.findById(receiver_id);
    const sender = await User.findById(sender_id);

    if (!receiver || !sender) {
      return res.status(404).json({ message: "User not found." });
    }
    const isSenderBlockedByReceiver = receiver.blockedUsers.some(id => id.toString() === sender_id.toString());
    const isReceiverBlockedBySender = sender.blockedUsers.some(id => id.toString() === receiver_id.toString());
    // Eğer alıcı göndereni engellediyse VEYA gönderen alıcıyı engellediyse mesajı engelle
    if (isSenderBlockedByReceiver || isReceiverBlockedBySender) {
      return res.status(403).json({ 
      error: "Message failed. This conversation is blocked." 
  });
}

    // 2. Sohbeti bul veya oluştur
    let conversation = await Conversation.findOne({
      participants: { $all: [sender_id, receiver_id] }
    });

    if (!conversation) {
      conversation = new Conversation({
        participants: [sender_id, receiver_id],
      })
    }
      
      // Konuşmanın son mesajını ve zamanını güncelle
      conversation.lastMessage = message_content;
      conversation.updatedAt = new Date(); 
      await conversation.save();

      // 2. Yeni mesajı oluştur ve kaydet
      const newMessage = new Message({
        conversation_id: conversation._id,
        sender_id,
        message_content,
        reply_to: reply_to || null,
        correction: correction || null
      });
      await newMessage.save();

      // Flutter'da içeriği görmek için onu "dolduruyoruz".
      const populatedMessage = await Message.findById(newMessage._id)
        .populate({
          path: 'reply_to',
          populate: { path: 'sender_id', select: 'username' } // Yanıtlanan mesajın yazarının adını al
      });

      // 3. Socket.io yayını (varsa)
      const io = req.app.get("socketio");
      if (io) {
        io.to(conversation._id.toString()).emit("receive_message", newMessage);
      }

      res.status(201).json(populatedMessage);
  } catch (error) {
    res.status(500).json({ 
      error: error.message 
    });
  }
});

// Bir mesajı düzeltme (Correction ekleme)
router.patch("/correct/:messageId", async (req, res) => {
  try {
    const { correction } = req.body;
    const messageId = req.params.messageId;

    const updatedMessage = await Message.findByIdAndUpdate(
      messageId,
      { correction: correction },
      { new: true }
    );

    if (!updatedMessage) return res.status(404).json({ error: "Message not found" });

    // Socket.io ile canlı güncelleme gönder (Opsiyonel ama iyi olur)
    const io = req.app.get("socketio");
    if (io) {
      io.to(updatedMessage.conversation_id.toString()).emit("message_corrected", updatedMessage);
    }

    res.status(200).json(updatedMessage);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;