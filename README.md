# VChat · 虚拟聊天（IPv4 / IPv6）

Flutter 写的点对点聊天 App，一套代码同时出 **Android APK** 和 **iOS IPA**。
release 包是 Dart **AOT 编译**（arm64 机器码），**运行不需要 JIT**，TrollStore / 普通安装后点开即可。

## 三种运行模式

| 模式 | 说明 | 是否需要网络 |
|---|---|---|
| 虚拟演示 | 纯本地模拟，对方自动回复 | 否 |
| 服务端 | 本机开 `ServerSocket` 监听端口（`0.0.0.0` / `::`，v6Only=false 双栈） | 局域网 |
| 客户端 | 填对端 IP + 端口，`Socket.connect` 直连 | 局域网 |

协议栈在首页一键切换 **IPv4 / IPv6**。

## 直接拿 IPA（无需 Mac）

仓库内置 GitHub Actions 工作流 `.github/workflows/build-ipa.yml`：
提交到 main 或手动 Run workflow 后，在 macOS runner 上 `flutter build ios --release --no-codesign`，打包成免签 ipa。

下载位置：仓库 **Actions** 页面 → 最新一次 `build-ipa` 运行 → 底部 Artifacts `vchat-unsigned-ipa`。
该 ipa 未签名，TrollStore 可直接安装，不需要 JIT。

## 本地构建

```bash
bash setup_platform.sh all      # 生成 android/ios 平台工程 + 打 apk + ipa
bash setup_platform.sh android  # 只出 APK
bash setup_platform.sh ios      # 只出 IPA（需要 macOS + Xcode）
```

脚本会自动补：

- `AndroidManifest.xml` 的 `INTERNET` 权限、`usesCleartextTraffic="true"`
- `Info.plist` 的 `NSLocalNetworkUsageDescription`（iOS 14+ 访问局域网必需弹窗说明）

## iOS 侧载说明

- 免签 ipa 适合 TrollStore 安装，AOT 编译不需要 JIT 权限
- 只做自环演示（`::1` / `127.0.0.1`）不需要任何权限
- 跨设备局域网通信时 iOS 会弹「本地网络」授权，允许即可

## 目录

```
lib/main.dart                    全部 UI + Socket 逻辑（单文件，无第三方依赖）
setup_platform.sh                平台脚手架 + 打包脚本
.github/workflows/build-ipa.yml  macOS 自动构建免签 IPA
pubspec.yaml
```
