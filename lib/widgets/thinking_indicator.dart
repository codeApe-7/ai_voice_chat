import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';

/// AI思考指示器组件
/// 显示"正在回复..."三点跳动动画
class ThinkingIndicator extends StatefulWidget {
  const ThinkingIndicator({super.key});

  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 三点跳动：周期800ms, ease-in-out
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.lg),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '正在回复',
            style: AppTextStyles.statusHint,
          ),
          const SizedBox(width: 2),
          // 三个跳动的点
          ...List.generate(3, (index) {
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                // 每个点错开相位
                final delay = index * 0.2;
                final progress = (_controller.value + delay) % 1.0;
                // 使用 ease-in-out 曲线
                final curve = Curves.easeInOut.transform(
                  progress < 0.5 ? progress * 2 : (1.0 - progress) * 2,
                );
                final offset = -4.0 * curve;

                return Transform.translate(
                  offset: Offset(0, offset),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 1),
                    child: Text(
                      '.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}
