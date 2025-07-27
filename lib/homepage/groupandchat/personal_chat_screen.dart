import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:messenger/cloudinary/cloudinary_helper.dart';
import 'package:messenger/widgets/full_screen_image_view.dart';

import '../../agora/caliing.dart';

class PersonalChatScreen extends StatefulWidget {
  final String chatId;
  final String currentUserId;
  final String otherUserId;
  final String otherUserName;

  const PersonalChatScreen({
    Key? key,
    required this.chatId,
    required this.currentUserId,
    required this.otherUserId,
    required this.otherUserName,
  }) : super(key: key);

  @override
  State<PersonalChatScreen> createState() => _PersonalChatScreenState();
}

class _PersonalChatScreenState extends State<PersonalChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final currentUser = FirebaseAuth.instance.currentUser!;
  Set<String> selectedMessageIds = {};
  bool selectionMode = false;

  final Map<String, UploadTaskHandle> _uploadHandles = {};
  final Map<String, double> _uploadProgress = {};

  Stream<QuerySnapshot> messageStream() {
    return FirebaseFirestore.instance
        .collection('private_chats')
        .doc(widget.chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _deleteSelectedMessages() async {
    final batch = FirebaseFirestore.instance.batch();
    for (final id in selectedMessageIds) {
      final ref = FirebaseFirestore.instance
          .collection('private_chats')
          .doc(widget.chatId)
          .collection('messages')
          .doc(id);
      batch.delete(ref);
    }
    await batch.commit();
    setState(() {
      selectedMessageIds.clear();
      selectionMode = false;
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (selectedMessageIds.contains(id)) {
        selectedMessageIds.remove(id);
      } else {
        selectedMessageIds.add(id);
      }
      selectionMode = selectedMessageIds.isNotEmpty;
    });
  }

  void _exitSelectionMode() {
    setState(() {
      selectedMessageIds.clear();
      selectionMode = false;
    });
  }

  void _uploadMedia({
    required File file,
    required String type,
    String? fileName,
  }) async {
    final tempRef = FirebaseFirestore.instance
        .collection('private_chats')
        .doc(widget.chatId)
        .collection('messages')
        .doc();

    final timestamp = Timestamp.now();

    final data = {
      'text': '',
      'senderId': currentUser.uid,
      'createdAt': timestamp,
      'deliveredTo': [],
      'seenBy': [currentUser.uid],
      'type': type,
      'uploading': true,
    };

    if (fileName != null) data['fileName'] = fileName;

    await tempRef.set(data);

    final id = tempRef.id;

    Future<UploadTaskHandle>? handleFuture;

    if (type == 'media') {
      handleFuture = CloudinaryHelper.uploadImageWithProgress(
        file: file,
        onComplete: (url) async {
          _uploadHandles.remove(id);
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateRecentChat(timestamp, '[Media]');
          } else {
            await tempRef.update({'uploading': false});
          }
          setState(() {});
        },
      );
    } else if (type == 'video') {
      handleFuture = CloudinaryHelper.uploadVideoWithProgress(
        file: file,
        onComplete: (url) async {
          _uploadHandles.remove(id);
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateRecentChat(timestamp, '[Video]');
          } else {
            await tempRef.update({'uploading': false});
          }
          setState(() {});
        },
      );
    } else {
      await CloudinaryHelper.uploadFile(
        file: file,
        onComplete: (url) async {
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateRecentChat(timestamp, '[File: $fileName]');
          } else {
            await tempRef.update({'uploading': false});
          }
          setState(() {});
        },
      );
      return;
    }

    if (handleFuture != null) {
      final handle = await handleFuture;
      _uploadHandles[id] = handle;
      handle.progressStream.listen((percent) {
        setState(() {
          _uploadProgress[id] = percent;
        });
      });
    }
  }

  Future<void> _updateRecentChat(Timestamp timestamp, String lastMessage) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentUserId)
        .collection('recent_chats')
        .doc(widget.chatId)
        .set({
      'id': widget.chatId,
      'type': 'private',
      'lastChat': timestamp,
      'lastMessage': lastMessage,
    });
  }

  void _sendFileMessage(File file, String fileName) =>
      _uploadMedia(file: file, type: 'file', fileName: fileName);
  void _sendImageWithPlaceholder(File file) =>
      _uploadMedia(file: file, type: 'media');
  void _sendVideoWithPlaceholder(File file) =>
      _uploadMedia(file: file, type: 'video');

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          runSpacing: 16,
          children: [
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Send Photo'),
              onTap: () async {
                Navigator.pop(context);
                final picked =
                await ImagePicker().pickImage(source: ImageSource.gallery);
                if (picked != null) {
                  _sendImageWithPlaceholder(File(picked.path));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Send Video'),
              onTap: () async {
                Navigator.pop(context);
                final picked =
                await ImagePicker().pickVideo(source: ImageSource.gallery);
                if (picked != null) {
                  _sendVideoWithPlaceholder(File(picked.path));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.insert_drive_file),
              title: const Text('Send File'),
              onTap: () async {
                Navigator.pop(context);
                final result = await FilePicker.platform.pickFiles();
                if (result != null && result.files.single.path != null) {
                  final file = File(result.files.single.path!);
                  _sendFileMessage(file, result.files.single.name);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final timestamp = Timestamp.now();

    final message = {
      'text': text,
      'senderId': currentUser.uid,
      'createdAt': timestamp,
      'deliveredTo': [],
      'seenBy': [currentUser.uid],
      'type': 'text',
    };

    await FirebaseFirestore.instance
        .collection('private_chats')
        .doc(widget.chatId)
        .collection('messages')
        .add(message);

    _controller.clear();

    await _updateRecentChat(timestamp, text);

    await Future.delayed(const Duration(milliseconds: 100));
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  String formatTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat.jm().format(date);
  }

  Widget buildMessageTile(QueryDocumentSnapshot doc) {
    final msg = doc.data() as Map<String, dynamic>;
    final id = doc.id;
    final isSelected = selectedMessageIds.contains(id);
    final isMe = msg['senderId'] == currentUser.uid;
    final text = msg['text'] ?? '';
    final createdAt = msg['createdAt'] as Timestamp;
    final time = formatTime(createdAt);
    final type = msg['type'] ?? 'text';
    final uploading = msg['uploading'] == true;
    final percent = _uploadProgress[id] ?? 0.0;

    return GestureDetector(
      onLongPress: () => _toggleSelection(id),
      onTap: selectionMode ? () => _toggleSelection(id) : null,
      child: Container(
        color: isSelected ? Colors.purple.withOpacity(0.2) : null,
        child: Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: isMe
                  ? const Color(0xFFCE93D8)
                  : Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[800]
                  : Colors.grey[300],
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(12),
                topRight: const Radius.circular(12),
                bottomLeft: Radius.circular(isMe ? 12 : 0),
                bottomRight: Radius.circular(isMe ? 0 : 12),
              ),
            ),
            child: Column(
              crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (type == 'media')
                  GestureDetector(
                    onTap: () {
                      if (text.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                FullScreenImageView(imageUrl: text),
                          ),
                        );
                      }
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: text.isEmpty
                              ? Container(
                            width: 200,
                            height: 200,
                            color: Colors.black26,
                            child: const Icon(Icons.image, size: 80),
                          )
                              : Image.network(
                            text,
                            width: 200,
                            height: 200,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image),
                          ),
                        ),
                        if (uploading)
                          Positioned.fill(
                            child: Container(
                              color: Colors.black38,
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(
                                          value: percent,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          "${(percent * 100).toInt()}%",
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: IconButton(
                                      icon: const Icon(Icons.close,
                                          color: Colors.white),
                                      onPressed: () {
                                        _uploadHandles[id]?.cancel();
                                        setState(() {
                                          _uploadHandles.remove(id);
                                          _uploadProgress.remove(id);
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  Text(
                    type == 'file'
                        ? '[File]'
                        : type == 'video'
                        ? '[Video]'
                        : text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: isMe ? Colors.white : Colors.black,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 12,
                    color: isMe ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void markMessagesAsSeen(List<QueryDocumentSnapshot> docs) {
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final isFromOther = data['senderId'] != currentUser.uid;
      final isSeen = data['seen'] ?? false;
      if (isFromOther && !isSeen) {
        doc.reference.update({'seen': true});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: selectionMode
            ? Text('${selectedMessageIds.length} selected')
            : Text(widget.otherUserName),
        leading: selectionMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: _exitSelectionMode,
        )
            : null,
        actions: selectionMode
            ? [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteSelectedMessages,
          ),
        ]
            : [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () {
              final channelName = widget.chatId; // or generate ID from user UIDs
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CallPage(
                    channelName: channelName,
                    isVideo: false,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              final channelName = widget.chatId;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CallPage(
                    channelName: channelName,
                    isVideo: true,
                  ),
                ),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: messageStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Say hi 👋"));
                }

                final messages = snapshot.data!.docs;
                markMessagesAsSeen(messages);

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    return buildMessageTile(messages[index]);
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file),
                    onPressed: _showAttachmentOptions,
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color:
                          isDark ? Colors.white24 : Colors.grey.shade400,
                          width: 1.3,
                        ),
                      ),
                      child: TextField(
                        controller: _controller,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: "Type a message...",
                          hintStyle: TextStyle(
                            color:
                            isDark ? Colors.white70 : Colors.black54,
                          ),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFFCE93D8),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
