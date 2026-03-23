import 'dart:math';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_text_styles.dart';
import '../models/chat_state.dart';

/// 麦克风按钮组件
/// 根据聊天状态渲染不同外观和交互
class MicButton extends StatefulWidget {
  // 当前聊天状态
  final ChatState chatState;

  // 是否暂停播放
  final bool isPaused;

  // 是否启用（网络不可用时禁用）
  final bool enabled;

  // 长按开始回调
  final VoidCallback? onLongPressStart;

  // 长按结束回调
  final VoidCallback? onLongPressEnd;

  // 单击回调（播放态暂停/恢复）
  final VoidCallback? onTap;

  const MicButton({
    super.key,
    required this.chatState,
    this.isPaused = false,
    this.enabled = true,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.onTap,
  });

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with TickerProviderStateMixin {
  // 按下缩放动画
  late AnimationController _pressController;
  late Animation<double> _pressAnimation;

  // 录音态放大动画 (60dp -> 72dp)
  late AnimationController _recordSizeController;
  late Animation<double> _recordSizeAnimation;

  // 脉冲波纹动画
  late AnimationController _pulseController;

  // 音波动画
  late AnimationController _soundWaveController;

  @override
  void initState() {
    super.initState();

    // 按下缩放: scale(0.95), 100ms, ease-out
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _pressAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeOut),
    );

    // 录音态放大: 60dp -> 72dp, 200ms, ease-out
    _recordSizeController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _recordSizeAnimation = Tween<double>(
      begin: AppSpacing.micButtonSize,
      end: AppSpacing.micButtonRecordingSize,
    ).animate(
      CurvedAnimation(parent: _recordSizeController, curve: Curves.easeOut),
    );

    // 脉冲波纹: 周期1200ms, ease-out
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // 音波: 周期600ms, ease-in-out
    _soundWaveController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 状态变化时更新动画
    if (oldWidget.chatState != widget.chatState) {
      _updateAnimations();
    }
  }

  /// 根据状态更新动画
  void _updateAnimations() {
    switch (widget.chatState) {
      case ChatState.recording:
        _recordSizeController.forward();
        _pulseController.repeat();
        _soundWaveController.stop();
        break;

      case ChatState.playing:
        _recordSizeController.reverse();
        _pulseController.stop();
        _pulseController.reset();
        _soundWaveController.repeat(reverse: true);
        break;

      case ChatState.idle:
      case ChatState.thinking:
        _recordSizeController.reverse();
        _pulseController.stop();
        _pulseController.reset();
        _soundWaveController.stop();
        _soundWaveController.reset();
        break;
    }
  }

  @override
  void dispose() {
    _pressController.dispose();
    _recordSizeController.dispose();
    _pulseController.dispose();
    _soundWaveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 状态提示文字
        _buildStatusText(),

        SizedBox(height: widget.chatState == ChatState.idle ? 0 : AppSpacing.lg),

        // 麦克风按钮主体
        _buildButton(),
      ],
    );
  }

  /// 构建状态提示文字
  Widget _buildStatusText() {
    String? text;
    switch (widget.chatState) {
      case ChatState.recording:
        text = '正在录音...';
        break;
      case ChatState.playing:
        text = 'AI正在说话...';
        break;
      default:
        text = null;
    }

    if (text == null) return const SizedBox.shrink();

    return Text(text, style: AppTextStyles.statusHint);
  }

  /// 构建按钮主体
  Widget _buildButton() {
    final isThinking = widget.chatState == ChatState.thinking;
    final isRecording = widget.chatState == ChatState.recording;
    final isPlaying = widget.chatState == ChatState.playing;
    final isDisabled = !widget.enabled && widget.chatState == ChatState.idle;

    return GestureDetector(
      // 长按150ms触发
      onLongPressStart: (_) {
        if (widget.chatState == ChatState.idle && widget.enabled) {
          _pressController.forward();
          widget.onLongPressStart?.call();
        }
      },
      onLongPressEnd: (_) {
        if (widget.chatState == ChatState.recording) {
          _pressController.reverse();
          widget.onLongPressEnd?.call();
        }
      },
      onTap: () {
        if (isPlaying) {
          widget.onTap?.call();
        }
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _pressAnimation,
          _recordSizeAnimation,
          _pulseController,
        ]),
        builder: (context, child) {
          final buttonSize = isRecording
              ? _recordSizeAnimation.value
              : AppSpacing.micButtonSize;

          return SizedBox(
            width: AppSpacing.micTouchArea + 40,
            height: AppSpacing.micTouchArea + 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 脉冲波纹 (录音态)
                if (isRecording) _buildPulseRipples(buttonSize),

                // 按钮本体
                Transform.scale(
                  scale: _pressAnimation.value,
                  child: Opacity(
                    opacity: (isThinking || isDisabled) ? 0.5 : 1.0,
                    child: Container(
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        color: isRecording
                            ? AppColors.recording
                            : AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0x33000000),
                            blurRadius: isRecording ? 6 : 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: isPlaying
                            ? _buildSoundWaveIcon()
                            : Icon(
                                Icons.mic,
                                color: AppColors.textWhite,
                                size: isRecording ? 32 : 28,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 构建脉冲波纹
  /// 3层同心圆，#FFEBEE，opacity: 0.4/0.2/0.1
  Widget _buildPulseRipples(double buttonSize) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: List.generate(3, (index) {
            // 各层波纹延迟
            final delay = index * 0.15;
            final progress = (_pulseController.value + delay) % 1.0;
            final opacity = [0.4, 0.2, 0.1][index] * (1.0 - progress);
            final size = buttonSize + (40 + index * 20) * progress;

            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.recordingBackground.withOpacity(opacity),
              ),
            );
          }),
        );
      },
    );
  }

  /// 构建音波图标
  /// 3条竖线高度交替变化
  Widget _buildSoundWaveIcon() {
    return AnimatedBuilder(
      animation: _soundWaveController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(3, (index) {
            // 每条线的高度动画，错开相位
            final phase = index * 0.3;
            final value = sin((_soundWaveController.value + phase) * pi * 2);
            final height = 8.0 + value.abs() * 12.0;

            return Container(
              width: 3,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: AppColors.textWhite,
                borderRadius: BorderRadius.circular(1.5),
              ),
            );
          }),
        );
      },
    );
  }
}
