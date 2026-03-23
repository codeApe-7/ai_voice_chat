import 'package:flutter/material.dart';
import 'app_colors.dart';

/// 应用字体样式常量
/// 严格按照设计稿定义的字体规范
class AppTextStyles {
  AppTextStyles._();

  // 启动页标题 - 28sp, Bold, #212121
  static const TextStyle splashTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  // 启动页副标题 - 14sp, Regular, #757575
  static const TextStyle splashSubtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // 导航栏标题 - 18sp, Medium, #212121
  static const TextStyle navTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // 聊天气泡文字(用户) - 16sp, Regular, #FFFFFF
  static const TextStyle chatBubbleUser = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textWhite,
  );

  // 聊天气泡文字(AI) - 16sp, Regular, #212121
  static const TextStyle chatBubbleAi = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  // 状态提示文字 - 13sp, Regular, #757575
  static const TextStyle statusHint = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // 时间戳文字 - 11sp, Regular, #9E9E9E
  static const TextStyle timestamp = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textTimestamp,
  );

  // 设置列表项 - 16sp, Regular, #212121
  static const TextStyle settingsItem = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  // 弹窗标题 - 18sp, Medium, #212121
  static const TextStyle dialogTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // 弹窗正文 - 14sp, Regular, #757575
  static const TextStyle dialogBody = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // 弹窗取消按钮 - 14sp, Medium, #757575
  static const TextStyle dialogCancel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  // 弹窗确认按钮 - 14sp, Medium, #FFFFFF
  static const TextStyle dialogConfirm = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textWhite,
  );

  // Toast 文字 - 13sp, Regular, #FFFFFF
  static const TextStyle toast = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textWhite,
  );

  // 设置页关于信息标签 - 14sp, #757575
  static const TextStyle aboutLabel = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // 设置页关于信息值 - 16sp, #212121
  static const TextStyle aboutValue = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
}
