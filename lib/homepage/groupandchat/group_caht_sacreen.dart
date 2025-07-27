import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:messenger/cloudinary/cloudinary_helper.dart';
import 'package:messenger/widgets/full_screen_image_view.dart';
import 'package:messenger/agora/caliing.dart';

class GroupChatScreen extends StatefulWidget {
  final String chatId;
  final String groupName;

  const GroupChatScreen({
    Key? key,
    required this.chatId,
    required this.groupName,
  }) : super(key: key);

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final currentUser = FirebaseAuth.instance.currentUser!;
  final Map<String, UploadTaskHandle> _uploadHandles = {};
  final Map<String, double> _uploadProgress = {};
  final Map<String, File> _uploadFiles = {};
  final Map<String, String> _uploadTypes = {};
  final Map<String?, String?> _uploadFileNames = {};

  Stream<QuerySnapshot> messageStream() {
    return FirebaseFirestore.instance
        .collection('group_chats')
        .doc(widget.chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _sendTextMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final timestamp = Timestamp.now();
    final message = {
      'text': text,
      'senderId': currentUser.uid,
      'createdAt': timestamp,
      'seenBy': [currentUser.uid],
      'type': 'text',
    };

    await FirebaseFirestore.instance
        .collection('group_chats')
        .doc(widget.chatId)
        .collection('messages')
        .add(message);

    _controller.clear();
    _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

    await FirebaseFirestore.instance
        .collection('group_chats')
        .doc(widget.chatId)
        .update({
      'lastChat': timestamp,
      'lastMessage': text,
    });
  }

  void _uploadMedia({
    required File file,
    required String type,
    String? fileName,
    String? resumeId,
  }) async {
    final tempRef = resumeId != null
        ? FirebaseFirestore.instance
        .collection('group_chats')
        .doc(widget.chatId)
        .collection('messages')
        .doc(resumeId)
        : FirebaseFirestore.instance
        .collection('group_chats')
        .doc(widget.chatId)
        .collection('messages')
        .doc();

    final timestamp = Timestamp.now();

    if (resumeId == null) {
      final data = {
        'text': '',
        'senderId': currentUser.uid,
        'createdAt': timestamp,
        'seenBy': [currentUser.uid],
        'type': type,
        'uploading': true,
      };

      if (fileName != null) data['fileName'] = fileName;
      await tempRef.set(data);
    }

    final id = tempRef.id;
    _uploadFiles[id] = file;
    _uploadTypes[id] = type;
    _uploadFileNames[id] = fileName;

    UploadTaskHandle? handle;

    if (type == 'media') {
      handle = await CloudinaryHelper.uploadImageWithProgress(
        file: file,
        onComplete: (url) async {
          _uploadHandles.remove(id);
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateGroupLastMessage(timestamp, '[Media]');
          } else {
            await tempRef.update({'uploading': false, 'uploadCanceled': true});
          }
          setState(() {});
        },
      );
    } else if (type == 'video') {
      handle = await CloudinaryHelper.uploadVideoWithProgress(
        file: file,
        onComplete: (url) async {
          _uploadHandles.remove(id);
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateGroupLastMessage(timestamp, '[Video]');
          } else {
            await tempRef.update({'uploading': false, 'uploadCanceled': true});
          }
          setState(() {});
        },
      );
    } else {
      // Void-returning function, call it without await
      CloudinaryHelper.uploadFile(
        file: file,
        onComplete: (url) async {
          _uploadHandles.remove(id);
          if (url != null) {
            await tempRef.update({'text': url, 'uploading': false});
            await _updateGroupLastMessage(timestamp, '[File: $fileName]');
          } else {
            await tempRef.update({'uploading': false, 'uploadCanceled': true});
          }
          setState(() {});
        },
      );
      return;
    }

    if (handle != null) {
      _uploadHandles[id] = handle;
      handle.progressStream.listen((percent) {
        setState(() {
          _uploadProgress[id] = percent;
        });
      });
    }
  }

  Future<void> _updateGroupLastMessage(Timestamp timestamp, String message) async {
    await FirebaseFirestore.instance.collection('group_chats').doc(widget.chatId).update({
      'lastChat': timestamp,
      'lastMessage': message,
    });
  }

  void _sendImageWithPlaceholder(File file) => _uploadMedia(file: file, type: 'media');
  void _sendVideoWithPlaceholder(File file) => _uploadMedia(file: file, type: 'video');
  void _sendFileMessage(File file, String fileName) => _uploadMedia(file: file, type: 'file', fileName: fileName);

  void _retryUpload(String messageId) {
    final file = _uploadFiles[messageId];
    final type = _uploadTypes[messageId];
    final name = _uploadFileNames[messageId];

    if (file != null && type != null) {
      _uploadMedia(file: file, type: type, fileName: name, resumeId: messageId);
    }
  }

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
                final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (picked != null) _sendImageWithPlaceholder(File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Send Video'),
              onTap: () async {
                Navigator.pop(context);
                final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
                if (picked != null) _sendVideoWithPlaceholder(File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.insert_drive_file),
              title: const Text('Send File'),
              onTap: () async {
                Navigator.pop(context);
                final result = await FilePicker.platform.pickFiles();
                if (result != null && result.files.single.path != null) {
                  _sendFileMessage(File(result.files.single.path!), result.files.single.name);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMessageTile(QueryDocumentSnapshot doc) {
    final msg = doc.data() as Map<String, dynamic>;
    final text = msg['text'] ?? '';
    final type = msg['type'] ?? 'text';
    final uploading = msg['uploading'] == true;
    final canceled = msg['uploadCanceled'] == true;
    final id = doc.id;
    final isMe = msg['senderId'] == currentUser.uid;
    final percent = _uploadProgress[id] ?? 0.0;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFCE93D8) : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (type == 'media')
              GestureDetector(
                onTap: () {
                  if (text.isNotEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FullScreenImageView(imageUrl: text)),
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
                                    CircularProgressIndicator(value: percent, color: Colors.white),
                                    const SizedBox(height: 6),
                                    Text(
                                      "${(percent * 100).toInt()}%",
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: IconButton(
                                  icon: const Icon(Icons.close, color: Colors.white),
                                  onPressed: () async {
                                    _uploadHandles[id]?.cancel();
                                    await FirebaseFirestore.instance
                                        .collection('group_chats')
                                        .doc(widget.chatId)
                                        .collection('messages')
                                        .doc(id)
                                        .update({'uploading': false, 'uploadCanceled': true});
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
                    if (canceled)
                      Positioned.fill(
                        child: Container(
                          color: Colors.black45,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Upload canceled', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                TextButton(
                                  onPressed: () => _retryUpload(id),
                                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              Text(
                (type == 'file') ? '[File] ${msg['fileName'] ?? ''}' : (type == 'video') ? '[Video]' : text,
                style: TextStyle(color: isMe ? Colors.white : Colors.black),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CallPage(
                    channelName: widget.chatId, // Use group chat ID for channel
                    isVideo: false,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CallPage(
                    channelName: widget.chatId,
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
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) => buildMessageTile(messages[index]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: _showAttachmentOptions,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(50))),
                      contentPadding: EdgeInsets.symmetric(horizontal: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFFCE93D8),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendTextMessage,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
