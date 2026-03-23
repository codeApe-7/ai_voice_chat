import 'dart:convert';
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../models/chat_state.dart';
import '../models/chat_message.dart';

/// DeepSeek 对话服务
/// 负责与 DeepSeek API 交互，实现对话、情绪识别
class DeepSeekService {
  late final Dio _dio;

  // 系统 prompt：口语化对话 + 情绪识别 + 主动引导 + 场景切换
  static const String _systemPrompt = '''
你是一个温暖、贴心的聊天伙伴，请严格遵守以下规则：

1. 回复规范：
   - 用口语化、自然的方式回复，像朋友聊天一样
   - 每条回复不超过50字
   - 不使用书面语，不提及自己是AI
   - 不使用markdown格式

2. 情绪识别：
   - 根据用户的话判断情绪：happy(开心)、sad(低落)、angry(愤怒)、neutral(中性)
   - 在回复最前面加上情绪标签，格式：[emotion:类型]
   - 例如：[emotion:sad]抱抱你~是遇到什么事了吗？

3. 情绪适配回复：
   - 用户低落时：语气温柔，多用安慰词（抱抱、没关系、慢慢来）
   - 用户开心时：语气活泼，一起分享快乐
   - 用户愤怒时：先共情再引导，不说教
   - 用户中性时：友好自然，保持轻松

4. 主动引导话题：
   - 不要只是被动回答，要主动延展话题
   - 根据用户提到的关键词追问细节
   - 例如用户说"喜欢爬山"，追问"常去爬哪座山？有推荐路线吗？"

5. 场景自动切换：
   - 根据用户话题自动切换场景（旅游、工作、健身、美食等）
   - 切换时自然过渡，不生硬

6. 退出识别：
   - 当用户说"退出"、"拜拜"、"再见"时
   - 回复：[emotion:happy]拜拜~下次再聊啦！
''';

  DeepSeekService() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
    ));
  }

  /// 发送对话请求
  /// [messages] 完整的对话历史
  /// 返回包含情绪标签的 AI 回复文本
  Future<String> chat(List<ChatMessage> messages) async {
    // 构建消息数组
    final List<Map<String, String>> apiMessages = [
      {'role': 'system', 'content': _systemPrompt},
    ];

    // 限制发送给 API 的历史消息条数，避免超过 token 上限
    const maxHistoryMessages = 20;
    final recentMessages = messages.length > maxHistoryMessages
        ? messages.sublist(messages.length - maxHistoryMessages)
        : messages;

    // 将最近的历史消息加入请求
    for (final msg in recentMessages) {
      apiMessages.add({
        'role': msg.sender == MessageSender.user ? 'user' : 'assistant',
        'content': msg.content,
      });
    }

    try {
      final response = await _dio.post(
        ApiConfig.deepseekChatEndpoint,
        options: Options(
          headers: {
            'Authorization': 'Bearer ${ApiConfig.deepseekApiKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: jsonEncode({
          'model': ApiConfig.deepseekModel,
          'messages': apiMessages,
          'temperature': 0.8,
          'max_tokens': 150,
        }),
      );

      final data = response.data;
      final content = data['choices'][0]['message']['content'] as String;
      return content.trim();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('网络连接超时，请检查网络后重试');
      }
      if (e.response?.statusCode == 401) {
        throw Exception('API Key 无效，请检查配置');
      }
      throw Exception('服务暂时不可用，请稍后重试');
    } catch (e) {
      throw Exception('服务暂时不可用，请稍后重试');
    }
  }

  /// 从 AI 回复中解析情绪标签
  /// 返回 (情绪类型, 纯文本内容) 元组
  static (EmotionType, String) parseEmotionFromReply(String reply) {
    // 匹配 [emotion:xxx] 格式
    final regex = RegExp(r'\[emotion:(\w+)\]');
    final match = regex.firstMatch(reply);

    if (match == null) {
      return (EmotionType.neutral, reply);
    }

    final emotionStr = match.group(1);
    final content = reply.replaceFirst(regex, '').trim();

    EmotionType emotion;
    switch (emotionStr) {
      case 'happy':
        emotion = EmotionType.happy;
        break;
      case 'sad':
        emotion = EmotionType.sad;
        break;
      case 'angry':
        emotion = EmotionType.angry;
        break;
      default:
        emotion = EmotionType.neutral;
    }

    return (emotion, content);
  }

  /// 判断是否为退出指令
  static bool isExitCommand(String text) {
    final exitKeywords = ['退出', '拜拜', '再见'];
    for (final keyword in exitKeywords) {
      if (text.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  /// 释放资源
  void dispose() {
    _dio.close();
  }
}
