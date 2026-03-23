# AI原生语聊Demo

基于AI原生理念的安卓移动端语聊应用Demo，以"纯语音交互+智能陪伴"为核心。

## 技术栈

| 能力 | 选型 | 说明 |
|------|------|------|
| 开发框架 | Flutter | 聚焦安卓端 |
| 大模型对话 | DeepSeek API | 兼容 OpenAI 接口格式 |
| 语音识别 | 讯飞语音听写 | 中文实时流式识别 |
| 语音合成 | 讯飞语音合成 | 多音色情绪适配 |
| 状态管理 | Provider | 轻量级 |
| 网络请求 | dio | HTTP 客户端 |
| 本地存储 | sqflite | 对话历史持久化 |

## 快速开始

### 1. 配置 API Key

编辑 `lib/config/api_config.dart`，替换以下占位符：

```dart
static const String deepseekApiKey = 'YOUR_DEEPSEEK_API_KEY';
static const String xfyunAppId = 'YOUR_XFYUN_APPID';
static const String xfyunApiSecret = 'YOUR_XFYUN_API_SECRET';
static const String xfyunApiKey = 'YOUR_XFYUN_API_KEY';
```

### 2. 安装依赖

```bash
flutter pub get
```

### 3. 运行调试

```bash
flutter run
```

### 4. 打包 APK

```bash
flutter build apk --release
```

生成的 APK 文件位于 `build/app/outputs/flutter-apk/app-release.apk`

## 核心功能

- 长按语音录制 + 实时语音识别
- AI原生对话（上下文记忆、情绪适配、主动引导、场景切换）
- 语音合成播放（根据情绪切换音色语速）
- 对话历史本地持久化
- 语音退出功能

## 系统要求

- Android 8.0 (API 26) 及以上
- 需要麦克风权限

## 版本

V1.0.0
