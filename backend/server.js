// 1. gerekli paketleri çağıracak
const express = require("express");
const mongoose = require("mongoose");
const cors = require("cors");
const dotenv = require("dotenv");

// 2. .env dosyasını okuyacak
dotenv.config();

// 3. express uygulaması oluşturacak
const app = express();

// 4. CORS açmak (Tarayıcı güvenliği)
app.use(cors());
// 5. JSON verilerini okuyabilir hale getirmek
app.use(express.json());

// 6. auth route’unu bağlamak
const authRoutes = require("./routes/auth");
app.use("/auth", authRoutes);

const discoverRoutes = require("./routes/discover");
app.use("/users", discoverRoutes);

const messageRoutes = require("./routes/messages");
app.use("/messages", messageRoutes);

// 7. MongoDB’ye bağlanmak
console.log("Bağlanmaya çalışılan URI:", process.env.MONGO_URI);

mongoose
  .connect(process.env.MONGO_URI)
  .then(() => {
    console.log("MongoDB başarıyla bağlandı");

    // 8. Server’ı başlatmak
    app.listen(process.env.PORT, () => {
      console.log(`Server ${process.env.PORT} portunda calisiyor`);
    });
  })
  .catch((error) => {
    console.error("MongoDB baglanti hatasi:", error);
  });