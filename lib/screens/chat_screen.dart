import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';
import '../models/chat_state.dart';
import '../providers/chat_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/mic_button.dart';
import '../widgets/thinking_indicator.dart';
import 'settings_screen.dart';

/// 主聊天界面
/// 包含导航栏、聊天区域、底部操作区
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // 聊天列表滚动控制器
  final ScrollController _scrollController = ScrollController();

  // Toast 相关
  OverlayEntry? _toastOverlay;

  // 上一次消息数量（用于判断消息列表变化）
  int _lastMessageCount = 0;

  // 上一次的聊天状态
  ChatState? _lastChatState;

  @override
  void initState() {
    super.initState();

    // 初始化 Provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ChatProvider>();
      provider.initialize();

      // 独立监听 Toast 和副作用，不在 build 中处理
      provider.addListener(_onProviderChanged);
    });
  }

  @override
  void dispose() {
    // 移除监听，避免内存泄漏
    try {
      context.read<ChatProvider>().removeListener(_onProviderChanged);
    } catch (_) {
      // Provider 已被销毁时忽略
    }
    _scrollController.dispose();
    _toastOverlay?.remove();
    super.dispose();
  }

  /// Provider 状态变化监听（独立于 build 方法）
  /// 处理 Toast、退出、滚动等副作用
  void _onProviderChanged() {
    if (!mounted) return;

    final provider = context.read<ChatProvider>();

    // 处理 Toast 消息
    if (provider.toastMessage != null) {
      final message = provider.toastMessage!;
      provider.clearToast();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showToast(message);
      });
    }

    // 处理退出指令
    if (provider.shouldExit) {
      provider.resetExitFlag();
      Future.delayed(const Duration(milliseconds: 500), () {
        SystemNavigator.pop();
      });
    }

    // 消息列表或状态变化时滚动到底部
    final currentCount = provider.messages.length;
    final currentState = provider.chatState;
    if (currentCount != _lastMessageCount || currentState != _lastChatState) {
      _lastMessageCount = currentCount;
      _lastChatState = currentState;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToBottom();
      });
    }
  }

  /// 滚动到底部
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  /// 显示自定义 Toast
  void _showToast(String message) {
    // 移除已有 Toast
    _toastOverlay?.remove();
    _toastOverlay = null;

    final overlay = Overlay.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    _toastOverlay = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        maxWidth: screenWidth - 64,
        onDismiss: () {
          _toastOverlay?.remove();
          _toastOverlay = null;
        },
      ),
    );

    overlay.insert(_toastOverlay!);
  }

  /// 导航到设置页
  void _navigateToSettings() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const SettingsScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          final tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: Curves.easeInOut),
          );
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _showExitConfirmDialog();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Consumer<ChatProvider>(
            builder: (context, provider, child) {
              return Column(
                children: [
                  // 导航栏
                  _buildNavBar(provider),

                  // 聊天区域
                  Expanded(
                    child: _buildChatArea(provider),
                  ),

                  // 底部操作区
                  _buildBottomArea(provider),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// 构建导航栏
  /// 高度56dp, 背景#FAFAFA, 底部分割线
  Widget _buildNavBar(ChatProvider provider) {
    return Container(
      height: AppSpacing.navBarHeight,
      decoration: const BoxDecoration(
        color: AppColors.navBackground,
        border: Border(
          bottom: BorderSide(
            color: AppColors.divider,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          // 返回按钮（退出确认）
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: InkWell(
              onTap: () => _showExitConfirmDialog(),
              borderRadius: BorderRadius.circular(24),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Icon(
                    Icons.arrow_back,
                    size: 24,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),

          // 标题 "AI原生语聊"
          const Padding(
            padding: EdgeInsets.only(left: AppSpacing.xs),
            child: Text('AI原生语聊', style: AppTextStyles.navTitle),
          ),

          const Spacer(),

          // 设置图标
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: InkWell(
              onTap: _navigateToSettings,
              borderRadius: BorderRadius.circular(24),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Icon(
                    Icons.settings,
                    size: 24,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 显示退出确认弹窗
  void _showExitConfirmDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭',
      barrierColor: AppColors.overlay,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOut),
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: scaleAnimation,
            child: child,
          ),
        );
      },
      pageBuilder: (context, animation, secondaryAnimation) {
        return _ExitConfirmDialog(
          onConfirm: () {
            Navigator.of(context).pop();
            SystemNavigator.pop();
          },
          onCancel: () {
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  /// 构建聊天区域
  Widget _buildChatArea(ChatProvider provider) {
    final messages = provider.messages;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
      ),
      itemCount: messages.length + (provider.chatState == ChatState.thinking ? 1 : 0),
      itemBuilder: (context, index) {
        // 最后一个元素是思考指示器
        if (index == messages.length && provider.chatState == ChatState.thinking) {
          return const Padding(
            padding: EdgeInsets.only(top: AppSpacing.messageDiffGap),
            child: ThinkingIndicator(),
          );
        }

        final message = messages[index];

        // 计算消息间距
        double topPadding = 0;
        if (index > 0) {
          final prevMessage = messages[index - 1];
          if (prevMessage.sender == message.sender) {
            // 同一方连续消息间距 4dp
            topPadding = AppSpacing.messageSameGap;
          } else {
            // 不同方切换间距 16dp
            topPadding = AppSpacing.messageDiffGap;
          }
        }

        return Padding(
          padding: EdgeInsets.only(top: topPadding),
          child: ChatBubble(message: message),
        );
      },
    );
  }

  /// 构建底部操作区
  Widget _buildBottomArea(ChatProvider provider) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.bottomAreaMinHeight,
      ),
      padding: EdgeInsets.only(
        bottom: AppSpacing.micButtonBottomPadding,
        top: AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 无网络提示
          if (!provider.hasNetwork)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                '网络未连接',
                style: AppTextStyles.statusHint,
              ),
            ),

          Center(
            child: MicButton(
              chatState: provider.chatState,
              isPaused: provider.isPaused,
              enabled: provider.hasNetwork,
              onLongPressStart: () {
                provider.startRecording();
              },
              onLongPressEnd: () {
                provider.stopRecording();
              },
              onTap: () {
                provider.togglePlayPause();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Toast 组件
/// 从下方滑入 + fade in, 2000ms 后自动消失
class _ToastWidget extends StatefulWidget {
  final String message;
  final double maxWidth;
  final VoidCallback onDismiss;

  const _ToastWidget({
    required this.message,
    required this.maxWidth,
    required this.onDismiss,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    // 淡入动画
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    // 从下方滑入
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();

    // 2000ms 后消失
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        _dismiss();
      }
    });
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 计算位置：距底部操作区上方 24dp
    final bottomPadding = MediaQuery.of(context).padding.bottom +
        AppSpacing.bottomAreaMinHeight + AppSpacing.xl;

    return Positioned(
      bottom: bottomPadding,
      left: 0,
      right: 0,
      child: Center(
        child: SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              padding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 20,
              ),
              decoration: BoxDecoration(
                color: AppColors.toastBackground,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.message,
                style: AppTextStyles.toast,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 退出确认弹窗
class _ExitConfirmDialog extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _ExitConfirmDialog({
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth - 48;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: dialogWidth,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题
              const Text(
                '确定要退出吗？',
                style: AppTextStyles.dialogTitle,
              ),

              const SizedBox(height: AppSpacing.sm),

              // 说明文字
              const Text(
                '退出后对话历史会保留在本地。',
                style: AppTextStyles.dialogBody,
              ),

              const SizedBox(height: AppSpacing.xl),

              // 按钮行
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // 取消按钮
                  TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 24,
                      ),
                    ),
                    child: const Text(
                      '取消',
                      style: AppTextStyles.dialogCancel,
                    ),
                  ),

                  const SizedBox(width: AppSpacing.md),

                  // 退出按钮
                  ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: AppColors.textWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 24,
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      '退出',
                      style: AppTextStyles.dialogConfirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
