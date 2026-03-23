import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/api_config.dart';
import '../models/chat_state.dart';

/// 讯飞语音合成服务 (TTS)
/// 使用讯飞 WebSocket 语音合成接口
class XfyunTtsService {
  WebSocketChannel? _channel;
  bool _isConnected = false;

  // 合成音频数据回调（PCM 格式）
  Function(Uint8List audioData)? onAudioData;

  // 合成完成回调
  Function()? onComplete;

  // 错误回调
  Function(String error)? onError;

  /// 根据情绪类型获取发音人和语速配置
  /// 低落 -> xiaoyan(温柔女声), speed=40
  /// 开心 -> aisjiuxu(活泼男声), speed=60
  /// 中性/愤怒 -> xiaoyan, speed=50
  static Map<String, dynamic> _getVoiceConfig(EmotionType emotion) {
    switch (emotion) {
      case EmotionType.sad:
        return {'vcn': 'xiaoyan', 'speed': 40};
      case EmotionType.happy:
        return {'vcn': 'aisjiuxu', 'speed': 60};
      case EmotionType.angry:
        return {'vcn': 'xiaoyan', 'speed': 50};
      case EmotionType.neutral:
        return {'vcn': 'xiaoyan', 'speed': 50};
    }
  }

  /// 生成讯飞鉴权 URL
  String _buildAuthUrl() {
    final now = DateTime.now().toUtc();
    final dateStr = _formatHttpDate(now);

    // 构建签名原始字符串
    final signatureOrigin =
        'host: ${ApiConfig.xfyunTtsHost}\ndate: $dateStr\nGET ${ApiConfig.xfyunTtsPath} HTTP/1.1';

    // HMAC-SHA256 签名
    final hmacSha256 = Hmac(sha256, utf8.encode(ApiConfig.xfyunApiSecret));
    final signatureBytes = hmacSha256.convert(utf8.encode(signatureOrigin)).bytes;
    final signature = base64.encode(signatureBytes);

    // 构建 authorization
    final authorizationOrigin =
        'api_key="${ApiConfig.xfyunApiKey}", algorithm="hmac-sha256", '
        'headers="host date request-line", signature="$signature"';
    final authorization = base64.encode(utf8.encode(authorizationOrigin));

    // 编码参数
    final encodedDate = Uri.encodeComponent(dateStr);
    final encodedHost = Uri.encodeComponent(ApiConfig.xfyunTtsHost);
    final encodedAuth = Uri.encodeComponent(authorization);

    return 'wss://${ApiConfig.xfyunTtsHost}${ApiConfig.xfyunTtsPath}'
        '?authorization=$encodedAuth&date=$encodedDate&host=$encodedHost';
  }

  /// 格式化 HTTP 日期 (RFC1123)
  String _formatHttpDate(DateTime date) {
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final weekday = weekdays[date.weekday - 1];
    final month = months[date.month - 1];
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$weekday, $day $month ${date.year} $hour:$minute:$second GMT';
  }

  /// 合成语音
  /// [text] 要合成的文本
  /// [emotion] 情绪类型，影响发音人和语速
  Future<void> synthesize(String text, EmotionType emotion) async {
    try {
      final url = _buildAuthUrl();
      _channel = WebSocketChannel.connect(Uri.parse(url));
      _isConnected = true;

      final voiceConfig = _getVoiceConfig(emotion);

      // 监听合成结果
      _channel!.stream.listen(
        (data) {
          _handleResponse(data as String);
        },
        onError: (error) {
          _isConnected = false;
          onError?.call('语音合成连接异常');
        },
        onDone: () {
          _isConnected = false;
        },
      );

      // 发送合成请求
      final request = {
        'common': {
          'app_id': ApiConfig.xfyunAppId,
        },
        'business': {
          'aue': 'raw',
          'auf': 'audio/L16;rate=16000',
          'vcn': voiceConfig['vcn'],
          'speed': voiceConfig['speed'],
          'volume': 50,
          'pitch': 50,
          'tte': 'UTF8',
        },
        'data': {
          'status': 2,
          'text': base64.encode(utf8.encode(text)),
        },
      };

      _channel!.sink.add(jsonEncode(request));
    } catch (e) {
      _isConnected = false;
      onError?.call('语音合成服务连接失败');
    }
  }

  /// 处理服务端返回的合成结果
  void _handleResponse(String responseStr) {
    try {
      final response = jsonDecode(responseStr) as Map<String, dynamic>;
      final code = response['code'] as int;

      if (code != 0) {
        onError?.call('语音合成错误: $code');
        return;
      }

      final data = response['data'] as Map<String, dynamic>;
      final audio = data['audio'] as String?;
      final status = data['status'] as int;

      // 回调音频数据
      if (audio != null && audio.isNotEmpty) {
        final audioBytes = base64.decode(audio);
        onAudioData?.call(Uint8List.fromList(audioBytes));
      }

      // 合成完成
      if (status == 2) {
        onComplete?.call();
        disconnect();
      }
    } catch (e) {
      onError?.call('合成结果解析异常');
    }
  }

  /// 断开连接
  void disconnect() {
    _isConnected = false;
    _channel?.sink.close();
    _channel = null;
  }

  /// 释放资源
  void dispose() {
    disconnect();
  }
}
