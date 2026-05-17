const mongoose = require("mongoose");

const userSchema = new mongoose.Schema({
  username: { type: String, required: true, trim: true },
  email: { type: String, required: true, unique: true },
  password: { 
    type: String, 
    required: true,
    minlength: [6, "ŞPassword must be at least 6 characters long"]
  }, 
  native_language: { type: String, required: true }, // Ana dil
  target_language: { type: String, required: true }, // Öğrenmek istediği dil
  target_language_level: { 
    type: String, 
    required: true,
    enum: ["Beginner", "Intermediate", "Advanced", "Fluent"] // SDD 5.1 Standartları
  },
  blockedUsers: [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }]
}, { timestamps: true });

// SORGÜ OPTİMİZASYONU: Keşfetme hızını artırmak için indeks
userSchema.index({ native_language: 1, target_language: 1 });

module.exports = mongoose.model("User", userSchema);