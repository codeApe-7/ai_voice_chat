import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';
import '../models/chat_message.dart';

/// 聊天气泡组件
/// 根据发送方(用户/AI)渲染不同样式的气泡
class ChatBubble extends StatefulWidget {
  // 消息数据
  final ChatMessage message;

  const ChatBubble({
    super.key,
    required this.message,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // 气泡出现动画 - 150ms, ease-out
    _animController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.sender == MessageSender.user;
    final screenWidth = MediaQuery.of(context).size.width;

    // 气泡最大宽度：屏幕宽度的72%
    final maxWidth = screenWidth * 0.72;

    return ScaleTransition(
      scale: _scaleAnimation,
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          margin: EdgeInsets.only(
            left: isUser ? screenWidth * 0.28 : AppSpacing.lg,
            right: isUser ? AppSpacing.lg : screenWidth * 0.28,
          ),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.bubblePaddingVertical,
            horizontal: AppSpacing.bubblePaddingHorizontal,
          ),
          decoration: BoxDecoration(
            color: isUser ? AppColors.primary : AppColors.aiBubble,
            borderRadius: _buildBorderRadius(isUser),
          ),
          child: Text(
            widget.message.content,
            style: isUser
                ? AppTextStyles.chatBubbleUser
                : AppTextStyles.chatBubbleAi,
          ),
        ),
      ),
    );
  }

  /// 构建气泡圆角
  /// 用户气泡：左上16, 右上16, 左下16, 右下4
  /// AI气泡：左上16, 右上16, 右下16, 左下4
  BorderRadius _buildBorderRadius(bool isUser) {
    if (isUser) {
      return const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(4),
      );
    } else {
      return const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomRight: Radius.circular(16),
        bottomLeft: Radius.circular(4),
      );
    }
  }
}
