import 'package:flutter/material.dart';
import 'dart:convert'; // JSON dönüşümü için
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO; // ApiService dosya yolum

class ChatDetailScreen extends StatefulWidget {
  final String userName;
  final String conversationId;
  final String myUserId;      // Benim MongoDB ID'm
  final String receiverId;    // Diğer kullanıcının MongoDB ID'si
  

  const ChatDetailScreen({
    super.key,
    required this.userName,
    required this.conversationId,
    required this.myUserId,
    required this.receiverId,
  });

  @override
  _ChatDetailScreenState createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  late IO.Socket socket;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // 1. ADIM: Sabit listeyi boş bir listeye çeviriyoruz
  List <dynamic> messages = []; 
  bool isLoading = true;

  String? activeConversationId;

  bool isBlocked = false;

  // 2. ADIM: initState içinde veriyi çağırma
  @override
  void initState() {
    super.initState();
    // 1. YENİ: Sayfa açılır açılmaz engelleme durumunu kontrol et
     _loadBlockStatus(); 

  //  konuşma ID kontrol mantığın
     if (widget.conversationId == widget.receiverId) {
    // Eğer ID'ler aynıysa (yeni bir sohbet başlatılıyorsa) ID'yi bul
       _lookupConversationId();
  }    else {
    // Mevcut bir sohbet ise ID'yi ata ve mesajları getir
       activeConversationId = widget.conversationId;
       fetchMessages();
  }

  // Socket bağlantısını başlat
  initSocket();
}

  
  Future<void> _loadBlockStatus() async {
    try {
      // ApiService üzerinden backend'e soruyoruz
      bool status = await ApiService.checkBlockStatus(widget.myUserId, widget.receiverId);
      
      if (mounted) {
        setState(() {
          isBlocked = status; // Gelen cevaba göre arayüzü (isBlocked) güncelle
        });
      }
    } catch (e) {
      debugPrint("Error loading block status: $e");
    }
  }


  // Yeni fonksiyon: Gerçek ID'yi bulur
  Future<void> _lookupConversationId() async {
    try {
      final realId = await ApiService.findConversation(widget.myUserId, widget.receiverId);
      if (realId != null) {
        setState(() {
          activeConversationId = realId;
        });
        socket.emit('join_room', realId); // Gerçek odaya katıl
        fetchMessages(); // Artık geçmişi görebilirsin!
      } else {
        setState(() => isLoading = false); // Sohbet gerçekten yoksa yüklemeyi bitir
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void initSocket() {
    socket = IO.io('http://localhost:5000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });
    
    socket.connect();

    // Bağlantı kurulduğunda odaya katıl
    socket.onConnect((_) {
      print('Bağlantı başarılı');
      socket.emit('join_room', activeConversationId);
    });

    // Sunucudan yeni mesaj geldiğinde listeyi güncelle
    socket.on('receive_message', (data) {
      if (mounted) {
       if (data['sender_id'] == widget.myUserId) {
           return; 
        }

        setState(() {
          messages.add(data); 
        });
        _scrollToBottom(); 
      }
    });
  }

  @override
  void dispose() {
    socket.disconnect(); // <--- 3. BURAYA EKLE
    socket.dispose();
    _messageController.dispose();
    _scrollController.dispose(); // Bellek yönetimi için önemli
    super.dispose();
  }

  // 3. ADIM: Backend'den veriyi çeken fonksiyon
  Future<void> fetchMessages() async {
    if (activeConversationId == null || activeConversationId!.isEmpty) {
      setState(() => isLoading = false);
      return;
    }

    try {
      print("Mesajlar çekiliyor... ConversationID: $activeConversationId");
      final response = await ApiService.getMessages(activeConversationId!);

      print("Backend'den gelen ham veri: $response");

      setState(() {
        messages = response; // Listeyi güncelliyoruz
        isLoading = false;   // Yükleme ekranını kapatıyoruz
      });
      print("State güncellendi. Liste uzunluğu: ${messages.length}");
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (e) {
      print("Mesaj çekme hatası: $e");
      setState(() => isLoading = false);
    }
  }

  Map<String, dynamic>? replyingTo;

  void _showOptions(Map<String, dynamic> msg) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.reply),
            title: const Text('Reply'),
            onTap: () {
              setState(() => replyingTo = msg);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('Correct'),
            onTap: () {
              Navigator.pop(context);
              _showCorrectionDialog(msg);
            },
          ),
          ListTile(
            leading: const Icon(Icons.block, color: Colors.red),
            title: const Text('Block'),
            onTap: () {
              Navigator.pop(context);
              _showBlockDialog();
            },
          ),
        ],
      ),
    );
  }

  void _showCorrectionDialog(Map<String, dynamic> msg) {
    TextEditingController c = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Suggest Correction"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Original: ${msg['message_content']}", 
                 style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              decoration: const InputDecoration(
                hintText: "Enter the correct version...",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("Cancel")
          ),
          ElevatedButton(
            onPressed: () async {
              if (c.text.trim().isEmpty) return;

              // Backend'e gidecek veri paketi
              final correctionData = {
                "conversation_id": widget.conversationId,
                "sender_id": widget.myUserId,
                "receiver_id": widget.receiverId,
                "original_message_id": msg['_id'],
                "message_content": msg['message_content'], // Hatalı mesaj
                "correction": c.text, // Senin önerdiğin doğru versiyon
              };

              try {
                // Mesaj gönderme API'sini kullanıyoruz (Backend correction alanını görünce özel işler)
                await ApiService.sendMessage(correctionData);
              
                if (mounted) {
                  Navigator.pop(context); // Diyaloğu kapat
                  fetchMessages(); // Ekranı yenile
                }
              } catch (e) {
                debugPrint("Error sending correction: $e");
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Failed to send correction")),
                  );
                }
              }
            },
            child: const Text("Submit"),
          )
        ],
      ),
    );
  }

  void _showBlockDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Block User?"),
        content: const Text("You won't receive messages from this user."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Block", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.userName),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'block') {
                _showBlockConfirmDialog(); 
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem<String>(
                  value: 'block',
                  child: Text(
                    'Block User', 
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator()) // Veri gelirken dönen ikon
              : messages.isEmpty
                ? const Center(child: Text("No messages yet. Send the first one!"))
                : ListView.builder( 
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    // Backend'den gelen sender_id ile benim myUserID'nin eşleşip eşleşmediğine bakıyorum
                    bool isMe = msg['sender_id'] == widget.myUserId; 
                    return _buildBubble(msg, isMe);
                  },
                ),
          ),
          if (isBlocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
              color: Colors.grey[100],
              child: Column( // Alt alta daha şık durur
                children: [
                  const Text(
                    "You cannot send messages to this user.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      // Unblock işlemini başlat
                      bool success = await ApiService.unblockUser(widget.myUserId, widget.receiverId);
                      if (success) {
                        setState(() {
                          isBlocked = false; // Arayüzü anında aç
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("User unblocked.")),
                        );
                      }
                    },
                    icon: const Icon(Icons.lock_open, size: 18, color: Colors.blue),
                    label: const Text("Unblock User", style: TextStyle(color: Colors.blue)),
                  ),
                ],
              ),
            )
          else ... [
            if (replyingTo != null) _buildReplyPreview(),
            _buildInput(),  
        ], 
      ],
      ),
    );
  }

  Widget _buildBubble(Map<String, dynamic> msg, bool isMe) {
    return GestureDetector(
      onLongPress: () => _showOptions(msg),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          // ÇÖZÜM: Constraints doğru yapılandırıldı
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.7,
          ),
          margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isMe ? const Color(0xFF4A90E2) : Colors.grey[200],
            borderRadius: BorderRadius.circular(15).copyWith(
              bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(15),
              bottomLeft: isMe ? const Radius.circular(15) : const Radius.circular(0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg['reply_to'] != null)
                const Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Text("Replying...", style: TextStyle(fontSize: 10, color: Colors.blueAccent, fontStyle: FontStyle.italic)),
                ),
              Text(
                msg['message_content'] ?? "",
                style: TextStyle(color: isMe ? Colors.white : Colors.black87),
              ),
              if (msg['correction'] != null)
                Container(
                  // ÇÖZÜM: EdgeInsets.only kullanıldı
                  margin: const EdgeInsets.only(top: 5), 
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black12, 
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    "Correction: ${msg['correction']}",
                    style: const TextStyle(
                      color: Colors.green, 
                      fontSize: 12, 
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      color: Colors.grey[100],
      child: Row(
        children: [
          const Icon(Icons.reply, size: 20, color: Colors.blue),
          const SizedBox(width: 10),
          Expanded(child: Text("Replying to: ${replyingTo!['message_content']}", maxLines: 1, overflow: TextOverflow.ellipsis)),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => replyingTo = null),
          )
        ],
      ),
    );
  }

  void _showBlockConfirmDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Block User"),
          content: Text("Are you sure you want to block ${widget.userName}? You will no longer be able to exchange messages."),
          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Block", style: TextStyle(color: Colors.white)),
              onPressed: () async {
                // Burada API servisini çağırıyoruz
                bool success = await ApiService.blockUser(widget.myUserId, widget.receiverId);
                
                if (success) {
                  setState(() {
                    isBlocked = true; // Arayüzü anında güncellemek için kritik satır
    });
                  Navigator.of(context).pop(); // Diyaloğu kapat
                  Navigator.of(context).pop(); // Sohbetten çıkar (isteğe bağlı)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("User has been blocked.")),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.black12))),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: "Type a message...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
          const SizedBox(width: 5),
          CircleAvatar(
            backgroundColor: const Color(0xFF4A90E2),
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: () async {
                String text = _messageController.text.trim();
                if (text.isEmpty) return;

                // --- DEBUG İÇİN ---
                print("DEBUG: Mesaj Gönderiliyor...");
                print("DEBUG: My User ID: ${widget.myUserId}");
                print("DEBUG: Receiver ID: ${widget.receiverId}");
                print("DEBUG: Conversation ID: ${widget.conversationId}");

                // Eğer ID'lerden biri eksikse backend'e gitmeden durdur
                if (widget.myUserId.isEmpty || widget.receiverId.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Hata: Kullanıcı ID bilgileri eksik!")),
                  );
                  return;
                }

                final optimisticMessage = {
                  "_id": DateTime.now().millisecondsSinceEpoch.toString(), // Geçici ID
                  "conversation_id": widget.conversationId,
                  "sender_id": widget.myUserId,
                  "receiver_id": widget.receiverId,
                  "message_content": text,
                  "reply_to": replyingTo != null ? replyingTo!['_id'] : null,
                  "createdAt": DateTime.now().toIso8601String(),
                };
                setState(() {
                  messages.add(optimisticMessage); // Mesajı listeye hemen bas
                  _messageController.clear();      // Yazı alanını sil
                  replyingTo = null;               // Cevaplama modundan çık
                });
                _scrollToBottom();

                try{
                  final messageData = {
                    "conversation_id": (activeConversationId == widget.receiverId) ? null : activeConversationId,
                    "sender_id": widget.myUserId,
                    "receiver_id": widget.receiverId,
                    "message_content": text,
                    // Eğer bir mesaja cevap veriliyorsa (reply) onun ID'sini ekle
                    "reply_to": optimisticMessage["reply_to"], 
                  };

      
                  // 3. ApiService üzerinden backend'e gönderiyoruz
                  final dynamic response = await ApiService.sendMessage(messageData);

                  // 3. KRİTİK NOKTA: Eğer gelen mesajın conversation_id'si bendekinden farklıysa
                  // veya benimki boşsa, geçmişi çekmek için güncel ID'yi kullanmalıyız.
                  if (response != null && response is Map && response['conversation_id'] != null) {
                      String realId = response['conversation_id'];
                      // Eğer şu anki conversationId boşsa mesajları tekrar çekerek senkronize et
                      if (activeConversationId != realId) {
                        setState(() => activeConversationId = realId);
                        socket.emit('join_room', realId); // İlk mesajdan sonra odaya katıl
                        fetchMessages();
                      }
                    }
                  } catch (e) {
                    // Hata durumunda kullanıcıyı uyar
                    ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to send message: $e")),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}