# 甘节（Ganjie）iOS 版

对照 Android 版（`app/`）1:1 复刻的原生 SwiftUI iOS 客户端，保持视觉风格、交互体验、三套主题配色、全部 59 枚自定义矢量图标及数据结构完全一致，且与 Android 端 JSON 备份文件双向互通。

## 技术栈与环境要求

- **最低系统要求**：iOS 16.0+（兼容 iPhone / iPad）
- **开发工具**：Xcode 15 / Xcode 16+（Swift 5 / SwiftUI）
- **第三方依赖**：零外部依赖（开箱即编译，内置系统 `SQLite3` + `UserDefaults` + `UniformTypeIdentifiers`）

## 目录结构

```text
ios/
├── Ganjie.xcodeproj/                    # Xcode 工程（含 Ganjie 主目标 & GanjieTests 测试目标）
├── Ganjie/
│   ├── GanjieApp.swift                  # App 入口、底部弹窗与 Toast 覆盖层、文件导入/导出/分享
│   ├── Info.plist                       # 中文配置与启动背景色
│   ├── Assets.xcassets/                 # 1024×1024 应用图标 + 全部 59 枚 SVG 模板矢量图标
│   ├── Data/
│   │   ├── Model/Models.swift           # 领域模型、Decimal 精确金额运算、日期与示例种子数据
│   │   ├── Local/GanjieDatabase.swift   # SQLite3 本地数据库（与安卓 Room 5 表结构及外键级联一致）
│   │   ├── Local/PreferencesManager.swift
│   │   ├── Export/ExportImportManager.swift  # CSV（UTF-8 BOM）/ JSON v2 / 文本摘要导出与备份解析
│   │   └── Repository/GanjieRepository.swift
│   └── UI/
│       ├── Theme/Theme.swift            # 素笺 / 留白 / 墨韵三套完整色板
│       ├── Store/GanjieStore.swift      # 全局状态管理与全部业务交互逻辑
│       ├── Components/                  # 图标注册表、Canvas 折线图与圆环图、通用组件
│       ├── Screens/                     # 明细（Ledger）、汇总（Summary）、账户（Accounts）
│       └── Sheets/                      # 快速记账（计算器+内嵌日历/账户/账本）及全部 9 个业务弹窗
└── GanjieTests/
    └── GanjieLogicTests.swift           # XCTest 单元测试（含表达式求值、备份互通、SQLite 合并安全测试）
```

## 在 macOS 上运行与测试

1. 双击打开 `ios/Ganjie.xcodeproj`。
2. 在 **Signing & Capabilities** 中选择你的 Apple Developer Team（若仅在 Simulator 运行可跳过签名配置）。
3. 选择任意 iPhone 模拟器，按 `⌘R` 运行应用，或按 `⌘U` 运行全部单元测试。

## 命令行构建与测试（macOS）

```bash
cd ios
xcodebuild -project Ganjie.xcodeproj -scheme Ganjie -destination 'platform=iOS Simulator,name=iPhone 16' test
```
