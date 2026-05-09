# LiMa (LingoMate) Backend

Bu klasör, LiMa uygulamasının çekirdek mantığını (Match Algorithm, Messaging, Database Management) içerir.

## Kurulum
1. `npm install` ile paketleri yükleyin.
2. `.env` dosyasına `MONGO_URI` ve `PORT=5000` bilgilerini ekleyin.
3. `node server.js` ile başlatın.

## Ana API Uç Noktaları (Endpoints)
- **Discover:** `GET /users/discover` - Kullanıcının hedefine uygun dil partnerlerini getirir. (Core Logic)
- **Message History:** `GET /messages/:conversationId` - Sohbet geçmişini getirir.
- **Message Send:** `POST /messages/send` - Mesaj gönderir (Reply ve Correction destekler).

## Kullanılan Teknolojiler
- Node.js & Express
- MongoDB & Mongoose
