/// 应用间距常量
/// 严格按照设计稿定义的间距系统
class AppSpacing {
  AppSpacing._();

  // 极小间隔 - 图标与文字内间距
  static const double xs = 4.0;

  // 小间隔 - 气泡内上下边距
  static const double sm = 8.0;

  // 中间隔 - 气泡内左右边距
  static const double md = 12.0;

  // 大间隔 - 页面左右边距、列表项上下间距
  static const double lg = 16.0;

  // 超大间隔 - 区块间距
  static const double xl = 24.0;

  // 模块间距
  static const double xxl = 32.0;

  // 启动页元素间距
  static const double section = 48.0;

  // ==================== 特定组件间距 ====================

  // 气泡内上下边距
  static const double bubblePaddingVertical = 10.0;

  // 气泡内左右边距
  static const double bubblePaddingHorizontal = 14.0;

  // 同一方连续消息间距
  static const double messageSameGap = 4.0;

  // 不同方切换消息间距
  static const double messageDiffGap = 16.0;

  // 导航栏高度
  static const double navBarHeight = 56.0;

  // 设置列表项高度
  static const double settingsItemHeight = 56.0;

  // 底部操作区最小高度
  static const double bottomAreaMinHeight = 120.0;

  // 麦克风按钮默认尺寸
  static const double micButtonSize = 60.0;

  // 麦克风按钮录音态尺寸
  static const double micButtonRecordingSize = 72.0;

  // 麦克风按钮距底部距离
  static const double micButtonBottomPadding = 48.0;

  // 麦克风触控区域最小尺寸
  static const double micTouchArea = 80.0;
}
