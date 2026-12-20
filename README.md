# 甘节（Ganjie）极简记账

东方极简风格的个人与家庭多账本记账应用，提供原生 **Android（Jetpack Compose + Room）** 与 **iOS（SwiftUI + SQLite3）** 双端版本，视觉风格、交互逻辑与数据备份格式完全互通。

## 目录结构

- `app/`：Android 版工程（Kotlin + Jetpack Compose + Material 3 + Room）
- `ios/`：iOS 版工程（Swift 5 + SwiftUI + 系统 SQLite3，零第三方依赖，详见 [ios/README.md](ios/README.md)）
- `prototype/`：早期交互原型 HTML
- `assets/icons/`：应用图标设计稿与预览
- `.github/workflows/build-and-release.yml`：GitHub Actions 双端自动测试、编译与 Release 发布流程

## 安装包下载

前往仓库右侧 **Releases** 页面下载最新版本：
- Android：`Ganjie-v*-android.apk`（直接安装，Android 8.0+）
- iOS：`Ganjie-v*-ios-unsigned.ipa`（未签名包，iOS 16.0+，使用 SideStore / AltStore / Sideloadly 自签安装并支持自动续签）

## 本地构建

### Android
```bash
./gradlew testDebugUnitTest assembleDebug
```

### iOS（macOS + Xcode 15/16+）
```bash
open ios/Ganjie.xcodeproj
# 或命令行运行测试：
xcodebuild -project ios/Ganjie.xcodeproj -scheme Ganjie -destination 'platform=iOS Simulator,name=iPhone 16' test
```
