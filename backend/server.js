// 1. Gerekli paketleri çağırın
const express = require("express");
const mongoose = require("mongoose");
const cors = require("cors");
const dotenv = require("dotenv");
const http = require("http"); // YENİ: HTTP modülünü ekleyin
const { Server } = require("socket.io"); // YENİ: Socket.io'yu ekleyin

// 2. .env dosyasını okuyun
dotenv.config();

// 3. Express uygulaması oluşturun
const app = express();

// 4. HTTP Server ve Socket.io başlatma (BURAYA EKLEYİN)
const server = http.createServer(app); // Express'i HTTP sunucusuna sarın
const io = new Server(server, { 
  cors: { origin: "*" } 
}); // Socket.io sunucusunu oluşturun

// 5. Middleware ve CORS
app.use(cors());
app.use(express.json());

// 6. Socket.io nesnesini rotalarda (routes) kullanabilmek için app'e ekleyin
app.set("socketio", io); //

// 7. Socket.io bağlantı mantığı
io.on("connection", (socket) => {
  console.log("Bir kullanıcı bağlandı:", socket.id);
  
  socket.on("join_room", (room) => {
    socket.join(room); // Sohbet odasına katılma
    console.log(`Kullanıcı ${socket.id} odaya katıldı: ${room}`);
  });
});

// 8. Rotaları (Routes) bağlayın
const authRoutes = require("./routes/auth");
app.use("/auth", authRoutes);

const discoverRoutes = require("./routes/discover");
app.use("/users", discoverRoutes);

const messageRoutes = require("./routes/messages");
app.use("/messages", messageRoutes);

// 9. MongoDB’ye bağlanmak ve sunucuyu başlatmak
console.log("Bağlanmaya çalışılan URI:", process.env.MONGO_URI);

mongoose
  .connect(process.env.MONGO_URI)
  .then(() => {
    console.log("MongoDB başarıyla bağlandı");

    // DİKKAT: app.listen yerine server.listen kullanmalısınız
    server.listen(process.env.PORT || 5000, () => {
      console.log(`Server ${process.env.PORT || 5000} portunda çalışıyor`);
    });
  })
  .catch((error) => {
    console.error("MongoDB baglanti hatasi:", error);
  });