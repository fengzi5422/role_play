# 夜话 Flutter 客户端

移动端提供角色管理、单聊、群聊、记忆与语音交互。后端连接方式见[项目说明](../README.md)。

## 连接服务

先通过 `/health` 查看服务状态。客户端默认连接 8000 端口。使用仓库的 Docker Compose 时，通过 `ROLE_PLAY_API` 指定宿主机的 18000 端口，详见 [API 地址配置](lib/config/api_config.dart)。

| 运行环境 | 使用 Compose 默认端口时的地址 |
|---|---|
| 同机桌面或浏览器 | `http://localhost:18000` |
| Android 模拟器 | `http://10.0.2.2:18000` |
| 真机 | 设备能够访问的 HTTPS 服务地址 |

## 运行

安装带 Dart 3.3 或更高 3.x 版本的 Flutter SDK，配置模拟器或连接设备。在本目录运行以下命令。

```sh
flutter pub get
flutter devices
flutter run --dart-define=ROLE_PLAY_API=http://10.0.2.2:18000
```

上面的运行命令使用 Android 模拟器与本地 Compose 服务。真机请填写可信的 HTTPS 服务地址，格式为 `https://chat.example.com`。

首次进入可在开放注册的本地服务创建账号。应用将会话凭据保存在内存中，每次启动时通过登录进入个人工作区。登录后先建立一个角色并发送消息，再用多个角色尝试群聊。授权麦克风后可使用语音输入，语音合成使用设备或服务端配置的声音。
