/// API 配置管理
/// 通过 --dart-define 编译时注入密钥，源码中不存储真实密钥
class ApiConfig {
  ApiConfig._();

  // ==================== DeepSeek 配置 ====================

  // DeepSeek API Key（通过 --dart-define=DEEPSEEK_API_KEY=xxx 注入）
  static const String deepseekApiKey = String.fromEnvironment(
    'DEEPSEEK_API_KEY',
    defaultValue: '',
  );

  // DeepSeek API 端点 (兼容 OpenAI 格式)
  static const String deepseekBaseUrl = 'https://api.deepseek.com/v1';

  // 对话补全端点
  static const String deepseekChatEndpoint = '$deepseekBaseUrl/chat/completions';

  // 使用的模型
  static const String deepseekModel = 'deepseek-chat';

  // ==================== 讯飞配置 ====================

  // 讯飞 APPID（通过 --dart-define=XFYUN_APPID=xxx 注入）
  static const String xfyunAppId = String.fromEnvironment(
    'XFYUN_APPID',
    defaultValue: '',
  );

  // 讯飞 API Secret（通过 --dart-define=XFYUN_API_SECRET=xxx 注入）
  static const String xfyunApiSecret = String.fromEnvironment(
    'XFYUN_API_SECRET',
    defaultValue: '',
  );

  // 讯飞 API Key（通过 --dart-define=XFYUN_API_KEY=xxx 注入）
  static const String xfyunApiKey = String.fromEnvironment(
    'XFYUN_API_KEY',
    defaultValue: '',
  );

  // 讯飞语音听写 WebSocket 地址
  static const String xfyunSttHost = 'iat-api.xfyun.cn';
  static const String xfyunSttPath = '/v2/iat';

  // 讯飞语音合成 WebSocket 地址
  static const String xfyunTtsHost = 'tts-api.xfyun.cn';
  static const String xfyunTtsPath = '/v2/tts';

  /// 检查所有必要的 API Key 是否已配置
  static bool get isConfigured {
    return deepseekApiKey.isNotEmpty &&
        xfyunAppId.isNotEmpty &&
        xfyunApiSecret.isNotEmpty &&
        xfyunApiKey.isNotEmpty;
  }
}
