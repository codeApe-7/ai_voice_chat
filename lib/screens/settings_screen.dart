import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';
import '../providers/chat_provider.dart';

/// 设置界面
/// 包含"清空对话历史"和"关于Demo"两个选项
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 导航栏
            _buildNavBar(context),

            // 设置列表
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.xl,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.divider,
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    // 清空对话历史
                    _buildSettingsItem(
                      context,
                      title: '清空对话历史',
                      onTap: () => _showClearDialog(context),
                    ),

                    // 分割线
                    const Padding(
                      padding: EdgeInsets.only(left: AppSpacing.lg),
                      child: Divider(
                        height: 1,
                        color: AppColors.divider,
                      ),
                    ),

                    // 关于Demo
                    _buildSettingsItem(
                      context,
                      title: '关于Demo',
                      onTap: () => _navigateToAbout(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建导航栏
  Widget _buildNavBar(BuildContext context) {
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
      ),
      child: Row(
        children: [
          // 返回按钮
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: InkWell(
              onTap: () => Navigator.of(context).pop(),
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

          // 标题 "设置"
          const Padding(
            padding: EdgeInsets.only(left: AppSpacing.xs),
            child: Text('设置', style: AppTextStyles.navTitle),
          ),
        ],
      ),
    );
  }

  /// 构建设置列表项
  Widget _buildSettingsItem(
    BuildContext context, {
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.ripple,
        child: Container(
          height: AppSpacing.settingsItemHeight,
          padding: const EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.md,
          ),
          child: Row(
            children: [
              // 列表项文字
              Expanded(
                child: Text(title, style: AppTextStyles.settingsItem),
              ),

              // 右箭头
              const Icon(
                Icons.chevron_right,
                size: 16,
                color: AppColors.listArrow,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 显示清空确认弹窗
  void _showClearDialog(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭',
      barrierColor: AppColors.overlay,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        // 进场: fade + scale(0.9->1.0), 200ms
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
        return _ClearConfirmDialog(
          onConfirm: () {
            context.read<ChatProvider>().clearMessages();
            // 安全返回主聊天界面：先关闭弹窗再返回
            Navigator.of(context).pop();
            Navigator.of(context).pop();
          },
          onCancel: () {
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  /// 导航到关于页面
  void _navigateToAbout(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const _AboutScreen();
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
}

/// 清空确认弹窗
class _ClearConfirmDialog extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _ClearConfirmDialog({
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // 弹窗宽度: 屏幕宽度 - 48dp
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
                '确定要清空所有对话吗？',
                style: AppTextStyles.dialogTitle,
              ),

              const SizedBox(height: AppSpacing.sm),

              // 说明文字
              const Text(
                '清空后将无法恢复对话历史。',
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

                  // 清空按钮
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
                      '清空',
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

/// 关于Demo页面
class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 导航栏
            Container(
              height: AppSpacing.navBarHeight,
              decoration: const BoxDecoration(
                color: AppColors.navBackground,
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.divider,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // 返回按钮
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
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

                  const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.xs),
                    child: Text('关于Demo', style: AppTextStyles.navTitle),
                  ),
                ],
              ),
            ),

            // 关于信息
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Demo名称', 'AI原生语聊Demo'),
                  const SizedBox(height: AppSpacing.lg),
                  _buildInfoRow('版本', 'V1.0.0'),
                  const SizedBox(height: AppSpacing.lg),
                  _buildInfoRow('框架', 'Flutter'),
                  const SizedBox(height: AppSpacing.lg),
                  _buildInfoRow('适配', 'Android 8.0+'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.aboutLabel),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTextStyles.aboutValue),
      ],
    );
  }
}
