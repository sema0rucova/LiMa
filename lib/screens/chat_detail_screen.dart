import 'package:flutter/material.dart';

class ChatDetailScreen extends StatefulWidget {
  final String userName;
  final String conversationId;

  const ChatDetailScreen({
    super.key,
    required this.userName,
    required this.conversationId,
  });

  @override
  _ChatDetailScreenState createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  
  List messages = [
    {"sender_id": "other", "message_content": "Hello! How can I help you?", "reply_to": null, "correction": null},
    {"sender_id": "me", "message_content": "I want to practice English.", "reply_to": null, "correction": "I would like to practice English."},
  ];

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
        content: TextField(
          controller: c,
          decoration: const InputDecoration(hintText: "Correct version..."),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.userName),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                bool isMe = msg['sender_id'] == "me"; 
                return _buildBubble(msg, isMe);
              },
            ),
          ),
          if (replyingTo != null) _buildReplyPreview(),
          _buildInput(),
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
              onPressed: () {
                setState(() => replyingTo = null);
                _messageController.clear();
              },
            ),
          ),
        ],
      ),
    );
  }
}