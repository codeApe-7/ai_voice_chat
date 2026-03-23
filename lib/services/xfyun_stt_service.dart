import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/api_config.dart';

/// 讯飞语音识别服务 (STT)
/// 使用讯飞 WebSocket 实时语音听写接口
class XfyunSttService {
  WebSocketChannel? _channel;
  bool _isConnected = false;

  // 识别结果回调
  Function(String text)? onResult;

  // 错误回调
  Function(String error)? onError;

  // 识别完成回调
  Function(String finalText)? onComplete;

  // 累积识别结果
  final List<String> _resultParts = [];

  /// 生成讯飞鉴权 URL
  /// 使用 HMAC-SHA256 签名
  String _buildAuthUrl() {
    final now = DateTime.now().toUtc();
    // RFC1123 格式日期
    final dateStr = _formatHttpDate(now);

    // 构建签名原始字符串
    final signatureOrigin =
        'host: ${ApiConfig.xfyunSttHost}\ndate: $dateStr\nGET ${ApiConfig.xfyunSttPath} HTTP/1.1';

    // HMAC-SHA256 签名
    final hmacSha256 = Hmac(sha256, utf8.encode(ApiConfig.xfyunApiSecret));
    final signatureBytes = hmacSha256.convert(utf8.encode(signatureOrigin)).bytes;
    final signature = base64.encode(signatureBytes);

    // 构建 authorization
    final authorizationOrigin =
        'api_key="${ApiConfig.xfyunApiKey}", algorithm="hmac-sha256", '
        'headers="host date request-line", signature="$signature"';
    final authorization = base64.encode(utf8.encode(authorizationOrigin));

    // 编码 URL 参数
    final encodedDate = Uri.encodeComponent(dateStr);
    final encodedHost = Uri.encodeComponent(ApiConfig.xfyunSttHost);
    final encodedAuth = Uri.encodeComponent(authorization);

    return 'wss://${ApiConfig.xfyunSttHost}${ApiConfig.xfyunSttPath}'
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

  /// 连接讯飞语音识别 WebSocket
  Future<void> connect() async {
    try {
      final url = _buildAuthUrl();
      _channel = WebSocketChannel.connect(Uri.parse(url));

      // 等待 WebSocket 握手完成
      await _channel!.ready;

      _isConnected = true;
      _resultParts.clear();

      // 监听服务端返回的识别结果
      _channel!.stream.listen(
        (data) {
          _handleResponse(data as String);
        },
        onError: (error) {
          _isConnected = false;
          onError?.call('语音识别连接异常');
        },
        onDone: () {
          _isConnected = false;
        },
      );
    } catch (e) {
      _isConnected = false;
      onError?.call('语音识别服务连接失败');
    }
  }

  /// 发送音频数据帧
  /// [audioData] PCM 16bit 16KHz 音频数据
  /// [isFirst] 是否为首帧
  /// [isLast] 是否为尾帧
  void sendAudioData(Uint8List audioData, {bool isFirst = false, bool isLast = false}) {
    if (!_isConnected || _channel == null) return;

    // 确定帧状态：0-首帧，1-中间帧，2-尾帧
    int status;
    if (isFirst) {
      status = 0;
    } else if (isLast) {
      status = 2;
    } else {
      status = 1;
    }

    final frame = <String, dynamic>{
      'common': isFirst
          ? {'app_id': ApiConfig.xfyunAppId}
          : null,
      'business': isFirst
          ? {
              'language': 'zh_cn',
              'domain': 'iat',
              'accent': 'mandarin',
              'vad_eos': 3000,
              'dwa': 'wpgs',
            }
          : null,
      'data': {
        'status': status,
        'format': 'audio/L16;rate=16000',
        'encoding': 'raw',
        'audio': base64.encode(audioData),
      },
    };

    // 移除 null 值
    frame.removeWhere((key, value) => value == null);

    _channel!.sink.add(jsonEncode(frame));
  }

  /// 处理服务端返回的识别结果
  void _handleResponse(String responseStr) {
    try {
      final response = jsonDecode(responseStr) as Map<String, dynamic>;
      final code = response['code'] as int;

      if (code != 0) {
        onError?.call('语音识别错误: $code');
        return;
      }

      final data = response['data'] as Map<String, dynamic>;
      final result = data['result'] as Map<String, dynamic>?;
      final status = data['status'] as int;

      if (result != null) {
        // 解析识别结果
        final ws = result['ws'] as List<dynamic>;
        final text = ws.map((w) {
          final cw = (w['cw'] as List<dynamic>);
          return cw.map((c) => c['w'] as String).join();
        }).join();

        // 处理动态修正结果
        final pgs = result['pgs'] as String?;
        if (pgs == 'rpl') {
          // 替换模式：移除需要替换的部分
          final rg = result['rg'] as List<dynamic>?;
          if (rg != null && rg.length == 2) {
            final start = (rg[0] as int) - 1;
            final end = rg[1] as int;
            if (start >= 0 && end <= _resultParts.length) {
              _resultParts.removeRange(start, end);
            }
          }
        }

        _resultParts.add(text);

        // 实时回调当前识别结果
        final currentText = _resultParts.join();
        onResult?.call(currentText);
      }

      // 识别结束
      if (status == 2) {
        final finalText = _resultParts.join();
        onComplete?.call(finalText);
        disconnect();
      }
    } catch (e) {
      onError?.call('识别结果解析异常');
    }
  }

  /// 发送结束帧，告知服务端音频发送完毕
  void sendEndFrame() {
    if (!_isConnected || _channel == null) return;

    final frame = {
      'data': {
        'status': 2,
        'format': 'audio/L16;rate=16000',
        'encoding': 'raw',
        'audio': '',
      },
    };
    _channel!.sink.add(jsonEncode(frame));
  }

  /// 断开 WebSocket 连接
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
