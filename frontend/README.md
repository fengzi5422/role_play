# 夜话 Flutter 客户端

移动端提供角色管理、单聊、群聊、记忆与语音交互。后端连接方式见[项目说明](../README.md)。

## 连接服务

先确认后端的 `/health` 能正常返回，再检查 [API 地址配置](lib/config/api_config.dart)。客户端默认连接 8000 端口，仓库的 Docker Compose 默认发布在宿主机 18000 端口，需要让两者一致。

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

上面的运行命令使用 Android 模拟器与本地 Compose 服务。真机请替换为可信的 HTTPS 服务地址，不加末尾斜杠。

首次进入可在开放注册的本地服务创建账号。凭据仅在内存中保存，退出登录或重新打开应用后需重新登录。登录后先建立一个角色并发送消息，再用多个角色尝试群聊。语音输入需要设备麦克风权限，语音合成取决于设备和服务配置。
