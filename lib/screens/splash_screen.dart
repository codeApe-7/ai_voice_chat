import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';
import 'chat_screen.dart';

/// 启动页
/// 淡入展示标题和副标题，1秒后自动跳转到聊天界面
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // 设置状态栏：透明背景，深色文字
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    // 淡入动画：200ms, ease-out
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    // 启动淡入动画
    _fadeController.forward();

    // 200ms淡入 + 800ms展示 = 1000ms 后跳转
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        _navigateToChat();
      }
    });
  }

  /// 淡出过渡到主聊天界面
  void _navigateToChat() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        // 跳转动画：淡出过渡, 300ms, ease-in-out
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const ChatScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryLight,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            // 标题距顶部约40%
            const Spacer(flex: 40),

            // 主标题 "AI原生语聊Demo"
            const Text(
              'AI原生语聊Demo',
              style: AppTextStyles.splashTitle,
            ),

            // 主标题与副标题间距 48dp
            const SizedBox(height: AppSpacing.section),

            // 副标题 "长按麦克风开始聊天"
            const Text(
              '长按麦克风开始聊天',
              style: AppTextStyles.splashSubtitle,
            ),

            const Spacer(flex: 60),
          ],
        ),
      ),
    );
  }
}
