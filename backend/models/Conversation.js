const mongoose = require("mongoose");

const conversationSchema = new mongoose.Schema({
  // İki kullanıcının ID'sini içeren dizi
  participants: [{ 
    type: mongoose.Schema.Types.ObjectId, 
    ref: "User" 
  }]
}, { timestamps: true }); // created_at ve updated_at otomatik eklenir

module.exports = mongoose.model("Conversation", conversationSchema);