import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// 音频服务
/// 管理录音和音频播放
class AudioService {
  // 录音器
  final AudioRecorder _recorder = AudioRecorder();

  // 播放器
  final AudioPlayer _player = AudioPlayer();

  // 录音文件路径
  String? _recordingPath;

  // 录音开始时间
  DateTime? _recordingStartTime;

  // 已读取的文件偏移量（用于增量读取）
  int _readOffset = 0;

  // 是否正在录音
  bool _isRecording = false;

  // 是否正在播放
  bool _isPlaying = false;

  // 是否暂停播放
  bool _isPaused = false;

  // 播放完成回调
  Function()? onPlayComplete;

  // PCM 音频数据缓冲（用于流式 TTS 数据收集）
  final List<int> _pcmBuffer = [];

  // 上次播放的 TTS 临时文件路径（播放完成后清理）
  String? _lastTtsPath;

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;
  bool get isPaused => _isPaused;

  AudioService() {
    // 监听播放状态变化
    _player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        _isPlaying = false;
        _isPaused = false;
        // 清理 TTS 临时文件
        _cleanUpFile(_lastTtsPath);
        _lastTtsPath = null;
        onPlayComplete?.call();
      }
    });
  }

  /// 检查并请求麦克风权限
  Future<bool> requestMicrophonePermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) return true;

    final result = await Permission.microphone.request();
    return result.isGranted;
  }

  /// 开始录音
  /// 录音格式：PCM 16bit 16KHz
  Future<bool> startRecording() async {
    // 检查权限
    final hasPermission = await requestMicrophonePermission();
    if (!hasPermission) return false;

    // 检查录音器是否可用
    final isAvailable = await _recorder.hasPermission();
    if (!isAvailable) return false;

    // 获取临时目录
    final dir = await getTemporaryDirectory();
    _recordingPath = '${dir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.pcm';

    // 开始录音：PCM格式，16KHz采样率，16bit
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 256000,
      ),
      path: _recordingPath!,
    );

    _isRecording = true;
    _recordingStartTime = DateTime.now();
    _readOffset = 0;
    return true;
  }

  /// 停止录音
  /// 返回录音文件路径，如果录音过短或无声音返回 null
  Future<RecordingResult> stopRecording() async {
    if (!_isRecording) {
      return RecordingResult(status: RecordingStatus.error, message: '未在录音状态');
    }

    final path = await _recorder.stop();
    _isRecording = false;

    // 检查录音时长
    final duration = DateTime.now().difference(_recordingStartTime!);
    if (duration.inMilliseconds <= 1000) {
      // 清理临时文件
      _cleanUpFile(path);
      return RecordingResult(
        status: RecordingStatus.tooShort,
        message: '录音过短，请重新说话',
      );
    }

    // 检查文件是否有效
    if (path == null) {
      return RecordingResult(status: RecordingStatus.error, message: '录音失败');
    }

    // 检查文件大小判断是否有声音
    final file = File(path);
    if (!await file.exists() || await file.length() < 3200) {
      _cleanUpFile(path);
      return RecordingResult(
        status: RecordingStatus.noSound,
        message: '未检测到声音，请重试',
      );
    }

    return RecordingResult(
      status: RecordingStatus.success,
      filePath: path,
    );
  }

  /// 增量获取录音文件的 PCM 数据
  /// 每次只返回自上次读取后新增的数据，避免重复发送
  Future<Uint8List?> getRecordingData() async {
    if (_recordingPath == null) return null;

    final file = File(_recordingPath!);
    if (!await file.exists()) return null;

    final fileLength = await file.length();
    if (fileLength <= _readOffset) return null;

    // 只读取新增部分
    final raf = await file.open(mode: FileMode.read);
    try {
      await raf.setPosition(_readOffset);
      final newData = await raf.read(fileLength - _readOffset);
      _readOffset = fileLength;
      return newData;
    } finally {
      await raf.close();
    }
  }

  /// 添加 PCM 音频数据到缓冲
  void addPcmData(Uint8List data) {
    _pcmBuffer.addAll(data);
  }

  /// 清空 PCM 缓冲
  void clearPcmBuffer() {
    _pcmBuffer.clear();
  }

  /// 播放缓冲中的 PCM 音频
  /// 将 PCM 数据写入 WAV 文件后播放
  Future<void> playPcmBuffer() async {
    if (_pcmBuffer.isEmpty) return;

    // PCM 转 WAV
    final wavData = _pcmToWav(Uint8List.fromList(_pcmBuffer), 16000, 16, 1);

    // 写入临时文件
    final dir = await getTemporaryDirectory();
    final wavPath = '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav';
    final file = File(wavPath);
    await file.writeAsBytes(wavData);

    // 记录待清理的 TTS 文件路径
    _lastTtsPath = wavPath;

    // 播放
    _isPlaying = true;
    _isPaused = false;
    await _player.play(DeviceFileSource(wavPath));
  }

  /// 暂停播放
  Future<void> pausePlaying() async {
    if (_isPlaying && !_isPaused) {
      await _player.pause();
      _isPaused = true;
    }
  }

  /// 恢复播放
  Future<void> resumePlaying() async {
    if (_isPlaying && _isPaused) {
      await _player.resume();
      _isPaused = false;
    }
  }

  /// 停止播放
  Future<void> stopPlaying() async {
    await _player.stop();
    _isPlaying = false;
    _isPaused = false;
  }

  /// PCM 数据转 WAV 格式
  /// 添加 WAV 文件头
  Uint8List _pcmToWav(Uint8List pcmData, int sampleRate, int bitsPerSample, int channels) {
    final dataLength = pcmData.length;
    final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    final blockAlign = channels * bitsPerSample ~/ 8;

    // WAV 文件头 (44 bytes)
    final header = ByteData(44);

    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);

    // 文件大小 - 8
    header.setUint32(4, 36 + dataLength, Endian.little);

    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);

    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);

    // fmt 块大小
    header.setUint32(16, 16, Endian.little);

    // 音频格式 (PCM = 1)
    header.setUint16(20, 1, Endian.little);

    // 声道数
    header.setUint16(22, channels, Endian.little);

    // 采样率
    header.setUint32(24, sampleRate, Endian.little);

    // 字节率
    header.setUint32(28, byteRate, Endian.little);

    // 块对齐
    header.setUint16(32, blockAlign, Endian.little);

    // 每样本位数
    header.setUint16(34, bitsPerSample, Endian.little);

    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);

    // 数据大小
    header.setUint32(40, dataLength, Endian.little);

    // 合并头部和数据
    final wavData = Uint8List(44 + dataLength);
    wavData.setAll(0, header.buffer.asUint8List());
    wavData.setAll(44, pcmData);

    return wavData;
  }

  /// 清理录音临时文件
  void cleanUpRecordingFile() {
    _cleanUpFile(_recordingPath);
    _recordingPath = null;
  }

  /// 清理临时文件
  void _cleanUpFile(String? path) {
    if (path == null) return;
    try {
      final file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // 忽略清理失败
    }
  }

  /// 释放资源
  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}

/// 录音结果状态
enum RecordingStatus {
  success,
  tooShort,
  noSound,
  error,
}

/// 录音结果
class RecordingResult {
  final RecordingStatus status;
  final String? filePath;
  final String? message;

  RecordingResult({
    required this.status,
    this.filePath,
    this.message,
  });
}
