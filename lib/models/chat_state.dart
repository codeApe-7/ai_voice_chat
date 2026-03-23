/// 聊天状态枚举
/// 对应设计稿中定义的四种核心状态
enum ChatState {
  // 默认态 - 蓝色麦克风, 60dp, 可长按
  idle,

  // 录音中 - 红色麦克风, 72dp, 脉冲波纹
  recording,

  // AI思考中 - 蓝色麦克风, 60dp, 半透明不可操作
  thinking,

  // AI播放中 - 蓝色扬声器, 60dp, 可点击暂停/恢复
  playing,
}

/// 消息发送方枚举
enum MessageSender {
  // 用户发送的消息
  user,

  // AI发送的消息
  ai,
}

/// 情绪类型枚举
/// 用于 TTS 音色切换
enum EmotionType {
  // 开心 - aisjiuxu(活泼男声), speed=60
  happy,

  // 低落 - xiaoyan(温柔女声), speed=40
  sad,

  // 愤怒 - xiaoyan, speed=50
  angry,

  // 中性 - xiaoyan, speed=50
  neutral,
}
