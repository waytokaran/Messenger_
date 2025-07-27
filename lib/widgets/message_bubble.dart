import 'package:flutter/material.dart';

class MessageBubble extends StatelessWidget {
  final String id;
  final String message;
  final bool isMe;
  final String time;
  final String type; // 'text' or 'media'
  final String? status; // sent, delivered, seen
  final bool isSelected;
  final bool isUploading;
  final void Function()? onLongPress;
  final void Function()? onTap;

  const MessageBubble({
    super.key,
    required this.id,
    required this.message,
    required this.isMe,
    required this.time,
    required this.type,
    this.status,
    this.isSelected = false,
    this.isUploading = false,
    this.onLongPress,
    this.onTap,
  });

  Icon? getStatusIcon() {
    if (!isMe || status == null) return null;

    switch (status) {
      case 'sent':
        return const Icon(Icons.check, size: 16, color: Colors.grey);
      case 'delivered':
        return const Icon(Icons.done_all, size: 16, color: Colors.grey);
      case 'seen':
        return const Icon(Icons.done_all, size: 16, color: Colors.blue);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isSelected
        ? Colors.redAccent.withOpacity(0.6)
        : isMe
        ? const Color(0xFFCE93D8)
        : isDark
        ? Colors.grey[850]
        : Colors.grey[300];

    return GestureDetector(
      onLongPress: onLongPress,
      onTap: onTap,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bgColor,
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
                isUploading
                    ? const SizedBox(
                  width: 200,
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
                    : GestureDetector(
                  onTap: onTap,
                  child: Image.network(
                    message,
                    width: 200,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 16,
                    color: isMe ? Colors.white : Colors.black87,
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  if (getStatusIcon() != null) ...[
                    const SizedBox(width: 4),
                    getStatusIcon()!,
                  ]
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
