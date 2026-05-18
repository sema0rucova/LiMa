import 'package:flutter/material.dart';
import 'dart:convert'; // JSON dönüşümü için
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO; 
import 'package:flutter/services.dart';// ApiService dosya yolum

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
  Map<String, dynamic>? replyingTo; // Yanıtlanan mesajı tutar
  late IO.Socket socket;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // 1. ADIM: Sabit listeyi boş bir listeye çeviriyoruz
  List <dynamic> messages = []; 
  bool isLoading = true;

  String? activeConversationId;

  bool iBlocked = false;   // Ben mi engelledim?
  bool amIBlocked = false; // O mu beni engelledi?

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
    // ApiService içindeki checkBlockStatus'un Map dönecek şekilde güncelle
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/auth/check-block/${widget.myUserId}/${widget.receiverId}'),
    );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            iBlocked = data['iBlocked'];
            amIBlocked = data['amIBlocked'];
        });
      }
    }
  }   catch (e) {
      debugPrint("Block status error: $e");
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

  void _showCorrectionModal(dynamic originalMsg) {
    final TextEditingController _correctionController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Klavye açılınca yukarı kayması için
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom, // Klavye payı
          left: 20, right: 20, top: 20
      ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Original Message", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 5),
            Text("${originalMsg['message_content']}", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            TextField(
              controller: _correctionController,
              decoration: const InputDecoration(
                hintText: "Write correction...",
                border: OutlineInputBorder(),
            ),
              autofocus: true,
          ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () async {
                  if (_correctionController.text.isNotEmpty) {
                    bool success = await ApiService.suggestCorrection(
                      originalMsg['_id'], 
                      _correctionController.text
                  );
                    if (success) {
                      Navigator.pop(context);
                      fetchMessages(); // Listeyi yenile
                  }
                }
              },
                child: const Text("Send Suggestion", style: TextStyle(color: Colors.white)),
            ),
          ),
            const SizedBox(height: 20),
        ],
      ),
    ),
  );
}
  void _showActionMenu(Map<String, dynamic> msg) {
    bool isMyMessage = msg['sender_id'] == widget.myUserId;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
      builder: (context) => Wrap(
        children: [
          // Yanıtla Seçeneği (Herkes için geçerli)
          ListTile(
            leading: const Icon(Icons.reply, color: Color(0xFF9A7EF1)),
            title: const Text('Reply'),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                replyingTo = msg; // Yanıtlanacak mesajı seç
            });
          },
        ),
        // Sadece karşı tarafın mesajıysa "Suggest Correction" seçeneğini göster
          if (!isMyMessage)
            ListTile(
              leading: const Icon(Icons.edit_note, color: Color(0xFF1E1E38)),
              title: const Text('Suggest Correction'),
              onTap: () {
                Navigator.pop(context);
                _showCorrectionModal(msg);
            },
          ),
        
        
          ListTile(
            leading: const Icon(Icons.copy, color: Color(0xFF1E1E38)),
            title: const Text('Copy Text'),
            onTap: () {
              Navigator.pop(context);
            // Clipboard logic...
          },
        ),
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
        title: Text(widget.userName, style: const TextStyle(color: Color(0xFF1E1E38), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E1E38),
        elevation: 0,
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
          if (replyingTo != null) _buildReplyPreview(),

          if (iBlocked || amIBlocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
              color: Colors.grey[100],
              child: Column( 
                children: [
                  Text(
                    iBlocked 
                      ? "You have blocked this user." 
                      : "This user has blocked you.",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  if (iBlocked)
                    TextButton.icon(
                      onPressed: () async {
                        bool success = await ApiService.unblockUser(widget.myUserId, widget.receiverId);
                        if (success) {
                          setState(() {
                            iBlocked = false; 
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
          else 
            // EĞER ENGELLİ DEĞİLSE (else), yazma alanını göster
            _buildInput(),
      ],
      ),
    );
  }

  Widget _buildBubble(Map<String, dynamic> msg, bool isMe) {
    final replyData = msg['reply_to'];
    bool hasReply = replyData != null;

  // Yanıtlanan kişinin ismini belirleyen akıllı mantık
    String getReplySenderName() {
      if (replyData == null) return "";
      final sender = replyData['sender_id'];
    
      if (sender is Map) {
      // 1. Durum: Backend'den gelen dolu veri (Populated)
      // Eğer benim ID'mle aynıysa "You", değilse backend'den gelen username
        return (sender['_id'] == widget.myUserId) ? "You" : (sender['username'] ?? "User");
    }   else {
      // 2. Durum: Optimistic UI (Henüz sadece ID var)
      // Eğer ID benim ID'm ise "You", değilse karşı tarafın adı
        return (sender == widget.myUserId) ? "You" : widget.userName;
    }
  }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onLongPress: () {
              HapticFeedback.lightImpact();
              _showActionMenu(msg);
          },
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
            ),
              margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 15),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFF9A7EF1) : const Color(0xFFEDE9F8),
                borderRadius: BorderRadius.circular(15).copyWith(
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(15),
                  bottomLeft: isMe ? const Radius.circular(15) : const Radius.circular(0),
              ),
            ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasReply)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isMe 
                          ? Colors.white.withOpacity(0.2) 
                          : Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(
                            color: isMe ? Colors.white70 : const Color(0xFF1E1E38), 
                            width: 3
                        ),
                      ),
                    ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        // getReplySenderName() çağrılıyor
                          Text(
                            getReplySenderName(), 
                            style: TextStyle(
                              fontSize: 11, 
                              fontWeight: FontWeight.bold, 
                              color: isMe ? Colors.white : const Color(0xFF1E1E38)
                          ),
                        ),
                          const SizedBox(height: 2),
                          Text(
                            replyData['message_content']?.toString() ?? "",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12, 
                              color: isMe ? Colors.white.withOpacity(0.9) : Colors.black54
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    msg['message_content'] ?? "",
                    style: TextStyle(color: isMe ? Colors.white : const Color(0xFF1E1E38)),
                ),
              ],
            ),
          ),
        ),
          if (msg['correction'] != null) _buildCorrectionCard(msg, isMe),
      ],
    ),
  );
}
  Widget _buildMessageOptionsIcon(Map<String, dynamic> msg) {
    return Padding(
      padding: const EdgeInsets.only(top: 10), // İkonun yukarıda durması için
      child: IconButton(
        icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
        onPressed: () => _showActionMenu(msg),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
    ),
  );
}

  Widget _buildCorrectionCard(Map<String, dynamic> msg, bool isMe) {
    String correctorName = isMe ? widget.userName : "You";

    return Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.65),
      margin: const EdgeInsets.only(left: 15, right: 15, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF9A7EF1).withOpacity(0.4)),
    ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.auto_awesome, size: 14, color: const Color(0xFF9A7EF1)),
              SizedBox(width: 5),
              Text("Suggested Correction", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF9A7EF1))),
          ],
        ),
          const SizedBox(height: 6),
          Text("${msg['correction']}", style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          const Divider(height: 15),
          Text("Corrected by $correctorName", style: TextStyle(fontSize: 10, color: Colors.grey[600])),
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
                  if (mounted) {
                    setState(() {
                      iBlocked = true; 
                    });
                  }
                  Navigator.of(context).pop(); // Sadece diyaloğu kapat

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


  Widget _buildReplyPreview() {
    if (replyingTo == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9F8),
        border: const Border(top: BorderSide(color: const Color(0xFF9A7EF1), width: 0.5)),
    ),
      child: Row(
        children: [
          const Icon(Icons.reply, size: 18, color: Color(0xFF9A7EF1)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Replying to ${replyingTo!['sender_id'] == widget.myUserId ? 'yourself' : widget.userName}",
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E1E38)),
              ),
                Text(
                  replyingTo!['message_content'] ?? "",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => replyingTo = null), // İptal et
        ),
      ],
    ),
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
                fillColor: const Color(0xFFF0EFF5),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
          const SizedBox(width: 5),
          CircleAvatar(
            backgroundColor: const Color(0xFF1E1E38),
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

                String? replyId = replyingTo?['_id'];
                final optimisticMessage = {
                  "_id": DateTime.now().millisecondsSinceEpoch.toString(), // Geçici ID
                  "conversation_id": widget.conversationId,
                  "sender_id": widget.myUserId,
                  "receiver_id": widget.receiverId,
                  "message_content": text,
                  "reply_to": replyingTo,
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
                    "reply_to": replyId,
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