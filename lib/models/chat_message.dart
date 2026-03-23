import 'chat_state.dart';

/// 聊天消息模型
/// 存储单条对话消息的所有信息
class ChatMessage {
  // 消息唯一标识
  final String id;

  // 消息内容
  final String content;

  // 发送方
  final MessageSender sender;

  // 情绪类型（仅 AI 消息有效）
  final EmotionType emotion;

  // 消息时间戳
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.content,
    required this.sender,
    this.emotion = EmotionType.neutral,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// 从数据库 Map 构建消息对象
  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String,
      content: map['content'] as String,
      sender: map['sender'] == 'user' ? MessageSender.user : MessageSender.ai,
      emotion: _parseEmotion(map['emotion'] as String?),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }

  /// 转换为数据库 Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content': content,
      'sender': sender == MessageSender.user ? 'user' : 'ai',
      'emotion': emotion.name,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  /// 解析情绪字符串为枚举值
  static EmotionType _parseEmotion(String? emotionStr) {
    switch (emotionStr) {
      case 'happy':
        return EmotionType.happy;
      case 'sad':
        return EmotionType.sad;
      case 'angry':
        return EmotionType.angry;
      default:
        return EmotionType.neutral;
    }
  }
}
