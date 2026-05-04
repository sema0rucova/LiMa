const express = require("express");
const router = express.Router();
const Message = require("../models/Message");

// GET /messages/:conversationId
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

module.exports = router;