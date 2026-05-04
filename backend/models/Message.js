const mongoose = require("mongoose");

const messageSchema = new mongoose.Schema({
  conversation_id: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: "Conversation", 
    required: true 
  },
  sender_id: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: "User", 
    required: true 
  },
  message_content: { 
    type: String, 
    required: true 
  },
  // Yanıtlanan mesajın ID'si
  reply_to: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: "Message", 
    default: null 
  },
  // Mesaj düzeltme bilgisi
  correction: { 
    type: String, 
    default: null 
  }
}, { timestamps: true });

module.exports = mongoose.model("Message", messageSchema);