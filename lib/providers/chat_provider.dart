import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/chat_message.dart';
import '../models/chat_state.dart';
import '../services/deepseek_service.dart';
import '../services/xfyun_stt_service.dart';
import '../services/xfyun_tts_service.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

/// 聊天状态管理 Provider
/// 统一管理聊天状态机、消息列表、服务调用
class ChatProvider extends ChangeNotifier {
  // 服务实例
  final DeepSeekService _deepSeekService = DeepSeekService();
  final XfyunSttService _sttService = XfyunSttService();
  final XfyunTtsService _ttsService = XfyunTtsService();
  final AudioService _audioService = AudioService();
  final StorageService _storageService = StorageService();
  final Uuid _uuid = const Uuid();

  // 当前聊天状态
  ChatState _chatState = ChatState.idle;
  ChatState get chatState => _chatState;

  // 消息列表
  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  // 是否暂停播放
  bool get isPaused => _audioService.isPaused;

  // 是否应该退出App
  bool _shouldExit = false;
  bool get shouldExit => _shouldExit;

  // Toast 消息
  String? _toastMessage;
  String? get toastMessage => _toastMessage;

  // 录音计时器（用于发送音频流）
  Timer? _audioStreamTimer;

  // STT 识别结果
  String _sttResult = '';

  // STT 连接是否失败
  bool _sttFailed = false;

  // 网络状态
  bool _hasNetwork = true;
  bool get hasNetwork => _hasNetwork;

  // 网络状态监听订阅
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // 初始化标记
  bool _initialized = false;

  /// 初始化服务，加载历史消息
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // 加载历史对话
    final savedMessages = await _storageService.loadMessages();
    _messages.addAll(savedMessages);

    // 设置音频播放完成回调
    _audioService.onPlayComplete = _onPlayComplete;

    // 监听网络状态变化
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (results) {
        final connected = results.any(
          (r) => r != ConnectivityResult.none,
        );
        if (_hasNetwork != connected) {
          _hasNetwork = connected;
          if (!connected) {
            _showToast('网络连接失败');
          }
          notifyListeners();
        }
      },
    );

    // 检查初始网络状态
    final connectivityResults = await Connectivity().checkConnectivity();
    _hasNetwork = connectivityResults.any(
      (r) => r != ConnectivityResult.none,
    );

    notifyListeners();
  }

  /// 设置聊天状态
  void _setState(ChatState state) {
    _chatState = state;
    notifyListeners();
  }

  /// 显示 Toast 消息
  /// UI 层负责 Toast 的显示时长和消失逻辑
  void _showToast(String message) {
    _toastMessage = message;
    notifyListeners();
  }

  /// 清除 Toast
  void clearToast() {
    _toastMessage = null;
    notifyListeners();
  }

  // ==================== 录音相关 ====================

  /// 开始录音
  /// 长按麦克风触发
  Future<void> startRecording() async {
    if (_chatState != ChatState.idle) return;

    // 检查网络状态
    if (!_hasNetwork) {
      _showToast('网络连接失败，请检查网络后重试');
      return;
    }

    // 检查权限
    final hasPermission = await _audioService.requestMicrophonePermission();
    if (!hasPermission) {
      _showToast('请授予麦克风权限以使用语聊功能');
      return;
    }

    // 开始录音
    final started = await _audioService.startRecording();
    if (!started) {
      _showToast('录音启动失败，请重试');
      return;
    }

    _setState(ChatState.recording);

    // 连接 STT 服务
    _sttResult = '';
    _sttFailed = false;
    _sttService.onResult = (text) {
      _sttResult = text;
    };
    _sttService.onError = (error) {
      // 标记 STT 失败，在停止录音时给出准确提示
      _sttFailed = true;
    };
    _sttService.onComplete = (finalText) {
      _sttResult = finalText;
    };

    // 等待 STT 连接建立后再启动音频发送
    await _sttService.connect();

    // 定时发送音频数据流到 STT 服务（增量读取）
    bool isFirstFrame = true;
    _audioStreamTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) async {
      if (!_audioService.isRecording) {
        timer.cancel();
        return;
      }
      // 增量读取录音文件新增数据发送给 STT
      final data = await _audioService.getRecordingData();
      if (data != null && data.isNotEmpty) {
        _sttService.sendAudioData(
          data,
          isFirst: isFirstFrame,
        );
        isFirstFrame = false;
      }
    });
  }

  /// 停止录音
  /// 松开麦克风触发
  Future<void> stopRecording() async {
    if (_chatState != ChatState.recording) return;

    // 停止音频流定时器
    _audioStreamTimer?.cancel();
    _audioStreamTimer = null;

    // 停止录音
    final result = await _audioService.stopRecording();

    // 发送 STT 结束帧
    _sttService.sendEndFrame();

    // 处理录音结果
    switch (result.status) {
      case RecordingStatus.tooShort:
        _setState(ChatState.idle);
        _showToast(result.message ?? '录音过短，请重新说话');
        _sttService.disconnect();
        return;

      case RecordingStatus.noSound:
        _setState(ChatState.idle);
        _showToast(result.message ?? '未检测到声音，请重试');
        _sttService.disconnect();
        return;

      case RecordingStatus.error:
        _setState(ChatState.idle);
        _showToast(result.message ?? '录音失败，请重试');
        _sttService.disconnect();
        return;

      case RecordingStatus.success:
        // 等待 STT 最终结果
        await Future.delayed(const Duration(milliseconds: 500));
        _sttService.disconnect();
        break;
    }

    // 如果 STT 没有结果，根据失败原因给出准确提示
    if (_sttResult.trim().isEmpty) {
      _setState(ChatState.idle);
      if (_sttFailed) {
        _showToast('语音识别失败，请重试');
      } else {
        _showToast('未检测到声音，请重试');
      }
      // 清理录音临时文件
      _audioService.cleanUpRecordingFile();
      return;
    }

    // 清理录音临时文件
    _audioService.cleanUpRecordingFile();

    // 添加用户消息
    final userMessage = ChatMessage(
      id: _uuid.v4(),
      content: _sttResult.trim(),
      sender: MessageSender.user,
    );
    _messages.add(userMessage);
    await _storageService.saveMessage(userMessage);
    notifyListeners();

    // 进入AI思考状态
    await _processAiResponse();
  }

  // ==================== AI 对话处理 ====================

  /// 处理 AI 回复流程
  /// STT -> DeepSeek -> TTS -> 播放
  Future<void> _processAiResponse() async {
    _setState(ChatState.thinking);

    try {
      // 调用 DeepSeek API 获取回复
      final rawReply = await _deepSeekService.chat(_messages);

      // 解析情绪标签
      final (emotion, content) = DeepSeekService.parseEmotionFromReply(rawReply);

      // 添加 AI 消息
      final aiMessage = ChatMessage(
        id: _uuid.v4(),
        content: content,
        sender: MessageSender.ai,
        emotion: emotion,
      );
      _messages.add(aiMessage);
      await _storageService.saveMessage(aiMessage);
      notifyListeners();

      // 检查是否为退出指令
      if (DeepSeekService.isExitCommand(_sttResult)) {
        // 播放完退出语音后退出
        _shouldExit = true;
      }

      // 进入 TTS 合成并播放
      await _synthesizeAndPlay(content, emotion);
    } catch (e) {
      _setState(ChatState.idle);
      _showToast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// 合成语音并播放
  Future<void> _synthesizeAndPlay(String text, EmotionType emotion) async {
    _setState(ChatState.playing);
    _audioService.clearPcmBuffer();

    final completer = Completer<void>();

    // 设置 TTS 回调
    _ttsService.onAudioData = (data) {
      _audioService.addPcmData(data);
    };

    _ttsService.onComplete = () {
      completer.complete();
    };

    _ttsService.onError = (error) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    };

    try {
      // 合成语音
      await _ttsService.synthesize(text, emotion);

      // 等待合成完成
      await completer.future;

      // 播放合成的音频
      await _audioService.playPcmBuffer();
    } catch (e) {
      _setState(ChatState.idle);
      _showToast('语音播放失败');
    }
  }

  /// 播放完成回调
  void _onPlayComplete() {
    _setState(ChatState.idle);

    // 如果需要退出 App
    if (_shouldExit) {
      notifyListeners();
    }
  }

  // ==================== 播放控制 ====================

  /// 切换播放/暂停状态
  /// Playing 状态下可点击暂停/恢复
  Future<void> togglePlayPause() async {
    if (_chatState != ChatState.playing) return;

    if (_audioService.isPaused) {
      await _audioService.resumePlaying();
    } else {
      await _audioService.pausePlaying();
    }
    notifyListeners();
  }

  // ==================== 对话管理 ====================

  /// 清空所有对话历史
  Future<void> clearMessages() async {
    _messages.clear();
    await _storageService.clearMessages();
    notifyListeners();
  }

  /// 重置退出标记
  void resetExitFlag() {
    _shouldExit = false;
  }

  // ==================== 生命周期 ====================

  @override
  void dispose() {
    _audioStreamTimer?.cancel();
    _connectivitySubscription?.cancel();
    _deepSeekService.dispose();
    _sttService.dispose();
    _ttsService.dispose();
    _audioService.dispose();
    _storageService.dispose();
    super.dispose();
  }
}
