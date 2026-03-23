import 'package:flutter/material.dart';

/// 应用颜色常量
/// 严格按照设计稿定义的调色板
class AppColors {
  AppColors._();

  // 主色 - 用于麦克风按钮、用户气泡、标题高亮
  static const Color primary = Color(0xFF2979FF);

  // 主色-浅 - 启动页背景
  static const Color primaryLight = Color(0xFFE3F0FF);

  // 录音态强调色 - 录音中麦克风按钮颜色
  static const Color recording = Color(0xFFF44336);

  // 录音态背景 - 录音脉冲波纹底色
  static const Color recordingBackground = Color(0xFFFFEBEE);

  // AI气泡色 - AI消息气泡背景
  static const Color aiBubble = Color(0xFFF0F0F0);

  // 页面背景 - 主界面、设置界面背景
  static const Color background = Color(0xFFFFFFFF);

  // 导航栏背景
  static const Color navBackground = Color(0xFFFAFAFA);

  // 主文字色 - 正文、AI气泡文字
  static const Color textPrimary = Color(0xFF212121);

  // 次文字色 - 辅助提示文字
  static const Color textSecondary = Color(0xFF757575);

  // 白色文字 - 用户气泡文字
  static const Color textWhite = Color(0xFFFFFFFF);

  // 时间戳文字色
  static const Color textTimestamp = Color(0xFF9E9E9E);

  // 分割线
  static const Color divider = Color(0xFFE0E0E0);

  // 遮罩层 - 弹窗背景遮罩 (40%透明度)
  static const Color overlay = Color(0x66000000);

  // 危险色 - 清空操作确认按钮
  static const Color danger = Color(0xFFF44336);

  // Toast 背景色
  static const Color toastBackground = Color(0xFF424242);

  // 列表项箭头颜色
  static const Color listArrow = Color(0xFFBDBDBD);

  // 列表项触控反馈色
  static const Color ripple = Color(0x0D000000);
}
