const mongoose = require("mongoose");

const sessionSchema = new mongoose.Schema({
  userId: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: "User", 
    required: true 
  },
  token: { 
    type: String, 
    required: true 
  },
  createdAt: { 
    type: Date, 
    default: Date.now, 
    index: { expires: '365d' } // Kayıt oluşturulduktan 365 gün sonra otomatik silinir
  }
});

module.exports = mongoose.model("Session", sessionSchema);