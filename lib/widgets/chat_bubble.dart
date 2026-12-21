import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../models/message_model.dart';
import 'reaction_picker.dart';

class ChatBubble extends StatefulWidget {
  final MessageModel message;
  final bool isMe;
  final String currentUserId;
  final void Function(MessageModel message) onSwipeReply;
  final void Function(MessageModel message) onDelete;
  final void Function(MessageModel message, String emoji) onReact;
  final void Function(String messageId)? onTapReplyQuote;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.currentUserId,
    required this.onSwipeReply,
    required this.onDelete,
    required this.onReact,
    this.onTapReplyQuote,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> with SingleTickerProviderStateMixin {
  double _dragOffset = 0;
  static const double _replyThreshold = 64;
  bool _triggered = false;

  void _handleDragUpdate(DragUpdateDetails details) {
    // Only allow swiping in the "reply" direction (right for received, left for sent)
    final delta = details.delta.dx;
    setState(() {
      _dragOffset += delta;
      if (widget.isMe) {
        _dragOffset = _dragOffset.clamp(-80.0, 0.0);
      } else {
        _dragOffset = _dragOffset.clamp(0.0, 80.0);
      }
    });
    if (!_triggered && _dragOffset.abs() >= _replyThreshold) {
      _triggered = true;
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_triggered) {
      widget.onSwipeReply(widget.message);
    }
    setState(() {
      _dragOffset = 0;
      _triggered = false;
    });
  }

  void _showActionMenu(BuildContext context) {
    final msg = widget.message;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ReactionPicker(
                  onSelect: (emoji) {
                    Navigator.pop(ctx);
                    widget.onReact(msg, emoji);
                  },
                ),
              ),
              const Divider(height: 1),
              if (!msg.isDeleted && msg.messageType == 'text')
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Copy'),
                  onTap: () => Navigator.pop(ctx),
                ),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onSwipeReply(msg);
                },
              ),
              if (widget.isMe && !msg.isDeleted)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.onDelete(msg);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusTicks(ColorScheme colorScheme) {
    final status = widget.message.status;
    IconData icon;
    Color color;
    switch (status) {
      case MessageStatus.seen:
        icon = Icons.done_all_rounded;
        color = const Color(0xFF4FC3F7);
        break;
      case MessageStatus.delivered:
        icon = Icons.done_all_rounded;
        color = Colors.white70;
        break;
      case MessageStatus.sent:
        icon = Icons.done_rounded;
        color = Colors.white70;
        break;
    }
    return Icon(icon, size: 14, color: color);
  }

  Widget _buildReactionRow(ColorScheme colorScheme) {
    final reactions = widget.message.reactions;
    if (reactions.isEmpty) return const SizedBox.shrink();

    final Map<String, int> counts = {};
    for (final emoji in reactions.values) {
      counts[emoji] = (counts[emoji] ?? 0) + 1;
    }
    final myEmoji = reactions[widget.currentUserId];

    return Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: Wrap(
        spacing: 6,
        children: counts.entries.map((e) {
          final isMine = myEmoji == e.key;
          return GestureDetector(
            onTap: () => widget.onReact(widget.message, e.key),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isMine
                    ? colorScheme.primary.withValues(alpha: 0.18)
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: isMine ? Border.all(color: colorScheme.primary, width: 1) : null,
              ),
              child: Text('${e.key} ${e.value}', style: const TextStyle(fontSize: 12)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReplyQuote(ColorScheme colorScheme, Color textColor) {
    final msg = widget.message;
    if (!msg.isReply) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        if (msg.replyToMessageId != null && widget.onTapReplyQuote != null) {
          widget.onTapReplyQuote!(msg.replyToMessageId!);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: textColor.withValues(alpha: 0.7), width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.replyToSenderName ?? '',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: textColor.withValues(alpha: 0.9),
              ),
            ),
            Text(
              msg.replyToText ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.75)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final msg = widget.message;
    final isMe = widget.isMe;

    final bubbleColor = isMe ? colorScheme.primary : const Color(0xFFE5E5EA);
    final textColor = isMe ? Colors.white : Colors.black87;
    final timeColor = isMe ? Colors.white70 : Colors.black54;

    final timeText = msg.timestamp != null ? DateFormat('h:mm a').format(msg.timestamp!) : '';

    Widget bubbleContent;
    if (msg.isDeleted) {
      bubbleContent = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.block_rounded, size: 15, color: textColor.withValues(alpha: 0.6)),
          const SizedBox(width: 6),
          Text(
            'This message was deleted',
            style: TextStyle(
              color: textColor.withValues(alpha: 0.6),
              fontStyle: FontStyle.italic,
              fontSize: 14,
            ),
          ),
        ],
      );
    } else if (msg.isImage) {
      bubbleContent = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              msg.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  height: 180,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                );
              },
              errorBuilder: (context, error, stack) => Container(
                height: 120,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          if (msg.message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(msg.message, style: TextStyle(color: textColor, fontSize: 15.5)),
          ],
        ],
      );
    } else {
      bubbleContent = Text(msg.message, style: TextStyle(color: textColor, fontSize: 15.5));
    }

    final bubble = GestureDetector(
      onLongPress: msg.isDeleted ? null : () => _showActionMenu(context),
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!msg.isDeleted) _buildReplyQuote(colorScheme, textColor),
            bubbleContent,
            if (timeText.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(timeText, style: TextStyle(color: timeColor, fontSize: 11)),
                  if (isMe && !msg.isDeleted) ...[
                    const SizedBox(width: 4),
                    _buildStatusTicks(colorScheme),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      child: GestureDetector(
        onHorizontalDragUpdate: msg.isDeleted ? null : _handleDragUpdate,
        onHorizontalDragEnd: msg.isDeleted ? null : _handleDragEnd,
        child: Stack(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          children: [
            if (_dragOffset.abs() > 4)
              Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Opacity(
                  opacity: (_dragOffset.abs() / _replyThreshold).clamp(0.0, 1.0),
                  child: Icon(Icons.reply_rounded, color: colorScheme.primary),
                ),
              ),
            Transform.translate(
              offset: Offset(_dragOffset, 0),
              child: Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    bubble,
                    Padding(
                      padding: EdgeInsets.only(left: isMe ? 0 : 8, right: isMe ? 8 : 0),
                      child: _buildReactionRow(colorScheme),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
