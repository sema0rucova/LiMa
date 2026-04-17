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

// 7. MongoDB’ye bağlanmak
mongoose
  .connect(process.env.MONGO_URI)
  .then(() => {
    console.log("MongoDB baglandi");

    // 8. Server’ı başlatmak
    app.listen(process.env.PORT, () => {
      console.log(`Server ${process.env.PORT} portunda calisiyor`);
    });
  })
  .catch((error) => {
    console.error("MongoDB baglanti hatasi:", error);
  });